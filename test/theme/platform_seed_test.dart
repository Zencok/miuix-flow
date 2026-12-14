import 'package:flutter/material.dart';
import 'package:miuix_flow/miuix_flow.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('host seed and missing platform fallback', () async {
    for (final dark in [false, true]) {
      final actual = await miuixPlatformDynamicColors(
        dark: dark,
        loadSeed: () async => Colors.red,
      );
      expect(
        actual.primary,
        miuixColorsFromSeed(
          seed: Colors.red,
          dark: dark,
          paletteStyle: MiuixThemePaletteStyle.tonalSpot,
        ).primary,
      );
      for (final loader in <MiuixSeedLoader?>[
        null,
        () async => null,
        () async => throw Exception('unsupported'),
      ]) {
        expect(
          (await miuixPlatformDynamicColors(
            dark: dark,
            loadSeed: loader,
          )).primary,
          miuixMonetSystemColors(dark: dark).primary,
        );
      }
    }
  });
}
