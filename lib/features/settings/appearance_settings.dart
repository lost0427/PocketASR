import 'package:fluent_ui/fluent_ui.dart' as fluent;
import 'package:flutter/foundation.dart';
import 'package:flutter_miuix/miuix.dart' as miuix;
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';

import '../../app/app_state.dart';
import '../../app/appearance.dart';
import '../../app/components.dart';
import '../../l10n/app_localizations.dart';
import 'settings_choice.dart';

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
      padding: android
          ? const EdgeInsets.symmetric(vertical: 4)
          : const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (android)
            SettingsChoice(
              title: strings.settingsInterfaceStyle,
              value: style,
              options: const {
                AndroidStyle.material: 'Material 3',
                AndroidStyle.miuix: 'Miuix',
              },
              onChanged: (value) => state.androidStyle = value,
            ),
          SettingsChoice(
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
            SettingsChoice(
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
            SettingsChoice(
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
          SettingsChoice(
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
            const AppDivider(height: 8),
            SettingsChoice(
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
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                child: Text(strings.themeWallpaperUnavailable),
              ),
            if (source == AccentSource.custom)
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    for (final (color, en, cn) in _presets)
                      Semantics(
                        selected: state.accentColor(style) == color,
                        child: AppIconButton(
                          tooltip: zh ? cn : en,
                          onPressed: () => state.setAccentColor(style, color),
                          icon: Icon(
                            state.accentColor(style) == color
                                ? Icons.check_circle
                                : Icons.circle,
                            color: color,
                          ),
                        ),
                      ),
                    ActionButton.text(
                      onPressed: () => _chooseColor(context, style),
                      child: Text(strings.themeEditColor),
                    ),
                  ],
                ),
              ),
            if (source == AccentSource.custom ||
                (source == AccentSource.system && systemAccent != null))
              SettingsChoice(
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
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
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
