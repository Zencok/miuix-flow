import 'package:flutter/widgets.dart';
import 'package:miuix_flow/miuix_flow.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(MiuixGlassRendering.load);

  for (final dark in [true, false]) {
    for (final glass in [true, false]) {
      for (final hosted in [false, true]) {
        testWidgets(
          'sheet text and animation dark=$dark glass=$glass hosted=$hosted',
          (tester) async {
            final theme = dark ? MiuixThemeData.dark() : MiuixThemeData.light();
            const custom = Color(0xffaa44dd);
            const body = Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Plain'),
                MiuixText('Body'),
                Text(
                  'Custom',
                  style: TextStyle(
                    color: custom,
                    decoration: TextDecoration.underline,
                  ),
                ),
              ],
            );
            final sheet = glass
                ? MiuixGlassBottomSheet(
                    show: true,
                    title: 'Title',
                    onDismissRequest: () {},
                    child: body,
                  )
                : hosted
                ? const MiuixOverlayBottomSheet(
                    show: true,
                    title: 'Title',
                    content: body,
                  )
                : const MiuixWindowBottomSheet(
                    show: true,
                    title: 'Title',
                    content: body,
                  );
            await tester.pumpWidget(
              WidgetsApp(
                color: const Color(0xff000000),
                builder: (_, child) => Overlay(
                  initialEntries: [
                    OverlayEntry(
                      builder: (_) => MiuixTheme(
                        data: theme,
                        child: hosted
                            ? MiuixScaffold(content: (_) => sheet)
                            : sheet,
                      ),
                    ),
                  ],
                ),
              ),
            );
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 70));
            TextStyle style(String text) => tester
                .widgetList<RichText>(find.byType(RichText))
                .singleWhere((w) => w.text.toPlainText() == text)
                .text
                .style!;
            for (final text in ['Title', 'Body', 'Plain']) {
              expect(style(text).color, theme.colors.onSurface, reason: text);
              expect(
                style(text).decoration,
                anyOf(isNull, TextDecoration.none),
                reason: text,
              );
            }
            expect(style('Custom').color, custom);
            expect(style('Custom').decoration, TextDecoration.underline);
            final title = tester.widget(find.text('Title'));
            await tester.pump(const Duration(milliseconds: 50));
            expect(tester.widget(find.text('Title')), same(title));
            await tester.pumpAndSettle();
            final handle =
                tester.getTopLeft(find.text('Title')) - const Offset(0, 18);
            final drag = await tester.startGesture(handle);
            await drag.moveBy(const Offset(0, 25));
            await drag.moveBy(const Offset(0, 30));
            await tester.pump();
            expect(
              tester.getTopLeft(find.text('Title')).dy,
              greaterThan(handle.dy + 18),
            );
            expect(tester.widget(find.text('Title')), same(title));
            await drag.cancel();
            await tester.pumpAndSettle();
            expect(
              tester.getTopLeft(find.text('Title')).dy,
              closeTo(handle.dy + 18, 0.1),
            );
            await tester.pumpWidget(const SizedBox());
          },
        );
      }
    }
  }
}
