import 'package:arcane_ui/arcane_ui.dart';
import 'package:arcane_ui/calendar_face.dart';
import 'package:test/test.dart';

import 'nested.dart';

StateBinding _mount(StatefulWidget widget, ArcaneTheme theme) {
  final StateBinding binding = StateBinding(
    widget,
    themed(theme),
    (void Function() change) => change(),
  );
  addTearDown(binding.dispose);
  return binding;
}

final List<ArcaneTheme> _modes = <ArcaneTheme>[
  for (final bool dark in <bool>[false, true])
    ArcaneTheme.neubrutalism.preferences(dark: dark),
];

void main() {
  test('links are bold ink over a two pixel line', () {
    for (final ArcaneTheme theme in _modes) {
      final TextStyle link = const Text.link('Read more').resolve(theme);
      expect(link.color?.value, theme.colors.ink);
      expect(link.fontWeight, FontWeight.bold);
      expect(link.decorationThickness, 2);
    }
  });

  test('a link of a trail turns its ink over on the fill of the pointer', () {
    const BreadcrumbTrail trail = BreadcrumbTrail(
      ArcaneBreadcrumbs(items: <BreadcrumbItem>[BreadcrumbItem(label: 'Home')]),
    );
    for (final ArcaneTheme theme in _modes) {
      final BreadcrumbFace crumbs = BreadcrumbFace(theme, trail);
      final int ink = theme.colors.roles!.primaryForeground;
      expect((crumbs.hover, crumbs.held), (ink, ink));
    }
  });

  test('search results start near the edge of their panel', () {
    for (final ArcaneTheme theme in _modes) {
      final StateBinding search = _mount(
        const Search(
          value: 'a',
          showDropdown: true,
          results: <SearchResult>[
            SearchResult(title: 'Walden', subtitle: 'Henry David Thoreau'),
          ],
        ),
        theme,
      );
      final Card panel = (search.build() as Collection).children
          .whereType<Card>()
          .single;
      expect(panel.padding, const EdgeInsets.all(6));
    }
  });

  test('stars take the ink of the button they stand on', () {
    for (final ArcaneTheme theme in _modes) {
      for (final bool interactive in <bool>[false, true]) {
        final Iterable<Widget> stars = built(
          RatingStars(rating: 3, interactive: interactive),
          theme,
        );
        final List<Widget> marks = <Widget>[
          ...stars.whereType<Icon>(),
          for (final Button star in stars.whereType<Button>()) star.child!,
        ];
        expect(marks, isNotEmpty);
        for (final Widget mark in marks) {
          expect((mark as Icon).color, isNull);
        }
      }
    }
  });

  test('marks of a list are printed on tiles', () {
    for (final ArcaneTheme theme in _modes) {
      final ThemePalette palette = theme.colors.roles!;
      final List<ListMarker> marks =
          <Widget>[
            const ArcaneCheckItem(text: 'Offline reading'),
            const ArcaneFeatureRow(feature: 'Shared shelves'),
            const ArcaneFeatureRow(
              feature: 'Priority support',
              included: false,
            ),
          ].map((Widget row) {
            return built(row, theme).whereType<ListMarker>().single;
          }).toList();
      expect(marks.map((ListMarker mark) => mark.fill?.value), <int>[
        palette.primary,
        palette.primary,
        theme.colors.roles!.muted,
      ]);
      for (final ListMarker mark in marks) {
        expect(mark.line, isNotNull);
        expect(
          contrastRatio(mark.color.value, mark.fill!.value),
          greaterThanOrEqualTo(3),
        );
      }
    }
  });

  test('an empty table keeps its frame and drops the selection', () {
    final DataTable<int> table = DataTable<int>(
      items: const <int>[],
      columns: <DataColumn<int>>[
        DataColumn<int>(header: 'Score', builder: (int i) => Text('$i')),
      ],
      selectable: true,
      emptyMessage: 'No scores yet',
    );
    final DataTableView view =
        _mount(table, _modes.first).build() as DataTableView;
    expect(view.emptyMessage, 'No scores yet');
    expect(view.headings.single.title, 'Score');
    expect(view.selectable, isFalse);
    expect(
      _mount(table, ArcaneTheme.neon).build(),
      isA<Text>().having((Text t) => t.data, 'message', 'No scores yet'),
    );
  });

  test('a counter frames every digit', () {
    final Iterable<Widget> parts = built(
      const ArcaneSlotCounter(fixedValue: 3287).display(3287, _modes.first),
      _modes.first,
    );
    expect(
      parts
          .whereType<Container>()
          .where((Container part) => part.decoration?.border != null)
          .map((Container part) => (part.child! as Text).data),
      <String>['3', '2', '8', '7'],
    );
  });

  test('a plain code runs over slots and reports the whole code', () {
    final List<String> changes = <String>[], completed = <String>[];
    ArcaneOtpInput code({String? value}) => ArcaneOtpInput.fourDigit(
      value: value,
      onChanged: changes.add,
      onComplete: completed.add,
    );
    final StateBinding binding = _mount(code(), _modes.first);
    OtpSlots view() => binding.build() as OtpSlots;
    expect(view().values, <String>['', '', '', '']);
    expect(view().separatorPosition, 2);

    view().edit(0, '4');
    view().edit(2, '7');
    expect(changes, <String>['4', '47']);
    // The parent hands the code back. The gap stays where the reader left it.
    binding.update(code(value: '47'));
    expect(view().values, <String>['4', '', '7', '']);

    view().edit(0, '1852');
    expect(view().values, <String>['1', '8', '5', '2']);
    expect(completed, <String>['1852']);

    binding.update(code(value: '30'));
    expect(view().values, <String>['3', '0', '', '']);
  });

  test('days inside a range share one band and stay legible', () {
    for (final ArcaneTheme theme in _modes) {
      final StateBinding month = _mount(
        ArcaneCalendar(
          mode: CalendarMode.range,
          selectedRange: DateRange(
            start: DateTime(2026, 4, 14),
            end: DateTime(2026, 4, 17),
          ),
          onRangeSelect: (_) {},
        ),
        theme,
      );
      final List<CalendarButton> days = built(
        month.build(),
        theme,
      ).whereType<CalendarButton>().where((CalendarButton d) => d.day).toList();
      final Iterable<CalendarButton> run = days.where(
        (CalendarButton d) => d.active,
      );
      expect(run.map((CalendarButton d) => d.label), <String>[
        '14',
        '15',
        '16',
        '17',
      ]);
      expect(run.map((CalendarButton d) => d.band != null), <bool>[
        false,
        true,
        true,
        false,
      ]);
      final int page = theme.colors.roles!.card;
      for (final CalendarButton day in days) {
        expect(day.opacity, 1);
        expect(
          contrastRatio(day.ink, day.fill == 0 ? page : day.fill),
          greaterThanOrEqualTo(4.5),
          reason: '${day.label} in ${theme.colors.background}',
        );
      }
    }
  });

  test('a dropdown entry says its description once', () {
    ArcaneSidebarItem row(ArcaneDropdownItemStyle variant) => built(
      ArcaneDropdownItem(
        label: 'Guides',
        href: '/guides',
        icon: ArcaneIcon.check(),
        description: 'Step by step',
        variant: variant,
      ),
      _modes.first,
    ).whereType<ArcaneSidebarItem>().single;
    final ArcaneSidebarItem simple = row(ArcaneDropdownItemStyle.simple);
    expect(simple.tooltip, isNull);
    expect(simple.menu, isTrue);
    expect(row(ArcaneDropdownItemStyle.compact).tooltip, 'Step by step');
  });
}
