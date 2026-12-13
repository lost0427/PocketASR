import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';

import '../../app/components.dart';

import '../../app/app_state.dart';
import '../../engine/model_catalog.dart';
import '../../l10n/app_localizations.dart';
import 'model_library.dart';

Future<void> showDownloadedModelPicker({
  required BuildContext context,
  required ModelLibrary library,
  required AppState state,
  VoidCallback? onManageModels,
}) => showAppPanel(
  context: context,
  builder: (context) => _DownloadedModelDialog(
    library: library,
    state: state,
    onManageModels: onManageModels,
  ),
);

final _variantSuffix = RegExp(
  r' \((sherpa-\S+|CrispEmbed) (.+)\)$',
  caseSensitive: false,
);

(String, String) modelLabel(String value, String? engine, String? quant) {
  final suffix = _variantSuffix.firstMatch(value);
  final shortQuant = suffix?[2];
  final name = suffix != null
      ? value.substring(0, suffix.start)
      : quant != null && value.endsWith(' ($quant)')
      ? value.substring(0, value.length - quant.length - 3)
      : value;
  return (
    name,
    [
      suffix?[1] ?? engine,
      shortQuant != null && quant != null && quant.startsWith('$shortQuant-')
          ? quant
          : shortQuant ?? quant,
    ].whereType<String>().where((part) => part.isNotEmpty).join(' '),
  );
}

String modelLanguages(AppLocalizations l10n, ModelEntry entry) => entry
    .languages
    .map(
      (code) => switch (code) {
        'zh' => l10n.modelLanguageZh,
        'en' => l10n.modelLanguageEn,
        'yue' => l10n.modelLanguageYue,
        'ja' => l10n.modelLanguageJa,
        'ko' => l10n.modelLanguageKo,
        _ => code,
      },
    )
    .join(l10n.localeName.startsWith('zh') ? '、' : ', ');

class ModelSelectionRow extends StatelessWidget {
  const ModelSelectionRow({
    super.key,
    required this.library,
    required this.state,
    required this.emptyLabel,
    required this.onTap,
  });

  final ModelLibrary? library;
  final AppState? state;
  final String emptyLabel;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = AppViewTheme.of(context);
    final current = state;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 64),
      child: AppListRow(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: const AppIcon(Icons.layers_outlined, size: 20),
        title: current == null
            ? Text(emptyLabel)
            : SelectedModelName(
                library: library,
                state: current,
                emptyLabel: emptyLabel,
                showVariant: true,
                style: theme.textTheme.titleMedium,
              ),
        trailing: AppIcon(
          Icons.chevron_right,
          size: 20,
          color: theme.colorScheme.onSurfaceVariant,
        ),
        enabled: onTap != null,
        onTap: onTap,
      ),
    );
  }
}

/// Resolves the catalog display name for the current selection. Legacy manual
/// selections fall back to their file name, but cannot be created by this UI.
class SelectedModelName extends StatelessWidget {
  const SelectedModelName({
    super.key,
    required this.library,
    required this.state,
    required this.emptyLabel,
    this.maxLines = 1,
    this.overflow = TextOverflow.ellipsis,
    this.style,
    this.showVariant = false,
  });

  final ModelLibrary? library;
  final AppState state;
  final String emptyLabel;
  final int maxLines;
  final TextOverflow overflow;
  final TextStyle? style;
  final bool showVariant;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: state,
    builder: (context, _) => _buildName(context),
  );

  Widget _buildName(BuildContext context) {
    final path = state.modelSpec?.path;
    if (path == null) {
      return Text(
        emptyLabel,
        maxLines: maxLines,
        overflow: overflow,
        style: style,
      );
    }
    final source = library;
    if (source == null) return _text(context, _fileName(path));
    final currentName = source.currentData?.entryForPath(path)?.displayName;
    if (currentName != null) return _text(context, currentName);
    return FutureBuilder<ModelLibraryData>(
      future: source.data,
      builder: (context, snapshot) {
        final name = snapshot.data?.entryForPath(path)?.displayName;
        return _text(context, name ?? _fileName(path));
      },
    );
  }

  Widget _text(BuildContext context, String value) {
    if (!showVariant) {
      return Text(value, maxLines: maxLines, overflow: overflow, style: style);
    }
    final theme = AppViewTheme.of(context);
    final (name, variant) = modelLabel(value, state.engineId, state.modelQuant);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: style),
        if (variant.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(
            variant,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              height: 1.4,
            ),
          ),
        ],
      ],
    );
  }

  static String _fileName(String path) => path.split(RegExp(r'[\\/]')).last;
}

