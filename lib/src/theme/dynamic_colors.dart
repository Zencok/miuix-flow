// Adapted from compose-miuix-ui MonetMapping.kt (Apache-2.0).
// Miuix Flutter 移植版 - 动态取色（种子色 → 整套配色）
// 源自 compose-miuix-ui/miuix 的 theme/ThemeController.kt 的算法部分
// （colorsFromSeed / monetSystemColors / 枚举）。
// 用 Google 官方 material_color_utilities（HCT + 9 种 DynamicScheme）替代
// Kotlin 端的 com.materialkolor，行为同源。
// SPDX-License-Identifier: Apache-2.0

import 'package:flutter/material.dart';
import 'package:material_color_utilities/material_color_utilities.dart';

import 'colors.dart';

/// Palette algorithm requested by the host application.
enum MiuixColorSpec {
  spec2021(2021),
  spec2025(2025),
  spec2026(2026);

  const MiuixColorSpec(this.year);
  final int year;
}

/// 动态配色的 palette 风格。对应 Kotlin `ThemePaletteStyle`。
enum MiuixThemePaletteStyle {
  tonalSpot,
  neutral,
  vibrant,
  expressive,
  rainbow,
  fruitSalad,
  monochrome,
  fidelity,
  content,
  cmf;

  MiuixColorSpec get defaultSpec => switch (this) {
    cmf => MiuixColorSpec.spec2026,
    tonalSpot || neutral || vibrant || expressive => MiuixColorSpec.spec2025,
    _ => MiuixColorSpec.spec2021,
  };

  /// Keep the current style when possible. CMF is exclusive to Spec 2026.
  MiuixThemePaletteStyle forSpec(MiuixColorSpec spec) => switch (spec) {
    MiuixColorSpec.spec2026 => cmf,
    MiuixColorSpec.spec2025 => defaultSpec == spec ? this : tonalSpot,
    MiuixColorSpec.spec2021 => this == cmf ? tonalSpot : this,
  };

  /// Specification used for variants with dedicated phone palette rules.
  int? get phoneSpecYear =>
      defaultSpec == MiuixColorSpec.spec2021 ? null : defaultSpec.year;
}

