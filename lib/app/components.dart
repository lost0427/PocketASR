import 'package:fluent_ui/fluent_ui.dart' as fluent;
import 'package:flutter_miuix/miuix.dart' as miuix;
import 'package:material_ui/material_ui.dart';

import 'desktop_shell.dart' show ShellDestination;
import 'theme.dart';

export 'app_icon.dart';

const mobilePageGutter = 16.0;
const mobilePagePadding = EdgeInsets.fromLTRB(
  mobilePageGutter,
  12,
  mobilePageGutter,
  16,
);

class AppNavigationBar extends StatelessWidget {
  const AppNavigationBar({
    super.key,
    required this.destinations,
    required this.selectedIndex,
    required this.onDestinationSelected,
  });

  final List<ShellDestination> destinations;
  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;

  @override
  Widget build(BuildContext context) {
    final scheme = AppViewTheme.of(context).colorScheme;
    final miuixColors = miuix.MiuixTheme.maybeOf(context)?.colors;
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 200);
    final scaler = MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.6);

    Widget item(int index, ShellDestination destination) {
      final selected = index == selectedIndex;
      final color = selected ? scheme.primary : scheme.onSurfaceVariant;
      void select() => onDestinationSelected(index);

      final content = TweenAnimationBuilder<Color?>(
        tween: ColorTween(begin: color, end: color),
        duration: duration,
        curve: Curves.easeOut,
        builder: (context, tint, _) => Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Icon(
              selected ? destination.selectedIcon : destination.icon,
              size: 24,
              color: tint,
            ),
            const SizedBox(height: 4),
            // Reserve the same line box even when one long label scales down.
            SizedBox(
              height: scaler.scale(12) * 1.25,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    destination.label,
                    maxLines: 1,
                    textScaler: scaler,
                    style: TextStyle(
                      fontSize: 12,
                      height: 1.25,
                      letterSpacing: 0,
                      fontWeight: selected ? FontWeight.w500 : FontWeight.w400,
                      color: tint,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
      return Expanded(
        child: Semantics(
          container: true,
          excludeSemantics: true,
          label: destination.label,
          selected: selected,
          button: true,
          onTap: select,
          child: miuixColors == null
              ? InkWell(onTap: select, child: content)
              : miuix.MiuixPressable(onPressed: select, child: content),
        ),
      );
    }

    return MobileBottomBar(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (index, destination) in destinations.indexed)
            item(index, destination),
        ],
      ),
    );
  }
}

class MobileBottomBar extends StatelessWidget {
  const MobileBottomBar({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scheme = AppViewTheme.of(context).colorScheme;
    final miuixColors = miuix.MiuixTheme.maybeOf(context)?.colors;
    return Material(
      color: miuixColors?.surface ?? scheme.surfaceContainer,
      child: DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(
              width: 0,
              color: scheme.onSurface.withValues(alpha: 0.1),
            ),
          ),
        ),
        child: SafeArea(
          top: false,
          maintainBottomViewPadding: true,
          child: SizedBox(height: 64, child: child),
        ),
      ),
    );
  }
}

enum _ActionKind { primary, secondary, tonal, text }

class ActionButton extends StatelessWidget {
  const ActionButton.primary({
    super.key,
    required this.onPressed,
    this.child,
    this.label,
    this.icon,
    this.style,
  }) : _kind = _ActionKind.primary;

  const ActionButton.secondary({
    super.key,
    required this.onPressed,
    this.child,
    this.label,
    this.icon,
    this.style,
  }) : _kind = _ActionKind.secondary;

  const ActionButton.tonal({
    super.key,
    required this.onPressed,
    this.child,
    this.label,
    this.icon,
    this.style,
  }) : _kind = _ActionKind.tonal;

  const ActionButton.text({
    super.key,
    required this.onPressed,
    this.child,
    this.label,
    this.icon,
    this.style,
  }) : _kind = _ActionKind.text;

  final _ActionKind _kind;
  final VoidCallback? onPressed;
  final Widget? child;
  final Widget? icon;
  final Widget? label;
  final ButtonStyle? style;

