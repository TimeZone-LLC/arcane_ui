import 'package:arcane_ui/arcane_ui.dart';
import 'package:arcane_ui/picker_face.dart';
import 'package:test/test.dart';

import 'nested.dart';

const List<ComboboxOption<int>> _options = <ComboboxOption<int>>[
  ComboboxOption<int>(value: 1, label: 'Emma'),
  ComboboxOption<int>(value: 2, label: 'Dune'),
];

typedef _Pick = Widget Function({
  String? id,
  String? label,
  String? error,
  VoidCallback? clear,
});

final Map<String, _Pick> _pickers = <String, _Pick>{
  'combobox':
      ({String? id, String? label, String? error, VoidCallback? clear}) =>
          ArcaneCombobox<int>(
            id: id,
            label: label,
            error: error,
            value: 1,
            options: _options,
            clearable: clear != null,
            onChanged: (_) => clear?.call(),
          ),
  'select dialog':
      ({String? id, String? label, String? error, VoidCallback? clear}) =>
          ArcaneSelectDialog<int>(
            id: id,
            label: label,
            error: error,
            value: 1,
            options: _options,
            clearable: clear != null,
            onClear: clear,
            onToggle: () {},
          ),
  'date': ({String? id, String? label, String? error, VoidCallback? clear}) =>
      ArcaneDatePicker(
        id: id,
        label: label,
        error: error,
        value: DateTime(2026, 4, 24),
        clearable: clear != null,
        onChanged: (_) => clear?.call(),
      ),
  'time': ({String? id, String? label, String? error, VoidCallback? clear}) =>
      ArcaneTimePicker(
        id: id,
        label: label,
        error: error,
        value: const TimeOfDay(hour: 8, minute: 30),
        onChanged: (_) {},
      ),
  'selector':
      ({String? id, String? label, String? error, VoidCallback? clear}) =>
          Selector<String>(
            id: id,
            label: label,
            values: const <String>['Emma', 'Dune'],
            labelBuilder: (String value) => value,
            value: 'Emma',
            canUnselect: clear != null,
            onChanged: (_) => clear?.call(),
          ),
};

/// The parts of the picker in [root], with the inherited widgets above them.
({PickerControl control, BuildContext context}) _open(
  Widget root,
  ArcaneTheme theme, [
  Map<Type, InheritedWidget> scopes = const <Type, InheritedWidget>{},
]) {
  final BuildContext context = themed(theme, scopes);
  switch (root) {
    case ArcaneFieldScope():
      return _open(root.control!, theme, <Type, InheritedWidget>{
        ArcaneFieldScope: root,
      });
    case PickerControl():
      return (control: root, context: context);
    case InheritedWidget():
      return _open(root.child, theme, <Type, InheritedWidget>{
        ...scopes,
        root.runtimeType: root,
      });
    case StatelessWidget():
      return _open(root.build(context), theme, scopes);
    default:
      final StateBinding binding = StateBinding(
        root as StatefulWidget,
        context,
        (void Function() change) => change(),
      );
      addTearDown(binding.dispose);
      return _open(binding.build(), theme, scopes);
  }
}

ArcaneFieldScope _form(
  Widget control, {
  bool invalid = false,
  bool disabled = false,
}) => ArcaneFormField(
  disabled: disabled,
  children: <Widget>[
    const ArcaneFieldLabel('Next book'),
    control,
    const ArcaneFieldDescription('Pick one'),
    if (invalid) const ArcaneFieldError('Sold out'),
  ],
).scope('generated');

void main() {
  for (final MapEntry<String, _Pick>(:String key, value: _Pick pick)
      in _pickers.entries) {
    for (final ArcaneTheme theme in ArcaneTheme.presets) {
      test('a form field names and marks its $key in ${theme.name}', () {
        final Widget control = pick();
        final ArcaneFieldScope scope = _form(control, invalid: true);
        expect(scope.control, same(control));
        final (control: PickerControl parts, :BuildContext context) = _open(
          scope,
          theme,
        );
        final ChoiceTrigger trigger = parts.trigger;
        expect(ArcaneFieldScope.forControl(context, trigger), same(scope));
        expect(trigger.accessibleName, startsWith('Next book, '));
        expect(trigger.invalid, isTrue);
        expect(trigger.face?.caption, isNull);
        expect(parts.children.whereType<ArcaneFieldError>(), isEmpty);
        expect(parts.children.whereType<Text>(), isEmpty);
        expect(parts.panel.title, 'Next book');
      });
    }

    test('a $key keeps a label, an error and an id of its own', () {
      final Widget control = pick(id: 'book', label: 'Shelf', error: 'Gone');
      final ArcaneFieldScope scope = _form(control);
      expect(scope.controlId, 'book-trigger');
      final ChoiceTrigger trigger = _open(
        scope,
        ArcaneTheme.shadcn,
      ).control.trigger;
      expect(trigger.id, 'book-trigger');
      expect(trigger.accessibleName, startsWith('Shelf, '));
      if (key == 'selector') return;
      expect(trigger.invalid, isTrue);
      expect(trigger.note, 'Gone');
    });

    test('a disabled form field turns off its $key', () {
      int cleared = 0;
      final PickerControl parts = _open(
        _form(pick(clear: () => cleared++), disabled: true),
        ArcaneTheme.neon,
      ).control;
      expect(parts.trigger.enabled, isFalse);
      expect(parts.trigger.face?.clear, isNull);
      for (final Button button in parts.children.whereType<Button>().toList()) {
        expect(button.enabled, isFalse);
      }
      expect(cleared, 0);
    });
  }

  test('a picker outside the label of its form stays on its own', () {
    final Widget first = _pickers['date']!();
    final Widget second = _pickers['time']!();
    final ArcaneFieldScope scope = ArcaneFormField(
      children: <Widget>[const ArcaneFieldLabel('Due'), first, second],
    ).scope('generated');
    final (:PickerControl control, :BuildContext context) = _open(
      second,
      ArcaneTheme.arcane,
      <Type, InheritedWidget>{ArcaneFieldScope: scope},
    );
    expect(control.trigger.accessibleName, '08:30 AM');
    expect(ArcaneFieldScope.forControl(context, control.trigger), isNull);
  });

  test('a select dialog reports the note below its field', () {
    ChoiceTrigger trigger({String? help, String? error}) => _open(
      ArcaneSelectDialog<int>(
        label: 'Targets',
        helperText: help,
        error: error,
        options: _options,
        onToggle: () {},
      ),
      ArcaneTheme.studio,
    ).control.trigger;
    expect(trigger().note, isNull);
    expect(trigger(help: 'Pick every target').note, 'Pick every target');
    expect(trigger(help: 'Pick every target').invalid, isFalse);
    expect(trigger(help: 'Pick every target', error: 'None').note, 'None');
  });
}
