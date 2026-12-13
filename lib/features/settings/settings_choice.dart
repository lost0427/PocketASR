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
    this.leading,
    this.materialIcon,
    this.desktopTitle,
    this.tooltip,
    this.swatches,
  });

  final String title;
  final T value;
  final Map<T, String> options;
  final ValueChanged<T> onChanged;
  final Widget? leading;
  final IconData? materialIcon;
  final Widget? desktopTitle;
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
    final icon = materialIcon == null ? leading : Icon(materialIcon, size: 22);
    if (miuix.MiuixTheme.maybeOf(context) case final theme?) {
      final values = options.keys.toList(growable: false);
      return miuix.MiuixTheme(
        data: theme.copyWith(
          textStyles: theme.textStyles.copy(
            headline1: theme.textStyles.headline1.copyWith(
              fontSize: 16,
              letterSpacing: 0,
            ),
          ),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: miuix.MiuixOverlayDropdownPreference(
            title: title,
            // The native row supplies 8 of the 12 dp icon gap.
            startAction: icon == null
                ? null
                : Padding(
                    padding: const EdgeInsetsDirectional.only(end: 4),
                    child: SizedBox.square(
                      dimension: 24,
                      child: Center(child: icon),
                    ),
                  ),
            insideMargin: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 8,
            ),
            items: options.values.toList(growable: false),
            selectedIndex: values.indexOf(value),
            onSelectedIndexChange: (index) => onChanged(values[index]),
          ),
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
      animated: !MediaQuery.disableAnimationsOf(context),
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
        builder: (context, constraints) => MobileSettingRow(
          leading: icon,
          title: Text(title),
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
                        ?.copyWith(color: scheme.primary),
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
