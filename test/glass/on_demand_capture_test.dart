import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:miuix_flow/miuix_flow.dart';
import 'package:flutter_test/flutter_test.dart';

class _Counted extends MiuixLayerBackdrop {
  _Counted() : super.onDemand();
  int captures = 0;

  @override
  void updateSnapshot(ui.Image image, Offset globalOffset, double pixelRatio) {
    captures++;
    super.updateSnapshot(image, globalOffset, pixelRatio);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(MiuixGlassRendering.load);
  testWidgets('hidden dialog releases page capture and reopening wakes it', (
    tester,
  ) async {
    final source = _Counted();
    final visible = ValueNotifier(false);
    await tester.pumpWidget(
      MiuixTheme(
        data: MiuixThemeData.light(),
        child: WidgetsApp(
          color: const Color(0xff000000),
          builder: (_, child) => Overlay(
            initialEntries: [
              OverlayEntry(
                builder: (_) => Stack(
                  children: [
                    MiuixLayerBackdropCapture(
                      backdrop: source,
                      child: const SizedBox.expand(),
                    ),
                    ValueListenableBuilder<bool>(
                      valueListenable: visible,
                      builder: (_, show, child) => MiuixGlassDialog(
                        show: show,
                        backdrop: source,
                        title: 'Overlay',
                        onDismissRequest: () => visible.value = false,
                        child: const SizedBox(height: 30),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(source.captures, 0);
    for (var i = 1; i <= 2; i++) {
      visible.value = true;
      await tester.pumpAndSettle();
      expect(source.snapshot, isNotNull);
      expect(source.captures, i);
      visible.value = false;
      await tester.pumpAndSettle();
      expect(source.snapshot, isNull);
    }
    await tester.pumpWidget(const SizedBox());
    source.dispose();
    visible.dispose();
  });

  testWidgets(
    'overlay capture sleeps without listeners and refreshes on demand',
    (tester) async {
      final source = _Counted();
      final size = ValueNotifier(20.0);
      await tester.pumpWidget(
        Center(
          child: ValueListenableBuilder<double>(
            valueListenable: size,
            builder: (_, width, child) => MiuixLayerBackdropCapture(
              backdrop: source,
              pixelRatio: 1,
              child: SizedBox(width: width, height: 20),
            ),
          ),
        ),
      );
      size.value = 30;
      await tester.pump();
      expect(source.captures, 0);
      var notifications = 0;
      void listen() {
        notifications++;
      }

      source.addListener(listen);
      await tester.pump();
      expect(source.snapshot!.width, 30);
      expect(notifications, 1);
      source.addListener(listen);
      source.removeListener(listen);
      size.value = 40;
      await tester.pump();
      expect(source.snapshot!.width, 40);
      source.removeListener(listen);
      expect(source.snapshot, isNull);
      size.value = 50;
      await tester.pump();
      expect(source.captures, 2);
      source.addListener(listen);
      source.removeListener(listen);
      await tester.pump();
      expect(source.captures, 2);
      source.addListener(listen);
      await tester.pump();
      expect(source.snapshot!.width, 50);
      expect(notifications, 3);
      source.removeListener(listen);
      void once() => source.removeListener(once);
      source.addListener(once);
      await tester.pump();
      expect(source.captures, 4);
      expect(source.snapshot, isNull);
      await tester.pumpWidget(const SizedBox());
      source.dispose();
      size.dispose();
    },
  );
}
