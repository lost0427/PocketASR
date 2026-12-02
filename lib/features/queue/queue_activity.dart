import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';

import '../../app/components.dart';

import '../../l10n/app_localizations.dart';
import '../transcribe/transcription_stage.dart';
import 'transcription_queue.dart';

String queueJobLabel(AppLocalizations strings, TranscriptionJob job) =>
    switch ((job.status, job.stage)) {
      (TranscriptionJobStatus.running, TranscriptionStage.decoding) =>
        strings.transcribeStageDecoding,
      (TranscriptionJobStatus.running, TranscriptionStage.analyzing) =>
        strings.transcribeStageAnalyzing,
      (TranscriptionJobStatus.running, TranscriptionStage.segmenting) =>
        strings.transcribeStageSegmenting,
      (TranscriptionJobStatus.running, TranscriptionStage.loadingModel) =>
        strings.transcribeStageLoadingModel,
      (TranscriptionJobStatus.running, TranscriptionStage.transcribing) =>
        strings.transcribeStageTranscribing,
      (TranscriptionJobStatus.running, TranscriptionStage.finalizing) =>
        strings.transcribeStageFinalizing,
      (TranscriptionJobStatus.running, _) => strings.queueStatusRunning,
      (TranscriptionJobStatus.pending, _) => strings.queueStatusPending,
      (TranscriptionJobStatus.cancelling, _) => strings.queueStatusCancelling,
      (TranscriptionJobStatus.done, _) => strings.queueStatusDone,
      (TranscriptionJobStatus.failed, _) => strings.queueStatusFailed,
      (TranscriptionJobStatus.cancelled, _) => strings.queueStatusCancelled,
    };

class QueueActivity extends StatefulWidget {
  const QueueActivity({super.key, required this.queue, this.onOpenQueue});

  final TranscriptionQueue queue;
  final VoidCallback? onOpenQueue;

  @override
  State<QueueActivity> createState() => _QueueActivityState();
}

class _QueueActivityState extends State<QueueActivity> {
  String? _selectedId;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.queue,
    builder: (context, _) {
      final jobs = widget.queue.jobs;
      if (jobs.isEmpty) return const SizedBox.shrink();
      final strings = AppLocalizations.of(context);
      final theme = AppViewTheme.of(context);
      final selected = _selectedId == null
          ? null
          : widget.queue.byId(_selectedId!);
      final job =
          selected ??
          jobs
              .where(
                (job) =>
                    job.status == TranscriptionJobStatus.running ||
                    job.status == TranscriptionJobStatus.cancelling,
              )
              .firstOrNull ??
          jobs
              .where((job) => job.status == TranscriptionJobStatus.pending)
              .firstOrNull ??
          jobs.last;
      final status = job.status;
      final active =
          status == TranscriptionJobStatus.running ||
          status == TranscriptionJobStatus.cancelling;
      final ratio = job.progress;
      return Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              spacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(strings.navQueue, style: theme.textTheme.titleMedium),
                AppMenu<String>(
                  tooltip: strings.queueChooseTask,
                  onSelected: (id) =>
                      setState(() => _selectedId = id.isEmpty ? null : id),
                  itemBuilder: (context) => [
                    AppMenuItem(
                      value: '',
                      child: Text(strings.queueFollowTask),
                    ),
                    for (final item in jobs)
                      AppMenuItem(
                        value: item.id,
                        child: Text(
                          item.displayName,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                ),
                if (widget.onOpenQueue != null)
                  ActionButton.text(
                    onPressed: widget.onOpenQueue,
                    child: Text(strings.queueOpen),
                  ),
              ],
            ),
            Text(job.displayName, maxLines: 1, overflow: TextOverflow.ellipsis),
            const SizedBox(height: 4),
            Text(
              job.error ??
                  (ratio == null || !active
                      ? queueJobLabel(strings, job)
                      : '${queueJobLabel(strings, job)} · ${(ratio * 100).round()}%'),
              style: theme.textTheme.bodySmall,
            ),
            if (active) ...[
              const SizedBox(height: 8),
              AppProgress(value: ratio),
            ],
            const SizedBox(height: 8),
            QueueMetrics(job: job),
            QueueCounts(jobs: jobs),
          ],
        ),
      );
    },
  );
}

class QueueCounts extends StatelessWidget {
  const QueueCounts({super.key, required this.jobs});

  final List<TranscriptionJob> jobs;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final columns = {
      TranscriptionJobStatus.pending: strings.queueStatusPending,
      TranscriptionJobStatus.done: strings.queueStatusDone,
      TranscriptionJobStatus.failed: strings.queueStatusFailed,
      TranscriptionJobStatus.cancelled: strings.queueStatusCancelled,
    };
    return Wrap(
      spacing: 16,
      runSpacing: 4,
      children: [
        for (final entry in columns.entries)
          Text(
            '${entry.value} ${jobs.where((job) => job.status == entry.key).length}',
            style: AppViewTheme.of(context).textTheme.bodySmall,
          ),
      ],
    );
  }
}

class QueueMetrics extends StatelessWidget {
  const QueueMetrics({super.key, required this.job});

  final TranscriptionJob job;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    return Wrap(
      spacing: 16,
      runSpacing: 4,
      children: [
        if (job.elapsed case final elapsed?)
          Text(
            '${strings.metricElapsed} ${(elapsed.inMilliseconds / 1000).toStringAsFixed(1)} s',
          ),
        if (job.charsPerSecond case final rate?)
          Text('${strings.metricCharsPerSec} ${rate.toStringAsFixed(1)}'),
        if (job.rtf case final rtf?)
          Text('${strings.metricRtf} ${rtf.toStringAsFixed(2)}'),
      ],
    );
  }
}
