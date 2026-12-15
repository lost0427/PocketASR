import 'dart:async';

import 'package:fluent_ui/fluent_ui.dart' as fluent;
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';

import '../../app/components.dart';

import '../../app/app_state.dart';
import '../../engine/asr_engine.dart';
import '../../engine/embedder.dart';
import '../../core/net/download_source.dart';
import '../../engine/model_catalog.dart';
import '../../engine/model_downloader.dart';
import '../../engine/qwen3/qwen3_installer.dart';
import '../../engine/qwen3/qwen3_manifest.dart';
import '../../l10n/app_localizations.dart';
import 'model_library.dart';
import 'model_picker.dart' show modelLabel, modelLanguages;

/// Runs one model download. Matches [ModelDownloader.download] so production can
/// pass the real method and tests can pass a fake.
typedef ModelDownloadRunner = Future<void> Function(
  ModelEntry entry, {
  void Function(ModelDownloadProgress progress)? onProgress,
  Future<void>? cancel,
});

/// Models tab: the curated allowlist, what is on disk, and the download/delete
/// chain for each entry.
///
/// Production resolves the app-private model directory through `path_provider`
/// and builds a [LocalModelStore] plus a [ModelDownloader]; an entry with no
/// `url` says "not available for download" rather than showing a button that
/// cannot work. [entries], [store] and [download] are injection seams for
/// tests, which keep the page off the network and the platform channel.
class ModelsPage extends StatefulWidget {
  const ModelsPage({
    super.key,
    this.entries,
    this.store,
    this.download,
    this.state,
    this.library,
  });

  /// Pre-loaded catalog; when null the page reads [modelAllowlistAsset].
  final List<ModelEntry>? entries;

  /// Model files to inspect; when null the page builds a [LocalModelStore] over
  /// the app-private model directory.
  final ModelStore? store;

  /// Download implementation; when null the page builds a [ModelDownloader].
  final ModelDownloadRunner? download;

  /// App-wide selection shared with the transcribe and queue pages. Picking a
  /// bundle here is what those pages then load, so it must be the same object.
  /// Null only in tests that render the list without a selection.
  final AppState? state;

  /// Shared production catalog/store. Explicit [entries] and [store] remain
  /// available as focused test seams and take precedence.
  final ModelLibrary? library;

  @override
  State<ModelsPage> createState() => _ModelsPageState();
}

class _ModelsPageState extends State<ModelsPage> {
  late final Future<List<ModelEntry>> _entries = _loadEntries();

  /// Resolves the store in the background. Until it lands — and if it fails —
  /// the list still renders, just without local file facts or downloads.
  late final Future<ModelStore?> _store = _resolveStore();

  /// Live downloads by entry id; an absent id means "not downloading".
  final Map<String, _DownloadJob> _jobs = {};

  /// Windows-only Qwen3 installer and per-entry hardware/readiness futures.
  Qwen3Installer? _qwenInstaller;
  final Map<String, Future<Qwen3ModelState?>> _qwenStates = {};
  Future<Qwen3StorageUsage?>? _qwenUsageFuture;

  bool _isQwen(ModelEntry entry) => entry.engine == 'qwen3-tensorrt';

  Future<Qwen3StorageUsage?> _qwenUsageFor(ModelStore store) {
    if (store is! LocalModelStore) return Future.value(null);
    return _qwenUsageFuture ??= () async {
      final installer = await _ensureQwenInstaller(store);
      return installer?.usage();
    }();
  }

  void _invalidateQwenUsage() {
    _qwenUsageFuture = null;
  }

  Future<Qwen3Installer?> _ensureQwenInstaller(ModelStore store) async {
    if (store is! LocalModelStore) return null;
    final existing = _qwenInstaller;
    if (existing != null) return existing;
    final manifest = await loadQwen3Manifest();
    return _qwenInstaller ??= Qwen3Installer(
      supportDirectory: store.directory.parent.path,
      manifest: manifest,
      source: widget.state?.downloadSource ?? const DownloadSource(),
    );
  }

  Future<Qwen3ModelState?> _qwenStateFor(ModelStore store, String entryId) =>
      _qwenStates.putIfAbsent(entryId, () async {
        final installer = await _ensureQwenInstaller(store);
        return installer?.inspect(entryId);
      });

