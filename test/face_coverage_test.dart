import 'package:arcane_ui/alert_face.dart';
import 'package:arcane_ui/arcane_ui.dart';
import 'package:arcane_ui/card_face.dart';
import 'package:arcane_ui/disclosure_face.dart';
import 'package:arcane_ui/label_face.dart';
import 'package:arcane_ui/meter_face.dart';
import 'package:arcane_ui/pagination_face.dart';
import 'package:arcane_ui/resize_face.dart';
import 'package:arcane_ui/sidebar_face.dart';
import 'package:arcane_ui/tab_face.dart';
import 'package:test/test.dart';

int over(int color, int under) =>
    PaletteGenerator.blendColors(color, under, (color >>> 24) / 255);

const Set<String> _openFamilies = {
  'Inter',
  'Space Grotesk',
  'Hack',
  'ArcaneMono',
  'ArcaneCells',
  'ArcanePixel',
  'ArcanePixelTitle',
  'ArcanePixelMono',
  'Bangers',
  'ArcaneComic',
  'Syne',
  'Space Mono',
  'Source Serif 4',
  'Hanken Grotesk',
  'Source Serif 4 Display',
};

void main() {
  for (final preset in ArcaneTheme.presets) {
    for (final dark in [false, true]) {
      final theme = preset.preferences(dark: dark);
      final roles = theme.colors.roles!;

      group('${preset.name} ${dark ? 'dark' : 'light'}', () {
        test('skins every card variant', () {
          for (final variant in CardVariant.values) {
            final face = CardFace.resolve(theme, Card(variant: variant));
            expect(face, isNotNull, reason: variant.name);
            final fill = over(face!.background, roles.background);
            expect(
              contrastRatio(face.ink, fill),
              greaterThanOrEqualTo(4.5),
              reason: variant.name,
            );
            if (variant == CardVariant.ghost) {
              expect(face.background, 0);
              expect(face.border, 0);
              expect(face.framed, isFalse);
              expect(face.shadows, isEmpty);
            }
          }
        });

        test('skins a plain progress bar and keeps its overrides', () {
          final bar = MeterBar.of(theme, const ProgressBar(value: .4))!;
          final family = MeterFace.resolve(theme)!;
          expect(bar.value, .4);
          expect(bar.face.barHeight, family.barHeight);
          expect(bar.indicatorColor, family.ink);
          expect(bar.trackColor, family.barTrack);
          final custom = MeterBar.of(
            theme,
            const ProgressBar(
              value: .4,
              label: 'Upload',
              indicatorColor: 0xff123456,
              trackColor: 0xff654321,
              height: 22,
              indeterminate: true,
            ),
          )!;
          expect(custom.label, 'Upload');
          expect(custom.indicatorColor, 0xff123456);
          expect(custom.trackColor, 0xff654321);
          expect(custom.height, 22);
          expect(custom.indeterminate, isTrue);
          expect(MeterBar.of(theme, bar), isNull);
          expect(
            MeterBar.of(theme.preferences(highContrast: true), custom),
            isNull,
          );
        });

        test('keeps the card skin when a caller overrides one part', () {
          CardFace face(Card card) => CardFace.resolve(theme, card)!;
          final base = face(const Card());
          final filled = face(const Card(backgroundColor: Color(0xff123456)));
          expect(filled.background, 0xff123456);
          expect(filled.border, base.border);
          expect(filled.edge, base.edge);
          expect(filled.radius, base.radius);
          expect(filled.padding, base.padding);
          final edged = face(const Card(borderColor: Color(0xffabcdef)));
          expect(edged.edge, 0xffabcdef);
          expect(edged.background, base.background);
          if (!edged.framed) expect(edged.border, greaterThan(0));
          final round = face(const Card(borderRadius: 21));
          expect(round.radius, 21);
          expect(round.background, base.background);
          final open = face(const Card(border: false));
          expect(open.border, 0);
          expect(open.framed, isFalse);
          expect(open.raised, isFalse);
          expect(open.background, base.background);
        });

        test('skins every badge variant, status and size', () {
          for (final size in ComponentSize.values) {
            for (final variant in BadgeVariant.values) {
              for (final status in StatusType.values) {
                final badge = ArcaneStatusBadge(
                  label: 'Ready',
                  size: size,
                  variant: variant,
                  status: status,
                );
                final face = LabelFace.badge(theme, badge);
                final reason = '${size.name} ${variant.name} ${status.name}';
                expect(face, isNotNull, reason: reason);
                expect(_openFamilies, contains(face!.font));
                for (final surface in [roles.background, roles.card]) {
                  expect(
                    contrastRatio(face.ink, over(face.fill, surface)),
                    greaterThanOrEqualTo(4.5),
                    reason: '$reason on ${surface.toRadixString(16)}',
                  );
                }
              }
            }
          }
        });

        test('scales badges and keycaps with their size', () {
          for (final face in [
            (ComponentSize size) => LabelFace.badge(
              theme,
              ArcaneStatusBadge(label: 'Ready', size: size),
            ),
            (ComponentSize size) =>
                LabelFace.keycap(theme, ArcaneKbd('Esc', size: size)),
          ]) {
            final small = face(ComponentSize.sm)!;
            final medium = face(ComponentSize.md)!;
            final large = face(ComponentSize.lg)!;
            expect(small.size, lessThanOrEqualTo(medium.size));
            // A bitmap face has one size, so its labels grow by their box.
            if (isBitmapFace(medium.font)) {
              expect(medium.size, large.size);
              expect(medium.x + medium.y, lessThan(large.x + large.y));
            } else {
              expect(medium.size, lessThan(large.size));
            }
            expect(small.size, greaterThanOrEqualTo(11));
          }
        });

        test('applies badge color overrides on top of the skin', () {
          LabelFace face(ArcaneStatusBadge badge) =>
              LabelFace.badge(theme, badge)!;
          final base = face(const ArcaneStatusBadge(label: 'Ready'));
          final custom = face(
            const ArcaneStatusBadge(
              label: 'Ready',
              background: Color(0xff102030),
              labelColor: Color(0xfff0f0f0),
              borderColor: Color(0xff405060),
            ),
          );
          expect(custom.fill, 0xff102030);
          expect(custom.ink, 0xfff0f0f0);
          expect(custom.border, 0xff405060);
          expect(custom.font, base.font);
          expect(custom.radius, base.radius);
          final accent = face(
            const ArcaneStatusBadge(
              label: 'Ready',
              accentColor: Color(0xff8844cc),
            ),
          );
          expect(accent.x, base.x);
          expect(accent.mark, 0xff8844cc);
        });

        test('skins every keycap variant and size', () {
          for (final size in ComponentSize.values) {
            for (final variant in KbdStyle.values) {
              final face = LabelFace.keycap(
                theme,
                ArcaneKbd('Esc', size: size, variant: variant),
              );
              expect(face, isNotNull);
              expect(_openFamilies, contains(face!.font));
              expect(
                contrastRatio(face.ink, over(face.fill, roles.background)),
                greaterThanOrEqualTo(4.5),
              );
            }
          }
        });

        test('skins every alert style and color', () {
          for (final style in AlertStyle.values) {
            for (final color in ColorVariant.values) {
              final face = AlertFace.resolve(
                theme,
                AlertBody(
                  ArcaneAlert(color: color, title: 'Saved', variant: style),
                  null,
                ),
              );
              final reason = '${style.name} ${color.name}';
              expect(face, isNotNull, reason: reason);
              expect(_openFamilies, contains(face!.font));
              expect(_openFamilies, contains(face.titleFont));
              final fill = over(face.fill, roles.background);
              expect(
                contrastRatio(face.titleInk, fill),
                greaterThanOrEqualTo(4.5),
                reason: '$reason title',
              );
              expect(
                contrastRatio(face.bodyInk, fill),
                greaterThanOrEqualTo(4.5),
                reason: '$reason body',
              );
            }
          }
        });

        test('skins sliders of every shape, size and variant', () {
          for (final size in ComponentSize.values) {
            for (final variant in SliderVariant.values) {
              for (final slider in [
                ArcaneSlider(value: 40, size: size, variant: variant),
                ArcaneSlider(
                  value: 40,
                  step: 10,
                  showSteps: true,
                  size: size,
                  variant: variant,
                ),
                ArcaneSlider.range(
                  minValue: 20,
                  maxValue: 60,
                  size: size,
                  variant: variant,
                ),
              ]) {
                final face = MeterFace.slider(theme, slider);
                expect(face, isNotNull);
                expect(_openFamilies, contains(face!.font));
                expect(_openFamilies, contains(face.valueFont));
              }
            }
          }
          MeterFace face(ComponentSize size) =>
              MeterFace.slider(theme, ArcaneSlider(value: 1, size: size))!;
          expect(
            face(ComponentSize.sm).trackHeight,
            lessThan(face(ComponentSize.lg).trackHeight),
          );
          expect(
            face(ComponentSize.sm).thumbHeight,
            lessThanOrEqualTo(face(ComponentSize.lg).thumbHeight),
          );
        });

        test('keeps meters visible against their tracks', () {
          for (final variant in ProgressVariant.values) {
            for (final size in ComponentSize.values) {
              final face = MeterFace.progress(
                theme,
                ArcaneProgressBar(value: .5, variant: variant, size: size),
              )!;
              // The ruler of Minimalism runs beside its blocks, so the paper
              // is what they stand on.
              final track = face.minimal
                  ? roles.card
                  : over(face.barTrack, roles.card);
              // The bold families end the fill with a line in the frame color.
              final ruled =
                  face.bold &&
                  contrastRatio(face.edge, track) >= 3 &&
                  contrastRatio(face.edge, face.ink) >= 3;
              expect(
                ruled || contrastRatio(face.ink, track) >= 3,
                isTrue,
                reason: '${variant.name} ${size.name}',
              );
            }
          }
          final custom = MeterFace.progress(
            theme,
            const ArcaneProgressBar(
              value: .5,
              indicatorColor: Color(0xff8844cc),
              trackColor: Color(0xffdddddd),
            ),
          )!;
          expect(custom.ink, 0xff8844cc);
          expect(custom.barTrack, 0xffdddddd);
        });

        test('skins every pagination style and size', () {
          for (final style in PaginationStyle.values) {
            for (final size in PaginationSize.values) {
              final face = PaginationFace.resolve(
                theme,
                variant: style,
                size: size,
              );
              expect(face, isNotNull);
              for (final current in [false, true]) {
                for (final hover in [false, true]) {
                  final fill = over(
                    face!.fill(current, hover: hover),
                    roles.background,
                  );
                  expect(
                    contrastRatio(face.ink(current, hover: hover), fill),
                    greaterThanOrEqualTo(4.5),
                    reason: '${style.name} ${size.name} $current $hover',
                  );
                }
              }
              expect(
                (
                  face!.fill(true),
                  face.edge(true),
                  face.borderWidth(true),
                  face.ink(true),
                ),
                isNot((
                  face.fill(false),
                  face.edge(false),
                  face.borderWidth(false),
                  face.ink(false),
                )),
                reason: 'current page in ${style.name}',
              );
            }
          }
        });

        test('skins disclosures, resizers, tabs and sidebars', () {
          for (final accordion in [false, true]) {
            for (final variant in DisclosureVariant.values) {
              expect(
                DisclosureFace.resolve(theme, accordion, variant),
                isNotNull,
              );
            }
          }
          expect(ResizeFace.resolve(theme), isNotNull);
          final tabs = TabFace.resolve(theme)!;
          expect(_openFamilies, contains(tabs.font));
          final sidebar = SidebarFace.resolve(theme)!;
          expect(_openFamilies, contains(sidebar.font));
          for (final selected in [false, true]) {
            final item = SidebarButton(
              sidebar,
              const Button(label: 'Inbox'),
              selected: selected,
            );
            expect(_openFamilies, contains(item.font));
            expect(
              contrastRatio(
                item.ink,
                over(item.fill, over(sidebar.background, roles.background)),
              ),
              greaterThanOrEqualTo(4.5),
              reason: 'sidebar selected $selected',
            );
          }
        });
      });
    }
  }

  test('named schemes keep the skin of their family', () {
    for (final (theme, family) in <(ArcaneTheme, ArcaneTheme)>[
      (ShadcnTheme.rose.resolve(), ArcaneTheme.shadcn),
      (Win95Theme.rainyDay.resolve(), ArcaneTheme.win95),
      (NeonTheme.green.resolve(), ArcaneTheme.neon),
      (NeubrutalismTheme.yellow.resolve(), ArcaneTheme.neubrutalism),
    ]) {
      expect(theme.controls, same(family.controls), reason: theme.name);
      expect(theme.fonts, same(family.fonts), reason: theme.name);
      expect(theme.radii, same(family.radii), reason: theme.name);
      expect(theme.motion, same(family.motion), reason: theme.name);
      expect(validatePreset(theme), isEmpty, reason: theme.name);
      expect(validateThemes([theme]), isEmpty, reason: theme.name);
    }
  });
}
