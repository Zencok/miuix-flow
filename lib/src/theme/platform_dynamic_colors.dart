// Adapted from flutter_miuix. Platform integration belongs to the host.
import 'package:flutter/material.dart';

import 'colors.dart';
import 'dynamic_colors.dart';

typedef MiuixSeedLoader = Future<Color?> Function();

/// Uses the host's system color when available, otherwise a stable Monet seed.
Future<MiuixColors> miuixPlatformDynamicColors({
  required bool dark,
  MiuixSeedLoader? loadSeed,
  MiuixThemePaletteStyle paletteStyle = MiuixThemePaletteStyle.tonalSpot,
  MiuixColorSpec? colorSpec,
}) async {
  Color? seed;
  try {
    seed = await loadSeed?.call();
  } on Exception {
    seed = null;
  }
  if (seed == null) {
    return miuixMonetSystemColors(
      dark: dark,
      paletteStyle: paletteStyle,
      colorSpec: colorSpec,
    );
  }
  return miuixColorsFromSeed(
    seed: seed,
    paletteStyle: paletteStyle,
    colorSpec: colorSpec,
    dark: dark,
  );
}