  @override
  Widget build(BuildContext context) {
    final caption = child ?? label!;
    final glyph = icon;
    final desktop = fluent.FluentTheme.maybeOf(context) != null;
    final useMiuix = miuix.MiuixTheme.maybeOf(context) != null;
    if (desktop || useMiuix) {
      final content = glyph == null
          ? caption
          : Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Builder(
                  builder: (context) => IconTheme.merge(
                    data: IconThemeData(
                      size: 16,
                      color: DefaultTextStyle.of(context).style.color,
                    ),
                    child: glyph,
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(child: caption),
              ],
            );
      if (desktop) {
        return switch (_kind) {
          _ActionKind.primary => fluent.FilledButton(
            onPressed: onPressed,
            child: content,
          ),
          _ActionKind.text => fluent.HyperlinkButton(
            onPressed: onPressed,
            child: content,
          ),
          _ => fluent.Button(onPressed: onPressed, child: content),
        };
      }
      return miuix.MiuixButton(
        onPressed: onPressed,
        enabled: onPressed != null,
        minHeight: 44,
        insideMargin: EdgeInsets.symmetric(
          horizontal: _kind == _ActionKind.text ? 8 : 12,
          vertical: 8,
        ),
        colors: switch (_kind) {
          _ActionKind.primary => miuix.MiuixButtonDefaults.buttonColorsPrimary(
            context,
          ),
          _ActionKind.text => miuix.MiuixButtonColors(
            color: Colors.transparent,
            disabledColor: Colors.transparent,
            contentColor: miuix.MiuixTheme.of(context).colors.primary,
            disabledContentColor: miuix.MiuixTheme.of(context)
                .colors
                .onSurfaceVariantSummary,
          ),
          _ => null,
        },
        child: content,
      );
    }
    return switch (_kind) {
      _ActionKind.primary =>
        glyph == null
            ? FilledButton(onPressed: onPressed, style: style, child: caption)
            : FilledButton.icon(
                onPressed: onPressed,
                style: style,
                icon: glyph,
                label: caption,
              ),
      _ActionKind.secondary =>
        glyph == null
            ? OutlinedButton(onPressed: onPressed, style: style, child: caption)
            : OutlinedButton.icon(
                onPressed: onPressed,
                style: style,
                icon: glyph,
                label: caption,
              ),
      _ActionKind.tonal =>
        glyph == null
            ? FilledButton.tonal(
                onPressed: onPressed,
                style: style,
                child: caption,
              )
            : FilledButton.tonalIcon(
                onPressed: onPressed,
                style: style,
                icon: glyph,
                label: caption,
              ),
      _ActionKind.text =>
        glyph == null
            ? TextButton(onPressed: onPressed, style: style, child: caption)
            : TextButton.icon(
                onPressed: onPressed,
                style: style,
                icon: glyph,
                label: caption,
              ),
    };
  }
}

class AppProgress extends StatelessWidget {
  const AppProgress({
    super.key,
    this.value,
    this.minHeight = 4,
    this.backgroundColor,
  });

  final double? value;
  final double minHeight;
  final Color? backgroundColor;

  @override
  Widget build(BuildContext context) {
    if (fluent.FluentTheme.maybeOf(context) != null) {
      final fraction = value;
      return fluent.ProgressBar(
        value: fraction == null ? null : fraction * 100,
      );
    }
    if (miuix.MiuixTheme.maybeOf(context) != null) {
      return miuix.MiuixLinearProgressIndicator(
        progress: value,
        height: minHeight,
      );
    }
    return LinearProgressIndicator(
      value: value,
      minHeight: minHeight,
      backgroundColor: backgroundColor,
    );
  }
}

class AppSurface extends StatelessWidget {
  const AppSurface({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.margin,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;

  @override
  Widget build(BuildContext context) {
    if (fluent.FluentTheme.maybeOf(context) != null) {
      return fluent.Card(padding: padding, margin: margin, child: child);
    }
    if (miuix.MiuixTheme.maybeOf(context) != null) {
      final card = miuix.MiuixCard(insideMargin: padding, child: child);
      return Padding(
        padding: margin ?? EdgeInsets.zero,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(card.cornerRadius),
          child: card,
        ),
      );
    }
    return Card.filled(
      margin: margin,
      clipBehavior: Clip.antiAlias,
      child: Padding(padding: padding, child: child),
    );
  }
}

Future<void> showAppPanel({
  required BuildContext context,
  required WidgetBuilder builder,
}) {
  if (fluent.FluentTheme.maybeOf(context) != null ||
      miuix.MiuixTheme.maybeOf(context) != null) {
    return showAppDialog<void>(context: context, builder: builder);
  }
  return showModalBottomSheet<void>(
    context: context,
    useSafeArea: true,
    isScrollControlled: true,
    builder: builder,
  );
}

/// Scroll the panel's contents independently of the actions above the keyboard.
class AppPanel extends StatelessWidget {
  const AppPanel({
    super.key,
    required this.title,
    required this.content,
    required this.footer,
  });

