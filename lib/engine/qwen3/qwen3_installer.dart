import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';

import '../../core/net/download_source.dart';
import '../../core/net/proxy.dart';
import 'qwen3_hardware.dart';
import 'qwen3_manifest.dart';

enum Qwen3InstallPhase {
  preparing,
  downloadingRuntime,
  downloadingModel,
  extractingRuntime,
  buildingEncoder,
  buildingPrefill,
  verifying,
  ready,
}

class Qwen3InstallProgress {
  const Qwen3InstallProgress({
    required this.phase,
    this.receivedBytes = 0,
    this.totalBytes = 0,
    this.detail = '',
  });

  final Qwen3InstallPhase phase;
  final int receivedBytes;
  final int totalBytes;
  final String detail;

  double? get ratio =>
      totalBytes > 0 ? (receivedBytes / totalBytes).clamp(0.0, 1.0) : null;
}

class Qwen3InstallException implements Exception {
  const Qwen3InstallException(this.message);

  final String message;

  @override
  String toString() => message;
}

enum Qwen3ModelStateKind {
  notInstalled,
  ready,
  needsRebuild,
  unsupportedHardware,
}

class Qwen3ModelState {
  const Qwen3ModelState({
    required this.kind,
    required this.hardware,
    this.reason = '',
    this.record,
  });

  final Qwen3ModelStateKind kind;
  final Qwen3Hardware hardware;
  final String reason;
  final Qwen3InstalledRecord? record;
}

typedef Qwen3AssetLoader = Future<String> Function();
typedef Qwen3CancelCheck = bool Function();

/// Actual on-disk footprint of the Windows Qwen3 engine. Shared runtime bytes
/// are stored once; per-model getters expose only model weights and engines.
class Qwen3StorageUsage {
  const Qwen3StorageUsage({
    required this.modelBytesById,
    required this.engineBytesById,
    required this.totalModelBytes,
    required this.totalEngineBytes,
    required this.runtimeBytes,
    required this.builderBytes,
    required this.cacheBytes,
  });

  final Map<String, int> modelBytesById;
  final Map<String, int> engineBytesById;
  final int totalModelBytes;
  final int totalEngineBytes;
  final int runtimeBytes;
  final int builderBytes;
  final int cacheBytes;

  int get totalBytes =>
      totalModelBytes + totalEngineBytes + runtimeBytes + cacheBytes;
  int get inferenceRuntimeBytes => runtimeBytes - builderBytes;
  bool get builderPresent => builderBytes > 0;

  int modelBytesFor(String modelId) => modelBytesById[modelId] ?? 0;
  int engineBytesFor(String modelId) => engineBytesById[modelId] ?? 0;
  int totalBytesFor(String modelId) =>
      modelBytesFor(modelId) + engineBytesFor(modelId) + runtimeBytes;
}

/// Installs one runnable Qwen3 TensorRT bundle:
///
/// 1. select the runtime archive for the detected GPU architecture,
/// 2. verify and unpack the prebuilt native runtime,
/// 3. download/verify the pinned decoder weights, encoder ONNX and prefill ONNX,
/// 4. build both TensorRT engines locally with the bundled `build-engine.exe`,
/// 5. move the verified model files into the regular model store last.
///
/// A bundle only becomes visible to model pickers after step 5, so a partial
/// download or failed engine build can never be selected for transcription.
/// Installations are serialized across the process: two GPU engine builds must
/// not compete for the same card and the shared runtime directory.
class Qwen3Installer {
  Qwen3Installer({
    required String supportDirectory,
    required this.manifest,
    this.hardwareProbe = const NvidiaSmiHardwareProbe(),
    this.source = const DownloadSource(),
    this.localSourceRoot,
    bool? isWindows,
  }) : paths = Qwen3Paths(supportDirectory),
       isWindows = isWindows ?? Platform.isWindows;

  final Qwen3Manifest manifest;
  final Qwen3Paths paths;
  final Qwen3HardwareProbe hardwareProbe;
  final DownloadSource source;

  /// Development-only local mirror. When set (or when
  /// `POCKETASR_QWEN3_LOCAL_ROOT` is present), matching files are copied from
  /// this directory instead of downloaded. Layout:
  ///   `runtime/<runtime id>/<arch>/...`
  ///   `models/<model id>/<package file name>`
  ///   `build/<model id>/<package file name>`
  /// A file missing from the mirror still falls back to its pinned URL.
  final String? localSourceRoot;
  final bool isWindows;

