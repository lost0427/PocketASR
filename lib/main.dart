import 'dart:async';
import 'dart:io' show Platform;

import 'package:fluent_ui/fluent_ui.dart' as fluent;
import 'package:flutter/foundation.dart';
// Miuix 1.4 uses the SDK Material editor internally.
// ignore: deprecated_member_use
import 'package:flutter/material.dart' as legacy;
import 'package:flutter_localizations/flutter_localizations.dart'
    as legacy_l10n;
import 'package:flutter_miuix/miuix.dart' as miuix;
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

import 'app/app_state.dart';
import 'app/appearance.dart';
import 'app/components.dart';
import 'app/desktop_shell.dart';
import 'app/theme.dart';
import 'app/windows_theme.dart';
import 'core/backup/backup_service.dart';
import 'core/update/release_check.dart';
import 'core/net/proxy.dart';
import 'data/db.dart';
import 'features/models/models_page.dart';
import 'features/models/model_library.dart';
import 'features/history/history_page.dart';
import 'features/queue/queue_page.dart';
import 'features/queue/transcription_queue.dart';
import 'features/settings/settings_page.dart';
import 'features/transcribe/transcribe_page.dart';
import 'features/update/update_dialog.dart';
import 'l10n/app_delegates.dart';
import 'l10n/app_localizations.dart';
import 'remote/pair_link.dart';

final _appHomeKey = GlobalKey();

final GlobalKey<NavigatorState> appNavigatorKey = GlobalKey<NavigatorState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (Platform.isWindows) {
    ProxySettings.autoDetect = true;
    await ProxySettings.ensureSystemProxy();
  }
  final directory = await getApplicationDocumentsDirectory();
  final support = await getApplicationSupportDirectory();
  await BackupService.applyPendingRestore(
    documentsDirectory: directory.path,
    supportDirectory: support.path,
  );
  // After restore, so an old backup cannot resurrect retired bundles.
  await retireRemovedModelBundles(support.path);
  runApp(
    PocketAsrApp(
      database: AppDatabase.open(
        path: '${directory.path}${Platform.pathSeparator}$databaseFileName',
      ),
      supportDirectory: support.path,
    ),
  );
}

/// Root of the app. Owns the single [AppState] and hands it to the tree.
class PocketAsrApp extends StatefulWidget {
  const PocketAsrApp({
    super.key,
    this.database,
    this.modelLibrary,
    this.supportDirectory,
  });

  final AppDatabase? database;
  final ModelLibrary? modelLibrary;
  final String? supportDirectory;

  @override
  State<PocketAsrApp> createState() => _PocketAsrAppState();
}

class _PocketAsrAppState extends State<PocketAsrApp>
    with WidgetsBindingObserver {
  late final AppState _state = AppState(
    database: widget.database,
    supportDirectory: widget.supportDirectory,
  );

  Timer? _updateTimer;
  Color? _systemAccent;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _state.startRemoteOutbox();
    unawaited(_refreshAccent());
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => unawaited(_listenForPairLinks()),
    );
    if (defaultTargetPlatform == TargetPlatform.windows) {
      _updateTimer = Timer(
        const Duration(seconds: 5),
        () => unawaited(_checkForUpdates()),
      );
    }
  }

  Future<void> _checkForUpdates() async {
    if (!_state.updateCheckStartup) return;
    try {
      final info = await ReleaseChecker(currentVersion: settingsAppVersion)
          .check();
      if (!_state.updateCheckStartup ||
          info == null ||
          info.version == _state.skippedUpdateVersion) {
        return;
      }
      final context = _appHomeKey.currentContext;
      if (context == null || !context.mounted) return;
      await handleAvailableUpdate(context, _state, info);
    } on Object {
      // A launch check is best effort; a manual check reports the error.
    }
  }

  Future<void> _listenForPairLinks() async {
    await listenForPairLinks((link) async {
      try {
        await _state.pairWithLink(link);
        _showSnack(
          _l10n?.remotePaired(link.name) ?? 'Paired with ${link.name}',
        );
      } on Object catch (error) {
        _showSnack(
          _l10n?.remotePairFailed('$error') ?? 'Pairing failed: $error',
        );
      }
    });
  }

  AppLocalizations? get _l10n {
    final context = _appHomeKey.currentContext;
    return context == null ? null : AppLocalizations.of(context);
  }

  void _showSnack(String text) {
    final context = _appHomeKey.currentContext;
    if (context != null) AppFeedback(context).show(text);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(_state.remoteOutbox.tick());
      unawaited(_refreshAccent());
    }
  }

  @override
  void didChangePlatformBrightness() => unawaited(_refreshAccent());

  Future<void> _refreshAccent() async {
    final color = await SystemAccent.read();
    if (mounted && color != _systemAccent) {
      setState(() => _systemAccent = color);
    }
  }

  @override
  void dispose() {
    _updateTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    _state.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppStateScope(
      notifier: _state,
      child: SystemAccent(
        color: _systemAccent,
        child: _LocalizedApp(modelLibrary: widget.modelLibrary),
      ),
    );
  }
}