  final String title;
  final Widget content;
  final Widget footer;

  @override
  Widget build(BuildContext context) {
    if (fluent.FluentTheme.maybeOf(context) != null) {
      return AppDialog(
        title: Text(title),
        content: content,
        actions: [SizedBox(width: double.infinity, child: footer)],
      );
    }
    final mx = miuix.MiuixTheme.maybeOf(context);
    final panel = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          title,
          textAlign: mx == null ? TextAlign.start : TextAlign.center,
          style: mx == null
              ? Theme.of(context).textTheme.titleLarge
              : mx.textStyles.title4.copyWith(
                  fontWeight: FontWeight.w500,
                  color: mx.colors.onSurface,
                ),
        ),
        SizedBox(height: mx == null ? 16 : 12),
        Flexible(child: SingleChildScrollView(child: content)),
        const SizedBox(height: 12),
        footer,
      ],
    );
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    if (mx != null) {
      // The overlay lays its content out unbounded inside a Column. Reserve
      // the native 12 dp outer margin and 24 dp on each side of the panel.
      final screen = MediaQuery.sizeOf(context);
      final limit = screen.shortestSide >= 600
          ? screen.height * 2 / 3
          : screen.height;
      return LayoutBuilder(
        builder: (context, constraints) {
          // The dialog route has already removed the system safe area.
          final visible = constraints.maxHeight - keyboard;
          return AppDialog(
            content: ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: (visible.clamp(0.0, limit) - 60).clamp(0.0, limit),
              ),
              child: panel,
            ),
          );
        },
      );
    }
    return Padding(
      padding: EdgeInsets.only(bottom: keyboard),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
          child: panel,
        ),
      ),
    );
  }
}

class AppDialog extends StatelessWidget {
  const AppDialog({
    super.key,
    this.title,
    this.content,
    this.actions,
    this.contentPadding,
  });

  final Widget? title;
  final Widget? content;
  final List<Widget>? actions;
  final EdgeInsetsGeometry? contentPadding;

  @override
  Widget build(BuildContext context) {
    if (fluent.FluentTheme.maybeOf(context) != null) {
      return fluent.ContentDialog(
        title: title,
        content: content == null ? null : SingleChildScrollView(child: content),
        actions: actions,
        constraints: const BoxConstraints(maxWidth: 520),
      );
    }
    if (miuix.MiuixTheme.maybeOf(context) != null) {
      final heading = title;
      return miuix.MiuixPopupScope(
        child: Stack(
          fit: StackFit.expand,
          children: [
            miuix.MiuixOverlayDialog(
              show: true,
              enableWindowDim: false,
              title: heading is Text ? heading.data : null,
              onDismissRequest:
                  ModalRoute.of(context)?.barrierDismissible == false
                  ? null
                  : () => Navigator.of(context).maybePop(),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (heading != null && heading is! Text) heading,
                  if (content case final body?)
                    Flexible(child: SingleChildScrollView(child: body)),
                  if (actions case final buttons?)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Wrap(
                        alignment: WrapAlignment.end,
                        spacing: 8,
                        runSpacing: 8,
                        children: buttons,
                      ),
                    ),
                ],
              ),
            ),
            const miuix.MiuixPopupHost(),
          ],
        ),
      );
    }
    return AlertDialog(
      title: title,
      content: content,
      actions: actions,
      contentPadding: contentPadding,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      actionsOverflowButtonSpacing: 8,
    );
  }
}

class AppListRow extends StatelessWidget {
  const AppListRow({
    super.key,
    required this.title,
    this.subtitle,
    this.leading,
    this.trailing,
    this.onTap,
    this.onLongPress,
    this.onSecondaryTapDown,
    this.selected = false,
    this.enabled = true,
    this.contentPadding,
    this.dense = false,
  });

