import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'asr_engine.dart';
import 'qwen3/qwen3_hardware.dart';
import 'qwen3/qwen3_manifest.dart';

/// Windows-only Qwen3-ASR W4A16 INT4 adapter backed by the prebuilt native
/// TensorRT sidecar from Qwen3-ASR-TensorRT.
///
/// The sidecar is started with `--serve` on a random loopback port. One model
/// process stays resident for the whole task (and is reused between tasks until
/// the idle timeout or a model switch). Requests are serialized; the current
/// native server has no batch endpoint and a second process would duplicate
/// the GPU weights.
class Qwen3TensorRtEngine implements JobScopedAsrEngine, CancellableAsrEngine {
  Qwen3TensorRtEngine({
    this.hardwareProbe = const NvidiaSmiHardwareProbe(),
    Future<Qwen3Manifest> Function()? manifestLoader,
    this.idleUnloadDelay = const Duration(minutes: 3),
    this.startupTimeout = const Duration(seconds: 120),
    this.requestTimeout = const Duration(minutes: 5),
    bool? isWindows,
  }) : _manifestLoader = manifestLoader ?? loadQwen3Manifest,
       _isWindows = isWindows ?? Platform.isWindows;

  static const String engineId = 'qwen3-tensorrt';

  final Qwen3HardwareProbe hardwareProbe;
  final Future<Qwen3Manifest> Function() _manifestLoader;
  final Duration idleUnloadDelay;
  final Duration startupTimeout;
  final Duration requestTimeout;
  final bool _isWindows;

  Qwen3Manifest? _manifest;
  Process? _process;
  int? _port;
  String? _loadedKey;
  HttpClient? _client;
  Timer? _idleTimer;
  bool _cancelRequested = false;
  bool _disposed = false;
  int? _processExitCode;
  Completer<int>? _processExit;
  final List<String> _errorLines = [];

  Completer<void>? _jobLock;
  Completer<void>? _activeJobRelease;

  @override
  String get id => engineId;

  Future<Qwen3Manifest> _manifestAsync() async =>
      _manifest ??= await _manifestLoader();

  Future<Qwen3Hardware> _probe() async {
    if (!_isWindows) {
      return const Qwen3Hardware.ineligible(
        'Qwen3 TensorRT is available on Windows only.',
      );
    }
    final manifest = await _manifestAsync();
    return hardwareProbe.detect(minVramBytes: manifest.runtime.minVramBytes);
  }

  @override
  Future<List<Backend>> availableBackends() async {
    final hardware = await _probe();
    return hardware.eligible ? const [Backend.cuda] : const [];
  }

  @override
  Future<EngineCapabilities> capabilities() async {
    final hardware = await _probe();
    return EngineCapabilities(
      available: hardware.eligible,
      backends: hardware.eligible ? const {Backend.cuda} : const {},
      supportsVad: false,
      unavailableReason: hardware.eligible ? null : hardware.reason,
    );
  }

  @override
  Future<void> load(EngineModelSpec spec, Backend backend) async {
    _throwIfDisposed();
    await _ensureLoaded(spec, backend);
  }

  @override
  Future<void> beginJob(EngineModelSpec spec, Backend backend) async {
    _throwIfDisposed();
    // Acquire the job lock. `while` re-checks after every wake-up so two
    // waiters cannot both enter after the previous job releases its lock.
    while (_jobLock != null) {
      await _jobLock!.future;
    }
    final lock = Completer<void>();
    _jobLock = lock;
    _activeJobRelease = lock;
    _cancelRequested = false;
    _idleTimer?.cancel();
    try {
      await _ensureLoaded(spec, backend);
    } catch (_) {
      _finishJobLock(lock);
      rethrow;
    }
  }

  @override
  Future<void> endJob() async {
    final lock = _activeJobRelease;
    if (lock == null) return;
    _finishJobLock(lock);
  }

