import 'dart:io';
import 'dart:ui' show PointerDeviceKind;

import 'package:fluent_ui/fluent_ui.dart' as fluent;
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_miuix/miuix.dart' as miuix;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_asr/app/app_state.dart';
import 'package:pocket_asr/app/appearance.dart';
import 'package:pocket_asr/core/net/download_source.dart';
import 'package:pocket_asr/core/net/proxy.dart';
import 'package:pocket_asr/data/db.dart';
import 'package:pocket_asr/engine/asr_engine.dart';
import 'package:pocket_asr/engine/model_catalog.dart';
import 'package:pocket_asr/features/models/model_library.dart';
import 'package:pocket_asr/features/queue/queue_activity.dart';
import 'package:pocket_asr/features/queue/transcription_queue.dart';
import 'package:pocket_asr/l10n/app_delegates.dart';
import 'package:pocket_asr/l10n/app_localizations.dart';
import 'package:pocket_asr/main.dart';

void main() {
  ModelLibrary emptyLibrary() {
    final directory = Directory.systemTemp.createTempSync('pocket_asr_shell');
    addTearDown(() => directory.deleteSync(recursive: true));
    return ModelLibrary.fixed(
      entries: const [],
      store: LocalModelStore(directory),
    );
  }

  ModelLibrary libraryWithModel() {
    final directory = Directory.systemTemp.createTempSync('pocket_asr_shell');
    addTearDown(() => directory.deleteSync(recursive: true));
    final store = LocalModelStore(directory);
    const model = ModelEntry(
      id: 'sensevoice',
      displayName: 'SenseVoice Small',
      fileName: 'model.onnx',
      engine: 'sherpa',
      family: 'sensevoice',
      quant: 'int8',
    );
    File(store.pathFor(model))
      ..createSync(recursive: true)
      ..writeAsBytesSync([1]);
    return ModelLibrary.fixed(entries: const [model], store: store);
  }

  testWidgets('five tabs, and Settings overrides locale + theme', (
    tester,
  ) async {
    await tester.pumpWidget(PocketAsrApp(modelLibrary: emptyLibrary()));

    expect(find.byType(NavigationDestination), findsNWidgets(5));
    expect(find.text('Transcribe'), findsWidgets);

    // Follow-the-system by default.
    MaterialApp app() => tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app().themeMode, ThemeMode.system);
    expect(app().locale, isNull);

    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('中文'));
    await tester.pumpAndSettle();
    expect(app().locale, const Locale('zh'));
    expect(find.text('设置'), findsWidgets);

    await tester.tap(find.text('深色'));
    await tester.pumpAndSettle();
    expect(app().themeMode, ThemeMode.dark);
  });

  testWidgets('empty model picker opens the Models tab', (tester) async {
    await tester.pumpWidget(PocketAsrApp(modelLibrary: emptyLibrary()));

    final chooseModel = find.text('Choose downloaded model');
    await tester.ensureVisible(chooseModel);
    await tester.tap(chooseModel);
    await tester.pumpAndSettle();
    expect(
      find.text('No downloaded speech models. Download one from Models first.'),
      findsOneWidget,
    );

    await tester.tap(find.text('Open Models'));
    await tester.pumpAndSettle();

    expect(
      tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
      3,
    );
    expect(find.text('Speech models'), findsNothing);
    expect(find.text('No models available'), findsOneWidget);
  });

  testWidgets('selected model is shared with the Queue tab', (tester) async {
    await tester.pumpWidget(PocketAsrApp(modelLibrary: libraryWithModel()));

    final chooseModel = find.text('Choose downloaded model');
    await tester.ensureVisible(chooseModel);
    await tester.tap(chooseModel);
    await tester.pumpAndSettle();
    await tester.tap(find.text('SenseVoice Small'));
    await tester.pumpAndSettle();

    expect(find.text('SenseVoice Small'), findsOneWidget);
    await tester.tap(find.text('Queue'));
    await tester.pumpAndSettle();
    expect(find.text('SenseVoice Small'), findsOneWidget);
  });

  testWidgets('queue activity follows the running file', (tester) async {
    final queue = TranscriptionQueue()
      ..add(TranscriptionJob(id: 'first', audioPath: 'first.wav'))
      ..add(TranscriptionJob(id: 'second', audioPath: 'second.wav'));
    addTearDown(queue.dispose);
    queue.claimNext();
    queue.updateProgress(
      'first',
      const TranscribeProgress(ratio: .37, elapsed: Duration(seconds: 2)),
    );
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: QueueActivity(queue: queue)),
      ),
    );
    expect(find.text('first.wav'), findsOneWidget);
    expect(find.textContaining('37%'), findsOneWidget);
    expect(find.text('Pending 1'), findsOneWidget);

    queue.complete('first');
    queue.claimNext();
    queue.updateProgress(
      'second',
      const TranscribeProgress(ratio: .2, elapsed: Duration(seconds: 1)),
    );
    await tester.pump();
    expect(find.text('second.wav'), findsOneWidget);
    expect(find.textContaining('20%'), findsOneWidget);
    expect(find.text('Done 1'), findsOneWidget);
  });

  testWidgets('Miuix switches in place and keeps the selected page', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(420, 850));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final database = AppDatabase.open();
    await tester.pumpWidget(
      PocketAsrApp(database: database, modelLibrary: emptyLibrary()),
    );
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Miuix'));
    await tester.pumpAndSettle();

    expect(find.byType(miuix.MiuixNavigationBar), findsOneWidget);
    expect(find.byType(miuix.MiuixOverlayDropdownPreference), findsWidgets);
    expect(find.text('Monet colors'), findsOneWidget);
    final state = AppStateScope.of(tester.element(find.byType(HomeShell)));
    expect(state.androidStyle, AndroidStyle.miuix);
    await tester.tap(find.text('Monet colors'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Custom').last);
    await tester.pumpAndSettle();
    expect(state.accentSource(AndroidStyle.miuix), AccentSource.custom);
    expect(
      state.accentSource(AndroidStyle.material),
      AccentSource.defaultColor,
    );

    await tester.ensureVisible(find.text('Custom color'));
    await tester.tap(find.text('Custom color'));
    await tester.pumpAndSettle();
    expect(find.byType(miuix.MiuixColorPicker), findsOneWidget);
    await tester.tap(find.text('Apply color'));
    await tester.pumpAndSettle();
    expect(find.byType(miuix.MiuixColorPicker), findsNothing);
    expect(database.getSetting('miuix_accent_color'), isNotNull);

    state.androidStyle = AndroidStyle.material;
    await tester.pumpAndSettle();
    expect(
      tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
      4,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('Fluent navigation stays selected while resizing', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    await tester.binding.setSurfaceSize(const Size(1200, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final database = AppDatabase.open();
    database.setSetting('locale', 'en');
    await tester.pumpWidget(
      PocketAsrApp(database: database, modelLibrary: emptyLibrary()),
    );
    await tester.pumpAndSettle();

    expect(find.byType(fluent.FluentTheme), findsOneWidget);
    final navigation = find.byType(fluent.NavigationView);
    expect(navigation, findsOneWidget);
    final fluentTheme = fluent.FluentTheme.of(tester.element(navigation));
    expect(fluentTheme.typography.body?.fontFamily, 'Microsoft YaHei');
    final material = find.byWidgetPredicate(
      (widget) =>
          widget is Material ||
          widget is Theme ||
          widget is AnimatedTheme ||
          widget is Scaffold ||
          widget is ScaffoldMessenger ||
          widget is Card ||
          widget is ListTile ||
          widget is IconButton ||
          widget is Checkbox ||
          widget is Dialog ||
          widget is AlertDialog ||
          widget is TextField ||
          widget is PopupMenuButton ||
          widget is CircularProgressIndicator ||
          widget is NavigationBar ||
          (widget is Icon && widget.icon?.fontFamily == 'MaterialIcons'),
      skipOffstage: false,
    );
    expect(material, findsNothing);
    expect(find.byType(fluent.PaneToggleButton), findsNothing);
    final content = find.byType(fluent.ScaffoldPage);
    final contentLeft = tester.getTopLeft(content).dx;
    final expandedPane = tester.widget<fluent.NavigationView>(navigation).pane;
    await tester.binding.setSurfaceSize(const Size(1120, 820));
    await tester.pumpAndSettle();
    expect(
      tester.widget<fluent.NavigationView>(navigation).pane,
      same(expandedPane),
    );
    expect(tester.getTopLeft(content).dx, contentLeft);
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: const Offset(32, 160));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(content).dx, contentLeft);
    await mouse.moveTo(const Offset(800, 160));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(content).dx, contentLeft);
    await mouse.removePointer();
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.digit4);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pumpAndSettle();
    expect(tester.widget<fluent.NavigationView>(navigation).pane?.selected, 3);

    await tester.binding.setSurfaceSize(const Size(580, 720));
    await tester.pumpAndSettle();
    expect(tester.widget<fluent.NavigationView>(navigation).pane?.selected, 3);
    final toggle = find.byType(fluent.PaneToggleButton).hitTestable();
    expect(toggle, findsOneWidget);
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(
      tester.state<fluent.NavigationViewState>(navigation).isPaneOpen,
      isTrue,
    );
    await tester.tap(find.text('Settings').hitTestable());
    await tester.pumpAndSettle();
    expect(find.text('General'), findsOneWidget);
    expect(material, findsNothing);
    expect(find.text('30'), findsOneWidget);
    final appearance = find.byType(fluent.ComboBox<ThemeMode>);
    final appearanceBounds = tester.getRect(appearance);
    for (final selector in [
      find.byType(fluent.ComboBox<ChunkStrategy>),
      find.byType(fluent.ComboBox<ModelMirror>),
      if (Platform.isWindows) find.byType(fluent.ComboBox<ProxyMode>),
    ]) {
      final bounds = tester.getRect(selector);
      expect(bounds.width, appearanceBounds.width);
      expect(bounds.right, appearanceBounds.right);
    }
    final picker = find.text('Choose downloaded model');
    await tester.ensureVisible(picker);
    await tester.tap(picker);
    await tester.pumpAndSettle();
    expect(find.byType(fluent.ContentDialog), findsOneWidget);
    expect(material, findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
