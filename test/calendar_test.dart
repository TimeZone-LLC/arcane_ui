import 'dart:math' as math;

import 'package:arcane_ui/arcane_ui.dart';
import 'package:arcane_ui/calendar_face.dart';
import 'package:test/test.dart';

import 'nested.dart';

BuildContext _host(ArcaneTheme theme, {bool popup = false}) => BuildContext(
  (Type type) => switch (type) {
    const (Theme) => Theme(data: theme, child: const SizedBox.shrink()),
    const (CalendarPopup) when popup => const CalendarPopup(
      child: SizedBox.shrink(),
    ),
    _ => null,
  },
  services: PlatformServices(),
  confirm: (_, _) async => false,
  notify: (_) {},
);

/// The parts of April 2026 in [width] pixels.
List<Widget> _month(
  ArcaneTheme theme,
  double width, {
  bool touch = true,
  bool popup = false,
  bool weekNumbers = false,
  double textScale = 1,
}) {
  final BuildContext context = _host(theme, popup: popup);
  final StateBinding month = StateBinding(
    ArcaneCalendar(
      selected: DateTime(2026, 4, 24),
      showWeekNumbers: weekNumbers,
      onSelect: (_) {},
    ),
    context,
    (void Function() update) => update(),
  );
  addTearDown(month.dispose);
  return nested(
    month.build(),
    context,
    bounds: BoxConstraints(maxWidth: width, touch: touch, textScale: textScale),
  ).toList();
}

Iterable<CalendarButton> _days(List<Widget> parts) =>
    parts.whereType<CalendarButton>().where((CalendarButton part) => part.day);

Iterable<SingleChildScrollView> _scrolls(List<Widget> parts) =>
    parts.whereType<SingleChildScrollView>();

