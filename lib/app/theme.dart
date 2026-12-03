import 'package:fluent_ui/fluent_ui.dart' as fluent;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_miuix/miuix.dart' as miuix;

import 'appearance.dart';

ThemeData buildAppTheme(
  Brightness brightness, {
  Color seed = defaultAccent,
  DynamicSchemeVariant palette = DynamicSchemeVariant.tonalSpot,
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
      secondary: miuixColors.secondary,
      onSecondary: miuixColors.onSecondary,
      secondaryContainer: miuixColors.secondaryContainer,
      onSecondaryContainer: miuixColors.onSecondaryContainer,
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

const windowsFontFamily = 'Microsoft YaHei';

/// Shared view styles for Windows. The Fluent theme owns rendering and colors.
class AppViewTheme extends InheritedWidget {
  const AppViewTheme({super.key, required this.data, required super.child});

  final ThemeData data;

  static ThemeData of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppViewTheme>()?.data ??
      Theme.of(context);

  @override
  bool updateShouldNotify(AppViewTheme previous) => data != previous.data;
}

ThemeData buildWindowsViewTheme(fluent.FluentThemeData theme) {
  final colors = theme.resources;
  final type = theme.typography;
  final accent = theme.accentColor.defaultBrushFor(theme.brightness);
  final scheme =
      ColorScheme.fromSeed(
        seedColor: accent,
        brightness: theme.brightness,
      ).copyWith(
        primary: accent,
        onPrimary: colors.textOnAccentFillColorPrimary,
        surface: theme.scaffoldBackgroundColor,
        onSurface: colors.textFillColorPrimary,
        onSurfaceVariant: colors.textFillColorSecondary,
        surfaceContainerLow: theme.cardColor,
        surfaceContainer: theme.cardColor,
        surfaceContainerHigh: theme.cardColor,
        surfaceContainerHighest: colors.controlFillColorInputActive,
        outline: colors.controlStrongFillColorDefault,
        outlineVariant: colors.cardStrokeColorDefault,
        error: colors.systemFillColorCritical,
        errorContainer: colors.systemFillColorCriticalBackground,
        onErrorContainer: colors.textFillColorPrimary,
      );
  return ThemeData(
    colorScheme: scheme,
    fontFamily: windowsFontFamily,
    fontFamilyFallback: const ['Microsoft YaHei UI'],
    textTheme: TextTheme(
      headlineLarge: type.titleLarge,
      headlineMedium: type.title,
      headlineSmall: type.subtitle,
      titleLarge: type.title,
      titleMedium: type.bodyStrong,
      titleSmall: type.bodyStrong,
      bodyLarge: type.bodyLarge,
      bodyMedium: type.body,
      bodySmall: type.caption,
      labelLarge: type.body,
      labelMedium: type.caption,
      labelSmall: type.caption,
    ),
  );
}