  void _finishJobLock(Completer<void> lock) {
    if (_activeJobRelease != lock) return;
    _activeJobRelease = null;
    _jobLock = null;
    if (!lock.isCompleted) lock.complete();
    _scheduleIdleUnload();
  }

  void _scheduleIdleUnload() {
    _idleTimer?.cancel();
    if (_disposed || _process == null || _jobLock != null) return;
    _idleTimer = Timer(idleUnloadDelay, () {
      if (_jobLock == null && !_disposed) {
        unawaited(_stopProcess());
      }
    });
  }

  Future<void> _ensureLoaded(EngineModelSpec spec, Backend backend) async {
    if (backend != Backend.cuda) {
      throw const EngineUnavailableException(
        'Qwen3 TensorRT requires the CUDA backend.',
      );
    }
    if (!_isWindows) {
      throw const EngineUnavailableException(
        'Qwen3 TensorRT is available on Windows only.',
      );
    }
    final manifest = await _manifestAsync();
    final hardware = await _probe();
    if (!hardware.eligible) {
      throw EngineUnavailableException(hardware.reason);
    }
    final bundleDir = File(spec.path).parent;
    final installed = Qwen3InstalledBundle.read(bundleDir);
    if (installed == null) {
      throw const EngineUnavailableException(
        'The Qwen3 model is not fully installed. Download it again from the '
        'Models page.',
      );
    }
    final record = installed.record;
    final model = manifest.model(record.modelId);
    if (record.runtimeId != manifest.runtime.id ||
        record.tensorrtVersion != manifest.runtime.tensorrt ||
        record.architecture != hardware.architecture ||
        record.encoderPrecision != hardware.encoderPrecision ||
        record.profileId != model.build.id) {
      throw const EngineUnavailableException(
        'The installed Qwen3 engine does not match this GPU or runtime. '
        'Rebuild it from the Models page.',
      );
    }
    final canonicalBundle = Directory(
      Qwen3Paths.fromModelBundle(spec.path).bundleDir(record.modelId),
    ).path;
    if (bundleDir.path != canonicalBundle) {
      throw const EngineUnavailableException(
        'The Qwen3 model is not in the managed model directory.',
      );
    }
    final key =
        '${bundleDir.path}|${record.runtimeDir}|${record.engineDir}|'
        '${record.profileId}';
    if (_loadedKey == key &&
        _process != null &&
        _processExitCode == null &&
        _port != null) {
      return;
    }
    await _stopProcess();
    _cancelRequested = false;
    await _startProcess(installed);
    _loadedKey = key;
  }

