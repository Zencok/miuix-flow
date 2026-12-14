import 'package:flutter/widgets.dart';
import 'package:miuix_flow/miuix_flow.dart';

import 'package:flutter_test/flutter_test.dart';

void main() {
  late MiuixGlassNavigationRailController controller;
  late List<int> picks;
  setUp(() {
    controller = MiuixGlassNavigationRailController();
    picks = [];
    addTearDown(controller.dispose);
  });
  Widget scene({bool rtl = false, int extra = 1, int selected = 0}) =>
      MiuixSystemTheme(
        child: WidgetsApp(
          color: const Color(0xFFFFFFFF),
          pageRouteBuilder: <T>(settings, builder) => PageRouteBuilder<T>(
            settings: settings,
            pageBuilder: (context, _, _) => builder(context),
          ),
          home: DefaultTextStyle(
            style: const TextStyle(fontSize: 16),
            child: Directionality(
              textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
              child: MiuixGlassNavigationRail(
                controller: controller,
                items: const [
                  MiuixGlassNavigationItem(
                    icon: SizedBox.square(dimension: 24),
                    label: 'Home',
                  ),
                  MiuixGlassNavigationItem(
                    icon: SizedBox.square(dimension: 24),
                    label: 'Liked',
                    badge: Text('9'),
                  ),
                ],
                secondaryItems: List.generate(
                  extra,
                  (i) => MiuixGlassNavigationItem(
                    icon: const SizedBox.square(dimension: 24),
                    label: 'List $i',
                  ),
                ),
                selectedIndex: selected,
                onSelect: picks.add,
              ),
            ),
          ),
        ),
      );
  for (final rtl in [false, true]) {
    testWidgets('indicator edges travel separately and settle rtl=$rtl', (
      tester,
    ) async {
      controller.expanded = false;
      await tester.pumpWidget(scene(rtl: rtl));
      await tester.pumpAndSettle();
      final indicator = find.byKey(const ValueKey('miuix-rail-indicator'));
      final start = tester.getRect(indicator);
      await tester.pumpWidget(scene(rtl: rtl, selected: 1));
      expect(tester.getRect(indicator), start);
      await tester.pump(const Duration(milliseconds: 90));
      final mid = tester.getRect(indicator);
      await tester.pumpAndSettle();
      final end = tester.getRect(indicator);
      expect(
        (mid.center.dx - start.center.dx) / (end.center.dx - start.center.dx),
        inExclusiveRange(0, 1),
      );
      final lead = rtl
          ? (mid.left - start.left) / (end.left - start.left)
          : (mid.right - start.right) / (end.right - start.right);
      final trail = rtl
          ? (mid.right - start.right) / (end.right - start.right)
          : (mid.left - start.left) / (end.left - start.left);
      expect(lead, greaterThan(trail));
    });
  }
  testWidgets('narrow capsule stays within its viewport', (tester) async {
    await tester.binding.setSurfaceSize(const Size(192, 360));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    controller.expanded = false;
    await tester.pumpWidget(scene());
    await tester.pumpAndSettle();
    expect(controller.collapsedWidth, lessThanOrEqualTo(192));
    expect(tester.getRect(find.text('Liked')).right, lessThanOrEqualTo(192));
    expect(tester.takeException(), isNull);
  });
  testWidgets(
    'toggle morphs column to centred capsule and restores secondary rows',
    (tester) async {
      await tester.pumpWidget(scene());
      await tester.tap(find.text('List 0'));
      expect(picks, [2]);
      await tester.pumpWidget(scene(selected: 2));
      await tester.tap(find.bySemanticsLabel('Collapse navigation rail'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(controller.progress, inExclusiveRange(0, 1));
      await tester.pumpAndSettle();
      expect(controller.progress, 0);
      expect(find.text('List 0'), findsNothing);
      expect(
        tester.getCenter(find.text('Home')).dy,
        tester.getCenter(find.text('Liked')).dy,
      );
      expect(
        controller.collapsedStart * 2 + controller.collapsedWidth,
        closeTo(800, .01),
      );
      await tester.tap(find.bySemanticsLabel('Expand navigation rail'));
      await tester.pumpAndSettle();
      expect(find.text('List 0'), findsOneWidget);
    },
  );
  for (final rtl in [true, false]) {
    testWidgets('held collapse drag commits on release rtl=$rtl', (
      tester,
    ) async {
      await tester.pumpWidget(scene(rtl: rtl));
      controller.expanded = false;
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 130));
      final gesture = await tester.startGesture(
        tester.getCenter(find.text('Home')),
      );
      await tester.pumpAndSettle();
      expect(find.text('9'), findsOneWidget);
      await gesture.moveBy(
        tester.getCenter(find.text('Liked')) -
            tester.getCenter(find.text('Home')),
      );
      expect(picks, isEmpty);
      await gesture.up();
      expect(picks, [1]);
      final cancel = await tester.startGesture(
        tester.getCenter(find.text('Liked')),
      );
      controller.expanded = true;
      await tester.pump();
      await cancel.cancel();
      await tester.pumpAndSettle();
      expect(picks, [1]);
    });
  }
  testWidgets('expanded scroll and horizontal drag cancel presses', (
    tester,
  ) async {
    await tester.pumpWidget(scene(extra: 18));
    await tester.drag(find.text('Liked'), const Offset(85, 0));
    await tester.drag(find.text('Liked'), const Offset(0, -650));
    await tester.pumpAndSettle();
    expect(picks, isEmpty);
    await tester.tap(find.text('List 17'));
    expect(picks, [19]);
  });
}
