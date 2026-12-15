import 'dart:async';

import 'package:fluent_ui/fluent_ui.dart' as fluent;
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';

import '../../app/components.dart';

import 'package:flutter/services.dart';

import '../../engine/asr_engine.dart';
import '../../engine/system_metrics.dart';
import '../../app/app_state.dart';
import '../../data/transcript_repo.dart';
import '../../core/audio/audio_picker.dart';
import '../../core/audio/audio_source.dart';
import '../../core/audio/pcm_file.dart';
import '../../core/text/token_counter.dart';
import '../../core/text/transcript_export.dart';
import '../models/model_library.dart';
import '../models/model_picker.dart';
import '../../remote/remote_outbox.dart';
import '../../remote/remote_protocol.dart';
import '../remote/remote_widgets.dart';
import '../queue/queue_activity.dart';
import '../queue/transcription_queue.dart';
import 'transcription_service.dart';
import 'recording_controls.dart';
import '../../l10n/app_localizations.dart';
import '../../l10n/model_selection_localizations.dart';

/// Transcribe tab.
///
/// Lays out the whole single-file flow and its honest empty states, and asks
/// the injected [AsrEngine] what it can actually do. Production passes
/// `AppState.engine` (sherpa-onnx by default); when that engine's runtime
/// capabilities say unavailable, every control that needs it stays disabled and
/// the banner shows why — the page never pretends a transcript happened.
class TranscribePage extends StatefulWidget {
  const TranscribePage({
    super.key,
    required this.engine,
    this.state,
    this.transcriptRepo,
    this.service,
    this.metricsSamplerFactory,
    this.modelLibrary,
    this.onManageModels,
    this.queue,
    this.onOpenQueue,
    this.onRecordingChanged,
  });

  /// The engine to report status for; resolved from `AppState.engine` in
  /// production and injected directly in tests.
  final AsrEngine engine;

  /// App-wide settings shared with the queue page: model path, family, quant,
  /// backend, loudness and chunk settings all come from here. Null only in
  /// tests that exercise the page without an [AppState].
  final AppState? state;

  final TranscriptRepo? transcriptRepo;
  final TranscriptionService? service;
  final ModelLibrary? modelLibrary;
  final VoidCallback? onManageModels;
  final TranscriptionQueue? queue;
  final VoidCallback? onOpenQueue;
  final ValueChanged<VoidCallback?>? onRecordingChanged;

  /// Builds the process metrics sampler used only while a run is active.
  /// Tests inject a sampler with fixed readings; production uses the real
  /// [/proc] reader, which honestly reports null where it cannot measure.
  final SystemMetricsSampler Function()? metricsSamplerFactory;

  @override
  State<TranscribePage> createState() => _TranscribePageState();
}

class _TranscribePageState extends State<TranscribePage> {
  late Future<EngineCapabilities> _capabilities;

  String? _fileName;
  String? _filePath;

  /// The full catalog spec shared with the queue page, companions included.
  EngineModelSpec? get _modelSpec => widget.state?.modelSpec;

  /// Shared, persisted model path; a pick in either page updates the same value.
  String? get _modelPath => _modelSpec?.path;

  // Live run state, all rewritten from real engine progress.
  String _result = '';
  String _partialText = '';
  double? _progress;
  TranscriptionStage? _stage;
  bool _running = false;
  bool _remoteBusy = false;
  bool _recordingBusy = false;
  String? _error;

  double? _charsPerSec;
  Duration? _elapsed;
  double? _rtf;
  Backend? _runBackend;
  AudioDecoderInfo? _decoderInfo;

  /// Process readings taken only while a run is active; null means "not
  /// measured", which renders as `—` rather than a made-up number.
  double? _cpuPercent;
  int? _memoryBytes;

  /// Periodic sampler driving the CPU/memory tiles during a run.
  Timer? _metricsTimer;
  bool _sampling = false;

  /// Set when the user cancels the running job or its VAD plan; polled by the
  /// service so the abort lands at the next safe boundary.
  bool _cancelRequested = false;

  /// The last real neural-VAD preview of the picked file, plus the settings it
  /// was produced with so a Settings change can be called out as stale.
  VadPreview? _vadPreview;
  String? _vadPreviewSignature;
  String? _vadPreviewError;
  bool _previewing = false;
  bool _previewCancelRequested = false;

  @override
  void initState() {
    super.initState();
    _capabilities = widget.engine.capabilities();
  }

  @override
  void dispose() {
    _metricsTimer?.cancel();
    super.dispose();
  }

  @override
  void didUpdateWidget(TranscribePage oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Switching engines must re-probe: the cached future belongs to the old
    // engine, and its availability says nothing about the new one.
    if (!identical(widget.engine, oldWidget.engine)) {
      _capabilities = widget.engine.capabilities();
    }
  }

