import 'package:flutter/material.dart';
import 'package:miuix_flow/miuix_flow.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _host(Widget child) => MiuixSystemTheme(
  child: MaterialApp(home: Scaffold(body: child)),
);

void main() {
  testWidgets(
    'lookup tracks controller replacements without following drag ticks',
    (tester) async {
      final seen = <MiuixPullToRefreshController?>[];
      final probe = Builder(
        builder: (context) {
          seen.add(MiuixPullToRefresh.maybeControllerOf(context));
          return ListView(
            physics: const ClampingScrollPhysics(),
            children: const [SizedBox(height: 1200)],
          );
        },
      );
      await tester.pumpWidget(_host(probe));
      expect(seen, [null]);

      Widget wrap(MiuixPullToRefreshController? controller) => _host(
        MiuixPullToRefresh(
          controller: controller,
          isRefreshing: false,
          onRefresh: () {},
          child: probe,
        ),
      );
      await tester.pumpWidget(wrap(null));
      final internal = seen.last!;
      final external = MiuixPullToRefreshController();
      addTearDown(external.dispose);
      await tester.pumpWidget(wrap(external));
      expect(() => internal.addListener(() {}), throwsFlutterError);
      final gesture = await tester.startGesture(
        tester.getCenter(find.byType(ListView)),
      );
      await gesture.moveBy(const Offset(0, 30));
      await gesture.moveBy(const Offset(0, 32));
      await tester.pump();
      expect(external.dragOffset, greaterThan(0));
      await gesture.up();
      await tester.pumpAndSettle();
      expect(seen, [null, internal, external]);
      await tester.pumpWidget(wrap(null));
      expect(seen, [
        null,
        internal,
        external,
        isA<MiuixPullToRefreshController>(),
      ]);
      expect(seen.last, isNot(same(external)));
      await tester.pumpWidget(const SizedBox());
      expect(() => seen.last!.addListener(() {}), throwsFlutterError);
    },
  );

  testWidgets(
    'replacement follows refresh state across spring and completion',
    (tester) async {
      final first = MiuixPullToRefreshController();
      final second = MiuixPullToRefreshController();
      addTearDown(first.dispose);
      addTearDown(second.dispose);
      Widget wrap(MiuixPullToRefreshController controller, bool refreshing) =>
          _host(
            MiuixPullToRefresh(
              controller: controller,
              isRefreshing: refreshing,
              onRefresh: () => fail('unexpected refresh'),
              child: const SizedBox.expand(),
            ),
          );
      await tester.pumpWidget(wrap(first, false));
      await tester.pumpWidget(wrap(first, true));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(first.dragOffset, greaterThan(0));
      await tester.pumpWidget(wrap(second, true));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(second.refreshState, MiuixRefreshState.refreshing);
      expect(second.dragOffset, greaterThan(0));
      await tester.pumpWidget(wrap(second, false));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 40));
      expect(second.refreshState, MiuixRefreshState.refreshComplete);
      await tester.pumpWidget(wrap(first, false));
      await tester.pumpAndSettle();
      expect(first.refreshState, MiuixRefreshState.idle);
      expect(first.dragOffset, 0);
      await tester.pumpWidget(wrap(second, true));
      expect(second.refreshState, MiuixRefreshState.refreshing);
      await tester.pumpWidget(wrap(second, false));
      await tester.pumpAndSettle();
      expect(second.refreshState, MiuixRefreshState.idle);
    },
  );

  testWidgets('refresh header alone displaces the list on a top pull', (
    tester,
  ) async {
    final controller = MiuixPullToRefreshController();
    addTearDown(controller.dispose);
    final offsets = <double>[];
    var refreshes = 0;
    await tester.pumpWidget(
      _host(
        MiuixPullToRefresh(
          controller: controller,
          isRefreshing: false,
          onRefresh: () => refreshes++,
          child: MiuixOverscroll(
            onOffsetChanged: offsets.add,
            child: ListView(
              physics: const ClampingScrollPhysics(),
              children: const [SizedBox(height: 1200, key: ValueKey('item'))],
            ),
          ),
        ),
      ),
    );
    final gesture = await tester.startGesture(
      tester.getCenter(find.byType(ListView)),
    );
    await gesture.moveBy(const Offset(0, 30));
    await gesture.moveBy(const Offset(0, 120));
    await tester.pump();
    expect(controller.refreshState, MiuixRefreshState.thresholdReached);
    final top = tester.getTopLeft(find.byType(MiuixOverscroll)).dy;
    expect(top, greaterThan(0));
    expect(
      tester.getTopLeft(find.byKey(const ValueKey('item'))).dy,
      closeTo(top, 0.01),
    );
    expect(offsets, everyElement(0));
    await gesture.up();
    await tester.pumpAndSettle();
    expect(refreshes, 1);
    expect(controller.dragOffset, 0);
  });
}
