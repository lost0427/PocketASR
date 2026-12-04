import 'package:flutter_miuix/miuix.dart' as miuix;
import 'package:material_ui/material_ui.dart';

import '../../app/android_colors.dart';
import '../../app/app_state.dart';
import '../../app/appearance.dart';
import '../../app/components.dart';
import '../../l10n/app_localizations.dart';
import 'settings_choice.dart';

// SukiSU-Nova's key colors, in display order.
const androidAccentPresets = [
  (Color(0xFFF44336), 'Red', '红色'),
  (Color(0xFFE91E63), 'Pink', '粉色'),
  (Color(0xFF9C27B0), 'Purple', '紫色'),
  (Color(0xFF673AB7), 'Deep purple', '深紫色'),
  (Color(0xFF3F51B5), 'Indigo', '靛蓝'),
  (Color(0xFF2196F3), 'Blue', '蓝色'),
  (Color(0xFF00BCD4), 'Cyan', '青色'),
  (Color(0xFF009688), 'Teal', '青绿'),
  (Color(0xFF4FAF50), 'Green', '绿色'),
  (Color(0xFFFFEB3B), 'Yellow', '黄色'),
  (Color(0xFFFFC107), 'Amber', '琥珀色'),
  (Color(0xFFFF9800), 'Orange', '橙色'),
  (Color(0xFF795548), 'Brown', '棕色'),
  (Color(0xFF607D8F), 'Blue grey', '蓝灰色'),
  (AndroidColors.wallpaperFallback, 'Sakura', '樱花粉'),
];

class PaletteChoice extends StatelessWidget {
  const PaletteChoice({super.key, required this.state, required this.style});

  final AppState state;
  final AndroidStyle style;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    return SettingsChoice(
      title: strings.themePalette,
      materialIcon: Icons.palette_outlined,
      leading: style == AndroidStyle.miuix
          ? const Icon(Icons.palette_outlined, size: 24)
          : null,
      value: state.accentPalette(style),
      options: {
        DynamicSchemeVariant.tonalSpot: strings.themePaletteTonal,
        DynamicSchemeVariant.neutral: strings.themePaletteNeutral,
        DynamicSchemeVariant.vibrant: strings.themePaletteVibrant,
        DynamicSchemeVariant.expressive: strings.themePaletteExpressive,
        DynamicSchemeVariant.rainbow: strings.themePaletteRainbow,
        DynamicSchemeVariant.fruitSalad: strings.themePaletteFruit,
        DynamicSchemeVariant.monochrome: strings.themePaletteMonochrome,
        DynamicSchemeVariant.fidelity: strings.themePaletteFidelity,
        DynamicSchemeVariant.content: strings.themePaletteContent,
      },
      onChanged: (value) => state.setAccentPalette(style, value),
    );
  }
}

class ColorSpecChoice extends StatelessWidget {
  const ColorSpecChoice({super.key, required this.state, required this.style});

  final AppState state;
  final AndroidStyle style;

  @override
  Widget build(BuildContext context) => SettingsChoice(
    title: AppLocalizations.of(context).themeColorSpec,
    materialIcon: Icons.design_services_outlined,
    leading: style == AndroidStyle.miuix
        ? const Icon(Icons.design_services_outlined, size: 24)
        : null,
    value: state.colorSpec(style),
    options: const {
      AndroidColorSpec.spec2025: 'SPEC_2025',
      AndroidColorSpec.spec2021: 'SPEC_2021',
    },
    onChanged: (value) => state.setColorSpec(style, value),
  );
}

class MiuixColorSettings extends StatefulWidget {
  const MiuixColorSettings({
    super.key,
    required this.state,
    required this.accentChoice,
  });

  final AppState state;
  final Widget accentChoice;

  @override
  State<MiuixColorSettings> createState() => _MiuixColorSettingsState();
}