/// 从种子色生成整套 miuix 配色。对应 Kotlin `colorsFromSeed`。
/// Map HCT palettes directly to the Miuix tones, retaining translucent overlays.
/// Omit [colorSpec] to use [MiuixThemePaletteStyle.defaultSpec].
/// An explicit spec takes precedence over incompatible styles via
/// [MiuixThemePaletteStyle.forSpec].
MiuixColors miuixColorsFromSeed({
  required Color seed,
  MiuixThemePaletteStyle paletteStyle = MiuixThemePaletteStyle.tonalSpot,
  required bool dark,
  MiuixColorSpec? colorSpec,
}) {
  final Hct hct = Hct.fromInt(_argbOf(seed));
  const double contrast = 0.0;

  final spec = colorSpec ?? paletteStyle.defaultSpec;
  final scheme = switch (paletteStyle.forSpec(spec)) {
    MiuixThemePaletteStyle.cmf => _cmfPalettes(hct),
    MiuixThemePaletteStyle.tonalSpot =>
      spec == MiuixColorSpec.spec2021
          ? _fromScheme(
              SchemeTonalSpot(
                sourceColorHct: hct,
                isDark: dark,
                contrastLevel: contrast,
              ),
            )
          : _phoneScheme(hct, Variant.tonalSpot, dark),
    MiuixThemePaletteStyle.neutral =>
      spec == MiuixColorSpec.spec2021
          ? _fromScheme(
              SchemeNeutral(
                sourceColorHct: hct,
                isDark: dark,
                contrastLevel: contrast,
              ),
            )
          : _phoneScheme(hct, Variant.neutral, dark),
    MiuixThemePaletteStyle.vibrant =>
      spec == MiuixColorSpec.spec2021
          ? _fromScheme(
              SchemeVibrant(
                sourceColorHct: hct,
                isDark: dark,
                contrastLevel: contrast,
              ),
            )
          : _phoneScheme(hct, Variant.vibrant, dark),
    MiuixThemePaletteStyle.expressive =>
      spec == MiuixColorSpec.spec2021
          ? _fromScheme(
              SchemeExpressive(
                sourceColorHct: hct,
                isDark: dark,
                contrastLevel: contrast,
              ),
            )
          : _phoneScheme(hct, Variant.expressive, dark),
    MiuixThemePaletteStyle.rainbow => _fromScheme(
      SchemeRainbow(sourceColorHct: hct, isDark: dark, contrastLevel: contrast),
    ),
    MiuixThemePaletteStyle.fruitSalad => _fromScheme(
      SchemeFruitSalad(
        sourceColorHct: hct,
        isDark: dark,
        contrastLevel: contrast,
      ),
    ),
    MiuixThemePaletteStyle.monochrome => _fromScheme(
      SchemeMonochrome(
        sourceColorHct: hct,
        isDark: dark,
        contrastLevel: contrast,
      ),
    ),
    MiuixThemePaletteStyle.fidelity => _fromScheme(
      SchemeFidelity(
        sourceColorHct: hct,
        isDark: dark,
        contrastLevel: contrast,
      ),
    ),
    MiuixThemePaletteStyle.content => _fromScheme(
      SchemeContent(sourceColorHct: hct, isDark: dark, contrastLevel: contrast),
    ),
  };

  // MaterialDynamicColors 的角色是静态成员，直接类名访问。
  Color tone(TonalPalette palette, int light, int night) =>
      Color(palette.get(dark ? night : light));

  final primary = tone(scheme.primaryPalette, 42, 78);
  final onPrimary = tone(scheme.primaryPalette, 100, 14);
  final disabledPrimary = tone(scheme.neutralPalette, 90, 24);
  final disabledForeground = tone(scheme.neutralPalette, 72, 43);
  final onSurface = tone(scheme.neutralPalette, 10, 94);
  final surfaceContainer = tone(scheme.neutralPalette, 94, 15);
  final surfaceContainerHigh = tone(scheme.neutralPalette, 92, 17);
  final surfaceContainerHighest = tone(scheme.neutralPalette, 87, 22);
  final onSurfaceVariant = tone(scheme.neutralVariantPalette, 42, 77);

  return MiuixColors(
    isDynamicColor: true,
    primary: primary,
    onPrimary: onPrimary,
    primaryVariant: tone(scheme.primaryPalette, 36, 85),
    onPrimaryVariant: onPrimary,
    error: tone(scheme.errorPalette, 40, 80),
    onError: tone(scheme.errorPalette, 100, 20),
    errorContainer: tone(scheme.errorPalette, 92, 28),
    onErrorContainer: tone(scheme.errorPalette, 15, 94),
    disabledPrimary: disabledPrimary,
    disabledOnPrimary: disabledForeground,
    disabledPrimaryButton: disabledPrimary,
    disabledOnPrimaryButton: disabledForeground,
    disabledPrimarySlider: tone(scheme.neutralPalette, 83, 32),
    primaryContainer: tone(scheme.primaryPalette, 90, 32),
    onPrimaryContainer: tone(scheme.primaryPalette, 15, 94),
    secondary: tone(scheme.neutralVariantPalette, 88, 32),
    onSecondary: tone(scheme.neutralVariantPalette, 47, 78),
    secondaryVariant: surfaceContainerHigh,
    onSecondaryVariant: onSurface,
    disabledSecondary: tone(scheme.neutralPalette, 91, 21),
    disabledOnSecondary: disabledForeground,
    disabledSecondaryVariant: tone(scheme.neutralPalette, 95, 14),
    disabledOnSecondaryVariant: disabledForeground,
    secondaryContainer: tone(scheme.neutralPalette, 90, 25),
    onSecondaryContainer: tone(scheme.neutralPalette, 68, 50),
    secondaryContainerVariant: tone(scheme.secondaryPalette, 86, 35),
    onSecondaryContainerVariant: tone(scheme.secondaryPalette, 25, 90),
    tertiaryContainer: tone(scheme.tertiaryPalette, 91, 29),
    onTertiaryContainer: tone(scheme.tertiaryPalette, 22, 91),
    tertiaryContainerVariant: tone(scheme.tertiaryPalette, 86, 35),
    background: tone(scheme.neutralPalette, 98, 6),
    onBackground: onSurface,
    onBackgroundVariant: primary,
    surface: tone(scheme.neutralPalette, 97, 7),
    onSurface: onSurface,
    surfaceVariant: tone(scheme.neutralPalette, 89, 9),
    onSurfaceSecondary: onSurface.withValues(alpha: 0.8),
    onSurfaceVariantSummary: onSurface.withValues(alpha: 0.65),
    onSurfaceVariantActions: onSurface.withValues(alpha: 0.45),
    disabledOnSurface: disabledForeground,
    surfaceContainer: surfaceContainer,
    onSurfaceContainer: onSurface,
    onSurfaceContainerVariant: onSurfaceVariant,
    surfaceContainerHigh: surfaceContainerHigh,
    onSurfaceContainerHigh: onSurfaceVariant,
    surfaceContainerHighest: surfaceContainerHighest,
    onSurfaceContainerHighest: onSurface,
    outline: tone(scheme.neutralVariantPalette, 54, 57),
    dividerLine: tone(scheme.neutralPalette, 83, 25),
    windowDimming: const Color(0xff000000).withValues(alpha: dark ? 0.6 : 0.3),
    sliderKeyPoint: tone(
      scheme.neutralVariantPalette,
      65,
      55,
    ).withValues(alpha: 0.3),
    sliderKeyPointForeground: tone(scheme.primaryPalette, 70, 62),
    sliderBackground: onSurface.withValues(alpha: dark ? 0.15 : 0.06),
  );
}

