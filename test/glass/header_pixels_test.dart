import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:miuix_flow/src/glass/internal/sheet_header.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'short scroll reduces stripe contrast only within the header band',
    (tester) async {
      final boundary = GlobalKey();
      final scroll = ScrollController();
      addTearDown(scroll.dispose);
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: Center(
            child: RepaintBoundary(
              key: boundary,
              child: SizedBox(
                width: 160,
                height: 140,
                child: GlassSheetLayout(
                  scope: const SheetHeaderScope(
                    color: Color(0xffffffff),
                    blur: true,
                    child: SizedBox(),
                  ),
                  header: const SizedBox(height: 42, width: double.infinity),
                  body: SingleChildScrollView(
                    controller: scroll,
                    child: Row(
                      children: [
                        for (var i = 0; i < 20; i++)
                          ColoredBox(
                            color: Color(i.isEven ? 0xff000000 : 0xffffffff),
                            child: const SizedBox(width: 8, height: 200),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      Future<List<int>> contrasts() async {
        final box =
            boundary.currentContext!.findRenderObject()!
                as RenderRepaintBoundary;
        final image = await box.toImage();
        try {
          final bytes = (await image.toByteData(
            format: ui.ImageByteFormat.rawRgba,
          ))!;
          int red(int x, int y) => bytes.getUint8(4 * (y * image.width + x));
          return [
            for (final y in [45, 64, 100]) (red(76, y) - red(68, y)).abs(),
          ];
        } finally {
          image.dispose();
        }
      }

      expect(await tester.runAsync(contrasts), [255, 255, 255]);
      scroll.jumpTo(1);
      await tester.pumpAndSettle();
      final contrast = (await tester.runAsync(contrasts))!;
      expect(contrast[2], 255);
      expect(contrast[1], greaterThan(190));
      expect(contrast[0], lessThan(85));
      scroll.jumpTo(0);
      await tester.pumpAndSettle();
      expect(await tester.runAsync(contrasts), [255, 255, 255]);
    },
  );
}
