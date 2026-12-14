import 'dart:math' as math;

import 'package:flutter/painting.dart';
import 'package:miuix_flow/miuix_flow.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final vertical in [false, true]) {
    test(
      'capsule preserves radius and smooths shoulders (vertical=$vertical)',
      () {
        final width = vertical ? 101.0 : 241.0;
        final height = vertical ? 241.0 : 101.0;
        Path capsule(double scale) => Path()
          ..addPath(
            MiuixSquircleBorder(
              cornerRadius: 51,
              extension: scale,
            ).getOuterPath(Rect.fromLTWH(0, 0, width, height)),
            Offset.zero,
          );
        final diagonal = 50.5 * (1 - 1 / math.sqrt2);
        for (final scale in [1.0, 1.1, 2.0]) {
          final path = capsule(scale);
          expect(path.computeMetrics().single.isClosed, isTrue);
          for (final x in [0.0, width]) {
            for (final y in [0.0, height]) {
              bool inside(double d) =>
                  path.contains(Offset((x - d).abs(), (y - d).abs()));
              expect(inside(diagonal - .1), isFalse);
              expect(inside(diagonal + .1), isTrue);
            }
          }
        }
        final shoulder = vertical
            ? const Offset(4.8, 29.5)
            : const Offset(29.5, 4.8);
        expect(capsule(1).contains(shoulder), isTrue);
        expect(capsule(1.1).contains(shoulder), isFalse);
      },
    );
  }
}
