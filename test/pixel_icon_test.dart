import 'package:arcane_ui/arcane_ui.dart';
import 'package:arcane_ui/pixel_icon.dart';
import 'package:arcane_ui/src/pixel_icon_art.dart';
import 'package:test/test.dart';

void main() {
  test('every drawing fills a 16 pixel grid with known colors', () {
    final List<String> lines = pixelIconArt.trimRight().split('\n');
    expect(lines.length % 17, 0);
    for (int top = 0; top < lines.length; top += 17) {
      final int count = lines[top].trim().split(RegExp(r'\s+')).length;
      for (int y = 1; y <= 16; y++) {
        expect(lines[top + y], matches(RegExp(r'^[.a-z ]+$')));
        expect(lines[top + y].length, count * 17 - 1, reason: lines[top]);
      }
    }
    expect(PixelIcon.all, isNotEmpty);
  });

  test('a drawing takes the text color or its own, never both', () {
    for (final PixelIcon icon in PixelIcon.all) {
      if (!icon.inked) continue;
      expect(icon.runs.map((PixelRun run) => run.color).toSet(), <int>{
        0xff000000,
      }, reason: icon.name);
    }
  });

  test('only the Win95 family swaps its glyphs', () {
    final int folder = ArcaneIcon.folder().codepoint;
    for (final ArcaneTheme theme in ArcaneTheme.presets) {
      expect(
        PixelIcon.of(theme, folder),
        theme == ArcaneTheme.win95 ? isNotNull : isNull,
      );
    }
    expect(
      PixelIcon.of(ArcaneTheme.win95.preferences(highContrast: true), folder),
      isNull,
    );
    expect(
      PixelIcon.of(ArcaneTheme.win95, ArcaneIcon.anvil().codepoint),
      isNull,
    );
  });

  test('drawings grow by whole pixels', () {
    expect(PixelIcon.box(12), 16);
    expect(PixelIcon.box(20), 20);
    expect(PixelIcon.zoom(20), 1);
    expect(PixelIcon.zoom(32), 2);
    expect(PixelIcon.zoom(48), 3);
  });
}