  Future<void> _startQwenInstall(ModelEntry entry, ModelStore store) async {
    final job = _DownloadJob();
    setState(() => _jobs[entry.id] = job);
    try {
      final installer = await _ensureQwenInstaller(store);
      if (installer == null) {
        throw const Qwen3InstallException(
          'No writable model directory is available.',
        );
      }
      await installer.install(
        entry.id,
        onProgress: (progress) {
          if (!mounted) return;
          setState(() {
            final current = _jobs[entry.id];
            if (current == null) return;
            current.qwenPhase = progress.phase;
            current.qwenDetail = progress.detail;
            current.progress = ModelDownloadProgress(
              progress.receivedBytes,
              progress.totalBytes,
            );
          });
        },
        cancel: job.cancel.future,
      );
      if (!mounted) return;
      _qwenStates.remove(entry.id);
      _invalidateQwenUsage();
      setState(() => _jobs.remove(entry.id));
    } catch (error) {
      if (!mounted) return;
      _qwenStates.remove(entry.id);
      _invalidateQwenUsage();
      setState(() {
        if (job.cancelRequested) {
          _jobs.remove(entry.id);
        } else {
          job.error = error.toString();
        }
      });
    }
  }

  Future<List<ModelEntry>> _loadEntries() async {
    final entries = widget.entries;
    if (entries != null) return entries;
    final library = widget.library;
    if (library != null) return library.entries;
    return loadModelAllowlist();
  }

  Future<ModelStore?> _resolveStore() async {
    final injected = widget.store;
    if (injected != null) return injected;
    try {
      final library = widget.library;
      if (library != null) return await library.store;
      return await ModelLibrary.local().store;
    } catch (_) {
      return null; // no directory: offer no downloads rather than fake one
    }
  }

  /// Real downloader when the page owns the store, else the injected runner.
  /// Null means downloads cannot run, so the tile must not offer one.
  ModelDownloadRunner? _runnerFor(ModelStore? store) {
    if (widget.download != null) return widget.download;
    if (store is LocalModelStore) {
      return widget.state == null
          ? ModelDownloader(store).download
          : ModelDownloader(
              store,
              source: widget.state!.downloadSource,
            ).download;
    }
    return null;
  }

  Future<void> _startDownload(
    ModelEntry entry,
    ModelStore store,
    ModelDownloadRunner runner,
  ) async {
    final job = _DownloadJob();
    setState(() => _jobs[entry.id] = job);
    try {
      await runner(
        entry,
        onProgress: (progress) {
          if (!mounted) return;
          setState(() => _jobs[entry.id]?.progress = progress);
        },
        cancel: job.cancel.future,
      );
      if (!mounted) return;
      setState(() => _jobs.remove(entry.id)); // file is on disk now
    } catch (error) {
      if (!mounted) return;
      setState(() {
        if (job.cancelRequested) {
          _jobs.remove(entry.id); // user cancelled: back to the idle state
        } else {
          job.error = error.toString();
        }
      });
    }
  }

  /// Asks the running download to stop; the runner throws once it notices.
  void _cancelDownload(ModelEntry entry) {
    final job = _jobs[entry.id];
    if (job == null || job.cancelRequested) return;
    setState(() => job.cancelRequested = true);
    job.cancel.complete();
  }

