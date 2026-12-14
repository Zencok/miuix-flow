// Miuix Flutter 移植版 - Squircle 超椭圆圆角
// 源自 compose-miuix-ui/miuix-squircle 的 SquirclePath.kt。
// Copyright 2026, compose-miuix-ui contributors
// SPDX-License-Identifier: Apache-2.0

import 'dart:math' as math;

import 'package:flutter/painting.dart';

/// Squircle 共享默认常量。
class SquircleDefaults {
  SquircleDefaults._();

  /// 圆角瓦片尺寸相对 [cornerRadius] 的倍数。1.0=圆弧，1.1=连续圆角。
  static const double extension = 1.1;

  /// [extension] 的下限。
  static const double extensionMin = 1.0;

  /// [extension] 的上限。
  static const double extensionMax = 2.0;
}

/// 向 [path] 追加一个 squircle 圆角矩形。对应 Kotlin `Path.addSquircleRect`。
///
/// [width]/[height] 为像素尺寸，非正则不追加任何内容。
/// [cornerRadius] 会被夹到短边的一半。
/// [extension] 控制圆角瓦片相对 [cornerRadius] 的倍数，被夹到
/// [SquircleDefaults.extensionMin]..[SquircleDefaults.extensionMax]。
/// [enabled] 为 false 时退化为普通圆角矩形。
void addSquircleRect(
  Path path,
  double width,
  double height,
  double cornerRadius, {
  double extension = SquircleDefaults.extension,
  bool enabled = true,
}) {
  if (!(width > 0 && height > 0) || !width.isFinite || !height.isFinite) return;
  final bounds = Rect.fromLTWH(0, 0, width, height);
  if (!(cornerRadius > 0)) {
    path.addRect(bounds);
    return;
  }
  final radius = math.min(cornerRadius, bounds.shortestSide / 2);
  final scale = extension.isNaN
      ? SquircleDefaults.extension
      : extension.clamp(
          SquircleDefaults.extensionMin,
          SquircleDefaults.extensionMax,
        );
  if (!enabled || scale == 1) {
    path.addRRect(RRect.fromRectAndRadius(bounds, Radius.circular(radius)));
    return;
  }

  // Leave half the space between each circular tangent and its edge midpoint.
  // The short axis of a capsule keeps exponent 2 for a curved tip.
  double span(double size) => math.min(radius * scale, (radius + size / 2) / 2);
  final x = span(width);
  final y = span(height);
  // Both terms of the implicit contour equal 1/2 on the circular diagonal.
  final inset = radius * (1 - 1 / math.sqrt2);
  double exponent(double extent) =>
      extent == radius ? 2.0 : math.log(.5) / math.log(1 - inset / extent);
  final ex = exponent(x);
  final ey = x == y ? ex : exponent(y);
  final horizontal = _cornerHalf(ex, ey);
  final vertical = x == y ? horizontal : _cornerHalf(ey, ex);

  void corner(
    double cx,
    double cy,
    double dx,
    double dy,
    bool horizontalFirst,
  ) {
    void half(List<Offset> points, bool alongX, bool reverse) {
      Offset map(int index) {
        final p = points[reverse ? points.length - 1 - index : index];
        return Offset(
          cx + dx * (alongX ? p.dx : p.dy),
          cy + dy * (alongX ? p.dy : p.dx),
        );
      }

      for (var i = 1; i < points.length; i += 3) {
        final a = map(i);
        final b = map(i + 1);
        final c = map(i + 2);
        path.cubicTo(a.dx, a.dy, b.dx, b.dy, c.dx, c.dy);
      }
    }

    if (horizontalFirst) {
      half(horizontal, true, false);
      half(vertical, false, true);
    } else {
      half(vertical, false, false);
      half(horizontal, true, true);
    }
  }

  path.moveTo(x, 0);
  path.lineTo(width - x, 0);
  corner(width - x, y, x, -y, true);
  path.lineTo(width, height - y);
  corner(width - x, height - y, x, y, false);
  path.lineTo(x, height);
  corner(x, height - y, -x, y, true);
  path.lineTo(0, y);
  corner(x, y, -x, -y, false);
  path.close();
}

// Cubic Hermite samples of q^e + v^other = 1 from edge to diagonal.
// Mirror the same control points for all four corners.
List<Offset> _cornerHalf(double e, double other) {
  final end = math.pow(.5, 1 / e).toDouble();
  final first = end * .2 * (e - 2).clamp(0.0, 1.0);
  final points = <Offset>[const Offset(0, 1)];
  var q = 0.0;
  var v = 1.0;
  var slope = 0.0;
  for (var i = first > 0 ? 0 : 1; i <= 3; i++) {
    final next = first + (end - first) * i / 3;
    final height = math.pow(1 - math.pow(next, e), 1 / other).toDouble();
    final derivative =
        -e * math.pow(next, e - 1) / (other * math.pow(height, other - 1));
    final handle = (next - q) / 3;
    // Keep both handles on the straight edge for zero initial curvature.
    points.add(Offset(q + handle, v + handle * slope));
    points.add(
      Offset(next - handle, q == 0 && e > 2 ? v : height - handle * derivative),
    );
    points.add(Offset(next, height));
    q = next;
    v = height;
    slope = derivative;
  }
  return points;
}

/// 一个 [ShapeBorder]，轮廓为 squircle。可直接用于 [ShapeDecoration]、
/// [PhysicalShape]、[Material] 等。
class MiuixSquircleBorder extends ShapeBorder {
  const MiuixSquircleBorder({
    this.cornerRadius = 0.0,
    this.extension = SquircleDefaults.extension,
    this.enabled = true,
    this.side = BorderSide.none,
  });

  /// 圆角半径（逻辑像素）。
  final double cornerRadius;

  /// 圆角瓦片倍数，默认 1.1。
  final double extension;

  /// 是否启用 squircle；false 则退化为普通圆角。
  final bool enabled;

  /// 边框。
  final BorderSide side;

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.all(side.width);

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) {
    return Path()..addRect(rect);
  }

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) {
    final path = Path();
    addSquircleRect(
      path,
      rect.width,
      rect.height,
      cornerRadius,
      extension: extension,
      enabled: enabled,
    );
    return path.shift(rect.topLeft);
  }

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    if (side == BorderSide.none) return;
    final path = getOuterPath(rect, textDirection: textDirection);
    canvas.drawPath(path, side.toPaint());
  }

  @override
  ShapeBorder scale(double t) {
    return MiuixSquircleBorder(
      cornerRadius: cornerRadius * t,
      extension: extension,
      enabled: enabled,
      side: side.scale(t),
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is MiuixSquircleBorder &&
        other.cornerRadius == cornerRadius &&
        other.extension == extension &&
        other.enabled == enabled &&
        other.side == side;
  }

  @override
  int get hashCode => Object.hash(cornerRadius, extension, enabled, side);
}