  static Future<void> _installTail = Future<void>.value();

  String? _effectiveLocalRoot() {
    final explicit = localSourceRoot;
    if (explicit != null && explicit.isNotEmpty) return explicit;
    final fromEnvironment = Platform.environment['POCKETASR_QWEN3_LOCAL_ROOT'];
    return fromEnvironment == null || fromEnvironment.isEmpty
        ? null
        : fromEnvironment;
  }

  String _sep() => Platform.pathSeparator;

  Future<Qwen3ModelState> inspect(String modelId) async {
    final hardware = await _detectHardware();
    final bundleDir = Directory(paths.bundleDir(modelId));
    final installed = Qwen3InstalledBundle.read(bundleDir);
    if (installed == null) {
      return Qwen3ModelState(
        kind: hardware.eligible
            ? Qwen3ModelStateKind.notInstalled
            : Qwen3ModelStateKind.unsupportedHardware,
        hardware: hardware,
        reason: hardware.reason,
      );
    }
    final mismatch = _recordMismatch(installed.record, hardware);
    if (mismatch != null) {
      return Qwen3ModelState(
        kind: Qwen3ModelStateKind.needsRebuild,
        hardware: hardware,
        reason: mismatch,
        record: installed.record,
      );
    }
    return Qwen3ModelState(
      kind: Qwen3ModelStateKind.ready,
      hardware: hardware,
      record: installed.record,
    );
  }

  Future<Qwen3Hardware> _detectHardware() {
    if (!isWindows) {
      return Future.value(
        const Qwen3Hardware.ineligible(
          'Qwen3 TensorRT is available on Windows only.',
        ),
      );
    }
    return hardwareProbe.detect(minVramBytes: manifest.runtime.minVramBytes);
  }

  String? _recordMismatch(Qwen3InstalledRecord record, Qwen3Hardware hardware) {
    if (!hardware.eligible) return hardware.reason;
    final model = manifest.model(record.modelId);
    if (record.runtimeId != manifest.runtime.id ||
        record.tensorrtVersion != manifest.runtime.tensorrt ||
        record.architecture != hardware.architecture ||
        record.encoderPrecision != hardware.encoderPrecision ||
        record.profileId != model.build.id) {
      return 'The installed engine was built for another runtime or GPU.';
    }
    final expectedEngineDir = paths.engineDir(
      modelId: model.id,
      runtimeId: manifest.runtime.id,
      tensorrtVersion: manifest.runtime.tensorrt,
      architecture: hardware.architecture!,
      encoderPrecision: hardware.encoderPrecision!,
      profileId: model.build.id,
    );
    final expectedRuntimeDir = paths.runtimeDir(
      manifest.runtime.id,
      hardware.architecture!,
    );
    if (record.engineDir != expectedEngineDir ||
        record.runtimeDir != expectedRuntimeDir) {
      return 'The installed engine directory no longer matches this build.';
    }
    return null;
  }

  Future<Qwen3ModelState> install(
    String modelId, {
    void Function(Qwen3InstallProgress progress)? onProgress,
    Future<void>? cancel,
  }) => _locked(() => _installSerialized(modelId, onProgress, cancel));

  static Future<T> _locked<T>(Future<T> Function() action) {
    final completer = Completer<T>();
    final previous = _installTail;
    final turn = Completer<void>();
    _installTail = turn.future;
    unawaited(() async {
      await previous;
      try {
        completer.complete(await action());
      } catch (error, stack) {
        completer.completeError(error, stack);
      } finally {
        turn.complete();
      }
    }());
    return completer.future;
  }