  /// Mirrors engine progress into the page. Character speed changes only when
  /// a chunk completes, then stays visible while the next chunk is running.
  void _onProgress(TranscribeProgress progress) {
    if (!mounted) return;
    final partial = progress.partialText.trim();
    final chunkText = progress.completedChunkText;
    final chunkElapsed = progress.completedChunkElapsed;
    setState(() {
      if (progress.ratio >= 0) _progress = progress.ratio;
      _elapsed = progress.elapsed;
      if (partial.isNotEmpty) {
        _partialText = partial;
      }
      if (chunkText != null && chunkElapsed != null) {
        _charsPerSec = graphemesPerSecond(chunkText, chunkElapsed);
      }
    });
  }

  void _onStage(TranscriptionStage stage) {
    if (!mounted) return;
    setState(() => _stage = stage);
  }

  String _stageLabel(AppLocalizations l10n, TranscriptionStage? stage) =>
      switch (stage) {
        TranscriptionStage.decoding => l10n.transcribeStageDecoding,
        TranscriptionStage.analyzing => l10n.transcribeStageAnalyzing,
        TranscriptionStage.segmenting => l10n.transcribeStageSegmenting,
        TranscriptionStage.loadingModel => l10n.transcribeStageLoadingModel,
        TranscriptionStage.transcribing => l10n.transcribeStageTranscribing,
        TranscriptionStage.finalizing => l10n.transcribeStageFinalizing,
        null => l10n.transcribeProgress,
      };

  void _notify(String message) {
    AppFeedback(context).show(message);
  }

  Future<void> _pickFile() async {
    if (_running) return; // a run owns the current file
    final l10n = AppLocalizations.of(context);
    final file = await const AudioPicker().pickOne(
      typeLabel: l10n.fileTypeMedia,
    );
    if (!mounted || file == null) return;
    setState(() {
      _filePath = file.source;
      _fileName = file.name;
      // A preview belongs to the file it was taken from.
      _vadPreview = null;
      _vadPreviewSignature = null;
      _vadPreviewError = null;
    });
  }

  /// The service for a run or a preview: injected in tests, otherwise the real
  /// ASR engine plus the independent (sherpa-onnx) VAD worker.
  TranscriptionService _service(AppState? state) =>
      widget.service ??
      TranscriptionService(
        engine: widget.engine,
        vadEngine: state?.activeVadEngine,
        decoderPreference:
            state?.audioDecoderPreference ?? AudioDecoderPreference.automatic,
        autoCorrectPeriods: state?.autoCorrectPeriods ?? false,
      );

  Future<void> _start() async {
    final l10n = AppLocalizations.of(context);
    final state = widget.state;
    if (state?.engineBusy ?? false) return; // another page owns the engine
    final model = _modelSpec;
    if (_filePath == null || model == null) {
      _notify(l10n.transcribeModelRequired);
      return;
    }
    final selectionProblem = state?.modelSelectionProblem;
    if (selectionProblem != null) {
      _notify(l10n.messageForModelSelectionProblem(selectionProblem));
      return;
    }
    // Neural mode is only real when its own model is on disk: without it the
    // run is refused, never silently downgraded to the energy gate.
    final neuralVad = state?.neuralVadSettings;
    if (state?.chunkStrategy == ChunkStrategy.neural && neuralVad == null) {
      _notify(l10n.vadModelRequired);
      return;
    }
    // A previous cancel replaces the VAD worker; start this run on a fresh one.
    state?.resetVadEngine();
    final service = _service(state);
    state?.engineBusy = true; // the Models page must not swap this instance
    setState(() {
      _running = true;
      _error = null;
      _cancelRequested = false;
      _progress = 0;
      _stage = TranscriptionStage.decoding;
      _result = '';
      _partialText = '';
      _charsPerSec = null;
      _elapsed = null;
      _rtf = null;
      _runBackend = null;
      _decoderInfo = null;
      _cpuPercent = null;
      _memoryBytes = null;
    });
    _startMetricsSampling();
    try {
      final result = await service.transcribe(
        audioPath: _filePath!,
        model: model,
        backend: state?.backend ?? Backend.cpu,
        chunkSettings: state?.chunkSettings,
        neuralVad: neuralVad,
        onStage: (stage) {
          _onStage(stage);
          if (stage == TranscriptionStage.analyzing && mounted) {
            setState(() => _decoderInfo = service.lastDecoderInfo);
          }
        },
        onProgress: _onProgress,
        isCancelled: () => _cancelRequested,
      );
      // A cancel that landed after the engine returned is still a cancel: the
      // late text is dropped, never persisted and never shown as a success.
      if (_cancelRequested) return;
      // Saving the successful result is unchanged; only the live view grew.
      widget.transcriptRepo?.insert(
        title: _fileName ?? _filePath!,
        text: result.text,
        audioPath: _filePath,
        audioSeconds: result.audioDuration.inMilliseconds / 1000,
        engine: result.engine,
        modelFamily: result.model.family,
        modelPath: result.model.path,
        backend: result.backend.name,
        rtf: result.rtf,
        totalMs: result.elapsed.inMilliseconds,
      );
      if (mounted) {
        setState(() {
          _result = result.text;
          _partialText = '';
          _progress = 1;
          _elapsed = result.elapsed;
          _rtf = result.rtf;
          _runBackend = result.backend;
          _decoderInfo = result.decoderInfo;
          _charsPerSec = result.text.isEmpty
              ? null
              : graphemesPerSecond(result.text, result.elapsed);
        });
      }
    } catch (error) {
      // A user cancel is a state, not a failure; it must not turn into a red
      // error once the cooperative abort finally lands.
      if (mounted && !_cancelRequested) {
        setState(() => _error = error.toString());
      }
    } finally {
      _metricsTimer?.cancel();
      _metricsTimer = null;
      state?.engineBusy = false;
      // A cancelled run leaves the VAD worker's cancel flag set; drop it so a
      // retry starts clean.
      state?.resetVadEngine();
      if (mounted) {
        setState(() {
          _running = false;
          _stage = null;
        });
      }
    }
  }

