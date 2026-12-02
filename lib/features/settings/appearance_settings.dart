import 'package:fluent_ui/fluent_ui.dart' as fluent;
import 'package:flutter/foundation.dart';
import 'package:flutter_miuix/miuix.dart' as miuix;
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';

import '../../app/app_state.dart';
import '../../app/appearance.dart';
import '../../app/components.dart';
import '../../l10n/app_localizations.dart';

class AppearanceSettings extends StatelessWidget {
  const AppearanceSettings({super.key, required this.state});

  final AppState state;

  static const _presets = [
    (Color(0xFF286966), 'Teal', '青绿'),
    (Color(0xFF3366AA), 'Blue', '蓝色'),
    (Color(0xFF705392), 'Violet', '紫色'),
    (Color(0xFFAC5D36), 'Terracotta', '赭红'),
    (Color(0xFF557545), 'Green', '绿色'),
    (Color(0xFF606873), 'Slate', '灰蓝'),
  ];

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final android = defaultTargetPlatform == TargetPlatform.android;
    final windowsTheme = fluent.FluentTheme.maybeOf(context);
    final style = state.androidStyle;
    final source = state.accentSource(style);
    final systemAccent = SystemAccent.of(context);
    final scheme = AppViewTheme.of(context).colorScheme;
    final palette = state.accentPalette(style);
    final zh = Localizations.localeOf(context).languageCode == 'zh';
    return AppSurface(
      padding: EdgeInsets.all(android ? 12 : 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (android)
            _Choice(
              title: strings.settingsInterfaceStyle,
              value: style,
              options: const {
                AndroidStyle.material: 'Material 3',
                AndroidStyle.miuix: 'Miuix',
              },
              onChanged: (value) => state.androidStyle = value,
            ),
          _Choice(
            title: strings.settingsAppearance,
            value: state.themeMode,
            options: {
              ThemeMode.system: strings.themeSystem,
              ThemeMode.light: strings.themeLight,
              ThemeMode.dark: strings.themeDark,
            },
            onChanged: (value) => state.themeMode = value,
          ),
          if (windowsTheme != null) ...[
            _Choice(
              title: strings.settingsWindowsBackdrop,
              value: state.windowsBackdrop,
              options: {
                WindowsBackdrop.solid: strings.windowsBackdropSolid,
                WindowsBackdrop.mica: strings.windowsBackdropMica,
                WindowsBackdrop.acrylic: strings.windowsBackdropAcrylic,
              },
              tooltip:
                  state.windowsBackdrop != WindowsBackdrop.solid &&
                      windowsTheme.navigationPaneTheme.backgroundColor?.a != 0
                  ? strings.windowsBackdropUnavailable
                  : null,
              onChanged: (value) => state.windowsBackdrop = value,
            ),
            _Choice(
              title: strings.settingsAccent,
              value: state.windowsAccent,
              options: {
                WindowsAccent.system: strings.themeSystem,
                WindowsAccent.yellow: strings.themeAccentYellow,
                WindowsAccent.orange: strings.themeAccentOrange,
                WindowsAccent.red: strings.themeAccentRed,
                WindowsAccent.magenta: strings.themeAccentMagenta,
                WindowsAccent.purple: strings.themeAccentPurple,
                WindowsAccent.blue: strings.themeAccentBlue,
                WindowsAccent.teal: strings.themeAccentTeal,
                WindowsAccent.green: strings.themeAccentGreen,
              },
              swatches: {
                WindowsAccent.system: systemAccent ?? defaultAccent,
                for (final preset in WindowsAccent.values)
                  if (preset.swatch case final swatch?)
                    preset: swatch.defaultBrushFor(windowsTheme.brightness),
              },
              onChanged: (value) => state.windowsAccent = value,
            ),
          ],
          _Choice(
            title: strings.settingsLanguage,
            value: state.locale?.languageCode ?? '',
            options: {
              '': strings.languageSystem,
              'en': strings.languageEnglish,
              'zh': strings.languageChinese,
            },
            onChanged: (value) =>
                state.locale = value.isEmpty ? null : Locale(value),
          ),
          if (android) ...[
            const AppDivider(height: 24),
            _Choice(
              title: style == AndroidStyle.miuix
                  ? strings.settingsMonet
                  : strings.settingsAccent,
              value: source,
              options: {
                AccentSource.defaultColor: strings.themeDefaultColor,
                AccentSource.system: strings.themeWallpaperColor,
                AccentSource.custom: strings.themeCustomColor,
              },
              onChanged: (value) => state.setAccentSource(style, value),
            ),
            if (source == AccentSource.system && systemAccent == null)
              Padding(
                padding: const EdgeInsets.all(12),
                child: Text(strings.themeWallpaperUnavailable),
              ),
            if (source == AccentSource.custom)
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    for (final (color, en, cn) in _presets)
                      AppTooltip(
                        message: zh ? cn : en,
                        child: IconButton(
                          isSelected: state.accentColor(style) == color,
                          onPressed: () => state.setAccentColor(style, color),
                          icon: Icon(Icons.circle, color: color),
                          selectedIcon: Icon(Icons.check_circle, color: color),
                        ),
                      ),
                    ActionButton.text(
                      onPressed: () => _chooseColor(context, style),
                      child: Text(strings.themeEditColor),
                    ),
                  ],
                ),
              ),
            if (source != AccentSource.defaultColor &&
                (source != AccentSource.system || systemAccent != null))
              _Choice(
                title: strings.themePalette,
                value: palette,
                options: {
                  DynamicSchemeVariant.tonalSpot: strings.themePaletteTonal,
                  DynamicSchemeVariant.neutral: strings.themePaletteNeutral,
                  DynamicSchemeVariant.vibrant: strings.themePaletteVibrant,
                  DynamicSchemeVariant.expressive:
                      strings.themePaletteExpressive,
                  DynamicSchemeVariant.rainbow: strings.themePaletteRainbow,
                  DynamicSchemeVariant.fruitSalad: strings.themePaletteFruit,
                  DynamicSchemeVariant.monochrome:
                      strings.themePaletteMonochrome,
                  DynamicSchemeVariant.fidelity: strings.themePaletteFidelity,
                  DynamicSchemeVariant.content: strings.themePaletteContent,
                },
                onChanged: (value) => state.setAccentPalette(style, value),
              ),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                children: [
                  Text(strings.themePreview),
                  const SizedBox(width: 16),
                  for (final color in [
                    scheme.primary,
                    scheme.primaryContainer,
                    scheme.secondaryContainer,
                    scheme.surfaceContainerHighest,
                  ]) ...[
                    Flexible(
                      child: Container(height: 24, width: 40, color: color),
                    ),
                    const SizedBox(width: 4),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _chooseColor(BuildContext context, AndroidStyle style) async {
    final strings = AppLocalizations.of(context);
    var color = state.accentColor(style);
    final result = await showAppDialog<Color>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, update) => AppDialog(
          title: Text(strings.themeEditColor),
          content: SizedBox(
            width: 320,
            child: style == AndroidStyle.miuix
                ? miuix.MiuixColorPicker(
                    color: color,
                    onColorChanged: (value) => update(() => color = value),
                  )
                : TextFormField(
                    initialValue: color
                        .toARGB32()
                        .toRadixString(16)
                        .substring(2)
                        .toUpperCase(),
                    decoration: InputDecoration(
                      labelText: strings.themeHexColor,
                      prefixText: '#',
                      errorText: color.a == 0
                          ? strings.themeInvalidColor
                          : null,
                    ),
                    onChanged: (value) => update(() {
                      final hex = value.trim().replaceFirst(RegExp(r'^#'), '');
                      color = RegExp(r'^[0-9a-fA-F]{6}$').hasMatch(hex)
                          ? Color(0xff000000 | int.parse(hex, radix: 16))
                          : Colors.transparent;
                    }),
                  ),
          ),
          actions: [
            ActionButton.text(
              onPressed: () => Navigator.pop(context),
              child: Text(strings.modelsCancel),
            ),
            ActionButton.primary(
              onPressed: color.a == 0
                  ? null
                  : () => Navigator.pop(context, color),
              child: Text(strings.themeApplyColor),
            ),
          ],
        ),
      ),
    );
    if (result != null && context.mounted) state.setAccentColor(style, result);
  }
}