  Future<Qwen3ModelState> _installSerialized(
    String modelId,
    void Function(Qwen3InstallProgress progress)? onProgress,
    Future<void>? cancel,
  ) async {
    var cancelled = false;
    cancel?.then((_) => cancelled = true);
    bool isCancelled() => cancelled;
    void report(
      Qwen3InstallPhase phase, {
      int received = 0,
      int total = 0,
      String detail = '',
    }) {
      if (!isCancelled()) {
        onProgress?.call(
          Qwen3InstallProgress(
            phase: phase,
            receivedBytes: received,
            totalBytes: total,
            detail: detail,
          ),
        );
      }
    }

    void checkCancelled() {
      if (isCancelled()) {
        throw const Qwen3InstallException('Installation cancelled.');
      }
    }

    if (!isWindows) {
      throw const Qwen3InstallException(
        'Qwen3 TensorRT is available on Windows only.',
      );
    }
    report(Qwen3InstallPhase.preparing);
    final hardware = await _detectHardware();
    if (!hardware.eligible) {
      throw Qwen3InstallException(hardware.reason);
    }
    final architecture = hardware.architecture!;
    final precision = hardware.encoderPrecision!;
    final artifact = manifest.model(modelId);
    final runtime = manifest.runtime;
    final archive = runtime.archiveFor(architecture);
    final selectedFiles = artifact.filesFor(precision);
    final modelFiles = [
      for (final file in selectedFiles)
        if (file.isRuntime) file,
    ];
    final buildFiles = [
      for (final file in selectedFiles)
        if (file.isBuildInput) file,
    ];
    final bundleDir = Directory(paths.bundleDir(modelId));
    final runtimeDir = Directory(paths.runtimeDir(runtime.id, architecture));
    final engineDir = Directory(
      paths.engineDir(
        modelId: modelId,
        runtimeId: runtime.id,
        tensorrtVersion: runtime.tensorrt,
        architecture: architecture,
        encoderPrecision: precision,
        profileId: artifact.build.id,
      ),
    );

    // Already fully installed for this exact GPU/runtime: no network IO and no
    // engine rebuild. The runtime/hash mismatch check is synchronous.
    final existing = Qwen3InstalledBundle.read(bundleDir);
    if (existing != null &&
        _recordMismatch(existing.record, hardware) == null) {
      report(Qwen3InstallPhase.ready, detail: 'ready');
      return Qwen3ModelState(
        kind: Qwen3ModelStateKind.ready,
        hardware: hardware,
        record: existing.record,
      );
    }

    await Directory(paths.root).create(recursive: true);
    final nonce = DateTime.now().microsecondsSinceEpoch;
    final staging = Directory('${paths.staging}${_sep()}$modelId-$nonce');
    final stagingModel = Directory('${staging.path}${_sep()}model');
    final stagingBuild = Directory('${staging.path}${_sep()}build');
    final stagingRuntime = Directory('${staging.path}${_sep()}runtime');
    final stagingEngines = Directory('${staging.path}${_sep()}engines');
    try {
      await stagingModel.create(recursive: true);
      await stagingBuild.create(recursive: true);
      await stagingEngines.create(recursive: true);

      // ---------------------------------------------------------------
      // 1. Prebuilt runtime (download + checksum + unpack) unless present.
      // A removed engine builder is restored without replacing inference DLLs.
      // ---------------------------------------------------------------
      void runtimeProgress(int received) => report(
        isCancelled()
            ? Qwen3InstallPhase.preparing
            : Qwen3InstallPhase.downloadingRuntime,
        received: received,
        total: archive.sizeBytes,
        detail: 'runtime ${runtime.id} $architecture',
      );
      final inferenceReady = await _runtimeInferenceReady(runtimeDir);
      final builderReady =
          inferenceReady && await _runtimeBuilderReady(runtimeDir);
      if (!inferenceReady) {
        checkCancelled();
        await _stageRuntime(
          archive: archive,
          architecture: architecture,
          stagingRuntime: stagingRuntime,
          isCancelled: isCancelled,
          onProgress: runtimeProgress,
        );
        await runtimeDir.parent.create(recursive: true);
        if (await runtimeDir.exists()) await runtimeDir.delete(recursive: true);
        await stagingRuntime.rename(runtimeDir.path);
      } else if (!builderReady) {
        checkCancelled();
        await _stageRuntime(
          archive: archive,
          architecture: architecture,
          stagingRuntime: stagingRuntime,
          isCancelled: isCancelled,
          onProgress: runtimeProgress,
        );
        await _copyBuilderFiles(stagingRuntime, runtimeDir, isCancelled);
        if (!await _runtimeBuilderReady(runtimeDir)) {
          throw const Qwen3InstallException(
            'The Qwen3 engine builder could not be restored.',
          );
        }
      } else {
        report(Qwen3InstallPhase.preparing, detail: 'runtime already present');
      }
      checkCancelled();

      final runtimeExecutable = File(
        '${runtimeDir.path}${_sep()}qwen3-asr-native.exe',
      );
      final builderExecutable = File(
        '${runtimeDir.path}${_sep()}build-engine.exe',
      );
      if (!runtimeExecutable.existsSync() || !builderExecutable.existsSync()) {
        throw const Qwen3InstallException(
          'The Qwen3 runtime package is incomplete.',
        );
      }

      // ---------------------------------------------------------------
      // 2. Model runtime files and build inputs, with shared byte total.
      // ---------------------------------------------------------------
      final totalBytes = selectedFiles.fold<int>(
        0,
        (sum, file) => sum + file.sizeBytes,
      );
      var doneBytes = 0;
      for (final file in modelFiles) {
        checkCancelled();
        report(
          Qwen3InstallPhase.downloadingModel,
          received: doneBytes,
          total: totalBytes,
          detail: file.fileName,
        );
        final target = File('${stagingModel.path}${_sep()}${file.fileName}');
        await _materializeFile(
          file: file,
          target: target,
          localSource: _localModelFile(modelId, file.fileName),
          isCancelled: isCancelled,
          onBytes: (received) => report(
            Qwen3InstallPhase.downloadingModel,
            received: doneBytes + received,
            total: totalBytes,
            detail: file.fileName,
          ),
        );
        doneBytes += file.sizeBytes;
      }
      for (final file in buildFiles) {
        checkCancelled();
        report(
          Qwen3InstallPhase.downloadingModel,
          received: doneBytes,
          total: totalBytes,
          detail: file.fileName,
        );
        final target = File('${stagingBuild.path}${_sep()}${file.fileName}');
        await _materializeFile(
          file: file,
          target: target,
          localSource: _localBuildFile(modelId, file.fileName),
          isCancelled: isCancelled,
          onBytes: (received) => report(
            Qwen3InstallPhase.downloadingModel,
            received: doneBytes + received,
            total: totalBytes,
            detail: file.fileName,
          ),
        );
        doneBytes += file.sizeBytes;
      }
      checkCancelled();

      // ---------------------------------------------------------------
      // 3. Local TensorRT engine construction into a staging directory.
      // ---------------------------------------------------------------
      final encoderOnnx = File(
        '${stagingBuild.path}${_sep()}encoder-window.$precision.onnx',
      );
      final prefillOnnx = File('${stagingBuild.path}${_sep()}asr-prefill.onnx');
      if (!encoderOnnx.existsSync() || !prefillOnnx.existsSync()) {
        throw const Qwen3InstallException(
          'The Qwen3 build graph files are incomplete.',
        );
      }
      await _ensureOnnxDataAlias(encoderOnnx);
      await _ensureOnnxDataAlias(prefillOnnx);

      final encoderEngine = File(
        '${stagingEngines.path}${_sep()}encoder.engine',
      );
      final prefillEngine = File(
        '${stagingEngines.path}${_sep()}prefill.engine',
      );
      report(
        Qwen3InstallPhase.buildingEncoder,
        detail: '$architecture $precision',
      );
      await _runBuilder(
        executable: builderExecutable,
        workingDirectory: runtimeDir.path,
        arguments: [
          '--onnx',
          encoderOnnx.path,
          '--out',
          encoderEngine.path,
          '--max-frames',
          '${artifact.build.maxFrames}',
        ],
        cancellation: isCancelled,
        label: 'encoder engine build',
      );
      checkCancelled();
      if (!encoderEngine.existsSync() ||
          !File('${encoderEngine.path}.json').existsSync()) {
        throw const Qwen3InstallException(
          'build-engine did not produce the encoder engine.',
        );
      }

      report(
        Qwen3InstallPhase.buildingPrefill,
        detail: '$architecture ${runtime.tensorrt}',
      );
      await _runBuilder(
        executable: builderExecutable,
        workingDirectory: runtimeDir.path,
        arguments: [
          '--onnx',
          prefillOnnx.path,
          '--out',
          prefillEngine.path,
          '--max-seq',
          '${artifact.build.maxSeq}',
          '--opt-seq',
          '${artifact.build.optSeq}',
        ],
        cancellation: isCancelled,
        label: 'prefill engine build',
      );
      checkCancelled();
      if (!prefillEngine.existsSync() ||
          !File('${prefillEngine.path}.json').existsSync()) {
        throw const Qwen3InstallException(
          'build-engine did not produce the prefill engine.',
        );
      }

      report(Qwen3InstallPhase.verifying);
      // Atomically install the engine directory (replacing a stale build).
      await engineDir.parent.create(recursive: true);
      if (await engineDir.exists()) await engineDir.delete(recursive: true);
      await stagingEngines.rename(engineDir.path);

      final record = Qwen3InstalledRecord(
        modelId: modelId,
        runtimeId: runtime.id,
        tensorrtVersion: runtime.tensorrt,
        architecture: architecture,
        encoderPrecision: precision,
        profileId: artifact.build.id,
        engineDir: engineDir.path,
        runtimeDir: runtimeDir.path,
      );
      await File('${stagingModel.path}${_sep()}${paths.markerName}')
          .writeAsString(
            const JsonEncoder.withIndent('  ').convert(record.toJson()),
          );

      // Replace any stale bundle only now that everything else succeeded.
      if (await bundleDir.exists()) await bundleDir.delete(recursive: true);
      await bundleDir.parent.create(recursive: true);
      await stagingModel.rename(bundleDir.path);

      final installed = Qwen3InstalledBundle.read(bundleDir);
      if (installed == null) {
        throw const Qwen3InstallException(
          'The installed Qwen3 bundle failed its final verification.',
        );
      }
      report(Qwen3InstallPhase.ready, detail: 'ready');
      return Qwen3ModelState(
        kind: Qwen3ModelStateKind.ready,
        hardware: hardware,
        record: record,
      );
    } catch (error) {
      if (error is Qwen3InstallException) rethrow;
      throw Qwen3InstallException('Qwen3 installation failed: $error');
    } finally {
      // Staging is always disposable; try/catch keeps cleanup failures from
      // masking the real installation error on Windows file locks.
      try {
        if (await staging.exists()) await staging.delete(recursive: true);
      } catch (_) {}
    }
  }