  final Widget title;
  final Widget? subtitle;
  final Widget? leading;
  final Widget? trailing;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final GestureTapDownCallback? onSecondaryTapDown;
  final bool selected;
  final bool enabled;
  final EdgeInsetsGeometry? contentPadding;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final theme = AppViewTheme.of(context);
    final insets =
        contentPadding ??
        const EdgeInsets.symmetric(horizontal: 12, vertical: 4);
    if (fluent.FluentTheme.maybeOf(context) != null) {
      return GestureDetector(
        onLongPress: enabled ? onLongPress : null,
        onSecondaryTapDown: enabled ? onSecondaryTapDown : null,
        child: fluent.ListTile.selectable(
          selected: selected,
          onPressed: enabled ? onTap : null,
          leading: leading,
          title: title,
          subtitle: subtitle,
          trailing: trailing,
          margin: EdgeInsets.zero,
          contentPadding: insets,
        ),
      );
    }
    if (miuix.MiuixTheme.maybeOf(context) != null) {
      return GestureDetector(
        onLongPress: enabled ? onLongPress : null,
        child: ColoredBox(
          color: selected
              ? theme.colorScheme.primary.withValues(alpha: .08)
              : Colors.transparent,
          child: miuix.MiuixBasicComponent(
            enabled: enabled,
            onClick: onTap,
            startAction: leading,
            endActions: trailing == null ? null : [trailing!],
            insideMargin:
                contentPadding ??
                const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            content: [
              DefaultTextStyle.merge(
                style: theme.textTheme.titleSmall,
                child: title,
              ),
              if (subtitle case final detail?) ...[
                const SizedBox(height: 4),
                DefaultTextStyle.merge(
                  style: theme.textTheme.bodySmall,
                  child: detail,
                ),
              ],
            ],
          ),
        ),
      );
    }
    return ListTile(
      title: title,
      subtitle: subtitle,
      leading: leading,
      trailing: trailing,
      selected: selected,
      selectedTileColor: theme.colorScheme.primary.withValues(alpha: .08),
      selectedColor: theme.colorScheme.onSurface,
      enabled: enabled,
      onTap: onTap,
      onLongPress: onLongPress,
      contentPadding: insets,
      dense: dense,
    );
  }
}

class AppTextField extends StatelessWidget {
  const AppTextField({
    super.key,
    required this.controller,
    required this.label,
    this.onChanged,
    this.leading,
    this.trailing,
    this.keyboardType,
    this.enabled = true,
  });

  final TextEditingController controller;
  final String label;
  final ValueChanged<String>? onChanged;
  final Widget? leading;
  final Widget? trailing;
  final TextInputType? keyboardType;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    if (fluent.FluentTheme.maybeOf(context) != null) {
      return fluent.TextBox(
        controller: controller,
        placeholder: label,
        enabled: enabled,
        onChanged: onChanged,
        prefix: leading == null
            ? null
            : Padding(padding: const EdgeInsets.only(left: 8), child: leading),
        suffix: trailing,
        keyboardType: keyboardType,
      );
    }
    if (miuix.MiuixTheme.maybeOf(context) case final theme?) {
      return miuix.MiuixTextField(
        controller: controller,
        insideMargin: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        cornerRadius: 12,
        colors: miuix.MiuixTextFieldColors(
          backgroundColor: theme.colors.onSurface.withValues(alpha: .07),
          labelColor: theme.colors.onSurfaceVariantSummary,
          borderColor: theme.colors.primary,
        ),
        label: label,
        enabled: enabled,
        useLabelAsPlaceholder: true,
        onChanged: onChanged,
        leadingIcon: leading,
        trailingIcon: trailing,
        singleLine: true,
        keyboardType: keyboardType,
      );
    }
    return TextField(
      controller: controller,
      enabled: enabled,
      onChanged: onChanged,
      keyboardType: keyboardType,
      decoration: InputDecoration(
        hintText: label,
        constraints: const BoxConstraints(minHeight: 52),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        prefixIcon: leading,
        suffixIcon: trailing,
      ),
    );
  }
}

class AppSubpage extends StatelessWidget {
  const AppSubpage({
    super.key,
    required this.title,
    required this.body,
    this.wrapTitle,
  });

  final String title;
  final Widget body;
  final Widget Function(Widget)? wrapTitle;

  @override
  Widget build(BuildContext context) {
    final heading = wrapTitle?.call(Text(title)) ?? Text(title);
    void goBack() => Navigator.of(context).maybePop();
    if (fluent.FluentTheme.maybeOf(context) != null) {
      return fluent.ScaffoldPage(
        padding: const EdgeInsets.fromLTRB(0, 16, 0, 0),
        header: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: fluent.PageHeader(
            leading: fluent.Tooltip(
              message: fluent.FluentLocalizations.of(context).backButtonTooltip,
              child: fluent.IconButton(
                icon: const Icon(fluent.WindowsIcons.back),
                onPressed: goBack,
              ),
            ),
            title: heading,
          ),
        ),
        content: body,
      );
    }
    if (miuix.MiuixTheme.maybeOf(context) != null) {
      final topBar = miuix.MiuixSmallTopAppBar(
        title: title,
        navigationIcon: IconButton(
          icon: const Icon(Icons.arrow_back),
          tooltip: MaterialLocalizations.of(context).backButtonTooltip,
          onPressed: goBack,
        ),
      );
      return Scaffold(
        body: miuix.MiuixScaffold(
          topBar: wrapTitle?.call(topBar) ?? topBar,
          content: (padding) => Padding(padding: padding, child: body),
        ),
      );
    }
    return Scaffold(
      appBar: AppBar(title: heading),
      body: SafeArea(top: false, child: body),
    );
  }
}

