import 'package:arcane_ui/arcane_ui.dart';
import 'package:arcane_ui/calendar_face.dart';
import 'package:arcane_ui/card_face.dart';
import 'package:arcane_ui/disclosure_face.dart';
import 'package:arcane_ui/label_face.dart';
import 'package:arcane_ui/meter_face.dart';
import 'package:arcane_ui/pixel_icon.dart';
import 'package:arcane_ui/sidebar_face.dart';
import 'package:arcane_ui/src/bevel.dart';
import 'package:arcane_ui/tab_face.dart';
import 'package:test/test.dart';

import 'nested.dart';

BuildContext _context(ArcaneTheme theme) => BuildContext(
  (Type type) =>
      type == Theme ? Theme(data: theme, child: const SizedBox.shrink()) : null,
  services: PlatformServices(),
  confirm: (_, _) async => false,
  notify: (_) {},
);

/// Colors of the boxes around the content, outermost first.
List<int> _boxes(Widget widget) {
  final List<int> colors = <int>[];
  Widget? next = widget;
  while (next is Container && next.color != null) {
    colors.add(next.color!.value);
    next = next.child;
  }
  return colors;
}

final Iterable<ArcaneTheme> _others = ArcaneTheme.presets.where(
  (ArcaneTheme theme) => theme != ArcaneTheme.win95,
);

