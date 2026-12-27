import 'dart:async';

import 'package:arcane_ui/src/runtime.dart';

/// What the reader types into a field for a value of [T], until it is one.
///
/// A text that is no value stays while the field has the focus. Then the field
/// goes back to the last value.
mixin FieldDraft<T extends Object, W extends StatefulWidget> on State<W> {
  /// What the app has set, or null.
  T? get given;
  String write(T value);

  /// Reads a text that may be no value for this field.
  ({T? value, String? problem}) read(String text);
  void send(T? value);
  ValueChanged<String?>? get onProblem;

  String? _draft;
  late T? _known = given;
  String? _problem;

  /// What the field shows.
  String get draft => _draft ?? _shown;
  String get _shown => switch (given) {
    final T value => write(value),
    null => '',
  };
  String? get problem => _problem;

  /// Takes over a new value of the app. One from elsewhere, such as from Undo,
  /// ends what is being typed.
  void follow(T? before) {
    if (given == before) return;
    if (given != _known) {
      _draft = null;
      if (_problem != null) {
        _problem = null;
        final ValueChanged<String?>? hear = onProblem;
        scheduleMicrotask(() => hear?.call(null));
      }
    }
    _known = given;
  }

  void _tell(String? problem) {
    if (problem == _problem) return;
    _problem = problem;
    onProblem?.call(problem);
  }

  void _send(T? value) {
    if (value == _known) return;
    _known = value;
    send(value);
  }

  /// Takes what is in the field now, and reports a value at once if [live].
  void type(String text, {required bool live}) {
    final ({T? value, String? problem}) now = read(text);
    setState(() {
      _draft = text;
      _tell(now.problem);
    });
    if (live && now.problem == null) _send(now.value);
  }

  /// Ends the typing, and returns whether there was any.
  bool finish() {
    final String? draft = _draft;
    if (draft == null) return false;
    final ({T? value, String? problem}) now = read(draft);
    setState(() {
      _draft = null;
      _tell(null);
    });
    if (now.problem == null) _send(now.value);
    return true;
  }

  /// Puts the last value back, and returns whether there was another text.
  bool restore() {
    if (_draft == null || _draft == _shown) return false;
    setState(() {
      _draft = null;
      _tell(null);
    });
    return true;
  }

  void focusChanged(bool focused) => focused ? _known = given : finish();
}
