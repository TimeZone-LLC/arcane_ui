import 'package:arcane_ui/alert_face.dart';
import 'package:arcane_ui/arcane_ui.dart';
import 'package:arcane_ui/calendar_face.dart';
import 'package:arcane_ui/card_face.dart';
import 'package:arcane_ui/disclosure_face.dart';
import 'package:arcane_ui/label_face.dart';
import 'package:arcane_ui/menu_face.dart';
import 'package:arcane_ui/meter_face.dart';
import 'package:arcane_ui/pagination_face.dart';
import 'package:arcane_ui/resize_face.dart';
import 'package:arcane_ui/sidebar_face.dart';
import 'package:arcane_ui/studio_face.dart';
import 'package:arcane_ui/tab_face.dart';
import 'package:arcane_ui/toggle_face.dart';
import 'package:test/test.dart';

import 'nested.dart';

const ArcaneTheme _studio = ArcaneTheme.studio;

/// The family under larger measures and rounder corners.
final ArcaneTheme _bench = ArcaneTheme(
  'Bench',
  columns: ArcaneTheme.grid,
  colors: _studio.colors,
  darkColors: _studio.darkColors,
  radius: 6,
  gap: 10,
  bodySize: 15,
  controls: const ControlConfig(
    heightSm: 28,
    heightMd: 34,
    heightLg: 42,
    paddingX: 12,
    fontSize: 15,
    buttonStyle: ButtonStyleId.studio,
  ),
);

List<ToggleFace> _toggles(
  ArcaneTheme theme, {
  required bool joined,
  ToggleGroupVariant variant = ToggleGroupVariant.defaultVariant,
}) => nested(
  renderToggle(
    ArcaneToggleGroup(
      value: 'all',
      joined: joined,
      variant: variant,
      items: const <ToggleGroupItem>[
        ToggleGroupItem(value: 'all', child: Text('All')),
        ToggleGroupItem(value: 'set', child: Text('Set')),
      ],
      onChanged: (_) {},
    ),
    themed(theme),
  ),
  themed(theme),
).whereType<ToggleFace>().toList();

