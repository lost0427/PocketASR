import 'package:fluent_ui/fluent_ui.dart' as fluent;
import 'package:flutter/services.dart' show HapticFeedback;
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
    // Keep popup scroll offsets separate from ExpansionTile's stored bool.
    // HomeShell keeps inactive tabs mounted. Retire their menu anchors when
    // it disables tickers so that no overlay can outlive the visible tab.
    final menuKey = PageStorageKey((
      title,
      TickerMode.valuesOf(context).enabled,
    ));
    final mx = miuix.MiuixTheme.maybeOf(context)?.colors;
    return MenuAnchor(
      key: menuKey,
      animated: !MediaQuery.disableAnimationsOf(context),
      clipBehavior: Clip.antiAlias,
      style: MenuStyle(
        alignment: AlignmentDirectional.bottomEnd,
        padding: const WidgetStatePropertyAll(EdgeInsets.zero),
        backgroundColor: mx == null
            ? null
            : WidgetStatePropertyAll(mx.surfaceContainer),
        shape: mx == null
            ? null
            : const WidgetStatePropertyAll(
                RoundedRectangleBorder(
                  borderRadius: BorderRadius.all(Radius.circular(16)),
                ),
              ),
      ),
      menuChildren: [
        for (final entry in options.entries)
          if (mx != null)
            Builder(
              builder: (context) {
                final selected = entry.key == value;
                return Semantics(
                  selected: selected,
                  inMutuallyExclusiveGroup: true,
                  child: miuix.MiuixPressable(
                    onPressed: () {
                      HapticFeedback.selectionClick();
                      MenuController.maybeOf(context)?.close();
                      onChanged(entry.key);
                    },
                    child: Container(
                      constraints: const BoxConstraints(
                        minHeight: 48,
                        minWidth: 200,
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 12,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              entry.value,
                              style: TextStyle(
                                fontSize: 16,
                                letterSpacing: 0,
                                color: selected ? mx.primary : mx.onSurface,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          SizedBox.square(
                            dimension: 20,
                            child: selected
                                ? Icon(Icons.check, size: 20, color: mx.primary)
                                : null,
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            )
          else
            RadioMenuButton<T>(
              style: const ButtonStyle(
                minimumSize: WidgetStatePropertyAll(Size(0, 48)),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                shape: WidgetStatePropertyAll(RoundedRectangleBorder()),
              ),
              value: entry.key,
              groupValue: value,
              onChanged: (next) {
                if (next != null) onChanged(next);
              },
              child: Text(entry.value),
            ),
      ],
      builder: (context, controller, _) => _row(context, icon, () {
        if (mx != null) HapticFeedback.selectionClick();
        controller.isOpen ? controller.close() : controller.open();
      }),
    );
  }

  Widget _row(BuildContext context, Widget? icon, VoidCallback open) {
    final scheme = Theme.of(context).colorScheme;
    final mx = miuix.MiuixTheme.maybeOf(context)?.colors;
    return LayoutBuilder(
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
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: mx?.onSurfaceVariantActions ?? scheme.primary,
                  ),
                ),
              ),
              SizedBox(width: mx == null ? 4 : 8),
              if (mx != null)
                miuix.MiuixDropdownArrowEndAction(
                  actionColor: mx.onSurfaceVariantActions,
                )
              else
                Icon(
                  Icons.expand_more,
                  size: 20,
                  color: scheme.onSurfaceVariant,
                ),
            ],
          ),
        ),
        onTap: open,
      ),
    );
  }
}