  Future<void> _delete(ModelEntry entry, ModelStore store) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showAppDialog<bool>(
      context: context,
      builder: (context) => AppDialog(
        title: Text(l10n.modelsDeleteConfirmTitle),
        content: Text(
          _isQwen(entry)
              ? l10n.modelsQwen3DeleteConfirmBody(entry.displayName)
              : l10n.modelsDeleteConfirmBody(entry.displayName),
        ),
        actions: [
          ActionButton.text(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.modelsCancel),
          ),
          ActionButton.primary(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.modelsDelete),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    if (_isQwen(entry)) {
      _qwenStates.remove(entry.id);
      _invalidateQwenUsage();
      final installer = _qwenInstaller ?? await _ensureQwenInstaller(store);
      if (installer != null) {
        await installer.delete(entry.id);
      } else {
        await store.delete(entry);
      }
    } else {
      await store.delete(entry);
    }
    // Deleting the selected bundle leaves nothing to run: clear just the
    // selection that pointed at this bundle (ASR, VAD and embedding are
    // independent choices) and let the pages fall back.
    final state = widget.state;
    if (state != null) {
      final path = store.pathFor(entry);
      if (state.modelSpec?.path == path) state.clearModelSelection();
      if (state.embeddingPath == path) state.clearEmbedding();
      if (state.vadModelPath == path) state.clearVadSelection();
    }
    if (mounted) setState(() {});
  }

  Future<void> _removeBuilderTools(
    ModelStore store,
    Qwen3StorageUsage usage,
  ) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showAppDialog<bool>(
      context: context,
      builder: (context) => AppDialog(
        title: Text(l10n.modelsQwen3BuilderConfirmTitle),
        content: Text(
          l10n.modelsQwen3BuilderConfirmBody(_formatBytes(usage.builderBytes)),
        ),
        actions: [
          ActionButton.text(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.modelsCancel),
          ),
          ActionButton.primary(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.modelsQwen3BuilderRemoveShort),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    final installer = await _ensureQwenInstaller(store);
    if (installer == null) return;
    await installer.deleteBuilderTools();
    if (!mounted) return;
    _invalidateQwenUsage();
    setState(() {});
  }

  /// Adopts a downloaded bundle as the model the transcribe and queue flows
  /// load: one call carries engine, family, quant and the full spec, so the
  /// companions this entry ships reach the engine instead of being dropped.
  void _use(ModelEntry entry, ModelStore store, AppState state) {
    if (state.engineBusy) return; // a run owns the loaded instance
    state.selectModel(
      spec: store.specFor(entry),
      engineId: entry.engine ?? state.engineId,
      family: entry.family,
      quant: entry.quant,
    );
  }

  /// Routes a tile's Use button to the selection it actually changes. A VAD
  /// bundle is *never* adopted as the ASR model.
  void _adopt(
    _ModelKind kind,
    ModelEntry entry,
    ModelStore store,
    AppState state,
  ) {
    switch (kind) {
      case _ModelKind.asr:
        _use(entry, store, state);
      case _ModelKind.embedding:
        state.selectEmbedding(
          path: store.pathFor(entry),
          profile: switch (entry.family) {
            'qwen3' => EmbeddingModelProfile.qwen3,
            _ => EmbeddingModelProfile.metadata,
          },
        );
      case _ModelKind.vad:
        state.selectVad(
          path: store.pathFor(entry),
          family: switch (entry.family) {
            'ten' => VadModelFamily.ten,
            'silero' => VadModelFamily.silero,
            _ => throw StateError(
              'Unsupported VAD model family "${entry.family}".',
            ),
          },
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final content = _buildContent(context);
    if (state == null) return content;
    // Rebuild on selection/busy changes even when no ancestor listens.
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) => _buildContent(context),
    );
  }

  Widget _buildContent(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return FutureBuilder<List<ModelEntry>>(
      future: _entries,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                snapshot.error.toString(),
                textAlign: TextAlign.center,
                style: AppViewTheme.of(context).textTheme.bodySmall,
              ),
            ),
          );
        }
        final entries = snapshot.data;
        if (entries == null) {
          return const Center(child: AppSpinner());
        }
        if (entries.isEmpty) {
          return Padding(
            padding: mobilePagePadding,
            child: Center(
              child: Text(
                l10n.modelsNoModels,
                style: AppViewTheme.of(context).textTheme.bodyMedium,
                textAlign: TextAlign.center,
              ),
            ),
          );
        }