  Future<void> delete(String modelId) => _locked(() async {
    Future<void> remove(String path) async {
      final dir = Directory(path);
      if (await dir.exists()) await dir.delete(recursive: true);
    }

    await remove(paths.bundleDir(modelId));
    await remove(paths.engineRootForModel(modelId));
  });

  Qwen3StorageUsage usage() {
    final sep = _sep();
    final modelBytes = <String, int>{};
    for (final model in manifest.models) {
      modelBytes[model.id] = _directoryBytes(paths.bundleDir(model.id));
    }
    final engineBytes = <String, int>{};
    final engineRoot = Directory('${paths.root}${sep}engines');
    if (engineRoot.existsSync()) {
      for (final item in engineRoot.listSync(followLinks: false)) {
        if (item is Directory) {
          engineBytes[_baseName(item.path)] = _directoryBytes(item.path);
        }
      }
    }
    var runtimeBytes = 0;
    var builderBytes = 0;
    final runtimeRoot = Directory('${paths.root}${sep}runtimes');
    if (runtimeRoot.existsSync()) {
      for (final item in runtimeRoot.listSync(
        recursive: true,
        followLinks: false,
      )) {
        if (item is! File) continue;
        final length = item.lengthSync();
        runtimeBytes += length;
        if (_isBuilderFile(item.path)) builderBytes += length;
      }
    }
    return Qwen3StorageUsage(
      modelBytesById: modelBytes,
      engineBytesById: engineBytes,
      totalModelBytes: modelBytes.values.fold(0, (sum, value) => sum + value),
      totalEngineBytes: engineBytes.values.fold(0, (sum, value) => sum + value),
      runtimeBytes: runtimeBytes,
      builderBytes: builderBytes,
      cacheBytes:
          _directoryBytes(paths.downloads) + _directoryBytes(paths.staging),
    );
  }

