// SPDX-License-Identifier: Apache-2.0

import 'package:flutter/widgets.dart';
import 'package:miuix_flow/icons.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final symbol = MiuixIcons.symbol.infoFill;

  testWidgets('defaults to a 24px image when described', (tester) async {
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Center(
          child: MiuixSymbol(symbol: symbol, contentDescription: 'Info'),
        ),
      ),
    );
    expect(tester.getSize(find.byType(MiuixSymbol)), const Size.square(24));
    expect(
      tester.getSemantics(find.bySemanticsLabel('Info')),
      matchesSemantics(
        label: 'Info',
        isImage: true,
        textDirection: TextDirection.ltr,
      ),
    );
    expect(
      find.byType(CustomPaint),
      paints..path(color: symbol.defaultColor ?? const Color(0xff000000)),
    );
  });

  testWidgets('animated tint and weight repaint without rebuilding', (
    tester,
  ) async {
    final symbol = _CountingSymbol();
    final weight = ValueNotifier<double>(345.25);
    final tint = ValueNotifier<Color?>(const Color(0xff0000ff));
    addTearDown(weight.dispose);
    addTearDown(tint.dispose);
    await tester.pumpWidget(
      Center(
        child: MiuixSymbol(
          symbol: symbol,
          size: 32,
          weightAnimation: weight,
          tintAnimation: tint,
        ),
      ),
    );
    final paint = find.byType(CustomPaint);
    final before = tester.widget<CustomPaint>(paint);
    expect(tester.getSize(paint), const Size.square(32));
    expect(paint, paints..path(color: const Color(0xff0000ff)));
    expect(symbol.weights, [345.25]);
    weight.value = 900;
    await tester.pump();
    expect(symbol.weights, [345.25, symbol.maxWeight]);
    tint.value = const Color(0xffff0000);
    await tester.pump();
    expect(tester.widget<CustomPaint>(paint), same(before));
    expect(paint, paints..path(color: const Color(0xffff0000)));
    expect(symbol.weights, [345.25, symbol.maxWeight]);
  });
}

class _CountingSymbol extends MiuixVariableSymbol {
  _CountingSymbol()
    : super(name: 'test', category: MiuixSymbolCategory.core, encodedData: '');
  final weights = <double>[];

  @override
  Path pathAt(double weight, Size size) {
    weights.add(weight);
    return MiuixIcons.symbol.infoFill.pathAt(weight, size);
  }
}