void main() {
  test('Studio draws a switch with two named halves, the others a thumb', () {
    for (final ArcaneTheme theme in ArcaneTheme.presets) {
      expect(
        ToggleFace.segments(theme),
        identical(theme, _studio),
        reason: theme.name,
      );
      expect(
        ToggleFace.segments(theme.preferences(highContrast: true)),
        isFalse,
      );
    }
    const ToggleSwitch plain = ToggleSwitch(value: true, label: 'Wrap');
    expect(plain.states, ('On', 'Off'));
    expect(SegmentFace.resolve(ArcaneTheme.shadcn, plain), isNull);
    expect(
      SegmentFace.resolve(_studio.preferences(highContrast: true), plain),
      isNull,
    );
  });

  test('a switch passes the names of its states to the host', () {
    for (final ArcaneToggleSwitch toggle in const <ArcaneToggleSwitch>[
      ArcaneToggleSwitch(value: true, states: ('True', 'False')),
      ArcaneToggleSwitch.primary(value: true, states: ('True', 'False')),
      ArcaneToggleSwitch.success(value: true, states: ('True', 'False')),
      ArcaneToggleSwitch.warning(value: true, states: ('True', 'False')),
      ArcaneToggleSwitch.destructive(value: true, states: ('True', 'False')),
    ]) {
      final ToggleSwitch built = nested(
        toggle.build(themed(_studio)),
        themed(_studio),
      ).whereType<ToggleSwitch>().single;
      expect(built.states, ('True', 'False'));
    }
    final ToggleSwitch unnamed = nested(
      const ArcaneToggleSwitch(value: false).build(themed(_studio)),
      themed(_studio),
    ).whereType<ToggleSwitch>().single;
    expect(unnamed.states, ('On', 'Off'));
  });

  test('a segmented switch is 104 by 26 and fills the chosen half', () {
    for (final bool dark in <bool>[false, true]) {
      final ArcaneTheme theme = _studio.preferences(dark: dark);
      final ThemePalette p = theme.colors.roles!;
      SegmentFace face({
        bool value = true,
        ColorVariant color = ColorVariant.primary,
        bool invalid = false,
      }) => SegmentFace.resolve(
        theme,
        ToggleSwitch(value: value, label: '', color: color, invalid: invalid),
      )!;
      final SegmentFace on = face();
      expect(on.height, 26);
      expect(2 * (on.halfWidth + on.stroke + on.inset), 104);
      expect((on.radius, on.halfRadius), (4, 2));
      expect((on.fontSize, on.weight(true), on.weight(false)), (12, 600, 400));
      expect((on.edge, on.hoverEdge), (p.input, p.ring));
      expect((on.fill(true), on.ink(true)), (p.primary, p.primaryForeground));
      expect((on.fill(false), on.ink(false)), (0, p.foreground));
      expect(on.fill(false, hover: true), p.accent);
      expect(on.fill(false, hover: true, held: true), p.accentHover);
      expect(on.fill(true, hover: true), on.fill(true));
      // Off is a choice of its own, not a warning or a success.
      final SegmentFace off = face(value: false, color: ColorVariant.success);
      expect(off.fill(true), p.primary);
      final SegmentFace good = face(color: ColorVariant.success);
      expect(
        (good.fill(true), good.ink(true)),
        (p.success, p.successForeground),
      );
      final SegmentFace wrong = face(invalid: true);
      expect((wrong.edge, wrong.hoverEdge), (p.destructive, p.destructive));
    }
  });

  test('the current tab stands on a plain line of 2 px', () {
    for (final bool dark in <bool>[false, true]) {
      final ArcaneTheme theme = _studio.preferences(dark: dark);
      final ThemePalette p = theme.colors.roles!;
      final TabFace tabs = TabFace.resolve(theme)!;
      expect((tabs.marker, tabs.markerInk), (2, p.ring));
      expect(tabs.crumbles, isFalse);
      expect(tabs.radius, 0);
      // A bolder name would push the tabs after it.
      expect(tabs.weight(true), tabs.weight(false));
      expect(tabs.tallies, isTrue);
      expect((tabs.tallyInk, tabs.tallySize), (p.mutedForeground, 12));
      expect(
        (tabs.ink(true), tabs.ink(false)),
        (p.foreground, p.mutedForeground),
      );
      expect(tabs.fill(false, hover: true), p.accent);
      final int held = tabs.fill(false, held: true);
      expect(held, isNot(tabs.fill(false, hover: true)));
      expect(contrastRatio(tabs.ink(false), held), greaterThanOrEqualTo(4.5));
      expect(tabs.fill(true, hover: true), tabs.fill(true));
      expect(contrastRatio(tabs.markerInk, p.card), greaterThanOrEqualTo(3));
      expect(
        contrastRatio(tabs.markerInk, p.background),
        greaterThanOrEqualTo(3),
      );
    }
    expect(TabFace.resolve(_studio)!.height(false), 38);
    final TabFace house = TabFace.resolve(ArcaneTheme.arcane)!;
    expect((house.marker, house.crumbles), (4, true));
    expect(house.tallies, isFalse);
    expect(house.markerInk, ArcaneTheme.arcane.colors.roles!.mark);
  });

  test('a split is one line without a grip', () {
    final ResizeFace split = ResizeFace.resolve(_studio)!;
    final ArcaneResizable panes = ArcaneResizable.sidebarLayout(
      sidebar: const SizedBox.shrink(),
      content: const SizedBox.shrink(),
    );
    expect(split.width(panes), 1);
    expect(split.target, 6);
    expect(split.gripped, isFalse);
    expect(split.track, _studio.colors.roles!.border);
    for (final ArcaneTheme theme in ArcaneTheme.presets) {
      if (identical(theme, _studio)) continue;
      final ResizeFace other = ResizeFace.resolve(theme)!;
      expect((other.gripped, other.target), (true, null), reason: theme.name);
    }
  });

  test('rows are 28 px high and the chosen one is filled', () {
    for (final bool dark in <bool>[false, true]) {
      final ArcaneTheme theme = _studio.preferences(dark: dark);
      final ThemePalette p = theme.colors.roles!;
      final SidebarFace face = SidebarFace.resolve(theme)!;
      SidebarButton row({
        bool selected = false,
        bool nested = false,
        String? label = 'Notes',
      }) => SidebarButton(
        face,
        Button(label: label, onPressed: () {}),
        selected: selected,
        nested: nested,
        detail: '12',
      );
      expect((row().height, row(label: null).height), (28, 28));
      expect((row().fontSize, row().detailSize, row().pad), (13, 12, 7));
      expect((row().radius, row().border), (4, 0));
      // A narrow window is no finger.
      expect(row().touchBreakpoint, isNull);
      expect(row().heightFor(320), 28);
      expect(face.listGlyph, 16);
      expect(row(selected: true).fill, p.accentContainer);
      expect(row(selected: true).weight, 600);
      expect(row(selected: true).detailWeight, 400);
      expect(row().hoverFill, p.accent);
      expect(row().heldFill, isNot(row().hoverFill));
      expect(
        contrastRatio(p.mutedForeground, row().heldFill),
        greaterThanOrEqualTo(4.5),
      );
      expect(row(nested: true).indent, greaterThan(16));
      expect(face.background, p.backgroundSecondary);
    }
  });

  test('toggles stay quiet alone and take the primary in a joined row', () {
    for (final bool dark in <bool>[false, true]) {
      final ArcaneTheme theme = _studio.preferences(dark: dark);
      final ThemePalette p = theme.colors.roles!;
      final List<ToggleFace> joined = _toggles(theme, joined: true);
      expect(joined.map((ToggleFace face) => face.bedded), <bool>[true, true]);
      expect(joined.first.fill, p.primary);
      expect(joined.first.ink, p.primaryForeground);
      expect(joined.last.fill, 0);
      expect(joined.last.hoverFill, p.accent);
      expect(joined.last.heldFill, p.accentHover);
      // The bed around the keys adds its edge and 1 px of room.
      expect(joined.first.faceHeight + 2 * joined.first.bedPad + 2, 28);
      expect(joined.first.corner, 2);
      expect(joined.first.weight, joined.last.weight);
      final List<ToggleFace> loose = _toggles(theme, joined: false);
      expect(loose.first.fill, p.secondary);
      expect(loose.first.borderInk, p.ring);
      expect(loose.first.hoverFill, isNot(loose.first.fill));
      expect((loose.last.fill, loose.last.borderInk), (0, 0));
      expect(loose.last.faceHeight, 28);
      expect(
        _toggles(
          theme,
          joined: false,
          variant: ToggleGroupVariant.outline,
        ).last.borderInk,
        p.input,
      );
    }
  });

  test('nothing in Studio casts a shadow', () {
    for (final bool dark in <bool>[false, true]) {
      final ArcaneTheme theme = _studio.preferences(dark: dark);
      for (final CardVariant variant in CardVariant.values) {
        expect(
          CardFace.resolve(theme, Card(variant: variant))!.shadows,
          isEmpty,
        );
      }
      expect(CardFace(theme).lift(floating: true), isEmpty);
      for (final Shadow shadow in Shadow.values) {
        final Container box = ArcaneBox(
          shadow: shadow,
          child: const Text('Box'),
        ).build(themed(theme)) as Container;
        expect(
          box.decoration!.boxShadow ?? const <BoxShadow>[],
          isEmpty,
          reason: shadow.name,
        );
        // The edge does the work of the shadow.
        expect(box.decoration!.border != null, shadow != Shadow.none);
      }
    }
  });

  test('links and marks take the readable blue', () {
    for (final bool dark in <bool>[false, true]) {
      final ArcaneTheme theme = _studio.preferences(dark: dark);
      final ThemePalette p = theme.colors.roles!;
      expect(MeterFace.resolve(theme)!.ink, p.ring);
      final CalendarFace calendar = CalendarFace.resolve(theme)!;
      CalendarButton day({bool today = false, bool pressed = false}) =>
          CalendarButton(
            calendar,
            Button(label: '4', pressed: pressed, onPressed: () {}),
            32,
            28,
            today: today,
          );
      expect(day(today: true).ink, p.info);
      expect(day(today: true).lineColor, p.ring);
      expect(day(pressed: true).fill, p.primary);
      expect(
        contrastRatio(p.info, day(today: true).touched(held: true)!.fill),
        greaterThanOrEqualTo(4.5),
      );
      final PaginationFace pages = PaginationFace.resolve(theme)!;
      expect(pages.fill(true), p.accentContainer);
      expect(pages.edge(true), p.ring);
      expect(pages.fill(false, held: true), p.accentHover);
      final PaginationFace filled = PaginationFace.resolve(
        theme,
        variant: PaginationStyle.filled,
      )!;
      final ButtonFace step = theme.buttonFace(
        ButtonVariant.secondary,
        ButtonSize.md,
      )!;
      expect(filled.fill(false), step.fill);
      expect(filled.fill(false, hover: true), step.hoverFill);
      expect(filled.fill(false, hover: true, held: true), step.heldFill);
      expect(ColorVariant.primary.ink(theme.colors), p.info);
    }
  });

  test('type keeps to the dense scale of the preset', () {
    const MenuFace menu = MenuFace(_studio), nav = MenuFace(_studio, nav: true);
    for (final MenuFace face in <MenuFace>[menu, nav]) {
      expect((face.height, face.size, face.padding), (28, 13, 9));
    }
    final AlertFace alert = AlertFace.resolve(
      _studio,
      const AlertBody(
        ArcaneAlert(
          color: ColorVariant.info,
          title: 'Saved',
          message: 'Two files',
        ),
        null,
      ),
    )!;
    expect((alert.titleSize, alert.bodySize, alert.markSize), (13, 13, 16));
    expect(alert.markTop, greaterThanOrEqualTo(0));
    expect(alert.actionInset, alert.markSize + alert.gap);
    expect((menu.chevron, nav.chevron), (16, 16));
    expect(CardFace(_studio).padding, 12);
    final LabelFace key = LabelFace.keycap(_studio, const ArcaneKbd('K'))!;
    expect((key.minHeight, key.size, key.radius), (17, 11, 4));
    expect(key.monospace, isTrue);
    final MeterFace meter = MeterFace.resolve(_studio)!;
    expect((meter.barHeight, meter.trackHeight), (4, 4));
    expect((meter.thumbWidth, meter.thumbHeight), (14, 14));
  });

  test('disclosures lead with a chevron that turns down', () {
    final DisclosureFace row = DisclosureFace.resolve(
      _studio,
      false,
      DisclosureVariant.minimal,
    )!;
    expect(row.leading, isTrue);
    expect((row.turns(false), row.turns(true)), (-.25, 0));
    expect(row.hoverFill, _studio.colors.roles!.accent);
    expect(row.heldFill, isNot(row.hoverFill));
  });

  test('another theme in the family brings its own measures', () {
    final TabFace tabs = TabFace.resolve(_bench)!;
    expect((tabs.fontSize, tabs.height(false)), (15, 46));
    expect(const MenuFace(_studio).radius, 4);
    expect((MenuFace(_bench).height, MenuFace(_bench).radius), (34, 6));
    final SidebarFace sidebar = SidebarFace.resolve(_bench)!;
    final SidebarButton row = SidebarButton(
      sidebar,
      Button(label: 'Notes', onPressed: () {}),
      selected: false,
    );
    expect((row.height, row.fontSize, row.pad), (34, 15, 10));
    expect(CardFace(_bench).padding, 15);
    expect(CardFace(_bench).radius, 6);
    expect(PaginationFace.resolve(_bench)!.height, 34);
    final SegmentFace segments = SegmentFace.resolve(
      _bench,
      const ToggleSwitch(value: true, label: ''),
    )!;
    expect((segments.height, segments.halfRadius), (32, 4));
  });
}