class _MiuixColorSettingsState extends State<MiuixColorSettings> {
  bool _expanded = true;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final colors = miuix.MiuixTheme.of(context).colors;
    final state = widget.state;
    final source = state.accentSource(AndroidStyle.miuix);
    final wallpaperAvailable = SystemAccent.hasWallpaper(context);
    final enabled = source != AccentSource.defaultColor;
    return AppSurface(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            expanded: _expanded,
            child: miuix.MiuixBasicComponent(
              title: strings.settingsColors,
              summary: strings.settingsColorsSummary,
              startAction: Padding(
                padding: const EdgeInsetsDirectional.only(end: 4),
                child: Icon(
                  Icons.colorize,
                  size: 24,
                  color: colors.onBackground,
                ),
              ),
              endActions: [
                Icon(
                  _expanded ? Icons.expand_less : Icons.expand_more,
                  color: colors.onBackground,
                ),
              ],
              onClick: () => setState(() => _expanded = !_expanded),
            ),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 180),
            alignment: Alignment.topCenter,
            child: !_expanded
                ? const SizedBox.shrink()
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                        child: miuix.MiuixTabRowWithContour(
                          tabs: [
                            strings.themeSystem,
                            strings.themeLight,
                            strings.themeDark,
                          ],
                          selectedTabIndex: ThemeMode.values.indexOf(
                            state.themeMode,
                          ),
                          onTabSelected: (index) =>
                              state.themeMode = ThemeMode.values[index],
                          maxWidth: double.infinity,
                          height: 48,
                          colors: miuix.MiuixTabRowColors(
                            backgroundColor: colors.surfaceContainerHighest,
                            contentColor: colors.onSurfaceVariantSummary,
                            selectedBackgroundColor: colors.surfaceContainer,
                            selectedContentColor: colors.onSurfaceContainer,
                          ),
                        ),
                      ),
                      const AppDivider(),
                      AppSwitchRow(
                        title: Text(strings.settingsMonet),
                        secondary: Padding(
                          padding: const EdgeInsetsDirectional.only(end: 4),
                          child: Icon(
                            Icons.wallpaper_outlined,
                            size: 24,
                            color: colors.onBackground,
                          ),
                        ),
                        value: enabled,
                        onChanged: state.setMiuixMonetEnabled,
                      ),
                      if (enabled) widget.accentChoice,
                      if (source == AccentSource.system &&
                          wallpaperAvailable == false)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                          child: Text(strings.themeWallpaperUnavailable),
                        ),
                      if (source == AccentSource.custom) ...[
                        PaletteChoice(state: state, style: AndroidStyle.miuix),
                        ColorSpecChoice(
                          state: state,
                          style: AndroidStyle.miuix,
                        ),
                      ],
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

class MaterialColorSettings extends StatelessWidget {
  const MaterialColorSettings({
    super.key,
    required this.state,
    required this.onCustom,
  });

  final AppState state;
  final VoidCallback onCustom;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final source = state.accentSource(AndroidStyle.material);
    final modes = [
      (ThemeMode.system, false, Icons.brightness_4, strings.themeSystem),
      (ThemeMode.light, false, Icons.light_mode, strings.themeLight),
      (ThemeMode.dark, false, Icons.dark_mode, strings.themeDark),
      (ThemeMode.dark, true, Icons.circle, strings.themeAmoled),
    ];
    const innerRadius = Radius.circular(8);
    const outerRadius = Radius.circular(24);
    Widget section(Widget child, {bool last = false}) => Padding(
      padding: const EdgeInsets.only(top: 2),
      child: Card.filled(
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: innerRadius,
            bottom: last ? outerRadius : innerRadius,
          ),
        ),
        child: child,
      ),
    );

    return ListTileTheme.merge(
      tileColor: colors.surfaceBright,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: outerRadius,
          bottom: innerRadius,
        ),
      ),
      child: ExpansionTile(
        key: const PageStorageKey('material-colors'),
        initiallyExpanded: true,
        title: Text(strings.settingsColors),
        subtitle: Text(strings.settingsColorsSummary),
        leading: SizedBox.square(
          dimension: 36,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: colors.secondaryContainer,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              Icons.colorize,
              color: colors.onSecondaryContainer,
              size: 20,
            ),
          ),
        ),
        shape: const Border(),
        collapsedShape: const Border(),
        expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          section(
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                spacing: 2,
                children: [
                  for (final (mode, amoled, icon, title) in modes)
                    Expanded(
                      child: Builder(
                        builder: (context) {
                          final selected =
                              state.themeMode == mode &&
                              state.materialAmoled == amoled;
                          return IconButton.filled(
                            isSelected: selected,
                            tooltip: title,
                            onPressed: () =>
                                state.setThemeMode(mode, amoled: amoled),
                            icon: Icon(icon),
                            style: IconButton.styleFrom(
                              minimumSize: const Size.fromHeight(48),
                              backgroundColor: selected
                                  ? colors.primary
                                  : colors.surfaceContainer,
                              foregroundColor: selected
                                  ? colors.onPrimary
                                  : colors.onSurface,
                              shape: RoundedRectangleBorder(
                                borderRadius:
                                    BorderRadiusDirectional.horizontal(
                                      start:
                                          selected || mode == ThemeMode.system
                                          ? outerRadius
                                          : innerRadius,
                                      end: selected || amoled
                                          ? outerRadius
                                          : innerRadius,
                                    ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                ],
              ),
            ),
          ),
          section(_AccentSwatches(state: state, onCustom: onCustom)),
          if (source == AccentSource.system &&
              SystemAccent.hasWallpaper(context) == false)
            section(
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                child: Text(strings.themeWallpaperUnavailable),
              ),
            ),
          section(PaletteChoice(state: state, style: AndroidStyle.material)),
          section(
            ColorSpecChoice(state: state, style: AndroidStyle.material),
            last: true,
          ),
        ],
      ),
    );
  }
}

class _AccentSwatches extends StatefulWidget {
  const _AccentSwatches({required this.state, required this.onCustom});

