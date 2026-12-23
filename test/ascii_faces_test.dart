import 'package:arcane_ui/alert_face.dart';
import 'package:arcane_ui/arcane_ui.dart';
import 'package:arcane_ui/calendar_face.dart';
import 'package:arcane_ui/card_face.dart';
import 'package:arcane_ui/disclosure_face.dart';
import 'package:arcane_ui/meter_face.dart';
import 'package:arcane_ui/pagination_face.dart';
import 'package:arcane_ui/sidebar_face.dart';
import 'package:arcane_ui/src/ascii_panel.dart';
import 'package:test/test.dart';

import 'nested.dart';

void main() {
  final ArcaneTheme ascii = ArcaneTheme.ascii;
  final BuildContext context = themed(ascii);

  test('a character meter fills its columns and tones the last one', () {
    expect(MeterFace.blocks(0, 6), '░░░░░░');
    expect(MeterFace.blocks(1, 6), '██████');
    expect(MeterFace.blocks(.5, 6), '███▒░░');
    expect(MeterFace.blocks(.01, 6), '▒░░░░░');
    for (int step = -10; step <= 110; step++) {
      expect(MeterFace.blocks(step / 100, 24).length, 24);
    }
  });

  test('a radial meter is a ring of dots around its value', () {
    AsciiArt art(double value) =>
        AsciiRadialMeter(value, label: 'Read').build(context) as AsciiArt;
    final List<String> rows = art(.4).text.split('\n');
    expect(rows, hasLength(7));
    expect(rows.every((String row) => row.length == 15), isTrue);
    expect(rows[3], contains('40%'));
    int dots(double value) =>
        art(value).text.runes
            .where((int rune) => rune > 0x2800 && rune < 0x2900)
            .length;
    expect(dots(1), greaterThan(dots(0)));
  });

  test('a radial meter outside of Ascii is a ring of blocks', () {
    for (final ArcaneTheme theme in ArcaneTheme.presets) {
      if (theme.name == ascii.name) continue;
      final AsciiArt art = const AsciiRadialMeter(
        .4,
        label: 'Read',
      ).build(themed(theme)) as AsciiArt;
      expect(art.text, contains('█'), reason: theme.name);
      expect(art.text, contains('·'), reason: theme.name);
      expect(art.text, contains('40%'), reason: theme.name);
    }
  });

  test('only terminal icons become characters', () {
    final ArcaneGlyph close = ArcaneIcon.x();
    expect(close.cell(ascii), '×');
    expect(ArcaneIcon.book().cell(ascii), isNull);
    for (final ArcaneTheme theme in ArcaneTheme.presets) {
      if (theme.name == ascii.name) continue;
      expect(close.cell(theme), isNull, reason: theme.name);
    }
  });

  test('a drawn frame keeps its content a cell clear of its lines', () {
    const Text body = Text('Walden');
    const AsciiFrame single = AsciiFrame(horizontalPadding: 0, child: body);
    const AsciiFrame corners = AsciiFrame(
      style: AsciiFrameStyle.corners,
      horizontalPadding: 8,
      child: body,
    );
    expect(single.cells(ascii), isTrue);
    expect(single.insets(ascii), (12.0, 16.0));
    expect(corners.cells(ascii), isFalse);
    expect(corners.insets(ascii), (8.0, 14.0));
    for (final ArcaneTheme theme in ArcaneTheme.presets) {
      if (theme.name == ascii.name) continue;
      expect(single.cells(theme), isFalse, reason: theme.name);
      expect(single.insets(theme), (0.0, 14.0), reason: theme.name);
    }
  });

  test('a closed frame has marks for its corners in every other theme', () {
    for (final AsciiFrameStyle style in AsciiFrameStyle.values) {
      final AsciiFrame frame = AsciiFrame(
        style: style,
        child: const Text('Walden'),
      );
      expect(frame.corners, hasLength(4), reason: style.name);
      expect(frame.cornerSize, switch (style) {
        AsciiFrameStyle.single ||
        AsciiFrameStyle.heavy ||
        AsciiFrameStyle.field => 14,
        _ => 16,
      });
    }
  });

  test('a framed disclosure draws its frame in characters', () {
    final DisclosureFace face = DisclosureFace.resolve(
      ascii,
      false,
      DisclosureVariant.bordered,
    )!;
    final Widget frame = face.frame(const Text('Part one'));
    expect(frame, isA<AsciiFrame>());
    expect((frame as AsciiFrame).insets(ascii).$1, greaterThanOrEqualTo(12));
    expect((face.mark(false), face.mark(true)), ('[+]', '[-]'));
  });

  test('a held disclosure can be read on its tint', () {
    for (final bool dark in <bool>[false, true]) {
      final ArcaneTheme theme = ascii.preferences(dark: dark);
      for (final DisclosureVariant variant in DisclosureVariant.values) {
        final DisclosureFace face = DisclosureFace.resolve(
          theme,
          false,
          variant,
        )!;
        expect(
          contrastRatio(face.colors.success, face.heldFill),
          greaterThanOrEqualTo(4.5),
          reason: '${dark ? 'dark' : 'light'} ${variant.name}',
        );
      }
    }
  });

  test('today is bracketed and a chosen day is in reverse video', () {
    CalendarButton day({required bool chosen, double width = 480}) =>
        CalendarButton(
          CalendarFace.resolve(ascii)!,
          Button.ghost(label: '24', pressed: chosen, onPressed: () {}),
          44,
          36,
          today: true,
          monthWidth: width,
        );
    final ThemePalette colors = ascii.colors.roles!;
    expect(day(chosen: true).fill, colors.secondaryForeground);
    expect(day(chosen: true).ink, colors.background);
    expect(day(chosen: true).bracketed, isFalse);
    expect(day(chosen: false).bracketed, isTrue);
    expect(day(chosen: false).fill, 0);
    expect(day(chosen: false, width: 240).bracketed, isFalse);
    expect(day(chosen: false, width: 240).underline, isTrue);
  });

  test('stars and checks of a terminal come from its mono face', () {
    String stars(ArcaneTheme theme) => (const RatingStars(
      rating: 2,
      maxStars: 3,
    ).build(themed(theme)) as Icon).glyph;
    expect(stars(ascii), '✦✦✧');
    expect(stars(ArcaneTheme.neon), '★★☆');
  });

  test('a detail keeps off the end of a highlighted terminal row', () {
    final SidebarFace face = SidebarFace.resolve(ascii)!;
    SidebarButton row(String? detail) => SidebarButton(
      face,
      const Button.ghost(label: 'Emma', onPressed: null),
      selected: true,
      detail: detail,
    );
    expect(row(null).endPad, row(null).pad);
    expect(row('Jane Austen').endPad, greaterThan(row(null).pad));
    final SidebarFace other = SidebarFace.resolve(ArcaneTheme.neon)!;
    final SidebarButton styled = SidebarButton(
      other,
      const Button.ghost(label: 'Emma', onPressed: null),
      selected: true,
      detail: 'Jane Austen',
    );
    expect(styled.endPad, styled.pad);
  });

  test('a contents tree carries the lines of the levels above a row', () {
    const ArcaneToc toc = ArcaneToc(
      showTreeLines: true,
      entries: <TocEntry>[
        TocEntry(
          id: 'one',
          text: 'One',
          depth: 1,
          children: <TocEntry>[TocEntry(id: 'first', text: 'First', depth: 2)],
        ),
        TocEntry(id: 'two', text: 'Two', depth: 1),
      ],
    );
    final List<SidebarButton> tree = built(
      toc,
      ascii,
    ).whereType<SidebarButton>().toList();
    expect(tree.map((SidebarButton row) => row.label), <String>[
      'One',
      'First',
      'Two',
    ]);
    expect(tree.map((SidebarButton row) => row.branch), <SidebarBranch>[
      SidebarBranch.fork,
      SidebarBranch.end,
      SidebarBranch.end,
    ]);
    expect(tree.map((SidebarButton row) => row.rails), <List<bool>>[
      <bool>[],
      <bool>[true],
      <bool>[],
    ]);
  });

  test('every alert takes the color of its status', () {
    final ThemePalette colors = ascii.colors.roles!;
    int edge(ArcaneAlert alert) =>
        AlertFace.resolve(ascii, AlertBody(alert, null))!.border;
    expect(
      <int>[
        edge(const ArcaneAlert.info(message: 'Note')),
        edge(const ArcaneAlert.success(message: 'Saved')),
        edge(const ArcaneAlert.warning(message: 'Due')),
        edge(const ArcaneAlert.error(message: 'Failed')),
      ],
      <int>[colors.primary, colors.success, colors.warning, colors.destructive],
    );
  });

  test('the four kinds of card do not look alike', () {
    CardFace face(CardVariant variant) => CardFace(
      ascii,
      card: Card(variant: variant, child: const Text('A')),
    );
    final ThemePalette colors = ascii.colors.roles!;
    expect(face(CardVariant.elevated).framed, isTrue);
    expect(face(CardVariant.outlined).framed, isTrue);
    expect(face(CardVariant.flat).framed, isFalse);
    expect(face(CardVariant.flat).background, colors.primaryContainer);
    expect(face(CardVariant.outlined).background, colors.background);
    expect(face(CardVariant.ghost).framed, isFalse);
    expect(face(CardVariant.ghost).background, 0);
    expect(
      CardFace(
        ascii,
        card: Card(
          variant: CardVariant.flat,
          borderColor: Color(colors.success),
          child: const Text('A'),
        ),
      ).framed,
      isTrue,
    );
  });

  test(
    'links are teal, then violet under the pointer and green while held',
    () {
      final ThemePalette colors = ascii.colors.roles!;
      const BreadcrumbTrail trail = BreadcrumbTrail(
        ArcaneBreadcrumbs(
          items: <BreadcrumbItem>[BreadcrumbItem(label: 'Home')],
        ),
      );
      final BreadcrumbFace crumbs = BreadcrumbFace(ascii, trail);
      expect(
        (crumbs.link, crumbs.hover, crumbs.held, crumbs.current),
        (
          colors.primary,
          colors.secondaryForeground,
          colors.success,
          colors.secondaryForeground,
        ),
      );
      final PaginationFace pages = PaginationFace(ascii);
      expect(pages.ink(false, hover: true), colors.secondaryForeground);
      expect(pages.ink(false, hover: true, held: true), colors.success);
      expect(pages.fill(false, hover: true), colors.accentContainer);
      expect(
        pages.fill(false, hover: true, held: true),
        colors.successContainer,
      );
    },
  );

  test('a locked slider mutes its label and value', () {
    List<int?> inks({required bool locked}) => nested(
      MeterFace.resolve(ascii)!.sliderLayout(
        ArcaneSlider(
          value: 30,
          label: 'Volume',
          showValue: true,
          disabled: locked,
          onChanged: (_) {},
        ),
      ),
      context,
    ).whereType<Text>().map((Text text) => text.style?.color?.value).toList();
    final ThemePalette colors = ascii.colors.roles!;
    expect(inks(locked: false), <int>[colors.foreground, colors.primary]);
    expect(inks(locked: true), <int>[
      colors.mutedForeground,
      colors.mutedForeground,
    ]);
  });

  test('actions of a sheet are framed rows that start with their icon', () {
    List<Button> buttons(ArcaneTheme theme) {
      final BuildContext here = themed(theme);
      final ArcaneSheet sheet = ArcaneActionSheet(
        isOpen: true,
        actions: <ActionSheetItem>[
          ActionSheetItem(label: 'Copy', trailing: ArcaneIcon.copy()),
          const ActionSheetItem(label: 'Remove', destructive: true),
        ],
      ).build(here) as ArcaneSheet;
      return nested(sheet.child!, here).whereType<Button>().toList();
    }

    final List<Button> rows = buttons(ascii);
    expect(rows.map((Button row) => row.variant), <ButtonVariant>[
      ButtonVariant.outline,
      ButtonVariant.destructive,
      ButtonVariant.secondary,
    ]);
    expect(rows.first.iconPosition, ButtonIconPosition.leading);
    final List<Button> plain = buttons(ArcaneTheme.neon);
    expect(plain.first.iconPosition, ButtonIconPosition.trailing);
    expect(plain.last.variant, ButtonVariant.outline);
  });

  test('one bar rules off the tools inside it', () {
    int strips(Widget bar) => built(bar, ascii).whereType<AsciiBar>().length;
    const Button share = Button.ghost(label: 'Share');
    expect(strips(const ArcaneToolbar(children: <Widget>[share])), 1);
    expect(strips(const Bar(titleText: 'Emma', trailing: <Widget>[share])), 1);
    expect(
      strips(
        const Bar(
          titleText: 'Emma',
          child: ArcaneToolbar(children: [share]),
        ),
      ),
      1,
    );
    expect(
      strips(
        const ArcanePage(
          title: 'Emma',
          actions: <Widget>[share],
          body: Text('Volume one'),
        ).content,
      ),
      1,
    );
  });

  test('high contrast leaves out the drawn bars and panels', () {
    final ArcaneTheme plain = ascii.preferences(highContrast: true);
    for (final Widget part in <Widget>[
      const Bar(
        titleText: 'Emma',
        trailing: <Widget>[Button(label: 'Share')],
      ),
      const ArcaneToolbar(children: <Widget>[Button(label: 'Share')]),
      const ArcaneScrollRail(children: <Widget>[Text('Volume one')]),
      const ArcaneSlotCounterCard(
        showBorder: true,
        counter: ArcaneSlotCounter(fixedValue: 55),
      ),
      const ArcaneSkeletonCard(),
      const ArcaneFieldSeparator(text: 'or'),
    ]) {
      final List<Widget> parts = built(part, plain).toList();
      expect(parts.whereType<AsciiBar>(), isEmpty);
      expect(parts.whereType<AsciiFrame>(), isEmpty);
    }
  });

  test('a floating button covers what scrolls below its frame', () {
    final Fab fab = Fab(icon: ArcaneIcon.plus(), onPressed: () {});
    expect(
      (fab.build(context) as Container).color?.value,
      ascii.colors.background,
    );
    expect(fab.build(themed(ArcaneTheme.neon)), isA<Button>());
  });
}
