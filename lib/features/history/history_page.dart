import 'dart:async';

import 'package:fluent_ui/fluent_ui.dart' as fluent;
import 'package:flutter_miuix/miuix.dart' as miuix;
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';

import '../../app/components.dart';

import 'package:flutter/services.dart';

import '../../core/text/token_counter.dart';
import '../../core/text/transcript_export.dart';
import '../../data/search_repo.dart';
import '../../data/semantic_indexer.dart';
import '../../data/transcript_repo.dart';
import '../../l10n/app_localizations.dart';

/// How the query is matched. Semantic and hybrid need a loaded [embedder].
enum SearchMode { literal, semantic, hybrid }

/// History tab: local transcripts, search, and the trash flow.
///
/// Listens to [TranscriptRepo]'s ChangeNotifier, so a transcript saved by the
/// transcribe or queue page appears here without a manual refresh. The trash
/// scope searches the trash *alone* ([SearchRepo.searchLiteral] `onlyTrash`),
/// and permanent deletion is confirmed before a row is erased.
class HistoryPage extends StatefulWidget {
  const HistoryPage({
    super.key,
    required this.repo,
    required this.search,
    this.indexer,
    this.exportFiles,
    this.active = true,
    this.onSelectionChanged,
  });

  final TranscriptRepo repo;
  final SearchRepo search;
  final bool active;
  final ValueChanged<bool>? onSelectionChanged;

  /// The semantic indexer, when an embedding model is loaded. Drives the
  /// indexing status row and its retry/rebuild actions.
  final SemanticIndexer? indexer;

