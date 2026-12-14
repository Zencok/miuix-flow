import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:miuix_flow/layout.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final vertical in [true, false]) {
    testWidgets('mouse track click and scrub vertical=$vertical', (
      tester,
    ) async {
      final controller = ScrollController();
      addTearDown(controller.dispose);
      final adapter = MiuixScrollBarAdapter(controller);
      const colors = MiuixScrollBarColors(thumbColor: Color(0xffffffff));
      final key = GlobalKey();
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.rtl,
          child: Center(
            child: SizedBox.square(
              key: key,
              dimension: 200,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ListView(
                    controller: controller,
                    scrollDirection: vertical ? Axis.vertical : Axis.horizontal,
                    itemExtent: 100,
                    children: List.filled(8, const SizedBox()),
                  ),
                  if (vertical)
                    MiuixVerticalScrollBar(adapter: adapter, colors: colors)
                  else
                    MiuixHorizontalScrollBar(adapter: adapter, colors: colors),
                ],
              ),
            ),
          ),
        ),
      );
      final origin = tester.getTopLeft(find.byKey(key));
      final target =
          origin + (vertical ? const Offset(4, 125) : const Offset(75, 196));
      await tester.tapAt(target);
      expect(controller.offset, 0);
      final mouse = await tester.createGesture(
        kind: ui.PointerDeviceKind.mouse,
      );
      await mouse.addPointer(location: origin + const Offset(100, 100));
      await mouse.moveTo(target);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 160));
      await mouse.down(target);
      await tester.pump();
      expect(controller.offset, closeTo(400, .01));
      await mouse.moveBy(vertical ? const Offset(0, 25) : const Offset(-25, 0));
      await tester.pump();
      expect(controller.offset, closeTo(500, .01));
      await mouse.up();
      final inside =
          origin + (vertical ? const Offset(4, 130) : const Offset(70, 196));
      await mouse.moveTo(inside);
      await mouse.down(inside);
      await mouse.up();
      expect(controller.offset, closeTo(500, .01));
      final edge =
          origin + (vertical ? const Offset(4, 199) : const Offset(1, 196));
      await mouse.moveTo(edge);
      await mouse.down(edge);
      await mouse.up();
      expect(controller.offset, closeTo(600, .01));
      await mouse.removePointer();
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets(
      'scroll thumb paints proportional length and moves on every jump vertical=$vertical',
      (tester) async {
        final controller = ScrollController();
        addTearDown(controller.dispose);
        final adapter = MiuixScrollBarAdapter(controller);
        final key = GlobalKey();
        const colors = MiuixScrollBarColors(thumbColor: Color(0xffffffff));
        Widget host(
          int count, {
          bool reverse = false,
          bool rtl = false,
          bool fade = true,
          bool interactive = true,
        }) => Directionality(
          textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
          child: Center(
            child: SizedBox.square(
              dimension: 200,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ListView(
                    controller: controller,
                    scrollDirection: vertical ? Axis.vertical : Axis.horizontal,
                    itemExtent: 100,
                    children: List.filled(count, const SizedBox()),
                  ),
                  RepaintBoundary(
                    key: key,
                    child: vertical
                        ? MiuixVerticalScrollBar(
                            adapter: adapter,
                            reverseLayout: reverse,
                            isFadeEnabled: fade,
                            interactive: interactive,
                            colors: colors,
                            thumbWidth: 4,
                            endPadding: 2,
                          )
                        : MiuixHorizontalScrollBar(
                            adapter: adapter,
                            reverseLayout: reverse,
                            isFadeEnabled: fade,
                            interactive: interactive,
                            colors: colors,
                            thumbWidth: 4,
                            endPadding: 2,
                          ),
                  ),
                ],
              ),
            ),
          ),
        );
        Future<List<int>> pixels({bool left = false}) async {
          final boundary =
              key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
          return (await tester.runAsync(() async {
            final image = await boundary.toImage();
            final data = (await image.toByteData(
              format: ui.ImageByteFormat.rawRgba,
            ))!;
            image.dispose();
            return [
              for (var i = 0; i < 200; i++)
                if (data.getUint8(
                      (vertical ? i * 200 + (left ? 3 : 196) : 196 * 200 + i) *
                              4 +
                          3,
                    ) >
                    127)
                  i,
            ];
          }))!;
        }

        await tester.pumpWidget(host(8, fade: false, interactive: false));
        await tester.pumpAndSettle();
        expect(await pixels(), List.generate(50, (i) => i));
        final edgeOrigin = tester.getTopLeft(find.byKey(key));
        await tester.dragFrom(
          edgeOrigin +
              (vertical ? const Offset(196, 40) : const Offset(40, 196)),
          vertical ? const Offset(0, -60) : const Offset(-60, 0),
        );
        await tester.pumpAndSettle();
        expect(controller.offset, greaterThan(0));
        await tester.pump(const Duration(seconds: 2));
        expect((await pixels()).length, 50);
        await tester.pumpWidget(host(8, interactive: false));
        await tester.pump(const Duration(milliseconds: 1000));
        await tester.pump(const Duration(milliseconds: 250));
        await tester.pumpWidget(host(8, fade: false));
        await tester.pump(const Duration(seconds: 2));
        expect((await pixels()).length, 50);
        await tester.pumpWidget(host(8));
        await tester.pump(const Duration(milliseconds: 1000));
        await tester.pump(const Duration(milliseconds: 500));
        expect(await pixels(), isEmpty);
        final axis = vertical ? const Offset(0, 1) : const Offset(1, 0);
        final touch =
            edgeOrigin +
            (vertical ? const Offset(196, 0) : const Offset(0, 196));
        final before = controller.offset;
        await tester.dragFrom(touch + axis * (before / 4 + 25), axis * -50);
        await tester.pumpAndSettle();
        expect(controller.offset, greaterThan(before));
        controller.jumpTo(100);
        await tester.pumpWidget(host(8, fade: false));
        final drag = await tester.startGesture(touch + axis * 50);
        await drag.moveBy(axis * 30);
        await tester.pump();
        final frozen = controller.offset;
        expect(frozen, greaterThan(100));
        await tester.pumpWidget(host(8, interactive: false));
        await drag.moveBy(axis * 30);
        await drag.up();
        expect(controller.offset, frozen);
        await tester.pumpWidget(host(8));
        controller.jumpTo(200);
        await tester.pump();

        expect(await pixels(), List.generate(50, (i) => 50 + i));
        controller.jumpTo(400);
        await tester.pump();
        expect(await pixels(), List.generate(50, (i) => 100 + i));
        controller.jumpTo(600);
        await tester.pumpWidget(host(4));
        controller.jumpTo(200);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 60));
        final middle = await pixels();
        expect(middle.length, inExclusiveRange(50, 100));
        expect(middle.last, 199);
        await tester.pumpWidget(host(5));
        controller.jumpTo(300);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 160));
        expect(await pixels(), List.generate(80, (i) => 120 + i));
        await tester.pumpWidget(host(5, reverse: true));
        expect(await pixels(), List.generate(80, (i) => i));
        await tester.pump(const Duration(milliseconds: 1000));
        await tester.pump(const Duration(milliseconds: 500));
        expect(await pixels(), isEmpty);
        await tester.pumpWidget(host(5, rtl: true));
        controller.jumpTo(50);
        await tester.pump();
        expect(
          await pixels(left: vertical),
          List.generate(80, (i) => (vertical ? 20 : 100) + i),
        );
        if (vertical) expect(await pixels(), isEmpty);
        final origin = tester.getTopLeft(find.byKey(key));
        await tester.dragFrom(
          origin + (vertical ? const Offset(4, 90) : const Offset(110, 196)),
          vertical ? const Offset(0, 40) : const Offset(-40, 0),
        );
        await tester.pump();
        expect(controller.offset, closeTo(150, .01));
        await tester.pumpWidget(host(5, rtl: true, reverse: true));
        controller.jumpTo(50);
        await tester.pump();
        expect(
          await pixels(left: vertical),
          List.generate(80, (i) => (vertical ? 100 : 20) + i),
        );
        await tester.dragFrom(
          origin + (vertical ? const Offset(4, 110) : const Offset(90, 196)),
          vertical ? const Offset(0, -40) : const Offset(40, 0),
        );
        await tester.pump();
        expect(controller.offset, closeTo(150, .01));
        await tester.dragFrom(
          origin + const Offset(100, 100),
          vertical ? const Offset(0, -70) : const Offset(70, 0),
        );
        await tester.pump();
        expect(controller.offset, greaterThan(150));
        await tester.pumpWidget(const SizedBox());
      },
    );
  }
}