  Future<void> _sendRemote(RemoteHost host) async {
    final state = widget.state;
    final path = _filePath;
    final name = _fileName;
    if (state == null || path == null || name == null) return;
    setState(() {
      _remoteBusy = true;
      _error = null;
    });
    final item = await state.remoteOutbox.submit(host, path, name);
    if (!mounted) return;
    setState(() => _remoteBusy = false);
    if (item.status == OutboxStatus.failed) {
      setState(() => _error = item.error ?? '');
    } else {
      _notify(AppLocalizations.of(context).remoteWaiting);
    }
  }

  /// Asks the running job to stop. The engine refuses later chunks and the VAD
  /// worker is told too (a neural job may still be planning); both surface the
  /// abort at their next safe boundary.
  void _cancelRun() {
    if (!_running || _cancelRequested) return;
    setState(() => _cancelRequested = true);
    final engine = widget.engine;
    if (engine is CancellableAsrEngine) engine.cancel();
    widget.state?.cancelVad();
  }

  /// Runs the real neural VAD over the picked file *without* touching the ASR
  /// engine, so the user can see the windows a neural job would transcribe and
  /// re-run it after changing the Settings knobs.
  Future<void> _previewVad() async {
    final state = widget.state;
    final neuralVad = state?.neuralVadSettings;
    final path = _filePath;
    if (_previewing || _running || path == null || neuralVad == null) return;
    state?.resetVadEngine();
    setState(() {
      _previewing = true;
      _previewCancelRequested = false;
      _vadPreviewError = null;
    });
    try {
      final preview = await _service(state).previewVad(
        audioPath: path,
        neuralVad: neuralVad,
        isCancelled: () => _previewCancelRequested,
      );
      // A cancel that landed while planning drops the late plan, and a
      // disposed page has nowhere to show it.
      if (!mounted || _previewCancelRequested) return;
      setState(() {
        _vadPreview = preview;
        _vadPreviewSignature = state?.neuralVadSignature;
      });
    } catch (error) {
      if (mounted && !_previewCancelRequested) {
        setState(() => _vadPreviewError = error.toString());
      }
    } finally {
      if (mounted) {
        setState(() {
          _previewing = false;
          // A cancelled preview needs a fresh worker for the next attempt.
          widget.state?.resetVadEngine();
        });
      }
    }
  }

  void _cancelPreview() {
    if (!_previewing || _previewCancelRequested) return;
    setState(() => _previewCancelRequested = true);
    widget.state?.cancelVad();
  }

  /// Samples process CPU/memory once a second while a run is in flight. The
  /// real sampler needs two readings for a CPU rate and stays null until it
  /// has them; nothing is estimated. The timer is cancelled in `finally` and in
  /// [dispose], so sampling never outlives the run or the page.
  void _startMetricsSampling() {
    _metricsTimer?.cancel();
    final sampler =
        (widget.metricsSamplerFactory ?? SystemMetricsSampler.new)();
    _metricsTimer = Timer.periodic(
      const Duration(seconds: 1),
      (_) => _sampleMetrics(sampler),
    );
  }