  /// Writes the selected transcripts; production asks the user for a folder.
  /// Tests inject a recorder and return how many files were written. Null
  /// means the user cancelled.
  final Future<int?> Function(List<TranscriptExport> files)? exportFiles;

  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> {
  final _query = TextEditingController();
  final _searchFocus = FocusNode();
  final _mobileScroll = ScrollController();
  final _mobileToolbar = GlobalKey();
  double? _beforeSelection;
  final _menu = fluent.FlyoutController();
  bool _searchExpanded = false;
  bool _trash = false;
  SearchMode _mode = SearchMode.literal;
  List<Transcript> _rows = const [];
  final Set<int> _selectedIds = {};
  bool _selectMode = false;
  bool _exporting = false;
  int? _selectedId;

  bool get _hasEmbedder => widget.search.embedder != null;
  bool get _selecting => _selectMode || _selectedIds.isNotEmpty;

  List<Transcript> get _selectedRows => [
    for (final row in _rows)
      if (_selectedIds.contains(row.id)) row,
  ];

  /// The literal terms to mark in results. Only a literal search has words that
  /// really occur in the text, so semantic/hybrid mark nothing: a semantic hit
  /// that shares no word with the query must not look like a literal one.
  List<String> get _hitTerms {
    if (_mode != SearchMode.literal) return const [];
    final query = _query.text.trim();
    if (query.isEmpty) return const [];
    return query.split(RegExp(r'\s+')).where((t) => t.isNotEmpty).toList();
  }

  @override
  void initState() {
    super.initState();
    widget.repo.addListener(_onRepoChanged);
    _searchFocus.addListener(_onSearchFocusChanged);
    _reload();
  }

  @override
  void didUpdateWidget(HistoryPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    // A rebuilt SearchRepo (e.g. an embedder was selected) arrives with the
    // same repo; only the repo itself needs re-listening.
    if (!identical(widget.repo, oldWidget.repo)) {
      oldWidget.repo.removeListener(_onRepoChanged);
      widget.repo.addListener(_onRepoChanged);
      _selectedIds.clear();
      _selectMode = false;
      if (_beforeSelection != null) {
        _beforeSelection = null;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && !_selecting) widget.onSelectionChanged?.call(false);
        });
      }
      _reload();
    } else if (!identical(widget.search, oldWidget.search)) {
      // The embedder changed: a semantic/hybrid mode may no longer be valid.
      if (!_hasEmbedder && _mode != SearchMode.literal) {
        _mode = SearchMode.literal;
      }
      _reload();
    }
  }

  @override
  void dispose() {
    widget.repo.removeListener(_onRepoChanged);
    _query.dispose();
    _mobileScroll.dispose();
    _searchFocus.dispose();
    _menu.dispose();
    super.dispose();
  }

  /// Repo mutations (a new transcript, a trash move) refresh the list.
  void _onRepoChanged() {
    if (mounted) _reload();
  }

  void _onSearchFocusChanged() {
    if (_searchExpanded && !_searchFocus.hasFocus && _query.text.isEmpty) {
      setState(() => _searchExpanded = false);
    }
  }

  /// Guards the async semantic/hybrid reloads: only the newest request may
  /// write [_rows], so a slow encode for an older query can never overwrite
  /// the result of a newer one, and a result arriving after dispose is
  /// dropped instead of a setState-after-dispose crash.
  int _reloadSeq = 0;

  void _showRows(List<Transcript> rows) {
    final visibleIds = rows.map((row) => row.id).toSet();
    setState(() {
      _rows = rows;
      _selectedIds.removeWhere((id) => !visibleIds.contains(id));
    });
  }

  void _reload() {
    final query = _query.text.trim();
    final mode = _hasEmbedder ? _mode : SearchMode.literal;
    final seq = ++_reloadSeq;
    if (query.isEmpty) {
      _showRows(_trash ? widget.repo.listTrash() : widget.repo.list());
      return;
    }
    if (mode == SearchMode.literal) {
      _showRows(widget.search.searchLiteral(query, onlyTrash: _trash));
      return;
    }
    // Semantic/hybrid embed on the worker isolate, so the rows land later.
    unawaited(() async {
      final rows = await (mode == SearchMode.semantic
          ? widget.search.searchSemantic(query, onlyTrash: _trash)
          : widget.search.searchHybrid(query, onlyTrash: _trash));
      if (!mounted || seq != _reloadSeq) return; // superseded or disposed
      _showRows(rows);
    }());
  }

  /// Compact status row for the semantic indexer: a live phase, its error, the
  /// retry/rebuild actions, and — while a job runs — measured progress with the
  /// live encode speed and the ETA that speed implies. Nothing here invents a
  /// figure: the bar, the rates and the ETA only appear once a chunk has really
  /// finished.
  Widget _indexStatus(AppLocalizations l10n) {
    final indexer = widget.indexer!;
    final theme = AppViewTheme.of(context);
    final scheme = theme.colorScheme;
    final detailStyle = theme.textTheme.bodySmall?.copyWith(
      color: scheme.onSurfaceVariant,
    );
    return ValueListenableBuilder<SemanticIndexPhase>(
      valueListenable: indexer.phase,
      builder: (context, phase, _) {
        return Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  if (phase == SemanticIndexPhase.running) ...[
                    const SizedBox(
                      width: 14,
                      height: 14,
                      child: AppSpinner(strokeWidth: 2),
                    ),
                    const SizedBox(width: 8),
                    Text(l10n.historyIndexing, style: detailStyle),
                  ] else if (phase == SemanticIndexPhase.failed) ...[
                    AppIcon(Icons.error_outline, size: 16, color: scheme.error),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '${l10n.historyIndexFailed}: ${indexer.lastError ?? ''}',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.error,
                        ),
                      ),
                    ),
                    ActionButton.text(
                      onPressed: indexer.indexPending,
                      child: Text(l10n.historyIndexRetry),
                    ),
                  ],
                  const Spacer(),
                  ActionButton.text(
                    onPressed: indexer.rebuild,
                    child: Text(l10n.historyIndexRebuild),
                  ),
                ],
              ),
              if (phase == SemanticIndexPhase.running)
                ValueListenableBuilder<SemanticIndexProgress>(
                  valueListenable: indexer.progress,
                  builder: (context, progress, _) {
                    // An empty pending set has no denominator to show.
                    if (progress.graphemesTotal == 0) {
                      return const SizedBox.shrink();
                    }
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 6),
                        AppProgress(value: progress.fraction),
                        const SizedBox(height: 6),
                        Text(
                          _progressDetail(l10n, progress),
                          style: detailStyle,
                        ),
                      ],
                    );
                  },
                ),
            ],
          ),
        );
      },
    );
  }

  /// `3/12 chunks  812 chars/s  ~2:10 left`, dropping each part that is not
  /// measured yet instead of printing a placeholder for it.
  static String _progressDetail(
    AppLocalizations l10n,
    SemanticIndexProgress progress,
  ) {
    final rate = progress.lastChunkGraphemesPerSecond;
    final remaining = progress.remaining;
    return [
      l10n.historyIndexChunks(progress.chunksDone, progress.chunksTotal),
      if (rate != null) l10n.historyIndexSpeed(rate.round()),
      if (remaining != null) l10n.historyIndexEta(_clock(remaining)),
    ].join('  ');
  }

  /// `2:10`, `45:00` — minutes and seconds, no locale-specific units, so an
  /// estimate that spans hours stays readable.
  static String _clock(Duration remaining) {
    final seconds = remaining.inSeconds % 60;
    return '${remaining.inMinutes}:${seconds.toString().padLeft(2, '0')}';
  }

  Future<void> _copy(Transcript row) async {
    final l10n = AppLocalizations.of(context);
    final feedback = AppFeedback(context);
    await Clipboard.setData(ClipboardData(text: row.text));
    feedback.show(l10n.historyCopied);
  }

  void _startSelection(Transcript row) {
    if (!_selecting && _mobileScroll.hasClients) {
      _searchFocus.unfocus();
      _beforeSelection = _mobileScroll.offset;
      // Removing the search controls should not scroll past the pressed row.
      final toolbarHeight = _mobileToolbar.currentContext?.size?.height ?? 0;
      _mobileScroll.jumpTo(
        (_mobileScroll.offset - toolbarHeight).clamp(0.0, double.infinity),
      );
      _selectMode = true;
      widget.onSelectionChanged?.call(true);
    }
    setState(() => _selectedIds.add(row.id));
  }

  void _toggleSelection(Transcript row) {
    setState(() {
      if (!_selectedIds.remove(row.id)) _selectedIds.add(row.id);
    });
  }

  void _clearSelection() {
    if (!_selecting) return;
    final offset = _beforeSelection;
    _beforeSelection = null;
    setState(() {
      _selectedIds.clear();
      _selectMode = false;
    });
    if (offset != null) {
      widget.onSelectionChanged?.call(false);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || _selecting || !_mobileScroll.hasClients) return;
        _mobileScroll.jumpTo(
          offset.clamp(0.0, _mobileScroll.position.maxScrollExtent),
        );
      });
    }
  }

  void _toggleSelectAll() {
    setState(() {
      final allSelected =
          _rows.isNotEmpty &&
          _rows.every((row) => _selectedIds.contains(row.id));
      if (allSelected) {
        _selectedIds.clear();
      } else {
        _selectedIds.addAll(_rows.map((row) => row.id));
      }
    });
  }

  Future<void> _copySelected() async {
    final rows = _selectedRows;
    if (rows.isEmpty) return;
    final l10n = AppLocalizations.of(context);
    final feedback = AppFeedback(context);
    await Clipboard.setData(
      ClipboardData(text: rows.map((row) => row.text).join('\n\n')),
    );
    if (!mounted) return;
    _clearSelection();
    feedback.show(l10n.historyCopiedMany(rows.length));
  }

  Future<void> _exportSelectedTxt() async {
    final rows = _selectedRows;
    if (rows.isEmpty || _exporting) return;
    final l10n = AppLocalizations.of(context);
    final feedback = AppFeedback(context);
    final used = <String>{};
    final files = [
      for (final row in rows)
        TranscriptExport(fileName: _exportFileName(row, used), text: row.text),
    ];
    setState(() => _exporting = true);
    try {
      final saved =
          await (widget.exportFiles?.call(files) ?? saveTranscriptTxts(files));
      if (!mounted || saved == null) return;
      _clearSelection();
      feedback.show(l10n.historyExportedMany(saved));
    } catch (error) {
      if (!mounted) return;
      feedback.show('${l10n.historyExportFailed}: $error');
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  /// A `.txt` name per row, taken from its title without the audio extension
  /// and de-duplicated within one export so nothing is overwritten.
  String _exportFileName(Transcript row, Set<String> used) {
    final base = row.title.split(RegExp(r'[\\/]')).last;
    final stem = base
        .replaceFirst(RegExp(r'\.[^.]+$'), '')
        .replaceAll(RegExp(r'[<>:"/\\|?*\x00-\x1F]'), '_')
        .trim();
    final safeStem = stem.isEmpty ? 'transcript_${row.id}' : stem;
    var name = '$safeStem.txt';
    var index = 2;
    while (!used.add(name.toLowerCase())) {
      name = '$safeStem ($index).txt';
      index++;
    }
    return name;
  }

  void _moveSelectedToTrash() {
    final ids = _selectedIds.toList();
    if (ids.isEmpty) return;
    _clearSelection();
    widget.repo.softDeleteMany(ids);
  }

  void _restoreSelected() {
    final ids = _selectedIds.toList();
    if (ids.isEmpty) return;
    _clearSelection();
    widget.repo.restoreMany(ids);
  }

  void _moveToTrash(Transcript row) {
    widget.repo.softDelete(row.id);
  }

  void _restore(Transcript row) {
    widget.repo.restore(row.id);
  }

  /// Permanent deletion is irreversible, so it asks first.
  Future<void> _confirmPurge(Transcript row) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showAppDialog<bool>(
      context: context,
      builder: (context) => AppDialog(
        title: Text(l10n.historyDeleteConfirmTitle),
        content: Text(l10n.historyDeleteConfirmBody),
        actions: [
          ActionButton.text(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.modelsCancel),
          ),
          ActionButton.primary(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.historyDeletePermanently),
          ),
        ],
      ),
    );
    if (confirmed == true) widget.repo.purge(row.id);
  }

  Future<void> _confirmPurgeSelected() async {
    final ids = _selectedIds.toList();
    if (ids.isEmpty) return;
    final l10n = AppLocalizations.of(context);
    final confirmed = await showAppDialog<bool>(
      context: context,
      builder: (context) => AppDialog(
        title: Text(l10n.historyDeleteConfirmTitle),
        content: Text(l10n.historyDeleteManyConfirmBody(ids.length)),
        actions: [
          ActionButton.text(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.modelsCancel),
          ),
          ActionButton.primary(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.historyDeletePermanently),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;
    _clearSelection();
    widget.repo.purgeMany(ids);
  }

  Widget _mobileSelectionHeader(AppLocalizations l10n) {
    final all = _rows.isNotEmpty && _selectedIds.length == _rows.length;
    final label = all ? l10n.historyDeselectAll : l10n.historySelectAll;
    final onTap = _rows.isEmpty ? null : _toggleSelectAll;
    final theme = AppViewTheme.of(context);
    final mx = miuix.MiuixTheme.maybeOf(context);
    final text = Container(
      constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
      padding: const EdgeInsets.symmetric(horizontal: 8),
      alignment: AlignmentDirectional.centerEnd,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          label,
          maxLines: 1,
          style: theme.textTheme.labelLarge?.copyWith(
            color: onTap == null
                ? theme.disabledColor
                : mx?.colors.primary ?? theme.colorScheme.primary,
            letterSpacing: 0,
          ),
        ),
      ),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Row(
        children: [
          AppIconButton(
            tooltip: l10n.modelsCancel,
            onPressed: _clearSelection,
            icon: const AppIcon(Icons.close),
          ),
          Expanded(
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  l10n.historySelectedCount(_selectedIds.length),
                  style: AppViewTheme.of(context).textTheme.titleMedium,
                  maxLines: 1,
                ),
              ),
            ),
          ),
          Expanded(
            child: Align(
              alignment: AlignmentDirectional.centerEnd,
              child: IntrinsicWidth(
                child: AppTooltip(
                  message: label,
                  child: mx == null
                      ? InkWell(onTap: onTap, child: text)
                      : miuix.MiuixPressable(onPressed: onTap, child: text),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _mobileSelectionActions(AppLocalizations l10n) {
    final theme = AppViewTheme.of(context);
    final scheme = theme.colorScheme;
    final miuixTheme = miuix.MiuixTheme.maybeOf(context);
    Widget action(
      IconData icon,
      String label,
      VoidCallback? callback, {
      bool destructive = false,
    }) {
      final onTap = _selectedIds.isEmpty ? null : callback;
      final color = onTap == null
          ? theme.disabledColor
          : destructive
          ? scheme.error
          : scheme.onSurface;
      final content = SizedBox(
        width: double.infinity,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AppIcon(icon, size: 22, color: color),
            const SizedBox(height: 4),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  maxLines: 1,
                  style: theme.textTheme.labelMedium?.copyWith(
                    fontSize: 12,
                    height: 1.25,
                    color: color,
                    letterSpacing: 0,
                  ),
                ),
              ),
            ),
          ],
        ),
      );
      return Expanded(
        child: AppTooltip(
          message: label,
          child: miuixTheme == null
              ? InkWell(onTap: onTap, child: content)
              : miuix.MiuixPressable(onPressed: onTap, child: content),
        ),
      );
    }

    return MobileBottomBar(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_trash) ...[
            action(
              Icons.restore_from_trash_outlined,
              l10n.historyRestore,
              _restoreSelected,
            ),
            action(
              Icons.delete_forever_outlined,
              l10n.historyDeletePermanently,
              _confirmPurgeSelected,
              destructive: true,
            ),
          ] else ...[
            action(
              Icons.download_outlined,
              l10n.historyExportTxt,
              _exporting ? null : _exportSelectedTxt,
            ),
            action(Icons.copy_outlined, l10n.historyCopy, _copySelected),
            action(
              Icons.delete_outline,
              l10n.historyMoveToTrash,
              _moveSelectedToTrash,
            ),
          ],
        ],
      ),
    );
  }

  Widget _selectionBar(AppLocalizations l10n) {
    final scheme = AppViewTheme.of(context).colorScheme;
    final hasSelection = _selectedIds.isNotEmpty;
    final allSelected =
        _rows.isNotEmpty && _rows.every((row) => _selectedIds.contains(row.id));
    return Container(
      height: 64,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: scheme.secondaryContainer,
        border: Border(bottom: BorderSide(color: scheme.outlineVariant)),
      ),
      child: Row(
        children: [
          AppIconButton(
            tooltip: l10n.modelsCancel,
            onPressed: _clearSelection,
            icon: const AppIcon(Icons.close),
          ),
          Expanded(
            child: Semantics(
              label: l10n.historySelectedCount(_selectedIds.length),
              child: Text(
                '${_selectedIds.length}',
                style: AppViewTheme.of(context).textTheme.titleMedium,
              ),
            ),
          ),
          AppIconButton(
            tooltip: allSelected
                ? l10n.historyDeselectAll
                : l10n.historySelectAll,
            onPressed: _toggleSelectAll,
            icon: AppIcon(allSelected ? Icons.deselect : Icons.select_all),
          ),
          AppIconButton(
            tooltip: l10n.historyExportTxt,
            onPressed: _exporting || !hasSelection ? null : _exportSelectedTxt,
            icon: const AppIcon(Icons.download_outlined),
          ),
          AppIconButton(
            tooltip: l10n.historyCopy,
            onPressed: hasSelection ? _copySelected : null,
            icon: const AppIcon(Icons.copy_all_outlined),
          ),
          if (_trash) ...[
            AppIconButton(
              tooltip: l10n.historyRestore,
              onPressed: hasSelection ? _restoreSelected : null,
              icon: const AppIcon(Icons.restore_from_trash_outlined),
            ),
            AppIconButton(
              tooltip: l10n.historyDeletePermanently,
              onPressed: hasSelection ? _confirmPurgeSelected : null,
              color: scheme.error,
              icon: const AppIcon(Icons.delete_forever_outlined),
            ),
          ] else
            AppIconButton(
              tooltip: l10n.historyMoveToTrash,
              onPressed: hasSelection ? _moveSelectedToTrash : null,
              icon: const AppIcon(Icons.delete_outline),
            ),
        ],
      ),
    );
  }

  List<AppMenuItem<VoidCallback>> _rowActions(
    AppLocalizations l10n,
    Transcript row,
  ) => [
    AppMenuItem(value: () => _copy(row), label: l10n.historyCopy),
    if (_trash) ...[
      AppMenuItem(value: () => _restore(row), label: l10n.historyRestore),
      AppMenuItem(
        value: () => _confirmPurge(row),
        label: l10n.historyDeletePermanently,
      ),
    ] else
      AppMenuItem(
        value: () => _moveToTrash(row),
        label: l10n.historyMoveToTrash,
      ),
  ];

  void _openRowMenu(AppLocalizations l10n, Transcript row, Offset position) {
    if (_menu.isOpen) return;
    _menu.showFlyout<void>(
      position: position,
      builder: (context) => fluent.MenuFlyout(
        items: [
          for (final action in _rowActions(l10n, row))
            fluent.MenuFlyoutItem(
              text: Text(action.label),
              onPressed: () {
                Navigator.of(context).pop();
                action.value();
              },
            ),
        ],
      ),
    );
  }

  Future<void> _openDetail(Transcript row) async {
    final l10n = AppLocalizations.of(context);
    await openAppPage<void>(
      context,
      (_) => _TranscriptDetailPage(
        row: row,
        highlightTerms: _hitTerms,
        onCopy: () => _copy(row),
        actionLabel: _trash ? l10n.historyRestore : l10n.historyMoveToTrash,
        onAction: () {
          if (_trash) {
            _restore(row);
          } else {
            _moveToTrash(row);
          }
          Navigator.of(context).maybePop();
        },
      ),
    );
    if (mounted) _reload();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) =>
        _workspace(context, constraints.maxWidth),
  );

  Widget _workspace(BuildContext context, double width) {
    final l10n = AppLocalizations.of(context);
    final theme = AppViewTheme.of(context);
    // Literal hit terms to mark in each row; empty for semantic/hybrid.
    final terms = _hitTerms;
    final mark = _markStyle(theme.colorScheme);
    final windows = fluent.FluentTheme.maybeOf(context) != null;
    final wide = width >= (windows ? 760 : 1000);
    final miuixTheme = miuix.MiuixTheme.maybeOf(context);
    final clear = _query.text.isEmpty
        ? null
        : AppIconButton(
            onPressed: () {
              _query.clear();
              _reload();
            },
            tooltip: MaterialLocalizations.of(context).deleteButtonTooltip,
            icon: const AppIcon(Icons.clear, size: 16),
          );
    final searchIcon = AppIcon(
      Icons.search,
      size: 18,
      color: windows ? null : theme.colorScheme.onSurfaceVariant,
    );
    final queryField = windows
        ? AppTextField(
            controller: _query,
            onChanged: (_) => _reload(),
            label: l10n.historySearchHint,
            leading: searchIcon,
            trailing: clear,
          )
        : miuixTheme != null
        ? DefaultTextStyle.merge(
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            child: miuix.MiuixInputField(
              label: l10n.historySearchHint,
              query: _query.text,
              focusNode: _searchFocus,
              expanded: _searchExpanded,
              onExpandedChange: (expanded) {
                if (expanded != _searchExpanded) {
                  setState(() => _searchExpanded = expanded);
                }
              },
              onQueryChange: (value) {
                _query.text = value;
                _reload();
              },
              onSearch: (_) => _searchFocus.unfocus(),
              leadingIcon: searchIcon,
              trailingIcon: SizedBox.square(dimension: 48, child: clear),
            ),
          )
        : SearchBar(
            controller: _query,
            onChanged: (_) => _reload(),
            hintText: l10n.historySearchHint,
            leading: searchIcon,
            trailing: [?clear],
            elevation: const WidgetStatePropertyAll(0),
            padding: const WidgetStatePropertyAll(
              EdgeInsets.symmetric(horizontal: 16),
            ),
            constraints: const BoxConstraints(minHeight: 56),
            textInputAction: TextInputAction.search,
          );
    final toolbar = _selecting
        ? [if (windows) _selectionBar(l10n)]
        : [
            Padding(
              padding: windows
                  ? EdgeInsets.fromLTRB(16, wide ? 20 : 8, 16, wide ? 24 : 4)
                  : const EdgeInsets.only(bottom: 8),
              child: windows && _rows.isNotEmpty
                  ? Row(
                      children: [
                        Expanded(child: queryField),
                        const SizedBox(width: 8),
                        ActionButton.secondary(
                          onPressed: () => setState(() => _selectMode = true),
                          child: Text(l10n.historySelectMultiple),
                        ),
                      ],
                    )
                  : queryField,
            ),
            Padding(
              padding: windows
                  ? const EdgeInsets.symmetric(horizontal: 16)
                  : EdgeInsets.zero,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: AppSegments<bool>(
                            expandedInsets: windows ? null : EdgeInsets.zero,
                            segments: [
                              ButtonSegment(
                                value: false,
                                label: Text(l10n.historyScopeHistory),
                              ),
                              ButtonSegment(
                                value: true,
                                label: Text(l10n.historyScopeTrash),
                              ),
                            ],
                            selected: {_trash},
                            onSelectionChanged: (selection) {
                              setState(() => _trash = selection.first);
                              _reload();
                            },
                          ),
                        ),
                      ),
                      if (windows || _rows.isNotEmpty)
                        const SizedBox(width: 12),
                      if (_rows.isNotEmpty)
                        Text(
                          '${_rows.length}',
                          style: theme.textTheme.labelMedium,
                        ),
                    ],
                  ),
                  SizedBox(height: windows && wide ? 16 : 4),
                  Row(
                    children: [
                      Expanded(
                        child: AppSegments<SearchMode>(
                          expandedInsets: EdgeInsets.zero,
                          segments: [
                            ButtonSegment(
                              value: SearchMode.literal,
                              label: Text(l10n.historySearchLiteral),
                            ),
                            ButtonSegment(
                              value: SearchMode.semantic,
                              enabled: _hasEmbedder,
                              label: Text(l10n.historySearchSemantic),
                            ),
                            ButtonSegment(
                              value: SearchMode.hybrid,
                              enabled: _hasEmbedder,
                              label: Text(l10n.historySearchHybrid),
                            ),
                          ],
                          selected: {_mode},
                          onSelectionChanged: (selection) {
                            setState(() => _mode = selection.first);
                            _reload();
                          },
                        ),
                      ),
                    ],
                  ),
                  if (!_hasEmbedder)
                    Padding(
                      padding: EdgeInsets.only(top: windows && wide ? 12 : 4),
                      child: Text(
                        l10n.historySearchSemanticOff,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                          height: 1.4,
                        ),
                      ),
                    ),
                  if (widget.indexer != null) _indexStatus(l10n),
                ],
              ),
            ),
            SizedBox(height: windows ? (wide ? 12 : 6) : 8),
          ];

    final results = SliverPadding(
      padding: windows
          ? wide
                ? const EdgeInsets.fromLTRB(16, 12, 16, 28)
                : const EdgeInsets.fromLTRB(12, 4, 12, 24)
          : mobilePagePadding.copyWith(top: 0),
      sliver: SliverList.separated(
        itemCount: _rows.length,
        separatorBuilder: (_, _) =>
            windows ? const AppDivider() : const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final row = _rows[index];
          final selected = _selectedIds.contains(row.id);
          final checkbox = _selecting
              ? AppCheckbox(
                  value: selected,
                  onChanged: (_) => _toggleSelection(row),
                )
              : null;
          final title = Text.rich(
            TextSpan(children: _highlight(row.title, terms, mark)),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: windows
                ? null
                : theme.textTheme.titleMedium?.copyWith(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                    letterSpacing: 0,
                  ),
          );
          final menu = _selecting
              ? null
              : AppMenu<VoidCallback>(
                  onSelected: (action) => action(),
                  itemBuilder: (_) => _rowActions(l10n, row),
                );
          final created = row.createdAt.toLocal();
          final strings = MaterialLocalizations.of(context);
          final date = strings.formatShortDate(created);
          final time = strings.formatTimeOfDay(
            TimeOfDay.fromDateTime(created),
            alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
          );
          final tile = AppListRow(
            key: ValueKey(row.id),
            contentPadding: windows
                ? null
                : const EdgeInsets.fromLTRB(16, 0, 12, 12),
            selected: _selecting ? selected : row.id == _selectedId,
            leading: windows ? checkbox : null,
            title: windows
                ? title
                : Row(
                    children: [
                      Expanded(child: title),
                      SizedBox.square(
                        dimension: 48,
                        child: Center(child: checkbox ?? menu),
                      ),
                    ],
                  ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (row.text.trim().isNotEmpty) ...[
                  Text.rich(
                    TextSpan(children: _highlight(row.text, terms, mark)),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: windows
                        ? null
                        : theme.textTheme.bodyMedium?.copyWith(
                            fontSize: 14,
                            height: 1.45,
                            letterSpacing: 0,
                            color: theme.colorScheme.onSurface,
                          ),
                  ),
                  SizedBox(height: windows ? 4 : 8),
                ],
                DefaultTextStyle.merge(
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    height: 1.4,
                    letterSpacing: 0,
                  ),
                  child: Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    spacing: 12,
                    runSpacing: 4,
                    children: [
                      Text('$date  $time'),
                      if (row.modelFamily case final family?
                          when family.isNotEmpty)
                        Text(
                          family,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                    ],
                  ),
                ),
              ],
            ),
            onTap: () => _selecting
                ? _toggleSelection(row)
                : wide
                ? setState(() => _selectedId = row.id)
                : _openDetail(row),
            onLongPress: () => _startSelection(row),
            onSecondaryTapDown: windows && !_selecting
                ? (details) => _openRowMenu(l10n, row, details.globalPosition)
                : null,
            trailing: windows ? menu : null,
          );
          return windows
              ? tile
              : AppSurface(
                  key: ValueKey(row.id),
                  padding: EdgeInsets.zero,
                  child: tile,
                );
        },
      ),
    );
    final empty = Text(
      _trash ? l10n.historyTrashEmpty : l10n.historyEmpty,
      textAlign: TextAlign.center,
      style: theme.textTheme.bodyMedium?.copyWith(
        color: theme.colorScheme.onSurfaceVariant,
      ),
    );
    final list = windows
        ? Column(
            children: [
              ...toolbar,
              Expanded(
                child: _rows.isEmpty
                    ? Center(child: empty)
                    : CustomScrollView(
                        key: const PageStorageKey('history-results'),
                        slivers: [results],
                      ),
              ),
            ],
          )
        : CustomScrollView(
            key: const PageStorageKey('history-results'),
            controller: _mobileScroll,
            slivers: [
              SliverPadding(
                padding: mobilePagePadding.copyWith(bottom: 0),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    key: _mobileToolbar,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: toolbar,
                  ),
                ),
              ),
              if (_rows.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: Padding(padding: mobilePagePadding, child: empty),
                  ),
                )
              else
                results,
            ],
          );
    final body = windows
        ? CallbackShortcuts(
            bindings: {
              if (_selecting)
                const SingleActivator(LogicalKeyboardKey.escape):
                    _clearSelection,
            },
            child: fluent.FlyoutTarget(controller: _menu, child: list),
          )
        : list;
    Widget content = body;
    if (wide) {
      Transcript? current;
      for (final row in _rows) {
        if (row.id == _selectedId) {
          current = row;
          break;
        }
      }
      content = Row(
        children: [
          SizedBox(width: (width * .36).clamp(280.0, 440.0), child: body),
          const AppDivider.vertical(width: 1, thickness: 1),
          Expanded(
            child: current == null
                ? Center(
                    child: windows && _rows.isEmpty
                        ? null
                        : Text(
                            l10n.historySelectPrompt,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                  )
                : _TranscriptDetailBody(
                    row: current,
                    highlightTerms: terms,
                    padding: const EdgeInsets.fromLTRB(28, 24, 28, 32),
                    onCopy: () => _copy(current!),
                    actionLabel: _trash
                        ? l10n.historyRestore
                        : l10n.historyMoveToTrash,
                    onAction: () {
                      final row = current!;
                      if (_trash) {
                        _restore(row);
                      } else {
                        _moveToTrash(row);
                      }
                      setState(() => _selectedId = null);
                    },
                  ),
          ),
        ],
      );
    }

    if (!windows) {
      content = Column(
        children: [
          if (_selecting) _mobileSelectionHeader(l10n),
          Expanded(key: const ValueKey('history-body'), child: content),
          if (_selecting) _mobileSelectionActions(l10n),
        ],
      );
    }
    return PopScope<void>(
      canPop: !widget.active || !_selecting,
      onPopInvokedWithResult: (didPop, _) {
        if (widget.active && !didPop) _clearSelection();
      },
      child: content,
    );
  }
}

