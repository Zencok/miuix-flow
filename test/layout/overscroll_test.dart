import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:miuix_flow/miuix_flow.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late ScrollController scroll;
  late List<double> offsets;
  setUp(() {
    scroll = ScrollController();
    addTearDown(scroll.dispose);
    offsets = [];
  });
  Widget scene({
    Axis axis = Axis.vertical,
    bool reverse = false,
    bool enabled = true,
    bool clip = true,
    Widget? child,
  }) => Directionality(
    textDirection: TextDirection.ltr,
    child: Center(
      child: SizedBox.square(
        dimension: 240,
        child: MiuixOverscroll(
          axis: axis,
          enabled: enabled,
          clipToBounds: clip,
          onOffsetChanged: offsets.add,
          child:
              child ??
              ListView.builder(
                controller: scroll,
                scrollDirection: axis,
                reverse: reverse,
                itemExtent: 60,
                itemCount: 30,
                itemBuilder: (_, i) => Text('row $i'),
              ),
        ),
      ),
    ),
  );
  testWidgets('reverse input consumes the pull before moving content', (
    tester,
  ) async {
    await tester.pumpWidget(scene());
    final finger = await tester.startGesture(
      tester.getCenter(find.byType(ListView)),
    );
    await finger.moveBy(const Offset(0, 30));
    await tester.pump();
    await finger.moveBy(const Offset(0, 100));
    await tester.pump();
    final pulled = offsets.last;
    expect(pulled, closeTo(obtainDampingDistance(130 / 600, 600), .5));
    expect(scroll.offset, 0);
    await finger.moveBy(const Offset(0, -30));
    await tester.pump();
    expect(offsets.last, inExclusiveRange(0, pulled));
    expect(scroll.offset, 0);
    await finger.moveBy(const Offset(0, -150));
    await tester.pump();
    expect(offsets.last, 0);
    expect(scroll.offset, closeTo(50, .5));
    await finger.up();
    await tester.pumpAndSettle();
  });

  for (final reverse in [false, true]) {
    testWidgets('horizontal leading edge settles reverse=$reverse', (
      tester,
    ) async {
      await tester.pumpWidget(scene(axis: Axis.horizontal, reverse: reverse));
      final list = find.byType(ListView);
      final before = tester.getTopLeft(list);
      final sign = reverse ? -1.0 : 1.0;
      await tester.drag(list, Offset(sign * 140, 0));
      await tester.pump();
      expect((tester.getTopLeft(list).dx - before.dx) * sign, greaterThan(10));
      expect(tester.getTopLeft(list).dy, before.dy);
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(list), before);
      expect(offsets.last, 0);
    });
  }

  testWidgets('wheel skips stretch and a detached ticker cannot publish', (
    tester,
  ) async {
    await tester.pumpWidget(scene());
    final list = find.byType(ListView);
    await tester.sendEventToBinding(
      PointerScrollEvent(
        position: tester.getCenter(list),
        scrollDelta: const Offset(0, -80),
      ),
    );
    await tester.pumpAndSettle();
    expect(offsets, isEmpty);
    await tester.drag(list, const Offset(0, 150));
    await tester.pump();
    expect(offsets.last, greaterThan(0));
    await tester.pumpWidget(const SizedBox());
    final count = offsets.length;
    await tester.pumpAndSettle();
    expect(offsets.length, count);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'fling into trailing edge rebounds, disabling preserves list position',
    (tester) async {
      await tester.pumpWidget(scene());
      scroll.jumpTo(scroll.position.maxScrollExtent - 220);
      await tester.pump();
      await tester.fling(find.byType(ListView), const Offset(0, -120), 1800);
      for (var i = 0; i < 14; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(offsets.any((v) => v < 0), isTrue);
      await tester.pumpWidget(scene(enabled: false));
      expect(offsets.last, 0);
      await tester.pumpAndSettle();
      expect(scroll.offset, scroll.position.maxScrollExtent);
      expect(
        tester.getTopLeft(find.byType(ListView)),
        tester.getTopLeft(find.byType(MiuixOverscroll)),
      );
    },
  );

  testWidgets('nested list drag does not move the outer viewport', (
    tester,
  ) async {
    await tester.pumpWidget(
      scene(
        child: ListView(
          children: [
            SizedBox(
              height: 160,
              child: ListView.builder(
                itemCount: 20,
                itemExtent: 60,
                itemBuilder: (_, i) => Text('nested $i'),
              ),
            ),
          ],
        ),
      ),
    );
    await tester.drag(find.byType(ListView).last, const Offset(0, 100));
    await tester.pumpAndSettle();
    expect(offsets, isEmpty);
  });
  testWidgets(
    'clipToBounds controls the painted overflow without replacing the subtree',
    (tester) async {
      final boundary = GlobalKey();
      final content = GlobalKey();
      Future<int> sample(bool clip) async {
        await tester.pumpWidget(
          Directionality(
            textDirection: TextDirection.ltr,
            child: Center(
              child: RepaintBoundary(
                key: boundary,
                child: ColoredBox(
                  color: const Color(0xff000000),
                  child: SizedBox.square(
                    dimension: 100,
                    child: Center(
                      child: SizedBox.square(
                        dimension: 60,
                        child: MiuixOverscroll(
                          clipToBounds: clip,
                          child: OverflowBox(
                            maxWidth: 100,
                            maxHeight: 100,
                            child: ColoredBox(
                              key: content,
                              color: const Color(0xffffffff),
                              child: const SizedBox.expand(),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        return (await tester.runAsync(() async {
          final box =
              boundary.currentContext!.findRenderObject()!
                  as RenderRepaintBoundary;
          final image = await box.toImage();
          try {
            final bytes = (await image.toByteData(
              format: ui.ImageByteFormat.rawRgba,
            ))!;
            expect(bytes.getUint8((50 * 100 + 50) * 4), 255);
            return bytes.getUint8((50 * 100 + 8) * 4);
          } finally {
            image.dispose();
          }
        }))!;
      }

      expect(await sample(true), 0);
      final element = content.currentContext;
      expect(await sample(false), 255);
      expect(content.currentContext, same(element));
    },
  );

  testWidgets(
    'a new drag takes over a moving spring and cancellation settles',
    (tester) async {
      await tester.pumpWidget(scene());
      final list = find.byType(ListView);
      await tester.drag(list, const Offset(0, 150));
      await tester.pump();
      for (var i = 0; i < 4; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      final start = offsets.last;
      expect(start, greaterThan(40));
      final finger = await tester.startGesture(tester.getCenter(list));
      await finger.moveBy(const Offset(0, -30));
      await tester.pump();
      expect(offsets.last, inExclusiveRange(0, start));
      expect(scroll.offset, 0);
      await finger.cancel();
      await tester.pumpAndSettle();
      expect(offsets.last, 0);
    },
  );
  testWidgets(
    'explicit clamping releases the trailing stretch during an inward fling',
    (tester) async {
      await tester.pumpWidget(
        scene(
          child: ListView.builder(
            controller: scroll,
            physics: const ClampingScrollPhysics(),
            itemCount: 120,
            itemExtent: 60,
            itemBuilder: (_, i) => Text('item $i'),
          ),
        ),
      );
      scroll.jumpTo(scroll.position.maxScrollExtent);
      await tester.pump();
      final finger = await tester.startGesture(const Offset(400, 360));
      await finger.moveBy(const Offset(0, -40));
      await tester.pump();
      await finger.moveBy(const Offset(0, -160));
      await tester.pump();
      await finger.moveBy(
        const Offset(0, 50),
        timeStamp: const Duration(milliseconds: 100),
      );
      await finger.moveBy(
        const Offset(0, 25),
        timeStamp: const Duration(milliseconds: 110),
      );
      await finger.moveBy(
        const Offset(0, 25),
        timeStamp: const Duration(milliseconds: 120),
      );
      final stretched = offsets.last;
      expect(stretched, lessThan(-40));
      await finger.up(timeStamp: const Duration(milliseconds: 121));
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(scroll.offset, lessThan(scroll.position.maxScrollExtent));
      expect(offsets.last, greaterThan(stretched));
      await tester.pumpAndSettle();
      expect(offsets.last, 0);
    },
  );

  testWidgets('nested list keeps inherited bouncing physics', (tester) async {
    final nested = ScrollController();
    addTearDown(nested.dispose);
    await tester.pumpWidget(
      ScrollConfiguration(
        behavior: const ScrollBehavior().copyWith(
          physics: const BouncingScrollPhysics(),
        ),
        child: scene(
          child: ListView(
            children: [
              SizedBox(
                height: 160,
                child: ListView.builder(
                  controller: nested,
                  itemCount: 20,
                  itemExtent: 60,
                  itemBuilder: (_, i) => Text('nested $i'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    final finger = await tester.startGesture(
      tester.getCenter(find.byType(ListView).last),
    );
    await finger.moveBy(const Offset(0, 60));
    await finger.moveBy(const Offset(0, 40));
    await tester.pump();
    expect(nested.offset, lessThan(0));
    expect(offsets, isEmpty);
    await finger.up();
    await tester.pumpAndSettle();
  });
}