  Future<void> _sampleMetrics(SystemMetricsSampler sampler) async {
    if (_sampling) return; // a slow read must not stack up
    _sampling = true;
    try {
      final metrics = await sampler.sample();
      if (!mounted) return; // the page went away mid-read
      setState(() {
        _cpuPercent = metrics.cpuPercent;
        _memoryBytes = metrics.memoryBytes;
      });
    } catch (_) {
      // A failed read is not a number: leave the tile at `—`.
    } finally {
      _sampling = false;
    }
  }

  Future<void> _pickModel() async {
    if (_running) return; // a run owns the current model
    final state = widget.state;
    final library = widget.modelLibrary;
    if (state == null || library == null) return;
    await showDownloadedModelPicker(
      context: context,
      library: library,
      state: state,
      onManageModels: widget.onManageModels,
    );
  }

  Future<void> _copy() async {
    final l10n = AppLocalizations.of(context);
    final feedback = AppFeedback(context);
    await Clipboard.setData(ClipboardData(text: _result));
    feedback.show(l10n.transcribeCopied);
  }

  Future<void> _exportTxt() async {
    if (_result.isEmpty) return;
    final l10n = AppLocalizations.of(context);
    try {
      final saved = await saveTranscriptTxt(_suggestedTranscriptName, _result);
      if (!saved) return;
      if (mounted) _notify(l10n.transcribeExported);
    } catch (error) {
      if (mounted) _notify('${l10n.transcribeExportFailed}: $error');
    }
  }

  String get _suggestedTranscriptName {
    final stem = (_fileName ?? '').replaceFirst(RegExp(r'\.[^.]+$'), '');
    final safeStem = stem
        .replaceAll(RegExp(r'[<>:"/\\|?*\x00-\x1F]'), '_')
        .trim();
    return '${safeStem.isEmpty ? 'transcript' : safeStem}.txt';
  }