  /// Removes `build-engine.exe` and TensorRT builder resources for every
  /// installed runtime. Models, engines and inference DLLs are untouched.
  Future<int> deleteBuilderTools() => _locked(() async {
    if (!isWindows) return 0;
    final runtimeRoot = Directory('${paths.root}${_sep()}runtimes');
    if (!runtimeRoot.existsSync()) return 0;
    var freed = 0;
    for (final item in runtimeRoot.listSync(
      recursive: true,
      followLinks: false,
    )) {
      if (item is File && _isBuilderFile(item.path)) {
        final length = item.lengthSync();
        await item.delete();
        freed += length;
      }
    }
    return freed;
  });

  static int _directoryBytes(String path) {
    final dir = Directory(path);
    if (!dir.existsSync()) return 0;
    var total = 0;
    for (final item in dir.listSync(recursive: true, followLinks: false)) {
      if (item is File) total += item.lengthSync();
    }
    return total;
  }

  static String _baseName(String path) =>
      path.split(Platform.pathSeparator).last;

  static bool _isBuilderFile(String path) {
    final name = _baseName(path);
    return name == 'build-engine.exe' ||
        RegExp(r'^nvinfer_builder_resource_.*_11\.dll$').hasMatch(name);
  }

  bool _builderResourceExists(Directory runtimeDir) {
    if (!runtimeDir.existsSync()) return false;
    return runtimeDir
        .listSync(followLinks: false)
        .any(
          (item) =>
              item is File &&
              _baseName(item.path).startsWith('nvinfer_builder_resource_') &&
              _baseName(item.path).endsWith('_11.dll'),
        );
  }

