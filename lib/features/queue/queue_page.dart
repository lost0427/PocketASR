import 'dart:io';

import 'package:fluent_ui/fluent_ui.dart' as fluent;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';

import '../../app/components.dart';

import '../../app/app_state.dart';
import '../../core/audio/audio_picker.dart';
import '../../core/audio/audio_source.dart';
import '../../engine/asr_engine.dart';
import '../../data/transcript_repo.dart';
import '../../l10n/app_localizations.dart';
import '../../l10n/model_selection_localizations.dart';
import '../models/model_library.dart';
import '../models/model_picker.dart';
import '../remote/remote_widgets.dart';
import '../transcribe/transcription_service.dart';
import 'queue_activity.dart';
import 'queue_worker.dart';
import 'transcription_queue.dart';

/// Queue tab: line up audio files and run them one at a time.
///
/// Uses the same shared [AppState] as the transcribe page, so the chosen model,
/// its family/quant, the backend, the chunk settings and the "an engine is
/// busy" flag are identical in both flows. A worker is built per run from the
/// current state and the queue is a [ChangeNotifier], so every real status
/// transition (claim, cancel, failure) repaints without a manual refresh.
class QueuePage extends StatefulWidget {
  const QueuePage({
    super.key,
    required this.engine,
    required this.transcriptRepo,
    this.state,
    this.service,
    this.modelLibrary,
    this.onManageModels,
    this.queue,
  });

  final AsrEngine engine;
  final TranscriptRepo transcriptRepo;

  /// App-wide settings shared with the transcribe page. Null only in tests.
  final AppState? state;

  /// Service seam for tests; production builds one from [engine].
  final TranscriptionService? service;
  final ModelLibrary? modelLibrary;
  final VoidCallback? onManageModels;
  final TranscriptionQueue? queue;

  @override
  State<QueuePage> createState() => _QueuePageState();
}

class _QueuePageState extends State<QueuePage> {
  late final _queue = widget.queue ?? TranscriptionQueue();
  QueueWorker? _worker;
  bool _sending = false;

  /// Monotonic suffix so the same file added twice yields two distinct ids
  /// instead of one job shadowing the other.
  int _seq = 0;

  /// The full catalog spec shared with the transcribe page, companions included.
  EngineModelSpec? get _modelSpec => widget.state?.modelSpec;

  /// Shared, persisted model path; a pick in either page updates the same value.
  String? get _modelPath => _modelSpec?.path;

  bool get _running => _worker?.running ?? false;

  /// True when another page's run owns the shared engine; this page must not
  /// start a second one on top of it.
  bool get _engineBusyElsewhere =>
      (widget.state?.engineBusy ?? false) && !_running;

  ModelSelectionProblem? get _selectionProblem =>
      widget.state?.modelSelectionProblem;

  /// Neural mode needs a real VAD model on disk; without one the queue must not
  /// start (and must not silently fall back to the energy gate).
  bool get _needsVadModel =>
      (widget.state?.chunkStrategy ?? ChunkStrategy.fixed) ==
          ChunkStrategy.neural &&
      !(widget.state?.neuralVadReady ?? false);

  @override
  void dispose() {
    if (widget.queue == null) _queue.dispose();
    super.dispose();
  }

  Future<void> _add() async {
    if (_running || _sending) return;
    final l10n = AppLocalizations.of(context);
    final files = await const AudioPicker().pickMany(
      typeLabel: l10n.fileTypeMedia,
    );
    if (!mounted) return;
    if (files.isEmpty) return;
    setState(() {
      for (final file in files) {
        _queue.add(
          TranscriptionJob(
            id: '${file.source}#${_seq++}',
            audioPath: file.source,
            displayName: file.name,
          ),
        );
      }
    });
  }