class _DownloadedModelDialog extends StatelessWidget {
  const _DownloadedModelDialog({
    required this.library,
    required this.state,
    required this.onManageModels,
  });

  final ModelLibrary library;
  final AppState state;
  final VoidCallback? onManageModels;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AppPanel(
      title: l10n.modelPickerTitle,
      content: SizedBox(
        width: 480,
        child: FutureBuilder<ModelLibraryData>(
          future: library.data,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(
                  snapshot.error.toString(),
                  style: AppViewTheme.of(context).textTheme.bodySmall,
                ),
              );
            }
            final data = snapshot.data;
            if (data == null) {
              return const SizedBox(
                height: 120,
                child: Center(child: AppSpinner()),
              );
            }
            return ListenableBuilder(
              listenable: state,
              builder: (context, _) => _list(context, data),
            );
          },
        ),
      ),
      footer: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (onManageModels != null)
            ActionButton.text(
              onPressed: () {
                Navigator.of(context).pop();
                onManageModels!();
              },
              icon: const AppIcon(Icons.download_outlined),
              label: Text(l10n.modelPickerManage),
            ),
          ActionButton.secondary(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(l10n.modelsCancel),
          ),
        ],
      ),
    );
  }

  Widget _list(BuildContext context, ModelLibraryData data) {
    final l10n = AppLocalizations.of(context);
    final models = data.downloadedAsrModels;
    if (models.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppIcon(
              Icons.download_for_offline_outlined,
              size: 32,
              color: AppViewTheme.of(context).colorScheme.onSurfaceVariant,
            ),
            const SizedBox(height: 12),
            Text(
              l10n.modelPickerEmpty,
              textAlign: TextAlign.center,
              style: AppViewTheme.of(context).textTheme.bodyMedium,
            ),
          ],
        ),
      );
    }

    final selectedPath = state.modelSpec?.path;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (state.engineBusy)
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const AppIcon(Icons.sync, size: 18),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    l10n.modelsBusyNote,
                    style: AppViewTheme.of(context).textTheme.bodySmall,
                  ),
                ),
              ],
            ),
          ),
        for (final (index, entry) in models.indexed) ...[
          if (index > 0) const SizedBox(height: 4),
          _modelTile(context, data, entry, selectedPath),
        ],
      ],
    );
  }

  Widget _modelTile(
    BuildContext context,
    ModelLibraryData data,
    ModelEntry entry,
    String? selectedPath,
  ) {
    final selected = data.store.pathFor(entry) == selectedPath;
    final theme = AppViewTheme.of(context);
    final l10n = AppLocalizations.of(context);
    final (name, variant) = modelLabel(
      entry.displayName,
      entry.engine,
      entry.quant,
    );
    final languages = modelLanguages(l10n, entry);
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: AppListRow(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 10,
          vertical: 10,
        ),
        leading: AppIcon(
          _engineIcon(entry),
          size: 22,
          color: theme.colorScheme.onSurfaceVariant,
        ),
        title: Text(
          name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.titleMedium?.copyWith(
            fontSize: 16,
            letterSpacing: 0,
          ),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (variant.isNotEmpty)
              Text(
                variant,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontSize: 13,
                  height: 1.45,
                ),
              ),
            if (languages.isNotEmpty)
              Text(
                languages,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  height: 1.45,
                ),
              ),
          ],
        ),
        trailing: SizedBox.square(
          dimension: 22,
          child: selected
              ? AppIcon(Icons.check, size: 22, color: theme.colorScheme.primary)
              : null,
        ),
        enabled: !state.engineBusy,
        selected: selected,
        onTap: state.engineBusy
            ? null
            : () {
                state.selectModel(
                  spec: data.store.specFor(entry),
                  engineId: entry.engine ?? state.engineId,
                  family: entry.family,
                  quant: entry.quant,
                );
                Navigator.of(context).pop();
              },
      ),
    );
  }

  static IconData _engineIcon(ModelEntry entry) =>
      entry.engine == 'sherpa' ? Icons.hub_outlined : Icons.memory_outlined;
}