/// Shared mobile geometry, with the active theme's press feedback.
class MobileSettingRow extends StatelessWidget {
  const MobileSettingRow({
    super.key,
    required this.title,
    this.subtitle,
    this.leading,
    this.trailing,
    this.enabled = true,
    this.onTap,
  });

  final Widget title;
  final Widget? subtitle;
  final Widget? leading;
  final Widget? trailing;
  final bool enabled;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = AppViewTheme.of(context);
    final scheme = theme.colorScheme;
    final row = ConstrainedBox(
      constraints: BoxConstraints(minHeight: subtitle == null ? 56 : 72),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: 16,
          vertical: subtitle == null ? 4 : 10,
        ),
        child: IconTheme.merge(
          data: IconThemeData(size: 22, color: scheme.onSurfaceVariant),
          child: Row(
            children: [
              if (leading != null) ...[
                SizedBox.square(dimension: 24, child: Center(child: leading)),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    DefaultTextStyle.merge(
                      style: theme.textTheme.bodyLarge?.copyWith(
                        fontSize: 16,
                        height: 1.4,
                        letterSpacing: 0,
                        color: scheme.onSurface,
                      ),
                      child: title,
                    ),
                    if (subtitle case final detail?) ...[
                      const SizedBox(height: 4),
                      DefaultTextStyle.merge(
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontSize: 13,
                          height: 1.45,
                          letterSpacing: 0,
                          color: scheme.onSurfaceVariant,
                        ),
                        child: detail,
                      ),
                    ],
                  ],
                ),
              ),
              if (trailing != null) ...[const SizedBox(width: 12), trailing!],
            ],
          ),
        ),
      ),
    );
    if (!enabled) return Opacity(opacity: .5, child: row);
    if (onTap == null) return row;
    return miuix.MiuixTheme.maybeOf(context) == null
        ? InkWell(onTap: onTap, child: row)
        : miuix.MiuixPressable(onPressed: onTap, child: row);
  }
}

class AppSwitchRow extends StatelessWidget {
  const AppSwitchRow({
    super.key,
    required this.title,
    this.subtitle,
    this.secondary,
    required this.value,
    required this.onChanged,
  });

  final Text title;
  final Text? subtitle;
  final Widget? secondary;
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    if (fluent.FluentTheme.maybeOf(context) != null) {
      return AppSettingRow(
        title: title,
        subtitle: subtitle,
        leading: secondary,
        control: fluent.ToggleSwitch(
          checked: value,
          onChanged: onChanged,
          semanticLabel: title.data,
        ),
      );
    }
    return MergeSemantics(
      child: MobileSettingRow(
        leading: secondary,
        title: title,
        subtitle: subtitle,
        enabled: onChanged != null,
        onTap: () => onChanged?.call(!value),
        trailing: miuix.MiuixTheme.maybeOf(context) == null
            ? Switch(value: value, onChanged: onChanged)
            : miuix.MiuixSwitch(
                value: value,
                onChanged: onChanged ?? (_) {},
                enabled: onChanged != null,
              ),
      ),
    );
  }
}

class AppNumericInput extends StatelessWidget {
  const AppNumericInput({
    super.key,
    required this.title,
    this.leading,
    this.readout,
    required this.value,
    required this.min,
    required this.max,
    this.divisions,
    this.label,
    required this.onChanged,
    this.onChangeEnd,
  });

  final String title;
  final Widget? leading;
  final String? readout;
  final double value;
  final double min;
  final double max;
  final int? divisions;
  final String? label;
  final ValueChanged<double>? onChanged;
  final ValueChanged<double>? onChangeEnd;

