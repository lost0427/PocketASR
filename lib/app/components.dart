import 'package:fluent_ui/fluent_ui.dart' as fluent;
import 'package:flutter_miuix/miuix.dart' as miuix;
import 'package:material_ui/material_ui.dart';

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
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    if (fluent.FluentTheme.maybeOf(context) != null) {
      return fluent.Card(padding: padding, child: child);
    }
    if (miuix.MiuixTheme.maybeOf(context) != null) {
      return miuix.MiuixCard(insideMargin: padding, child: child);
    }
    return Card.filled(
      child: Padding(padding: padding, child: child),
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
                        runSpacing: 4,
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
    this.selected = false,
    this.enabled = true,
  });

  final Widget title;
  final Widget? subtitle;
  final Widget? leading;
  final Widget? trailing;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final bool selected;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (fluent.FluentTheme.maybeOf(context) != null) {
      return GestureDetector(
        onLongPress: enabled ? onLongPress : null,
        onSecondaryTap: enabled ? onLongPress : null,
        child: fluent.ListTile.selectable(
          selected: selected,
          onPressed: enabled ? onTap : null,
          leading: leading,
          title: title,
          subtitle: subtitle,
          trailing: trailing,
          margin: EdgeInsets.zero,
        ),
      );
    }
    if (miuix.MiuixTheme.maybeOf(context) != null) {
      return GestureDetector(
        onLongPress: enabled ? onLongPress : null,
        child: ColoredBox(
          color: selected
              ? theme.colorScheme.primaryContainer
              : Colors.transparent,
          child: miuix.MiuixBasicComponent(
            enabled: enabled,
            onClick: onTap,
            startAction: leading,
            endActions: trailing == null ? null : [trailing!],
            insideMargin: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 10,
            ),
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
      selectedTileColor: theme.colorScheme.secondaryContainer,
      enabled: enabled,
      onTap: onTap,
      onLongPress: onLongPress,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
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
  });

  final TextEditingController controller;
  final String label;
  final ValueChanged<String>? onChanged;
  final Widget? leading;
  final Widget? trailing;
  final TextInputType? keyboardType;

  @override
  Widget build(BuildContext context) {
    if (fluent.FluentTheme.maybeOf(context) != null) {
      return fluent.TextBox(
        controller: controller,
        placeholder: label,
        onChanged: onChanged,
        prefix: leading == null
            ? null
            : Padding(padding: const EdgeInsets.only(left: 8), child: leading),
        suffix: trailing,
        keyboardType: keyboardType,
      );
    }
    if (miuix.MiuixTheme.maybeOf(context) != null) {
      return miuix.MiuixTextField(
        controller: controller,
        label: label,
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
      onChanged: onChanged,
      keyboardType: keyboardType,
      decoration: InputDecoration(
        hintText: label,
        prefixIcon: leading,
        suffixIcon: trailing,
      ),
    );
  }
}

class AppSubpage extends StatelessWidget {
  const AppSubpage({super.key, required this.title, required this.body});

  final String title;
  final Widget body;

  @override
  Widget build(BuildContext context) {
    final back = MaterialLocalizations.of(context).backButtonTooltip;
    void goBack() => Navigator.of(context).maybePop();
    if (fluent.FluentTheme.maybeOf(context) != null) {
      return Scaffold(
        body: fluent.ScaffoldPage(
          padding: EdgeInsets.zero,
          header: fluent.PageHeader(
            leading: fluent.Tooltip(
              message: back,
              child: fluent.IconButton(
                icon: const Icon(fluent.WindowsIcons.back),
                onPressed: goBack,
              ),
            ),
            title: Text(title),
          ),
          content: body,
        ),
      );
    }
    if (miuix.MiuixTheme.maybeOf(context) != null) {
      return Scaffold(
        body: miuix.MiuixScaffold(
          topBar: miuix.MiuixSmallTopAppBar(
            title: title,
            navigationIcon: IconButton(
              icon: const Icon(Icons.arrow_back),
              tooltip: back,
              onPressed: goBack,
            ),
          ),
          content: (padding) => Padding(padding: padding, child: body),
        ),
      );
    }
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: body,
    );
  }
}

class AppSwitchRow extends StatelessWidget {
  const AppSwitchRow({
    super.key,
    required this.title,
    this.subtitle,
    this.secondary,
    this.contentPadding = EdgeInsets.zero,
    required this.value,
    required this.onChanged,
  });

  final Text title;
  final Text? subtitle;
  final Widget? secondary;
  final EdgeInsetsGeometry contentPadding;
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    if (fluent.FluentTheme.maybeOf(context) != null) {
      return Padding(
        padding: contentPadding,
        child: AppListRow(
          title: title,
          subtitle: subtitle,
          leading: secondary,
          trailing: fluent.ToggleSwitch(
            checked: value,
            onChanged: onChanged,
            semanticLabel: title.data,
          ),
        ),
      );
    }
    if (miuix.MiuixTheme.maybeOf(context) != null) {
      return miuix.MiuixSwitchPreference(
        title: title.data ?? '',
        summary: subtitle?.data,
        startAction: secondary,
        value: value,
        onChanged: onChanged ?? (_) {},
        enabled: onChanged != null,
      );
    }
    return SwitchListTile(
      title: title,
      subtitle: subtitle,
      secondary: secondary,
      contentPadding: contentPadding,
      value: value,
      onChanged: onChanged,
    );
  }
}

class AppSlider extends StatelessWidget {
  const AppSlider({
    super.key,
    required this.value,
    required this.min,
    required this.max,
    this.divisions,
    this.label,
    required this.onChanged,
    this.onChangeEnd,
  });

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
      return fluent.Slider(
        value: value,
        min: min,
        max: max,
        divisions: divisions,
        label: label,
        onChanged: onChanged,
        onChangeEnd: onChangeEnd,
      );
    }
    if (miuix.MiuixTheme.maybeOf(context) != null) {
      return SizedBox(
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
      );
    }
    return Slider(
      value: value,
      min: min,
      max: max,
      divisions: divisions,
      label: label,
      onChanged: onChanged,
      onChangeEnd: onChangeEnd,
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
