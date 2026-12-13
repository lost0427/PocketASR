import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_asr/app/app_state.dart';
import 'package:pocket_asr/core/audio/audio_source.dart';
import 'package:pocket_asr/engine/asr_engine.dart';
import 'package:pocket_asr/engine/engine_registry.dart';
import 'package:pocket_asr/engine/model_catalog.dart';
import 'package:pocket_asr/features/bench/bench_page.dart';
import 'package:pocket_asr/features/models/model_library.dart';
import 'package:pocket_asr/features/settings/settings_page.dart';
import 'package:pocket_asr/l10n/app_delegates.dart';
import 'package:pocket_asr/l10n/app_localizations.dart';

Widget host(
  AppState state, {
  ModelLibrary? modelLibrary,
  bool showDecoderPreference = true,
  bool? showAndroidTools,
}) => AppStateScope(
  notifier: state,
  child: _Host(
    modelLibrary: modelLibrary,
    showDecoderPreference: showDecoderPreference,
    showAndroidTools: showAndroidTools,
  ),
);

/// Mirrors [main.dart]'s `_LocalizedApp`: it depends on [AppStateScope], so a
/// locale or theme change rebuilds the [MaterialApp] under test.
class _Host extends StatelessWidget {
  const _Host({
    this.modelLibrary,
    required this.showDecoderPreference,
    this.showAndroidTools,
  });

  final ModelLibrary? modelLibrary;
  final bool showDecoderPreference;
  final bool? showAndroidTools;

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    return MaterialApp(
      locale: state.locale,
      themeMode: state.themeMode,
      localizationsDelegates: appLocalizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: SettingsPage(
          modelLibrary: modelLibrary,
          showDecoderPreference: showDecoderPreference,
          showAndroidTools: showAndroidTools,
        ),
      ),
    );
  }
}