  Future<void> _startProcess(Qwen3InstalledBundle bundle) async {
    final executable = File(bundle.nativeExecutable);
    if (!await executable.exists()) {
      throw const EngineUnavailableException(
        'The Qwen3 native runtime is missing. Reinstall the model.',
      );
    }
    final port = await _pickLoopbackPort();
    final errorTail = <String>[];
    _errorLines.clear();
    final ready = Completer<void>();
    final exit = Completer<int>();
    final process = await Process.start(
      executable.path,
      [
        '--model',
        bundle.bundleDir.path,
        '--encoder',
        bundle.encoderEngine,
        '--decoder',
        bundle.prefillEngine,
        '--assets',
        bundle.assetsDir,
        '--serve',
        '--host',
        '127.0.0.1',
        '--port',
        '$port',
        '--max-cache',
        '512',
        '--max-new-tokens',
        '1024',
      ],
      workingDirectory: bundle.runtimeDir,
      runInShell: false,
    );
    _process = process;
    _port = port;
    _processExitCode = null;
    _processExit = exit;

    process.stdout
        .transform(const Utf8Decoder(allowMalformed: true))
        .listen((_) {}, onError: (_) {});
    var pendingError = '';
    process.stderr.transform(const Utf8Decoder(allowMalformed: true)).listen((
      chunk,
    ) {
      pendingError += chunk;
      final lines = pendingError.split('\n');
      pendingError = lines.removeLast();
      for (final line in lines) {
        final trimmed = line.trim();
        if (trimmed.isEmpty) continue;
        _errorLines.add(trimmed);
        errorTail.add(trimmed);
        if (errorTail.length > 40) errorTail.removeAt(0);
        if (trimmed.contains('listening on http://') && !ready.isCompleted) {
          ready.complete();
        }
      }
    }, onError: (_) {});

    unawaited(
      process.exitCode.then((code) {
        if (identical(_process, process)) {
          _processExitCode = code;
        }
        if (!exit.isCompleted) exit.complete(code);
        if (!ready.isCompleted) {
          ready.completeError(
            EngineUnavailableException(
              'Qwen3 native runtime exited during startup (exit $code)'
              '${errorTail.isEmpty ? '.' : ': ${errorTail.join(' ')}'}',
            ),
          );
        }
      }),
    );

    try {
      await Future.any<void>([
        ready.future,
        exit.future.then<void>((code) {
          throw EngineUnavailableException(
            'Qwen3 native runtime exited during startup (exit $code)'
            '${errorTail.isEmpty ? '.' : ': ${errorTail.join(' ')}'}',
          );
        }),
      ]).timeout(
        startupTimeout,
        onTimeout: () => throw const EngineUnavailableException(
          'Qwen3 native runtime did not finish loading the model in time.',
        ),
      );
      // The runtime prints its listening line just before entering accept();
      // wait until the loopback socket actually accepts a connection.
      if (!await _waitForPort(port, process)) {
        throw EngineUnavailableException(
          'Qwen3 native runtime did not open its local endpoint'
          '${errorTail.isEmpty ? '.' : ': ${errorTail.join(' ')}'}',
        );
      }
      final client = HttpClient()
        ..findProxy = ((_) => 'DIRECT')
        ..connectionTimeout = const Duration(seconds: 10);
      _client = client;
    } catch (_) {
      await _stopProcess();
      rethrow;
    }
  }

  Future<bool> _waitForPort(int port, Process process) async {
    for (var attempt = 0; attempt < 40; attempt++) {
      if (_processExitCode != null || !identical(_process, process)) {
        return false;
      }
      try {
        final socket = await Socket.connect(
          InternetAddress.loopbackIPv4,
          port,
          timeout: const Duration(milliseconds: 200),
        );
        socket.destroy();
        return true;
      } catch (_) {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      }
    }
    return false;
  }

  Future<int> _pickLoopbackPort() async {
    final socket = await ServerSocket.bind(
      InternetAddress.loopbackIPv4,
      0,
      shared: false,
    );
    final port = socket.port;
    await socket.close();
    return port;
  }

