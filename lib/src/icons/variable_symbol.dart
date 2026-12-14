// Adapted from VariableSymbol.kt and SymbolOutline.kt.
// Copyright 2026, compose-miuix-ui contributors
// SPDX-License-Identifier: Apache-2.0
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import '../foundation/vector_icon.dart';

abstract final class MiuixSymbolWeights {
  static const double min = 150,
      light = 250,
      normal = 305,
      regular = 330,
      medium = 430,
      demibold = 500,
      max = 700;
}

enum MiuixSymbolCategory { core, content, layout }

/// A variable outline with a regular master and two sets of coordinate deltas.
class MiuixVariableSymbol {
  const MiuixVariableSymbol({
    required this.name,
    required this.category,
    required String encodedData,
    this.advanceWidth = 1330,
    this.advanceWidthDeltaMin = 0,
    this.advanceWidthDeltaMax = 0,
    this.ascent = 1040,
    this.descent = -290,
    this.defaultColor,
    this.minWeight = MiuixSymbolWeights.min,
    this.defaultWeight = MiuixSymbolWeights.regular,
    this.maxWeight = MiuixSymbolWeights.max,
  }) : assert(ascent > descent),
       assert(advanceWidth > 0),
       assert(minWeight <= defaultWeight && defaultWeight <= maxWeight),
       _encoded = encodedData;

  final String name, _encoded;
  final MiuixSymbolCategory category;
  final int advanceWidth,
      advanceWidthDeltaMin,
      advanceWidthDeltaMax,
      ascent,
      descent;
  final Color? defaultColor;
  final double minWeight, defaultWeight, maxWeight;
  int get emHeight => ascent - descent;
  double get widthRatio => advanceWidth / emHeight;

  // A weak key lets custom symbols be collected. The catalog decodes on demand.
  static final _outlines = Expando<_Outline>();

  double clampWeight(double weight) =>
      weight.isNaN ? defaultWeight : weight.clamp(minWeight, maxWeight);

  double _factor(double weight) {
    final w = clampWeight(weight);
    if (w < defaultWeight) {
      return (w - defaultWeight) / (defaultWeight - minWeight);
    }
    if (w > defaultWeight) {
      return (w - defaultWeight) / (maxWeight - defaultWeight);
    }
    return 0;
  }

  double advanceWidthAt(double weight) {
    final f = _factor(weight);
    return advanceWidth +
        f.abs() * (f < 0 ? advanceWidthDeltaMin : advanceWidthDeltaMax);
  }

  /// Freeze a weight for controls that accept a static vector icon.
  MiuixVectorIcon toVectorIcon({double? weight, double defaultSize = 24}) {
    assert(defaultSize.isFinite && defaultSize >= 0);
    final w = clampWeight(weight ?? defaultWeight);
    final viewport = Size(
      math.max(1.0, advanceWidthAt(w)),
      emHeight.toDouble(),
    );
    final outline = pathAt(w, viewport);
    return MiuixVectorIcon(
      name: '$name@${w.toInt()}',
      viewport: viewport,
      intrinsicSize: Size(defaultSize * viewport.aspectRatio, defaultSize),
      paths: List.unmodifiable([
        MiuixVectorPath(
          build: () => Path.from(outline),
          color: defaultColor ?? const Color(0xff000000),
        ),
      ]),
    );
  }

