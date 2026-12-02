import 'package:dynamic_color/dynamic_color.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

enum AndroidStyle { material, miuix }

enum AccentSource { defaultColor, system, custom }

enum WindowsBackdrop { solid, mica, acrylic }

const defaultAccent = Color(0xFF286966);

extension SavedNames<T extends Enum> on List<T> {
  T bySavedName(String? name, T fallback) =>
      where((value) => value.name == name).firstOrNull ?? fallback;
}

class SystemAccent extends InheritedWidget {
  const SystemAccent({super.key, required this.color, required super.child});

  final Color? color;

  static Color? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<SystemAccent>()?.color;

  static Future<Color?> read() async {
    try {
      if (defaultTargetPlatform == TargetPlatform.windows) {
        return await DynamicColorPlugin.getAccentColor();
      }
      if (defaultTargetPlatform == TargetPlatform.android) {
        final palette = await DynamicColorPlugin.getCorePalette();
        return palette == null ? null : Color(palette.primary.get(50));
      }
    } on PlatformException {
      return null;
    }
    return null;
  }

  @override
  bool updateShouldNotify(SystemAccent oldWidget) => oldWidget.color != color;
}
