import 'package:fluent_ui/fluent_ui.dart' as fluent;
import 'package:flutter_miuix/miuix.dart' as miuix;
import 'package:material_ui/material_ui.dart';

import '../../app/components.dart';

class SettingsChoice<T> extends StatelessWidget {
  const SettingsChoice({
    super.key,
    required this.title,
    required this.value,
    required this.options,
    required this.onChanged,
    this.summary,
    this.leading,
    this.desktopTitle,
    this.horizontalPadding = 16,
    this.tooltip,
    this.swatches,
  });

  final String title;
  final T value;
  final Map<T, String> options;
  final ValueChanged<T> onChanged;
  final String? summary;
  final Widget? leading;
  final Widget? desktopTitle;
  final double horizontalPadding;
  final String? tooltip;
  final Map<T, Color>? swatches;

  Widget _optionLabel(T option, String label) {
    final color = swatches?[option];
    if (color == null) return Text(label);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          child: const SizedBox.square(dimension: 12),
        ),
        const SizedBox(width: 8),
        Flexible(child: Text(label)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (miuix.MiuixTheme.maybeOf(context) != null) {
      final values = options.keys.toList(growable: false);
      return ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: miuix.MiuixOverlayDropdownPreference(
          title: title,
          summary: summary,
          startAction: leading,
          insideMargin: EdgeInsets.symmetric(
            horizontal: horizontalPadding,
            vertical: 12,
          ),
          items: options.values.toList(growable: false),
          selectedIndex: values.indexOf(value),
          onSelectedIndexChange: (index) => onChanged(values[index]),
        ),
      );
    }
    if (fluent.FluentTheme.maybeOf(context) != null) {
      final control = fluent.ComboBox<T>(
        isExpanded: true,
        value: value,
        items: [
          for (final entry in options.entries)
            fluent.ComboBoxItem(
              value: entry.key,
              child: _optionLabel(entry.key, entry.value),
            ),
        ],
        onChanged: (next) {
          if (next != null) onChanged(next);
        },
      );
      return AppSettingRow(
        title: desktopTitle ?? Text(title),
        subtitle: summary == null ? null : Text(summary!),
        leading: leading,
        control: SizedBox(
          width: AppSettingRow.controlWidth,
          child: tooltip == null
              ? control
              : AppTooltip(message: tooltip!, child: control),
        ),
      );
    }
    final scheme = Theme.of(context).colorScheme;
    return MenuAnchor(
      style: const MenuStyle(alignment: AlignmentDirectional.bottomEnd),
      menuChildren: [
        for (final entry in options.entries)
          RadioMenuButton<T>(
            value: entry.key,
            groupValue: value,
            onChanged: (next) {
              if (next != null) onChanged(next);
            },
            child: Text(entry.value),
          ),
      ],
      builder: (context, controller, _) => LayoutBuilder(
        builder: (context, constraints) => ListTile(
          minTileHeight: 56,
          contentPadding: EdgeInsets.symmetric(horizontal: horizontalPadding),
          leading: leading,
          title: Text(title),
          subtitle: summary == null ? null : Text(summary!),
          trailing: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: constraints.maxWidth * .42),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: Text(
                    options[value]!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.end,
                    style: Theme.of(context).textTheme.bodyMedium
                        ?.copyWith(color: scheme.onSurfaceVariant),
                  ),
                ),
                const SizedBox(width: 4),
                Icon(
                  Icons.expand_more,
                  size: 20,
                  color: scheme.onSurfaceVariant,
                ),
              ],
            ),
          ),
          onTap: () =>
              controller.isOpen ? controller.close() : controller.open(),
        ),
      ),
    );
  }
}
