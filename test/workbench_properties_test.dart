import 'package:arcane_ui/arcane_ui.dart';
import 'package:arcane_ui/src/workbench/color.dart';
import 'package:arcane_ui/src/workbench/field_scope.dart';
import 'package:arcane_ui/workbench.dart';
import 'package:test/test.dart';

import 'field_bench.dart';
import 'nested.dart';

/// Whether a field says that it is wrong, and whether its frame shows it.
(bool, bool) _marks(FieldBench bench) {
  final List<Widget> all = bench.all;
  final Color red = WorkColors(benchTheme).problem;
  final List<(BoxSemantics, List<BoxStyle>)> parts = [
    for (final Widget part in all)
      ...switch (part) {
        StyledField() => [(part.semantics, part.styles)],
        CaretField() => [(part.semantics, part.styles)],
        ColorField() => [
          (BoxSemantics(invalid: part.wrong), const <BoxStyle>[]),
        ],
        StyledBox() => [(part.semantics, part.styles)],
        _ => const [],
      },
  ];
  bool isRed(BoxStyle style) => style.border?.top?.color.value == red.value;
  return (
    parts.any((part) => part.$1.invalid),
    all.any((part) => part is ColorField && part.wrong) ||
        parts.any((part) => part.$2.any(isRed)),
  );
}

