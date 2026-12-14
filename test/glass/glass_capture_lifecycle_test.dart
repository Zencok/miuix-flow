import 'package:flutter/material.dart';
import 'package:miuix_flow/miuix_flow.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'search owns shader loading and keeps results across capture changes',
    (tester) async {
      final enabled = ValueNotifier(true);
      addTearDown(enabled.dispose);
      await tester.pumpWidget(
        MiuixTheme(
          data: MiuixThemeData.light(),
          child: MaterialApp(
            home: Scaffold(
              body: ValueListenableBuilder(
                valueListenable: enabled,
                builder: (_, blur, _) => MiuixGlassSearchOverlay(
                  blurEnabled: blur,
                  expanded: true,
                  onDismissRequest: () {},
                  content: (_, _) => ListView.builder(
                    itemCount: 40,
                    itemBuilder: (_, i) => Text('result $i'),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      final list = find.byType(ListView);
      final state = tester.element(list);
      for (var i = 0; i < 100 && !MiuixGlassRendering.has('glass'); i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 10)),
        );
        await tester.pump();
      }
      await tester.pumpAndSettle();
      expect(
        find.ancestor(
          of: list,
          matching: find.byType(MiuixLayerBackdropCapture),
        ),
        findsOneWidget,
      );
      expect(tester.element(list), same(state));
      enabled.value = false;
      await tester.pumpAndSettle();
      expect(
        find.ancestor(
          of: list,
          matching: find.byType(MiuixLayerBackdropCapture),
        ),
        findsNothing,
      );
      expect(tester.element(list), same(state));
    },
  );

  testWidgets('switching sheet backdrop preserves editing and fallback color', (
    tester,
  ) async {
    final source = MiuixLayerBackdrop();
    addTearDown(source.dispose);
    final enabled = ValueNotifier(false);
    addTearDown(enabled.dispose);
    await tester.pumpWidget(
      MiuixTheme(
        data: MiuixThemeData.light(),
        child: MaterialApp(
          home: MiuixScaffold(
            content: (_) => ValueListenableBuilder(
              valueListenable: enabled,
              builder: (_, blur, _) => MiuixGlassBottomSheet(
                show: true,
                backdrop: blur ? source : null,
                onDismissRequest: () {},
                child: const MiuixGlassCard(child: TextField()),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final field = find.byType(TextField);
    final state = tester.state(field);
    expect(
      tester.widget<MiuixCard>(find.byType(MiuixCard)).colors!.color,
      lightColorScheme().surfaceContainer,
    );
    await tester.enterText(field, 'keep this');
    enabled.value = true;
    await tester.pumpAndSettle();
    expect(tester.state(field), same(state));
    expect(find.text('keep this'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
}