  String? _localRuntimeDir(String architecture) {
    final root = _effectiveLocalRoot();
    if (root == null) return null;
    return '$root${_sep()}runtime${_sep()}${manifest.runtime.id}${_sep()}$architecture';
  }

  String? _localModelFile(String modelId, String fileName) {
    final root = _effectiveLocalRoot();
    if (root == null) return null;
    return '$root${_sep()}models${_sep()}$modelId${_sep()}$fileName';
  }

  String? _localBuildFile(String modelId, String fileName) {
    final root = _effectiveLocalRoot();
    if (root == null) return null;
    return '$root${_sep()}build${_sep()}$modelId${_sep()}$fileName';
  }

  Future<bool> _runtimeInferenceReady(Directory runtimeDir) async {
    final sep = _sep();
    return File('${runtimeDir.path}${sep}qwen3-asr-native.exe').existsSync() &&
        File('${runtimeDir.path}${sep}assets${sep}tokenizer.bin')
            .existsSync() &&
        File('${runtimeDir.path}${sep}assets${sep}mel.bin').existsSync();
  }

  Future<bool> _runtimeBuilderReady(Directory runtimeDir) async {
    if (!runtimeDir.existsSync() ||
        !await _runtimeInferenceReady(runtimeDir) ||
        !File('${runtimeDir.path}${_sep()}build-engine.exe').existsSync()) {
      return false;
    }
    return _builderResourceExists(runtimeDir);
  }

  Future<void> _stageRuntime({
    required Qwen3RuntimeArchive archive,
    required String architecture,
    required Directory stagingRuntime,
    required Qwen3CancelCheck isCancelled,
    required void Function(int received) onProgress,
  }) async {
    final sep = _sep();
    final localDir = _localRuntimeDir(architecture);
    if (localDir != null && await _runtimeBuilderReady(Directory(localDir))) {
      await _copyDirectory(Directory(localDir), stagingRuntime, isCancelled);
    } else {
      final zip = File(
        '${paths.downloads}$sep${Uri.parse(archive.url).pathSegments.last}',
      );
      await Directory(paths.downloads).create(recursive: true);
      await _ensureRemoteFile(
        url: archive.url,
        target: zip,
        expectedSize: archive.sizeBytes,
        expectedSha256: archive.sha256,
        isCancelled: isCancelled,
        onBytes: onProgress,
      );
      await stagingRuntime.create(recursive: true);
      await _extractZip(zip, stagingRuntime, isCancelled);
    }
    if (!await _runtimeBuilderReady(stagingRuntime)) {
      throw const Qwen3InstallException(
        'The Qwen3 runtime archive did not contain the expected executables, '
        'engine builder and assets.',
      );
    }
  }

  Future<void> _copyBuilderFiles(
    Directory stagingRuntime,
    Directory runtimeDir,
    Qwen3CancelCheck isCancelled,
  ) async {
    await runtimeDir.create(recursive: true);
    for (final item in stagingRuntime.listSync(followLinks: false)) {
      if (isCancelled()) {
        throw const Qwen3InstallException('Installation cancelled.');
      }
      if (item is! File || !_isBuilderFile(item.path)) continue;
      await item.copy('${runtimeDir.path}${_sep()}${_baseName(item.path)}');
    }
  }

  Future<void> _materializeFile({
    required Qwen3ArtifactFile file,
    required File target,
    required String? localSource,
    required Qwen3CancelCheck isCancelled,
    required void Function(int received) onBytes,
  }) async {
    if (await target.exists() &&
        await target.length() == file.sizeBytes &&
        await _sha256File(target) == file.sha256) {
      onBytes(file.sizeBytes);
      return;
    }
    final local = localSource == null ? null : File(localSource);
    if (local != null && await local.exists()) {
      if (await local.length() != file.sizeBytes) {
        throw Qwen3InstallException(
          'Local source for ${file.fileName} has the wrong size.',
        );
      }
      await target.parent.create(recursive: true);
      final part = File('${target.path}.part');
      if (await part.exists()) await part.delete();
      await local.copy(part.path);
      final digest = await _sha256File(part);
      if (digest != file.sha256) {
        await part.delete();
        throw Qwen3InstallException(
          'Local source for ${file.fileName} does not match the pinned '
          'SHA-256.',
        );
      }
      if (await target.exists()) await target.delete();
      await part.rename(target.path);
      onBytes(file.sizeBytes);
      return;
    }
    await _ensureRemoteFile(
      url: file.url,
      target: target,
      expectedSize: file.sizeBytes,
      expectedSha256: file.sha256,
      isCancelled: isCancelled,
      onBytes: onBytes,
    );
  }

