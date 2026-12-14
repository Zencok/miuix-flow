import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:miuix_flow/miuix_flow.dart';

import 'fixtures/controls_preview.dart';
import 'fixtures/weather_preview.dart';

void main() {
  const write = bool.fromEnvironment('MIUIX_WRITE_PREVIEWS');
  const font = String.fromEnvironment('MIUIX_QA_FONT');
  setUpAll(() async {
    await MiuixGlassRendering.load();
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
    if (write && font.isEmpty) {
      throw StateError('Set MIUIX_QA_FONT to a CJK font');
    }
    if (font.isNotEmpty) {
      final bytes = await File(font).readAsBytes();
      await (FontLoader(
        'Preview',
      )..addFont(Future.value(ByteData.sublistView(bytes)))).load();
    }
  });
  for (final dark in [false, true]) {
    for (final weather in [false, true]) {
      final name =
          '${weather ? "glass" : "controls"}_${dark ? "dark" : "light"}';
      testWidgets('Flow gallery $name', (tester) async {
        tester.view.physicalSize = const Size(800, 1520);
        tester.view.devicePixelRatio = 2;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final key = GlobalKey();
        final theme = dark ? MiuixThemeData.dark() : MiuixThemeData.light();
        await tester.pumpWidget(
          MiuixTheme(
            data: theme,
            child: MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: ThemeData(
                brightness: dark ? Brightness.dark : Brightness.light,
                fontFamily: font.isEmpty ? null : 'Preview',
              ),
              home: RepaintBoundary(
                key: key,
                child: Material(
                  color: dark
                      ? const Color(0xff0e0e10)
                      : const Color(0xfff3f4f7),
                  child: weather
                      ? const WeatherPreview()
                      : Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              SizedBox(
                                height: 96,
                                child: Align(
                                  alignment: Alignment.centerLeft,
                                  child: Text(
                                    '设置',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 32,
                                      color: theme.colors.onSurface,
                                    ),
                                  ),
                                ),
                              ),
                              const Expanded(child: ControlsPreview()),
                            ],
                          ),
                        ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        if (!weather) {
          expect(tester.getSize(find.byType(MiuixSlider)).width, 324);
        }
        final bounds = tester.getRect(find.byKey(key));
        for (final element in find.byType(RichText).evaluate()) {
          final box = element.renderObject! as RenderParagraph;
          final rect = box.localToGlobal(Offset.zero) & box.size;
          expect(
            bounds.inflate(.5).contains(rect.topLeft) &&
                bounds.inflate(.5).contains(rect.bottomRight),
            isTrue,
            reason: box.text.toPlainText(),
          );
          if (font.isNotEmpty) {
            expect(
              box.didExceedMaxLines,
              isFalse,
              reason: box.text.toPlainText(),
            );
          }
        }
        if (write) {
          await tester.runAsync(() async {
            final image =
                await (key.currentContext!.findRenderObject()!
                        as RenderRepaintBoundary)
                    .toImage(pixelRatio: 2);
            final data = await image.toByteData(format: ui.ImageByteFormat.png);
            image.dispose();
            await File('assets/$name.png')
                .writeAsBytes(data!.buffer.asUint8List());
          });
        }
        await tester.pumpWidget(const SizedBox.shrink());
      });
    }
  }
}