        return FutureBuilder<ModelStore?>(
          future: _store,
          builder: (context, storeSnapshot) =>
              _buildList(context, l10n, entries, storeSnapshot.data),
        );
      },
    );
  }

  Widget _buildList(
    BuildContext context,
    AppLocalizations l10n,
    List<ModelEntry> entries,
    ModelStore? store,
  ) {
    final runner = _runnerFor(store);
    final state = widget.state;
    final scheme = AppViewTheme.of(context).colorScheme;
    final windows = fluent.FluentTheme.maybeOf(context) != null;
    final hasQwen = entries.any(_isQwen);
    final qwenUsageFuture = hasQwen && store is LocalModelStore
        ? _qwenUsageFor(store)
        : null;
    final qwenBusy =
        (state?.engineBusy ?? false) || _jobs.values.any((job) => job.isActive);
    final asr = [
      for (final e in entries)
        if (e.type != 'embedding' && e.type != 'vad') e,
    ];
    final vad = [
      for (final e in entries)
        if (e.type == 'vad') e,
    ];
    final embedding = [
      for (final e in entries)
        if (e.type == 'embedding') e,
    ];

    Widget regularTile(
      ModelEntry entry, {
      required _ModelKind kind,
      required bool selectable,
    }) {
      final canSelect =
          selectable &&
          store != null &&
          state != null &&
          store.isDownloaded(entry);
      final path = store?.pathFor(entry);
      final selected =
          state != null &&
          store != null &&
          store.isDownloaded(entry) &&
          switch (kind) {
            _ModelKind.asr => state.modelSpec?.path == path,
            _ModelKind.embedding => state.embeddingPath == path,
            _ModelKind.vad => state.vadModelPath == path,
          };
      return Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: _ModelTile(
          entry: entry,
          store: store,
          job: _jobs[entry.id],
          downloadable: entry.url != null && entry.url!.isNotEmpty,
          canStart: store != null && runner != null,
          selectable: canSelect,
          selected: selected,
          busy: state?.engineBusy ?? false,
          onUse: canSelect ? () => _adopt(kind, entry, store, state) : null,
          onDownload: (store == null || runner == null)
              ? null
              : () => _startDownload(entry, store, runner),
          onCancel: () => _cancelDownload(entry),
          onDelete: store == null ? null : () => _delete(entry, store),
        ),
      );
    }

    Widget tile(
      ModelEntry entry, {
      required _ModelKind kind,
      required bool selectable,
    }) {
      // Windows-only TensorRT entries have their own install/rebuild state:
      // model files alone are not runnable until the GPU-specific engines and
      // native runtime exist. Non-Windows builds never see these entries.
      if (!_isQwen(entry)) {
        return regularTile(entry, kind: kind, selectable: selectable);
      }
      final future = store == null ? null : _qwenStateFor(store, entry.id);
      return FutureBuilder<Qwen3ModelState?>(
        future: future,
        builder: (context, snapshot) => FutureBuilder<Qwen3StorageUsage?>(
          future: qwenUsageFuture,
          builder: (context, usageSnapshot) {
            final qwen = snapshot.data;
            final usage = usageSnapshot.data;
            final job = _jobs[entry.id];
            final ready = qwen?.kind == Qwen3ModelStateKind.ready;
            final unsupported =
                qwen?.kind == Qwen3ModelStateKind.unsupportedHardware;
            final installedOnDisk = store?.isDownloaded(entry) ?? false;
            final installed = ready && installedOnDisk;
            final path = store?.pathFor(entry);
            final canSelect =
                selectable &&
                store != null &&
                state != null &&
                installed &&
                qwen != null;
            final selected =
                installed && state != null && state.modelSpec?.path == path;
            final canInstall =
                qwen != null && !unsupported && store != null && state != null;
            final modelBytes = usage?.modelBytesFor(entry.id) ?? 0;
            final engineBytes = usage?.engineBytesFor(entry.id) ?? 0;
            final runtimeBytes = usage?.runtimeBytes ?? 0;
            final statusOverride = switch (qwen?.kind) {
              Qwen3ModelStateKind.ready => l10n.modelsQwen3Ready,
              Qwen3ModelStateKind.needsRebuild => l10n.modelsQwen3NeedsRebuild,
              Qwen3ModelStateKind.unsupportedHardware =>
                '${l10n.modelsQwen3NoGpu}: ${qwen!.reason}',
              _ => null,
            };
            final breakdown = usage != null && installedOnDisk
                ? '${l10n.modelsQwen3UsageBreakdown(_formatBytes(modelBytes), _formatBytes(engineBytes), _formatBytes(runtimeBytes))}\n${l10n.modelsQwen3Hint}'
                : l10n.modelsQwen3Hint;
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _ModelTile(
                entry: entry,
                store: store,
                job: job,
                downloadable: qwen != null && !unsupported,
                canStart: canInstall,
                selectable: canSelect,
                selected: selected,
                busy: state?.engineBusy ?? false,
                installedOverride: installed,
                statusOverride: statusOverride,
                sizeOverride: usage != null && installedOnDisk
                    ? _formatBytes(usage.totalBytesFor(entry.id))
                    : null,
                downloadLabel: l10n.modelsQwen3Install,
                hint: breakdown,
                onUse: canSelect
                    ? () => _adopt(kind, entry, store, state)
                    : null,
                onDownload: canInstall
                    ? () => _startQwenInstall(entry, store)
                    : null,
                onCancel: () => _cancelDownload(entry),
                onDelete: store == null || state == null || !installedOnDisk
                    ? null
                    : () => _delete(entry, store),
              ),
            );
          },
        ),
      );
    }

    Iterable<Widget> frameworkTiles(
      List<ModelEntry> models,
      _ModelKind kind,
    ) sync* {
      final groups = <String?, List<ModelEntry>>{};
      for (final model in models) {
        groups.putIfAbsent(model.engine, () => []).add(model);
      }

      var firstGroup = true;
      for (final group in groups.values) {
        if (!firstGroup) {
          yield AppDivider(
            height: windows ? 24 : 12,
            thickness: 0.6,
            color: scheme.outlineVariant,
          );
        }
        firstGroup = false;
        for (final entry in group) {
          yield tile(entry, kind: kind, selectable: true);
        }
      }
    }

    final children = <Widget>[
      if (state?.modelSelectionMissing ?? false) ...[
        _Notice(
          icon: Icons.warning_amber_rounded,
          text: l10n.modelSelectionMissing,
          color: scheme.error,
        ),
        const SizedBox(height: 12),
      ],
      if (state?.vadSelectionMissing ?? false) ...[
        _Notice(
          icon: Icons.warning_amber_rounded,
          text: l10n.vadModelRequired,
          color: scheme.error,
        ),
        const SizedBox(height: 12),
      ],
      if (state?.engineBusy ?? false) ...[
        _Notice(
          icon: Icons.sync,
          text: l10n.modelsBusyNote,
          color: scheme.onSurfaceVariant,
        ),
        const SizedBox(height: 12),
      ],
      if ((state?.embeddingPath ?? '').isNotEmpty &&
          !(state?.embeddingReady ?? false)) ...[
        _Notice(
          icon: Icons.warning_amber_rounded,
          text: '${l10n.modelsEmbeddingError} ${state!.embeddingError ?? ''}',
          color: scheme.error,
        ),
        const SizedBox(height: 12),
      ],
      FutureBuilder<Qwen3StorageUsage?>(
        future: qwenUsageFuture,
        builder: (context, snapshot) {
          final qwen = snapshot.data;
          final value = store == null
              ? l10n.metricUnavailable
              : qwen == null
              ? _formatBytes(store.diskUsageBytes(entries))
              : _formatBytes(
                  store.diskUsageBytes(entries.where((e) => !_isQwen(e))) +
                      qwen.totalBytes,
                );
          return _UsageCard(label: l10n.modelsTotalUsage, value: value);
        },
      ),
      if (asr.isNotEmpty) ...[
        SizedBox(height: windows ? 24 : 16),
        _SectionLabel(l10n.modelsAsrSection),
        SizedBox(height: windows ? 12 : 8),
        ...frameworkTiles(asr, _ModelKind.asr),
      ],
      if (windows && hasQwen && qwenUsageFuture != null) ...[
        const SizedBox(height: 4),
        FutureBuilder<Qwen3StorageUsage?>(
          future: qwenUsageFuture,
          builder: (context, snapshot) {
            final usage = snapshot.data;
            if (usage == null || usage.runtimeBytes == 0) {
              return const SizedBox.shrink();
            }
            return AppSurface(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  AppIcon(
                    Icons.memory_outlined,
                    size: 20,
                    color: scheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.modelsQwen3RuntimeTitle(
                            _formatBytes(usage.runtimeBytes),
                          ),
                          style: AppViewTheme.of(context).textTheme.bodyMedium,
                        ),
                        if (!usage.builderPresent) ...[
                          const SizedBox(height: 2),
                          Text(
                            l10n.modelsQwen3BuilderRemoved,
                            style: AppViewTheme.of(context).textTheme.bodySmall
                                ?.copyWith(color: scheme.onSurfaceVariant),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (usage.builderPresent) ...[
                    const SizedBox(width: 12),
                    ActionButton.secondary(
                      onPressed: qwenBusy || store == null
                          ? null
                          : () => _removeBuilderTools(store, usage),
                      icon: const AppIcon(Icons.delete_outline, size: 16),
                      label: Text(
                        l10n.modelsQwen3BuilderRemove(
                          _formatBytes(usage.builderBytes),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            );
          },
        ),
      ],
      if (vad.isNotEmpty) ...[
        const SizedBox(height: 12),
        _SectionLabel(l10n.modelsVadSection),
        SizedBox(height: windows ? 6 : 8),
        Text(
          l10n.modelsVadNote,
          style: AppViewTheme.of(context).textTheme.bodySmall
              ?.copyWith(color: scheme.onSurfaceVariant, height: 1.45),
        ),
        SizedBox(height: windows ? 12 : 8),
        ...frameworkTiles(vad, _ModelKind.vad),
      ],
      if (embedding.isNotEmpty) ...[
        const SizedBox(height: 12),
        _SectionLabel(l10n.modelsEmbeddingSection),
        SizedBox(height: windows ? 6 : 8),
        Text(
          l10n.modelsEmbeddingNote,
          style: AppViewTheme.of(context).textTheme.bodySmall
              ?.copyWith(color: scheme.onSurfaceVariant, height: 1.45),
        ),
        SizedBox(height: windows ? 12 : 8),
        ...frameworkTiles(embedding, _ModelKind.embedding),
      ],
    ];

    return ListView(
      key: const PageStorageKey('model-library'),
      padding: windows
          ? const EdgeInsets.fromLTRB(16, 12, 16, 32)
          : mobilePagePadding.copyWith(bottom: 8),
      children: [
        for (final child in children)
          Align(
            alignment: windows
                ? AlignmentDirectional.centerStart
                : Alignment.center,
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: windows ? 880 : 1024),
              child: SizedBox(width: double.infinity, child: child),
            ),
          ),
      ],
    );
  }
}

/// Which independent selection a model tile's Use button changes.
enum _ModelKind { asr, embedding, vad }

/// One in-flight download. Mutable by design; the page owns its transitions.
class _DownloadJob {
  final Completer<void> cancel = Completer<void>();
  ModelDownloadProgress? progress;
  Qwen3InstallPhase? qwenPhase;
  String? qwenDetail;
  bool cancelRequested = false;
  String? error;

  bool get isActive => error == null;
}

/// One-line note above the list: a selection file is gone, or a run is active.
class _Notice extends StatelessWidget {
  const _Notice({required this.icon, required this.text, required this.color});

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

/// Section heading matching the transcribe/settings labels.
class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = AppViewTheme.of(context);
    return Text(text, style: theme.textTheme.titleMedium);
  }
}

/// Total disk space the downloaded models take.
class _UsageCard extends StatelessWidget {
  const _UsageCard({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = AppViewTheme.of(context);
    final scheme = theme.colorScheme;
    return AppSurface(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          AppIcon(
            Icons.storage_outlined,
            size: 18,
            color: scheme.onSurfaceVariant,
          ),
          const SizedBox(width: 12),
          Expanded(child: Text(label, style: theme.textTheme.bodyMedium)),
          Text(value, style: theme.textTheme.titleMedium),
        ],
      ),
    );
  }
}

