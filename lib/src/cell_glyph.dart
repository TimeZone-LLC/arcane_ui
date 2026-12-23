import 'package:arcane_ui/src/glyph.dart';
import 'package:arcane_ui_theme/arcane_ui_theme.dart';

/// Characters of the mono face that say the same as a catalogue drawing.
const Map<int, String> _cells = {
  0xe04a: '↑', // arrowUp
  0xe042: '↓', // arrowDown
  0xe048: '←', // arrowLeft
  0xe049: '→', // arrowRight
  0xe04d: '↗', // arrowUpRight
  0xe0b9: '↗', // externalLink
  0xe37d: '↕', // arrowUpDown
  0xe211: '↕', // chevronsUpDown
  0xe24a: '⇄', // arrowLeftRight
  0xe145: '↻', // refreshCw
  0xe149: '↻', // rotateCw
  0xe144: '↺', // refreshCcw
  0xe148: '↺', // rotateCcw
  0xe06f: '›', // chevronRight
  0xe06e: '‹', // chevronLeft
  0xe06d: '⌄', // chevronDown
  0xe073: '»', // chevronsRight
  0xe072: '«', // chevronsLeft
  0xe115: '≡', // menu
  0xe0b6: '…', // ellipsis
  0xe0b7: ':', // ellipsisVertical
  0xe1b2: '×', // x
  0xe084: '×', // circleX
  0xe11c: '-', // minus
  0xe07e: '-', // circleMinus
  0xe13d: '+', // plus
  0xe081: '+', // circlePlus
  0xe06c: '√', // check
  0xe226: '√', // circleCheck
  0xe38e: '√', // checkCheck
  0xe559: '√', // squareCheck
  0xe193: '!', // triangleAlert
  0xe077: '!', // circleAlert
  0xe082: '?', // circleQuestionMark
  0xe0f9: 'i', // info
  0xe176: '✦', // star
  0xe44f: '•', // dot
  0xe2d2: '◇', // diamond
  0xe04e: '@', // atSign
  0xe0ef: '#', // hash
  0xe132: '%', // percent
  0xe1ef: '*', // asterisk
};

extension CellGlyph on ArcaneGlyph {
  /// The mark as one character where icons are set in cells. A glyph without
  /// a character of its own keeps its drawing.
  String? cell(ArcaneTheme theme) =>
      theme.controls.buttonStyle == ButtonStyleId.ascii
      ? _cells[codepoint]
      : null;

  /// Whether the mark needs mirroring on a right-to-left page. Text layout
  /// already turns angle marks.
  bool turns(ArcaneTheme theme) =>
      directional && !const <String>{'‹', '›', '«', '»'}.contains(cell(theme));
}
