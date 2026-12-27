import 'package:arcane_ui/src/box_style.dart';
import 'package:arcane_ui/src/caret_field.dart';
import 'package:arcane_ui/src/caret_text.dart';
import 'package:arcane_ui/src/glyph.dart';
import 'package:arcane_ui/src/icons.dart';
import 'package:arcane_ui/src/page_window.dart';
import 'package:arcane_ui/src/runtime.dart';
import 'package:arcane_ui/src/screens.dart';
import 'package:arcane_ui/src/style_values.dart';
import 'package:arcane_ui/src/styled_box.dart';
import 'package:arcane_ui/src/workbench/code.dart';
import 'package:arcane_ui/src/workbench/colors.dart';
import 'package:arcane_ui/src/workbench/field_styles.dart';
import 'package:arcane_ui/src/workbench/shortcuts.dart';
import 'package:arcane_ui_theme/arcane_ui_theme.dart';

/// The words that a reader looks for in a code, and where they are.
class CodeFind {
  final VoidCallback onChange;
  final CaretControl Function() control;
  CodeFind({required this.onChange, required this.control});

  bool isOpen = false;
  String words = '';
  RegExp? _form;
  String _text = '';
  List<(int, int)> _found = const [];

  /// Which one is chosen, from 0.
  int at = 0;
  int get count => _found.length;

  /// Whether a key opens the search.
  static bool asks(KeyPress press) => _key.matches(press);
  static const WorkShortcut _key = WorkShortcut(
    'Mod+F',
    'Find',
    restsWhileTyping: false,
  );

  /// Looks for the selected words, or for those of the last time.
  void open(PageWindow window, String id, String text, CaretText? now) {
    isOpen = true;
    _text = text;
    final String selected = now?.selected ?? '';
    if (selected.isNotEmpty && !selected.contains('\n')) words = selected;
    _search(from: now?.start ?? 0);
    onChange();
    window.afterBuild(() => window.focus('$id-find', scrolls: false));
  }

  void close() {
    isOpen = false;
    onChange();
    control().focus();
  }

  void look(String next) {
    final int from = _found.isEmpty ? 0 : _found[at].$1;
    words = next;
    _search(from: from);
    onChange();
    _show();
  }

  void step(int by) {
    if (_found.isEmpty) return;
    at = (at + by) % _found.length;
    onChange();
    _show();
  }

  /// Takes over a changed text.
  void follow(String text) {
    if (!isOpen) return;
    _text = text;
    _search(from: at < _found.length ? _found[at].$1 : 0);
  }

  void _search({required int from}) {
    _form = words.isEmpty
        ? null
        : RegExp(RegExp.escape(words), caseSensitive: false);
    _found = [
      if (_form case final RegExp form)
        for (final RegExpMatch match in form.allMatches(_text))
          (match.start, match.end),
    ];
    at = _found.indexWhere((place) => place.$1 >= from);
    if (at < 0) at = 0;
  }

  void _show() {
    if (_found.isEmpty) return;
    final (int start, int end) = _found[at];
    control().select(start, caret: end, focuses: false);
  }

  /// The places in a line that begins at [start].
  Iterable<CaretInk> inks(int start, String line, WorkColors c) sync* {
    final RegExp? form = _form;
    if (form == null || _found.isEmpty) return;
    final int chosen = _found[at].$1 - start;
    for (final RegExpMatch match in form.allMatches(line)) {
      yield match.start == chosen
          ? CaretInk(
              match.start,
              match.end,
              ground: c.accent,
              color: c.onAccent,
            )
          : CaretInk(
              match.start,
              match.end,
              ground: c.groundOf(WorkTone.warning),
            );
    }
  }
}

/// The field for a search, over the upper corner of the code.
class CodeFindBar extends StatelessWidget {
  final CodeFind find;
  final String id;
  final WorkCodeWords words;
  const CodeFindBar({
    required this.find,
    required this.id,
    required this.words,
    super.key,
  });

  static const BoxStyle _bar = BoxStyle(
    position: BoxPosition.absolute,
    top: Length.px(6),
    right: Length.px(14),
    left: Length.px(14),
    layer: 3,
    display: BoxDisplay.flex,
    align: BoxAlign.center,
    columnGap: Length.px(2),
    maxWidth: Length.px(330),
    margin: Insets.only(left: Length.auto),
    padding: Insets.all(Length.px(4)),
    corners: BoxCorners.all(Length.px(4)),
  );
  static const BoxStyle _field = BoxStyle(grow: 1, basis: Length.zero);
  static const BoxStyle _words = BoxStyle(
    padding: Insets.symmetric(horizontal: Length.px(7)),
  );
  static const BoxStyle _count = BoxStyle(
    shrink: 0,
    padding: Insets.symmetric(horizontal: Length.px(7)),
    fontSize: Length.rem(12 / 16),
    tabularFigures: true,
  );

  bool _onKey(KeyPress press) {
    switch (press.key) {
      case BoxKey.enter:
        find.step(press.shift ? -1 : 1);
      case BoxKey.arrowDown:
        find.step(1);
      case BoxKey.arrowUp:
        find.step(-1);
      case BoxKey.escape:
        find.close();
      case _:
        return CodeFind.asks(press);
    }
    return true;
  }

  Widget _tool(ArcaneGlyph icon, String name, VoidCallback onPressed) =>
      IconButton(
        icon: icon,
        tooltip: name,
        size: ButtonSize.iconSm,
        onPressed: onPressed,
      );

  @override
  Widget build(BuildContext context) {
    final FieldLook look = FieldLook(WorkColors.of(context));
    return StyledBox(
      semantics: BoxSemantics(role: BoxRole.search, label: words.find),
      styles: [_bar, look.floating],
      children: [
        StyledBox(
          styles: [FieldStyles.frame, FieldStyles.row, _field, look.frame()],
          children: [
            StyledField(
              id: '$id-find',
              value: find.words,
              placeholder: words.find,
              semantics: BoxSemantics(label: words.find),
              autocomplete: 'off',
              spellcheck: false,
              onChanged: find.look,
              onKey: _onKey,
              styles: const [FieldStyles.line, _words],
              placeholderStyle: look.muted,
            ),
            StyledBox(
              tag: BoxTag.span,
              semantics: const BoxSemantics(live: BoxLive.polite),
              styles: [_count, look.muted],
              children: [
                if (find.words.isNotEmpty)
                  TextRun(
                    find.count == 0
                        ? words.nothing
                        : words.found(find.at + 1, find.count),
                  ),
              ],
            ),
          ],
        ),
        _tool(
          ArcaneIcon.chevronUp(size: IconSize.sm),
          words.previous,
          () => find.step(-1),
        ),
        _tool(
          ArcaneIcon.chevronDown(size: IconSize.sm),
          words.next,
          () => find.step(1),
        ),
        _tool(ArcaneIcon.x(size: IconSize.sm), words.close, find.close),
      ],
    );
  }
}
