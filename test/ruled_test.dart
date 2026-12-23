import 'package:arcane_ui/alert_face.dart';
import 'package:arcane_ui/arcane_ui.dart';
import 'package:arcane_ui/calendar_face.dart';
import 'package:arcane_ui/card_face.dart';
import 'package:arcane_ui/label_face.dart';
import 'package:arcane_ui/meter_face.dart';
import 'package:arcane_ui/pagination_face.dart';
import 'package:arcane_ui/resize_face.dart';
import 'package:arcane_ui/sidebar_face.dart';
import 'package:arcane_ui/src/running_head.dart';
import 'package:arcane_ui/tab_face.dart';
import 'package:arcane_ui/toggle_face.dart';
import 'package:test/test.dart';

import 'nested.dart';

BuildContext _context(ArcaneTheme theme) => BuildContext(
  (type) => type == Theme ? Theme(data: theme, child: const Text('')) : null,
  services: PlatformServices(),
  confirm: (_, _) async => false,
  notify: (_) {},
);

void main() {
  final ArcaneTheme minimalism = ArcaneTheme.presets.singleWhere(
    (preset) => preset.controls.buttonStyle == ButtonStyleId.minimalism,
  );

  test('a ruled border keeps the color of its foot', () {
    const border = Border.ruled(
      color: Color(0xff101014),
      foot: Color(0xffb9b5ac),
    );
    expect(border.ruled, isTrue);
    expect(border.foot, const Color(0xffb9b5ac));
    expect(border.width, 1);
    expect(const Border(color: Color(0xff101014)).ruled, isFalse);
  });

  test('words without a style of their own are a label', () {
    expect(const Text('Save').bare, 'Save');
    expect(const Text('Save', muted: true).bare, isNull);
    expect(const Text('Save', weight: FontWeight.bold).bare, isNull);
    expect(const Text('Save', color: TextColor.info).bare, isNull);
    expect(const Text.heading2('Save').bare, isNull);
  });

  for (final dark in [false, true]) {
    final theme = minimalism.preferences(dark: dark);
    final ThemePalette roles = theme.colors.roles!;

    group('Minimalism ${dark ? 'dark' : 'light'}', () {
      test('marks the selected tab by weight and by a rule', () {
        final TabFace face = TabFace.resolve(theme)!;
        expect(face.ruled, isTrue);
        expect(face.weight(true), 700);
        expect(face.weight(false), 400);
        expect(contrastRatio(face.rule, roles.background), greaterThan(3));
        expect(contrastRatio(face.ruleOn, roles.background), greaterThan(7));
        for (final preset in ArcaneTheme.presets) {
          final TabFace other = TabFace.resolve(preset)!;
          expect(other.ruled, other.minimal);
        }
      });

      test('stands page numbers on one rule', () {
        final PaginationFace face = PaginationFace.resolve(theme)!;
        expect(face.gap, 0);
        expect(face.rule(true), greaterThan(face.rule(false)));
        expect(face.rule(false), greaterThan(0));
        expect(face.weight(true), greaterThan(face.weight(false)));
        final PaginationFace filled = PaginationFace.resolve(
          theme,
          variant: PaginationStyle.filled,
        )!;
        expect(filled.rule(true), 0);
      });

      test('underlines the current page and a pressed segment', () {
        SidebarButton row(bool selected) => SidebarButton(
          SidebarFace.resolve(theme)!,
          Button(label: 'Themes', onPressed: () {}),
          selected: selected,
        );
        expect(row(true).rule, greaterThan(row(false).rule));
        expect(row(true).ruleInk, roles.foreground);

        ToggleFace segment(bool pressed) => ToggleFace(
          Button(label: 'Week', pressed: pressed, onPressed: () {}),
          theme,
          grouped: true,
        );
        expect(segment(true).rule, greaterThan(segment(false).rule));
        expect(segment(false).rule, greaterThan(0));
        expect(segment(true).ruleInk, roles.foreground);
      });

      test('graduates sliders and dials', () {
        final MeterFace face = MeterFace.resolve(theme)!;
        expect(face.scale(const ArcaneSlider(value: 40)), 10);
        expect(
          face.scale(const ArcaneSlider(value: 40, max: 60, step: 20)),
          anyOf(3, 10),
        );
        for (final double size in [24, 64, 400]) {
          final int ticks = face.ringTicks(
            ArcaneCircularProgress(value: .5, size: size),
          );
          expect(ticks % 4, 0);
          expect(ticks, inInclusiveRange(12, 120));
        }
        expect(contrastRatio(face.barTrack, roles.card), greaterThan(3));
      });

      test('hangs panels from a rule and closes only outlined ones', () {
        bool ruled(Card card) => CardFace.resolve(theme, card)!.ruled;
        expect(ruled(const Card()), isTrue);
        expect(ruled(const Card(variant: CardVariant.outlined)), isFalse);
        expect(ruled(const Card(variant: CardVariant.ghost)), isFalse);

        bool toned(AlertStyle style) => AlertFace.resolve(
          theme,
          AlertBody(ArcaneAlert.info(message: 'Saved', variant: style), null),
        )!.ruled;
        expect(toned(AlertStyle.subtle), isTrue);
        expect(toned(AlertStyle.outline), isFalse);
        expect(ResizeFace.resolve(theme)!.ticked, isTrue);
      });

      test('marks a status with a square', () {
        final LabelFace face = LabelFace.badge(
          theme,
          const ArcaneStatusBadge(label: 'Online', status: StatusType.online),
        )!;
        expect(face.shape, LabelMark.square);
        expect(contrastRatio(face.ink, roles.background), greaterThan(4.5));
      });

      test('joins the days inside a range', () {
        final Widget month = CalendarFace.resolve(theme)!.build(
          month: DateTime.utc(2026, 4),
          today: DateTime.utc(2026, 4, 2),
          range: DateRange(
            start: DateTime.utc(2026, 4, 6),
            end: DateTime.utc(2026, 4, 9),
          ),
          firstDay: DateTime.sunday,
          offset: 3,
          weekNumbers: false,
          showToday: false,
          previous: null,
          next: null,
          goToday: null,
          hint: null,
          day: (day) => Button(label: '$day', onPressed: () {}),
        );
        final List<String> joined = [
          for (final Widget day in nested(month, _context(theme)))
            if (day is CalendarButton && day.tinted) day.label!,
        ];
        expect(joined, ['7', '8']);
      });
    });
  }

  test('Minimalism leads a label to its value with dots', () {
    for (final ArcaneTheme theme in ArcaneTheme.presets) {
      expect(
        const ArcaneSpecRow(
          label: 'Dart',
          value: '3.13',
        ).build(_context(theme)),
        theme == minimalism ? isA<LeaderRow>() : isA<Wrap>(),
        reason: theme.name,
      );
    }
  });

  test('tools in a ruled header bring no rules along', () {
    for (final ArcaneTheme theme in ArcaneTheme.presets) {
      for (final bool bar in <bool>[false, true]) {
        final double? gap = switch (theme.controls.buttonStyle) {
          ButtonStyleId.minimalism => 8,
          ButtonStyleId.studio => 4,
          ButtonStyleId.arcane when bar => 4,
          ButtonStyleId.neon ||
          ButtonStyleId.neubrutalism ||
          ButtonStyleId.shadcn when bar => 8,
          ButtonStyleId.win95 when bar => 2,
          _ => null,
        };
        final Widget tools = firstBuild(
          HeaderTools(bar: bar, children: const <Widget>[Text('Share')]),
          _context(theme),
        );
        // The head of a book page already has rules of its own.
        final bool head =
            !bar && theme.controls.buttonStyle == ButtonStyleId.knowledgeBase;
        expect(tools, head ? isA<WithinHead>() : isNot(isA<WithinHead>()));
        expect(
          tools is WithinHead ? tools.child : tools,
          gap == null
              ? isA<ArcaneToolbar>()
              : isA<HeldContent>().having(
                  (HeldContent held) => (held.child as Wrap).spacing,
                  'spacing',
                  gap,
                ),
          reason: '${theme.name}, bar $bar',
        );
      }
    }
  });

  test('the slides of a Minimalism carousel are numbered like pages', () {
    final BuildContext context = _context(minimalism);
    final StateBinding carousel = StateBinding(
      const ArcaneNavigableCarousel(
        children: <Widget>[Text('Walden'), Text('Dracula'), Text('Emma')],
      ),
      context,
      (void Function() change) => change(),
    );
    addTearDown(carousel.dispose);
    List<PageButton> pages() =>
        nested(carousel.build(), context).whereType<PageButton>().toList();
    expect(pages().map((PageButton page) => page.semanticLabel), <String>[
      'Previous slide',
      for (int i = 1; i <= 3; i++) 'Slide $i of 3',
      'Next slide',
    ]);
    pages()[2].onPressed!();
    expect(
      pages().singleWhere((PageButton page) => page.current).semanticLabel,
      'Slide 2 of 3',
    );
  });

  test('rules divide the rows of a sidebar and mark the current one', () {
    SidebarButton row({
      bool selected = false,
      bool nested = false,
      bool divided = true,
    }) => SidebarButton(
      SidebarFace.resolve(minimalism)!,
      Button(label: 'Themes', onPressed: () {}),
      selected: selected,
      nested: nested,
      divided: divided,
    );
    expect(row(divided: false).rule, 0);
    expect(row().rule, greaterThan(0));
    expect(row(selected: true).rule, greaterThan(row().rule));
    expect(row(nested: true).indent, greaterThan(row().indent));
  });

  test('initials in a Minimalism group keep clear of the next portrait', () {
    double width(ArcaneTheme theme) {
      const ArcaneAvatarGroup group = ArcaneAvatarGroup.toRight(
        avatars: <ArcaneAvatar>[
          ArcaneAvatar(initials: 'HT'),
          ArcaneAvatar(initials: 'BS'),
        ],
      );
      final AvatarGroupViewport view =
          group.build(_context(theme)) as AvatarGroupViewport;
      return (view.child as SizedBox).width!;
    }

    final ArcaneTheme shadcn = ArcaneTheme.presets.singleWhere(
      (ArcaneTheme theme) => theme.controls.buttonStyle == ButtonStyleId.shadcn,
    );
    expect(width(minimalism), greaterThan(width(shadcn)));
  });
}
