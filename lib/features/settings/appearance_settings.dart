import 'package:fluent_ui/fluent_ui.dart' as fluent;
import 'package:flutter/foundation.dart';
import 'package:flutter_miuix/miuix.dart' as miuix;
import 'package:material_ui/material_ui.dart';

import '../../app/app_state.dart';
import '../../app/appearance.dart';
import '../../app/components.dart';
import '../../l10n/app_localizations.dart';
import 'color_settings.dart';
import 'settings_choice.dart';

class AppearanceSettings extends StatelessWidget {
  const AppearanceSettings({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final android = defaultTargetPlatform == TargetPlatform.android;
    final windowsTheme = fluent.FluentTheme.maybeOf(context);
    final style = state.androidStyle;
    final source = state.accentSource(style);
    final systemAccent = SystemAccent.of(context);
    final useMiuix = miuix.MiuixTheme.maybeOf(context) != null;
    final general = AppSurface(
      padding: android
          ? const EdgeInsets.symmetric(vertical: 4)
          : const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (android)
            SettingsChoice(
              title: strings.settingsInterfaceStyle,
              materialIcon: Icons.dashboard_outlined,
              value: style,
              options: const {
                AndroidStyle.material: 'Material 3',
                AndroidStyle.miuix: 'Miuix',
              },
              onChanged: (value) => state.androidStyle = value,
            ),
          if (!android)
            SettingsChoice(
              title: strings.settingsAppearance,
              materialIcon: Icons.brightness_6_outlined,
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
            materialIcon: Icons.language,
            value: state.locale?.languageCode ?? '',
            options: {
              '': strings.languageSystem,
              'en': strings.languageEnglish,
              'zh': strings.languageChinese,
            },
            onChanged: (value) =>
                state.locale = value.isEmpty ? null : Locale(value),
          ),
        ],
      ),
    );
    if (!android) return general;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        general,
        const SizedBox(height: 8),
        if (useMiuix)
          MiuixColorSettings(
            state: state,
            accentChoice: _accentChoice(context, source),
          )
        else
          MaterialColorSettings(
            state: state,
            onCustom: () => _chooseColor(context, AndroidStyle.material),
          ),
      ],
    );
  }

  Widget _accentChoice(BuildContext context, AccentSource source) {
    const style = AndroidStyle.miuix;
    final strings = AppLocalizations.of(context);
    final zh = Localizations.localeOf(context).languageCode == 'zh';
    final color = state.accentColor(style);
    final selectedPreset =
        source == AccentSource.custom &&
            androidAccentPresets.any((preset) => preset.$1 == color)
        ? color
        : null;
    return SettingsChoice<(AccentSource, Color?)>(
      title: strings.settingsAccent,
      leading: Padding(
        padding: const EdgeInsetsDirectional.only(end: 4),
        child: Icon(
          Icons.colorize,
          size: 24,
          color: miuix.MiuixTheme.of(context).colors.onBackground,
        ),
      ),
      value: (source, selectedPreset),
      options: {
        (AccentSource.system, null): strings.themeDefaultColor,
        for (final (color, en, cn) in androidAccentPresets)
          (AccentSource.custom, color): zh ? cn : en,
        (AccentSource.custom, null): strings.themeEditColor,
      },
      onChanged: (choice) {
        final (source, color) = choice;
        if (color != null) {
          state.setAccentColor(style, color);
        } else if (source == AccentSource.custom) {
          _chooseColor(context, style);
        } else {
          state.setAccentSource(style, source);
        }
      },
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