  Future<void> _ensureRemoteFile({
    required String url,
    required File target,
    required int expectedSize,
    required String expectedSha256,
    required Qwen3CancelCheck isCancelled,
    required void Function(int received) onBytes,
  }) async {
    await target.parent.create(recursive: true);
    if (await target.exists()) {
      if (await target.length() == expectedSize &&
          await _sha256File(target) == expectedSha256) {
        onBytes(expectedSize);
        return;
      }
      await target.delete();
    }
    final partial = File('${target.path}.part');
    await ProxySettings.ensureSystemProxy();
    final client = ProxySettings.createClient();
    try {
      var start = await partial.exists() ? await partial.length() : 0;
      if (start > expectedSize) {
        await partial.delete();
        start = 0;
      }
      if (start == expectedSize) {
        onBytes(start);
      } else {
        while (true) {
          if (isCancelled()) {
            throw const Qwen3InstallException('Installation cancelled.');
          }
          final request = await client.getUrl(Uri.parse(source.rewrite(url)));
          request.headers.set(HttpHeaders.userAgentHeader, 'PocketASR');
          if (start > 0) {
            request.headers.set(HttpHeaders.rangeHeader, 'bytes=$start-');
          }
          final response = await request.close();
          if (start > 0 && response.statusCode == HttpStatus.ok) {
            await response.drain<void>();
            await partial.delete();
            start = 0;
            onBytes(0);
            continue;
          }
          if (response.statusCode == HttpStatus.partialContent) {
            final served = _rangeStart(
              response.headers.value(HttpHeaders.contentRangeHeader),
            );
            if (served != start) {
              await response.drain<void>();
              await partial.delete();
              start = 0;
              onBytes(0);
              continue;
            }
          } else if (response.statusCode != HttpStatus.ok) {
            throw Qwen3InstallException(
              'Download failed for ${target.uri.pathSegments.last}: '
              'HTTP ${response.statusCode}.',
            );
          }
          var written = start;
          final sink = partial.openWrite(
            mode: start > 0 ? FileMode.append : FileMode.write,
          );
          try {
            await for (final chunk in response) {
              if (isCancelled()) {
                throw const Qwen3InstallException('Installation cancelled.');
              }
              sink.add(chunk);
              written += chunk.length;
              if (written > expectedSize) {
                throw Qwen3InstallException(
                  'Download for ${target.uri.pathSegments.last} exceeded its '
                  'expected size.',
                );
              }
              onBytes(written);
            }
          } finally {
            await sink.close();
          }
          break;
        }
      }
    } finally {
      client.close(force: true);
    }
    if (await partial.length() != expectedSize) {
      throw Qwen3InstallException(
        'Download for ${target.uri.pathSegments.last} is incomplete.',
      );
    }
    final digest = await _sha256File(partial);
    if (digest != expectedSha256) {
      await partial.delete();
      throw Qwen3InstallException(
        'Checksum mismatch for ${target.uri.pathSegments.last}; the download '
        'was discarded.',
      );
    }
    if (await target.exists()) await target.delete();
    await partial.rename(target.path);
  }

