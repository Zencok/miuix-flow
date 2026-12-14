import 'package:flutter/material.dart';
import 'package:miuix_flow/miuix_flow.dart';
import 'package:flutter_test/flutter_test.dart';

Widget host(Widget child) => MiuixSystemTheme(
  child: MaterialApp(
    home: Scaffold(body: Center(child: child)),
  ),
);

void main() {
  testWidgets(
    'floating action scales on press and restores after cancellation',
    (tester) async {
      var taps = 0;
      await tester.pumpWidget(
        host(
          MiuixGlassFloatingActionButton(
            onPressed: () => taps++,
            child: const Icon(Icons.add),
          ),
        ),
      );
      final button = find.byType(MiuixGlassFloatingActionButton);
      final panel = tester.widget<MiuixGlassPanel>(
        find.byType(MiuixGlassPanel),
      );
      final colors = MiuixTheme.of(tester.element(button)).colors;
      expect(panel.fill, colors.primary);
      expect(
        panel.material!.third!.color,
        colors.primary.withValues(alpha: .92),
      );
      expect(
        IconTheme.of(tester.element(find.byIcon(Icons.add))).color,
        colors.onPrimary,
      );
      expect(tester.getSize(button), const Size.square(56));
      double scale() => tester
          .widget<Transform>(
            find.descendant(of: button, matching: find.byType(Transform)).first,
          )
          .transform
          .storage[0];
      final gesture = await tester.startGesture(tester.getCenter(button));
      await tester.pump(const Duration(milliseconds: 150));
      await tester.pumpAndSettle();
      expect(scale(), closeTo(.9, .001));
      await gesture.cancel();
      await tester.pumpAndSettle();
      expect(scale(), closeTo(1, .001));
      expect(taps, 0);
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(taps, 1);
    },
  );
  testWidgets(
    'toolbar intercepts empty space but preserves actions and outside padding',
    (tester) async {
      var outer = 0, inner = 0;
      await tester.pumpWidget(
        host(
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => outer++,
            child: MiuixGlassFloatingToolbar(
              surfaceAlpha: 2,
              child: SizedBox(
                width: 120,
                height: 48,
                child: Center(
                  child: GestureDetector(
                    onTap: () => inner++,
                    child: const Icon(Icons.add),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      final toolbar = find.byType(MiuixGlassFloatingToolbar);
      expect(tester.getSize(toolbar), const Size(144, 64));
      expect(
        tester.widget<MiuixGlassPanel>(find.byType(MiuixGlassPanel)).alpha,
        1,
      );
      await tester.tap(toolbar);
      expect(inner, 1);
      await tester.tapAt(tester.getCenter(toolbar) + const Offset(40, 0));
      expect(outer, 0);
      await tester.tapAt(tester.getCenter(toolbar) + const Offset(65, 0));
      expect(outer, 1);
    },
  );
}
