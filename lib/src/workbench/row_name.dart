import 'package:arcane_ui/src/page_window.dart';
import 'package:arcane_ui/src/runtime.dart';
import 'package:arcane_ui/src/styled_box.dart';
import 'package:arcane_ui/src/workbench/row_look.dart';

int _fields = 0;

/// A field in the place of a name, which begins with the whole name selected.
///
/// Enter keeps what is in it, and so does a press elsewhere. Escape and an
/// empty field leave the name as it was.
class WorkNameField extends StatefulWidget {
  final String name;

  /// Has the new name, or null if the old one stays.
  final ValueChanged<String?> onDone;

  /// The control that gets the focus after Enter or Escape.
  final String? returnTo;

  /// What the field is called for a screen reader.
  final String label;
  const WorkNameField({
    required this.name,
    required this.onDone,
    this.returnTo,
    this.label = 'Name',
    super.key,
  });

  @override
  State<WorkNameField> createState() => _WorkNameFieldState();
}

class _WorkNameFieldState extends State<WorkNameField> {
  final String _id = 'work-name-${_fields++}';
  late String _text = widget.name;
  late final PageWindow _window = PageWindow.of(context);
  bool _asked = false, _done = false;

  void _end({required bool keeps, bool byKey = false}) {
    if (_done) return;
    _done = true;
    final String name = _text.trim();
    final bool isNew = keeps && name.isNotEmpty && name != widget.name;
    widget.onDone(isNew ? name : null);
    if (widget.returnTo case final String control when byKey) {
      _window.afterBuild(() => _window.focus(control, scrolls: false));
    }
  }

  bool _onKey(KeyPress press) {
    switch (press.key) {
      case BoxKey.enter:
        _end(keeps: true, byKey: true);
      case BoxKey.escape:
        _end(keeps: false, byKey: true);
      case _:
        return false;
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    if (!_asked) {
      _asked = true;
      _window.afterBuild(() {
        if (mounted) _window.focus(_id);
      });
    }
    return StyledField(
      id: _id,
      value: _text,
      semantics: BoxSemantics(label: widget.label),
      autocomplete: 'off',
      spellcheck: false,
      onChanged: (String text) => setState(() => _text = text),
      onKey: _onKey,
      // What the keyboard on a screen sends instead of a key.
      onSubmitted: (_) => _end(keeps: true, byKey: true),
      onFocus: (bool focused) {
        if (!focused) _end(keeps: true);
      },
      styles: [RowLook.of(context).field],
    );
  }
}
