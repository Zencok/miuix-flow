import 'package:flutter/widgets.dart';
import 'package:miuix_flow/layout.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const colors = MiuixProgressIndicatorColors(
    foregroundColor: Color(0xff000000),
    disabledForegroundColor: Color(0xff888888),
    backgroundColor: Color(0xffffffff),
  );

  for (final linear in [true, false]) {
    testWidgets(
      'live ${linear ? "linear" : "circular"} progress follows only the current source',
      (tester) async {
        final first = _ProgressSource(-1);
        final second = _ProgressSource(1.5);
        addTearDown(first.dispose);
        addTearDown(second.dispose);
        Widget host(ValueNotifier<double> source) => Directionality(
          textDirection: TextDirection.ltr,
          child: Center(
            child: linear
                ? MiuixLinearProgressIndicator.listenable(
                    progress: source,
                    colors: colors,
                    height: 8,
                  )
                : MiuixCircularProgressIndicator.listenable(
                    progress: source,
                    colors: colors,
                    size: 42,
                  ),
          ),
        );
        String? percentage() => tester
            .widget<Semantics>(find.byType(Semantics).last)
            .properties
            .value;
        await tester.pumpWidget(host(first));
        expect(percentage(), '0%');
        expect(
          tester.getSize(find.byType(CustomPaint).last).height,
          linear ? 8 : 42,
        );
        final initial = tester
            .widget<CustomPaint>(find.byType(CustomPaint).last)
            .painter!;
        first.value = .375;
        await tester.pump();
        expect(percentage(), '38%');
        expect(
          tester
              .widget<CustomPaint>(find.byType(CustomPaint).last)
              .painter!
              .shouldRepaint(initial),
          isTrue,
        );
        await tester.pumpWidget(host(second));
        expect(first.observed, isFalse);
        expect(percentage(), '100%');
        second.value = .25;
        await tester.pump();
        expect(percentage(), '25%');
        expect(tester.binding.transientCallbackCount, 0);
        await tester.pumpWidget(const SizedBox());
        expect(second.observed, isFalse);
      },
    );
  }
}

class _ProgressSource extends ValueNotifier<double> {
  _ProgressSource(super.value);
  bool get observed => hasListeners;
}
