// Copyright 2025, compose-miuix-ui contributors
// SPDX-License-Identifier: Apache-2.0

import 'spring_utils.dart';

/// Single-axis OverscrollFactory motion in physical pixels, using finger signs.
/// Only the presentation layer rounds [offset].
class OverscrollMotion {
  static const _threshold = 1.0;
  final _spring = MiuixSpringEngine();
  double _raw = 0;
  double _offset = 0;
  bool _rebounding = false;

  double range = 0;
  double get offset => _offset;
  bool get rebounding => _rebounding;

  void reset() {
    _raw = 0;
    _offset = 0;
    _rebounding = false;
  }

  void _takeOver() {
    if (!_rebounding) return;
    _raw = _offset.sign * obtainTouchDistance(_offset, range);
    _rebounding = false;
  }

  /// Apply the delta left over after scrolling the content.
  void drag(double delta) {
    if (delta == 0 || range <= 0) return;
    _takeOver();
    _raw = (_raw + delta).clamp(-range, range);
    _offset = _raw.sign * obtainDampingDistance(_raw.abs() / range, range);
  }

  /// Return the part of a finger delta available for content scrolling.
  double unwind(double delta) {
    if (delta == 0) return 0;
    _takeOver();
    if (_offset.abs() <= _threshold || delta.sign == _raw.sign) return delta;
    if (delta.abs() >= _raw.abs()) {
      final remaining = delta + _raw;
      reset();
      return remaining;
    }
    drag(delta);
    return 0;
  }

  /// Return the velocity available to the content fling.
  double release(double velocity) {
    if (_offset.abs() <= _threshold) {
      reset();
      return velocity;
    }
    _start(velocity);
    return velocity.sign == _offset.sign ? 0 : velocity / 2.13333;
  }

  void impact(double remainingVelocity) => _start(remainingVelocity / 1.53333);

  void _start(double velocity) {
    if (_offset.abs() <= _threshold && velocity == 0) {
      reset();
      return;
    }
    _spring.start(
      startValue: _offset,
      targetValue: 0,
      initialVelocity: velocity,
    );
    _rebounding = true;
  }

  void step(double seconds) {
    if (!_rebounding || seconds <= 0) return;
    if (_spring.step(seconds)) {
      reset();
    } else {
      _offset = _spring.currentPosition;
    }
  }
}