  String _backendLabel(
    EngineCapabilities? capabilities,
    AppLocalizations l10n,
  ) {
    // Once a run finished, the tile shows the backend that actually ran.
    final ran = _runBackend;
    if (ran != null) return ran.name.toUpperCase();
    final backends = capabilities?.backends ?? const <Backend>{};
    if (backends.isEmpty) return l10n.metricUnavailable;
    return backends.map((b) => b.name.toUpperCase()).join(', ');
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    if (state == null) return _build(context);
    // Rebuild when the shared "engine busy" flag flips, so a run started on
    // the queue page disables this page's Start too.
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) => _build(context),
    );
  }

  final _recordingKey = GlobalKey();
  final _queueActivityKey = GlobalKey();

  Widget _build(BuildContext context) => FutureBuilder<EngineCapabilities>(
    future: _capabilities,
    builder: (context, snapshot) => LayoutBuilder(
      builder: (context, constraints) =>
          _workspace(context, snapshot.data, constraints.maxWidth),
    ),
  );

  Widget _workspace(
    BuildContext context,
    EngineCapabilities? capabilities,
    double width,
  ) {
    final l10n = AppLocalizations.of(context);
    final theme = AppViewTheme.of(context);
    final scheme = theme.colorScheme;
    final state = widget.state;
    final modelPath = _modelPath;
    final problem = state?.modelSelectionProblem;
    final remote = state?.remoteHost;
    final running = _running;
    final busyElsewhere = (state?.engineBusy ?? false) && !running;
    final engineAvailable = capabilities?.available ?? false;
    final neuralSelected = state?.chunkStrategy == ChunkStrategy.neural;
    final needsVad = neuralSelected && !(state?.neuralVadReady ?? false);
    final inputReady =
        _fileName != null && !running && !_previewing && !_recordingBusy;
    final canStart =
        inputReady &&
        engineAvailable &&
        modelPath != null &&
        !busyElsewhere &&
        problem == null &&
        !needsVad;
    final canSend = inputReady && !_remoteBusy;
    final hasResult = _result.isNotEmpty;
    final transcript = hasResult ? _result : _partialText;
    final desktop = fluent.FluentTheme.maybeOf(context) != null;
    final split = width >= (desktop ? 780 : 1000);
    final queueActivity = switch (widget.queue) {
      final queue? => QueueActivity(
        key: _queueActivityKey,
        queue: queue,
        onOpenQueue: widget.onOpenQueue,
      ),
      null => const SizedBox.shrink(),
    };
    final modelMessage = switch ((
      problem,
      state?.modelSelectionMissing,
      modelPath,
    )) {
      (final issue?, _, _) => l10n.messageForModelSelectionProblem(issue),
      (_, true, _) => l10n.modelSelectionMissing,
      (_, _, null) => l10n.transcribeModelRequired,
      _ => null,
    };
    final chooseAudio = ActionButton.secondary(
      onPressed: running || _previewing || _recordingBusy ? null : _pickFile,
      icon: const AppIcon(Icons.folder_open_outlined, size: 18),
      label: Text(
        _fileName == null
            ? l10n.transcribeChooseFile
            : l10n.transcribeChangeFile,
      ),
    );
    final modelControls = [
      if (!desktop) ...[
        Row(
          children: [
            AppIcon(
              Icons.layers_outlined,
              size: 20,
              color: scheme.onSurfaceVariant,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: state == null
                  ? Text(
                      l10n.transcribeModelNone,
                      style: theme.textTheme.titleMedium,
                    )
                  : SelectedModelName(
                      library: widget.modelLibrary,
                      state: state,
                      emptyLabel: l10n.transcribeModelNone,
                      showVariant: true,
                      style: theme.textTheme.titleMedium,
                    ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            AppIcon(
              Icons.memory_outlined,
              size: 18,
              color: scheme.onSurfaceVariant,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(widget.engine.id, style: theme.textTheme.bodyMedium),
            ),
            AppIcon(
              Icons.developer_board_outlined,
              size: 18,
              color: scheme.onSurfaceVariant,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                _backendLabel(capabilities, l10n),
                style: theme.textTheme.bodyMedium,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
      ],
      ActionButton.secondary(
        onPressed:
            running ||
                busyElsewhere ||
                state == null ||
                widget.modelLibrary == null
            ? null
            : _pickModel,
        icon: const AppIcon(Icons.model_training_outlined, size: 18),
        label: Text(
          modelPath == null
              ? l10n.transcribeChooseModel
              : l10n.transcribeChangeModel,
        ),
      ),
      if (modelMessage != null || busyElsewhere || needsVad) ...[
        const SizedBox(height: 12),
        if (modelMessage != null)
          _Hint(
            icon: Icons.info_outline,
            text: modelMessage,
            color: problem == null ? scheme.onSurfaceVariant : scheme.error,
          ),
        if (busyElsewhere)
          _Hint(
            icon: Icons.sync,
            text: l10n.engineBusyNote,
            color: scheme.onSurfaceVariant,
          ),
        if (needsVad)
          _Hint(
            icon: Icons.warning_amber_rounded,
            text: l10n.vadModelRequired,
            color: scheme.error,
          ),
      ],
    ];

    final inputs = [
      if (state != null && state.remoteHosts.isNotEmpty) ...[
        RemoteTargetBar(state: state),
        const SizedBox(height: 12),
      ],
      AppSurface(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _SourceCard(
              fileName: _fileName,
              hint: l10n.transcribeFileHint,
              action: desktop ? chooseAudio : null,
            ),
            SizedBox(height: desktop ? 8 : 12),
            RecordingControls(
              key: _recordingKey,
              enabled: !running && !_previewing && !busyElsewhere,
              leadingAction: desktop ? null : chooseAudio,
              onRecordingChanged: widget.onRecordingChanged,
              onBusy: (busy) => setState(() => _recordingBusy = busy),
              onRecorded: (path) => setState(() {
                _filePath = path;
                _fileName = path.split(RegExp(r'[\\/]')).reversed.skip(1).first;
                _vadPreview = null;
                _vadPreviewSignature = null;
                _vadPreviewError = null;
                _result = '';
              }),
            ),
          ],
        ),
      ),
      if (!split) queueActivity,
      if (!engineAvailable && remote == null) ...[
        const SizedBox(height: 12),
        _EngineBanner(
          title: l10n.transcribeEngineUnavailableTitle,
          body: l10n.transcribeEngineUnavailableBody,
        ),
      ],
      const SizedBox(height: 16),
      if (remote == null) ...[
        if (desktop) ...[
          LayoutBuilder(
            builder: (context, constraints) {
              final modelTile = _StatusTile(
                icon: Icons.layers_outlined,
                label: l10n.transcribeModel,
                valueChild: state == null
                    ? Text(
                        l10n.transcribeModelNone,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium,
                      )
                    : SelectedModelName(
                        library: widget.modelLibrary,
                        state: state,
                        emptyLabel: l10n.transcribeModelNone,
                        style: theme.textTheme.titleMedium,
                      ),
              );
              final engineTile = _StatusTile(
                icon: Icons.memory_outlined,
                label: l10n.transcribeEngineSection,
                value: widget.engine.id,
              );
              final backendTile = _StatusTile(
                icon: Icons.developer_board_outlined,
                label: l10n.transcribeBackend,
                value: _backendLabel(capabilities, l10n),
              );

              if (constraints.maxWidth >= 480) {
                return Row(
                  children: [
                    Expanded(flex: 2, child: modelTile),
                    const SizedBox(width: 12),
                    Expanded(child: engineTile),
                    const SizedBox(width: 12),
                    Expanded(child: backendTile),
                  ],
                );
              }
              if (constraints.maxWidth >= 300) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    modelTile,
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(child: engineTile),
                        const SizedBox(width: 12),
                        Expanded(child: backendTile),
                      ],
                    ),
                  ],
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  modelTile,
                  const SizedBox(height: 12),
                  engineTile,
                  const SizedBox(height: 12),
                  backendTile,
                ],
              );
            },
          ),

          const SizedBox(height: 8),
          ...modelControls,
        ] else
          AppSurface(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: modelControls,
            ),
          ),
        if (neuralSelected) ...[
          const SizedBox(height: 12),
          _buildVadPreview(context),
        ],
      ] else ...[
        Text(l10n.remoteComputerHint, style: theme.textTheme.bodySmall),
      ],
      if (_error case final error?) ...[
        const SizedBox(height: 12),
        Text(error, style: TextStyle(color: scheme.error)),
      ],
      const SizedBox(height: 12),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          if (remote == null) ...[
            SizedBox(
              width: desktop ? null : double.infinity,
              child: ActionButton.primary(
                onPressed: canStart ? _start : null,
                icon: const AppIcon(Icons.play_arrow_rounded),
                label: Text(l10n.transcribeStart),
              ),
            ),
            if (running)
              ActionButton.secondary(
                onPressed: _cancelRequested ? null : _cancelRun,
                child: Text(
                  _cancelRequested
                      ? l10n.transcribeCancelling
                      : l10n.transcribeCancel,
                ),
              ),
          ] else
            SizedBox(
              width: desktop ? null : double.infinity,
              child: ActionButton.primary(
                onPressed: canSend ? () => _sendRemote(remote) : null,
                icon: const AppIcon(Icons.computer),
                label: Text(l10n.remoteSend),
              ),
            ),
        ],
      ),
    ];

    final showLocalResult = remote == null || hasResult;
    final progressPanel = running || hasResult
        ? _ProgressPanel(
            label: _cancelRequested
                ? l10n.transcribeCancelling
                : hasResult
                ? l10n.transcribeResult
                : _stageLabel(l10n, _stage),
            value: running && _stage != TranscriptionStage.transcribing
                ? null
                : _progress,
          )
        : null;
    final metrics = [
      _SectionLabel(l10n.transcribeMetrics),
      const SizedBox(height: 8),
      _MetricsGrid(
        charsPerSec: _charsPerSec,
        rtf: _rtf,
        elapsed: _elapsed,
        cpuPercent: _cpuPercent,
        memoryBytes: _memoryBytes,
        decoderInfo: _decoderInfo,
      ),
    ];
    final results = [
      if (split) queueActivity,
      if (state != null && state.remoteHosts.isNotEmpty)
        RemoteOutboxCard(
          state: state,
          hostId: remote?.id,
          onViewAll: widget.onOpenQueue,
        ),
      if (desktop && state != null)
        RemoteInboxSection(state: state, onViewAll: widget.onOpenQueue),
      if (showLocalResult) ...[
        if (!desktop && progressPanel != null) ...[
          progressPanel,
          const SizedBox(height: 12),
        ],
        AppSurface(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  _SectionLabel(l10n.transcribeResult),
                  ActionButton.text(
                    onPressed: hasResult ? _copy : null,
                    icon: const AppIcon(Icons.copy_all_outlined),
                    label: Text(l10n.transcribeCopy),
                  ),
                  ActionButton.text(
                    onPressed: hasResult ? _exportTxt : null,
                    icon: const AppIcon(Icons.download_outlined),
                    label: Text(l10n.transcribeExportTxt),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (transcript.isEmpty)
                Text(
                  l10n.transcribeResultEmpty,
                  style: theme.textTheme.bodySmall,
                )
              else
                AppSelectableText(
                  transcript,
                  style: theme.textTheme.bodyMedium?.copyWith(height: 1.65),
                ),
            ],
          ),
        ),
        if (!desktop) ...[
          const SizedBox(height: 16),
          AppSurface(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: metrics,
            ),
          ),
        ],
      ],
    ];

    Widget column(List<Widget> children, String key) => SingleChildScrollView(
      key: PageStorageKey(key),
      padding: desktop
          ? const EdgeInsets.fromLTRB(16, 12, 16, 24)
          : mobilePagePadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );
    Widget withDesktopMetrics(Widget content) {
      if (!desktop || !showLocalResult) return content;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (running && progressPanel != null) ...[
                  progressPanel,
                  const SizedBox(height: 12),
                ],
                ...metrics,
              ],
            ),
          ),
          Expanded(child: content),
        ],
      );
    }

    if (!split) {
      return withDesktopMetrics(
        column([
          ...inputs,
          SizedBox(height: desktop ? 24 : 16),
          ...results,
        ], 'transcribe'),
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          width: (width * .36).clamp(300.0, 400.0),
          child: column(inputs, 'transcribe-inputs'),
        ),
        const AppDivider.vertical(),
        Expanded(
          child: withDesktopMetrics(column(results, 'transcribe-results')),
        ),
      ],
    );
  }

  /// The neural-VAD preview card: real windows for the picked file, with the
  /// times they cover, a re-preview button (the knobs live in Settings) and a
  /// cancel for a slow plan. Shown only in neural mode.
  Widget _buildVadPreview(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = AppViewTheme.of(context);
    final scheme = theme.colorScheme;
    final preview = _vadPreview;
    final canPreview =
        _filePath != null &&
        !_previewing &&
        !_running &&
        !_recordingBusy &&
        (widget.state?.neuralVadReady ?? false);
    final stale =
        preview != null &&
        _vadPreviewSignature != widget.state?.neuralVadSignature;

    return AppSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              AppIcon(
                Icons.graphic_eq,
                size: 18,
                color: scheme.onSurfaceVariant,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(l10n.vadPreview, style: theme.textTheme.titleSmall),
              ),
              ActionButton.text(
                onPressed: canPreview ? _previewVad : null,
                icon: const AppIcon(Icons.visibility_outlined, size: 18),
                label: Text(
                  preview == null ? l10n.vadPreviewRun : l10n.vadPreviewAgain,
                ),
              ),
            ],
          ),
          if (_previewing) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                const SizedBox(
                  width: 16,
                  height: 16,
                  child: AppSpinner(strokeWidth: 2),
                ),
                const SizedBox(width: 12),
                Expanded(child: Text(l10n.vadPreviewing)),
                ActionButton.text(
                  onPressed: _previewCancelRequested ? null : _cancelPreview,
                  child: Text(l10n.queueCancel),
                ),
              ],
            ),
          ],
          if (_vadPreviewError != null) ...[
            const SizedBox(height: 8),
            Text(
              _vadPreviewError!,
              style: theme.textTheme.bodySmall?.copyWith(color: scheme.error),
            ),
          ],
          if (preview != null && !_previewing) ...[
            const SizedBox(height: 8),
            Text(
              l10n.vadPreviewSummary(
                preview.windows.length,
                _seconds(preview.speechDuration),
              ),
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            if (stale) ...[
              const SizedBox(height: 4),
              Text(
                l10n.vadPreviewStale,
                style: theme.textTheme.bodySmall?.copyWith(color: scheme.error),
              ),
            ],
            const SizedBox(height: 8),
            for (var i = 0; i < preview.windows.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.vadPreviewWindow(i + 1),
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    for (final span in preview.windows[i])
                      Text(
                        l10n.vadPreviewSegment(
                          _seconds(span.start),
                          _seconds(span.end),
                        ),
                        style: theme.textTheme.bodySmall,
                      ),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }

  /// Whole seconds with two decimals — the timeline unit the preview speaks.
  static String _seconds(Duration value) =>
      (value.inMicroseconds / 1000000).toStringAsFixed(2);
}

class _SourceCard extends StatelessWidget {
  const _SourceCard({required this.fileName, required this.hint, this.action});

  final String? fileName;
  final String hint;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = AppViewTheme.of(context);
    final scheme = theme.colorScheme;
    final selected = fileName != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            AppIcon(
              selected ? Icons.audio_file_outlined : Icons.mic_none,
              size: 20,
              color: scheme.onSurfaceVariant,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                fileName ?? l10n.transcribeNoFile,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleMedium,
              ),
            ),
          ],
        ),
        if (!selected) ...[
          const SizedBox(height: 4),
          Text(
            hint,
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
        if (action case final button?) ...[const SizedBox(height: 12), button],
      ],
    );
  }
}

