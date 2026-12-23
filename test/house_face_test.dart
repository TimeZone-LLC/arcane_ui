import 'package:arcane_ui/arcane_ui.dart';
import 'package:arcane_ui/card_face.dart';
import 'package:arcane_ui/menu_face.dart';
import 'package:arcane_ui/meter_face.dart';
import 'package:arcane_ui/tab_face.dart';
import 'package:test/test.dart';

const ArcaneTheme _harbor = ArcaneTheme(
  'Harbor',
  columns: ArcaneTheme.grid,
  colors: Palette(
    0xfff3ead8,
    0xfffffaf0,
    0xff2b2115,
    0xff6d5c45,
    0xff8a3b12,
    0xffffffff,
  ),
  radius: 10,
  surfaceStyle: SurfaceStyle.bold,
  gap: 8,
  bodySize: 18,
  controls: ControlConfig(
    heightSm: 28,
    heightMd: 36,
    heightLg: 48,
    paddingX: 20,
    fontSize: 17,
  ),
);

void main() {
  group('pixel art', () {
    test('stays inside its grid', () {
      for (final PixelArt art in <PixelArt>[
        PixelArt.edge,
        PixelArt.tick,
        PixelArt.dot,
        PixelArt.grip,
      ]) {
        for (final List<int> row in art.cells) {
          expect(row.toSet(), hasLength(row.length));
          for (final int column in row) {
            expect(column, inInclusiveRange(0, art.columns - 1));
          }
        }
        expect(
          'M'.allMatches(art.path),
          hasLength(art.cells.expand((List<int> row) => row).length),
        );
      }
    });

    test('writes a unit square for every cell', () {
      expect(PixelArt.dot.path, startsWith('M1 0h1v1h-1zM2 0h1v1h-1z'));
    });

    test('lets one block of the spinner lead and the others fade', () {
      for (int lit = 0; lit < PixelArt.orbit.length; lit++) {
        final List<double> shades = <double>[
          for (int block = 0; block < PixelArt.orbit.length; block++)
            PixelArt.orbitOpacity(block, lit),
        ];
        expect(shades.where((double shade) => shade == 1), hasLength(1));
        expect(shades[lit], 1);
        expect(shades[(lit - 1) % 8], .75);
        expect(shades[(lit + 1) % 8], .2);
      }
    });
  });

  group('a custom theme', () {
    test('sets the measures of tabs, menus and cards', () {
      final TabFace tabs = TabFace.resolve(_harbor)!;
      expect(tabs.height(false), 36);
      expect(tabs.horizontal(true), 20);
      expect(tabs.fontSize, 17);
      expect(tabs.marker, 4);
      const MenuFace menu = MenuFace(_harbor);
      expect(menu.height, 28);
      expect(menu.size, 17);
      final CardFace card = CardFace.resolve(_harbor, const Card())!;
      expect(card.border, _harbor.borderWidth);
      expect(card.radius, 10);
      expect(card.padding, 11);
      expect(card.shadows, isEmpty);
    });

    test('lifts its cards by its own elevation', () {
      const ArcaneTheme raised = ArcaneTheme(
        'Raised',
        columns: ArcaneTheme.grid,
        elevation: 4,
      );
      final List<BoxShadow> shadows = CardFace.resolve(
        raised,
        const Card(),
      )!.shadows;
      expect(shadows, isNotEmpty);
      expect(
        shadows.map((BoxShadow shadow) => shadow.offsetX),
        everyElement(0),
      );
    });
  });

  test('chart bars end in pixels in the house family alone', () {
    const ChartBar bar = ChartBar(
      value: .4,
      label: 'Emma',
      indicatorColor: 0xff123456,
      trackColor: 0xffeeeeee,
      height: 6,
    );
    final MeterBar pixels = MeterBar.of(_harbor, bar)!;
    expect(pixels.value, .4);
    expect(pixels.indicatorColor, 0xff123456);
    expect(pixels.height, 6);
    expect(MeterBar.of(ArcaneTheme.shadcn, bar), isNull);
  });
}