class _ModelTile extends StatelessWidget {
  const _ModelTile({
    required this.entry,
    required this.store,
    required this.job,
    required this.downloadable,
    required this.canStart,
    required this.selectable,
    required this.selected,
    required this.busy,
    required this.onUse,
    required this.onDownload,
    required this.onCancel,
    required this.onDelete,
    this.installedOverride,
    this.statusOverride,
    this.downloadLabel,
    this.hint,
    this.sizeOverride,
  });

  final ModelEntry entry;

  /// Null until the model directory resolves; then no local facts are known.
  final ModelStore? store;

  final _DownloadJob? job;

  /// True when the allowlist carries a URL for this entry.
  final bool downloadable;

  /// True when a store and runner exist to actually perform the download.
  final bool canStart;

  /// True when this entry is a downloaded ASR bundle that can be adopted.
  final bool selectable;

  /// True when this entry is the model the transcribe/queue flows will load.
  final bool selected;

  /// True while a run owns the loaded instance; selecting is refused then.
  final bool busy;

  final VoidCallback? onUse;
  final VoidCallback? onDownload;
  final VoidCallback onCancel;
  final VoidCallback? onDelete;

  /// Qwen3 overrides readiness with hardware-aware installer state.
  final bool? installedOverride;
  final String? statusOverride;
  final String? downloadLabel;
  final String? hint;
  final String? sizeOverride;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = AppViewTheme.of(context);
    final scheme = theme.colorScheme;