  Future<void> _extractZip(
    File zip,
    Directory destination,
    Qwen3CancelCheck isCancelled,
  ) async {
    if (isCancelled()) {
      throw const Qwen3InstallException('Installation cancelled.');
    }
    const script =
        r'Expand-Archive -LiteralPath $args[0] -DestinationPath $args[1] -Force';
    // Windows PowerShell is part of Windows 10/11 and resolves its own built-in
    // Expand-Archive without downloading anything. Paths are separate argv
    // entries, never interpolated into the script.
    final process = await Process.start('powershell.exe', [
      '-NoProfile',
      '-NonInteractive',
      '-Command',
      script,
      zip.path,
      destination.path,
    ], runInShell: false);
    final errors = StringBuffer();
    final errorDone = process.stderr
        .transform(const Utf8Decoder(allowMalformed: true))
        .listen((chunk) {
          if (errors.length < 8192) errors.write(chunk);
        })
        .asFuture<void>();
    final outputDone = process.stdout.drain<void>();
    var cancelled = false;
    final timer = Timer.periodic(const Duration(milliseconds: 150), (_) {
      if (isCancelled()) {
        cancelled = true;
        process.kill();
      }
    });
    try {
      final code = await process.exitCode;
      await outputDone;
      await errorDone;
      if (cancelled || isCancelled()) {
        throw const Qwen3InstallException('Installation cancelled.');
      }
      if (code != 0) {
        throw Qwen3InstallException(
          'Could not extract the Qwen3 runtime archive: '
          '${errors.toString().trim()}',
        );
      }
    } finally {
      timer.cancel();
    }
  }

  Future<void> _runBuilder({
    required File executable,
    required String workingDirectory,
    required List<String> arguments,
    required Qwen3CancelCheck cancellation,
    required String label,
  }) async {
    if (cancellation()) {
      throw const Qwen3InstallException('Installation cancelled.');
    }
    final process = await Process.start(
      executable.path,
      arguments,
      workingDirectory: workingDirectory,
      runInShell: false,
    );
    final output = StringBuffer();
    final errors = StringBuffer();
    final stdoutDone = process.stdout
        .transform(const Utf8Decoder(allowMalformed: true))
        .listen((chunk) {
          if (output.length < 8192) output.write(chunk);
        })
        .asFuture<void>();
    final stderrDone = process.stderr
        .transform(const Utf8Decoder(allowMalformed: true))
        .listen((chunk) {
          if (errors.length < 8192) errors.write(chunk);
        })
        .asFuture<void>();
    var cancelled = false;
    final timer = Timer.periodic(const Duration(milliseconds: 150), (_) {
      if (cancellation()) {
        cancelled = true;
        process.kill();
      }
    });
    try {
      final code = await process.exitCode;
      await stdoutDone;
      await stderrDone;
      if (cancelled || cancellation()) {
        throw const Qwen3InstallException('Installation cancelled.');
      }
      if (code != 0) {
        final message = errors.toString().trim().isNotEmpty
            ? errors.toString().trim()
            : output.toString().trim();
        throw Qwen3InstallException(
          'The $label failed (exit $code)'
          '${message.isEmpty ? '.' : ': $message'}',
        );
      }
    } finally {
      timer.cancel();
    }
  }

  /// HF's historical encoder ONNX files reference `-win.onnx.data` while the
  /// repository publishes the same bytes without that segment. Copy (only when
  /// the graph actually asks for another sibling name) before invoking TRT.
  Future<void> _ensureOnnxDataAlias(File onnx) async {
    final bytes = await onnx.readAsBytes();
    final text = latin1.decode(bytes, allowInvalid: true);
    final references = RegExp(r'''[A-Za-z0-9_./-]+\.onnx\.data''')
        .allMatches(text)
        .map((match) => match.group(0)!)
        .toSet();
    if (references.isEmpty) return;
    final data = File('${onnx.path}.data');
    if (!await data.exists()) return;
    final dir = onnx.parent.path;
    for (final reference in references) {
      final base = reference.split('/').last;
      if (base.contains('..') || base.contains('\\')) continue;
      final alias = File('$dir${_sep()}$base');
      if (!await alias.exists()) await data.copy(alias.path);
    }
  }

  Future<void> _copyDirectory(
    Directory source,
    Directory destination,
    Qwen3CancelCheck isCancelled,
  ) async {
    await destination.create(recursive: true);
    await for (final item in source.list(recursive: true, followLinks: false)) {
      if (isCancelled()) {
        throw const Qwen3InstallException('Installation cancelled.');
      }
      final relative = item.path.substring(source.path.length + 1);
      final target = '${destination.path}${_sep()}$relative';
      if (item is Directory) {
        await Directory(target).create(recursive: true);
      } else if (item is File) {
        await Directory(File(target).parent.path).create(recursive: true);
        await item.copy(target);
      }
    }
  }

  static Future<String> _sha256File(File file) async {
    final digest = await sha256.bind(file.openRead()).first;
    return digest.toString();
  }

  static int? _rangeStart(String? contentRange) {
    final match = RegExp(r'^bytes (\d+)-').firstMatch(contentRange ?? '');
    return match == null ? null : int.parse(match.group(1)!);
  }
}