class _EngineBanner extends StatelessWidget {
  const _EngineBanner({required this.title, required this.body});

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final theme = AppViewTheme.of(context);
    final scheme = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: scheme.errorContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppIcon(Icons.warning_amber_rounded, color: scheme.onErrorContainer),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: scheme.onErrorContainer,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  body,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onErrorContainer,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// One-line note under a control: why the current selection cannot run.
class _Hint extends StatelessWidget {
  const _Hint({required this.icon, required this.text, required this.color});

  final IconData icon;
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = AppViewTheme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppIcon(icon, size: 18, color: color),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: theme.textTheme.bodySmall?.copyWith(
              color: color,
              height: 1.45,
            ),
          ),
        ),
      ],
    );
  }
}

class _StatusTile extends StatelessWidget {
  const _StatusTile({
    required this.icon,
    required this.label,
    this.value,
    this.valueChild,
  }) : assert(value != null || valueChild != null);

  final IconData icon;
  final String label;
  final String? value;
  final Widget? valueChild;

  @override
  Widget build(BuildContext context) {
    final theme = AppViewTheme.of(context);
    final scheme = theme.colorScheme;
    return AppSurface(
      padding: EdgeInsets.all(
        fluent.FluentTheme.maybeOf(context) == null ? 12 : 14,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              AppIcon(icon, size: 16, color: scheme.onSurfaceVariant),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          valueChild ??
              Text(
                value!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleMedium,
              ),
        ],
      ),
    );
  }
}

