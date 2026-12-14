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
}

/// 从种子色生成整套 miuix 配色。对应 Kotlin `colorsFromSeed`。
/// Map HCT palettes directly to the Miuix tones, retaining translucent overlays.
/// The current color utility implements Spec 2021 for all supported styles.
MiuixColors miuixColorsFromSeed({
  required Color seed,
  MiuixThemePaletteStyle paletteStyle = MiuixThemePaletteStyle.tonalSpot,
  required bool dark,
}) {
  final Hct hct = Hct.fromInt(_argbOf(seed));
  const double contrast = 0.0;

  final DynamicScheme scheme = switch (paletteStyle) {
    MiuixThemePaletteStyle.tonalSpot => SchemeTonalSpot(
      sourceColorHct: hct,
      isDark: dark,
      contrastLevel: contrast,
    ),
    MiuixThemePaletteStyle.neutral => SchemeNeutral(
      sourceColorHct: hct,
      isDark: dark,
      contrastLevel: contrast,
    ),
    MiuixThemePaletteStyle.vibrant => SchemeVibrant(
      sourceColorHct: hct,
      isDark: dark,
      contrastLevel: contrast,
    ),
    MiuixThemePaletteStyle.expressive => SchemeExpressive(
      sourceColorHct: hct,
      isDark: dark,
      contrastLevel: contrast,
    ),
    MiuixThemePaletteStyle.rainbow => SchemeRainbow(
      sourceColorHct: hct,
      isDark: dark,
      contrastLevel: contrast,
    ),
    MiuixThemePaletteStyle.fruitSalad => SchemeFruitSalad(
      sourceColorHct: hct,
      isDark: dark,
      contrastLevel: contrast,
    ),
    MiuixThemePaletteStyle.monochrome => SchemeMonochrome(
      sourceColorHct: hct,
      isDark: dark,
      contrastLevel: contrast,
    ),
    MiuixThemePaletteStyle.fidelity => SchemeFidelity(
      sourceColorHct: hct,
      isDark: dark,
      contrastLevel: contrast,
    ),
    MiuixThemePaletteStyle.content => SchemeContent(
      sourceColorHct: hct,
      isDark: dark,
      contrastLevel: contrast,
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

/// 默认 Monet 配色：固定种子 `0xFF6750A4` + TonalSpot + Spec2021。
/// 对应 Kotlin `monetSystemColors`，也是所有非 Android 平台的 platformDynamicColors 回退。
MiuixColors miuixMonetSystemColors({required bool dark}) => miuixColorsFromSeed(
  seed: const Color(0xFF6750A4),
  paletteStyle: MiuixThemePaletteStyle.tonalSpot,
  dark: dark,
);

/// 取 [Color] 的 ARGB int（0xAARRGGBB），供 MCU 的 [Hct.fromInt] 使用。
int _argbOf(Color c) {
  int ch(double v) => (v * 255.0).round().clamp(0, 255);
  return (ch(c.a) << 24) | (ch(c.r) << 16) | (ch(c.g) << 8) | ch(c.b);
}