  @override
  Widget build(BuildContext context) {
    if (fluent.FluentTheme.maybeOf(context) != null) {
      final step = (max - min) / (divisions ?? 100);
      final precision = [0, 1, 2, 3, 4].firstWhere(
        (digits) =>
            (double.parse(step.toStringAsFixed(digits)) - step).abs() <
            0.000001,
        orElse: () => 4,
      );
      final detail = readout ?? label;
      return AppSettingRow(
        leading: leading,
        title: Text(title),
        subtitle: detail == null || double.tryParse(detail) != null
            ? null
            : Text(detail),
        control: SizedBox(
          width: AppSettingRow.controlWidth,
          child: fluent.NumberBox<double>(
            value: value,
            min: min,
            max: max,
            precision: precision == 0 ? null : precision,
            pattern: precision == 0 ? '0' : null,
            smallChange: step,
            largeChange: step * 10,
            clearButton: false,
            onChanged: onChanged == null
                ? null
                : (next) {
                    if (next == null || !next.isFinite || next == value) return;
                    onChanged!(next);
                    onChangeEnd?.call(next);
                  },
          ),
        ),
      );
    }
    final theme = AppViewTheme.of(context);
    final slider = miuix.MiuixTheme.maybeOf(context) != null
        ? SizedBox(
            width: double.infinity,
            child: Semantics(
              value: label,
              child: miuix.MiuixSlider(
                value: value,
                min: min,
                max: max,
                steps: (divisions ?? 1) - 1,
                onValueChanged: onChanged,
                onValueChangeFinished: onChangeEnd == null
                    ? null
                    : () => onChangeEnd!(value),
                enabled: onChanged != null,
              ),
            ),
          )
        : Slider(
            value: value,
            min: min,
            max: max,
            divisions: divisions,
            label: label,
            onChanged: onChanged,
            onChangeEnd: onChangeEnd,
          );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            if (leading != null) ...[
              SizedBox.square(dimension: 24, child: Center(child: leading)),
              const SizedBox(width: 12),
            ],
            Expanded(
              child: Text(
                title,
                style: theme.textTheme.bodyLarge?.copyWith(
                  fontSize: 16,
                  letterSpacing: 0,
                ),
              ),
            ),
            if (readout ?? label case final detail?)
              Padding(
                padding: const EdgeInsetsDirectional.only(start: 8),
                child: Text(
                  detail,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
          ],
        ),
        if (miuix.MiuixTheme.maybeOf(context) != null)
          const SizedBox(height: 8),
        slider,
      ],
    );
  }
}

class AppSegments<T> extends StatelessWidget {
  const AppSegments({
    super.key,
    required this.segments,
    required this.selected,
    required this.onSelectionChanged,
    this.expandedInsets,
  });

  final List<ButtonSegment<T>> segments;
  final Set<T> selected;
  final ValueChanged<Set<T>> onSelectionChanged;
  final EdgeInsets? expandedInsets;

  @override
  Widget build(BuildContext context) {
    if (fluent.FluentTheme.maybeOf(context) != null) {
      return fluent.ComboBox<T>(
        value: selected.first,
        isExpanded: expandedInsets != null,
        items: [
          for (final segment in segments)
            fluent.ComboBoxItem(
              value: segment.value,
              enabled: segment.enabled,
              child: segment.label ?? segment.icon!,
            ),
        ],
        onChanged: (value) {
          if (value != null) onSelectionChanged({value});
        },
      );
    }
    if (miuix.MiuixTheme.maybeOf(context) != null &&
        segments.every((segment) => segment.enabled && segment.label is Text)) {
      return miuix.MiuixTabRow(
        maxWidth: 156,
        tabs: [for (final segment in segments) (segment.label! as Text).data!],
        selectedTabIndex: segments.indexWhere(
          (segment) => selected.contains(segment.value),
        ),
        onTabSelected: (index) => onSelectionChanged({segments[index].value}),
      );
    }
    return SegmentedButton<T>(
      segments: segments,
      selected: selected,
      onSelectionChanged: onSelectionChanged,
      expandedInsets: expandedInsets,
      showSelectedIcon: false,
    );
  }
}

/// A settings label and its associated control, aligned to the card padding.
class AppSettingRow extends StatelessWidget {
  const AppSettingRow({
    super.key,
    required this.title,
    required this.control,
    this.subtitle,
    this.leading,
  });

  static const double controlWidth = 176;

  final Widget title;
  final Widget control;
  final Widget? subtitle;
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    final theme = AppViewTheme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          if (leading != null) ...[leading!, const SizedBox(width: 10)],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DefaultTextStyle.merge(
                  style: theme.textTheme.bodyMedium,
                  child: title,
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  DefaultTextStyle.merge(
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                    child: subtitle!,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 16),
          control,
        ],
      ),
    );
  }
}

