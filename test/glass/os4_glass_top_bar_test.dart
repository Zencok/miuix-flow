import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:miuix_flow/miuix_flow.dart';

Widget app(Widget child) => MiuixTheme(
  data: MiuixThemeData.light(),
  child: MaterialApp(home: Scaffold(body: child)),
);
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(MiuixGlassRendering.load);
  testWidgets('progressive mask tracks content independently of title height', (
    tester,
  ) async {
    final behavior = MiuixExitUntilCollapsedScrollBehavior();
    final backdrop = MiuixLayerBackdrop();
    await tester.pumpWidget(
      app(
        Align(
          alignment: Alignment.topCenter,
          child: MiuixGlassTopAppBar(
            title: 'Mask',
            scrollBehavior: behavior,
            backdrop: backdrop,
            progressiveBlur: true,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final band = find.descendant(
      of: find.byType(MiuixLayerBackdropCapture),
      matching: find.byType(Opacity),
    );
    for (final distance in [12.0, 24.0, 48.0, 80.0, 0.0]) {
      behavior.state.contentOffset = -distance;
      await tester.pumpAndSettle();
      expect(
        tester.widget<Opacity>(band.first).opacity,
        (distance / 48).clamp(0, 1),
      );
    }
    await tester.pumpWidget(const SizedBox.shrink());
    behavior.state.dispose();
    backdrop.dispose();
  });
  testWidgets(
    'glass follows content origin without rebuilding for title motion',
    (tester) async {
      final behavior = MiuixExitUntilCollapsedScrollBehavior();
      await tester.pumpWidget(
        app(
          Align(
            alignment: Alignment.topCenter,
            child: MiuixGlassTopAppBar(
              title: 'Glass',
              scrollBehavior: behavior,
              actions: [
                MiuixGlassIconButton(
                  onPressed: () {},
                  child: const Icon(Icons.search),
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final bar = find.byType(MiuixBlurTopAppBar);
      double alpha() =>
          tester.widget<MiuixGlassPanel>(find.byType(MiuixGlassPanel)).alpha;
      Future<void> scroll(double distance) async {
        behavior.handleScroll(
          ScrollUpdateNotification(
            context: tester.element(bar),
            metrics: FixedScrollMetrics(
              minScrollExtent: -40,
              maxScrollExtent: 1000,
              pixels: distance - 40,
              viewportDimension: 600,
              axisDirection: AxisDirection.down,
              devicePixelRatio: 1,
            ),
          ),
        );
        await tester.pumpAndSettle();
      }

      expect(alpha(), 0);
      await scroll(12);
      expect(behavior.state.contentOffset, -12);
      expect(alpha(), 1);
      final header = tester.widget(bar);
      final fraction = behavior.state.collapsedFraction;
      await scroll(28);
      expect(behavior.state.collapsedFraction, greaterThan(fraction));
      expect(tester.widget(bar), same(header));
      await scroll(100);
      expect(alpha(), 1);
      await scroll(0);
      expect(alpha(), 0);
      await scroll(-8);
      expect(alpha(), 0);
      await tester.pumpWidget(const SizedBox.shrink());
      behavior.state.dispose();
    },
  );
  testWidgets('顶栏交互槽只挂载一次，回到页顶清除材质而非强制展开标题', (tester) async {
    final anchor = MiuixGlassPopupAnchor(), bottom = GlobalKey();
    final behavior = MiuixExitUntilCollapsedScrollBehavior();
    var scrolled = false;
    late StateSetter update;
    await tester.pumpWidget(
      app(
        StatefulBuilder(
          builder: (context, setState) {
            update = setState;
            return Align(
              alignment: Alignment.topCenter,
              child: MiuixGlassTopAppBar(
                title: 'OS4 title',
                scrollBehavior: behavior,
                isContentScrolled: scrolled,
                actions: [
                  MiuixGlassIconButton(
                    anchor: anchor,
                    onPressed: () {},
                    child: const Icon(Icons.more_horiz),
                  ),
                ],
                bottomContent: SizedBox(
                  key: bottom,
                  height: 40,
                  child: const Text('single bottom'),
                ),
              ),
            );
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(anchor.key, skipOffstage: false), findsOneWidget);
    expect(find.byKey(bottom, skipOffstage: false), findsOneWidget);
    expect(
      tester.widget<MiuixGlassPanel>(find.byType(MiuixGlassPanel)).alpha,
      0,
    );
    behavior.state.heightOffset = behavior.state.heightOffsetLimit;
    update(() => scrolled = true);
    await tester.pumpAndSettle();
    expect(
      tester.widget<MiuixGlassPanel>(find.byType(MiuixGlassPanel)).alpha,
      1,
    );
    update(() => scrolled = false);
    await tester.pumpAndSettle();
    expect(
      tester.widget<MiuixGlassPanel>(find.byType(MiuixGlassPanel)).alpha,
      0,
    );
    expect(behavior.state.collapsedFraction, 1);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    anchor.dispose();
    behavior.state.dispose();
  });
  testWidgets('BlurTopAppBar 模糊大标题，原 TopAppBar 默认不模糊', (tester) async {
    final behavior = MiuixExitUntilCollapsedScrollBehavior();
    await tester.pumpWidget(
      app(
        Align(
          alignment: Alignment.topCenter,
          child: MiuixTopAppBar(title: 'Title', scrollBehavior: behavior),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(ImageFiltered), findsNothing);
    await tester.pumpWidget(
      app(
        Align(
          alignment: Alignment.topCenter,
          child: MiuixBlurTopAppBar(title: 'Title', scrollBehavior: behavior),
        ),
      ),
    );
    await tester.pumpAndSettle();
    behavior.state.heightOffset = behavior.state.heightOffsetLimit * .2;
    await tester.pumpAndSettle();
    expect(find.byType(ImageFiltered), findsWidgets);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    behavior.state.dispose();
  });
  testWidgets('导航空列表与缩减项目在 RTL 大字体下安全释放', (tester) async {
    var count = 0;
    late StateSetter update;
    await tester.pumpWidget(
      app(
        StatefulBuilder(
          builder: (context, setState) {
            update = setState;
            return Directionality(
              textDirection: TextDirection.rtl,
              child: MediaQuery(
                data: MediaQuery.of(context)
                    .copyWith(textScaler: TextScaler.linear(2.5)),
                child: Center(
                  child: SizedBox(
                    width: 300,
                    child: MiuixGlassNavigationBar(
                      items: [
                        for (var i = 0; i < count; i++)
                          const MiuixGlassNavigationItem(
                            icon: Icon(Icons.home),
                            label: 'A long wrapping label',
                          ),
                      ],
                      selectedIndex: 12,
                      onSelect: (_) {},
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    update(() => count = 3);
    await tester.pumpAndSettle();
    update(() => count = 1);
    await tester.pumpAndSettle();
    update(() => count = 0);
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    expect(tester.takeException(), isNull);
  });
}
