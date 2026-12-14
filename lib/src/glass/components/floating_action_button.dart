// Adapted from compose-miuix-ui contributors, GlassFloatingActionButton.kt (2026).
// SPDX-License-Identifier: Apache-2.0
import 'package:flutter/material.dart';

import '../../blur/backdrop.dart';
import '../../foundation/content_color.dart';
import '../internal/animation.dart';
import '../motion.dart';
import '../decoration.dart';
import '../material.dart';
import '../shape.dart';
import '../style.dart';
import '../../theme/theme.dart';
import 'glass.dart';

class MiuixGlassFloatingActionButton extends StatefulWidget {
  const MiuixGlassFloatingActionButton({
    super.key,
    required this.child,
    required this.onPressed,
    this.size = 56,
    this.semanticLabel,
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
  final VoidCallback onPressed;
  final double size;
  final String? semanticLabel;
  @override
  State<MiuixGlassFloatingActionButton> createState() =>
      _MiuixGlassFloatingActionButtonState();
}

class _MiuixGlassFloatingActionButtonState
    extends State<MiuixGlassFloatingActionButton> {
  bool _pressed = false;
  static final _down = MiuixGlassMotion.springOf(1, .15);
  static final _up = MiuixGlassMotion.springOf(1, .3);
  @override
  Widget build(BuildContext context) {
    final colors = MiuixTheme.of(context).colors;
    final dark = colors.background.computeLuminance() < .5;
    final base = MiuixGlassMaterials.puredThinGlass(dark);
    final shape =
        widget.shape ?? MiuixGlassShape(cornerRadius: widget.size / 2);
    return Semantics(
      button: true,
      label: widget.semanticLabel,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          customBorder: shape,
          onTap: widget.onPressed,
          onHighlightChanged: (value) => setState(() => _pressed = value),
          splashFactory: NoSplash.splashFactory,
          highlightColor: Colors.transparent,
          child: GlassSpringBuilder(
            value: _pressed ? 0.9 : 1,
            spring: _pressed ? _down : _up,
            builder: (context, scale, child) =>
                Transform.scale(scale: scale, child: child),
            child: SizedBox.square(
              dimension: widget.size,
              child: Stack(
                clipBehavior: Clip.none,
                fit: StackFit.expand,
                children: [
                  MiuixGlassPanel(
                    backdrop: widget.backdrop,
                    style: widget.style,
                    shape: shape,
                    material:
                        widget.material ??
                        MiuixGlassMaterial(
                          blurRadius: base.blurRadius,
                          first: base.first,
                          second: base.second,
                          third: MiuixGlassColorLayer(
                            colors.primary.withValues(alpha: .92),
                            MiuixGlassColorBlendMode.srcOver,
                          ),
                        ),
                    alpha: widget.surfaceAlpha.clamp(0.0, 1.0),
                    fill: widget.fill ?? colors.primary,
                    stroke: widget.showStroke
                        ? (widget.stroke ?? MiuixGlassStrokes.small(dark))
                        : null,
                    shadow: widget.shadow,
                    shading: false,
                    child: const SizedBox.expand(),
                  ),
                  if (_pressed)
                    DecoratedBox(
                      decoration: ShapeDecoration(
                        shape: shape,
                        color: dark
                            ? Colors.white.withValues(alpha: .14)
                            : Colors.black.withValues(alpha: .1),
                      ),
                    ),
                  Center(
                    child: Opacity(
                      opacity: _pressed ? 0.6 : 1,
                      child: MiuixContentColor(
                        color: colors.onPrimary,
                        child: IconTheme.merge(
                          data: IconThemeData(
                            color: colors.onPrimary,
                            size: 24,
                          ),
                          child: widget.child,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