  Future<void> _run() async {
    if (_running || _sending) return;
    if (widget.state?.engineBusy ?? false) return; // another page is running
    final model = _modelSpec;
    if (model == null || _selectionProblem != null || _needsVadModel) return;
    final state = widget.state;
    // A cancel replaces the VAD worker; make sure the run starts on a fresh one.
    state?.resetVadEngine();
    final worker = QueueWorker(
      _queue,
      widget.service ??
          TranscriptionService(
            engine: widget.engine,
            vadEngine: state?.activeVadEngine,
            decoderPreference:
                state?.audioDecoderPreference ??
                AudioDecoderPreference.automatic,
            autoCorrectPeriods: state?.autoCorrectPeriods ?? false,
          ),
      model,
      transcriptRepo: widget.transcriptRepo,
      chunkSettings: state?.chunkSettings,
      neuralVad: state?.neuralVadSettings,
      backend: state?.backend ?? Backend.cpu,
    );
    _worker = worker;
    state?.engineBusy = true; // the Models page must not swap this instance
    setState(() {}); // disable the controls that would change this run
    try {
      await worker.run();
    } finally {
      state?.engineBusy = false;
      if (mounted) setState(() {});
    }
  }

  /// Asks one job to stop. A still-queued job is cancelled immediately; a
  /// running one enters "cancelling" and the engine is asked to abort so the
  /// in-flight native block ends at its next safe boundary.
  void _cancelJob(TranscriptionJob job) {
    final wasRunning = job.status == TranscriptionJobStatus.running;
    if (!_queue.cancel(job.id)) return;
    if (wasRunning && widget.engine is CancellableAsrEngine) {
      // Cooperative: the engine refuses later chunks and surfaces the abort
      // once the native call in flight returns.
      (widget.engine as CancellableAsrEngine).cancel();
    }
    if (wasRunning) {
      // Neural VAD plans on its own worker, so a cancel must reach that one too.
      widget.state?.cancelVad();
    }
    setState(() {});
  }