/// Sits below [AppStateScope], so a theme or locale change rebuilds the app.
class _LocalizedApp extends StatelessWidget {
  const _LocalizedApp({this.modelLibrary});

  final ModelLibrary? modelLibrary;

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final systemAccent = SystemAccent.of(context);
    final home = HomeShell(key: _appHomeKey, modelLibrary: modelLibrary);
    if (defaultTargetPlatform == TargetPlatform.windows) {
      final accent =
          state.windowsAccent.swatch ??
          fluent.ColorExtension(systemAccent ?? defaultAccent).toAccentColor();
      return WidgetsApp(
        onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
        color: accent.normal,
        debugShowCheckedModeBanner: false,
        locale: state.locale,
        navigatorKey: appNavigatorKey,
        pageRouteBuilder: <T>(settings, builder) =>
            fluent.FluentPageRoute<T>(settings: settings, builder: builder),
        localizationsDelegates: [
          ...appLocalizationsDelegates,
          fluent.FluentLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) {
          final brightness = switch (state.themeMode) {
            ThemeMode.system => MediaQuery.platformBrightnessOf(context),
            ThemeMode.light => Brightness.light,
            ThemeMode.dark => Brightness.dark,
          };
          return WindowsTheme(
            backdrop: MediaQuery.highContrastOf(context)
                ? WindowsBackdrop.solid
                : state.windowsBackdrop,
            brightness: brightness,
            accent: accent,
            child: child ?? const SizedBox.shrink(),
          );
        },
        home: home,
      );
    }

    final style = state.androidStyle;
    final source = state.accentSource(style);
    final seed = switch (source) {
      AccentSource.defaultColor => null,
      AccentSource.system => systemAccent,
      AccentSource.custom => state.accentColor(style),
    };
    final palette = state.accentPalette(style);
    final useMiuix = style == AndroidStyle.miuix;
    final lightMiuix = useMiuix
        ? miuixColorsFor(Brightness.light, seed, palette)
        : null;
    final darkMiuix = useMiuix
        ? miuixColorsFor(Brightness.dark, seed, palette)
        : null;

    return MaterialApp(
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      debugShowCheckedModeBanner: false,
      builder: (context, child) {
        if (!useMiuix) return child ?? const SizedBox.shrink();
        final brightness = Theme.of(context).brightness;
        // Miuix's editor still uses the SDK's Material subclasses.
        return legacy.Theme(
          data: legacy.ThemeData(brightness: brightness),
          child: legacy.Material(
            type: legacy.MaterialType.transparency,
            child: miuix.MiuixTheme(
              data: miuix.MiuixThemeData.of(
                brightness,
                lightColors: lightMiuix,
                darkColors: darkMiuix,
              ),
              child: child ?? const SizedBox.shrink(),
            ),
          ),
        );
      },
      theme: buildAppTheme(
        Brightness.light,
        seed: seed ?? defaultAccent,
        palette: seed == null ? DynamicSchemeVariant.tonalSpot : palette,
        miuixColors: lightMiuix,
      ),
      darkTheme: buildAppTheme(
        Brightness.dark,
        seed: seed ?? defaultAccent,
        palette: seed == null ? DynamicSchemeVariant.tonalSpot : palette,
        miuixColors: darkMiuix,
      ),
      themeMode: state.themeMode,
      locale: state.locale, // null = follow the system language
      navigatorKey: appNavigatorKey,
      localizationsDelegates: [
        ...appLocalizationsDelegates,
        // ignore: deprecated_member_use
        if (useMiuix) legacy_l10n.GlobalMaterialLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      home: home,
    );
  }
}

