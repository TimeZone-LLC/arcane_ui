import 'dart:math' as math;

import 'package:arcane_ui/arcane_ui.dart';
import 'package:arcane_ui/comic_face.dart';
import 'package:arcane_ui/tab_face.dart';
import 'package:test/test.dart';

import 'nested.dart';

BuildContext _host(ArcaneTheme theme) => BuildContext(
  (Type type) =>
      type == Theme ? Theme(data: theme, child: const SizedBox.shrink()) : null,
  services: PlatformServices(),
  confirm: (_, _) async => false,
  notify: (_) {},
);

void main() {
  final ArcaneTheme comic = ArcaneTheme.neuComic;

  test('only NeuComic swaps a plain frame for a ruled panel', () {
    for (final ArcaneTheme theme in ArcaneTheme.presets) {
      final bool print = theme.controls.buttonStyle == ButtonStyleId.neucomic;
      expect(comicPanel(theme), print ? isNotNull : isNull, reason: theme.name);
    }
    final ComicDecoration panel = comicPanel(comic, fill: 0xff123456)!;
    expect(panel.edge, ComicEdge.panel);
    expect(panel.color!.value, 0xff123456);
    expect(panel.border!.width, 3);
  });

  test('display type is Bangers at one weight and small type is lettered', () {
    for (final ArcaneTheme theme in <ArcaneTheme>[
      comic,
      comic.preferences(dark: true),
    ]) {
      final TextStyle title = const Text.pageTitle('Library').resolve(theme);
      expect(title.fontFamily, 'Bangers');
      expect(title.fontWeight, FontWeight.normal);
      expect(title.letterSpacing, greaterThan(0));
      final TextStyle small = const Text(
        'Packages',
        heading: true,
        size: FontSize.sm,
      ).resolve(theme);
      expect(small.fontFamily, 'ArcaneComic');
      expect(small.fontWeight, FontWeight.bold);
      expect(
        const Text('Chapter one').resolve(theme).fontFamily,
        isNot(anyOf('Bangers', 'ArcaneComic')),
      );
    }
  });

  test('the title of a card is lettered and a price stays legible', () {
    TextStyle strong(String data) =>
        Text(data, size: FontSize.lg, weight: FontWeight.bold).resolve(comic);
    final TextStyle title = strong('Shared screens');
    expect(title.fontFamily, 'Bangers');
    expect(title.fontWeight, FontWeight.normal);
    // Bangers draws its 1 and 7 alike.
    expect(strong(r'$17').fontFamily, 'ArcaneComic');
    expect(
      const Text('Note', weight: FontWeight.bold).resolve(comic).fontFamily,
      isNot(anyOf('Bangers', 'ArcaneComic')),
    );
  });

  test('a quote is spoken from a balloon above its speaker', () {
    final BuildContext context = _host(comic);
    final Collection view = const TestimonialCard(
      quote: 'Reading!',
      authorName: 'Jane Austen',
    ).build(context) as Collection;
    expect(view.children.first, isA<ComicBalloon>());
    final Stack balloon =
        (view.children.first as ComicBalloon).build(context) as Stack;
    final Container tail =
        (balloon.children.last as Positioned).child as Container;
    expect((tail.decoration! as ComicDecoration).edge, ComicEdge.tail);
  });

  test('a button in the footer of a card keeps its own width', () {
    final Button renew = Button.primary(label: 'Renew', onPressed: () {});
    Iterable<Widget> parts(Widget footer) => nested(
      ArcaneStructuredCard(
        body: const Text('Walden'),
        footer: footer,
      ).build(_host(comic)),
      _host(comic),
    );
    expect(parts(renew).whereType<Wrap>().single.children.single, same(renew));
    expect(parts(const Text('Due Friday')).whereType<Wrap>(), isEmpty);
  });

  test('a badge sits on the edge of a round portrait', () {
    const ArcaneAvatarBadge badge = ArcaneAvatarBadge(color: Color(0xff00ff00));
    AvatarFace face(ArcaneTheme theme, AvatarShape shape) =>
        AvatarFace(ArcaneAvatar(label: 'Jane Austen', shape: shape), theme);
    expect(face(comic, AvatarShape.square).badgeInset(badge), -2);
    final AvatarFace round = face(comic, AvatarShape.circle);
    // The middle of the badge lies on the circle, 45 degrees around it.
    expect(
      round.badgeInset(badge) + badge.size / 2,
      closeTo(round.diameter / 2 * (1 - math.sqrt1_2), .01),
    );
    expect(badge.look(comic).edge, comic.colors.roles!.border);
    expect(
      badge.look(ArcaneTheme.shadcn).edge,
      ArcaneTheme.shadcn.colors.surface,
    );
  });

  test('spinning figures keep their places', () {
    double width(int value) {
      final Column view =
          const ArcaneSlotCounter().display(value, comic) as Column;
      final Row figures = (view.children.first as Wrap).children
          .whereType<Row>()
          .single;
      return figures.children
          .cast<SizedBox>()
          .map((SizedBox cell) => cell.width!)
          .reduce((double a, double b) => a + b);
    }

    expect(width(111), width(888));
  });

  test('chosen items share one tone', () {
    final ComicPrint print = ComicPrint(comic.colors.roles!);
    expect(ComicDecoration.chosen(print).color!.value, print.tone);
    expect(ComicDecoration.chosen(print).dots, ComicDots.rising);
    expect(TabFace.resolve(comic)!.fill(true), print.tone);
  });

  test('the words of every field start at one inset', () {
    const ArcaneTheme theme = ArcaneTheme.neuComic;
    final double inset = theme.fieldFace(ButtonSize.md)!.paddingX;
    expect(theme.fieldFace(ButtonSize.md, select: true)!.paddingX, inset);
    for (final PickerKind kind in PickerKind.values) {
      expect(
        PickerFace.resolve(theme, ButtonSize.md, null, kind: kind)!.padding,
        inset,
      );
    }
  });
}
