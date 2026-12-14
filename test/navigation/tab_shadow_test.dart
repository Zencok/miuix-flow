import 'package:flutter/material.dart';
import 'package:miuix_flow/miuix_flow.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(MiuixGlassRendering.load);
  for (final shadow in [
    const MiuixGlassShadow(radius: 30, offsetX: -6),
    MiuixGlassShadows.extraHigh,
    null,
  ]) {
    testWidgets('scroll clip preserves tab bounds with shadow $shadow', (
      tester,
    ) async {
      int? selected;
      await tester.pumpWidget(
        MiuixTheme(
          data: MiuixThemeData.light(),
          child: MaterialApp(
            home: Scaffold(
              body: Center(
                child: SizedBox(
                  width: 150,
                  child: MiuixGlassScrollableTabRow(
                    tabs: const ['A', 'B', 'C'],
                    selectedIndex: 0,
                    shadow: shadow,
                    onSelect: (i) => selected = i,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      final scroll = find.byType(SingleChildScrollView);
      final rect = tester.getRect(scroll);
      expect(rect.size, const Size(150, 40));
      expect(tester.getCenter(find.text('A')).dx, rect.left + 38);
      final clip = tester.widget<ClipRect>(
        find.ancestor(of: scroll, matching: find.byType(ClipRect)).first,
      );
      final high = shadow == MiuixGlassShadows.extraHigh;
      final pad = high
          ? 32.0
          : shadow == null
          ? 0.0
          : 12.0;
      final vertical = high ? 166 / 3 : 20.0;
      expect(
        clip.clipper!.getClip(rect.size),
        Rect.fromLTRB(-pad, -vertical, 150 + pad, 40 + vertical),
      );
      expect(
        tester.widget<SingleChildScrollView>(scroll).clipBehavior,
        Clip.none,
      );
      await tester.drag(scroll, const Offset(-200, 0));
      await tester.pumpAndSettle();
      expect(tester.getCenter(find.text('C')).dx, rect.right - 38);
      await tester.tap(find.text('C'));
      expect(selected, 2);
    });
  }
}
