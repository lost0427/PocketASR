import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'appearance.dart';

class AndroidColors {
  const AndroidColors._(this.light, this.dark, this.wallpaperAvailable);

  static const _channel = OptionalMethodChannel('pocket_asr/android_colors');
  static const wallpaperFallback = Color(0xFFFF9CA8);

  final Map<String, Color> light;
  final Map<String, Color> dark;
  final bool wallpaperAvailable;

  static Future<AndroidColors?> read(
    DynamicSchemeVariant variant,
    Color? customSeed,
    AndroidColorSpec spec,
  ) async {
    try {
      final result = await _channel.invokeMapMethod<String, Object?>(
        'palette',
        {
          'variant': variant.name,
          if (customSeed != null) 'seed': customSeed.toARGB32(),
          if (spec == AndroidColorSpec.spec2021) 'spec2021': true,
        },
      );
      if (result == null) return null;
      final light = _roles(result['light']);
      final dark = _roles(result['dark']);
      if (light.isEmpty || dark.isEmpty) return null;
      return AndroidColors._(light, dark, result['wallpaperAvailable'] == true);
    } on PlatformException {
      return null;
    }
  }

  static Future<List<Map<String, Color>>?> readSwatches({
    required List<Color?> seeds,
    required DynamicSchemeVariant variant,
    required AndroidColorSpec spec,
    required Brightness brightness,
    required bool amoled,
  }) async {
    try {
      final result = await _channel.invokeListMethod<Object?>('swatches', {
        'seeds': [for (final seed in seeds) seed?.toARGB32() ?? 0],
        'variant': variant.name,
        if (spec == AndroidColorSpec.spec2021) 'spec2021': true,
        'dark': brightness == Brightness.dark,
        'amoled': amoled,
      });
      if (result == null || result.length != seeds.length) return null;
      return result.map(_roles).toList(growable: false);
    } on PlatformException {
      return null;
    }
  }

  static Map<String, Color> _roles(Object? value) => {
    if (value is Map)
      for (final entry in value.entries)
        if (entry.key is String && entry.value is int)
          entry.key as String: Color((entry.value as int).toUnsigned(32)),
  };
}

ColorScheme applyAndroidRoles(ColorScheme scheme, Map<String, Color> roles) =>
    scheme.copyWith(
      primary: roles['primary'],
      onPrimary: roles['onPrimary'],
      primaryContainer: roles['primaryContainer'],
      onPrimaryContainer: roles['onPrimaryContainer'],
      primaryFixed: roles['primaryFixed'],
      primaryFixedDim: roles['primaryFixedDim'],
      onPrimaryFixed: roles['onPrimaryFixed'],
      onPrimaryFixedVariant: roles['onPrimaryFixedVariant'],
      secondary: roles['secondary'],
      onSecondary: roles['onSecondary'],
      secondaryContainer: roles['secondaryContainer'],
      onSecondaryContainer: roles['onSecondaryContainer'],
      secondaryFixed: roles['secondaryFixed'],
      secondaryFixedDim: roles['secondaryFixedDim'],
      onSecondaryFixed: roles['onSecondaryFixed'],
      onSecondaryFixedVariant: roles['onSecondaryFixedVariant'],
      tertiary: roles['tertiary'],
      onTertiary: roles['onTertiary'],
      tertiaryContainer: roles['tertiaryContainer'],
      onTertiaryContainer: roles['onTertiaryContainer'],
      tertiaryFixed: roles['tertiaryFixed'],
      tertiaryFixedDim: roles['tertiaryFixedDim'],
      onTertiaryFixed: roles['onTertiaryFixed'],
      onTertiaryFixedVariant: roles['onTertiaryFixedVariant'],
      error: roles['error'],
      onError: roles['onError'],
      errorContainer: roles['errorContainer'],
      onErrorContainer: roles['onErrorContainer'],
      surface: roles['surface'],
      onSurface: roles['onSurface'],
      surfaceDim: roles['surfaceDim'],
      surfaceBright: roles['surfaceBright'],
      surfaceContainerLowest: roles['surfaceContainerLowest'],
      surfaceContainerLow: roles['surfaceContainerLow'],
      surfaceContainer: roles['surfaceContainer'],
      surfaceContainerHigh: roles['surfaceContainerHigh'],
      surfaceContainerHighest: roles['surfaceContainerHighest'],
      onSurfaceVariant: roles['onSurfaceVariant'],
      outline: roles['outline'],
      outlineVariant: roles['outlineVariant'],
      shadow: roles['shadow'],
      scrim: roles['scrim'],
      inverseSurface: roles['inverseSurface'],
      onInverseSurface: roles['inverseOnSurface'],
      inversePrimary: roles['inversePrimary'],
      surfaceTint: roles['surfaceTint'],
    );
