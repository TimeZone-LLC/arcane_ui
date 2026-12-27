import 'package:arcane_ui/src/runtime.dart';
import 'package:arcane_ui/src/styled_box.dart';

/// A key with those that are held down for it.
class KeyChord {
  final bool mod, control, meta, alt, shift;

  /// In small letters.
  final String key;
  const KeyChord(
    this.key, {
    required this.mod,
    required this.control,
    required this.meta,
    required this.alt,
    required this.shift,
  });

  static final Map<String, KeyChord> _known = {};

  /// Reads [keys] that have to be right.
  factory KeyChord.of(String keys) => _known[keys] ??= _demand(keys);

  static KeyChord _demand(String keys) {
    final KeyChord? chord = read(keys);
    assert(chord != null, 'Unknown key in $keys');
    return chord ??
        KeyChord(
          keys,
          mod: false,
          control: false,
          meta: false,
          alt: false,
          shift: false,
        );
  }

  /// Null for words that are no key with others held down.
  static KeyChord? read(String keys) {
    final Set<String> held = {};
    String rest = keys.toLowerCase();
    while (true) {
      final int end = rest.indexOf('+');
      if (end < 1 || end == rest.length - 1) break;
      final String part = rest.substring(0, end).trim();
      final String name = _aliases[part] ?? part;
      if (!const {'mod', 'ctrl', 'cmd', 'alt', 'shift'}.contains(name)) {
        return null;
      }
      held.add(name);
      rest = rest.substring(end + 1);
    }
    if (rest.length > 1) rest = rest.trim();
    final String key = _aliases[rest] ?? rest;
    if (key.length != 1 &&
        !_named.containsKey(key) &&
        !_function.hasMatch(key)) {
      return null;
    }
    return KeyChord(
      key,
      mod: held.contains('mod'),
      control: held.contains('ctrl'),
      meta: held.contains('cmd'),
      alt: held.contains('alt'),
      shift: held.contains('shift'),
    );
  }

  static const Map<String, String> _aliases = {
    'mod': 'mod',
    'ctrl': 'ctrl',
    'control': 'ctrl',
    'cmd': 'cmd',
    'meta': 'cmd',
    'alt': 'alt',
    'option': 'alt',
    'shift': 'shift',
    'esc': 'escape',
    'del': 'delete',
    'arrowup': 'up',
    'arrowdown': 'down',
    'arrowleft': 'left',
    'arrowright': 'right',
    ' ': 'space',
  };
  static const Map<String, (BoxKey, String)> _named = {
    'enter': (BoxKey.enter, 'Enter'),
    'escape': (BoxKey.escape, 'Esc'),
    'space': (BoxKey.space, 'Space'),
    'tab': (BoxKey.tab, 'Tab'),
    'delete': (BoxKey.delete, 'Delete'),
    'backspace': (BoxKey.backspace, 'Backspace'),
    'home': (BoxKey.home, 'Home'),
    'end': (BoxKey.end, 'End'),
    'pageup': (BoxKey.pageUp, 'Page Up'),
    'pagedown': (BoxKey.pageDown, 'Page Down'),
    'up': (BoxKey.arrowUp, 'Up'),
    'down': (BoxKey.arrowDown, 'Down'),
    'left': (BoxKey.arrowLeft, 'Left'),
    'right': (BoxKey.arrowRight, 'Right'),
  };
  static final RegExp _function = RegExp(r'^f([1-9]|1[0-2])$');
  static final RegExp _letter = RegExp(r'^[a-z]$');
  static final RegExp _digit = RegExp(r'^\d$');

  /// With Ctrl or Cmd these work on the text of a field.
  static const Set<String> _edits = {
    ...{'a', 'c', 'v', 'x', 'y', 'z'},
    ...{'up', 'down', 'left', 'right', 'home', 'end'},
    ...{'backspace', 'delete'},
  };

  /// Whether a field has a use for the key.
  bool get types =>
      !_function.hasMatch(key) &&
      (!mod && !control && !meta || _edits.contains(key));

  bool fits(KeyPress press) {
    final bool withControl = control || mod && !press.apple;
    final bool withMeta = meta || mod && press.apple;
    final String? typed = press.character?.toLowerCase();
    if (_function.hasMatch(key)) {
      if (press.place != key && !(key == 'f2' && press.key == BoxKey.f2)) {
        return false;
      }
    } else if (_named[key] case (final BoxKey named, _)) {
      // The key over Return on an Apple keyboard is called Delete.
      final bool erases =
          press.apple && key == 'delete' && press.key == BoxKey.backspace;
      if (press.key != named && !erases) return false;
    } else if (_letter.hasMatch(key)) {
      // Another alphabet, or Option, types something that is no letter here.
      final bool known = typed != null && _letter.hasMatch(typed);
      if ((known ? typed : press.place) != key) return false;
    } else if (typed == key && !shift) {
      // Elsewhere a sign may need Shift or AltGr, which reads as Ctrl and Alt.
      final bool signs =
          press.control && press.alt && !press.apple && !withControl && !alt;
      return press.meta == withMeta &&
          (signs || press.control == withControl && press.alt == alt);
    } else if (typed != key && !(_digit.hasMatch(key) && press.place == key)) {
      return false;
    }
    return press.control == withControl &&
        press.meta == withMeta &&
        press.alt == alt &&
        press.shift == shift;
  }

  List<String> words({
    required bool apple,
    required Map<String, String> names,
  }) => [
    for (final String word in [
      if (control || mod && !apple) 'Ctrl',
      if (alt) apple ? 'Option' : 'Alt',
      if (shift) 'Shift',
      if (meta || mod && apple) 'Cmd',
      _named[key]?.$2 ?? key.toUpperCase(),
    ])
      names[word] ?? word,
  ];
}

/// The names of the keys in another language, for the parts inside: `{'Ctrl':
/// 'Strg', 'Delete': 'Entf'}`. What is missing stays in English.
class WorkKeyNames extends InheritedWidget {
  final Map<String, String> names;
  const WorkKeyNames({required this.names, required super.child, super.key});

  static Map<String, String> of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<WorkKeyNames>()?.names ??
      const {};

  @override
  bool updateShouldNotify(WorkKeyNames oldWidget) => names != oldWidget.names;
}

/// What the entry of a menu says of its keys, such as `Ctrl+D` for `Mod+D`. A
/// phone has no keys to name. Words that are no key stay as they are.
String? keysOnDevice(
  String? keys, {
  required bool apple,
  required bool hovers,
  Map<String, String> names = const {},
}) {
  if (keys == null) return null;
  final KeyChord? chord = KeyChord.read(keys);
  if (chord == null) return keys;
  return hovers ? chord.words(apple: apple, names: names).join('+') : null;
}
