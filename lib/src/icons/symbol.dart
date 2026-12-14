// Copyright 2026, compose-miuix-ui contributors
// SPDX-License-Identifier: Apache-2.0

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'icon.dart';
import 'variable_symbol.dart';

/// Draws a continuously weighted symbol in a square box.
///
/// Without [tint], uses the symbol's native color or black. Provide
/// [contentDescription] for meaningful images and omit it for decorative ones.
class MiuixSymbol extends StatefulWidget {
  const MiuixSymbol({
    super.key,
    required this.symbol,
    this.contentDescription,
    this.size = MiuixIconDefaults.defaultSize,
    this.weight,
    this.tint,
    this.weightAnimation,
    this.tintAnimation,
  }) : assert(size >= 0);

  final MiuixVariableSymbol symbol;
  final String? contentDescription;
  final double size;
  final double? weight;
  final Color? tint;

  /// Overrides [weight] at paint time without rebuilding the widget.
  final ValueListenable<double>? weightAnimation;

  /// A non-null animated color overrides [tint] at paint time.
  final ValueListenable<Color?>? tintAnimation;

  @override
  State<MiuixSymbol> createState() => _MiuixSymbolState();
}

class _MiuixSymbolState extends State<MiuixSymbol> {
  final _cache = _SymbolCache();

  @override
  Widget build(BuildContext context) {
    final image = CustomPaint(
      size: Size.square(widget.size),
      painter: _SymbolPainter(widget, _cache),
    );
    if (widget.contentDescription == null) return image;
    return Semantics(
      image: true,
      label: widget.contentDescription,
      child: image,
    );
  }
}

class _SymbolCache {
  MiuixVariableSymbol? symbol;
  Size? size;
  double? weight;
  late Path path;
}

class _SymbolPainter extends CustomPainter {
  _SymbolPainter(this.config, this.cache)
    : super(
        repaint: Listenable.merge([
          config.weightAnimation,
          config.tintAnimation,
        ]),
      );

  final MiuixSymbol config;
  final _SymbolCache cache;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final symbol = config.symbol;
    final weight = symbol.clampWeight(
      config.weightAnimation?.value ?? config.weight ?? symbol.defaultWeight,
    );
    if (cache.symbol != symbol ||
        cache.size != size ||
        cache.weight != weight) {
      cache.path = symbol.pathAt(weight, size);
      cache.symbol = symbol;
      cache.size = size;
      cache.weight = weight;
    }
    final tint = config.tintAnimation?.value ?? config.tint;
    final color = identical(tint, kMiuixTintUnspecified) ? null : tint;
    canvas.drawPath(
      cache.path,
      Paint()..color = color ?? symbol.defaultColor ?? const Color(0xff000000),
    );
  }

  @override
  bool shouldRepaint(_SymbolPainter oldDelegate) {
    final old = oldDelegate.config;
    return config.symbol != old.symbol ||
        config.weight != old.weight ||
        config.tint != old.tint ||
        config.weightAnimation != old.weightAnimation ||
        config.tintAnimation != old.tintAnimation;
  }
}
