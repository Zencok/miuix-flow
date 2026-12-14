import 'package:miuix_flow/src/foundation/overscroll_motion.dart';
import 'package:miuix_flow/src/foundation/spring_utils.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late OverscrollMotion motion;
  setUp(() => motion = OverscrollMotion()..range = 900);

  for (final sign in [-1.0, 1.0]) {
    test(
      'drag clamps raw distance and returns only excess reversal ($sign)',
      () {
        motion.drag(sign * 1200);
        expect(motion.offset, closeTo(sign * 300, 1e-8));
        expect(motion.unwind(sign * 10), sign * 10);
        expect(motion.unwind(-sign * 450), 0);
        expect(motion.offset, closeTo(sign * 262.5, 1e-8));
        expect(motion.unwind(-sign * 470), -sign * 20);
        expect(motion.offset, 0);
      },
    );

    test('release absorbs outward and attenuates inward velocity ($sign)', () {
      expect(motion.release(sign * 900), sign * 900);
      expect(motion.rebounding, isFalse);
      motion.drag(sign * 90);
      final before = motion.offset.abs();
      expect(motion.release(sign * 900), 0);
      motion.step(.016);
      expect(motion.offset.abs(), greaterThan(before));
      expect(motion.release(-sign * 900), -sign * 900 / 2.13333);
      for (var i = 0; i < 120; i++) {
        motion.step(.016);
      }
      expect(motion.rebounding, isFalse);
      expect(motion.offset, 0);
    });
  }

  test(
    'post-fling impact uses attenuated velocity and regrab restores raw drag',
    () {
      motion.impact(1533.33);
      motion.step(.016);
      expect(
        motion.offset,
        closeTo(16 * (1 - 10 * 3.141592653589793 * .016), 1e-8),
      );
      final raw = obtainTouchDistance(motion.offset, motion.range);
      expect(motion.unwind(-2), 0);
      expect(motion.rebounding, isFalse);
      motion.step(.016);
      expect(motion.unwind(-raw), closeTo(-2, 1e-8));
    },
  );

  test(
    'stationary release settles and tiny offsets preserve content velocity',
    () {
      motion.drag(1);
      expect(motion.release(200), 200);
      expect(motion.offset, 0);
      motion.drag(100);
      motion.release(0);
      expect(motion.rebounding, isTrue);
      motion.reset();
      motion.step(.016);
      expect(motion.rebounding, isFalse);
      expect(motion.offset, 0);
    },
  );
}
