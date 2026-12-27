/// Tells what the app wants in a field from a text that it has not kept up
/// with. The hosts ask it before they write a text into a field.
///
/// A build can come while the app still holds an older text, such as before a
/// server has answered. That text must not undo what the reader types. An app
/// that refuses a text gives the older one as well, so that one counts only
/// once the reader has left the field.
class TypedText {
  /// A text of any length comes with every key, so only a few are kept.
  static const int _most = 64;

  /// What the reader typed and the app has not given back yet.
  final List<String> _ahead = <String>[];
  String? _given;

  TypedText(String? first) : _given = first;

  /// Notes a [text] that goes to the app.
  void typed(String text) {
    if (_ahead.length == _most) _ahead.removeAt(0);
    _ahead.add(text);
  }

  /// From here on the text of the app counts again, such as after the reader
  /// has left the field or handed in the text.
  void settle() => _ahead.clear();

  /// Whether a build that gives [text] changes the field.
  bool takes(String text) {
    final String? before = _given;
    _given = text;
    final int at = _ahead.lastIndexOf(text);
    if (at >= 0) {
      _ahead.removeRange(0, at + 1);
      return false;
    }
    if (_ahead.isNotEmpty && text == before) return false;
    _ahead.clear();
    return true;
  }
}
