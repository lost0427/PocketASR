import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart' show AssetBundle, rootBundle;

/// Shipped Windows installer manifest for the TensorRT Qwen3 ports.
///
/// Every URL is pinned to an immutable upstream tag or commit and every file
/// carries its exact size and SHA-256. This asset is never fetched from the
/// network; updating a runtime or model is an application change.
const String qwen3ManifestAsset = 'assets/qwen3_tensorrt_manifest.json';

class Qwen3Manifest {
  const Qwen3Manifest({
    required this.schemaVersion,
    required this.runtime,
    required this.models,
  });

  factory Qwen3Manifest.fromJsonString(String source) {
    final root = jsonDecode(source);
    if (root is! Map) {
      throw const FormatException('Qwen3 manifest root must be an object');
    }
    final schema = root['schemaVersion'];
    if (schema != 1) {
      throw FormatException('Unsupported Qwen3 manifest schema $schema');
    }
    final runtime = Qwen3RuntimeRelease.fromJson(
      (root['runtime'] as Map).cast<String, Object?>(),
    );
    final rawModels = root['models'];
    if (rawModels is! List) {
      throw const FormatException('Qwen3 manifest needs a models list');
    }
    return Qwen3Manifest(
      schemaVersion: 1,
      runtime: runtime,
      models: [
        for (final model in rawModels)
          Qwen3ModelArtifact.fromJson(
            (model as Map).cast<String, Object?>(),
            runtime,
          ),
      ],
    );
  }

  final int schemaVersion;
  final Qwen3RuntimeRelease runtime;
  final List<Qwen3ModelArtifact> models;

  Qwen3ModelArtifact model(String id) {
    for (final model in models) {
      if (model.id == id) return model;
    }
    throw StateError('Qwen3 model "$id" is not in the shipped manifest');
  }
}

class Qwen3RuntimeRelease {
  const Qwen3RuntimeRelease({
    required this.id,
    required this.tensorrt,
    required this.cuda,
    required this.adapterProtocol,
    required this.minVramBytes,
    required this.architectures,
  });

  factory Qwen3RuntimeRelease.fromJson(Map<String, Object?> json) {
    final architectureRows = json['architectures'];
    if (architectureRows is! Map) {
      throw const FormatException('Qwen3 runtime needs architectures');
    }
    return Qwen3RuntimeRelease(
      id: _requiredString(json, 'id'),
      tensorrt: _requiredString(json, 'tensorrt'),
      cuda: _requiredString(json, 'cuda'),
      adapterProtocol: _requiredInt(json, 'adapterProtocol'),
      minVramBytes: _requiredInt(json, 'minVramBytes'),
      architectures: {
        for (final entry in architectureRows.entries)
          entry.key.toString(): Qwen3RuntimeArchive.fromJson(
            (entry.value as Map).cast<String, Object?>(),
          ),
      },
    );
  }

  final String id;
  final String tensorrt;
  final String cuda;
  final int adapterProtocol;
  final int minVramBytes;
  final Map<String, Qwen3RuntimeArchive> architectures;

  Qwen3RuntimeArchive archiveFor(String architecture) {
    final archive = architectures[architecture];
    if (archive == null) {
      throw StateError(
        'The Qwen3 runtime does not publish a build for $architecture',
      );
    }
    return archive;
  }
}

class Qwen3RuntimeArchive {
  const Qwen3RuntimeArchive({
    required this.url,
    required this.sizeBytes,
    required this.sha256,
  });

  factory Qwen3RuntimeArchive.fromJson(Map<String, Object?> json) =>
      Qwen3RuntimeArchive(
        url: _requiredString(json, 'url'),
        sizeBytes: _requiredInt(json, 'sizeBytes'),
        sha256: _requiredSha256(json, 'sha256'),
      );

  final String url;
  final int sizeBytes;
  final String sha256;
}

class Qwen3BuildProfile {
  const Qwen3BuildProfile({
    required this.maxFrames,
    required this.maxSeq,
    required this.optSeq,
  });

  factory Qwen3BuildProfile.fromJson(Map<String, Object?> json) =>
      Qwen3BuildProfile(
        maxFrames: _requiredInt(json, 'maxFrames'),
        maxSeq: _requiredInt(json, 'maxSeq'),
        optSeq: _requiredInt(json, 'optSeq'),
      );

  final int maxFrames;
  final int maxSeq;
  final int optSeq;

  /// Identity of the generated engine. A change to any value rebuilds it.
  String get id => 'f$maxFrames-s$maxSeq-o$optSeq';
}

class Qwen3ArtifactFile {
  const Qwen3ArtifactFile({
    required this.role,
    required this.sourceName,
    required this.fileName,
    required this.url,
    required this.sizeBytes,
    required this.sha256,
    this.encoderPrecision,
  });