void main() {
  test('one day of a month answers the Tab key', () {
    List<int> stops({int? chosen, int today = 2, int firstOpen = 1}) {
      final ArcaneTheme theme = ArcaneTheme.presets.first;
      final Widget month = CalendarFace.resolve(theme)!.build(
        month: DateTime.utc(2026, 4),
        today: DateTime.utc(2026, 4, today),
        range: null,
        firstDay: DateTime.sunday,
        offset: 3,
        weekNumbers: false,
        showToday: false,
        previous: null,
        next: null,
        goToday: null,
        hint: null,
        day: (int day) => Button(
          label: '$day',
          pressed: day == chosen,
          disabled: day < firstOpen,
          onPressed: () {},
        ),
      );
      return <int>[
        for (final CalendarButton day in _days(
          nested(month, _host(theme)).toList(),
        ))
          if (day.tabStop) day.date!.day,
      ];
    }

    expect(stops(chosen: 24), <int>[24]);
    expect(stops(), <int>[2]);
    expect(stops(firstOpen: 9), <int>[9]);
  });

  test('a day is as large as a finger at every phone width', () {
    for (final ArcaneTheme theme in ArcaneTheme.presets) {
      for (final bool popup in <bool>[false, true]) {
        for (final bool weekNumbers in <bool>[false, true]) {
          for (final double width in <double>[288, 312, 328, 343, 358, 700]) {
            for (final CalendarButton day in _days(
              _month(theme, width, popup: popup, weekNumbers: weekNumbers),
            )) {
              final String reason = '${theme.name} $width popup $popup';
              // The smallest phones share their width between the days.
              final bool tight = width < (popup && !weekNumbers ? 312 : 328);
              expect(
                day.width,
                greaterThanOrEqualTo(tight ? 36 : 44),
                reason: reason,
              );
              expect(day.minHeight, greaterThanOrEqualTo(44), reason: reason);
              expect(day.height, greaterThanOrEqualTo(44), reason: reason);
            }
          }
        }
      }
    }
  });

  test('a month with week numbers fits a phone', () {
    for (final ArcaneTheme theme in ArcaneTheme.presets) {
      for (final double width in <double>[288, 328, 343, 358]) {
        expect(
          _scrolls(_month(theme, width, weekNumbers: true)),
          isEmpty,
          reason: '${theme.name} $width',
        );
      }
      expect(_scrolls(_month(theme, 312, popup: true)), isEmpty);
    }
  });

  test('a month with week numbers fits the frame of a small phone', () {
    for (final ArcaneTheme theme in ArcaneTheme.presets) {
      final List<Widget> parts = _month(theme, 264, weekNumbers: true);
      expect(_scrolls(parts), isEmpty, reason: theme.name);
      for (final CalendarButton day in _days(parts)) {
        expect(
          day.width,
          greaterThanOrEqualTo(CalendarFace.leastDayByWeek),
          reason: theme.name,
        );
      }
    }
  });

  /// Widest name of a weekday in the typeface of [face], in its own size.
  double letters(CalendarFace face, String name) =>
      face.ascii || face.neon || face.minimal
      ? .602 * name.length
      : const <double>[1.04, 1.7, 2.46][name.length - 1];

  test('large text neither breaks a day nor joins the weekdays', () {
    for (final ArcaneTheme theme in ArcaneTheme.presets) {
      final CalendarFace face = CalendarFace.resolve(theme)!;
      final double digits = switch (face.style) {
        ButtonStyleId.ascii ||
        ButtonStyleId.minimalism ||
        ButtonStyleId.neon => 1.204,
        ButtonStyleId.win95 => 1.143,
        ButtonStyleId.knowledgeBase => 1.084,
        ButtonStyleId.neubrutalism => 1.256,
        _ => 1.32,
      };
      for (final bool touch in <bool>[false, true]) {
        for (final bool popup in <bool>[false, true]) {
          for (final double textScale in <double>[1, 1.3, 1.6, 2]) {
            for (final double width in <double>[190, 220, 288, 302, 358, 700]) {
              final List<Widget> parts = _month(
                theme,
                width,
                touch: touch,
                popup: popup,
                textScale: textScale,
              );
              final String reason =
                  '${theme.name} $width x $textScale '
                  'touch $touch popup $popup';
              for (final CalendarButton day in _days(parts)) {
                expect(
                  digits * day.sizePx * textScale +
                      math.max(2 * day.lineWidth, 3 * (textScale - 1)),
                  lessThanOrEqualTo(day.width),
                  reason: '$reason ${day.label}',
                );
              }
              if (face.book) continue;
              final CalendarWeekdays head = parts
                  .whereType<CalendarWeekdays>()
                  .single;
              final double column = _days(parts).first.width + head.spacing;
              for (final Container cell in head.children.cast<Container>()) {
                final Text name = cell.child! as Text;
                expect(
                  letters(face, name.data) * name.style!.fontSize! * textScale,
                  lessThan(column),
                  reason: '$reason ${name.data}',
                );
              }
            }
          }
        }
      }
    }
  });

  test('the arrows of a month hold their marks at large text', () {
    for (final ArcaneTheme theme in ArcaneTheme.presets) {
      for (final double textScale in <double>[1, 2]) {
        final Iterable<CalendarButton> arrows = _month(
          theme,
          358,
          textScale: textScale,
        ).whereType<CalendarButton>().where((button) => button.turn != 0);
        expect(arrows, hasLength(2));
        for (final CalendarButton arrow in arrows) {
          final ArcaneGlyph? mark = arrow.icon;
          if (mark == null) continue;
          expect(
            mark.size.pixels * textScale,
            lessThanOrEqualTo(arrow.width),
            reason: '${theme.name} x $textScale',
          );
        }
      }
    }
  });

  test('weekdays keep their three letters at the normal text size', () {
    for (final ArcaneTheme theme in ArcaneTheme.presets) {
      final CalendarFace face = CalendarFace.resolve(theme)!;
      final int length = face.classic || face.shadcn || face.studio ? 2 : 3;
      for (final double width in <double>[264, 288, 320, 358, 700]) {
        for (final bool popup in <bool>[false, true]) {
          final CalendarWeekdays head = _month(
            theme,
            width,
            popup: popup,
          ).whereType<CalendarWeekdays>().single;
          expect(
            head.children.map(
              (Widget cell) => ((cell as Container).child! as Text).data.length,
            ),
            everyElement(length),
            reason: '${theme.name} $width popup $popup',
          );
        }
      }
    }
  });

  test('only the days scroll in a column that cannot hold a week', () {
    for (final ArcaneTheme theme in ArcaneTheme.presets) {
      final List<Widget> parts = _month(theme, 240);
      final SingleChildScrollView days = _scrolls(parts).single;
      final List<Widget> inside = nested(days, _host(theme)).toList();
      expect(_days(inside), hasLength(42), reason: theme.name);
      expect(inside.whereType<CalendarWeekdays>(), hasLength(1));
      expect(
        inside.whereType<CalendarButton>().where((part) => !part.day),
        isEmpty,
        reason: 'the month arrows of ${theme.name} stay in view',
      );
      final double room =
          (_scrolls(_month(theme, 256, textScale: 1.9)).firstOrNull?.child
                  as SizedBox?)
              ?.width ??
          256;
      expect(room, room.roundToDouble(), reason: theme.name);
    }
  });

  test('week numbers keep room for two digits on a small phone', () {
    for (final ArcaneTheme theme in ArcaneTheme.presets) {
      for (final double width in <double>[240, 288]) {
        final Container week = _month(theme, width, weekNumbers: true)
            .whereType<Container>()
            .firstWhere(
              (Container box) => switch (box.child) {
                Text(data: '14') => true,
                _ => false,
              },
            );
        expect(week.width, greaterThanOrEqualTo(20), reason: theme.name);
      }
    }
  });

  test('slabs of month buttons stay off the frame of a full popup', () {
    List<double> insets(double width) => <double>[
      for (final Padding part in _month(
        ArcaneTheme.neubrutalism,
        width,
        popup: true,
      ).whereType<Padding>())
        if (part.child case Row(:final List<Widget> children)
            when children.any((Widget child) => child is CalendarButton))
          part.padding!.right,
    ];
    expect(insets(310), <double>[10, 10]);
    expect(insets(343), isEmpty);
  });

  test('a mouse keeps the compact month of a dropdown', () {
    for (final ArcaneTheme theme in ArcaneTheme.presets) {
      final List<Widget> parts = _month(theme, 220, touch: false, popup: true);
      expect(_scrolls(parts), isEmpty, reason: theme.name);
      expect(_days(parts).first.width, lessThan(32), reason: theme.name);
    }
  });

  test('days grow with the text', () {
    for (final ArcaneTheme theme in ArcaneTheme.presets) {
      final CalendarButton day = _days(_month(theme, 358, textScale: 2)).first;
      expect(day.width, greaterThanOrEqualTo(48), reason: theme.name);
      expect(day.minHeight, 88, reason: theme.name);
      expect(
        _scrolls(_month(theme, 336, textScale: 2)),
        isEmpty,
        reason: theme.name,
      );
    }
  });

  test('high contrast shares a phone between seven days', () {
    final ArcaneTheme plain = const ArcaneTheme(
      'Plain',
      columns: Adaptive<int>(compact: 1),
    ).preferences(highContrast: true);
    double column(
      double width, {
      bool weekNumbers = false,
      double textScale = 1,
    }) => _month(plain, width, weekNumbers: weekNumbers, textScale: textScale)
        .whereType<SizedBox>()
        .where((SizedBox box) => box.child is Button)
        .first
        .width!;
    expect(column(288), closeTo(288 / 7, .01));
    expect(_scrolls(_month(plain, 288)), isEmpty);
    expect(_scrolls(_month(plain, 288, weekNumbers: true)), isEmpty);
    expect(_scrolls(_month(plain, 240)), hasLength(1));
    for (final double width in <double>[328, 343, 358]) {
      for (final bool weekNumbers in <bool>[false, true]) {
        final List<Widget> parts = _month(
          plain,
          width,
          weekNumbers: weekNumbers,
        );
        expect(_scrolls(parts), isEmpty, reason: '$width');
        expect(
          column(width, weekNumbers: weekNumbers),
          inInclusiveRange(44, 50),
          reason: '$width',
        );
      }
    }
    expect(column(700), 50);
    expect(column(1200, textScale: 2), 100);
    expect(column(358, textScale: 2), 72);
    expect(_scrolls(_month(plain, 358, textScale: 2)), hasLength(1));
  });

  test('a high contrast month has the keys of a calendar', () {
    for (final ArcaneTheme preset in ArcaneTheme.presets) {
      final ArcaneTheme theme = preset.preferences(highContrast: true);
      final List<Widget> parts = _month(theme, 358);
      expect(
        parts.whereType<CalendarGroup>(),
        hasLength(1),
        reason: theme.name,
      );
      final List<MonthButton> buttons = parts.whereType<MonthButton>().toList();
      final List<MonthButton> days = buttons
          .where((MonthButton button) => button.day)
          .toList();
      expect(days, hasLength(30));
      expect(
        <int>[
          for (final MonthButton day in days)
            if (day.tabStop) day.date!.day,
        ],
        <int>[24],
      );
      // April 2026 starts on a Wednesday, in a week that starts on Sunday.
      for (final MonthButton day in days) {
        expect(day.date, DateTime.utc(2026, 4, int.parse(day.label!)));
        expect(day.column, day.date!.weekday % 7);
      }
      expect(
        <int>[
          for (final MonthButton button in buttons)
            if (button.turn != 0) button.turn,
        ],
        <int>[-1, 1],
      );
    }
  });

  Iterable<CalendarButton> chosen(ArcaneTheme theme, ArcaneCalendar calendar) {
    final BuildContext context = _host(theme);
    final StateBinding month = StateBinding(
      calendar,
      context,
      (void Function() update) => update(),
    );
    addTearDown(month.dispose);
    return _days(
      nested(
        month.build(),
        context,
        bounds: const BoxConstraints(maxWidth: 480),
      ).toList(),
    ).where((CalendarButton day) => day.pressed == true);
  }

  test('a range knows its ends from the days between them', () {
    final ArcaneCalendar calendar = ArcaneCalendar(
      mode: CalendarMode.range,
      selectedRange: DateRange(
        start: DateTime(2026, 4, 6),
        end: DateTime(2026, 4, 10),
      ),
    );
    for (final ArcaneTheme theme in ArcaneTheme.presets) {
      final List<CalendarButton> days = chosen(theme, calendar).toList();
      expect(days.map((CalendarButton day) => day.label), <String>[
        '6',
        '7',
        '8',
        '9',
        '10',
      ], reason: theme.name);
      expect(days.map((CalendarButton day) => day.within), <bool>[
        false,
        true,
        true,
        true,
        false,
      ], reason: theme.name);
      expect(
        days.where((CalendarButton day) => day.dotted).length,
        theme.controls.buttonStyle == ButtonStyleId.neucomic ? 3 : 0,
        reason: theme.name,
      );
    }
  });

  test('every date of a multiple choice is marked', () {
    expect(
      chosen(
        ArcaneTheme.neuComic,
        ArcaneCalendar(
          month: DateTime(2026, 4),
          selectedDates: <DateTime>[
            DateTime(2026, 4, 3),
            DateTime(2026, 4, 17),
          ],
          onSelect: (_) {},
        ),
      ).map((CalendarButton day) => day.label),
      <String>['3', '17'],
    );
  });

  test('the longest range keeps to one line under the Ascii month', () {
    const double cell = .602;
    double sizeAt(double width) {
      final CalendarFace face = CalendarFace.resolve(ArcaneTheme.ascii)!;
      const String range = 'Nov 26, 2026 to Dec 17, 2026';
      final BuildContext context = _host(ArcaneTheme.ascii, popup: true);
      final Text hint = nested(
        face.build(
          month: DateTime.utc(2026, 11),
          today: null,
          range: null,
          firstDay: DateTime.sunday,
          offset: 0,
          weekNumbers: false,
          showToday: false,
          previous: null,
          next: null,
          goToday: null,
          hint: range,
          day: (int day) => Button(label: '$day'),
        ),
        context,
        bounds: BoxConstraints(maxWidth: width),
      ).whereType<Text>().singleWhere((Text text) => text.data == range);
      final double size = hint.style!.fontSize!;
      expect(range.length * size * cell, lessThan(width), reason: '$width');
      return size;
    }

    expect(sizeAt(256), greaterThan(14));
    expect(sizeAt(320), 16);
  });
}
