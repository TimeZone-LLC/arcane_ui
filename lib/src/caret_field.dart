import 'package:arcane_ui/src/box_style.dart';
import 'package:arcane_ui/src/caret_text.dart';
import 'package:arcane_ui/src/page_window.dart';
import 'package:arcane_ui/src/runtime.dart';
import 'package:arcane_ui/src/styled_box.dart';

/// What a host lets a [CaretControl] do with the field on screen.
abstract interface class CaretHost {
  CaretText get value;
  BoxArea? areaAt(int offset);
  void edit(CaretText next);
  void select(int anchor, int caret, {required bool focuses});
  void reveal(int offset, {required bool centers});
  void focus();
}

/// Reaches into a [CaretField] from outside, such as from the button that
/// makes the selected words bold.
///
/// Calls before the field is on screen wait for it, and the last one counts.
/// So a page can open a text and go to one of its lines in the same step.
class CaretControl {
  CaretHost? _host;
  void Function(CaretHost host)? _waiting;

  /// For the hosts. The result ends the connection.
  VoidCallback attach(CaretHost host) {
    _host = host;
    if (_waiting case final void Function(CaretHost host) work) {
      _waiting = null;
      work(host);
    }
    return () {
      if (_host == host) _host = null;
    };
  }

  void _run(void Function(CaretHost host) work) {
    if (_host case final CaretHost host) {
      work(host);
    } else {
      _waiting = work;
    }
  }

  /// The text and its caret as they are now, or null while the field is not
  /// on screen.
  CaretText? get value => _host?.value;

  /// Where the caret is in the window. Null while it is out of sight.
  BoxArea? get area => switch (_host) {
    final CaretHost host => host.areaAt(host.value.caret),
    null => null,
  };
  BoxArea? areaAt(int offset) => _host?.areaAt(offset);

  /// Writes a text and its selection in one step, which the reader can undo
  /// like a key press. The field takes the focus and reports the change.
  void edit(CaretText next) => _run((host) => host.edit(next.clamped()));

  /// Selects from [anchor] to [caret], or puts the caret at [anchor], and
  /// scrolls there.
  void select(int anchor, {int? caret, bool focuses = true}) =>
      _run((host) => host.select(anchor, caret ?? anchor, focuses: focuses));

  /// Puts the caret in a line and shows the lines around it. Both count from
  /// 1, as in the messages of a compiler.
  void goTo(int line, {int column = 1, bool focuses = true}) => _run((host) {
    final String text = host.value.text;
    final List<int> starts = CaretPaint.lineStarts(text);
    final int at = (line - 1).clamp(0, starts.length - 1);
    final int end = at + 1 < starts.length ? starts[at + 1] - 1 : text.length;
    final int offset = (starts[at] + column - 1).clamp(starts[at], end);
    host
      ..select(offset, offset, focuses: focuses)
      ..reveal(offset, centers: true);
  });

  /// Scrolls to a place in the text without moving the caret. It does nothing
  /// for a place in sight.
  void reveal(int offset) =>
      _run((host) => host.reveal(offset, centers: false));

  void focus() => _run((host) => host.focus());
}

/// A field for text whose caret the app can follow and move, and whose text
/// it can color.
///
/// Like [StyledField] it has no look of its own. The [styles] are those of
/// the box around the text, which scrolls. It follows the focus with
/// [BoxWhen.focusWithin].
///
/// The platform draws the letters twice, once for the caret and once for the
/// colors, so a color never moves a letter. Ligatures and kerning are off,
/// and a line has to have a [BoxStyle.leading] around it.
///
/// Nothing in it corrects or completes what is typed.
class CaretField extends Widget {
  final CaretControl? control;

  /// The text to show. A field without it keeps what the reader types. See
  /// [shown] for the text that places count in.
  final String? text;

  /// Takes line breaks. Without it the Enter key submits.
  final bool multiline;