/// Full-text detail for one transcript, with its real recorded statistics.
class _TranscriptDetailPage extends StatelessWidget {
  const _TranscriptDetailPage({
    required this.row,
    required this.onCopy,
    required this.actionLabel,
    required this.onAction,
    this.highlightTerms = const [],
  });

  final Transcript row;
  final VoidCallback onCopy;
  final String actionLabel;
  final VoidCallback onAction;

  /// Literal search terms to mark in the body; empty for a plain open, so the
  /// full text reads normally when it was not reached through a literal search.
  final List<String> highlightTerms;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AppSubpage(
      title: l10n.historyDetailTitle,
      body: _TranscriptDetailBody(
        row: row,
        onCopy: onCopy,
        actionLabel: actionLabel,
        onAction: onAction,
        highlightTerms: highlightTerms,
      ),
    );
  }
}

class _TranscriptDetailBody extends StatelessWidget {
  const _TranscriptDetailBody({
    required this.row,
    required this.onCopy,
    required this.actionLabel,
    required this.onAction,
    this.highlightTerms = const [],
    this.padding,
  });

  final Transcript row;
  final VoidCallback onCopy;
  final String actionLabel;
  final VoidCallback onAction;
  final List<String> highlightTerms;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = AppViewTheme.of(context);
    final scheme = theme.colorScheme;
    final localizations = MaterialLocalizations.of(context);
    final created =
        '${localizations.formatFullDate(row.createdAt.toLocal())} '
        '${localizations.formatTimeOfDay(TimeOfDay.fromDateTime(row.createdAt.toLocal()))}';
    final charsPerSec = row.totalMs == null
        ? null
        : graphemesPerSecond(row.text, Duration(milliseconds: row.totalMs!));

