import 'package:arcane_ui/arcane_ui.dart';
import 'package:test/test.dart';

const LengthScale _desk = LengthScale(
  whole: 400,
  viewportWidth: 1000,
  viewportHeight: 800,
  em: 20,
);

void main() {
  group('Length', () {
    test('writes the units of a browser', () {
      expect(const Length.px(0).css, '0');
      expect(const Length.px(12).css, '12px');
      expect(const Length.px(1.5).css, '1.5px');
      expect(Length.full.css, '100%');
      expect(
        const Length.clamp(.rem(2.5), .vw(5), .rem(4.5)).css,
        'clamp(2.5rem, 5vw, 4.5rem)',
      );
    });

    test('nests calculations', () {
      const Length gutter = Length.clamp(.px(16), .vw(5), .px(48));
      const Length side = Length.max([
        gutter,
        .sum([
          .times(.sum([.full, .px(-1280)]), .5),
          gutter,
        ]),
      ]);
      expect(
        side.css,
        'max(clamp(16px, 5vw, 48px), '
        '(((100% + -1280px) * 0.5) + clamp(16px, 5vw, 48px)))',
      );
      expect(const Length.times(gutter, -1).css, startsWith('calc('));
      expect(side.resolve(_desk.of(1600)), 160 + 48);
      expect(side.resolve(_desk), 48);
    });

    test('resolves against the page, the text and the box', () {
      expect(const Length.rem(2).resolve(_desk), 32);
      expect(const Length.em(.5).resolve(_desk), 10);
      expect(const Length.percent(25).resolve(_desk), 100);
      expect(const Length.vw(5).resolve(_desk), 50);
      expect(const Length.vh(50).resolve(_desk), 400);
      expect(const Length.clamp(.px(16), .vw(5), .px(48)).resolve(_desk), 48);
      expect(Length.auto.resolve(_desk), isNull);
      expect(
        const Length.percent(50)
            .resolve(const LengthScale(viewportWidth: 1, viewportHeight: 1)),
        isNull,
      );
    });

    test('lets the smaller limit of a clamp win like a browser', () {
      expect(const Length.clamp(.px(60), .px(10), .px(20)).resolve(_desk), 60);
    });
  });

  test('a tint keeps its exact opacity', () {
    const Tint line = Tint(0xffffff, .09);
    expect(line.value, 0x17ffffff);
    expect(line.opacity, .09);
    expect(line == const Tint(0xffffff, .0902), isFalse);
  });

  group('layersOf', () {
    const BoxWhen wide = BoxWhen.atLeast(768);

    test('joins neighbors and keeps the order of the others', () {
      final List<BoxLayer> layers = layersOf(const [
        BoxStyle(
          padding: .all(.px(24)),
          on: [BoxOn(wide, BoxStyle(padding: .all(.px(32))))],
        ),
        BoxStyle(padding: .only(top: .px(4)), grow: 1),
      ]);
      expect(layers.map((layer) => layer.when), [null, wide, null]);
      expect(layers.last.style.padding, const Insets.only(top: .px(4)));
    });

    test('merges the sides of a box one by one', () {
      final List<BoxLayer> layers = layersOf(const [
        BoxStyle(padding: .all(.px(24)), color: Color(0xffffffff)),
        BoxStyle(padding: .only(top: .px(4))),
      ]);
      expect(layers, hasLength(1));
      expect(
        layers.single.style,
        const BoxStyle(
          padding: .only(
            top: .px(4),
            right: .px(24),
            bottom: .px(24),
            left: .px(24),
          ),
          color: Color(0xffffffff),
        ),
      );
    });

    test('a nested change needs both conditions', () {
      final List<BoxLayer> layers = layersOf(const [
        BoxStyle(
          on: [
            BoxOn(wide, BoxStyle(on: [BoxOn(.hovered, BoxStyle(opacity: .5))])),
          ],
        ),
      ]);
      expect(layers.last.when, const BoxWhen.all([wide, .hovered]));
    });
  });

  test('styles compare by value', () {
    BoxStyle card(double gap) => BoxStyle(
      columns: [const Track.share(1), Track.sized(.px(gap))],
      on: [BoxOn(.hovered, BoxStyle(rowGap: .px(gap)))],
    );
    expect(card(4), card(4));
    expect(card(4).hashCode, card(4).hashCode);
    expect(card(4) == card(5), isFalse);
  });

  test('a heading knows its level', () {
    expect(BoxTag.h1.headingLevel, 1);
    expect(BoxTag.h6.headingLevel, 6);
    expect(BoxTag.p.headingLevel, isNull);
  });

  test('a fold follows its conditions like any other field', () {
    const BoxStyle style = BoxStyle(
      fold: BoxFold(Duration(milliseconds: 240)),
      on: [BoxOn(BoxWhen.reducedMotion, BoxStyle(fold: BoxFold.none))],
    );
    expect(layersOf([style]).last.style.fold, BoxFold.none);
    expect(
      const BoxStyle().under(style).fold,
      const BoxFold(Duration(milliseconds: 240)),
    );
  });

  test('a radial fill keeps its center and size', () {
    const RadialFill centered = RadialFill([ColorStop(Color(0xffffffff))]);
    expect(centered.x, const Length.percent(50));
    expect(centered.width, isNull);
    expect(
      centered ==
          const RadialFill([
            ColorStop(Color(0xffffffff)),
          ], y: Length.percent(45)),
      isFalse,
    );
  });

  test('a list marker and its color merge on their own', () {
    const BoxStyle list = BoxStyle(marker: BoxMarker.number);
    final BoxStyle merged = list.under(
      const BoxStyle(markerColor: Color(0xff9d9d9d)),
    );
    expect(merged.marker, BoxMarker.number);
    expect(merged.markerColor, const Color(0xff9d9d9d));
    expect(list == const BoxStyle(marker: BoxMarker.disc), isFalse);
  });

  test('a style under another keeps the changes of both', () {
    const BoxStyle phone = BoxStyle(width: Length.full);
    const BoxStyle first = BoxStyle(
      width: Length.px(200),
      height: Length.px(20),
      on: [BoxOn(BoxWhen.coarsePointer, phone)],
    );
    const BoxStyle second = BoxStyle(
      height: Length.px(30),
      on: [BoxOn(BoxWhen.hovered, BoxStyle(opacity: .5))],
    );
    final List<BoxLayer> both = layersOf([first.under(second)]);
    expect(both.map((layer) => layer.when), [
      null,
      BoxWhen.coarsePointer,
      BoxWhen.hovered,
    ]);
    // The fields of the second still win over the changes of the first.
    const BoxStyle tall = BoxStyle(
      on: [BoxOn(BoxWhen.coarsePointer, BoxStyle(height: Length.px(44)))],
    );
    expect(layersOf([tall.under(second)])[1].style.height, const Length.px(30));
  });

  test('the start and the end of a line follow its direction', () {
    const Insets both = Insets.symmetric(horizontal: Length.px(9));
    final Insets inset = both.merge(const Insets.only(start: Length.px(2)));
    expect(inset.facing(rightToLeft: false).left, const Length.px(2));
    expect(inset.facing(rightToLeft: false).right, const Length.px(9));
    expect(inset.facing(rightToLeft: true).right, const Length.px(2));
    expect(inset.merge(Insets.zero).facing(rightToLeft: true), Insets.zero);

    const BoxStyle place = BoxStyle(start: Length.px(4));
    expect(place.facing(rightToLeft: true).right, const Length.px(4));
    expect(place.facing(rightToLeft: true).left, isNull);
    const BoxStyle plain = BoxStyle(left: Length.px(4));
    expect(identical(plain.facing(rightToLeft: true), plain), isTrue);
  });

  test('drawing fills compare by what they draw', () {
    DrawingFill arrow(String path) => DrawingFill([path, 'M7 17 17 7']);
    expect(arrow('M7 7h10v10'), arrow('M7 7h10v10'));
    expect(arrow('M7 7h10v10') == arrow('M7 7h10'), isFalse);
    expect(
      const DrawingFill(['M7 7h10']) ==
          const DrawingFill(['M7 7h10'], stroke: 3),
      isFalse,
    );
  });
}
