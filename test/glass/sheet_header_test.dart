import 'package:flutter/material.dart';
import 'package:miuix_flow/miuix_flow.dart';
import 'package:miuix_flow/src/glass/internal/sheet_header.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('active glass samples the body only while scrolled', (
    tester,
  ) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: GlassSheetLayout(
          scope: const SheetHeaderScope(
            color: Color(0xffffffff),
            blur: true,
            child: SizedBox(),
          ),
          header: const SizedBox(height: 42, width: double.infinity),
          body: SingleChildScrollView(
            controller: controller,
            child: const SizedBox(height: 900),
          ),
        ),
      ),
    );
    expect(find.byType(BackdropFilter), findsNothing);
    controller.jumpTo(1);
    await tester.pumpAndSettle();
    expect(tester.getSize(find.byType(BackdropFilter)).height, 42 + 24);
    controller.jumpTo(0);
    await tester.pumpAndSettle();
    expect(find.byType(BackdropFilter), findsNothing);
  });

  testWidgets('short vertical scroll fades header and dismissal resets it', (
    tester,
  ) async {
    final controller = ScrollController(keepScrollOffset: false);
    addTearDown(controller.dispose);
    var dismissed = 0;
    Widget app(bool show, {bool list = true}) => MiuixTheme(
      data: MiuixThemeData.light(),
      child: MaterialApp(
        home: MiuixGlassBottomSheet(
          show: show,
          title: 'Title',
          onDismissRequest: () {},
          onDismissFinished: () => dismissed++,
          child: !list
              ? const SizedBox(height: 100)
              : SizedBox(
                  height: 100,
                  child: SingleChildScrollView(
                    controller: controller,
                    child: const SizedBox(height: 102),
                  ),
                ),
        ),
      ),
    );
    double opacity() => tester
        .widget<Opacity>(
          find.descendant(
            of: find.byType(SheetHeaderBand),
            matching: find.byType(Opacity),
          ),
        )
        .opacity;
    await tester.pumpWidget(app(true));
    await tester.pumpAndSettle();
    expect(opacity(), 0);
    controller.jumpTo(.5 / tester.view.devicePixelRatio);
    await tester.pumpAndSettle();
    expect(opacity(), 0);
    controller.jumpTo(1);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(opacity(), closeTo(.5, .01));
    await tester.pumpAndSettle();
    expect(opacity(), 1);
    controller.jumpTo(0);
    await tester.pumpAndSettle();
    expect(opacity(), 0);
    controller.jumpTo(2);
    await tester.pumpAndSettle();
    expect(opacity(), 1);
    await tester.pumpWidget(app(true, list: false));
    await tester.pumpAndSettle();
    expect(opacity(), 0);
    await tester.pumpWidget(app(true));
    await tester.pumpAndSettle();
    controller.jumpTo(2);
    await tester.pumpAndSettle();
    expect(opacity(), 1);
    await tester.pumpWidget(app(false));
    await tester.pumpAndSettle();
    expect(dismissed, 1);
    await tester.pumpWidget(app(true));
    await tester.pumpAndSettle();
    expect(opacity(), 0);
  });
}