class _ProgressPanel extends StatelessWidget {
  const _ProgressPanel({required this.label, required this.value});

  final String label;
  final double? value;

  @override
  Widget build(BuildContext context) {
    final theme = AppViewTheme.of(context);
    final scheme = theme.colorScheme;
    return AppSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                label,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const Spacer(),
              if (value != null)
                Text(
                  '${(value! * 100).round()}%',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: AppProgress(
              value: value,
              minHeight: 8,
              backgroundColor: scheme.surfaceContainerHighest,
            ),
          ),
        ],
      ),
    );
  }
}

/// Formats a real rate with one decimal, or null when it was never measured.
String? _rate(double? value) => value?.toStringAsFixed(1);

/// Wall clock as `500ms` or `2.0s`, or null when no progress was seen.
String? _formatElapsed(Duration? value) {
  if (value == null) return null;
  final millis = value.inMilliseconds;
  return millis < 1000
      ? '${millis}ms'
      : '${(millis / 1000).toStringAsFixed(1)}s';
}

/// One-decimal MiB for a measured RSS, or null when not measured.
String? _memory(int? bytes) =>
    bytes == null ? null : '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';

/// Metric tiles fed by the live run. CPU and memory come from the periodic
/// sampler and stay `—` whenever a reading could not be taken — the page never
/// invents numbers.
class _MetricsGrid extends StatelessWidget {
  const _MetricsGrid({
    required this.charsPerSec,
    required this.rtf,
    required this.elapsed,
    required this.cpuPercent,
    required this.memoryBytes,
    required this.decoderInfo,
  });

