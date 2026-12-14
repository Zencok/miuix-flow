import 'package:flutter/material.dart';
import 'package:miuix_flow/miuix_flow.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'glass actions clip content and press feedback to smooth corners',
    (tester) async {
      var taps = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: MiuixTheme(
            data: MiuixThemeData.light(),
            child: Column(
              children: [
                MiuixGlassDialogButton(
                  cornerRadius: 12,
                  onPressed: () => taps++,
                  child: const Text('Confirm'),
                ),
                MiuixGlassPopupItem(text: 'Open', onPressed: () => taps++),
              ],
            ),
          ),
        ),
      );
      for (final (type, radius) in [
        (MiuixGlassDialogButton, 12.0),
        (MiuixGlassPopupItem, 15.0),
      ]) {
        final action = find.byType(type);
        final gesture = await tester.startGesture(tester.getCenter(action));
        await tester.pump(const Duration(milliseconds: 150));
        final clip = tester.widget<ClipPath>(
          find.descendant(of: action, matching: find.byType(ClipPath)),
        );
        expect(
          (clip.clipper! as ShapeBorderClipper).shape,
          MiuixSquircleBorder(cornerRadius: radius),
        );
        await gesture.up();
        await tester.pumpAndSettle();
      }
      expect(taps, 2);
    },
  );
}
