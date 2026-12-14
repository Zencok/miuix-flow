// Adapted from compose-miuix-ui contributors, GlassFloatingToolbar.kt (2026).
// SPDX-License-Identifier: Apache-2.0
import 'package:flutter/material.dart';

import '../../blur/backdrop.dart';

import '../decoration.dart';
import '../material.dart';
import '../shape.dart';
import '../style.dart';
import '../../theme/theme.dart';
import 'glass.dart';

class MiuixGlassFloatingToolbar extends StatelessWidget {
  const MiuixGlassFloatingToolbar({
    super.key,
    required this.child,
    this.cornerRadius = 50,
    this.outsidePadding = const EdgeInsets.symmetric(
      horizontal: 12,
      vertical: 8,
    ),
    this.backdrop,
    this.style,
    this.material,
    this.shape,
    this.surfaceAlpha = 1,
    this.fill,
    this.stroke,
    this.showStroke = true,
    this.shadow = MiuixGlassShadows.regular,
  });
  final Widget child;
  final MiuixBackdrop? backdrop;
  final MiuixGlassStyle? style;
  final MiuixGlassMaterial? material;
  final MiuixGlassShape? shape;
  final double surfaceAlpha;
  final Color? fill;
  final MiuixGlassStroke? stroke;
  final bool showStroke;
  final MiuixGlassShadow? shadow;
  final double cornerRadius;
  final EdgeInsetsGeometry outsidePadding;
  @override
  Widget build(BuildContext context) {
    final colors = MiuixTheme.of(context).colors;
    final dark = colors.background.computeLuminance() < .5;
    final base = MiuixGlassMaterials.puredThinGlass(dark);
    return Padding(
      padding: outsidePadding,
      child: MiuixGlassPanel(
        backdrop: backdrop,
        style: style,
        shape: shape ?? MiuixGlassShape(cornerRadius: cornerRadius),
        material: material ?? base,
        alpha: surfaceAlpha.clamp(0.0, 1.0),
        fill: fill ?? colors.surfaceContainer,
        stroke: showStroke
            ? (stroke ?? MiuixGlassStrokes.forTheme(dark))
            : null,
        shadow: shadow,
        shading: false,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          excludeFromSemantics: true,
          onTap: () {},
          child: child,
        ),
      ),
    );
  }
}