  Future<void> _sendAll() async {
    if (_running || _sending) return;
    final state = widget.state;
    final host = state?.remoteHost;
    if (state == null || host == null) return;
    final pending = [
      for (final job in _queue.jobs)
        if (job.status == TranscriptionJobStatus.pending) job,
    ];
    setState(() => _sending = true);
    try {
      for (final job in pending) {
        if (!mounted || !_queue.remove(job.id)) continue;
        await state.remoteOutbox.submit(host, job.audioPath, job.displayName);
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _pickModel() async {
    if (_running || _sending) return;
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

  String _jobStatusLabel(AppLocalizations l10n, TranscriptionJob job) {
    final label = queueJobLabel(l10n, job);
    final progress = job.progress;
    if (job.status != TranscriptionJobStatus.running || progress == null) {
      return label;
    }
    return '$label  ${(progress * 100).round()}%';
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    // Rebuild on queue transitions and on the shared state's busy flag, so a
    // run started on the transcribe page disables this one too.
    return ListenableBuilder(
      listenable: state == null ? _queue : Listenable.merge([_queue, state]),
      builder: (context, _) => _buildContent(context),
    );
  }

  Widget _buildContent(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final scheme = AppViewTheme.of(context).colorScheme;
    final state = widget.state;
    final remote = state?.remoteHost;
    final desktop = fluent.FluentTheme.maybeOf(context) != null;
    final jobs = _queue.jobs;
    final running = _running;
    final problem = _selectionProblem;
    final busy = _engineBusyElsewhere;
    final needsVad = _needsVadModel;
    final canRun =
        _queue.hasPending &&
        !running &&
        !_sending &&
        (remote != null ||
            (_modelPath != null && problem == null && !needsVad && !busy));
    final modelNote = switch ((
      problem,
      state?.modelSelectionMissing,
      _modelPath,
    )) {
      (final issue?, _, _) => strings.messageForModelSelectionProblem(issue),
      (_, true, _) => strings.modelSelectionMissing,
      (_, _, null) => strings.queueModelRequired,
      _ => null,
    };
    final add = ActionButton.secondary(
      onPressed: running || _sending ? null : _add,
      icon: const AppIcon(Icons.add),
      label: Text(strings.queueAddAudio),
    );
    final run = ActionButton.primary(
      onPressed: canRun ? (remote == null ? _run : _sendAll) : null,
      icon: AppIcon(remote == null ? Icons.play_arrow : Icons.computer),
      label: Text(
        _sending
            ? strings.remoteSending
            : remote == null
            ? strings.queueRun
            : strings.remoteSendAll,
      ),
    );
    return CustomScrollView(
      key: const PageStorageKey('queue'),
      slivers: [
        SliverPadding(
          padding: desktop
              ? const EdgeInsets.fromLTRB(16, 12, 16, 12)
              : mobilePagePadding.copyWith(bottom: 12),
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (state != null && state.remoteHosts.isNotEmpty) ...[
                  RemoteTargetBar(state: state),
                  const SizedBox(height: 12),
                ],
                AppSurface(
                  padding: EdgeInsets.zero,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (remote == null)
                        ModelSelectionRow(
                          library: widget.modelLibrary,
                          state: state,
                          emptyLabel: strings.queueChooseModel,
                          onTap:
                              running ||
                                  _sending ||
                                  busy ||
                                  state == null ||
                                  widget.modelLibrary == null
                              ? null
                              : _pickModel,
                        ),
                      Padding(
                        padding: EdgeInsets.fromLTRB(
                          16,
                          remote == null ? 4 : 16,
                          16,
                          16,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            LayoutBuilder(
                              builder: (context, constraints) {
                                final scale =
                                    MediaQuery.textScalerOf(context).scale(14) /
                                    14;
                                if (constraints.maxWidth < 248 * scale) {
                                  return Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      add,
                                      const SizedBox(height: 8),
                                      run,
                                    ],
                                  );
                                }
                                return IntrinsicHeight(
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      Expanded(child: add),
                                      const SizedBox(width: 8),
                                      Expanded(child: run),
                                    ],
                                  ),
                                );
                              },
                            ),
                            if (remote == null &&
                                (modelNote != null || busy || needsVad)) ...[
                              const SizedBox(height: 12),
                              if (modelNote != null)
                                _Note(
                                  icon: Icons.info_outline,
                                  text: modelNote,
                                  color: problem == null
                                      ? scheme.onSurfaceVariant
                                      : scheme.error,
                                ),
                              if (busy)
                                _Note(
                                  icon: Icons.sync,
                                  text: strings.engineBusyNote,
                                  color: scheme.onSurfaceVariant,
                                ),
                              if (needsVad)
                                _Note(
                                  icon: Icons.warning_amber_rounded,
                                  text: strings.vadModelRequired,
                                  color: scheme.error,
                                ),
                            ],
                            if (jobs.isNotEmpty) ...[
                              const SizedBox(height: 12),
                              QueueCounts(jobs: jobs),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                if (state != null && !Platform.isAndroid)
                  RemoteInboxSection(state: state),
                if (state != null && state.remoteHosts.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  RemoteOutboxCard(state: state),
                ],
              ],
            ),
          ),
        ),
        if (jobs.isEmpty)
          if (desktop)
            SliverFillRemaining(
              hasScrollBody: false,
              child: Center(child: Text(strings.queueEmpty)),
            )
          else
            SliverPadding(
              padding: mobilePagePadding,
              sliver: SliverToBoxAdapter(
                child: Text(strings.queueEmpty, textAlign: TextAlign.center),
              ),
            )
        else
          SliverPadding(
            padding: desktop
                ? const EdgeInsets.fromLTRB(16, 0, 16, 24)
                : mobilePagePadding.copyWith(top: 0),
            sliver: SliverList.separated(
              itemCount: jobs.length,
              separatorBuilder: (_, _) => const AppDivider(),
              itemBuilder: (context, index) {
                final job = jobs[index];
                return AppListRow(
                  key: ValueKey(job.id),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 8,
                  ),
                  leading: AppIcon(_icon(job.status), size: 18),
                  title: Text(
                    job.displayName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: Text(
                    job.error ?? _jobStatusLabel(strings, job),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: _actions(strings, job, index, jobs.length),
                  onTap: () => _openTask(job),
                );
              },
            ),
          ),
      ],
    );
  }

  Future<void> _openTask(TranscriptionJob job) => showAppDialog<void>(
    context: context,
    builder: (context) => ListenableBuilder(
      listenable: _queue,
      builder: (context, _) {
        final strings = AppLocalizations.of(context);
        final transcript = job.transcriptId == null
            ? null
            : widget.transcriptRepo.liveById(job.transcriptId!);
        return AppDialog(
          title: Text(job.displayName),
          content: SizedBox(
            width: 440,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(job.error ?? _jobStatusLabel(strings, job)),
                const SizedBox(height: 8),
                QueueMetrics(job: job),
                if (transcript != null) ...[
                  const SizedBox(height: 16),
                  AppSelectableText(transcript.text),
                ],
              ],
            ),
          ),
          actions: [
            if (transcript != null)
              ActionButton.text(
                onPressed: () =>
                    Clipboard.setData(ClipboardData(text: transcript.text)),
                child: Text(strings.historyCopy),
              ),
            ActionButton.secondary(
              onPressed: () => Navigator.pop(context),
              child: Text(MaterialLocalizations.of(context).closeButtonLabel),
            ),
          ],
        );
      },
    ),
  );