/// 默认 Monet 配色：固定种子 `0xFF6750A4` + TonalSpot。
/// 对应 Kotlin `monetSystemColors`，也是所有非 Android 平台的 platformDynamicColors 回退。
MiuixColors miuixMonetSystemColors({
  required bool dark,
  MiuixColorSpec? colorSpec,
  MiuixThemePaletteStyle paletteStyle = MiuixThemePaletteStyle.tonalSpot,
}) => miuixColorsFromSeed(
  seed: const Color(0xFF6750A4),
  paletteStyle: paletteStyle,
  colorSpec: colorSpec,
  dark: dark,
);

/// 取 [Color] 的 ARGB int（0xAARRGGBB），供 MCU 的 [Hct.fromInt] 使用。
int _argbOf(Color c) {
  int ch(double v) => (v * 255.0).round().clamp(0, 255);
  return (ch(c.a) << 24) | (ch(c.r) << 16) | (ch(c.g) << 8) | ch(c.b);
}

// Adapted from Material Color Utilities, ColorSpec2025.java (PHONE).
// Copyright 2025 Google LLC. SPDX-License-Identifier: Apache-2.0
// Miuix selects its own role tones, so only palette construction is needed.
_Palettes _phoneScheme(Hct seed, Variant variant, bool dark) {
  final h = seed.hue;
  // Each upper bound is exclusive. A hue on a boundary belongs to the next band.
  double band(List<int> ends, List<double> values) {
    for (var i = 0; i < ends.length; i++) {
      if (h < ends[i]) return values[i];
    }
    return values.last;
  }

  double rotate(List<int> ends, List<double> offsets) =>
      (h + band(ends, offsets)) % 360;
  final errorHue = band(
    const [3, 13, 23, 33, 43, 153, 273],
    const [12, 22, 32, 12, 22, 32, 22, 12],
  );
  _Palettes build({
    required double primary,
    required TonalPalette secondary,
    required TonalPalette tertiary,
    required double neutralHue,
    required double neutral,
    required double multiplier,
    required double error,
  }) => (
    primaryPalette: TonalPalette.of(h, primary),
    secondaryPalette: secondary,
    tertiaryPalette: tertiary,
    neutralPalette: TonalPalette.of(neutralHue, neutral),
    neutralVariantPalette: TonalPalette.of(neutralHue, neutral * multiplier),
    errorPalette: TonalPalette.of(errorHue, error),
  );
  switch (variant) {
    case Variant.tonalSpot:
      return build(
        primary: dark ? 26 : 32,
        secondary: TonalPalette.of(h, 16),
        tertiary: TonalPalette.of(
          rotate(const [20, 71, 161, 333], const [-40, 48, -32, 40, -32]),
          28,
        ),
        neutralHue: h,
        neutral: 5,
        multiplier: 1.7,
        error: 60,
      );
    case Variant.neutral:
      final blue = h >= 250 && h < 270;
      return build(
        primary: blue ? 12 : 8,
        secondary: TonalPalette.of(h, blue ? 6 : 4),
        tertiary: TonalPalette.of(
          rotate(
            const [38, 105, 161, 204, 278, 333],
            const [-32, 26, 10, -39, 24, -15, -32],
          ),
          20,
        ),
        neutralHue: h,
        neutral: 1.4,
        multiplier: 2.2,
        error: 50,
      );
    case Variant.vibrant:
      final accent = rotate(
        const [38, 105, 140, 333],
        const [-14, 10, -14, 10, -14],
      );
      return build(
        primary: 74,
        secondary: TonalPalette.of(accent, 56),
        tertiary: TonalPalette.of(
          rotate(
            const [38, 71, 105, 140, 161, 253, 333],
            const [-72, 35, 24, -24, 62, 50, 62, -72],
          ),
          56,
        ),
        neutralHue: accent,
        neutral: 28,
        multiplier: 1.29,
        error: 80,
      );
    case Variant.expressive:
      const bands = [105, 140, 204, 253, 278, 300, 333];
      final neutralHue = rotate(
        const [71, 124, 253, 278, 300],
        const [10, 0, 10, 0, 10, 0],
      );
      final yellow = neutralHue >= 105 && neutralHue < 125;
      return build(
        primary: dark ? 36 : 48,
        secondary: TonalPalette.of(
          rotate(bands, const [-160, 155, -100, 96, -96, -156, -165, -160]),
          dark ? 16 : 24,
        ),
        tertiary: TonalPalette.of(
          rotate(bands, const [-165, 160, -105, 101, -101, -160, -170, -165]),
          48,
        ),
        neutralHue: neutralHue,
        neutral: dark ? (yellow ? 6 : 14) : 18,
        multiplier: yellow ? 1.6 : 2.3,
        error: 64,
      );
    default:
      throw ArgumentError.value(variant, 'variant');
  }
}

