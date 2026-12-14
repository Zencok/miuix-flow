// Adapted from flutter_miuix. Platform integration belongs to the host.
import 'package:flutter/material.dart';

import 'colors.dart';
import 'dynamic_colors.dart';

typedef MiuixSeedLoader = Future<Color?> Function();

/// Uses the host's system color when available, otherwise a stable Monet seed.
Future<MiuixColors> miuixPlatformDynamicColors({
  required bool dark,
  MiuixSeedLoader? loadSeed,
}) async {
  Color? seed;
  try {
    seed = await loadSeed?.call();
  } on Exception {
    return miuixMonetSystemColors(dark: dark);
  }
  if (seed == null) return miuixMonetSystemColors(dark: dark);
  return miuixColorsFromSeed(
    seed: seed,
    paletteStyle: MiuixThemePaletteStyle.tonalSpot,
    dark: dark,
  );
}