  factory Qwen3ArtifactFile.fromJson(
    Map<String, Object?> json,
    String modelId,
  ) {
    final fileName = _requiredString(json, 'fileName');
    final sourceName = _requiredString(json, 'sourceName');
    for (final name in [fileName, sourceName]) {
      if (name.contains('/') ||
          name.contains('\\') ||
          name.contains('..') ||
          name.isEmpty) {
        throw FormatException('Qwen3 model "$modelId" has unsafe file "$name"');
      }
    }
    return Qwen3ArtifactFile(
      role: _requiredString(json, 'role'),
      sourceName: sourceName,
      fileName: fileName,
      url: _requiredString(json, 'url'),
      sizeBytes: _requiredInt(json, 'sizeBytes'),
      sha256: _requiredSha256(json, 'sha256'),
      encoderPrecision: _optionalString(json, 'encoderPrecision'),
    );
  }

  /// One of `model-runtime`, `encoder-onnx`, or `prefill-onnx`.
  final String role;
  final String sourceName;
  final String fileName;
  final String url;
  final int sizeBytes;
  final String sha256;
  final String? encoderPrecision;

  bool get isRuntime => role == 'model-runtime';
  bool get isBuildInput => !isRuntime;
}

class Qwen3ModelArtifact {
  const Qwen3ModelArtifact({
    required this.id,
    required this.displayName,
    required this.parameters,
    required this.build,
    required this.files,
    required this.runtimeId,
    required this.tensorrtVersion,
  });

  factory Qwen3ModelArtifact.fromJson(
    Map<String, Object?> json,
    Qwen3RuntimeRelease runtime,
  ) {
    final id = _requiredString(json, 'id');
    final rawFiles = json['files'];
    if (rawFiles is! List) {
      throw FormatException('Qwen3 model "$id" needs files');
    }
    return Qwen3ModelArtifact(
      id: id,
      displayName: _requiredString(json, 'displayName'),
      parameters: _requiredInt(json, 'parameters'),
      build: Qwen3BuildProfile.fromJson(
        (json['build'] as Map).cast<String, Object?>(),
      ),
      files: [
        for (final file in rawFiles)
          Qwen3ArtifactFile.fromJson((file as Map).cast<String, Object?>(), id),
      ],
      runtimeId: runtime.id,
      tensorrtVersion: runtime.tensorrt,
    );
  }

  final String id;
  final String displayName;
  final int parameters;
  final Qwen3BuildProfile build;
  final List<Qwen3ArtifactFile> files;
  final String runtimeId;
  final String tensorrtVersion;

  /// Files needed for one architecture: runtime weights, the matching encoder
  /// precision, and the published prefill graph.
  List<Qwen3ArtifactFile> filesFor(String encoderPrecision) => [
    for (final file in files)
      if (file.role == 'model-runtime' ||
          file.role == 'prefill-onnx' ||
          (file.role == 'encoder-onnx' &&
              file.encoderPrecision == encoderPrecision))
        file,
  ];

  List<Qwen3ArtifactFile> get runtimeFiles => [
    for (final file in files)
      if (file.isRuntime) file,
  ];
}

Future<Qwen3Manifest> loadQwen3Manifest({
  AssetBundle? bundle,
  String asset = qwen3ManifestAsset,
}) async {
  final source = await (bundle ?? rootBundle).loadString(asset);
  return Qwen3Manifest.fromJsonString(source);
}

/// Directory layout shared by the installer and the native sidecar.
///
/// Models stay in the regular `<support>/models/<entry id>` store so existing
/// model pickers and deletion keep working. Shared runtimes and per-model
/// engines live under `<support>/qwen3-tensorrt`.
class Qwen3Paths {
  Qwen3Paths(String supportDirectory) : support = Directory(supportDirectory);

  final Directory support;

  String get _sep => Platform.pathSeparator;

  static Qwen3Paths fromModelBundle(String primaryModelPath) {
    // <support>/models/<id>/model.safetensors
    final bundle = File(primaryModelPath).parent;
    final models = bundle.parent;
    return Qwen3Paths(models.parent.path);
  }

  String get root => '${support.path}${_sep}qwen3-tensorrt';
  String get downloads => '$root${_sep}downloads';
  String get staging => '$root${_sep}staging';
  String get bundles => '${support.path}${_sep}models';

  String bundleDir(String modelId) => '$bundles$_sep$modelId';

  String runtimeDir(String runtimeId, String architecture) =>
      '$root${_sep}runtimes$_sep$runtimeId$_sep$architecture';

  String engineDir({
    required String modelId,
    required String runtimeId,
    required String tensorrtVersion,
    required String architecture,
    required String encoderPrecision,
    required String profileId,
  }) =>
      '$root${_sep}engines$_sep$modelId$_sep'
      '$runtimeId-trt$tensorrtVersion-$architecture-$encoderPrecision-$profileId';