    final metrics = <(String, String)>[
      (l10n.historyDetailCreated, created),
      // Total wall clock for the run, shown with the same shape and label as
      // the transcribe page's elapsed tile.
      if (row.totalMs != null)
        (l10n.metricElapsed, _elapsedLabel(row.totalMs!)),
      if (row.engine != null) (l10n.transcribeEngineSection, row.engine!),
      if (row.backend != null) (l10n.transcribeBackend, row.backend!),
      if (row.modelPath != null)
        (l10n.transcribeModel, row.modelPath!.split(RegExp(r'[\\/]')).last),
      if (row.rtf != null) (l10n.metricRtf, row.rtf!.toStringAsFixed(2)),
      if (charsPerSec != null)
        (l10n.metricCharsPerSec, charsPerSec.toStringAsFixed(1)),
      if (row.audioSeconds != null)
        (l10n.historyDetailAudio, '${row.audioSeconds!.toStringAsFixed(1)} s'),
    ];

    return ListView(
      padding:
          padding ??
          (fluent.FluentTheme.maybeOf(context) == null
              ? mobilePagePadding
              : const EdgeInsets.fromLTRB(16, 8, 16, 32)),
      children: [
        Row(
          children: [
            Expanded(
              child: Text(row.title, style: theme.textTheme.titleMedium),
            ),
            AppIconButton(
              tooltip: l10n.historyCopy,
              onPressed: onCopy,
              icon: const AppIcon(Icons.copy_all_outlined),
            ),
            ActionButton.text(onPressed: onAction, child: Text(actionLabel)),
          ],
        ),
        if (row.audioPath != null) ...[
          const SizedBox(height: 8),
          Text(
            row.audioPath!,
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
        const SizedBox(height: 12),
        AppSurface(
          child: AppSelectableText.rich(
            TextSpan(
              children: _highlight(
                row.text,
                highlightTerms,
                _markStyle(scheme),
              ),
            ),
            style: theme.textTheme.bodyMedium?.copyWith(height: 1.65),
          ),
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 24,
          runSpacing: 12,
          children: [
            for (final (label, value) in metrics)
              Column(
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
                  Text(value, style: theme.textTheme.bodyMedium),
                ],
              ),
          ],
        ),
      ],
    );
  }
}