  final double? charsPerSec;
  final double? rtf;
  final Duration? elapsed;
  final double? cpuPercent;
  final int? memoryBytes;
  final AudioDecoderInfo? decoderInfo;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final unknown = l10n.metricUnavailable;
    final metrics = <(String, String, String?)>[
      (l10n.metricCharsPerSec, _rate(charsPerSec) ?? unknown, null),
      (l10n.metricRtf, rtf?.toStringAsFixed(2) ?? unknown, null),
      (l10n.metricElapsed, _formatElapsed(elapsed) ?? unknown, null),
      (
        l10n.metricCpu,
        cpuPercent == null ? unknown : '${cpuPercent!.toStringAsFixed(0)}%',
        null,
      ),
      (l10n.metricMemory, _memory(memoryBytes) ?? unknown, null),
      (
        l10n.metricDecoder,
        _decoderMode(decoderInfo, l10n),
        _decoderDetail(decoderInfo, l10n),
      ),
    ];

    final tiles = [
      for (final (label, value, tooltip) in metrics)
        _MetricTile(label: label, value: value, tooltip: tooltip),
    ];
    if (fluent.FluentTheme.maybeOf(context) != null) {
      return Wrap(spacing: 24, runSpacing: 12, children: tiles);
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;
        final columns = constraints.maxWidth >= 320 * textScale ? 3 : 2;
        final width = ((constraints.maxWidth - 12 * (columns - 1)) / columns)
            .floorToDouble();
        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            for (final tile in tiles) SizedBox(width: width, child: tile),
          ],
        );
      },
    );
  }
}

String _decoderMode(AudioDecoderInfo? info, AppLocalizations l10n) {
  if (info == null) return l10n.metricUnavailable;
  if (info.builtin) return info.name;
  return switch (info.isHardware) {
    true => l10n.decoderHardware,
    false => l10n.decoderSoftware,
    null => l10n.decoderUnknown,
  };
}

String _decoderDetail(AudioDecoderInfo? info, AppLocalizations l10n) =>
    info?.codecName ?? _decoderMode(info, l10n);

class _MetricTile extends StatelessWidget {
  const _MetricTile({required this.label, required this.value, this.tooltip});

  final String label;
  final String value;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final theme = AppViewTheme.of(context);
    final scheme = theme.colorScheme;
    return AppTooltip(
      message: tooltip ?? label,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 4),
          Text(value, style: theme.textTheme.titleMedium),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = AppViewTheme.of(context);
    return Text(text, style: theme.textTheme.titleMedium);
  }
}
