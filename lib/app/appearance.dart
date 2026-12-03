import 'package:dynamic_color/dynamic_color.dart';
import 'package:fluent_ui/fluent_ui.dart' as fluent;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

enum AndroidStyle { material, miuix }

enum AccentSource { defaultColor, system, custom }

enum AndroidColorSpec { spec2025, spec2021 }

enum WindowsBackdrop { solid, mica, acrylic }

enum WindowsAccent {
  system,
  yellow,
  orange,
  red,
  magenta,
  purple,
  blue,
  teal,
  green;

  fluent.AccentColor? get swatch => _presets[this];

  static final _presets = {
    yellow: _withDarkerBrush(fluent.Colors.yellow, 0.52),
    orange: _withDarkerBrush(fluent.Colors.orange, 0.12),
    red: fluent.Colors.red,
    magenta: fluent.Colors.magenta,
    purple: fluent.Colors.purple,
    blue: fluent.Colors.blue,
    teal: _withDarkerBrush(fluent.Colors.teal, 0.18),
    green: fluent.Colors.green,
  };

  // Fluent uses the dark brush under white button labels in light mode.
  static fluent.AccentColor _withDarkerBrush(
    fluent.AccentColor color,
    double amount,
  ) => fluent.AccentColor.swatch({
    ...color.swatch,
    'dark': Color.lerp(color.dark, fluent.Colors.black, amount)!,
  });
}

const defaultAccent = Color(0xFF286966);

extension SavedNames<T extends Enum> on List<T> {
  T bySavedName(String? name, T fallback) =>
      where((value) => value.name == name).firstOrNull ?? fallback;
}

class SystemAccent extends InheritedWidget {
  const SystemAccent({
    super.key,
    required this.color,
    required this.wallpaperAvailable,
    required super.child,
  });

  final Color? color;
  final bool? wallpaperAvailable;

  static Color? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<SystemAccent>()?.color;

  static bool? hasWallpaper(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<SystemAccent>()
      ?.wallpaperAvailable;

  static Future<Color?> readWindows() async {
    try {
      return await DynamicColorPlugin.getAccentColor();
    } on PlatformException {
      return null;
    }
  }

  @override
  bool updateShouldNotify(SystemAccent oldWidget) =>
      oldWidget.color != color ||
      oldWidget.wallpaperAvailable != wallpaperAvailable;
}