  /// Breaks long lines at the edge instead of scrolling to their end.
  final bool wraps;

  /// How many lines it is tall at least and at most. Null leaves the height
  /// to the [styles].
  final int? minLines, maxLines;

  /// The letters that a tab is as wide as.
  final int tabWidth;

  /// The side from which the text is read, such as the left for code on a page
  /// that reads from right to left. Null follows the page. One line stands at
  /// the side where the page begins either way.
  final BoxReading? reading;
  final String? placeholder, id;
  final BoxStyle? placeholderStyle;
  final BoxSemantics semantics;

  /// The looks of parts of [text]. While the reader types ahead of the app
  /// they stay with their letters.
  final List<CaretInk> inks;

  /// The looks of one line, which counts from 0, with places in that line. It
  /// runs for the lines in sight, so a long text stays quick.
  final List<CaretInk> Function(int line, String text)? lineInks;

  /// The mistakes in [text].
  final List<CaretMark> marks;

  /// Numbers the lines. Needs [multiline] without [wraps].
  final CaretGutter? gutter;
  final bool readOnly, disabled, autofocus;
  final int? tabIndex;

  /// Runs with every change of the text, whoever makes it but the app.
  final ValueChanged<CaretText>? onChanged;

  /// Runs with every change and move of the caret, and with its place in the
  /// window if it is in sight. After a change it follows [onChanged].
  final void Function(CaretText value, BoxArea? area)? onCaret;

  /// Follows the letter under a resting pointer, or null beside the text.
  final void Function(int? offset, BoxArea? area)? onPoint;
  final ValueChanged<String>? onSubmitted;
  final ValueChanged<bool>? onFocus;

  /// Hears each key before the field does. A key that an input method uses
  /// for itself does not come here.
  final KeyHandler? onKey;
  final List<BoxStyle> styles;
  const CaretField({
    this.control,
    this.text,
    this.multiline = false,
    this.wraps = true,
    this.minLines,
    this.maxLines,
    this.tabWidth = 4,
    this.reading,
    this.placeholder,
    this.placeholderStyle,
    this.id,
    this.semantics = const BoxSemantics(),
    this.inks = const [],
    this.lineInks,
    this.marks = const [],
    this.gutter,
    this.readOnly = false,
    this.disabled = false,
    this.autofocus = false,
    this.tabIndex,
    this.onChanged,
    this.onCaret,
    this.onPoint,
    this.onSubmitted,
    this.onFocus,
    this.onKey,
    this.styles = const [],
    super.key,
  }) : assert(gutter == null || multiline && !wraps);

  /// The [text] as the field holds and reports it: with `\n` between the lines,
  /// and none in a field of one line. All places count in this one.
  String? get shown => switch (text) {
    final String text when multiline => CaretText.plain(text),
    final String text => CaretText.plain(text).replaceAll('\n', ''),
    null => null,
  };

  /// What [reading] comes to for the text of now. An empty field goes by its
  /// [placeholder].
  BoxReading? get side => reading != BoxReading.ofText
      ? reading
      : BoxReading.sideOf((text ?? '').isEmpty ? placeholder ?? '' : text!);

  /// The looks of [now], which is what the field shows, with those [over]
  /// them that only the host knows of.
  CaretPaint paint(String now, {List<CaretInk> over = const []}) => CaretPaint(
    now,
    from: shown,
    inks: inks,
    marks: marks,
    over: over,
    lineInks: lineInks,
  );

  /// What a screen reader hears with the caret at [offset] of [now].
  String reasonAt(String now, int offset) {
    if (marks.isEmpty) return '';
    final String? shown = this.shown;
    final CaretEdit? edit = shown == null || shown == now
        ? null
        : CaretEdit.between(shown, now);
    return {
      for (final CaretMark mark in marks)
        if ((edit == null ? mark : mark.after(edit)).holds(offset)) mark.reason,
    }.join('\n');
  }
}
