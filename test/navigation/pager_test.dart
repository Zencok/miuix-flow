import 'dart:ui' show SemanticsAction;

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:miuix_flow/navigation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final direction in TextDirection.values) {
    for (final reverse in [false, true]) {
      testWidgets('accessible page actions $direction reverse=$reverse', (
        tester,
      ) async {
        final controller = PageController(initialPage: 1);
        addTearDown(controller.dispose);
        final changed = <int>[];
        await tester.pumpWidget(
          Directionality(
            textDirection: direction,
            child: MiuixPager(
              controller: controller,
              reverse: reverse,
              onPageChanged: changed.add,
              itemCount: 3,
              itemBuilder: (_, index) => Text('page $index'),
            ),
          ),
        );
        const left = SemanticsAction.scrollRight;
        const right = SemanticsAction.scrollLeft;
        final leftPage = (direction == TextDirection.rtl) != reverse ? 2 : 0;

        Future<void> page(SemanticsAction action, int target) async {
          tester.semantics.performAction(
            find.semantics.byAction(action),
            action,
          );
          await tester.pumpAndSettle();
          expect(controller.page, target);
        }

        await page(left, leftPage);
        expect(
          find.semantics
              .scrollable()
              .evaluate()
              .single
              .getSemanticsData()
              .hasAction(left),
          isFalse,
        );
        await page(right, 1);
        await page(right, 2 - leftPage);
        expect(
          find.semantics
              .scrollable()
              .evaluate()
              .single
              .getSemanticsData()
              .hasAction(right),
          isFalse,
        );
        expect(changed, [leftPage, 1, 2 - leftPage]);
      });
    }
  }

  testWidgets('wheel replacement releases nested vertical scrolling', (
    tester,
  ) async {
    final first = PageController(initialPage: 1);
    final second = PageController(initialPage: 1);
    final list = ScrollController();
    addTearDown(first.dispose);
    addTearDown(second.dispose);
    addTearDown(list.dispose);
    Future<void> show(PageController controller) => tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: MiuixPager(
          controller: controller,
          itemCount: 3,
          itemBuilder: (_, index) => index == 1
              ? ListView.builder(
                  controller: list,
                  itemCount: 40,
                  itemBuilder: (_, index) => const SizedBox(height: 60),
                )
              : const SizedBox.expand(),
        ),
      ),
    );
    Future<void> wheel(Offset delta) => tester.sendEventToBinding(
      PointerScrollEvent(
        position: tester.getCenter(find.byType(PageView)),
        scrollDelta: delta,
      ),
    );
    await show(first);
    await wheel(const Offset(20, 0));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));
    expect(first.position.isScrollingNotifier.value, isTrue);
    await show(second);
    expect(first.hasClients, isFalse);
    await wheel(const Offset(0, 10));
    await tester.pumpAndSettle();
    expect(list.offset, greaterThan(0));
    expect(second.page, 1);
    await wheel(const Offset(30, 0));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 120));
    expect(second.page, inExclusiveRange(1.5, 2));
    await wheel(const Offset(1, 0));
    await tester.pumpAndSettle();
    expect(second.page, 2);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await wheel(const Offset(0, -30));
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    await tester.pumpAndSettle();
    expect(second.page, 1);
  });
}