  final AppState state;
  final VoidCallback onCustom;

  @override
  State<_AccentSwatches> createState() => _AccentSwatchesState();
}

class _AccentSwatchesState extends State<_AccentSwatches> {
  Future<List<Map<String, Color>>?>? _swatches;
  ({
    DynamicSchemeVariant variant,
    AndroidColorSpec spec,
    Brightness brightness,
    bool amoled,
    Color? extra,
  })?
  _request;

  AppState get _state => widget.state;

  Color? get _extra {
    final seed = _state.accentColor(AndroidStyle.material);
    return _state.accentSource(AndroidStyle.material) == AccentSource.custom &&
            !androidAccentPresets.any((preset) => preset.$1 == seed)
        ? seed
        : null;
  }

  List<Color?> get _seeds => [
    null,
    for (final preset in androidAccentPresets) preset.$1,
    defaultAccent,
    ?_extra,
  ];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _refresh();
  }

  @override
  void didUpdateWidget(_AccentSwatches oldWidget) {
    super.didUpdateWidget(oldWidget);
    _refresh();
  }

  void _refresh() {
    final request = (
      variant: _state.accentPalette(AndroidStyle.material),
      spec: _state.colorSpec(AndroidStyle.material),
      brightness: Theme.of(context).brightness,
      amoled: _state.materialAmoled,
      extra: _extra,
    );
    if (request == _request) return;
    _request = request;
    _swatches = AndroidColors.readSwatches(
      seeds: _seeds,
      variant: request.variant,
      spec: request.spec,
      brightness: request.brightness,
      amoled: request.amoled,
    );
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final active = _state.accentSource(AndroidStyle.material);
    final activeColor = _state.accentColor(AndroidStyle.material);
    final seeds = _seeds;
    return FutureBuilder<List<Map<String, Color>>?>(
      future: _swatches,
      builder: (context, snapshot) => SingleChildScrollView(
        key: const PageStorageKey('material-color-swatches'),
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          spacing: 12,
          children: [
            for (var i = 0; i < seeds.length; i++) ...[
              _swatch(context, i, seeds[i], active, activeColor, snapshot.data),
            ],
            SizedBox.square(
              dimension: 72,
              child: IconButton.filledTonal(
                onPressed: widget.onCustom,
                tooltip: strings.themeEditColor,
                icon: const Icon(Icons.colorize),
                style: IconButton.styleFrom(
                  backgroundColor: theme.colorScheme.surfaceContainerHigh,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _swatch(
    BuildContext context,
    int index,
    Color? seed,
    AccentSource active,
    Color activeColor,
    List<Map<String, Color>>? swatches,
  ) {
    final strings = AppLocalizations.of(context);
    final source = seed == null
        ? AccentSource.system
        : index == androidAccentPresets.length + 1
        ? AccentSource.defaultColor
        : AccentSource.custom;
    final selected =
        active == source &&
        (source != AccentSource.custom || seed == activeColor);
    final label = switch (source) {
      AccentSource.system => strings.themeWallpaperColor,
      AccentSource.defaultColor => strings.themeDefaultColor,
      AccentSource.custom =>
        '#${seed!.toARGB32().toRadixString(16).substring(2).toUpperCase()}',
    };
    final theme = Theme.of(context);
    final fallback = selected
        ? theme.colorScheme
        : ColorScheme.fromSeed(
            seedColor: seed ?? AndroidColors.wallpaperFallback,
            brightness: theme.brightness,
            dynamicSchemeVariant: _state.accentPalette(AndroidStyle.material),
          );
    final roles = swatches?.elementAtOrNull(index);
    final primary = roles?['primary'] ?? fallback.primary;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(20),
    );
    return Tooltip(
      message: label,
      child: Semantics(
        selected: selected,
        button: true,
        child: Material(
          color: roles?['surface'] ?? fallback.surface,
          shape: shape,
          child: InkWell(
            customBorder: shape,
            onTap: () {
              if (source == AccentSource.custom) {
                _state.setAccentColor(AndroidStyle.material, seed!);
              } else {
                _state.setAccentSource(AndroidStyle.material, source);
              }
            },
            child: SizedBox.square(
              dimension: 72,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox.square(
                    dimension: 48,
                    child: ClipOval(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(
                            child: ColoredBox(
                              color:
                                  roles?['primaryContainer'] ??
                                  fallback.primaryContainer,
                            ),
                          ),
                          Expanded(
                            child: ColoredBox(
                              color:
                                  roles?['tertiaryContainer'] ??
                                  fallback.tertiaryContainer,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (selected)
                    Container(
                      width: 60,
                      height: 60,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: primary, width: 2),
                      ),
                    ),
                  Container(
                    width: selected ? 26 : 22,
                    height: selected ? 26 : 22,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: primary,
                    ),
                    child: selected
                        ? Icon(
                            Icons.check,
                            color: roles?['onPrimary'] ?? fallback.onPrimary,
                            size: 18,
                          )
                        : null,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