class _Choice<T> extends StatelessWidget {
  const _Choice({
    required this.title,
    required this.value,
    required this.options,
    required this.onChanged,
    this.tooltip,
    this.swatches,
  });

  final String title;
  final T value;
  final Map<T, String> options;
  final ValueChanged<T> onChanged;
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
      return miuix.MiuixOverlayDropdownPreference(
        title: title,
        items: options.values.toList(growable: false),
        selectedIndex: values.indexOf(value),
        onSelectedIndexChange: (index) => onChanged(values[index]),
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
        title: Text(title),
        control: SizedBox(
          width: AppSettingRow.controlWidth,
          child: tooltip == null
              ? control
              : AppTooltip(message: tooltip!, child: control),
        ),
      );
    }
    final titleStyle = AppViewTheme.of(context).textTheme.labelLarge;
    return Padding(
      padding: const EdgeInsets.all(8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: titleStyle),
          const SizedBox(height: 8),
          if (options.length <= 3)
            SegmentedButton<T>(
              expandedInsets: EdgeInsets.zero,
              showSelectedIcon: false,
              segments: [
                for (final entry in options.entries)
                  ButtonSegment(value: entry.key, label: Text(entry.value)),
              ],
              selected: {value},
              onSelectionChanged: (values) => onChanged(values.first),
            )
          else
            DropdownButton<T>(
              value: value,
              isExpanded: true,
              items: [
                for (final entry in options.entries)
                  DropdownMenuItem(value: entry.key, child: Text(entry.value)),
              ],
              onChanged: (next) {
                if (next != null) onChanged(next);
              },
            ),
        ],
      ),
    );
  }
}
