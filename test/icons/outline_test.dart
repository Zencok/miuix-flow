import 'dart:ui';

import 'package:miuix_flow/icons.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const catalog = MiuixIcons.symbol;
  test('vector snapshots retain glyph width, color and independent paths', () {
    final next = catalog.byName('Next')!.toVectorIcon();
    expect(next.intrinsicSize.width, lessThan(24));
    expect(next.intrinsicSize.height, 24);
    final wide = catalog
        .byName('SpeedPlayback0Point5x')!
        .toVectorIcon(weight: 780, defaultSize: 32);
    expect(wide.viewport, const Size(1990, 1330));
    expect(wide.intrinsicSize.width, closeTo(32 * 1990 / 1330, 1e-9));
    expect(wide.name, 'SpeedPlayback0Point5x@700');
    final heart = catalog.byName('FavoritesFill')!.toVectorIcon();
    expect(heart.paths.single.color, const Color(0xfffa382e));
    heart.paths.single.build().reset();
    expect(heart.paths.single.build().getBounds().isEmpty, isFalse);
  });

  test(
    'every official outline renders at both extremes and regular weight',
    () {
      final counts = <MiuixSymbolCategory, int>{};
      expect(catalog.names.toSet(), hasLength(581));
      for (final name in catalog.names) {
        final symbol = catalog.byName(name)!;
        counts.update(symbol.category, (v) => v + 1, ifAbsent: () => 1);
        for (final weight in [150.0, 330.0, 700.0]) {
          final path = symbol.pathAt(weight, const Size(64, 64));
          expect(path.getBounds().isFinite, isTrue, reason: name);
          expect(path.getBounds().isEmpty, isFalse, reason: name);
          expect(
            path.computeMetrics().every((c) => c.isClosed),
            isTrue,
            reason: name,
          );
        }
      }
      expect(counts, {
        MiuixSymbolCategory.core: 177,
        MiuixSymbolCategory.content: 374,
        MiuixSymbolCategory.layout: 30,
      });
      expect(catalog.byName('InfoFill'), same(catalog.infoFill));
      expect(catalog.byName('missing'), isNull);
      expect(
        catalog.byName('FavoritesFill')!.defaultColor,
        const Color(0xfffa382e),
      );
    },
  );

  test('advance and outlines interpolate continuously and clamp', () {
    final wide = catalog.byName('SpeedPlayback0Point5x')!;
    expect(wide.advanceWidthAt(330), 1900);
    expect(wide.advanceWidthAt(515), 1945);
    expect(wide.advanceWidthAt(900), 1990);
    expect(wide.advanceWidthAt(double.infinity), 1990);
    expect(wide.advanceWidthAt(double.nan), 1900);
    expect(
      catalog.byName('SelfieLine1')!.advanceWidthAt(240),
      catalog.byName('SelfieLine1')!.advanceWidth + .5,
    );
    const size = Size.square(100);
    Rect bounds(double w) => catalog.infoFill.pathAt(w, size).getBounds();
    expect(bounds(0), bounds(150));
    expect(bounds(1000), bounds(700));
    expect(bounds(400), isNot(bounds(401)));
    expect(catalog.infoFill.pathAt(330, Size.zero).getBounds(), Rect.zero);
  });

  test('quadratic contours support off-curve starts and implied midpoints', () {
    Path triangle(String data) => MiuixVariableSymbol(
      name: 'triangle',
      category: MiuixSymbolCategory.core,
      encodedData: data,
      advanceWidth: 100,
      ascent: 100,
      descent: 0,
    ).pathAt(330, const Size.square(100));
    for (final encoded in [
      'L+=~!!:.*!H4Q%!!!!!!!!!!!!!!',
      'L+;!!!:.*!H4Q%!!!!!!!!!!!!!!',
      'L+kg#!Q91!nE#(!!!!!!!!!!!!!!!',
    ]) {
      final path = triangle(encoded);
      expect(path.computeMetrics().single.isClosed, isTrue);
      expect(path.contains(const Offset(50, 60)), isTrue);
      expect(path.contains(const Offset(99, 1)), isFalse);
    }
    expect(() => triangle('!'), throwsFormatException);
    expect(() => triangle('???????????'), throwsFormatException);
  });
}