  @override
  Stream<TranscribeProgress> transcribe(TranscribeRequest request) async* {
    _throwIfDisposed();
    final started = Stopwatch()..start();
    if (_cancelRequested) {
      throw const EngineCancelledException('Qwen3 transcription cancelled.');
    }
    final process = _process;
    final port = _port;
    final client = _client;
    if (process == null ||
        _processExitCode != null ||
        port == null ||
        client == null) {
      throw const EngineUnavailableException('The Qwen3 model is not loaded.');
    }
    if (request.backend != Backend.cuda) {
      throw const EngineUnavailableException(
        'Qwen3 TensorRT requires the CUDA backend.',
      );
    }
    final language = _nativeLanguage(request.language);
    try {
      final audio = await File(request.audioPath).readAsBytes();
      if (_cancelRequested) {
        throw const EngineCancelledException('Qwen3 transcription cancelled.');
      }
      final uri = Uri(
        scheme: 'http',
        host: '127.0.0.1',
        port: port,
        path: '/v1/transcribe',
        queryParameters: language == null ? null : {'language': language},
      );
      final httpRequest = await client.postUrl(uri);
      httpRequest.headers.contentType = ContentType('audio', 'wav');
      httpRequest.headers.set(HttpHeaders.userAgentHeader, 'PocketASR');
      httpRequest.contentLength = audio.length;
      httpRequest.add(audio);
      final response = await httpRequest.close().timeout(requestTimeout);
      final body = await utf8.decodeStream(response).timeout(requestTimeout);
      if (_cancelRequested) {
        throw const EngineCancelledException('Qwen3 transcription cancelled.');
      }
      final decoded = jsonDecode(body);
      if (response.statusCode != HttpStatus.ok) {
        final message = decoded is Map && decoded['error'] is String
            ? decoded['error'] as String
            : body.trim();
        throw EngineUnavailableException(
          'Qwen3 native runtime rejected the audio'
          '${message.isEmpty ? '.' : ': $message'}',
        );
      }
      if (decoded is! Map || decoded['text'] is! String) {
        throw const EngineUnavailableException(
          'Qwen3 native runtime returned an invalid response.',
        );
      }
      final text = decoded['text'] as String;
      yield TranscribeProgress(
        elapsed: started.elapsed,
        ratio: 1,
        partialText: text,
      );
    } on EngineCancelledException {
      rethrow;
    } on EngineUnavailableException {
      if (_cancelRequested) {
        throw const EngineCancelledException('Qwen3 transcription cancelled.');
      }
      rethrow;
    } catch (error) {
      if (_cancelRequested) {
        throw const EngineCancelledException('Qwen3 transcription cancelled.');
      }
      // A sidecar crash leaves no process worth reusing. The next job starts a
      // fresh one after reloading the model; this job fails without retrying.
      await _stopProcess();
      final detail = _errorLines.isEmpty ? '' : ': ${_errorLines.last}';
      throw EngineUnavailableException(
        'Qwen3 native runtime failed while transcribing$detail '
        '(${error.runtimeType}).',
      );
    }
  }

  String? _nativeLanguage(String? language) {
    final code = language?.trim().toLowerCase();
    if (code == null || code.isEmpty || code == 'auto') return null;
    const names = {
      'zh': 'Chinese',
      'en': 'English',
      'yue': 'Cantonese',
      'ja': 'Japanese',
      'ko': 'Korean',
      'de': 'German',
      'fr': 'French',
      'es': 'Spanish',
      'ru': 'Russian',
      'ar': 'Arabic',
      'pt': 'Portuguese',
      'it': 'Italian',
    };
    final name = names[code];
    if (name == null) {
      throw EngineUnavailableException(
        'Qwen3 TensorRT does not map the language tag "$language".',
      );
    }
    return name;
  }

  Future<void> _stopProcess() async {
    _idleTimer?.cancel();
    _idleTimer = null;
    final process = _process;
    final exit = _processExit;
    _process = null;
    _port = null;
    _loadedKey = null;
    final client = _client;
    _client = null;
    client?.close(force: true);
    if (process != null) {
      process.kill();
      if (exit != null) {
        await exit.future.timeout(
          const Duration(seconds: 5),
          onTimeout: () {
            process.kill();
            return -1;
          },
        );
      }
    }
  }

  @override
  Future<void> cancel() async {
    _cancelRequested = true;
    _idleTimer?.cancel();
    _idleTimer = null;
    await _stopProcess();
  }

  @override
  Future<VadPlan> planVad(TranscribeRequest request, NeuralVadSettings vad) =>
      Future.error(
        const EngineUnavailableException(
          'Qwen3 TensorRT does not provide voice activity detection.',
        ),
      );

  @override
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    _cancelRequested = true;
    await _stopProcess();
    final lock = _activeJobRelease;
    _activeJobRelease = null;
    _jobLock = null;
    if (lock != null && !lock.isCompleted) lock.complete();
  }

  void _throwIfDisposed() {
    if (_disposed) {
      throw const EngineUnavailableException(
        'This Qwen3 engine instance has been disposed.',
      );
    }
  }
}