    final downloaded =
        installedOverride ?? (store?.isDownloaded(entry) ?? false);
    final active = job != null && job!.isActive;
    final windows = fluent.FluentTheme.maybeOf(context) != null;

    // Downloaded entries show what is really on disk; the rest show the
    // catalog's declared size when it has one, and omit it otherwise. Engine,
    // languages and license come straight from the allowlist.
    final size = downloaded ? store!.diskUsageBytes([entry]) : entry.sizeBytes;
    final sizeText = sizeOverride ?? (size == null ? null : _formatBytes(size));
    final sizeSpec = (l10n.modelsSize, sizeText);
    final (name, variant) = modelLabel(
      entry.displayName,
      entry.engine,
      entry.quant,
    );
    final family = entry.family;
    String normalized(String text) =>
        text.toLowerCase().replaceAll(RegExp('[^a-z0-9]'), '');
    final specRows = [
      (l10n.modelsEngine, entry.engine),
      (l10n.modelsFamily, entry.family),
      (l10n.modelsQuant, entry.quant),
      if (entry.languages.isNotEmpty)
        (l10n.modelsLanguages, entry.languages.join(' / ')),
      sizeSpec,
    ];

    final status = active
        ? l10n.modelsDownloading
        : statusOverride ??
              (downloaded
                  ? l10n.modelsDownloaded
                  : downloadable && canStart
                  ? l10n.modelsNotDownloaded
                  : l10n.modelsNotDownloadable);
    final detailStyle = theme.textTheme.bodySmall?.copyWith(
      color: scheme.onSurfaceVariant,
    );
    final specs = windows
        ? Wrap(
            spacing: 16,
            runSpacing: 12,
            children: [
              for (final (label, value) in specRows)
                if (value != null && value != l10n.metricUnavailable)
                  Semantics(
                    label: '$label $value',
                    excludeSemantics: true,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(label, style: detailStyle),
                        const SizedBox(height: 4),
                        Text(
                          value,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
            ],
          )
        : Wrap(
            spacing: 12,
            runSpacing: 2,
            children: [
              if (variant.isNotEmpty) Text(variant),
              if (sizeSpec.$2 case final bytes?) Text(bytes),
            ],
          );

    final download = !downloaded && downloadable && onDownload != null
        ? (windows ? ActionButton.secondary : ActionButton.primary)(
            onPressed: onDownload,
            icon: const AppIcon(Icons.download_outlined, size: 16),
            label: Text(downloadLabel ?? l10n.modelsDownload),
          )
        : null;
    final actions = [
      if (selectable && (windows || !selected))
        ActionButton.tonal(
          onPressed: selected || busy ? null : onUse,
          child: Text(selected ? l10n.modelsInUse : l10n.modelsUse),
        ),
      if (downloaded && onDelete != null)
        ActionButton.text(
          onPressed: onDelete,
          icon: const AppIcon(Icons.delete_outline, size: 16),
          label: Text(l10n.modelsDelete),
        ),
      if (!windows && download != null) download,
    ];
    return AppSurface(
      padding: EdgeInsets.symmetric(
        horizontal: 16,
        vertical: windows ? 16 : 12,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (windows) ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppIcon(
                  selected ? Icons.check_circle_outline : Icons.layers_outlined,
                  size: 20,
                  color: selected ? scheme.primary : scheme.onSurfaceVariant,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        entry.displayName,
                        style: theme.textTheme.titleMedium,
                      ),
                      const SizedBox(height: 4),
                      Text(status, style: detailStyle),
                    ],
                  ),
                ),
                if (!active && download != null) ...[
                  const SizedBox(width: 12),
                  download,
                ],
              ],
            ),
            const SizedBox(height: 12),
            specs,
          ] else ...[
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 2,
              children: [
                Text(
                  name,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontSize: 16,
                    letterSpacing: 0,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                Text(
                  selected && !active ? l10n.modelsInUse : status,
                  style: detailStyle?.copyWith(
                    color: selected ? scheme.primary : scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            if (variant.isNotEmpty || sizeText != null) ...[
              const SizedBox(height: 4),
              DefaultTextStyle.merge(
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontSize: 13,
                  letterSpacing: 0,
                ),
                child: specs,
              ),
            ],
            if (family != null &&
                family.isNotEmpty &&
                !normalized(name).contains(normalized(family))) ...[
              const SizedBox(height: 2),
              Text('${l10n.modelsFamily}  $family', style: detailStyle),
            ],
            if (entry.languages.isNotEmpty) ...[
              const SizedBox(height: 2),
              Text(
                modelLanguages(l10n, entry),
                style: detailStyle?.copyWith(
                  fontSize: 12,
                  height: 1.4,
                  letterSpacing: 0,
                ),
              ),
            ],
          ],
          if (hint != null) ...[
            SizedBox(height: windows ? 4 : 2),
            Text(hint!, style: detailStyle?.copyWith(height: 1.45)),
          ],
          if (entry.license case final license?) ...[
            SizedBox(height: windows ? 12 : 4),
            Text(license, style: detailStyle?.copyWith(height: 1.45)),
          ],
          if (active) ...[
            const SizedBox(height: 12),
            AppProgress(value: job!.progress?.ratio),
            Row(
              children: [
                if (job!.qwenPhase != null)
                  Expanded(
                    child: Text(
                      [
                        _qwenPhaseLabel(l10n, job!.qwenPhase!),
                        if (job!.progress?.ratio != null)
                          '${(job!.progress!.ratio! * 100).round()}%',
                      ].join(' · '),
                      style: detailStyle,
                    ),
                  )
                else if (job!.progress?.ratio != null)
                  Text(_progressLabel(l10n, job!.progress), style: detailStyle),
                const Spacer(),
                ActionButton.text(
                  onPressed: job!.cancelRequested ? null : onCancel,
                  child: Text(l10n.modelsCancel),
                ),
              ],
            ),
          ] else ...[
            if (job?.error case final error?)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(
                  '${l10n.modelsDownloadFailed} $error',
                  style: detailStyle?.copyWith(color: scheme.error),
                ),
              ),
            if (actions.isNotEmpty) ...[
              SizedBox(height: windows ? 12 : 6),
              Wrap(
                alignment: WrapAlignment.end,
                spacing: 8,
                runSpacing: 4,
                children: actions,
              ),
            ],
          ],
        ],
      ),
    );
  }
}

