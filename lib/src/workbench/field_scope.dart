import 'package:arcane_ui/src/runtime.dart';

/// The ids that a screen reader follows, each of them once, or null if there
/// are none.
String? idsOf(Iterable<String?> ids) {
  final String all = {
    for (final String some in ids.nonNulls) ...some.split(' '),
  }.join(' ').trim();
  return all.isEmpty ? null : all;
}

/// What a row of settings says of the fields in it, so that a screen reader
/// hears the name and the problem of the setting there.
class FieldScope extends InheritedWidget {
  final String label;

  /// The ids of the sentences under the field.
  final String? describedBy;

  /// Whether what the fields hold is wrong for the setting.
  final bool wrong;
  final bool _ends;
  const FieldScope({
    required this.label,
    this.describedBy,
    this.wrong = false,
    required super.child,
    super.key,
  }) : _ends = false;

  /// Around what opens from a field and is no part of its row.
  const FieldScope.end({required super.child, super.key})
    : label = '',
      describedBy = null,
      wrong = false,
      _ends = true;

  static FieldScope? of(BuildContext context) {
    final FieldScope? scope = context
        .dependOnInheritedWidgetOfExactType<FieldScope>();
    return scope == null || scope._ends ? null : scope;
  }

  @override
  bool updateShouldNotify(FieldScope oldWidget) =>
      label != oldWidget.label ||
      describedBy != oldWidget.describedBy ||
      wrong != oldWidget.wrong;
}
