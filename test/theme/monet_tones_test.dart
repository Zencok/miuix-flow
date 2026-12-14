import 'package:flutter/material.dart';
import 'package:miuix_flow/miuix_flow.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_color_utilities/material_color_utilities.dart';

void main() {
  test('static surface hierarchy follows light and dark defaults', () {
    expect(lightColorScheme().surfaceContainerHigh, const Color(0xfff0f0f0));
    expect(darkColorScheme().surfaceContainerHigh, const Color(0xff292929));
    expect(lightColorScheme().isDynamicColor, isFalse);
  });
  for (final dark in [false, true]) {
    test('Monet uses palette tones and keeps overlay opacity dark=$dark', () {
      const seed = Color(0xff6750a4);
      final scheme = SchemeTonalSpot(
        sourceColorHct: Hct.fromInt(seed.toARGB32()),
        isDark: dark,
        contrastLevel: 0,
      );
      final colors = miuixColorsFromSeed(seed: seed, dark: dark);
      expect(colors.primary, Color(scheme.primaryPalette.get(dark ? 78 : 42)));
      expect(
        colors.surfaceContainerHigh,
        Color(scheme.neutralPalette.get(dark ? 17 : 92)),
      );
      expect(colors.secondaryVariant, colors.surfaceContainerHigh);
      expect(
        colors.onSurfaceVariantSummary,
        colors.onSurface.withValues(alpha: .65),
      );
      expect(
        colors.sliderBackground,
        colors.onSurface.withValues(alpha: dark ? .15 : .06),
      );
      expect(colors.disabledPrimary, colors.disabledPrimaryButton);
      expect(colors.copy().isDynamicColor, isTrue);
      for (final style in MiuixThemePaletteStyle.values) {
        final c = miuixColorsFromSeed(
          seed: seed,
          dark: dark,
          paletteStyle: style,
        );
        expect(
          c.surfaceContainer.computeLuminance(),
          dark
              ? lessThan(c.surfaceContainerHigh.computeLuminance())
              : greaterThan(c.surfaceContainerHigh.computeLuminance()),
        );
        expect(c.onBackground, c.onSurface);
      }
    });
  }
}