typedef _Palettes = ({
  TonalPalette primaryPalette,
  TonalPalette secondaryPalette,
  TonalPalette tertiaryPalette,
  TonalPalette neutralPalette,
  TonalPalette neutralVariantPalette,
  TonalPalette errorPalette,
});
_Palettes _fromScheme(DynamicScheme scheme) => (
  primaryPalette: scheme.primaryPalette,
  secondaryPalette: scheme.secondaryPalette,
  tertiaryPalette: scheme.tertiaryPalette,
  neutralPalette: scheme.neutralPalette,
  neutralVariantPalette: scheme.neutralVariantPalette,
  errorPalette: scheme.errorPalette,
);

// Adapted from Material Color Utilities SchemeCmf.java (Apache-2.0).
// Copyright 2026 Google LLC. Miuix passes one seed, so the primary and
// tertiary hues coincide and the error hue reduces to these bands.
_Palettes _cmfPalettes(Hct seed) {
  final h = seed.hue;
  final c = seed.chroma;
  final errorHue = switch (h) {
    <= 8 => 28.0,
    <= 24 => 32.0,
    <= 28 => 16.0,
    <= 32 => 20.0,
    <= 40 => 24.0,
    <= 152 => 32.0,
    <= 272 => 24.0,
    _ => 16.0,
  };
  final neutral = TonalPalette.of(h, c * .2);
  return (
    primaryPalette: TonalPalette.of(h, c),
    secondaryPalette: TonalPalette.of(h, c * .5),
    tertiaryPalette: TonalPalette.of(h, c * .75),
    neutralPalette: neutral,
    neutralVariantPalette: neutral,
    errorPalette: TonalPalette.of(errorHue, c < 50 ? 50 : c),
  );
}
