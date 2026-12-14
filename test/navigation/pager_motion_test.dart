import 'package:flutter/widgets.dart';
import 'package:miuix_flow/navigation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'release threshold is strict, respects fractions and clamps endpoints',
    () {
      const physics = MiuixPagerPhysics();
      double target(double fraction, double velocity) {
        final metrics = PageMetrics(
          minScrollExtent: 0,
          maxScrollExtent: 600,
          pixels: 300 * fraction,
          viewportDimension: 400,
          viewportFraction: .75,
          axisDirection: AxisDirection.right,
          devicePixelRatio: 2,
        );
        return physics.createBallisticSimulation(metrics, velocity)?.x(3) ??
            metrics.pixels;
      }

      expect(target(.2, 400), 0);
      expect(target(.2, 401), 300);
      expect(target(1.8, -400), 600);
      expect(target(1.8, -401), 300);
      expect(target(1.5, 0), 600);
      expect(target(2, 800), 600);
      expect(target(0, -800), 0);
    },
  );

  for (final rtl in [false, true]) {
    testWidgets('horizontal drag interrupts a vertical fling rtl=$rtl', (
      tester,
    ) async {
      final page = PageController(initialPage: 1);
      final list = ScrollController();
      addTearDown(page.dispose);
      addTearDown(list.dispose);
      var drags = 0;
      await tester.pumpWidget(
        Directionality(
          textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
          child: MiuixPager(
            controller: page,
            itemCount: 3,
            onTriggered: () => drags++,
            itemBuilder: (_, i) => i == 1
                ? ListView.builder(
                    controller: list,
                    itemCount: 100,
                    itemBuilder: (_, i) => const SizedBox(height: 80),
                  )
                : const SizedBox.expand(),
          ),
        ),
      );
      await tester.fling(find.byType(ListView), const Offset(0, -260), 1800);
      await tester.pump(const Duration(milliseconds: 30));
      expect(list.position.isScrollingNotifier.value, isTrue);
      expect(drags, 0);
      final gesture = await tester.startGesture(const Offset(500, 300));
      await gesture.moveBy(const Offset(-35, 2));
      await tester.pump();
      final held = list.offset;
      await gesture.moveBy(const Offset(-440, 4));
      await tester.pump(const Duration(milliseconds: 50));
      expect(list.offset, closeTo(held, .1));
      await gesture.up();
      await tester.pumpAndSettle();
      expect(page.page, rtl ? 0 : 2);
      expect(drags, 1);
    });
  }

  testWidgets('a new drag cancels a spring without stale completion', (
    tester,
  ) async {
    final page = PageController();
    addTearDown(page.dispose);
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: MiuixPager(
          controller: page,
          itemCount: 3,
          itemBuilder: (_, i) => const SizedBox.expand(),
        ),
      ),
    );
    final motion = page.springAnimateToPage(2);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 90));
    expect(page.page, inExclusiveRange(.7, 1.3));
    await tester.drag(find.byType(PageView), const Offset(600, 0));
    await tester.pumpAndSettle();
    await motion;
    expect(page.page, 0);
    await page.springAnimateToPage(99);
    expect(page.page, 0);
  });

  testWidgets(
    'mode changes keep the nested horizontal scrollable and its offset',
    (tester) async {
      final page = PageController();
      final child = ScrollController();
      addTearDown(page.dispose);
      addTearDown(child.dispose);
      var triggered = 0;
      Future<void> show(MiuixPagerInterceptionMode mode) => tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: MiuixPager(
            interceptionMode: mode,
            controller: page,
            itemCount: 3,
            onTriggered: () => triggered++,
            itemBuilder: (_, i) => i == 0
                ? ListView.builder(
                    controller: child,
                    scrollDirection: Axis.horizontal,
                    itemCount: 40,
                    itemBuilder: (_, i) => const SizedBox(width: 90),
                  )
                : const SizedBox.expand(),
          ),
        ),
      );
      await show(MiuixPagerInterceptionMode.crossAxis);
      await tester.drag(find.byType(ListView), const Offset(-300, 0));
      await tester.pumpAndSettle();
      expect(child.offset, greaterThan(100));
      expect(page.page, 0);
      expect(triggered, 0);
      final state = tester.element(find.byType(ListView));
      final offset = child.offset;
      await show(MiuixPagerInterceptionMode.native);
      await tester.pumpAndSettle();
      expect(tester.element(find.byType(ListView)), same(state));
      expect(child.offset, offset);
      await show(MiuixPagerInterceptionMode.crossAxis);
      expect(tester.element(find.byType(ListView)), same(state));
      expect(child.offset, offset);
    },
  );

  testWidgets(
    'slow short drag stays on the current page but a quick flick advances',
    (tester) async {
      final page = PageController(viewportFraction: .75);
      addTearDown(page.dispose);
      var triggered = 0;
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: MiuixPager(
            controller: page,
            itemCount: 3,
            onTriggered: () => triggered++,
            itemBuilder: (_, i) => const SizedBox.expand(),
          ),
        ),
      );
      await tester.fling(find.byType(PageView), const Offset(-110, 0), 250);
      await tester.pumpAndSettle();
      expect(page.page, 0);
      await tester.fling(find.byType(PageView), const Offset(-110, 0), 750);
      await tester.pumpAndSettle();
      expect(page.page, 1);
      expect(triggered, 2);
    },
  );

  testWidgets('native mode delegates touch physics and skips interception', (
    tester,
  ) async {
    var count = 0;
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: MiuixPager(
          interceptionMode: MiuixPagerInterceptionMode.native,
          onTriggered: () => count++,
          itemCount: 2,
          itemBuilder: (_, i) => Text('page $i'),
        ),
      ),
    );
    await tester.drag(find.byType(PageView), const Offset(-550, 0));
    await tester.pumpAndSettle();
    expect(find.text('page 1'), findsOneWidget);
    expect(count, 0);
  });
}
