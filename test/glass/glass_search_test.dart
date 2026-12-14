import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:miuix_flow/miuix_flow.dart';

Widget host(Widget child, {bool dark = false}) => MiuixTheme(
  data: dark ? MiuixThemeData.dark() : MiuixThemeData.light(),
  child: MaterialApp(home: Scaffold(body: child)),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(MiuixGlassRendering.load);
  for (final dark in [true, false]) {
    testWidgets(
      'Glass field forwards editing and uses background luminance, dark=$dark',
      (tester) async {
        String? value;
        await tester.pumpWidget(
          host(
            MiuixGlassTextField(label: 'Name', onChanged: (s) => value = s),
            dark: dark,
          ),
        );
        final field = tester.widget<MiuixTextField>(
          find.byType(MiuixTextField),
        );
        expect(
          field.colors!.backgroundColor.a,
          closeTo((dark ? 26 : 24) / 255, 1e-6),
        );
        expect(field.colors!.labelColor.a, dark ? .5 : .45);
        await tester.enterText(find.byType(TextField), 'Test');
        expect(value, 'Test');
      },
    );
  }
  for (final blur in [true, false]) {
    testWidgets(
      'A single pixel reveals the entire band until returning to top, blur=$blur',
      (tester) async {
        final offset = ValueNotifier(0.0);
        addTearDown(offset.dispose);
        await tester.pumpWidget(
          host(
            ValueListenableBuilder<double>(
              valueListenable: offset,
              builder: (_, v, _) => MiuixGlassSearchOverlay(
                expanded: true,
                onDismissRequest: () {},
                scrollOffset: v,
                topInset: 24,
                blurEnabled: blur,
                content: (_, _) => const ColoredBox(color: Colors.black),
              ),
            ),
          ),
        );
        final band = find.byType(AnimatedOpacity).first;
        double opacity() => tester
            .widget<FadeTransition>(
              find
                  .descendant(of: band, matching: find.byType(FadeTransition))
                  .first,
            )
            .opacity
            .value;
        expect(opacity(), 0);
        offset.value = 1;
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));
        expect(opacity(), closeTo(.5, .01));
        await tester.pump(const Duration(milliseconds: 50));
        expect(opacity(), 1);
        expect(tester.getSize(band).height, 100);
        offset.value = 200;
        await tester.pump();
        expect(opacity(), 1);
        offset.value = 0;
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
        expect(opacity(), 0);
      },
    );
  }
  testWidgets('Search clears, dismisses and resets across sessions', (
    tester,
  ) async {
    final open = ValueNotifier(true);
    addTearDown(open.dispose);
    await tester.pumpWidget(
      host(
        ValueListenableBuilder<bool>(
          valueListenable: open,
          builder: (_, expanded, _) => MiuixGlassSearchOverlay(
            expanded: expanded,
            onDismissRequest: () => open.value = false,
            blurEnabled: false,
            content: (_, q) => Center(child: Text('Result $q')),
          ),
        ),
      ),
    );
    await tester.pump();
    final input = find.byType(TextField);
    await tester.enterText(input, 'song');
    await tester.pump();
    expect(find.text('Result song'), findsOneWidget);
    await tester.tap(find.byTooltip('Clear text'));
    await tester.pump();
    expect(find.text('Result '), findsOneWidget);
    await tester.enterText(input, 'again');
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(input, findsNothing);
    open.value = true;
    await tester.pumpAndSettle();
    expect(find.text('Result '), findsOneWidget);
    expect(tester.widget<TextField>(input).focusNode!.hasFocus, isTrue);
  });
}
