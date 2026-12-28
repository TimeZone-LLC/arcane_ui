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

    test('follows the box around it, or the window without one', () {
      const Length wide = Length.min([
        .cqw(100),
        .times(.cqh(100), 1.5),
        .px(900),
      ]);
      expect(wide.css, 'min(100cqw, (100cqh * 1.5), 900px)');
      expect(wide.resolve(_desk), 900);
      const LengthScale boxed = LengthScale(
        viewportWidth: 1000,
        viewportHeight: 800,
        containerWidth: 600,
        containerHeight: 300,
      );
      expect(wide.resolve(boxed), 450);
      expect(const Length.cqw(5).resolve(boxed.of(40)), 30);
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

  test('the circles of a drawing compare by what they draw', () {
    // ignore: prefer_const_constructors
    final DrawingCircle lens = DrawingCircle(8, 8, 6);
    expect(lens, const DrawingCircle(8, 8, 6));
    expect(lens.hashCode, const DrawingCircle(8, 8, 6).hashCode);
    expect(lens, isNot(const DrawingCircle(8, 8, 5)));
  });

  test('a box around a text takes a place in the order of the Tab key', () {
    expect(StyledBox.text('Plans', tabIndex: -1).tabIndex, -1);
    expect(StyledBox.text('Plans').tabIndex, isNull);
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

  test('the later height of a line counts, as a factor or a length', () {
    const BoxStyle factor = BoxStyle(leading: 1.5);
    const BoxStyle fixed = BoxStyle(lineHeight: Length.px(20));
    expect(factor.under(fixed), fixed);
    expect(fixed.under(factor), factor);
    expect(fixed.under(const BoxStyle(weight: 600)).lineHeight, isNotNull);
  });

  test('a box is cut to a shape that compares by value', () {
    BoxClip corner(double side) => BoxClip.polygon([
      const Shift(),
      Shift(x: Length.px(side)),
      Shift(y: Length.px(side)),
    ]);
    expect(corner(8), corner(8));
    expect(corner(8).hashCode, corner(8).hashCode);
    expect(corner(8) == corner(9), isFalse);
    const BoxClip shut = BoxClip.inset(Insets.only(bottom: Length.full));
    expect(shut == const BoxClip.inset(Insets.zero), isFalse);
    expect(
      const InsetClip(Insets.only(bottom: Length.full)).edges,
      Insets.zero.merge(const Insets.only(bottom: Length.full)),
    );
    expect(
      () => const InsetClip(Insets.only(start: Length.px(4))).edges,
      throwsArgumentError,
    );
    expect(
      BoxStyle.spokenOnly.under(const BoxStyle(clip: BoxClip.none)).clip,
      BoxClip.none,
    );
  });

  test('every new field counts when styles merge and compare', () {
    const List<BoxStyle> styles = [
      BoxStyle(scrollFade: ScrollFade(40)),
      BoxStyle(scrollFade: ScrollFade(40, until: .5)),
      BoxStyle(groundReach: BoxReach.content),
      BoxStyle(blend: BoxBlend.screen),
      BoxStyle(clip: BoxClip.inset(Insets.zero)),
      BoxStyle(lineHeight: Length.px(20)),
      BoxStyle(containsHeight: true),
      BoxStyle(before: BoxPiece(BoxStyle(), text: '/')),
      BoxStyle(before: BoxPiece(BoxStyle(), text: '-')),
      BoxStyle(after: BoxPiece(BoxStyle(opacity: .5))),
    ];
    for (int i = 1; i < styles.length; i++) {
      expect(styles[i] == styles[i - 1], isFalse);
    }
    for (final BoxStyle style in styles) {
      expect(style, isNot(const BoxStyle()));
      expect(const BoxStyle(order: 1).under(style), isNot(style));
      expect(const BoxStyle().under(style), style);
      expect(style.under(const BoxStyle()), style);
      expect(style.under(const BoxStyle()).hashCode, style.hashCode);
    }
  });

  test('the later way to cut a box counts, like the later rule of a page', () {
    const BoxStyle shape = BoxStyle(clip: BoxClip.inset(Insets.zero));
    const BoxStyle hidden = BoxStyle(clipped: true);
    expect(shape.under(hidden), hidden);
    expect(hidden.under(shape), shape);
    expect(shape.under(const BoxStyle(opacity: .5)).clip, shape.clip);
    expect(layersOf(const [shape, hidden]).single.style, hidden);
  });

  test('a fade and what it takes the place of give way to the later one', () {
    const BoxStyle fade = BoxStyle(scrollFade: ScrollFade(40));
    const BoxStyle mask = BoxStyle(mask: [PictureFill('dots.png')]);
    const BoxStyle spin = BoxStyle(
      animation: BoxAnimation([
        BoxFrame(1, BoxStyle(opacity: 0)),
      ], duration: Duration(seconds: 1)),
    );
    for (final BoxStyle other in const [mask, spin]) {
      expect(other.under(fade), fade);
      expect(fade.under(other), other);
    }
    expect(spin.under(fade).under(mask), mask);
    expect(mask.under(spin).mask, mask.mask);
    expect(fade.under(const BoxStyle(opacity: .5)).scrollFade, fade.scrollFade);
  });

  test('a fade says what is wrong with its numbers', () {
    expect(() => ScrollFade(-1), throwsA(isA<AssertionError>()));
    for (final double until in const [-.1, 1]) {
      expect(
        () => ScrollFade(40, until: until),
        throwsA(isA<AssertionError>()),
      );
    }
  });

  test('a field says what is wrong with its numbers', () {
    for (final StyledField Function() field in [
      () => StyledField(lines: 0),
      () => StyledField(maxLength: 0),
      () => StyledField(lines: 2, type: TextInputType.password),
    ]) {
      expect(field, throwsA(isA<AssertionError>()));
    }
  });

  test('choices and the bars of a page compare by value', () {
    SelectItem item(String text) => SelectItem('1', text: text);
    expect(item('One'), item('One'));
    expect(item('One').hashCode, item('One').hashCode);
    expect(item('One') == item('Two'), isFalse);
    PageScrollbar bar({required bool keepsRoom}) =>
        PageScrollbar(thumb: const Color(0xff101010), keepsRoom: keepsRoom);
    expect(bar(keepsRoom: true), bar(keepsRoom: true));
    expect(bar(keepsRoom: true).hashCode, bar(keepsRoom: true).hashCode);
    expect(bar(keepsRoom: true) == bar(keepsRoom: false), isFalse);
  });

  test('a piece keeps its text under a later look', () {
    const BoxStyle dot = BoxStyle(
      before: BoxPiece(BoxStyle(opacity: .3), text: '/'),
    );
    const BoxStyle loud = BoxStyle(
      before: BoxPiece(BoxStyle(opacity: 1)),
      after: BoxPiece(BoxStyle(width: Length.px(2))),
    );
    final BoxStyle both = dot.under(loud);
    expect(both.before, const BoxPiece(BoxStyle(opacity: 1), text: '/'));
    expect(both.after, loud.after);
    expect(dot.under(const BoxStyle(opacity: 1)).before, dot.before);
  });

  test('columns that fit compare by whether they stay empty', () {
    const Track kept = Track.fitting(Length.px(200), keepsEmpty: true);
    expect(kept, const Track.fitting(Length.px(200), keepsEmpty: true));
    expect(kept == const Track.fitting(Length.px(200)), isFalse);
    expect(kept.css, 'repeat(auto-fill, minmax(200px, 1fr))');
  });
}
