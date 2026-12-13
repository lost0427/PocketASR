import 'dart:io';
import 'dart:ui' show PointerDeviceKind;

import 'package:fluent_ui/fluent_ui.dart' as fluent;
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart' show kSecondaryMouseButton;
import 'package:flutter/services.dart';
import 'package:flutter_miuix/miuix.dart' as miuix;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_asr/app/app_state.dart';
import 'package:pocket_asr/app/appearance.dart';
import 'package:pocket_asr/app/components.dart';
import 'package:pocket_asr/core/net/download_source.dart';
import 'package:pocket_asr/core/net/proxy.dart';
import 'package:pocket_asr/data/db.dart';
import 'package:pocket_asr/engine/asr_engine.dart';
import 'package:pocket_asr/engine/model_catalog.dart';
import 'package:pocket_asr/features/models/model_library.dart';
import 'package:pocket_asr/features/queue/queue_activity.dart';
import 'package:pocket_asr/features/queue/transcription_queue.dart';
import 'package:pocket_asr/features/remote/remote_widgets.dart';
import 'package:pocket_asr/features/transcribe/transcribe_page.dart';
import 'package:pocket_asr/l10n/app_delegates.dart';
import 'package:pocket_asr/l10n/app_localizations.dart';
import 'package:pocket_asr/main.dart';
import 'package:pocket_asr/remote/remote_job_repo.dart';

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
      displayName: 'SenseVoice Small (sherpa-onnx int8)',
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
    final database = AppDatabase.open()
      ..setSetting('android_style', AndroidStyle.material.name);
    await tester.pumpWidget(
      PocketAsrApp(database: database, modelLibrary: emptyLibrary()),
    );

    expect(
      find.descendant(
        of: find.byType(AppNavigationBar),
        matching: find.byType(Text),
      ),
      findsNWidgets(5),
    );
    expect(find.text('Transcribe'), findsWidgets);

    // Follow-the-system by default.
    MaterialApp app() => tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app().themeMode, ThemeMode.system);
    expect(app().locale, isNull);

    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Language'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('中文'));
    await tester.pumpAndSettle();
    expect(app().locale, const Locale('zh'));
    expect(find.text('设置'), findsWidgets);

    await tester.tap(find.byTooltip('深色'));
    await tester.pumpAndSettle();
    expect(app().themeMode, ThemeMode.dark);
  });

  testWidgets('empty model picker opens the Models tab', (tester) async {
    final database = AppDatabase.open()
      ..setSetting('android_style', AndroidStyle.material.name);
    await tester.pumpWidget(
      PocketAsrApp(database: database, modelLibrary: emptyLibrary()),
    );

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
      tester
          .widget<AppNavigationBar>(find.byType(AppNavigationBar))
          .selectedIndex,
      3,
    );
    expect(find.text('Speech models'), findsNothing);
    expect(find.text('No models available'), findsOneWidget);
  });

  testWidgets('selected model is shared with the Queue tab', (tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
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
    final title = find.text('SenseVoice Small');
    final variant = find.textContaining('sherpa-onnx');
    expect(tester.getTopLeft(title).dx, tester.getTopLeft(variant).dx);
    expect(
      tester.getBottomLeft(title).dy,
      lessThanOrEqualTo(tester.getTopLeft(variant).dy),
    );
    expect(
      tester.getSize(find.text('Run queue')).height,
      tester.getSize(find.text('Add audio')).height,
    );
    expect(
      tester.getCenter(find.text('Run queue')).dy,
      tester.getCenter(find.text('Add audio')).dy,
    );
  });

  testWidgets('pairing labels and validation stay visible with the keyboard', (
    tester,
  ) async {
    final state = AppState();
    addTearDown(state.dispose);
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 740);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: ComputerLinkSection(state: state)),
      ),
    );
    await tester.tap(find.byIcon(Icons.add_link));
    await tester.pumpAndSettle();
    final fields = find.byType(AppTextField);
    expect(fields, findsNWidgets(3));
    expect(find.text('Port'), findsOneWidget);
    expect(find.text('47821'), findsOneWidget);
    await tester.enterText(find.byType(EditableText).at(1), '70000');
    await tester.enterText(find.byType(EditableText).last, '123');
    tester.view.viewInsets = const FakeViewPadding(bottom: 320);
    await tester.pumpAndSettle();
    expect(tester.getBottomLeft(find.text('Pair')).dy, lessThan(420));
    await tester.tap(find.text('Pair'));
    await tester.pumpAndSettle();
    expect(find.text('Enter a port from 1 to 65535.'), findsOneWidget);
    expect(
      find.text('The pairing code must contain six digits.'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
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

  testWidgets('Android uses native light and dark colors and setting roles', (
    tester,
  ) async {
    const channel = MethodChannel('pocket_asr/android_colors');
    const lightPrimary = Color(0xFF345678);
    const darkPrimary = Color(0xFFABCDEF);
    const lightCard = Color(0xFFF8F7FD);
    final requests = <Map<String, Object?>>[];
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (call) async {
      final arguments = Map<String, Object?>.from(call.arguments as Map);
      if (call.method == 'swatches') {
        return [
          for (final _ in arguments['seeds']! as List)
            {'primary': lightPrimary.toARGB32().toSigned(32)},
        ];
      }
      expect(call.method, 'palette');
      requests.add(arguments);
      return {
        'wallpaperAvailable': arguments['seed'] == null,
        'light': {
          'primary': lightPrimary.toARGB32().toSigned(32),
          'surfaceBright': lightCard.toARGB32().toSigned(32),
        },
        'dark': {'primary': darkPrimary.toARGB32().toSigned(32)},
      };
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    final database = AppDatabase.open()
      ..setSetting('android_style', AndroidStyle.material.name);
    await tester.pumpWidget(
      PocketAsrApp(database: database, modelLibrary: emptyLibrary()),
    );
    await tester.pumpAndSettle();
    MaterialApp app() => tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(requests.single, {'variant': 'tonalSpot'});
    expect(app().theme!.colorScheme.primary, lightPrimary);
    expect(app().darkTheme!.colorScheme.primary, darkPrimary);

    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Wallpaper'), findsOneWidget);
    final variant = find.text('Tonal spot');
    expect(tester.widget<Text>(variant).style!.color, lightPrimary);
    expect(CardTheme.of(tester.element(variant)).color, lightCard);
    expect(find.text('Preview'), findsNothing);

    final state = AppStateScope.of(tester.element(find.byType(HomeShell)));
    await tester.tap(find.byTooltip('#F44336'));
    await tester.pumpAndSettle();
    expect(state.accentColor(AndroidStyle.material), const Color(0xFFF44336));
    state.setAccentPalette(AndroidStyle.material, DynamicSchemeVariant.neutral);
    await tester.pumpAndSettle();
    expect(requests.last, {'variant': 'neutral', 'seed': 0xFFF44336});
    final standard = find.text('Color standard');
    await tester.ensureVisible(standard);
    await tester.tap(standard);
    await tester.pumpAndSettle();
    await tester.tap(find.text('SPEC_2021'));
    await tester.pumpAndSettle();
    expect(requests.last, {
      'variant': 'neutral',
      'seed': 0xFFF44336,
      'spec2021': true,
    });

    final amoled = find.byTooltip('AMOLED dark');
    await tester.ensureVisible(amoled);
    await tester.tap(amoled);
    await tester.pumpAndSettle();
    expect(app().darkTheme!.colorScheme.surface, Colors.black);
    expect(database.getSetting('material_amoled'), 'true');
    state.themeMode = ThemeMode.light;
    state.androidStyle = AndroidStyle.miuix;
    await tester.pumpAndSettle();
    final prefs = find.byType(miuix.MiuixDropdownArrowEndAction).first;
    expect(
      miuix.MiuixTheme.of(tester.element(prefs)).colors.primary,
      miuix.lightColorScheme().primary,
    );
    state.setAccentSource(AndroidStyle.miuix, AccentSource.system);
    await tester.pumpAndSettle();
    expect(requests.last, {'variant': 'tonalSpot'});
    expect(
      miuix.MiuixTheme.of(tester.element(prefs)).colors.primary,
      lightPrimary,
    );
  });

  testWidgets('Material colors restore expansion and swatch scrolling', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(412, 850));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final database = AppDatabase.open()
      ..setSetting('android_style', AndroidStyle.material.name);
    await tester.pumpWidget(
      PocketAsrApp(database: database, modelLibrary: emptyLibrary()),
    );
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();

    final colors = find.byType(ExpansionTile);
    final header = find.text('Colors');
    final model = find.text('Model');
    final swatches = find.descendant(
      of: colors,
      matching: find.byWidgetPredicate(
        (widget) =>
            widget is SingleChildScrollView &&
            widget.scrollDirection == Axis.horizontal,
      ),
    );
    final scrollable = find.descendant(
      of: swatches,
      matching: find.byType(Scrollable),
    );
    double offset() =>
        tester.state<ScrollableState>(scrollable).position.pixels;

    final expandedModelTop = tester.getTopLeft(model).dy;
    await tester.drag(swatches, const Offset(-200, 0));
    await tester.pumpAndSettle();
    final swatchOffset = offset();
    expect(swatchOffset, greaterThan(0));

    for (var i = 0; i < 2; i++) {
      await tester.tap(header);
      await tester.pumpAndSettle();
      expect(swatches, findsNothing);
      expect(
        tester.getTopLeft(model).dy - tester.getBottomLeft(colors).dy,
        closeTo(16, 1),
      );
      await tester.tap(header);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(swatches, findsOneWidget);
      expect(offset(), closeTo(swatchOffset, 1));
      expect(tester.getTopLeft(model).dy, closeTo(expandedModelTop, 1));
      expect(find.text('Color standard').hitTestable(), findsOneWidget);
      await tester.tap(find.text('Color standard'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.tap(find.text(i == 0 ? 'SPEC_2021' : 'SPEC_2025'));
      await tester.pumpAndSettle();
      expect(find.text(i == 0 ? 'SPEC_2025' : 'SPEC_2021'), findsNothing);
    }
  });

  for (final style in AndroidStyle.values) {
    testWidgets('${style.name} closes the style menu on tab changes', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(360, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final database = AppDatabase.open()
        ..setSetting('android_style', style.name)
        ..setSetting('locale', 'en');
      await tester.pumpWidget(
        PocketAsrApp(database: database, modelLibrary: emptyLibrary()),
      );
      await tester.pumpAndSettle();
      final bar = find.byType(AppNavigationBar);
      Future<void> tab(String label) async {
        await tester.tap(find.descendant(of: bar, matching: find.text(label)));
        await tester.pumpAndSettle();
      }

      await tab('Settings');
      final other = find.text(
        style == AndroidStyle.miuix ? 'Material 3' : 'Miuix',
      );
      await tester.tap(find.text('Interface style'));
      await tester.pumpAndSettle();
      expect(other.hitTestable(), findsOneWidget);
      await tab('History');
      expect(tester.widget<AppNavigationBar>(bar).selectedIndex, 2);
      expect(other, findsNothing);
      await tab('Settings');
      expect(other, findsNothing);
      await tester.tap(find.text('Interface style'));
      await tester.pumpAndSettle();
      await tester.tap(other);
      await tester.pumpAndSettle();
      expect(
        AppStateScope.of(tester.element(find.byType(HomeShell))).androidStyle,
        isNot(style),
      );
    });
  }

  testWidgets(
    'mobile navigation reserves one bottom inset and five equal targets',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      tester.platformDispatcher.textScaleFactorTestValue = 1.4;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final database = AppDatabase.open()..setSetting('locale', 'en');
      tester.view.physicalSize = const Size(320, 800);
      await tester.pumpWidget(
        PocketAsrApp(database: database, modelLibrary: emptyLibrary()),
      );
      final state = AppStateScope.of(tester.element(find.byType(HomeShell)));
      final bar = find.byType(AppNavigationBar);
      for (final style in AndroidStyle.values) {
        state.androidStyle = style;
        for (final (width, inset) in const [
          (320.0, 24.0),
          (360.0, 0.0),
          (390.0, 48.0),
          (430.0, 24.0),
        ]) {
          tester.view.physicalSize = Size(width, 800);
          tester.view.viewPadding = FakeViewPadding(bottom: inset);
          tester.view.padding = FakeViewPadding(bottom: inset);
          await tester.pumpAndSettle();
          final bounds = tester.getRect(bar);
          expect(bounds.height, 64 + inset);
          expect(bounds.bottom, 800);
          final icons = find.descendant(of: bar, matching: find.byType(Icon));
          expect(icons, findsNWidgets(5));
          for (var i = 0; i < 5; i++) {
            expect(
              tester.getCenter(icons.at(i)).dx,
              closeTo(width * (i + .5) / 5, .01),
            );
          }
          expect(tester.takeException(), isNull);
        }
        final origin = tester.getTopLeft(bar);
        await tester.tapAt(origin + const Offset(88, 2));
        await tester.pumpAndSettle();
        expect(tester.widget<AppNavigationBar>(bar).selectedIndex, 1);
        await tester.tapAt(origin + const Offset(2, 62));
        await tester.pumpAndSettle();
        expect(tester.widget<AppNavigationBar>(bar).selectedIndex, 0);
      }
    },
  );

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

    final bar = find.byType(AppNavigationBar);
    final bounds = tester.getRect(bar);
    final settings = find.descendant(of: bar, matching: find.text('Settings'));
    final labelPosition = tester.getCenter(settings);
    expect(
      find.descendant(of: bar, matching: find.byType(miuix.MiuixPressable)),
      findsNWidgets(5),
    );
    expect(find.byType(miuix.MiuixDropdownArrowEndAction), findsWidgets);
    final monet = find.text('Enable Monet colors');
    final accent = find.text('Accent color');
    final colors = find.text('Colors');
    expect(find.byType(miuix.MiuixTabRowWithContour), findsOneWidget);
    await tester.tap(colors);
    await tester.pumpAndSettle();
    expect(monet, findsNothing);
    await tester.tap(colors);
    await tester.pumpAndSettle();
    expect(monet, findsOneWidget);
    expect(accent, findsNothing);
    final state = AppStateScope.of(tester.element(find.byType(HomeShell)));
    expect(state.androidStyle, AndroidStyle.miuix);
    await tester.tap(monet);
    await tester.pumpAndSettle();
    expect(state.accentSource(AndroidStyle.miuix), AccentSource.system);
    await tester.tap(accent);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Red'));
    await tester.pumpAndSettle();
    expect(state.accentColor(AndroidStyle.miuix), const Color(0xFFF44336));
    expect(find.text('Color standard'), findsOneWidget);
    await tester.tap(accent);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Custom color'));
    await tester.tap(find.text('Custom color'));
    await tester.pumpAndSettle();
    expect(find.byType(miuix.MiuixColorPicker), findsOneWidget);
    await tester.tap(find.text('Apply color'));
    await tester.pumpAndSettle();
    expect(find.byType(miuix.MiuixColorPicker), findsNothing);
    expect(database.getSetting('miuix_accent_color'), isNotNull);
    expect(state.accentSource(AndroidStyle.miuix), AccentSource.custom);

    await tester.tap(monet);
    await tester.pumpAndSettle();
    expect(accent, findsNothing);
    expect(state.accentSource(AndroidStyle.miuix), AccentSource.defaultColor);
    await tester.tap(monet);
    await tester.pumpAndSettle();
    expect(accent, findsOneWidget);
    expect(state.accentSource(AndroidStyle.miuix), AccentSource.custom);
    expect(state.accentSource(AndroidStyle.material), AccentSource.system);

    final style = find.text('Interface style');
    await tester.ensureVisible(style);
    await tester.tap(style);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Material 3'));
    await tester.pumpAndSettle();
    expect(database.getSetting('android_style'), AndroidStyle.material.name);
    expect(tester.widget<AppNavigationBar>(bar).selectedIndex, 4);
    expect(tester.getRect(bar), bounds);
    expect(tester.getCenter(settings), labelPosition);
    expect(
      find.descendant(of: bar, matching: find.byType(InkWell)),
      findsNWidgets(5),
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
          widget is AppNavigationBar ||
          (widget is Icon && widget.icon?.fontFamily == 'MaterialIcons'),
      skipOffstage: false,
    );
    expect(material, findsNothing);
    expect(find.byType(fluent.PaneToggleButton), findsNothing);
    final content = find.byType(fluent.ScaffoldPage);
    final contentLeft = tester.getTopLeft(content).dx;
    final sidebarItem = find.byIcon(fluent.WindowsIcons.history);
    final sidebarTop = tester.getTopLeft(sidebarItem).dy;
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
    await tester.binding.setSurfaceSize(const Size(980, 820));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(sidebarItem).dy, sidebarTop);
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

  testWidgets('Windows settings modes keep the following sections in place', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    await tester.binding.setSurfaceSize(const Size(1200, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final database = AppDatabase.open()..setSetting('locale', 'en');
    await tester.pumpWidget(
      PocketAsrApp(database: database, modelLibrary: emptyLibrary()),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    final state = AppStateScope.of(tester.element(find.byType(HomeShell)));
    final updates = find.text('Updates');
    final top = tester.getTopLeft(updates).dy;
    final textBox = find.byType(fluent.TextBox);
    fluent.TextBox input(String placeholder) => tester
        .widgetList<fluent.TextBox>(textBox)
        .singleWhere((field) => field.placeholder == placeholder);

    if (Platform.isWindows) {
      for (final mode in ProxyMode.values) {
        state.proxyMode = mode;
        await tester.pumpAndSettle();
        expect(tester.getTopLeft(updates).dy, top);
        expect(input('127.0.0.1:7890').enabled, mode == ProxyMode.manual);
      }
    }
    for (final mirror in ModelMirror.values) {
      state.modelMirror = mirror;
      state.modelMirrorHost = 'example.test';
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(updates).dy, top);
      expect(input('Custom host').enabled, mirror == ModelMirror.custom);
    }
    for (final strategy in ChunkStrategy.values) {
      state.chunkStrategy = strategy;
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(updates).dy, top);
    }

    final configure = find.text('Configure');
    await tester.ensureVisible(configure);
    await tester.tap(configure);
    await tester.pumpAndSettle();
    expect(find.byType(fluent.ContentDialog), findsOneWidget);
    await tester.tap(find.text('Reset chunking'));
    await tester.pumpAndSettle();
    expect(find.text('30'), findsOneWidget);
    expect(state.chunkStrategy, ChunkStrategy.fixed);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('Windows keeps brightness, material and accent independent', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    await tester.binding.setSurfaceSize(const Size(1200, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    const channel = MethodChannel('pocket_asr/appearance');
    final messenger = tester.binding.defaultBinaryMessenger;
    final calls = <Object?>[];
    messenger.setMockMethodCallHandler(channel, (call) async {
      expect(call.method, 'setWindowAppearance');
      calls.add(call.arguments);
      return (call.arguments as List).first == 'mica';
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    final database = AppDatabase.open()
      ..setSetting('locale', 'en')
      ..setSetting('theme_mode', 'dark')
      ..setSetting('windows_backdrop', 'mica')
      ..setSetting('windows_accent', 'purple');
    await tester.pumpWidget(
      PocketAsrApp(database: database, modelLibrary: emptyLibrary()),
    );
    await tester.pumpAndSettle();
    final shell = find.byType(HomeShell);
    final state = AppStateScope.of(tester.element(shell));
    fluent.FluentThemeData theme() =>
        fluent.FluentTheme.of(tester.element(shell));
    expect(calls.last, ['mica', true]);
    expect(theme().navigationPaneTheme.backgroundColor?.a, 0);
    expect(theme().accentColor, fluent.Colors.purple);
    state.themeMode = ThemeMode.light;
    await tester.pumpAndSettle();
    expect(calls.last, ['mica', false]);
    expect(theme().brightness, Brightness.light);
    state.windowsBackdrop = WindowsBackdrop.acrylic;
    await tester.pumpAndSettle();
    expect(calls.last, ['acrylic', false]);
    expect(database.getSetting('windows_backdrop'), 'acrylic');
    expect(theme().navigationPaneTheme.backgroundColor?.a, 1);
    final nativeCalls = calls.length;
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    final picker = find.byType(fluent.ComboBox<WindowsAccent>);
    await tester.tap(picker);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Yellow').hitTestable());
    await tester.pumpAndSettle();
    expect(database.getSetting('windows_accent'), 'yellow');
    expect(theme().accentColor.normal, fluent.Colors.yellow.normal);
    final luminance = theme().accentColor.dark.computeLuminance();
    expect(1.05 / (luminance + 0.05), greaterThanOrEqualTo(4.5));
    expect(calls, hasLength(nativeCalls));

    await tester.tap(picker);
    await tester.pumpAndSettle();
    await tester.tap(find.text('System').hitTestable());
    await tester.pumpAndSettle();
    expect(state.windowsAccent, WindowsAccent.system);
    expect(database.getSetting('windows_accent'), 'system');
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('pairing expiry invalidates and notifies an open view', (
    tester,
  ) async {
    final state = AppState();
    final server = state.remoteServer;
    var changes = 0;
    server.addListener(() => changes++);
    server.startPairing();
    expect(server.pairCode, isNotEmpty);
    await tester.pump(const Duration(minutes: 2));
    expect(server.pairCode, isEmpty);
    expect(changes, 2);
    server.startPairing();
    expect(server.pairCode, isNotEmpty);
    state.dispose();
  });

  testWidgets('Windows can reveal all phone jobs and open history actions', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    await tester.binding.setSurfaceSize(const Size(1200, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final database = AppDatabase.open()..setSetting('locale', 'en');
    await tester.pumpWidget(
      PocketAsrApp(database: database, modelLibrary: emptyLibrary()),
    );
    await tester.pumpAndSettle();
    final state = AppStateScope.of(tester.element(find.byType(HomeShell)));
    expect(
      find.ancestor(
        of: find.text('Live metrics'),
        matching: find.byType(SingleChildScrollView),
      ),
      findsNothing,
    );
    final device = state.remoteAuth.addDevice('Phone', 'test-token');
    for (var index = 1; index <= 4; index++) {
      state.remoteJobs.insert(
        RemoteJob(
          id: 'job-$index',
          deviceId: device.id,
          deviceName: device.name,
          title: 'Phone job $index',
          createdAt: DateTime(2026, 12, 3, 0, index),
        ),
      );
    }
    state.transcriptRepo.insert(title: 'Meeting notes', text: 'Transcript');
    await tester.pumpAndSettle();
    expect(find.text('Phone job 4'), findsNothing);
    final all = find.text('View all tasks');
    await tester.ensureVisible(all);
    await tester.tap(all);
    await tester.pumpAndSettle();
    expect(find.text('Phone job 4'), findsOneWidget);

    await tester.tap(find.text('History').hitTestable());
    await tester.pumpAndSettle();
    await tester.tap(
      find.text('Meeting notes'),
      buttons: kSecondaryMouseButton,
      kind: PointerDeviceKind.mouse,
    );
    await tester.pumpAndSettle();
    expect(find.byType(fluent.MenuFlyout), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Select multiple'));
    await tester.pumpAndSettle();
    expect(find.byType(fluent.Checkbox), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  for (final style in AndroidStyle.values) {
    testWidgets('${style.name} history search stays aligned while editing', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      tester.platformDispatcher.textScaleFactorTestValue = 1.4;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final database = AppDatabase.open()
        ..setSetting('android_style', style.name)
        ..setSetting('locale', 'en');
      await tester.pumpWidget(
        PocketAsrApp(database: database, modelLibrary: emptyLibrary()),
      );
      await tester.pumpAndSettle();
      final shell = tester.element(find.byType(HomeShell));
      AppStateScope.of(shell).transcriptRepo.insert(
        title: 'Meeting notes',
        text: 'Planning discussion',
        modelFamily: 'sensevoice',
      );
      final miuixStyle = style == AndroidStyle.miuix;
      await tester.tap(
        find.descendant(
          of: find.byType(AppNavigationBar),
          matching: find.text('History'),
        ),
      );
      await tester.pumpAndSettle();
      final search = find.byType(
        miuixStyle ? miuix.MiuixInputField : SearchBar,
      );
      final icon = find.descendant(
        of: search,
        matching: find.byIcon(Icons.search),
      );
      final field = find.descendant(
        of: search,
        matching: find.byType(EditableText),
      );
      final before = tester.getRect(search);
      expect(before.left, 16);
      expect(tester.getTopLeft(icon).dx - before.left, 16);
      expect(tester.getCenter(icon).dy, closeTo(tester.getCenter(field).dy, 1));

      tester.view.viewInsets = const FakeViewPadding(bottom: 320);
      await tester.enterText(field, 'no matching transcript');
      await tester.pumpAndSettle();
      expect(tester.getRect(search).size, before.size);
      expect(tester.takeException(), isNull);
      await tester.tap(
        find.descendant(of: search, matching: find.byIcon(Icons.clear)),
      );
      await tester.pumpAndSettle();
      expect(tester.widget<EditableText>(field).controller.text, isEmpty);
      tester.view.resetViewInsets();
      await tester.pumpAndSettle();
      expect(find.text('Meeting notes'), findsOneWidget);
      final card = find.ancestor(
        of: find.text('Meeting notes'),
        matching: find.byType(miuixStyle ? miuix.MiuixCard : Card),
      );
      expect(card, findsOneWidget);
      expect(
        find.descendant(of: card, matching: find.text('sensevoice')),
        findsOneWidget,
      );
      expect(
        tester.getTopLeft(find.text('Planning discussion')).dx,
        tester.getTopLeft(find.text('Meeting notes')).dx,
      );
      tester.view.viewPadding = const FakeViewPadding(bottom: 24);
      tester.view.padding = const FakeViewPadding(bottom: 24);
      await tester.pumpAndSettle();
      await tester.longPress(find.text('Meeting notes'));
      await tester.pumpAndSettle();
      expect(find.byType(AppNavigationBar), findsNothing);
      expect(find.text('1 selected'), findsOneWidget);
      final actions = tester.getRect(find.byType(MobileBottomBar));
      expect(actions.height, 88);
      expect(actions.bottom, 640);
      final copyAction = find.ancestor(
        of: find.text('Copy'),
        matching: find.byType(AppTooltip),
      );
      expect(tester.getRect(copyAction).bottom, 616);
      expect(tester.getTopRight(find.text('Deselect all')).dx, closeTo(304, 1));
      await tester.tap(find.text('Deselect all'));
      await tester.pumpAndSettle();
      expect(tester.getTopRight(find.text('Select all')).dx, closeTo(304, 1));
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(AppNavigationBar), findsOneWidget);
      await tester.tap(
        find.descendant(
          of: find.byType(AppNavigationBar),
          matching: find.text('Settings'),
        ),
      );
      await tester.pumpAndSettle();
      final prefix = find.text('GitHub mirror prefix');
      await tester.ensureVisible(prefix);
      await tester.pumpAndSettle();
      await tester.tap(prefix);
      await tester.pumpAndSettle();
      expect(find.text('https://ghfast.top/'), findsOneWidget);
      final add = find.text('Add computer');
      await tester.ensureVisible(add);
      await tester.pumpAndSettle();
      await tester.tap(add);
      await tester.pumpAndSettle();
      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      await tester.pumpAndSettle();
      expect(tester.getBottomLeft(find.text('Pair')).dy, lessThan(340));
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.byType(AppPanel), findsNothing);
    });
  }

  testWidgets('Miuix history preserves back navigation and shows recording', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    await tester.binding.setSurfaceSize(const Size(400, 840));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final database = AppDatabase.open()
      ..setSetting('locale', 'en')
      ..setSetting('android_style', 'miuix');
    await tester.pumpWidget(
      PocketAsrApp(database: database, modelLibrary: emptyLibrary()),
    );
    await tester.pumpAndSettle();
    final shell = tester.element(find.byType(HomeShell));
    AppStateScope.of(shell).transcriptRepo
        .insert(title: 'Meeting notes', text: 'Transcript');
    Finder tab(String label) => find.descendant(
      of: find.byType(AppNavigationBar),
      matching: find.text(label),
    );

    await tester.tap(tab('History'));
    await tester.pumpAndSettle();
    expect(find.byType(miuix.MiuixWindowIconDropdownMenu), findsOneWidget);
    final titleLeft = tester.getTopLeft(find.text('Meeting notes')).dx;
    await tester.longPress(find.text('Meeting notes'));
    await tester.pumpAndSettle();
    expect(find.byType(miuix.MiuixCheckbox), findsOneWidget);
    expect(find.byType(AppNavigationBar), findsNothing);
    expect(find.text('Export TXT'), findsOneWidget);
    expect(tester.getTopLeft(find.text('Meeting notes')).dx, titleLeft);
    expect(
      tester.getCenter(find.byType(miuix.MiuixCheckbox)).dx,
      greaterThan(320),
    );
    final route = ModalRoute.of(shell)!;
    expect(route.popDisposition, RoutePopDisposition.doNotPop);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(AppNavigationBar), findsOneWidget);
    await tester.tap(tab('Queue'));
    await tester.pumpAndSettle();
    expect(route.popDisposition, RoutePopDisposition.bubble);

    var stopped = false;
    tester
        .widget<TranscribePage>(
          find.byType(TranscribePage, skipOffstage: false),
        )
        .onRecordingChanged!(() => stopped = true);
    await tester.pumpAndSettle();
    expect(find.text('Recording'), findsOneWidget);
    await tester.tap(find.text('Stop and use recording'));
    await tester.pumpAndSettle();
    expect(stopped, isTrue);
    expect(find.text('Recording'), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