  String engineRootForModel(String modelId) =>
      '$root${_sep}engines$_sep$modelId';

  String get markerName => '.pocketasr-qwen3.json';
}

/// Written into a bundle only after every downloaded file and both engines are
/// verified. Its absence means the bundle is not runnable.
class Qwen3InstalledRecord {
  const Qwen3InstalledRecord({
    required this.modelId,
    required this.runtimeId,
    required this.tensorrtVersion,
    required this.architecture,
    required this.encoderPrecision,
    required this.profileId,
    required this.engineDir,
    required this.runtimeDir,
  });

  factory Qwen3InstalledRecord.fromJson(Map<String, Object?> json) =>
      Qwen3InstalledRecord(
        modelId: _requiredString(json, 'modelId'),
        runtimeId: _requiredString(json, 'runtimeId'),
        tensorrtVersion: _requiredString(json, 'tensorrtVersion'),
        architecture: _requiredString(json, 'architecture'),
        encoderPrecision: _requiredString(json, 'encoderPrecision'),
        profileId: _requiredString(json, 'profileId'),
        engineDir: _requiredString(json, 'engineDir'),
        runtimeDir: _requiredString(json, 'runtimeDir'),
      );

  final String modelId;
  final String runtimeId;
  final String tensorrtVersion;
  final String architecture;
  final String encoderPrecision;
  final String profileId;
  final String engineDir;
  final String runtimeDir;

  Map<String, Object?> toJson() => {
    'modelId': modelId,
    'runtimeId': runtimeId,
    'tensorrtVersion': tensorrtVersion,
    'architecture': architecture,
    'encoderPrecision': encoderPrecision,
    'profileId': profileId,
    'engineDir': engineDir,
    'runtimeDir': runtimeDir,
  };

  Qwen3InstalledRecord copyWith({String? engineDir, String? runtimeDir}) =>
      Qwen3InstalledRecord(
        modelId: modelId,
        runtimeId: runtimeId,
        tensorrtVersion: tensorrtVersion,
        architecture: architecture,
        encoderPrecision: encoderPrecision,
        profileId: profileId,
        engineDir: engineDir ?? this.engineDir,
        runtimeDir: runtimeDir ?? this.runtimeDir,
      );
}

class Qwen3InstalledBundle {
  const Qwen3InstalledBundle({required this.bundleDir, required this.record});

  final Directory bundleDir;
  final Qwen3InstalledRecord record;

  String get runtimeDir => record.runtimeDir;
  String get engineDir => record.engineDir;
  String get nativeExecutable =>
      '$runtimeDir${Platform.pathSeparator}qwen3-asr-native.exe';
  String get assetsDir => '$runtimeDir${Platform.pathSeparator}assets';
  String get encoderEngine =>
      '$engineDir${Platform.pathSeparator}encoder.engine';
  String get prefillEngine =>
      '$engineDir${Platform.pathSeparator}prefill.engine';

  /// Returns null unless the marker exists and every runnable artifact it names
  /// is still present. Generated engines are verified by their sidecar JSON.
  static Qwen3InstalledBundle? read(Directory bundleDir) {
    final marker = File(
      '${bundleDir.path}${Platform.pathSeparator}.pocketasr-qwen3.json',
    );
    if (!marker.existsSync()) return null;
    try {
      final record = Qwen3InstalledRecord.fromJson(
        (jsonDecode(marker.readAsStringSync()) as Map).cast<String, Object?>(),
      );
      final bundle = Qwen3InstalledBundle(bundleDir: bundleDir, record: record);
      bool present(String path) => File(path).existsSync();
      if (!present(bundle.nativeExecutable) ||
          !present(bundle.encoderEngine) ||
          !present('${bundle.encoderEngine}.json') ||
          !present(bundle.prefillEngine) ||
          !present('${bundle.prefillEngine}.json') ||
          !Directory(bundle.assetsDir).existsSync()) {
        return null;
      }
      return bundle;
    } catch (_) {
      return null;
    }
  }
}

String _requiredString(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is! String || value.isEmpty) {
    throw FormatException('Qwen3 manifest needs non-empty "$key"');
  }
  return value;
}

String? _optionalString(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value == null) return null;
  if (value is! String || value.isEmpty) {
    throw FormatException('Qwen3 manifest "$key" must be a non-empty string');
  }
  return value;
}

int _requiredInt(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is! int || value <= 0) {
    throw FormatException('Qwen3 manifest needs positive integer "$key"');
  }
  return value;
}

String _requiredSha256(Map<String, Object?> json, String key) {
  final value = _requiredString(json, key).toLowerCase();
  if (!RegExp(r'^[0-9a-f]{64}$').hasMatch(value)) {
    throw FormatException('Qwen3 manifest "$key" is not a SHA-256');
  }
  return value;
}
