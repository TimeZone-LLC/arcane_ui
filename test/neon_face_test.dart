import 'dart:math' as math;

import 'package:arcane_ui/alert_face.dart';
import 'package:arcane_ui/arcane_ui.dart';
import 'package:arcane_ui/calendar_face.dart';
import 'package:arcane_ui/meter_face.dart';
import 'package:arcane_ui/neon_face.dart';
import 'package:arcane_ui/pagination_face.dart';
import 'package:arcane_ui/resize_face.dart';
import 'package:arcane_ui/sidebar_face.dart';
import 'package:arcane_ui/tab_face.dart';
import 'package:arcane_ui/toggle_face.dart';
import 'package:test/test.dart';

double _hue(int color) {
  final int r = color >> 16 & 0xff, g = color >> 8 & 0xff, b = color & 0xff;
  return math.atan2(math.sqrt(3) * (g - b), 2 * r - g - b) * 180 / math.pi;
}

double _apart(int a, int b) {
  final double turn = (_hue(a) - _hue(b)).abs() % 360;
  return turn > 180 ? 360 - turn : turn;
}

/// Paint over an opaque surface, as a renderer does.
int _over(int color, int under) =>
    PaletteGenerator.blendColors(color, under, (color >>> 24) / 255);

void main() {
  final ArcaneTheme preset = ArcaneTheme.presets.singleWhere(
    (ArcaneTheme theme) => theme.name == 'Neon',
  );

  for (final bool dark in <bool>[false, true]) {
    final String mode = dark ? 'dark' : 'light';
    final ArcaneTheme theme = preset.preferences(dark: dark);
    final ThemePalette p = theme.colors.roles!;

    test('Neon $mode controls read on every surface they sit on', () {
      for (final int panel in <int>[p.background, p.card, p.popover]) {
        expect(contrastRatio(p.glow, panel), greaterThanOrEqualTo(4.5));
        expect(contrastRatio(p.controlLine, panel), greaterThanOrEqualTo(3));
        expect(
          contrastRatio(p.foreground, p.latched(panel)),
          greaterThanOrEqualTo(4.5),
        );
      }
      expect(contrastRatio(p.lamp(true), p.lit), greaterThanOrEqualTo(3));
      final MeterFace meter = MeterFace.resolve(theme)!;
      expect(contrastRatio(meter.ink, meter.unlit), greaterThanOrEqualTo(3));
    });

    test('Neon $mode keys answer every state', () {
      ToggleFace toggle(bool on, {bool joined = false}) => ToggleFace(
        Button(label: 'Bold', pressed: on),
        theme,
        grouped: joined,
        joined: joined,
      );
      final TabFace tab = TabFace.resolve(theme)!;
      final PaginationFace page = PaginationFace.resolve(theme)!;
      for (final (String name, int under, int Function(bool, bool, bool) fill)
          in <(String, int, int Function(bool, bool, bool))>[
            for (final bool joined in <bool>[false, true])
              (
                joined ? 'segment' : 'toggle',
                joined ? p.bed : p.background,
                (bool on, bool hover, bool held) {
                  final ToggleFace face = toggle(on, joined: joined);
                  return held
                      ? face.heldFill
                      : hover
                      ? face.hoverFill
                      : face.fill;
                },
              ),
            (
              'tab',
              p.bed,
              (bool on, bool hover, bool held) =>
                  tab.fill(on, hover: hover, held: held),
            ),
            (
              'page',
              p.background,
              (bool on, bool hover, bool held) =>
                  page.fill(on, hover: hover, held: held),
            ),
          ]) {
        final String reason = '$name $mode';
        int shade(bool on, {bool hover = false, bool held = false}) =>
            _over(fill(on, hover, held), under);
        for (final bool on in <bool>[false, true]) {
          final int rest = shade(on);
          final int hover = shade(on, hover: true);
          final int held = shade(on, held: true);
          expect(contrastRatio(hover, rest), greaterThan(1.1), reason: reason);
          expect(contrastRatio(held, rest), greaterThan(1.1), reason: reason);
          expect(contrastRatio(held, hover), greaterThan(1.1), reason: reason);
        }
        expect(
          contrastRatio(shade(true), shade(false)),
          greaterThan(1.25),
          reason: reason,
        );
        for (final int lit in <int>[
          shade(true),
          shade(true, hover: true),
          shade(true, held: true),
        ]) {
          expect(
            contrastRatio(p.litInk, lit),
            greaterThanOrEqualTo(4.5),
            reason: reason,
          );
        }
      }
    });

    test('Neon $mode labels read while their key is held', () {
      final PaginationFace page = PaginationFace.resolve(theme)!;
      final CalendarFace month = CalendarFace.resolve(theme)!;
      CalendarButton day({
        bool? on,
        bool outside = false,
        bool within = false,
      }) => CalendarButton(
        month,
        Button(label: '9', pressed: on),
        44,
        44,
        outside: outside,
        within: within,
      );
      SidebarButton item(bool on) => SidebarButton(
        SidebarFace.resolve(theme)!,
        const Button(label: 'Themes'),
        selected: on,
      );
      for (final (String name, int ink, int fill) in <(String, int, int)>[
        for (final bool on in <bool>[false, true])
          (
            'page $on',
            page.ink(on, hover: true, held: true),
            page.fill(on, held: true),
          ),
        for (final (String name, CalendarButton key)
            in <(String, CalendarButton)>[
              ('day', day(on: false)),
              ('other month', day(on: false, outside: true)),
              ('chosen day', day(on: true)),
              ('day in a range', day(on: true, within: true)),
              ('month arrow', day()),
            ])
          (name, key.heldInk, p.touched(key.fill, held: true)),
        for (final bool on in <bool>[false, true])
          ('item $on', item(on).heldInk, item(on).heldFill),
      ]) {
        for (final int panel in <int>[p.background, p.card, p.popover]) {
          expect(
            contrastRatio(ink, _over(fill, panel)),
            greaterThanOrEqualTo(4.5),
            reason: name,
          );
        }
      }
    });

    test('Neon $mode sets a toast in the reading weight', () {
      expect(
        AlertFace.resolve(
          theme,
          const AlertBody(
            ArcaneAlert(message: 'Sync', color: ColorVariant.success),
            null,
            floating: true,
          ),
        )!.bodyWeight,
        400,
      );
    });

    test('Neon $mode statuses keep separate hues', () {
      final List<int> tones = <int>[
        for (final ColorVariant color in <ColorVariant>[
          ColorVariant.success,
          ColorVariant.warning,
          ColorVariant.destructive,
          ColorVariant.info,
        ])
          AlertFace.resolve(
            theme,
            AlertBody(ArcaneAlert(message: 'Sync', color: color), null),
          )!.tone,
      ];
      for (int i = 0; i < tones.length; i++) {
        for (int j = 0; j < i; j++) {
          expect(_apart(tones[i], tones[j]), greaterThan(30));
        }
      }
    });
  }

  test('the Neon divider keeps its rail behind the grip', () {
    final ResizeFace neon = ResizeFace.resolve(preset)!;
    expect(neon.rail, 1);
    expect(neon.track, 0);
    for (final ArcaneTheme other in ArcaneTheme.presets) {
      final ResizeFace face = ResizeFace.resolve(other)!;
      expect(
        face.rail > 0,
        face.neon || face.ascii || face.minimal,
        reason: other.name,
      );
      if (face.rail > 0) expect(face.track, 0, reason: other.name);
    }
  });

  test('Neon keys stand on whole pixels in a touch target', () {
    for (final ButtonSize size in ButtonSize.values) {
      final double height = ToggleFace(
        Button(label: 'Bold', size: size),
        ArcaneTheme.neon,
      ).faceHeight;
      expect((48 - height) % 2, 0, reason: size.name);
    }
  });

  test('a range surrounds only the days between its ends', () {
    final DateRange range = DateRange(
      start: DateTime(2026, 3, 27, 18),
      end: DateTime(2026, 3, 30, 6),
    );
    expect(range.surrounds(DateTime(2026, 3, 27, 23)), isFalse);
    expect(range.surrounds(DateTime(2026, 3, 28)), isTrue);
    expect(range.surrounds(DateTime(2026, 3, 29, 23)), isTrue);
    expect(range.surrounds(DateTime(2026, 3, 30)), isFalse);
  });
}
