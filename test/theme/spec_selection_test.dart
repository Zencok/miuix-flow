import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_color_utilities/material_color_utilities.dart';
import 'package:miuix_flow/theme.dart';

void main() {
  const seed = Color(0xff6750a4);
  final hct = Hct.fromInt(seed.toARGB32());

  for (final dark in [false, true]) {
    final tone = dark ? 78 : 42;
    for (final (style, scheme, chroma) in [
      (
        MiuixThemePaletteStyle.tonalSpot,
        SchemeTonalSpot.new,
        dark ? 26.0 : 32.0,
      ),
      (MiuixThemePaletteStyle.vibrant, SchemeVibrant.new, 74.0),
      (
        MiuixThemePaletteStyle.expressive,
        SchemeExpressive.new,
        dark ? 36.0 : 48.0,
      ),
      (MiuixThemePaletteStyle.neutral, SchemeNeutral.new, 8.0),
    ]) {
      test('$style uses MCU palettes for 2021 dark=$dark', () {
        final reference = scheme(
          sourceColorHct: hct,
          isDark: dark,
          contrastLevel: 0,
        );
        final colors = miuixColorsFromSeed(
          seed: seed,
          dark: dark,
          paletteStyle: style,
          colorSpec: MiuixColorSpec.spec2021,
        );
        expect(colors.primary, Color(reference.primaryPalette.get(tone)));
      });

      test('$style defaults to 2025 dark=$dark', () {
        final expected = Color(TonalPalette.of(hct.hue, chroma).get(tone));
        expect(
          miuixColorsFromSeed(
            seed: seed,
            dark: dark,
            paletteStyle: style,
          ).primary,
          expected,
        );
        expect(
          miuixColorsFromSeed(
            seed: seed,
            dark: dark,
            paletteStyle: style,
            colorSpec: MiuixColorSpec.spec2025,
          ).primary,
          expected,
        );
      });
    }

    test('CMF uses the 2026 seed chroma dark=$dark', () {
      final colors = miuixColorsFromSeed(
        seed: seed,
        dark: dark,
        paletteStyle: MiuixThemePaletteStyle.cmf,
        colorSpec: MiuixColorSpec.spec2026,
      );
      expect(
        colors.primary,
        Color(TonalPalette.of(hct.hue, hct.chroma).get(tone)),
      );
    });
  }

  for (final platform in [false, true]) {
    testWidgets(
      'controller updates colorSpec with unchanged seed platform=$platform',
      (tester) async {
        const key = ValueKey('probe');
        Future<Color?> loadSeed() async => const Color(0xff008080);
        for (final spec in [MiuixColorSpec.spec2025, MiuixColorSpec.spec2021]) {
          await tester.pumpWidget(
            MediaQuery(
              data: const MediaQueryData(),
              child: MiuixThemeController(
                colorSchemeMode: MiuixColorSchemeMode.monetLight,
                keyColor: platform ? null : seed,
                loadSeed: platform ? loadSeed : null,
                colorSpec: spec,
                child: const SizedBox(key: key),
              ),
            ),
          );
          await tester.pumpAndSettle();
          final theme = MiuixTheme.of(tester.element(find.byKey(key)));
          expect(
            theme.colors.primary,
            miuixColorsFromSeed(
              seed: platform ? const Color(0xff008080) : seed,
              dark: false,
              colorSpec: spec,
            ).primary,
          );
        }
      },
    );
  }
}