/// Percent while the total is known, otherwise an indeterminate "Downloading".
String _progressLabel(AppLocalizations l10n, ModelDownloadProgress? progress) {
  final ratio = progress?.ratio;
  if (ratio == null) return l10n.modelsDownloading;
  return '${(ratio * 100).round()}%';
}

String _qwenPhaseLabel(AppLocalizations l10n, Qwen3InstallPhase phase) =>
    switch (phase) {
      Qwen3InstallPhase.preparing => l10n.modelsQwen3Preparing,
      Qwen3InstallPhase.downloadingRuntime =>
        l10n.modelsQwen3DownloadingRuntime,
      Qwen3InstallPhase.downloadingModel => l10n.modelsQwen3DownloadingModel,
      Qwen3InstallPhase.extractingRuntime => l10n.modelsQwen3DownloadingRuntime,
      Qwen3InstallPhase.buildingEncoder ||
      Qwen3InstallPhase.buildingPrefill => l10n.modelsQwen3Building,
      Qwen3InstallPhase.verifying => l10n.modelsQwen3Verifying,
      Qwen3InstallPhase.ready => l10n.modelsQwen3Ready,
    };

String _formatBytes(int bytes) {
  if (bytes < 1024) return '$bytes B';
  const units = ['KB', 'MB', 'GB', 'TB'];
  var value = bytes.toDouble();
  var unit = 0;
  while (value >= 1024 && unit < units.length) {
    value /= 1024;
    unit++;
  }
  return '${value.toStringAsFixed(value >= 10 ? 0 : 1)} ${units[unit - 1]}';
}