/// Marker for a literal search hit: a soft accent behind the real text, merged
/// with whatever style the surrounding text already has.
TextStyle _markStyle(ColorScheme scheme) => TextStyle(
  backgroundColor: scheme.tertiaryContainer,
  color: scheme.onTertiaryContainer,
  fontWeight: FontWeight.w600,
);

/// Splits [text] into spans, marking every occurrence of a literal search
/// [term]. Matching is a plain, case-insensitive substring scan of the original
/// string — no regex, so query text can never become a pattern, and the
/// original casing is kept in the output. Nothing is marked when nothing
/// matches, so a semantic hit that shares no word with the query stays plain.
List<TextSpan> _highlight(String text, List<String> terms, TextStyle mark) {
  if (terms.isEmpty) return [TextSpan(text: text)];
  final lower = text.toLowerCase();
  final hits = <(int, int)>[];
  for (final term in terms) {
    final needle = term.toLowerCase();
    if (needle.isEmpty) continue;
    for (
      var at = lower.indexOf(needle);
      at >= 0;
      at = lower.indexOf(needle, at + needle.length)
    ) {
      hits.add((at, at + needle.length));
    }
  }
  if (hits.isEmpty) return [TextSpan(text: text)];
  hits.sort((a, b) => a.$1.compareTo(b.$1));

  final spans = <TextSpan>[];
  var cursor = 0;
  for (final (start, end) in hits) {
    if (start < cursor) continue; // already covered by an earlier hit
    if (start > cursor) {
      spans.add(TextSpan(text: text.substring(cursor, start)));
    }
    spans.add(TextSpan(text: text.substring(start, end), style: mark));
    cursor = end;
  }
  if (cursor < text.length) {
    spans.add(TextSpan(text: text.substring(cursor)));
  }
  return spans;
}

/// Wall clock as `500ms` or `2.0s` — the same shape the transcribe page's
/// elapsed tile uses, so one run reads the same in both places.
String _elapsedLabel(int millis) =>
    millis < 1000 ? '${millis}ms' : '${(millis / 1000).toStringAsFixed(1)}s';