/// Bottom navigation shell. [IndexedStack] keeps every page alive, so state
/// survives tab switches.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key, this.modelLibrary});

  final ModelLibrary? modelLibrary;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;
  VoidCallback? _stopRecording;
  final _bodyKey = GlobalKey();
  final _queue = TranscriptionQueue();
  late final ModelLibrary _modelLibrary =
      widget.modelLibrary ?? ModelLibrary.local();

  void _openModels() => setState(() => _index = 3);

  @override
  void dispose() {
    _queue.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    // Production selects the real engine from AppState (sherpa by default);
    // the page asks it what it can do and stays honest when it cannot run.
    final state = AppStateScope.of(context);
    final engine = state.engine;

    // Real feature pages replace the placeholders in later phases.
    final sections = <ShellDestination>[
      ShellDestination(
        icon: Icons.mic_none,
        selectedIcon: Icons.mic,
        label: l10n.navTranscribe,
        page: TranscribePage(
          engine: engine,
          state: state,
          transcriptRepo: state.transcriptRepo,
          modelLibrary: _modelLibrary,
          onManageModels: _openModels,
          queue: _queue,
          onOpenQueue: () => setState(() => _index = 1),
          onRecordingChanged: defaultTargetPlatform == TargetPlatform.android
              ? (stop) => setState(() => _stopRecording = stop)
              : null,
        ),
      ),
      ShellDestination(
        icon: Icons.list_alt_outlined,
        selectedIcon: Icons.list_alt,
        label: l10n.navQueue,
        page: QueuePage(
          engine: engine,
          state: state,
          transcriptRepo: state.transcriptRepo,
          modelLibrary: _modelLibrary,
          onManageModels: _openModels,
          queue: _queue,
        ),
      ),
      ShellDestination(
        icon: Icons.history,
        selectedIcon: Icons.history,
        label: l10n.navHistory,
        page: HistoryPage(
          repo: state.transcriptRepo,
          search: state.searchRepo,
          indexer: state.indexer,
          active: _index == 2,
        ),
      ),
      ShellDestination(
        icon: Icons.layers_outlined,
        selectedIcon: Icons.layers,
        label: l10n.navModels,
        page: ModelsPage(state: state, library: _modelLibrary),
      ),
      ShellDestination(
        icon: Icons.settings_outlined,
        selectedIcon: Icons.settings,
        label: l10n.navSettings,
        page: SettingsPage(
          modelLibrary: _modelLibrary,
          onManageModels: _openModels,
        ),
      ),
    ];

    final body = IndexedStack(
      key: _bodyKey,
      index: _index,
      children: [
        for (final (index, section) in sections.indexed)
          ExcludeFocus(
            excluding: index != _index,
            child: TickerMode(enabled: index == _index, child: section.page),
          ),
      ],
    );
    void select(int index) => setState(() => _index = index);
    if (defaultTargetPlatform == TargetPlatform.windows) {
      return DesktopShell(
        index: _index,
        onSelected: select,
        destinations: sections,
        body: body,
      );
    }
    final stopRecording = _stopRecording;
    final mobileBody = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (stopRecording != null && _index != 0)
          AppSurface(
            margin: mobilePagePadding.copyWith(bottom: 0),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              children: [
                Semantics(
                  liveRegion: true,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const AppIcon(Icons.mic),
                      const SizedBox(width: 8),
                      Flexible(child: Text(l10n.recordInProgress)),
                    ],
                  ),
                ),
                ActionButton.secondary(
                  onPressed: () {
                    stopRecording();
                    select(0);
                  },
                  child: Text(l10n.recordStop),
                ),
              ],
            ),
          ),
        Expanded(child: body),
      ],
    );
    if (state.androidStyle == AndroidStyle.miuix) {
      final colors = miuix.MiuixTheme.of(context).colors;
      return Scaffold(
        body: miuix.MiuixScaffold(
          topBar: miuix.MiuixSmallTopAppBar(title: sections[_index].label),
          bottomBar: miuix.MiuixNavigationBar(
            children: [
              for (final (index, section) in sections.indexed)
                miuix.MiuixNavigationBarItem(
                  selected: index == _index,
                  onPressed: () => select(index),
                  icon: Icon(
                    index == _index ? section.selectedIcon : section.icon,
                  ),
                  label: section.label,
                  labelWidget: Text(
                    section.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textScaler: MediaQuery.textScalerOf(context)
                        .clamp(maxScaleFactor: 1.6),
                    style: TextStyle(
                      height: 1.15,
                      color: index == _index
                          ? colors.onSurface
                          : colors.onSurfaceVariantSummary,
                    ),
                  ),
                ),
            ],
          ),
          content: (padding) => Padding(padding: padding, child: mobileBody),
        ),
      );
    }
    return Scaffold(
      appBar: AppBar(title: Text(sections[_index].label)),
      body: SafeArea(top: false, bottom: false, child: mobileBody),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: select,
        destinations: [
          for (final section in sections)
            NavigationDestination(
              icon: Icon(section.icon),
              selectedIcon: Icon(section.selectedIcon),
              label: section.label,
            ),
        ],
      ),
    );
  }
}
