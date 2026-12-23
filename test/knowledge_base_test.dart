import 'package:arcane_ui/arcane_ui.dart';
import 'package:arcane_ui/calendar_face.dart';
import 'package:arcane_ui/card_face.dart';
import 'package:arcane_ui/src/running_head.dart';
import 'package:arcane_ui/tab_face.dart';
import 'package:arcane_ui/toggle_face.dart';
import 'package:test/test.dart';

import 'nested.dart';

const ArcaneTheme _book = ArcaneTheme.knowledgeBase;

void main() {
  test('small capitals are inherited, merged and switched off', () {
    const TextStyle caps = TextStyle(fontSize: 14, smallCaps: true);
    expect(caps.merge(const TextStyle(fontSize: 12)).smallCaps, isTrue);
    expect(caps.merge(const TextStyle(smallCaps: false)).smallCaps, isFalse);
    expect(caps.copyWith(fontSize: 12).smallCaps, isTrue);
    expect(const TextStyle().smallCaps, isNull);
  });

  test('headings and heavy figures use lining numerals', () {
    expect(
      const Text.heading('Chapter 100').resolve(_book).tabularFigures,
      isFalse,
    );
    expect(const Text('In 1854').resolve(_book).tabularFigures, isNull);
    expect(
      const Text.heading('100').resolve(ArcaneTheme.shadcn).tabularFigures,
      isNull,
    );
  });

  test(
    'large titles use the light display cut and small ones the text cut',
    () {
      TextStyle style(Text text) => text.resolve(_book);
      final TextStyle title = style(
        const Text('Catalogue', heading: true, size: FontSize.xl3),
      );
      expect(title.fontFamily, 'Source Serif 4 Display');
      expect(title.fontWeight, FontWeight.normal);
      final TextStyle entry = style(
        const Text('Catalogue', heading: true, size: FontSize.lg),
      );
      expect(entry.fontFamily, 'Source Serif 4');
      expect(entry.fontWeight, FontWeight.w600);
    },
  );

  test('a field separator is a captioned rule', () {
    const ArcaneFieldSeparator separator = ArcaneFieldSeparator(text: 'or');
    const ArcaneSeparator rule = ArcaneSeparator(label: 'or');
    expect(separator.caption, 'or');
    expect(separator.ruleColor(_book), rule.ruleColor(_book));
    expect(separator.labelGap(_book), rule.labelGap(_book));
    expect(
      separator.labelStyle(_book)?.fontSize,
      rule.labelStyle(_book)?.fontSize,
    );
    expect(
      separator.labelGap(ArcaneTheme.shadcn),
      lessThan(rule.labelGap(ArcaneTheme.shadcn)),
    );
  });

  test('a price list ticks its features with the pen', () {
    Iterable<Widget> parts(ArcaneTheme theme) => built(
      const PricingCard(
        title: 'Desk',
        price: '£7',
        features: <String>['Seats'],
      ),
      theme,
    );
    expect(parts(_book).whereType<ArcaneCheckItem>().first.text, 'Seats');
    expect(parts(ArcaneTheme.shadcn).whereType<ArcaneCheckItem>(), isEmpty);
  });

  test('only a plain horizontal rule carries a lozenge', () {
    expect(const ArcaneSeparator().ornament(_book), 5);
    expect(
      const ArcaneSeparator(variant: SeparatorVariant.bold).ornament(_book),
      7,
    );
    for (final ArcaneSeparator plain in const <ArcaneSeparator>[
      ArcaneSeparator.subtle(),
      ArcaneSeparator.vertical(),
      ArcaneSeparator(label: 'Part two'),
    ]) {
      expect(plain.ornament(_book), 0);
    }
    expect(const ArcaneSeparator().ornament(ArcaneTheme.shadcn), 0);
  });

  test('a toolbar is a running head with one pair of rules', () {
    const ArcaneToolbar tools = ArcaneToolbar(
      children: <Widget>[Button(label: 'Share')],
    );
    expect(firstBuild(tools, themed(_book)), isA<RunningHead>());
    expect(
      firstBuild(tools, themed(ArcaneTheme.shadcn)),
      isNot(isA<RunningHead>()),
    );
    for (final Widget head in <Widget>[
      const RunningHead(padding: EdgeInsets.zero, child: tools),
      const Bar(titleText: 'Shelf', child: tools),
    ]) {
      expect(built(head, _book).whereType<RunningHead>(), hasLength(1));
    }
    expect(
      built(
        const ArcanePage(
          title: 'Shelf',
          actions: <Widget>[Button(label: 'Share')],
          body: Text('Emma'),
        ).content,
        _book,
      ).whereType<RunningHead>(),
      isEmpty,
    );
    expect(
      firstBuild(tools, themed(_book.preferences(highContrast: true))),
      isNot(isA<RunningHead>()),
    );
  });

  test('a card lies on a second card unless its edge is hidden', () {
    final CardFace card = CardFace(
      _book,
      card: const Card.elevated(child: Text('')),
    );
    expect(card.radius, 0);
    final List<BoxShadow> stack = card.shadows;
    expect(stack, hasLength(2));
    expect(stack.map((shadow) => shadow.blurRadius), <double>[0, 0]);
    expect(stack.map((shadow) => shadow.spreadRadius), <double>[0, 1]);
    expect(
      CardFace(_book, card: const Card.ghost(child: Text(''))).shadows,
      isEmpty,
    );
    expect(CardFace(_book).shadows, isEmpty);
  });

  test('a box takes its elevation from the card stack', () {
    BoxDecoration frame(ArcaneTheme theme) => built(
      const ArcaneBox(
        shadow: Shadow.md,
        border: BorderPreset.standard,
        child: Text('Note'),
      ),
      theme,
    ).whereType<Container>().map((box) => box.decoration).nonNulls.first;
    expect(frame(_book).boxShadow!.map((shadow) => shadow.offsetX), <double>[
      3,
      3,
    ]);
    expect(
      frame(_book.preferences(highContrast: true)).boxShadow ?? const [],
      everyElement(
        isA<BoxShadow>().having((shadow) => shadow.spreadRadius, 'spread', 0),
      ),
    );
  });

  test('a joined toggle knows whether the active one stands before it', () {
    List<ToggleFace> row({required bool joined}) => nested(
      renderToggle(
        ArcaneToggleGroup(
          value: 'b',
          joined: joined,
          items: const <ToggleGroupItem>[
            ToggleGroupItem(value: 'a', child: Text('A')),
            ToggleGroupItem(value: 'b', child: Text('B')),
            ToggleGroupItem(value: 'c', child: Text('C')),
          ],
          onChanged: (_) {},
        ),
        themed(_book),
      ),
      themed(_book),
    ).whereType<ToggleFace>().toList();
    expect(row(joined: true).map((toggle) => toggle.joined), <bool>[
      true,
      true,
      true,
    ]);
    expect(row(joined: true).map((toggle) => toggle.follows), <bool>[
      false,
      false,
      true,
    ]);
    expect(row(joined: false).map((toggle) => toggle.follows), <bool>[
      false,
      false,
      false,
    ]);
  });

  test('the current index tab stands above the ones behind it', () {
    final TabFace light = TabFace.resolve(_book)!;
    expect(light.height(true) - light.height(false), 5);
    expect(light.fill(true), _book.colors.roles!.card);
    expect(light.fill(false), _book.colors.roles!.muted);
    expect(TabFace.resolve(_book.preferences(dark: true))!.fill(false), 0);
    for (final ArcaneTheme theme in ArcaneTheme.presets) {
      final TabFace face = TabFace.resolve(theme)!;
      expect(face.height(true) - face.height(false), switch (face.style) {
        ButtonStyleId.knowledgeBase => 5,
        ButtonStyleId.neubrutalism => 8,
        ButtonStyleId.win95 => greaterThan(0),
        _ => 0,
      }, reason: theme.name);
    }
  });

  test('days inside a range are tinted and its ends are filled', () {
    CalendarButton day({required bool within}) => CalendarButton(
      CalendarFace.resolve(_book)!,
      Button(label: '9', pressed: true, onPressed: () {}),
      40,
      40,
      within: within,
    );
    final ThemePalette roles = _book.colors.roles!;
    expect(day(within: false).fill, roles.primary);
    expect(day(within: true).fill, roles.accent);
    expect(day(within: true).ink, roles.accentForeground);
  });

  List<Widget> month(
    BoxConstraints bounds, {
    DateTime? today,
    int? selected,
    int closed = 0,
  }) {
    final LayoutBuilder calendar = CalendarFace.resolve(_book)!.build(
      month: DateTime(2026, 4),
      today: today,
      firstDay: 0,
      offset: 3,
      weekNumbers: false,
      showToday: true,
      previous: () {},
      next: () {},
      goToday: () {},
      hint: 'Choose a start date',
      range: null,
      day: (int n) => Button(
        label: '$n',
        pressed: n == selected,
        disabled: n <= closed,
        onPressed: () {},
      ),
    ) as LayoutBuilder;
    return nested(
      calendar.builder(themed(_book), bounds),
      themed(_book),
      bounds: bounds,
    ).toList();
  }

  test('large type puts the turns of a calendar under the month', () {
    int rows(double textScale, [double width = 340]) =>
        month(
          BoxConstraints(
            maxWidth: width,
            textScale: textScale,
            touch: width < 340,
          ),
        ).whereType<Column>().where((Column column) {
          final Widget? first = column.children.firstOrNull;
          return first is Text && first.data == 'April 2026';
        }).length;

    expect(rows(1), 0);
    expect(rows(2), 1);
    // The month of a dialog on a phone of 320 pixels, and beside its bar.
    expect(rows(1, 308), 0);
    expect(rows(1, 303), 0);
    expect(rows(1.2, 308), 1);
  });

  test('the turns of a small calendar leave room for the longest month', () {
    final Row head = month(const BoxConstraints(maxWidth: 303, touch: true))
        .whereType<Row>()
        .firstWhere((Row row) => row.children.first is Expanded);
    final double taken = <double>[
      for (final CalendarButton button
          in head.children.whereType<CalendarButton>())
        button.todayAction ? button.width : 44,
      for (int i = 1; i < head.children.length; i++) head.spacing.toDouble(),
      10,
      10,
    ].reduce((double a, double b) => a + b);
    // September 2026 in the 17.6 px of this heading.
    expect(303 - taken, greaterThanOrEqualTo(127.5));
  });

  test('one day of a month takes the Tab key and arrows turn months', () {
    const BoxConstraints bounds = BoxConstraints(maxWidth: 340);
    List<int> stops({DateTime? today, int? selected, int closed = 0}) =>
        month(bounds, today: today, selected: selected, closed: closed)
            .whereType<CalendarButton>()
            .where((CalendarButton button) => button.tabStop)
            .map((CalendarButton button) => button.date!.day)
            .toList();
    final DateTime today = DateTime.utc(2026, 4, 9);
    expect(stops(today: today, selected: 24), <int>[24]);
    expect(stops(today: today), <int>[9]);
    expect(stops(closed: 4), <int>[5]);
    expect(
      month(bounds)
          .whereType<CalendarButton>()
          .map((CalendarButton button) => button.turn)
          .where((int turn) => turn != 0),
      <int>[-1, 1],
    );
  });

  test('the words of a tight calendar stay clear of its frame', () {
    double inset(double width) {
      final List<Widget> parts = month(
        BoxConstraints(maxWidth: width, touch: true),
      );
      final Container frame = parts.whereType<Container>().firstWhere(
        (Container box) => box.decoration?.border != null,
      );
      final Padding hint = parts.whereType<Padding>().firstWhere(
        (Padding box) =>
            box.child is Text &&
            (box.child! as Text).data == 'Choose a start date',
      );
      return frame.padding!.left + hint.padding!.left;
    }

    expect(inset(288), 10);
    expect(inset(320), 10);
    expect(inset(352), greaterThan(10));
  });
}