void main() {
  group('a row of settings', () {
    Iterable<Widget> row(WorkProperty property) {
      final FieldBench bench = FieldBench(() => property);
      addTearDown(bench.dispose);
      return bench.all;
    }

    test('tells the field its name and what is said about it', () {
      final List<Widget> all = row(
        const WorkProperty(
          label: 'Size',
          controlId: 'size',
          problem: 'Too large',
          warning: 'Large',
          note: 'Default 12',
          control: SizedBox.shrink(),
        ),
      ).toList();
      final FieldScope scope = all.whereType<FieldScope>().single;
      expect(scope.label, 'Size');
      expect(scope.describedBy, 'size-problem size-warning size-note');
      final Map<String?, BoxRole?> said = {
        for (final StyledBox box in all.whereType<StyledBox>())
          if (box.id != null) box.id: box.semantics.role,
      };
      expect(said['size-problem'], BoxRole.alert);
      expect(said['size-warning'], BoxRole.status);
      expect(said.keys, contains('size-note'));
    });

    test('links what is said about a control without an id', () {
      final List<Widget> all = row(
        const WorkProperty(
          label: 'Size',
          problem: 'Too large',
          control: SizedBox.shrink(),
        ),
      ).toList();
      final String said = all.whereType<FieldScope>().single.describedBy!;
      final StyledBox problem = all.whereType<StyledBox>().firstWhere(
        (box) => box.id == said,
      );
      expect(problem.semantics.role, BoxRole.alert);
    });

    test('marks every field in it as wrong while it has a problem', () {
      for (final StatefulWidget field in [
        WorkNumber(value: 2, onChanged: (_) {}),
        WorkText(value: 'a', onChanged: (_) {}),
        WorkText(value: 'a', flat: true, onChanged: (_) {}),
        WorkColor(value: const Color(0xff336699), onChanged: (_) {}),
        WorkCode(text: 'a', maxLines: 4, onChanged: (_) {}),
        WorkChoice<int>(
          value: 0,
          options: const [WorkOption(0, 'On join'), WorkOption(1, 'Never')],
          onChanged: (_) {},
        ),
      ]) {
        for (final bool wrong in [true, false]) {
          final FieldBench bench = FieldBench(
            () => field,
            scopes: [
              FieldScope(
                label: 'Size',
                wrong: wrong,
                child: const SizedBox.shrink(),
              ),
            ],
          );
          addTearDown(bench.dispose);
          final (bool said, bool shown) = _marks(bench);
          expect((said, shown), (wrong, wrong), reason: '$field $wrong');
        }
      }
    });

    test('is the form of the input that it names', () {
      ArcaneFieldScope scope(Widget control, {String? controlId}) => row(
        WorkProperty(
          label: 'Size',
          id: 'row',
          controlId: controlId,
          problem: 'Too large',
          control: control,
        ),
      ).whereType<ArcaneFieldScope>().single;
      const ToggleSwitch named = ToggleSwitch(
        id: 'size',
        value: true,
        label: '',
      );
      const ToggleSwitch other = ToggleSwitch(value: true, label: '');
      ArcaneFieldScope? found(ArcaneFieldScope scope, Widget control) =>
          ArcaneFieldScope.forControl(
            themed(benchTheme, {ArcaneFieldScope: scope}),
            control,
          );
      final ArcaneFieldScope deep = scope(
        const StyledBox(children: [named, other]),
        controlId: 'size',
      );
      expect(found(deep, named)?.invalid, isTrue);
      expect(found(deep, named)?.describedByIds, ['size-problem']);
      expect(found(deep, named)?.hint, 'Too large');
      expect(found(deep, other), isNull);
      // The input itself keeps its id, and one without gets that of the row.
      expect(found(scope(named), named)?.controlId, 'size');
      expect(found(scope(other, controlId: 'size'), other)?.controlId, 'size');
      expect(found(scope(other), other)?.controlId, isNot('row'));
    });

    test('names the mark of a value that was set here', () {
      Iterable<StyledBox> marks({required bool changed}) =>
          row(
                WorkProperty(
                  label: 'Size',
                  changed: changed,
                  control: const SizedBox.shrink(),
                ),
              )
              .whereType<StyledBox>()
              .where((box) => box.semantics.role == BoxRole.img);
      expect(marks(changed: true).single.semantics.label, 'Set here');
      expect(marks(changed: false), isEmpty);
    });

    test('puts its name into the label of the reset button', () {
      IconButton reset(String Function(String name)? label) => row(
        label == null
            ? WorkProperty(
                label: 'Größe',
                onReset: () {},
                control: const SizedBox.shrink(),
              )
            : WorkProperty(
                label: 'Größe',
                onReset: () {},
                resetLabel: label,
                control: const SizedBox.shrink(),
              ),
      ).whereType<IconButton>().single;
      expect(reset(null).tooltip, 'Reset Größe');
      expect(
        reset((String name) => '$name zurücksetzen').tooltip,
        'Größe zurücksetzen',
      );
    });

    test('can be found by its id', () {
      final StyledBox box = row(
        const WorkProperty(
          id: 'row-size',
          label: 'Size',
          control: SizedBox.shrink(),
        ),
      ).whereType<StyledBox>().firstWhere((box) => box.id == 'row-size');
      expect(box.semantics.role, BoxRole.group);
      expect(box.semantics.label, 'Size');
    });
  });

  group('a group of settings', () {
    Iterable<StyledBox> group({int? count}) => FieldBench(
      () => WorkGroup(
        id: 'look',
        label: 'Look',
        open: false,
        count: count,
        onToggle: (_) {},
        builder: () => const SizedBox.shrink(),
      ),
    ).all.whereType<StyledBox>();

    test('counts what is set in it, and says nothing about none', () {
      bool says(Iterable<StyledBox> boxes, String text) => boxes.any(
        (box) => box.children.any((one) => one is TextRun && one.text == text),
      );
      expect(says(group(count: 3), '3 set'), isTrue);
      expect(says(group(count: 0), '0 set'), isFalse);
    });

    test('is read as the page unless the reader has named it', () {
      BoxReading? reading({ValueChanged<String>? onRename}) =>
          FieldBench(
                () => WorkGroup(
                  label: 'HUD \u05d5\u05e9\u05e8\u05ea\u05d9\u05dd',
                  open: false,
                  onRename: onRename,
                  onToggle: (_) {},
                  builder: () => const SizedBox.shrink(),
                ),
              ).all
              .whereType<StyledBox>()
              .firstWhere(
                (box) => box.children.any(
                  (one) => one is TextRun && one.text.startsWith('HUD'),
                ),
              )
              .reading;
      expect(reading(), isNull);
      expect(reading(onRename: (_) {}), BoxReading.ofText);
    });

    test('takes the focus on its name', () {
      final StyledBox button = group().firstWhere((box) => box.id == 'look');
      expect(button.tag, BoxTag.button);
      expect(button.semantics.expanded, isFalse);
    });
  });
}
