import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_color_utilities/material_color_utilities.dart';
import 'package:miuix_flow/theme.dart';

void main() {
  for (final dark in [false, true]) {
    test('CMF uses single-seed 2026 palettes dark=$dark', () {
      expect(MiuixThemePaletteStyle.cmf.phoneSpecYear, 2026);
      for (final (argb, errorHue) in [
        (0xffff0000, 16.0),
        (0xff6750a4, 16.0),
        (0xff00ff00, 32.0),
        (0xff808080, 24.0),
      ]) {
        final seed = Hct.fromInt(argb);
        final colors = miuixColorsFromSeed(
          seed: Color(argb),
          dark: dark,
          paletteStyle: MiuixThemePaletteStyle.cmf,
        );
        Color tone(double fraction, int light, int night) => Color(
          TonalPalette.of(
            seed.hue,
            seed.chroma * fraction,
          ).get(dark ? night : light),
        );
        expect(colors.primary, tone(1, 42, 78));
        expect(colors.secondaryContainerVariant, tone(.5, 86, 35));
        expect(colors.tertiaryContainer, tone(.75, 91, 29));
        expect(colors.onSurface, tone(.2, 10, 94));
        expect(
          colors.error,
          Color(
            TonalPalette.of(
              errorHue,
              seed.chroma.clamp(50.0, double.infinity),
            ).get(dark ? 80 : 40),
          ),
        );
      }
    });
  }
}