Future<T?> showAppDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool barrierDismissible = true,
}) {
  if (fluent.FluentTheme.maybeOf(context) != null) {
    return fluent.showDialog<T>(
      context: context,
      builder: builder,
      barrierDismissible: barrierDismissible,
      dismissWithEsc: barrierDismissible,
    );
  }
  return showDialog<T>(
    context: context,
    builder: builder,
    barrierDismissible: barrierDismissible,
  );
}

Future<T?> openAppPage<T>(BuildContext context, WidgetBuilder builder) =>
    Navigator.of(context).push<T>(
      fluent.FluentTheme.maybeOf(context) != null
          ? fluent.FluentPageRoute<T>(builder: builder)
          : MaterialPageRoute<T>(builder: builder),
    );

class AppFeedback {
  AppFeedback(this.context);
  final BuildContext context;

  void show(String message) {
    if (!context.mounted) return;
    if (fluent.FluentTheme.maybeOf(context) != null) {
      fluent.displayInfoBar(
        context,
        builder: (context, close) =>
            fluent.InfoBar(title: Text(message), onClose: close),
      );
      return;
    }
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }
}

class AppSpinner extends StatelessWidget {
  const AppSpinner({super.key, this.strokeWidth = 4});

  final double strokeWidth;

  @override
  Widget build(BuildContext context) =>
      fluent.FluentTheme.maybeOf(context) != null
      ? fluent.ProgressRing(strokeWidth: strokeWidth)
      : CircularProgressIndicator(strokeWidth: strokeWidth);
}

class AppDivider extends StatelessWidget {
  const AppDivider({super.key, this.height, this.thickness, this.color})
    : direction = Axis.horizontal,
      width = null;

  const AppDivider.vertical({super.key, this.width, this.thickness, this.color})
    : direction = Axis.vertical,
      height = null;

  final Axis direction;
  final double? width;
  final double? height;
  final double? thickness;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    if (fluent.FluentTheme.maybeOf(context) != null) {
      final divider = fluent.Divider(
        direction: direction,
        style: fluent.DividerThemeData(
          thickness: thickness,
          decoration: color == null ? null : BoxDecoration(color: color),
        ),
      );
      return width != null || height != null
          ? SizedBox(
              width: width,
              height: height,
              child: Center(child: divider),
            )
          : divider;
    }
    return direction == Axis.horizontal
        ? Divider(height: height, thickness: thickness, color: color)
        : VerticalDivider(width: width, thickness: thickness, color: color);
  }
}

class AppTooltip extends StatelessWidget {
  const AppTooltip({super.key, required this.message, required this.child});

  final String message;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (fluent.FluentTheme.maybeOf(context) != null) {
      return fluent.Tooltip(message: message, child: child);
    }
    if (miuix.MiuixTheme.maybeOf(context) != null) {
      return miuix.MiuixTooltipBox(
        semanticLabel: message,
        tooltip: (_, scope) =>
            miuix.MiuixPlainTooltip(scope: scope, child: Text(message)),
        child: child,
      );
    }
    return Tooltip(message: message, child: child);
  }
}

class AppIconButton extends StatelessWidget {
  const AppIconButton({
    super.key,
    required this.icon,
    required this.onPressed,
    this.tooltip,
    this.visualDensity,
    this.color,
  });

  final Widget icon;
  final VoidCallback? onPressed;
  final String? tooltip;
  final VisualDensity? visualDensity;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    if (fluent.FluentTheme.maybeOf(context) != null) {
      final control = fluent.IconButton(
        onPressed: onPressed,
        icon: color == null
            ? icon
            : IconTheme.merge(
                data: IconThemeData(color: color),
                child: icon,
              ),
      );
      return tooltip == null
          ? control
          : fluent.Tooltip(message: tooltip!, child: control);
    }
    if (miuix.MiuixTheme.maybeOf(context) case final theme?) {
      final control = miuix.MiuixIconButton(
        onPressed: onPressed,
        child: IconTheme.merge(
          data: IconThemeData(
            color: onPressed == null
                ? theme.colors.onSurfaceVariantSummary.withValues(alpha: 0.45)
                : color ?? theme.colors.onSurface,
          ),
          child: icon,
        ),
      );
      return tooltip == null
          ? control
          : AppTooltip(message: tooltip!, child: control);
    }
    return IconButton(
      onPressed: onPressed,
      icon: icon,
      tooltip: tooltip,
      visualDensity: visualDensity,
      color: color,
    );
  }
}

class AppMenuItem<T> {
  const AppMenuItem({required this.value, required this.label});
  final T value;
  final String label;
}

class AppMenu<T> extends StatelessWidget {
  const AppMenu({
    super.key,
    this.tooltip,
    required this.onSelected,
    required this.itemBuilder,
  });