  /// Fit the glyph's em box without stretching. Each call returns an owned path.
  Path pathAt(double weight, Size size) {
    final path = Path();
    if (size.isEmpty || !size.isFinite) return path;
    final data = _outlines[this] ??= _Outline.decode(_encoded);
    final width = math.max(1.0, advanceWidthAt(weight));
    final scale = math.min(size.width / width, size.height / emHeight);
    final dx = (size.width - width * scale) / 2;
    final dy = (size.height - emHeight * scale) / 2 + ascent * scale;
    final f = _factor(weight);
    final delta = f < 0 ? 2 : 4;
    final amount = f.abs();
    final coords = data.coords;
    double value(int i) => coords[i] + coords[i + delta] * amount;
    double x(int i) => dx + scale * value(i * 6);
    double y(int i) => dy - scale * value(i * 6 + 1);
    var start = 0;
    for (final end in data.ends) {
      var first = start, last = end;
      start = end + 1;
      if (first >= last) continue;
      final double sx, sy;
      if (data.onCurve(first)) {
        sx = x(first);
        sy = y(first);
        first++;
      } else if (data.onCurve(last)) {
        sx = x(last);
        sy = y(last);
        last--;
      } else {
        sx = (x(first) + x(last)) / 2;
        sy = (y(first) + y(last)) / 2;
      }
      path.moveTo(sx, sy);
      double? controlX;
      var controlY = 0.0;
      for (var i = first; i <= last; i++) {
        final px = x(i), py = y(i);
        if (data.onCurve(i)) {
          if (controlX == null) {
            path.lineTo(px, py);
          } else {
            path.quadraticBezierTo(controlX, controlY, px, py);
            controlX = null;
          }
        } else {
          // Consecutive off-curve controls imply an on-curve midpoint.
          if (controlX != null) {
            path.quadraticBezierTo(
              controlX,
              controlY,
              (controlX + px) / 2,
              (controlY + py) / 2,
            );
          }
          controlX = px;
          controlY = py;
        }
      }
      if (controlX != null) path.quadraticBezierTo(controlX, controlY, sx, sy);
      path.close();
    }
    return path;
  }
}

class _Outline {
  _Outline(this.ends, this.flags, this.coords);
  final Uint32List ends;
  final Uint8List flags;
  final Int16List coords;
  bool onCurve(int i) => flags[i >> 3] & (1 << (i & 7)) != 0;

  factory _Outline.decode(String encoded) {
    final bytes = _decode91(encoded);
    var pos = 0;
    int read() {
      var value = 0;
      for (var shift = 0; shift <= 28 && pos < bytes.length; shift += 7) {
        final b = bytes[pos++];
        value |= (b & 127) << shift;
        if (b < 128) return value;
      }
      throw const FormatException('Invalid symbol integer');
    }

    int signed() {
      final u = read();
      return (u >> 1) ^ -(u & 1);
    }

    final contours = read(), points = read();
    final flagCount = (points + 7) >> 3;
    // Every point needs at least six one-byte coordinates.
    if (contours > points ||
        contours + flagCount + points * 6 > bytes.length - pos) {
      throw const FormatException('Invalid symbol dimensions');
    }
    final ends = Uint32List(contours);
    var next = 0;
    for (var i = 0; i < contours; i++) {
      final length = read();
      next += length;
      if (length == 0 || next > points) {
        throw const FormatException('Invalid contour');
      }
      ends[i] = next - 1;
    }
    if (next != points || pos + flagCount > bytes.length) {
      throw const FormatException('Incomplete symbol');
    }
    final flags = Uint8List.sublistView(bytes, pos, pos + flagCount);
    pos += flagCount;
    final coords = Int16List(points * 6);
    var x = 0, y = 0;
    for (var i = 0; i < coords.length; i += 6) {
      coords[i] = x += signed();
      coords[i + 1] = y += signed();
    }
    for (final delta in [2, 4]) {
      for (var i = delta; i < coords.length; i += 6) {
        coords[i] = signed();
        coords[i + 1] = signed();
      }
    }
    if (pos != bytes.length) {
      throw const FormatException('Unexpected symbol data');
    }
    return _Outline(ends, flags, coords);
  }
}

const _alphabet =
    "!#%&'()*+,-./0123456789:;<=>?@ABCDEFGHIJKLMNOPQRSTUVWXYZ[]^_`abcdefghijklmnopqrstuvwxyz{|}~";
final _digits = {
  for (var i = 0; i < _alphabet.length; i++) _alphabet.codeUnitAt(i): i,
};

Uint8List _decode91(String input) {
  final out = Uint8List(input.length);
  var count = 0, pending = -1, bits = 0, buffer = 0;
  for (final code in input.codeUnits) {
    final digit = _digits[code];
    if (digit == null) continue;
    if (pending < 0) {
      pending = digit;
      continue;
    }
    final pair = pending + 91 * digit;
    pending = -1;
    buffer |= pair << bits;
    bits += (pair & 8191) > 88 ? 13 : 14;
    while (bits >= 8) {
      out[count++] = buffer & 255;
      buffer >>= 8;
      bits -= 8;
    }
  }
  if (pending >= 0) out[count++] = (buffer | (pending << bits)) & 255;
  return Uint8List.sublistView(out, 0, count);
}
