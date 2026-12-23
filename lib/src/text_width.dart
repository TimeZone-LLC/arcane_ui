import 'package:arcane_ui/arcane_ui.dart';

const Set<String> _fixed = <String>{
  'ArcaneMono',
  'ArcaneCells',
  'ArcanePixelMono',
  'Hack',
  'Space Mono',
};

/// Width of an ordinary lower-case letter, in ems.
double _letter(TextStyle style) => switch (style.fontFamily) {
  'Syne' => (style.fontWeight?.value ?? 400) >= 800 ? .99 : .68,
  'ArcaneComic' => .66,
  'Bangers' => .43,
  'Hanken Grotesk' => .54,
  'Source Serif 4' || 'Source Serif 4 Display' => .55,
  _ => .6,
};

/// Estimated width of [text] on one line. Only the host knows the real
/// letters, so use it to choose between two layouts and not to place anything.
/// A word can be 7% wider or narrower.
double textWidth(String text, TextStyle style) {
  final bool fixed = _fixed.contains(style.fontFamily);
  final double letter = _letter(style);
  double ems = 0;
  for (final int rune in text.runes) {
    final String sign = String.fromCharCode(rune);
    ems += rune >= 0x2e80
        ? 1
        : fixed
        ? .6
        : letter *
              (sign == ' '
                  ? .47
                  : "fijlrtIJ.,:;'!|()[]-".contains(sign)
                  ? .57
                  : 'mwMW@%'.contains(sign)
                  ? 1.45
                  : '←→'.contains(sign)
                  ? 1.2
                  : sign != sign.toLowerCase()
                  ? 1.15
                  : 1);
  }
  return ems * (style.fontSize ?? 16) +
      text.length * (style.letterSpacing ?? 0);
}

/// Estimated width of the longest part of [text] that no line break divides.
double longestWord(String text, TextStyle style) =>
    RegExp(r'[\u2e80-\uffef]|[^\s\-\u2e80-\uffef]+-?')
        .allMatches(text)
        .map((RegExpMatch word) => textWidth(word[0]!, style))
        .fold(0, (double a, double b) => a > b ? a : b);