void main() {
  const ArcaneTheme win95 = ArcaneTheme.win95;
  final ThemePalette palette = win95.colors.roles!;
  final ClassicEdges edges = ClassicEdges.of(palette);

  test('a raised edge is light above and a sunken edge is dark above', () {
    List<int> rings(Bevel bevel) =>
        _boxes(beveled(palette, bevel, child: const SizedBox.shrink()));
    expect(rings(Bevel.raised), <int>[
      edges.dark,
      edges.highlight,
      edges.shade,
      edges.light,
      palette.card,
    ]);
    expect(rings(Bevel.well), <int>[
      edges.highlight,
      edges.shade,
      edges.light,
      edges.dark,
      palette.input,
    ]);
    expect(rings(Bevel.band), <int>[
      edges.shade,
      edges.highlight,
      palette.card,
    ]);
    expect(rings(Bevel.pane), <int>[
      edges.highlight,
      edges.shade,
      palette.card,
    ]);
  });

  test('bitmap type lands on whole pixels and outline type is untouched', () {
    const TextStyle loose = TextStyle(
      fontFamily: 'ArcanePixel',
      fontSize: 15.2,
      height: 1.6,
      letterSpacing: .4,
    );
    final TextStyle sharp = loose.crisp();
    expect(sharp.fontSize, 14);
    expect(sharp.fontSize! * sharp.height!, closeTo(22, 1e-9));
    expect(sharp.letterSpacing, 0);
    final TextStyle outline = loose.copyWith(fontFamily: 'Space Mono');
    expect(outline.crisp(), same(outline));

    const RichText runs = RichText(
      style: TextStyle(fontSize: 17, height: 1.3),
      children: <Widget>[Text('Ready')],
    );
    expect(runs.styled(win95)!.fontSize, 14);
    for (final ArcaneTheme theme in _others) {
      expect(runs.styled(theme), same(runs.style));
    }
  });

  test('a filled disclosure stands out in both appearances', () {
    for (final bool dark in <bool>[false, true]) {
      final ArcaneTheme theme = win95.preferences(dark: dark);
      DisclosureFace face(DisclosureVariant variant) =>
          DisclosureFace.resolve(theme, false, variant)!;
      final DisclosureFace filled = face(DisclosureVariant.filled);
      expect(filled.bevel, isTrue);
      expect(filled.fill, theme.colors.roles!.card);
      expect(filled.hoverFill, isNot(filled.fill));
      expect(face(DisclosureVariant.minimal).bevel, isFalse);
      expect(face(DisclosureVariant.minimal).fill, 0);
    }
  });

  test('a trackbar stands on its ticks and only fills a range or a status', () {
    void ignore(double _) {}
    final ArcaneSlider plain = ArcaneSlider(value: .5, onChanged: ignore);
    final MeterFace face = MeterFace.slider(win95, plain)!;
    expect(face.marks(plain), 10);
    expect(face.marks(ArcaneSlider(value: 0, step: 25, onChanged: ignore)), 4);
    expect(face.filled(plain), isFalse);
    expect(
      face.filled(
        ArcaneSlider(
          value: .5,
          variant: SliderVariant.error,
          onChanged: ignore,
        ),
      ),
      isTrue,
    );
    for (final ArcaneTheme theme in _others) {
      final MeterFace other = MeterFace.slider(theme, plain)!;
      expect(other.filled(plain), isTrue, reason: theme.name);
      expect(other.marks(plain), 0, reason: theme.name);
    }
  });

  test('the grip narrows to one pixel at its foot', () {
    for (final ComponentSize size in ComponentSize.values) {
      final MeterFace face = MeterFace.slider(
        win95,
        ArcaneSlider(value: 0, size: size, onChanged: (_) {}),
      )!;
      final int width = face.thumbWidth.toInt();
      final int height = face.thumbHeight.toInt();
      final Map<int, int> rows = <int, int>{};
      for (final PixelRun run in face.grip) {
        expect(run.x, inInclusiveRange(0, width - run.width));
        rows.update(
          run.y,
          (int sum) => sum + run.width,
          ifAbsent: () => run.width,
        );
      }
      expect(rows.length, height);
      expect(rows[0], width);
      expect(rows[height - 1], width.isOdd ? 1 : lessThanOrEqualTo(2));
    }
  });

  test('a pie fills clockwise from the top', () {
    List<PixelRun> runs(double amount) =>
        PixelPie(width: 40, amount: amount, ink: 1, rest: 2, line: 3).runs;
    int area(double amount, int color) =>
        runs(amount)
            .where((PixelRun run) => run.color == color)
            .fold(0, (int sum, PixelRun run) => sum + run.width);
    expect(area(0, 1), 0);
    expect(area(1, 2), 0);
    expect(area(.75, 1), greaterThan(area(.25, 1)));
    for (final PixelRun run in runs(
      .25,
    ).where((PixelRun run) => run.color == 1)) {
      expect(run.x, greaterThanOrEqualTo(20));
    }
  });

  test('only a command word claims the width of a push button', () {
    expect(const Button(label: 'OK').compact, isTrue);
    expect(const Button(label: '12').compact, isTrue);
    expect(const Button(label: 'Bold', pressed: true).compact, isTrue);
    expect(const Button(label: 'Cancel').compact, isFalse);
    expect(const Button(label: 'OK', loading: true).compact, isFalse);
  });

  test('whatever scrolls sits in a well', () {
    const ArcaneScrollArea plain = ArcaneScrollArea(
      height: 120,
      child: Text('Row'),
    );
    const ArcaneScrollArea padded = ArcaneScrollArea(
      height: 120,
      padding: EdgeInsets.zero,
      child: Text('Row'),
    );
    expect(plain.frame(win95)!.well, isTrue);
    final EdgeInsets inset = padded.frame(win95)!.padding;
    expect((inset.left, inset.top), (4, 2));
    for (final ArcaneTheme theme in _others) {
      expect(plain.frame(theme)?.well ?? false, isFalse, reason: theme.name);
      expect(padded.frame(theme), isNull, reason: theme.name);
    }

    const ArcaneVirtualScroll<int> list = ArcaneVirtualScroll<int>(
      items: <int>[1, 2],
      itemHeight: 20,
      height: 100,
      itemBuilder: _row,
    );
    final Widget well = list.build(_context(win95));
    expect(_boxes(well).last, palette.input);
    expect(
      nested(well, _context(win95)).whereType<ListView>().single.height,
      96,
    );
    expect(list.build(_context(ArcaneTheme.shadcn)), isA<ListView>());
  });

  test('sidebar groups are the nodes of a tree', () {
    final BuildContext context = _context(win95);
    StateBinding mount(StatefulWidget widget, BuildContext context) {
      final StateBinding binding = StateBinding(
        widget,
        context,
        (void Function() change) => change(),
      );
      addTearDown(binding.dispose);
      return binding;
    }

    final InheritedWidget sidebar =
        (mount(const ArcaneSidebar(children: <Widget>[]), context).build()
                    as NavigationRegion)
                .child
            as InheritedWidget;
    BuildContext inside(InheritedWidget scope) => BuildContext(
      (Type type) => type == scope.runtimeType
          ? scope
          : context.dependOnInheritedWidgetOfExactType<Theme>(),
      services: PlatformServices(),
      confirm: (_, _) async => false,
      notify: (_) {},
    );
    final StateBinding group = mount(
      const ArcaneSidebarSubMenu(
        label: 'Reports',
        children: <Widget>[ArcaneSidebarItem(label: 'Sales', href: '/sales')],
      ),
      inside(sidebar),
    );
    SidebarButton node() =>
        ((group.build() as Collection).children.first as NavigationAction)
                .button
            as SidebarButton;
    expect(node().open, isFalse);
    node().onPressed!();
    expect(node().open, isTrue);
    expect(node().iconPosition, ButtonIconPosition.leading);

    final InheritedWidget branch =
        (group.build() as Collection).children.last as InheritedWidget;
    final ArcaneSidebarItem leaf =
        (branch.child as Collection).children.single as ArcaneSidebarItem;
    final SidebarButton row =
        leaf.build(inside(branch)).button as SidebarButton;
    expect((row.nested, row.open), (true, null));
    // Its stem hangs under the mark of the row above, one level further in.
    expect(row.rails, <bool>[false]);
    expect(row.stem, node().stem + 16);
  });

  test('every window that Escape closes has a caption button', () {
    void close() {}
    final ArcaneDialog quiet = ArcaneDialog(
      onClose: close,
      showCloseButton: false,
      child: const Text('Body'),
    );
    expect(quiet.closesFromTitle(win95), isTrue);
    expect(quiet.closesFromTitle(ArcaneTheme.shadcn), isFalse);
    expect(
      ArcaneDialog(
        onClose: close,
        showCloseButton: false,
        escapeCloses: false,
        child: const Text('Body'),
      ).closesFromTitle(win95),
      isFalse,
    );
    expect(
      const ArcaneDialog(child: Text('Body')).closesFromTitle(win95),
      isFalse,
    );
  });

  test('wizard steps are push buttons', () {
    const ArcanePagination pager = ArcanePagination.simple(
      currentPage: 2,
      totalPages: 3,
      onPageChange: _ignore,
    );
    Set<ButtonVariant> variants(ArcaneTheme theme) => nested(
      pager.build(_context(theme)),
      _context(theme),
    ).whereType<Button>().map((Button button) => button.variant).toSet();
    expect(variants(win95), <ButtonVariant>{ButtonVariant.outline});
    expect(
      variants(ArcaneTheme.shadcn),
      isNot(contains(ButtonVariant.outline)),
    );
  });

  test('a selected row turns its plain text white', () {
    DataTableView view(ArcaneTheme theme) {
      final StateBinding table = StateBinding(
        DataTable<int>(
          items: const <int>[1, 2],
          selectable: true,
          columns: <DataColumn<int>>[
            DataColumn<int>(header: 'Id', builder: (int row) => Text('$row')),
          ],
        ),
        _context(theme),
        (void Function() change) => change(),
      );
      addTearDown(table.dispose);
      (table.build() as DataTableView).rows.first.toggle!();
      return table.build() as DataTableView;
    }

    List<int?> inks(ArcaneTheme theme) => <int?>[
      for (final TableRecord row in view(theme).rows)
        (row.cells.single as Text).style?.color?.value,
    ];
    expect(inks(win95), <int?>[palette.primaryForeground, null]);
    for (final ArcaneTheme theme in <ArcaneTheme>[
      ArcaneTheme.shadcn,
      win95.preferences(highContrast: true),
    ]) {
      expect(inks(theme), <int?>[null, null]);
    }

    final DataTableView table = view(win95);
    ButtonVariant opener(ArcaneTheme theme) =>
        table.openButton(table.rows.first, theme).variant;
    expect(opener(win95), ButtonVariant.outline);
    expect(opener(ArcaneTheme.shadcn), ButtonVariant.link);
  });

  test('labels follow the chrome of the shell', () {
    LabelFace badge(BadgeVariant variant) => LabelFace.badge(
      win95,
      ArcaneStatusBadge(label: 'Ready', variant: variant),
    )!;
    expect(badge(BadgeVariant.status).bevel, Bevel.pane);
    expect(badge(BadgeVariant.secondary).bevel, Bevel.band);
    expect(badge(BadgeVariant.errorSolid).bevel, isNull);
    expect(
      LabelFace.keycap(win95, const ArcaneKbd('Esc'))!.bevel,
      Bevel.raised,
    );
  });

  test('a flat card is a group box', () {
    CardFace face(CardVariant variant) => CardFace(
      win95,
      card: Card(variant: variant, child: const Text('Body')),
    );
    expect(
      (face(CardVariant.outlined).etched, face(CardVariant.outlined).raised),
      (true, false),
    );
    expect(face(CardVariant.elevated).raised, isTrue);
    expect(face(CardVariant.ghost).etched, isFalse);
  });

  test('a card brightens under the pointer', () {
    for (final bool dark in <bool>[false, true]) {
      final CardFace face = CardFace(win95.preferences(dark: dark));
      expect(
        contrastRatio(face.hoverBackground, face.background),
        greaterThan(1.1),
      );
      expect(
        contrastRatio(face.ink, face.hoverBackground),
        greaterThanOrEqualTo(4.5),
      );
    }
  });

  test('the selected tab rises over its neighbors', () {
    final TabFace tab = TabFace.resolve(win95)!;
    expect(tab.height(true) - tab.height(false), 4);
    expect(tab.horizontal(true) - tab.horizontal(false), 2);
  });

  List<Widget> built(StatefulWidget widget, ArcaneTheme theme) {
    final BuildContext context = _context(theme);
    final StateBinding binding = StateBinding(
      widget,
      context,
      (void Function() change) => change(),
    );
    addTearDown(binding.dispose);
    return nested(binding.build(), context).toList();
  }

  test('a search clears itself from inside its field where that has room', () {
    const Search search = Search(label: 'Books', value: 'walden');
    final Set<ArcaneTheme> narrow = <ArcaneTheme>{
      ArcaneTheme.ascii,
      ArcaneTheme.minimalism,
    };
    for (final ArcaneTheme theme in ArcaneTheme.presets) {
      final List<Widget> parts = built(search, theme);
      final Button? inside =
          parts.whereType<TextInput>().single.suffix as Button?;
      final Iterable<ClearButton> beside = parts.whereType<ClearButton>();
      expect(
        (inside?.semanticLabel, beside.length),
        narrow.contains(theme) ? (null, 1) : ('Clear search', 0),
        reason: theme.name,
      );
    }
  });

  test('a month and a sorted column point with drawn arrows', () {
    final List<Button> month =
        built(
              ArcaneCalendar(selected: DateTime(2026, 4, 24), onSelect: (_) {}),
              win95,
            )
            .whereType<CalendarButton>()
            .where((part) => !part.day && !part.todayAction)
            .toList();
    expect(month.map((Button arrow) => arrow.label), <String?>[null, null]);
    expect(month.map((Button arrow) => arrow.icon), everyElement(isNotNull));

    final StateBinding table = StateBinding(
      DataTable<int>(
        items: const <int>[1854, 1884],
        columns: <DataColumn<int>>[
          DataColumn<int>(
            header: 'Year',
            sortable: true,
            compare: (int a, int b) => a.compareTo(b),
            builder: (int year) => Text('$year'),
          ),
        ],
      ),
      _context(win95),
      (void Function() change) => change(),
    );
    addTearDown(table.dispose);
    Button heading(ArcaneTheme theme) =>
        (table.build() as DataTableView).heading(0, theme) as Button;
    (String?, String?) sorted(ArcaneTheme theme) =>
        (heading(theme).label, heading(theme).icon?.name);
    expect(sorted(win95), ('Year', 'chevronsUpDown'));
    heading(win95).onPressed!();
    expect(sorted(win95), ('Year', 'chevronUp'));
    expect(sorted(ArcaneTheme.shadcn), ('Year', 'arrowUp'));
    expect(sorted(ArcaneTheme.neon), ('Year ↑', null));
  });

  test('one day of a month answers the Tab key', () {
    List<CalendarButton> stops(DateTime? selected) => built(
      ArcaneCalendar(
        month: DateTime(2026, 4),
        selected: selected,
        onSelect: (_) {},
      ),
      win95,
    ).whereType<CalendarButton>().where((part) => part.tabStop).toList();
    expect(stops(DateTime(2026, 4, 24)).single.date, DateTime.utc(2026, 4, 24));
    expect(stops(null).single.date, DateTime.utc(2026, 4));
  });

  test('an hourglass only grows by whole multiples', () {
    double size(double? size) =>
        MeterFace.spinner(win95, ArcaneLoadingSpinner(size: size))!.spinnerSize;
    expect(
      <double>[size(null), size(16), size(32), size(48), size(80)],
      [26, 26, 26, 52, 78],
    );
    expect(hourglassStripFor(1, multiple: 2), same(hourglassStripFor(2)));
    expect(hourglassStripFor(1, multiple: 3), same(hourglassStripFor(3)));
    expect(hourglassStripFor(1.5), same(hourglassStripFor(2)));
  });

  test('a figure stands in a sunken readout', () {
    final BuildContext context = _context(win95);
    for (final Widget card in <Widget>[
      const StatCard(label: 'Books', value: '61').build(context),
      const ArcaneSlotCounter(minValue: 0, maxValue: 9).display(7, win95),
    ]) {
      final Iterable<Container> wells = nested(
        card is StatelessWidget ? card.build(context) : card,
        context,
      ).whereType<Container>().where((box) => _boxes(box).length == 5);
      expect(_boxes(wells.first), <int>[
        edges.highlight,
        edges.shade,
        edges.light,
        edges.dark,
        palette.input,
      ]);
    }
  });

  test('a panel hangs from the leading edge of its button', () {
    FloatingPosition position(ArcaneTheme theme, FloatingPosition asked) =>
        (ArcanePopover(
          trigger: const Text('Page width'),
          content: const Text('Wide'),
          position: asked,
        ).build(_context(theme)) as ArcaneHoverCard).position;
    expect(
      position(win95, FloatingPosition.bottom),
      FloatingPosition.bottomStart,
    );
    expect(position(win95, FloatingPosition.top), FloatingPosition.topStart);
    expect(position(win95, FloatingPosition.right), FloatingPosition.right);
    for (final ArcaneTheme theme in _others) {
      expect(
        position(theme, FloatingPosition.bottom),
        FloatingPosition.bottom,
        reason: theme.name,
      );
    }
  });

  test('a field knows whether its mark comes before the text', () {
    void ignore(bool _) {}
    final Widget mark = ArcaneCheckbox(checked: true, onChanged: ignore);
    const Widget note = ArcaneFieldDescription('Two days before');
    bool leads(List<Widget> children) => ArcaneFormField(
      orientation: FieldOrientation.horizontal,
      children: children,
    ).scope('remind').leads;
    expect(leads(<Widget>[mark, note]), isTrue);
    expect(leads(<Widget>[note, mark]), isFalse);
    expect(leads(<Widget>[mark]), isFalse);
  });

  test('accent text and links share one ink in the dark', () {
    final ArcaneTheme dark = win95.preferences(dark: true);
    final ThemePalette roles = dark.colors.roles!;
    expect(dark.colors.accentInk, roles.accent);
    expect(TextColor.accent.resolve(dark.colors), roles.accent);
    expect(
      dark.buttonFace(ButtonVariant.link, ButtonSize.md)!.ink,
      roles.accent,
    );
    expect(contrastRatio(roles.accent, roles.card), greaterThanOrEqualTo(4.5));
  });
}

void _ignore(int _) {}

Widget _row(BuildContext _, int item, int _) => Text('$item');
