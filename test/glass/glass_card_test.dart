import 'package:flutter/widgets.dart';
import 'package:miuix_flow/miuix_flow.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Monet and disabled controls use dedicated roles', (
    tester,
  ) async {
    final c = miuixMonetSystemColors(dark: true);
    await tester.pumpWidget(
      MiuixTheme(
        data: MiuixThemeData.dark(colors: c),
        child: const SizedBox(),
      ),
    );
    final context = tester.element(find.byType(SizedBox));
    final crumbs = MiuixBreadcrumbBarDefaults.defaultColors(context);
    expect(crumbs.highlightColor, c.onPrimaryContainer);
    expect(crumbs.highlightBackgroundColor, c.primaryContainer);
    final button = MiuixGlassDialogButtonDefaults.buttonColors(
      context,
      role: MiuixGlassDialogButtonRole.primary,
    );
    expect(button.disabledColor, c.disabledPrimaryButton);
    expect(button.disabledContentColor, c.disabledOnPrimaryButton);
    final slider = MiuixSliderDefaults.sliderColors(context);
    expect(
      slider.keyPointColorFor(false),
      slider.disabledThumbColor.withValues(alpha: .3),
    );
    expect(
      slider.keyPointForegroundColorFor(false),
      slider.disabledThumbColor.withValues(alpha: .6),
    );
    expect(slider.keyPointColorFor(true), c.sliderKeyPoint);
  });

  for (final dark in [false, true]) {
    for (final monet in [false, true]) {
      testWidgets('sheet and card layers dark=$dark monet=$monet', (
        tester,
      ) async {
        final c = monet
            ? miuixMonetSystemColors(dark: dark)
            : dark
            ? darkColorScheme()
            : lightColorScheme();
        var taps = 0;
        await tester.pumpWidget(
          Directionality(
            textDirection: TextDirection.ltr,
            child: MiuixTheme(
              data: dark
                  ? MiuixThemeData.dark(colors: c)
                  : MiuixThemeData.light(colors: c),
              child: Center(
                child: MiuixGlassCard(
                  onPressed: () => taps++,
                  child: const SizedBox.square(dimension: 60),
                ),
              ),
            ),
          ),
        );
        final context = tester.element(find.byType(MiuixGlassCard));
        expect(
          MiuixGlassBottomSheetDefaults.containerColor(context),
          monet
              ? dark
                    ? c.surfaceVariant
                    : c.surface
              : dark
              ? c.background
              : c.surface,
        );
        final card = tester.widget<MiuixCard>(find.byType(MiuixCard));
        expect(card.cornerRadius, 20);
        expect(
          card.colors!.color.a,
          closeTo(
            monet
                ? dark
                      ? .12
                      : .62
                : dark
                ? 20 / 255
                : 140 / 255,
            .0001,
          ),
        );
        await tester.tap(find.byType(MiuixCard));
        await tester.pumpAndSettle();
        expect(taps, 1);
      });
    }
  }
}