  /// Per-row controls: reorder/remove while pending, cancel while running,
  /// retry/remove once failed or cancelled.
  Widget _actions(
    AppLocalizations l10n,
    TranscriptionJob job,
    int index,
    int count,
  ) {
    final status = job.status;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (status == TranscriptionJobStatus.pending) ...[
          AppIconButton(
            visualDensity: VisualDensity.compact,
            tooltip: l10n.queueMoveUp,
            icon: const AppIcon(Icons.arrow_upward, size: 18),
            onPressed: _sending || index == 0
                ? null
                : () => setState(() => _queue.reorder(index, index - 1)),
          ),
          AppIconButton(
            visualDensity: VisualDensity.compact,
            tooltip: l10n.queueMoveDown,
            icon: const AppIcon(Icons.arrow_downward, size: 18),
            onPressed: _sending || index >= count - 1
                ? null
                : () => setState(() => _queue.reorder(index, index + 1)),
          ),
        ],
        if (status == TranscriptionJobStatus.running)
          AppIconButton(
            visualDensity: VisualDensity.compact,
            tooltip: l10n.queueCancel,
            icon: const AppIcon(Icons.cancel_outlined, size: 18),
            onPressed: () => _cancelJob(job),
          ),
        if (status == TranscriptionJobStatus.cancelling)
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 8),
            child: SizedBox(
              width: 16,
              height: 16,
              child: AppSpinner(strokeWidth: 2),
            ),
          ),
        if (status == TranscriptionJobStatus.failed ||
            status == TranscriptionJobStatus.cancelled)
          AppIconButton(
            visualDensity: VisualDensity.compact,
            tooltip: l10n.queueRetry,
            icon: const AppIcon(Icons.refresh, size: 18),
            onPressed: () {
              // A cancelled run left the VAD worker flag set; a retry needs a
              // fresh worker, not the one that was told to abort.
              widget.state?.resetVadEngine();
              setState(() => _queue.retry(job.id));
            },
          ),
        if (status != TranscriptionJobStatus.running &&
            status != TranscriptionJobStatus.cancelling)
          AppIconButton(
            visualDensity: VisualDensity.compact,
            tooltip: l10n.queueRemove,
            icon: const AppIcon(Icons.close, size: 18),
            onPressed: () => setState(() => _queue.remove(job.id)),
          ),
      ],
    );
  }

  IconData _icon(TranscriptionJobStatus status) => switch (status) {
    TranscriptionJobStatus.pending => Icons.schedule,
    TranscriptionJobStatus.running => Icons.sync,
    TranscriptionJobStatus.cancelling => Icons.hourglass_bottom,
    TranscriptionJobStatus.done => Icons.check_circle,
    TranscriptionJobStatus.failed => Icons.error,
    TranscriptionJobStatus.cancelled => Icons.cancel,
  };
}

/// One-line note under the controls: why the queue cannot run yet.
class _Note extends StatelessWidget {
  const _Note({required this.icon, required this.text, required this.color});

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
