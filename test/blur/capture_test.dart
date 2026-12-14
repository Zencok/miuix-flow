import 'package:flutter/widgets.dart';
import 'package:miuix_flow/miuix_flow.dart';
import 'package:flutter_test/flutter_test.dart';

class _Source extends MiuixLayerBackdrop {
  int updates = 0;
  int subscriptions = 0;
  int paints = 0;
  @override
  void addListener(VoidCallback listener) {
    subscriptions++;
    super.addListener(listener);
  }

  @override
  void removeListener(VoidCallback listener) {
    subscriptions--;
    super.removeListener(listener);
  }

  @override
  void paintBackdrop(Canvas canvas, Offset origin, Size size, double padding) {
    paints++;
    super.paintBackdrop(canvas, origin, size, padding);
  }
}

Widget host(Widget child) => MediaQuery(
  data: const MediaQueryData(devicePixelRatio: 1),
  child: Directionality(
    textDirection: TextDirection.ltr,
    child: MiuixTheme(
      data: MiuixThemeData.light(),
      child: Center(child: SizedBox.square(dimension: 64, child: child)),
    ),
  ),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(MiuixGlassRendering.load);

  testWidgets('disposed capture cannot publish its pending frame', (
    tester,
  ) async {
    final source = _Source();
    tester.binding.addPostFrameCallback((_) => source.dispose());
    await tester.pumpWidget(
      host(
        MiuixLayerBackdropCapture(
          backdrop: source,
          child: const SizedBox.expand(),
        ),
      ),
    );
    expect(source.snapshot, isNull);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  for (final glass in [true, false]) {
    testWidgets(
      'self capture settles and outside sampling resumes glass=$glass',
      (tester) async {
        final source = _Source();
        final scrim = MiuixScrimBackdrop(backdrop: source);
        addTearDown(source.dispose);
        addTearDown(scrim.dispose);
        source.addListener(() => source.updates++);
        final key = GlobalKey();
        Widget consumer() => RepaintBoundary(
          key: key,
          child: glass
              ? MiuixGlassPanel(backdrop: scrim, child: const SizedBox.expand())
              : MiuixTextureBlur(backdrop: scrim),
        );
        await tester.pumpWidget(
          host(MiuixLayerBackdropCapture(backdrop: source, child: consumer())),
        );
        for (var i = 0; i < 5; i++) {
          await tester.pump();
        }
        expect(tester.binding.hasScheduledFrame, isFalse);
        expect(source.paints, 0);
        final before = source.updates;
        for (var i = 0; i < 4; i++) {
          await tester.pump();
        }
        expect(source.updates, before);
        await tester.pumpWidget(
          host(
            Stack(
              fit: StackFit.expand,
              children: [
                MiuixLayerBackdropCapture(
                  backdrop: source,
                  child: const ColoredBox(color: Color(0xffff0000)),
                ),
                consumer(),
              ],
            ),
          ),
        );
        await tester.pumpAndSettle();
        if (glass) expect(source.paints, greaterThan(0));
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
      },
    );
  }

  testWidgets('combined capture skips only the enclosing layer', (
    tester,
  ) async {
    final outer = _Source(), valid = _Source();
    final combined = MiuixCombinedBackdrop(first: valid, second: outer);
    addTearDown(outer.dispose);
    addTearDown(valid.dispose);
    addTearDown(combined.dispose);
    await tester.pumpWidget(
      host(
        Stack(
          fit: StackFit.expand,
          children: [
            MiuixLayerBackdropCapture(
              backdrop: valid,
              child: const ColoredBox(color: Color(0xff00ff00)),
            ),
            MiuixLayerBackdropCapture(
              backdrop: outer,
              child: MiuixGlassPanel(
                backdrop: combined,
                child: const SizedBox.expand(),
              ),
            ),
          ],
        ),
      ),
    );
    for (var i = 0; i < 5; i++) {
      await tester.pump();
    }
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(valid.paints, greaterThan(0));
    expect(outer.paints, 0);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('texture subscription follows source and detach exactly once', (
    tester,
  ) async {
    final a = _Source(), b = _Source();
    addTearDown(a.dispose);
    addTearDown(b.dispose);
    await tester.pumpWidget(host(MiuixTextureBlur(backdrop: a)));
    expect(a.subscriptions, 1);
    await tester.pumpWidget(host(MiuixTextureBlur(backdrop: b)));
    expect(a.subscriptions, 0);
    expect(b.subscriptions, 1);
    await tester.pumpWidget(const SizedBox());
    expect(b.subscriptions, 0);
  });
}
