import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_color_utilities/material_color_utilities.dart';
import 'package:miuix_flow/theme.dart';

void main() {
  for (final dark in [false, true]) {
    group('Monet 2025 PHONE ${dark ? "dark" : "light"}', () {
      // Sample individual ColorSpec2025 hue intervals independently of the
      // implementation's rotation tables. Use the actual quantized seed hue.
      void check(
        MiuixColors colors,
        double hue, {
        required double primary,
        required (double, double) secondary,
        required (double, double) tertiary,
        required (double, double) neutral,
        required double variant,
        required (double, double) error,
      }) {
        Color tone(double h, double c, int light, int night) =>
            Color(TonalPalette.of(h % 360, c).get(dark ? night : light));

        expect(colors.primary, tone(hue, primary, 42, 78));
        expect(
          colors.secondaryContainerVariant,
          tone(hue + secondary.$1, secondary.$2, 86, 35),
        );
        expect(
          colors.tertiaryContainer,
          tone(hue + tertiary.$1, tertiary.$2, 91, 29),
        );
        expect(colors.dividerLine, tone(hue + neutral.$1, neutral.$2, 83, 25));
        expect(colors.outline, tone(hue + neutral.$1, variant, 54, 57));
        expect(colors.error, tone(error.$1, error.$2, 40, 80));
      }

      test('system fallback uses purple tonal spot', () {
        final hue = Hct.fromInt(0xff6750a4).hue;
        check(
          miuixMonetSystemColors(dark: dark),
          hue,
          primary: dark ? 26 : 32,
          secondary: (0, 16),
          tertiary: (40, 28),
          neutral: (0, 5),
          variant: 8.5,
          error: (12, 60),
        );
      });

      test('neutral increases primary and secondary chroma for blue', () {
        for (final blue in [true, false]) {
          final seed = Hct.from(blue ? 260 : 29, 40, 50).toInt();
          final colors = miuixColorsFromSeed(
            seed: Color(seed),
            paletteStyle: MiuixThemePaletteStyle.neutral,
            dark: dark,
          );
          check(
            colors,
            Hct.fromInt(seed).hue,
            primary: blue ? 12 : 8,
            secondary: (0, blue ? 6 : 4),
            tertiary: (blue ? 24 : -32, 20),
            neutral: (0, 1.4),
            variant: 1.4 * 2.2,
            error: (blue ? 22 : 12, 50),
          );
        }
      });

      test('expressive adapts yellow neutrals and rotates accents', () {
        for (final yellow in [true, false]) {
          final seed = Hct.from(yellow ? 110 : 29, 40, 50).toInt();
          final colors = miuixColorsFromSeed(
            seed: Color(seed),
            paletteStyle: MiuixThemePaletteStyle.expressive,
            dark: dark,
          );
          final chroma = dark ? (yellow ? 6.0 : 14.0) : 18.0;
          check(
            colors,
            Hct.fromInt(seed).hue,
            primary: dark ? 36 : 48,
            secondary: (yellow ? 155 : -160, dark ? 16 : 24),
            tertiary: (yellow ? 160 : -165, 48),
            neutral: (yellow ? 0 : 10, chroma),
            variant: chroma * (yellow ? 1.6 : 2.3),
            error: (yellow ? 32 : 12, 64),
          );
        }
      });

      test('vibrant wraps negative hue rotations', () {
        final seed = Hct.from(8, 40, 50).toInt();
        final colors = miuixColorsFromSeed(
          seed: Color(seed),
          paletteStyle: MiuixThemePaletteStyle.vibrant,
          dark: dark,
        );
        check(
          colors,
          Hct.fromInt(seed).hue,
          primary: 74,
          secondary: (-14, 56),
          tertiary: (-72, 56),
          neutral: (-14, 28),
          variant: 28 * 1.29,
          error: (22, 80),
        );
      });
    });
  }
}
