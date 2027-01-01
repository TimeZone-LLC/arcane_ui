import 'package:arcane_ui/arcane_ui.dart';
import 'package:test/test.dart';

const DuoColor _ground = DuoColor(0xfff0f0f0, 0xff101010);

void main() {
  test('a color with two values compares by both', () {
    expect(_ground, const DuoColor(0xfff0f0f0, 0xff101010));
    expect(_ground == const DuoColor(0xfff0f0f0, 0xff202020), isFalse);
    expect(_ground == const Color(0xfff0f0f0), isFalse);
    expect(_ground.withAlpha(0), const DuoColor(0x00f0f0f0, 0x00101010));
  });

  test('a style takes the plain colors of its page', () {
    const BoxStyle style = BoxStyle(
      background: _ground,
      color: Color(0xff336699),
      width: Length.px(20),
      border: BoxLines.only(bottom: BoxLine(2, _ground)),
      shadows: [Shade(_ground, blur: 4)],
      fills: [
        LinearFill(90, [ColorStop(_ground, Length.px(3))]),
        DrawingFill(['M0 0'], color: _ground),
        PictureFill('day', dark: 'night'),
      ],
    );
    BoxStyle plain(int ground, String picture) => BoxStyle(
      background: Color(ground),
      color: const Color(0xff336699),
      width: const Length.px(20),
      border: BoxLines.only(bottom: BoxLine(2, Color(ground))),
      shadows: [Shade(Color(ground), blur: 4)],
      fills: [
        LinearFill(90, [ColorStop(Color(ground), const Length.px(3))]),
        DrawingFill(const ['M0 0'], color: Color(ground)),
        PictureFill(picture),
      ],
    );
    expect(style.lit(dark: false), plain(0xfff0f0f0, 'day'));
    expect(style.lit(dark: true), plain(0xff101010, 'night'));
  });
}
