import 'package:arcane_ui/arcane_ui.dart';
import 'package:arcane_ui/sidebar_face.dart';
import 'package:test/test.dart';

import 'nested.dart';

const ArcaneTheme _studio = ArcaneTheme.studio;

BoxDecoration _box(Widget panel) => (panel as Container).decoration!;

void main() {
  final BuildContext context = themed(_studio);
  final ThemePalette p = _studio.colors.roles!;

  test('text keeps to whole pixels and stays readable below 13 px', () {
    const Map<FontSize, double> sizes = <FontSize, double>{
      FontSize.xxs: 11,
      FontSize.xs: 11,
      FontSize.sm: 12,
      FontSize.base: 13,
      FontSize.lg: 14,
      FontSize.xl: 16,
      FontSize.xl2: 20,
      FontSize.xl3: 26,
    };
    for (final MapEntry<FontSize, double> entry in sizes.entries) {
      expect(
        Text('Notes', size: entry.key).resolve(_studio).fontSize,
        entry.value,
        reason: entry.key.name,
      );
    }
    expect(const Text('Notes').resolve(_studio).height, 18 / 13);
    expect(
      const Text.heading2('Notes').resolve(_studio).fontWeight,
      FontWeight.w600,
    );
  });

  test('headings climb in short steps on whole pixels', () {
    double step(Text text, [ArcaneTheme theme = _studio]) {
      final TextStyle style = text.resolve(theme);
      final double line = style.fontSize! * style.height!;
      expect(line, closeTo(line.roundToDouble(), 1e-9), reason: text.data);
      return style.fontSize!;
    }

    const List<Text> scale = <Text>[
      Text.pageTitle('Page'),
      Text.sectionTitle('Section'),
      Text.heading('Heading'),
      Text.heading2('Second'),
      Text.heading3('Third'),
      Text.subheading('Under'),
      Text.body('Body'),
    ];
    expect(scale.map(step), <double>[24, 20, 18, 16, 15, 14, 13]);
    expect(
      const Text.heading2('Second').resolve(_studio).fontSize,
      _studio.headingSize,
    );
    // Type that is only drawn large keeps its size.
    expect(
      const Text('Arcane', size: FontSize.mega).resolve(_studio).fontSize,
      59,
    );
  });

  test('links take the info ink and keep their underline', () {
    for (final bool dark in <bool>[false, true]) {
      final ArcaneTheme theme = _studio.preferences(dark: dark);
      final int info = theme.colors.roles!.info;
      final Text link = const ArcaneItem(
        href: '/notes',
        child: Text('Notes'),
      ).linkContent(theme) as Text;
      expect(link.style!.color, Color(info));
      expect(link.style!.decoration, TextDecoration.underline);
      expect(
        const Text('Notes', color: TextColor.accent).resolve(theme).color,
        Color(info),
      );
    }
  });

  test('tables fill every other row between 1 px rules', () {
    const StaticTable table = StaticTable(
      headers: <String>['Key', 'Value'],
      rows: <List<Widget>>[
        <Widget>[Text('width'), Text('1280')],
        <Widget>[Text('height'), Text('720')],
        <Widget>[Text('scale'), Text('2')],
      ],
    );
    for (final ArcaneTheme theme in ArcaneTheme.presets) {
      final bool dense = identical(theme, _studio);
      expect(TableLayout.stripes(theme), dense, reason: theme.name);
      expect(TableLayout.stripes(theme, asked: true), isTrue);
      expect(
        TableLayout.stripes(theme.preferences(highContrast: true)),
        isFalse,
      );
      final TableLayout layout = TableLayout.resolve(table, theme)!;
      expect(layout.fill(0), 0);
      expect(
        layout.fill(1),
        dense ? theme.colors.roles!.backgroundTertiary : 0,
        reason: theme.name,
      );
    }
    final TableLayout layout = TableLayout.resolve(table, _studio)!;
    expect((layout.frame, layout.headerRule, layout.rowRule), (1, 1, 1));
    expect((layout.edge, layout.headerEdge), (p.border, p.border));
    expect((layout.corner, layout.shadow), (4, 0));
    expect((layout.typeSize, layout.face.headerSize), (13, 12));
    expect(
      layout.typeSize * layout.line + 2 * layout.vertical + layout.rowRule,
      28,
    );
    expect((layout.background, layout.headerFill), (p.background, p.card));
  });

  test('a sortable column carries its arrow as an icon', () {
    final DataTableView view = nested(
      StateBinding(
        DataTable<int>(
          label: 'Sizes',
          items: const <int>[2, 1],
          onRowTap: (_) {},
          columns: <DataColumn<int>>[
            DataColumn<int>(
              header: 'Size',
              sortable: true,
              builder: (int size) => Text('$size'),
            ),
          ],
        ),
        context,
        (VoidCallback change) => change(),
      ).build(),
      context,
    ).whereType<DataTableView>().single;
    final Button heading = view.heading(0, _studio) as Button;
    expect((heading.label, heading.icon == null), ('Size', false));
    expect(heading.size, ButtonSize.sm);
    expect(view.openButton(view.rows.first, _studio).size, ButtonSize.sm);
  });

  test('keys and values print in the mono face', () {
    final Wrap row = const ArcaneSpecRow(
      label: 'width',
      value: '1280',
    ).build(context) as Wrap;
    for (final Text text in row.children.cast<Text>()) {
      expect(text.family, FontFamily.mono);
      expect(text.resolve(_studio).fontSize, 12);
    }
  });

  test('placeholders stand still', () {
    const ArcaneSkeleton line = ArcaneSkeleton();
    expect(line.pulse(_studio), isNull);
    expect(line.restingOpacity(_studio), 1);
    expect(line.surface(_studio), p.secondary);
    expect(line.radius(_studio), _studio.corners.xs);
  });

  test('separators share the color of every other rule', () {
    expect(const ArcaneSeparator().ruleColor(_studio), p.border);
    expect(const ArcaneSeparator.subtle().ruleColor(_studio), p.border);
    expect(const ArcaneSeparator.bold().ruleColor(_studio), p.input);
    expect(const ArcaneFieldSeparator().ruleColor(_studio), p.border);
    const ArcaneSeparator named = ArcaneSeparator(label: 'Or');
    expect(named.labelStyle(_studio)!.fontSize, 12);
    expect(named.labelGap(_studio), 8);
  });

  test('a scrolling pane adds no frame of its own', () {
    const ArcaneScrollArea pane = ArcaneScrollArea(
      height: 200,
      child: Text('Log'),
    );
    expect(pane.frame(_studio), isNull);
    expect(pane.frame(ArcaneTheme.arcane), isNotNull);
  });

  test('motion comes from the theme and depth from an edge', () {
    expect(Transition.fast.resolve(_studio).duration, Duration.zero);
    expect(
      Transition.slow.resolve(_studio).duration,
      _studio.motion!.slow.duration,
    );
    for (final Elevation elevation in Elevation.values) {
      expect(elevation.resolve(_studio), isNull, reason: elevation.name);
    }
  });

  test('a toolbar is flat and drops the outlines inside it', () {
    final Container bar = firstBuild(
      const ArcaneToolbar(children: <Widget>[Button.outline(label: 'Open')]),
      context,
    ) as Container;
    expect(_box(bar).color, Color(p.card));
    expect(_box(bar).border!.color, Color(p.border));
    expect(_box(bar).boxShadow ?? const <BoxShadow>[], isEmpty);
    final Wrap tools = (bar.child! as HeldContent).child as Wrap;
    expect(tools.spacing, 4);
    expect((tools.children.single as Button).variant, ButtonVariant.ghost);
  });

  test('trails, portraits and charts follow the dense type', () {
    final BreadcrumbFace trail = BreadcrumbFace(
      _studio,
      BreadcrumbTrail(
        const ArcaneBreadcrumbs(
          items: <BreadcrumbItem>[
            BreadcrumbItem(label: 'Notes', href: '/notes'),
            BreadcrumbItem(label: 'Today'),
          ],
        ),
      ),
    );
    expect((trail.fontSize, trail.gap), (13, 4));
    expect(trail.iconDivider, isTrue);
    expect(trail.hoverUnderline, isTrue);
    expect((trail.link, trail.hover), (p.mutedForeground, p.foreground));

    const AvatarFace portrait = AvatarFace(
      ArcaneAvatar.square(initials: 'ab'),
      _studio,
    );
    expect((portrait.fill, portrait.ink), (p.secondary, p.secondaryForeground));
    expect((portrait.borderWidth, portrait.shadow), (0, 0));
    expect(portrait.avatar.radius(_studio), 4);

    final Container chart = const ArcaneChart(
      title: 'Load',
      points: <ArcaneChartPoint>[ArcaneChartPoint(label: 'Mon', value: 3)],
    ).build(context) as Container;
    expect(chart.padding!.left, 12);
    expect(_box(chart).boxShadow, isEmpty);
    final ChartBar bar = built(chart, _studio).whereType<ChartBar>().single;
    expect(bar.indicatorColor, p.ring);
    // Hosts widen the columns of name and figure with enlarged text.
    expect(built(chart, _studio).whereType<ChartColumn>(), hasLength(2));
  });

  test('the bar of a page is a panel strip over one rule', () {
    final List<Widget> parts = built(
      const Bar(titleText: 'Library', subtitleText: 'Shelf'),
      _studio,
    ).toList();
    final Container strip = parts.whereType<Container>().singleWhere(
      (Container box) => box.decoration?.color == Color(p.card),
    );
    final Border edge = strip.decoration!.border!;
    expect((edge.ruled, edge.width, edge.foot), (true, 0, Color(p.border)));
    expect(strip.decoration!.borderRadius, isNull);
    final Text title = parts.whereType<Text>().firstWhere(
      (Text text) => text.data == 'Library',
    );
    expect(title.resolve(_studio).fontSize, 13);
    expect(title.resolve(_studio).fontWeight, FontWeight.w600);
  });

  test('a mark stands level with the words beside it', () {
    final List<Widget> price = built(
      const PricingCard(title: 'Reader', features: <String>['Ten loans']),
      _studio,
    ).toList();
    final Container mark = price.whereType<Container>().singleWhere(
      (Container box) => box.width == 16,
    );
    final TextStyle words = price
        .whereType<Text>()
        .singleWhere((Text text) => text.data == 'Ten loans')
        .resolve(_studio);
    expect(mark.height, 18);
    expect(words.height! * words.fontSize!, 18);

    final Iterable<Text> numbers = built(
      const Markdown('1. Return\n2. Renew'),
      _studio,
    ).whereType<Text>().where((Text text) => text.data.endsWith('.'));
    expect(numbers.map((Text text) => text.style?.tabularFigures), <bool>[
      true,
      true,
    ]);
  });

  test('text takes the type of the place it stands in', () {
    const Text muted = Text(
      'PLACE-104',
      key: ValueKey<String>('place'),
      muted: true,
      maxLines: 1,
      selectable: false,
    );
    final Text set = muted.inType(
      FontFamily.mono,
      const TextStyle(fontSize: 12, height: 1.5),
    );
    expect(set.key, muted.key);
    expect((set.data, set.muted, set.maxLines), ('PLACE-104', true, 1));
    expect(set.selectable, isFalse);
    expect(set.resolve(_studio).fontFamily, _studio.typefaces.mono);
    expect(set.resolve(_studio).fontSize, 12);
  });

  test('rows of one list are two pixels apart', () {
    const CardSection due = CardSection(
      titleText: 'Due this week',
      children: <Widget>[
        Tile(titleText: 'Dracula'),
        Tile(titleText: 'Emma'),
        Text('Two loans'),
        Tile(titleText: 'Persuasion'),
      ],
    );
    final Collection parts = built(due, _studio)
        .whereType<Collection>()
        .firstWhere(
          (Collection part) => part.children.any((Widget c) => c is Text),
        );
    expect(parts.gap, 12);
    final Collection list = parts.children.whereType<Collection>().single;
    expect((list.gap, list.children.length), (2, 2));
    expect(parts.children.last, isA<Tile>());
    // Elsewhere every tile is a part of the section.
    expect(
      built(due, ArcaneTheme.shadcn).whereType<Collection>().where(
        (Collection part) => part.children.every((c) => c is Tile),
      ),
      isEmpty,
    );

    final Collection contents = built(
      const ArcaneToc(
        entries: <TocEntry>[
          TocEntry(id: 'a', text: 'One', depth: 2),
          TocEntry(id: 'b', text: 'Two', depth: 2),
        ],
      ),
      _studio,
    ).whereType<Collection>().first;
    expect(contents.gap, 2);
  });

  test('a unit stands on the baseline of its figure', () {
    final Iterable<Widget> parts = built(
      const StatCard(label: 'Build', value: '2.4', unit: 's'),
      _studio,
    );
    final List<TextSpan> runs = parts
        .whereType<RichText>()
        .single
        .children
        .cast<TextSpan>();
    expect(runs.map((TextSpan run) => run.data), <String>['2.4', ' s']);
    expect(runs.first.resolve(_studio).fontSize, 20);
    expect(runs.last.resolve(_studio).fontSize, 12);
    expect(
      built(
        const StatCard(label: 'Build', value: '2.4', unit: 's'),
        ArcaneTheme.shadcn,
      ).whereType<RichText>(),
      isEmpty,
    );
  });

  test('stars take the blue and fit in a small button', () {
    final List<RatingButton> stars = built(
      RatingStars(
        rating: 3,
        size: 28,
        interactive: true,
        onRatingChanged: (_) {},
      ),
      _studio,
    ).whereType<RatingButton>().toList();
    expect(stars, hasLength(5));
    final Icon star = stars.first.child! as Icon;
    expect((star.size, star.color), (18, TextColor.accent));
    final Icon still = const RatingStars(rating: 4).build(context) as Icon;
    expect((still.size, still.color), (16, TextColor.accent));
  });

  test('a notice keeps its room above and below when its link wraps', () {
    final Container bar =
        StateBinding(
              const ArcaneTopAnnouncementBar(
                message: 'The library closes early',
                ctaText: 'Hours',
                ctaHref: '/hours',
              ),
              context,
              (VoidCallback change) => change(),
            ).build()
            as Container;
    final Wrap line = built(bar, _studio).whereType<Wrap>().single;
    final Padding message = line.children.first as Padding;
    expect(line.runSpacing, 0);
    expect(bar.padding!.top + message.padding!.top, 8);
    expect(bar.padding!.bottom + message.padding!.bottom, 8);
  });

  test('a described link is one row in a dropdown', () {
    final SidebarButton row = built(
      ArcaneDropdownItem(
        label: 'Loans',
        href: '/loans',
        icon: ArcaneIcon.book(),
        description: 'Due dates',
      ),
      _studio,
    ).whereType<SidebarButton>().single;
    expect((row.note, row.menu), ('Due dates', true));
    expect((row.noteSize, row.noteRoom, row.noteWeight), (12, 5, 400));
  });

  test('a legend names its group like the title of a form', () {
    expect(const ArcaneFieldLegend('Loan').lettering(_studio), (
      size: 16.0,
      weight: 600,
    ));
    expect(
      const ArcaneFieldLegend(
        'Loan',
        variant: FieldLegendVariant.label,
      ).lettering(_studio),
      (size: 13.0, weight: 400),
    );
    expect(
      const ArcaneFieldLegend('Loan').lettering(ArcaneTheme.shadcn).size,
      ArcaneTheme.shadcn.bodySize * 1.125,
    );
  });

  test('a card that opens does so at once', () {
    const ArcaneFlexiCards cards = ArcaneFlexiCards(items: <FlexiCardItem>[]);
    expect(cards.pace(_studio), 0);
    expect(cards.pace(ArcaneTheme.shadcn), 300);
    expect(cards.pace(ArcaneTheme.shadcn.preferences(reduceMotion: true)), 0);
  });
}