void main() {
  // A tall surface keeps every control on screen, so taps never miss.
  Future<void> pumpSettings(
    WidgetTester tester,
    AppState state, {
    ModelLibrary? modelLibrary,
    bool showDecoderPreference = true,
    bool? showAndroidTools,
  }) async {
    tester.view.physicalSize = const Size(1200, 4200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      host(
        state,
        modelLibrary: modelLibrary,
        showDecoderPreference: showDecoderPreference,
        showAndroidTools: showAndroidTools,
      ),
    );
  }

  testWidgets('theme and language controls still drive AppState', (
    tester,
  ) async {
    final state = AppState();
    await pumpSettings(tester, state);

    await tester.tap(find.byTooltip('Dark'));
    await tester.pumpAndSettle();
    expect(state.themeMode, ThemeMode.dark);

    await tester.tap(find.text('Language'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('中文'));
    await tester.pumpAndSettle();
    expect(state.locale, const Locale('zh'));
    expect(find.text('颜色'), findsOneWidget);
  });

  testWidgets('downloaded model, threads and decoder write to AppState', (
    tester,
  ) async {
    final state = AppState();
    addTearDown(state.dispose);
    final directory = Directory.systemTemp.createTempSync(
      'pocket_asr_settings',
    );
    addTearDown(() => directory.deleteSync(recursive: true));
    final store = LocalModelStore(directory);
    const model = ModelEntry(
      id: 'whisper',
      displayName: 'Whisper Base',
      fileName: 'model.onnx',
      engine: 'sherpa',
      family: 'whisper',
      quant: 'int8',
    );
    File(store.pathFor(model))
      ..createSync(recursive: true)
      ..writeAsBytesSync([1]);
    final library = ModelLibrary.fixed(entries: const [model], store: store);
    await pumpSettings(tester, state, modelLibrary: library);

    await tester.tap(find.text('Choose downloaded model'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Whisper Base'));
    await tester.pumpAndSettle();

    expect(state.modelFamily, 'whisper');
    expect(state.modelQuant, 'int8');
    expect(find.text('Whisper Base'), findsOneWidget);

    expect(find.byType(Slider), findsWidgets);

    await tester.tap(find.text('Audio decoder'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Prefer hardware'));
    await tester.pumpAndSettle();
    expect(state.audioDecoderPreference, AudioDecoderPreference.preferHardware);
  });

  testWidgets('decoder preference is hidden when the platform is not Android', (
    tester,
  ) async {
    final state = AppState();
    await pumpSettings(tester, state, showDecoderPreference: false);

    expect(find.text('Audio decoder'), findsNothing);
    expect(find.byType(Slider), findsWidgets);
  });

  testWidgets('the version row opens the benchmark on the seventh tap', (
    tester,
  ) async {
    // An engine override keeps the benchmark off the native worker isolate and
    // its fast probe settles the page in the test's fake-async clock.
    final state = AppState(
      engineRegistry: EngineRegistry(
        asrBuilders: {'sherpa': () => const UnavailableAsrEngine()},
      ),
    );
    await pumpSettings(tester, state);

    final version = find.textContaining(settingsAppVersion);
    expect(version, findsOneWidget);

    for (var i = 0; i < 7; i++) {
      await tester.tap(version);
      await tester.pump();
    }
    // The benchmark route is pushed; its own async setup is left to run (it may
    // show a progress spinner), so pump a frame instead of settling.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.byType(BenchPage), findsOneWidget);
  });

  testWidgets('About does not expose an in-app license viewer', (tester) async {
    final state = AppState();
    addTearDown(state.dispose);
    await pumpSettings(tester, state);
    expect(find.byType(LicensePage), findsNothing);
    expect(find.text('Open-source licenses'), findsNothing);
  });

  testWidgets('chunking controls write to AppState and reset to defaults', (
    tester,
  ) async {
    final state = AppState();
    await pumpSettings(tester, state);

    // Switch to energy detection (a loudness gate, never called a neural VAD).
    final mode = find.text('Mode');
    await tester.ensureVisible(mode);
    await tester.pumpAndSettle();
    await tester.tap(mode);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Energy detection'));
    await tester.pumpAndSettle();
    expect(state.chunkStrategy, ChunkStrategy.energy);

    state.chunkSeconds = 10;
    await tester.pumpAndSettle();
    expect(state.chunkSeconds, 10);

    await tester.ensureVisible(find.text('Reset chunking'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reset chunking'));
    await tester.pumpAndSettle();

    expect(state.chunkStrategy, ChunkStrategy.fixed);
    expect(state.chunkSeconds, AppState.defaultChunkSettings.chunkSeconds);
    expect(
      state.energyThreshold,
      AppState.defaultChunkSettings.energyThreshold,
    );
    expect(state.speechPadMs, AppState.defaultChunkSettings.speechPadMs);
  });

  testWidgets('period correction switch writes to AppState', (tester) async {
    final state = AppState();
    addTearDown(state.dispose);
    await pumpSettings(tester, state);

    expect(state.autoCorrectPeriods, isFalse);
    final toggle = find.text('Merge consecutive periods');
    await tester.ensureVisible(toggle);
    await tester.pumpAndSettle();
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(state.autoCorrectPeriods, isTrue);
  });

  testWidgets('mirror prefix expands from its row and retains edits', (
    tester,
  ) async {
    final state = AppState();
    addTearDown(state.dispose);
    await pumpSettings(tester, state);
    final row = find.text('GitHub mirror prefix');
    final hint = find.text('https://ghfast.top/');
    expect(hint, findsNothing);
    await tester.tap(row);
    await tester.pumpAndSettle();
    final input = find.ancestor(of: hint, matching: find.byType(TextField));
    const url = 'https://mirror.example/';
    await tester.enterText(input, url);
    await tester.tap(row);
    await tester.pumpAndSettle();
    expect(input, findsNothing);
    expect(state.githubPrefix, url);
    expect(find.text(url), findsOneWidget);
    await tester.tap(row);
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(input).controller!.text, url);
  });

  testWidgets('Android tools show backup and update actions under About', (
    tester,
  ) async {
    final state = AppState();
    addTearDown(state.dispose);
    await pumpSettings(tester, state, showAndroidTools: true);

    expect(find.text('Export data and models'), findsOneWidget);
    expect(find.text('Import backup'), findsOneWidget);
    expect(find.text('Check for updates'), findsOneWidget);
  });
}
