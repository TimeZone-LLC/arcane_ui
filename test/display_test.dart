import 'package:arcane_ui/display_face.dart';
import 'package:test/test.dart';

void main() {
  test('a title takes the step its column has room for', () {
    double page(double column) => displaySize(72, column: column, word: 200);
    expect(page(1200), 72);
    expect(page(600), 72);
    expect(page(500), 56);
    expect(page(358), 40);
    expect(page(288), 40);
  });

  test('a page title stays larger than a section title', () {
    for (double column = 240; column <= 1200; column += 8) {
      final double page = displaySize(72, column: column, word: 0);
      final double section = displaySize(56, column: column, word: 0);
      final double heading = displaySize(32, column: column, word: 0);
      expect(page, greaterThan(section), reason: '$column');
      expect(section, greaterThan(heading), reason: '$column');
    }
  });

  test('a size of its own ignores the column until a word needs it', () {
    double own(double word) =>
        displaySize(72, column: 300, word: word, fixed: true);
    expect(own(280), 72);
    expect(own(320), 56);
  });

  test('a word stays whole while a smaller step holds it', () {
    for (final double size in <double>[72, 56, 40, 32, 29.4, 24, 20]) {
      for (double word = 100; word <= 2000; word += 37) {
        final double step = displaySize(size, column: 300, word: word);
        expect(step, lessThanOrEqualTo(size));
        expect(step, greaterThanOrEqualTo(size < 20 ? size : 20));
        if (word * 20 / size <= 300) {
          expect(word * step / size, lessThanOrEqualTo(300));
        }
      }
    }
    expect(displaySize(16, column: 100, word: 400), 16);
  });

  test('a bitmap title steps by its strike', () {
    double title(double size, double column, [double word = 0]) =>
        displaySize(size, column: column, word: word, font: 'ArcanePixelTitle');
    expect(title(60, 1200), 60);
    expect(title(60, 358), 40);
    expect(title(60, 240), 40);
    expect(title(60, 240, 500), 20);
    expect(title(40, 288), 40);
    expect(title(20, 100, 400), 20);
  });
}
