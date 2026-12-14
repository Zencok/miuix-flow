import 'package:flutter/material.dart';
import 'package:miuix_flow/miuix_flow.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> pumpBar(
    WidgetTester tester,
    double inset, {
    bool enabled = true,
    bool first = true,
    double labelHeight = 14,
    MiuixNavigationBarDisplayMode mode =
        MiuixNavigationBarDisplayMode.iconAndText,
  }) => tester.pumpWidget(
    MiuixSystemTheme(
      child: MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(viewPadding: EdgeInsets.only(bottom: inset)),
          child: Align(
            alignment: Alignment.bottomCenter,
            child: MiuixNavigationBar(
              mode: mode,
              defaultWindowInsetsPadding: enabled,
              showDivider: false,
              children: [
                for (final index in [0, 1])
                  MiuixNavigationBarItem(
                    selected: first == (index == 0),
                    onPressed: () {},
                    icon: Icon(Icons.home, key: ValueKey(index)),
                    label: 'Item $index',
                    labelWidget: SizedBox(height: labelHeight),
                  ),
              ],
            ),
          ),
        ),
      ),
    ),
  );

  testWidgets('fixed items compact only above the minimum safe area', (
    tester,
  ) async {
    for (final (inset, item, bar) in [
      (0.0, 56, 80),
      (24.0, 56, 80),
      (28.0, 52, 80),
      (48.0, 48, 96),
    ]) {
      await pumpBar(tester, inset);
      expect(
        tester.getSize(find.byType(MiuixNavigationBarItem).first).height,
        item,
      );
      expect(tester.getSize(find.byType(MiuixNavigationBar)).height, bar);
    }
    await pumpBar(tester, 48, enabled: false);
    expect(tester.getSize(find.byType(MiuixNavigationBar)).height, 56);
    await pumpBar(tester, 48, labelHeight: 32);
    expect(tester.getSize(find.byType(MiuixNavigationBar)).height, 114);
  });

  testWidgets('selected labels animate without resizing the bar', (
    tester,
  ) async {
    const mode = MiuixNavigationBarDisplayMode.iconWithSelectedLabel;
    await pumpBar(tester, 24, mode: mode);
    final bar = find.byType(MiuixNavigationBar);
    double iconOffset() =>
        tester.getTopLeft(find.byKey(const ValueKey(0))).dy -
        tester.getTopLeft(bar).dy;
    expect(iconOffset(), 8);
    await pumpBar(tester, 24, mode: mode, first: false);
    await tester.pump(const Duration(milliseconds: 150));
    expect(iconOffset(), inExclusiveRange(8, 15));
    expect(tester.getSize(bar).height, 80);
    await tester.pumpAndSettle();
    expect(iconOffset(), 15);
    expect(tester.getSize(bar).height, 80);
  });
}
