import 'package:fluent_ui/fluent_ui.dart' as fluent;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pocket_asr/app/desktop_shell.dart';

void main() {
  testWidgets(
    'Windows content column is centered and capped at its max width',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(1600, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      var bodyWidth = 0.0;
      final bodyKey = GlobalKey();
      await tester.pumpWidget(
        fluent.FluentApp(
          home: DesktopShell(
            index: 0,
            onSelected: (_) {},
            destinations: const [
              ShellDestination(
                icon: Icons.mic_none,
                selectedIcon: Icons.mic,
                label: 'Wide page',
                contentMaxWidth: 1200,
                page: SizedBox.shrink(),
              ),
            ],
            body: LayoutBuilder(
              builder: (context, constraints) {
                bodyWidth = constraints.maxWidth;
                return SizedBox.expand(key: bodyKey);
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final rect = tester.getRect(find.byKey(bodyKey));
      expect(bodyWidth, 1200);
      expect(rect.width, 1200);
      expect(rect.left, greaterThan(184));
      expect(rect.right, lessThan(1600));

      await tester.binding.setSurfaceSize(const Size(1000, 900));
      await tester.pumpAndSettle();
      expect(bodyWidth, lessThan(1200));
      expect(bodyWidth, greaterThan(0));
      expect(tester.takeException(), isNull);
    },
  );
}
