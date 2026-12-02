import 'package:material_ui/material_ui.dart';
import 'package:flutter_miuix/miuix.dart' as miuix;

import 'appearance.dart';

ThemeData buildAppTheme(
  Brightness brightness, {
  Color seed = defaultAccent,
  DynamicSchemeVariant palette = DynamicSchemeVariant.tonalSpot,
  bool desktop = false,
  miuix.MiuixColors? miuixColors,
}) {
  var scheme = ColorScheme.fromSeed(
    seedColor: seed,
    brightness: brightness,
    dynamicSchemeVariant: palette,
  );
  if (miuixColors != null) {
    scheme = scheme.copyWith(
      primary: miuixColors.primary,
      onPrimary: miuixColors.onPrimary,
      primaryContainer: miuixColors.primaryContainer,
      onPrimaryContainer: miuixColors.onPrimaryContainer,
      surface: miuixColors.background,
      onSurface: miuixColors.onBackground,
      surfaceContainerLow: miuixColors.surface,
      surfaceContainer: miuixColors.surfaceContainer,
      surfaceContainerHigh: miuixColors.surfaceContainerHigh,
      surfaceContainerHighest: miuixColors.surfaceContainerHighest,
      onSurfaceVariant: miuixColors.onSurfaceVariantSummary,
    );
  }
  final base = ThemeData(
    colorScheme: scheme,
    fontFamily: desktop ? 'Segoe UI' : null,
    fontFamilyFallback: desktop ? const ['Microsoft YaHei UI'] : null,
    visualDensity: desktop ? VisualDensity.compact : VisualDensity.standard,
    scaffoldBackgroundColor: scheme.surface,
    appBarTheme: AppBarTheme(
      backgroundColor: scheme.surface,
      foregroundColor: scheme.onSurface,
      centerTitle: false,
      elevation: 0,
    ),
    navigationBarTheme: const NavigationBarThemeData(height: 68),
    cardTheme: const CardThemeData(elevation: 0, margin: EdgeInsets.zero),
    dividerTheme: const DividerThemeData(space: 1, thickness: 1),
    inputDecorationTheme: const InputDecorationTheme(
      border: OutlineInputBorder(),
      isDense: true,
    ),
  );
  return base;
}

miuix.MiuixColors miuixColorsFor(
  Brightness brightness,
  Color? seed,
  DynamicSchemeVariant palette,
) {
  final dark = brightness == Brightness.dark;
  if (seed == null) {
    return dark ? miuix.darkColorScheme() : miuix.lightColorScheme();
  }
  return miuix.miuixColorsFromSeed(
    seed: seed,
    dark: dark,
    paletteStyle: miuix.MiuixThemePaletteStyle.values.bySavedName(
      palette.name,
      miuix.MiuixThemePaletteStyle.tonalSpot,
    ),
  );
}