  final String? tooltip;
  final ValueChanged<T> onSelected;
  final List<AppMenuItem<T>> Function(BuildContext) itemBuilder;

  @override
  Widget build(BuildContext context) {
    final options = itemBuilder(context);
    if (fluent.FluentTheme.maybeOf(context) != null) {
      return fluent.DropDownButton(
        buttonBuilder: (context, onOpen) => AppIconButton(
          icon: const Icon(fluent.WindowsIcons.more),
          tooltip: tooltip ?? fluent.FluentLocalizations.of(context).moreText,
          onPressed: onOpen,
        ),
        items: [
          for (final option in options)
            fluent.MenuFlyoutItem(
              text: Text(option.label, overflow: TextOverflow.ellipsis),
              onPressed: () => onSelected(option.value),
            ),
        ],
      );
    }
    if (miuix.MiuixTheme.maybeOf(context) != null) {
      return AppTooltip(
        message: tooltip ?? MaterialLocalizations.of(context).moreButtonTooltip,
        child: miuix.MiuixWindowIconDropdownMenu(
          entry: miuix.MiuixDropdownEntry(
            items: [
              for (final option in options)
                miuix.MiuixDropdownItem(
                  text: option.label,
                  onClick: () => onSelected(option.value),
                ),
            ],
          ),
          child: const Icon(Icons.more_vert),
        ),
      );
    }
    return MenuAnchor(
      animated: !MediaQuery.disableAnimationsOf(context),
      style: const MenuStyle(alignment: AlignmentDirectional.bottomEnd),
      menuChildren: [
        for (final option in options)
          MenuItemButton(
            onPressed: () => onSelected(option.value),
            child: Text(option.label, overflow: TextOverflow.ellipsis),
          ),
      ],
      builder: (context, controller, _) => AppIconButton(
        tooltip: tooltip ?? MaterialLocalizations.of(context).moreButtonTooltip,
        onPressed: () =>
            controller.isOpen ? controller.close() : controller.open(),
        icon: const Icon(Icons.more_vert),
      ),
    );
  }
}

class AppCheckbox extends StatelessWidget {
  const AppCheckbox({super.key, required this.value, required this.onChanged});

  final bool value;
  final ValueChanged<bool?> onChanged;

  @override
  Widget build(BuildContext context) =>
      fluent.FluentTheme.maybeOf(context) != null
      ? fluent.Checkbox(checked: value, onChanged: onChanged)
      : miuix.MiuixTheme.maybeOf(context) != null
      ? value
            ? miuix.MiuixCheckbox(value: true, onChanged: onChanged)
            : Semantics(
                checked: false,
                child: miuix.MiuixIconButton(
                  onPressed: () => onChanged(true),
                  child: Icon(
                    Icons.radio_button_unchecked,
                    size: 26,
                    color: AppViewTheme.of(context)
                        .colorScheme
                        .onSurfaceVariant,
                  ),
                ),
              )
      : Checkbox(value: value, onChanged: onChanged);
}

class AppChoice extends StatelessWidget {
  const AppChoice({
    super.key,
    this.avatar,
    required this.label,
    required this.selected,
    required this.onSelected,
  });

  final Widget? avatar;
  final Widget label;
  final bool selected;
  final ValueChanged<bool> onSelected;

  @override
  Widget build(BuildContext context) {
    if (fluent.FluentTheme.maybeOf(context) != null) {
      return fluent.ToggleButton(
        checked: selected,
        onChanged: onSelected,
        child: avatar == null
            ? label
            : Row(
                mainAxisSize: MainAxisSize.min,
                children: [avatar!, const SizedBox(width: 6), label],
              ),
      );
    }
    return ChoiceChip(
      avatar: avatar,
      label: label,
      selected: selected,
      onSelected: onSelected,
    );
  }
}

class AppSelectableText extends StatelessWidget {
  const AppSelectableText(this.text, {super.key, this.style}) : span = null;
  const AppSelectableText.rich(this.span, {super.key, this.style})
    : text = null;

  final String? text;
  final TextSpan? span;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    if (fluent.FluentTheme.maybeOf(context) != null) {
      final richText = span;
      return SelectableRegion(
        selectionControls: fluent.WindowsTextSelectionControls(),
        child: richText == null
            ? Text(text!, style: style)
            : Text.rich(richText, style: style),
      );
    }
    return span == null
        ? SelectableText(text!, style: style)
        : SelectableText.rich(span!, style: style);
  }
}
