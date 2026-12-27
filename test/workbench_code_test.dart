import 'dart:math' as math;

import 'package:arcane_ui/arcane_ui.dart';
import 'package:arcane_ui/src/workbench/code_edit.dart';
import 'package:arcane_ui/src/workbench/coloring.dart';
import 'package:arcane_ui/workbench.dart';
import 'package:test/test.dart';

import 'field_bench.dart';

/// The words of a line with what they are.
List<(String, WorkInk)> _read(String line, [Object? before]) => [
  for (final WorkSpan span in jsonColoring(line, before).spans)
    (line.substring(span.start, span.end), span.ink),
];

String _marked(String text, WorkProblem problem) {
  final (int start, int end) = problem.placeIn(text);
  return text.substring(start, end);
}

/// A field for code whose caret is where a test puts it.
class _Code implements CaretHost {
  String text;
  final List<WorkProblem> problems;
  final String? checked;
  final bool readOnly;
  final CaretControl control = CaretControl();
  final List<String> selected = [];
  late final FieldBench bench = FieldBench(
    () => WorkCode(
      text: text,
      control: control,
      coloring: jsonColoring,
      problems: problems,
      checked: checked,
      readOnly: readOnly,
      onChanged: (next) => text = next,
    ),
  );
  _Code(
    this.text, {
    this.problems = const [],
    this.checked,
    this.readOnly = false,
  }) : value = CaretText(text, caret: 0) {
    control.attach(this);
    addTearDown(bench.dispose);
  }

  CaretField get field => bench.find<CaretField>();

  @override
  CaretText value;
  @override
  BoxArea? areaAt(int offset) => BoxArea(offset * 7, 0, 1, 18);
  @override
  void edit(CaretText next) {
    value = next;
    field
      ..onChanged!(next)
      ..onCaret!(next, null);
  }

  @override
  void select(int anchor, int caret, {required bool focuses}) {
    value = CaretText(value.text, anchor: anchor, caret: caret);
    selected.add(value.selected);
    field.onCaret!(value, null);
  }

  @override
  void reveal(int offset, {required bool centers}) {}
  @override
  void focus() {}

  bool press(
    BoxKey key, {
    bool shift = false,
    bool control = false,
    bool meta = false,
    bool apple = false,
    String? place,
    String? character,
  }) => field.onKey!(
    KeyPress(
      key,
      shift: shift,
      control: control,
      meta: meta,
      apple: apple,
      place: place,
      character: character,
    ),
  );
}

void main() {
  group('the coloring for JSON', () {
    test('tells keys from strings', () {
      expect(_read('  "a\\"b" : "c", "open'), [
        ('"a\\"b"', WorkInk.key),
        (':', WorkInk.sign),
        ('"c"', WorkInk.string),
        (',', WorkInk.sign),
        ('"open', WorkInk.string),
      ]);
    });

    test('knows numbers, words and comments', () {
      expect(_read('[-1.5e+3, true] // "no"'), [
        ('[', WorkInk.sign),
        ('-1.5e+3', WorkInk.number),
        (',', WorkInk.sign),
        ('true', WorkInk.word),
        (']', WorkInk.sign),
        ('// "no"', WorkInk.comment),
      ]);
      expect(_read('"https://a.b"'), [('"https://a.b"', WorkInk.string)]);
      expect(_read('trueish'), isEmpty);
    });

    test('goes on with a comment until it ends', () {
      final ({Object? open, List<WorkSpan> spans}) first = jsonColoring(
        '1 /* a',
        null,
      );
      expect(first.open, isNotNull);
      expect(_read('still', first.open), [('still', WorkInk.comment)]);
      expect(jsonColoring('still', first.open).open, first.open);
      expect(_read('*/ 2', first.open), [
        ('*/', WorkInk.comment),
        ('2', WorkInk.number),
      ]);
      expect(jsonColoring('*/ 2', first.open).open, isNull);
      expect(jsonColoring('/*/', null).open, isNotNull);
      expect(jsonColoring('/**/', null).open, isNull);
    });
  });

  group('the lines of a code', () {
    test('look the same after changes as when they are read at once', () {
      final math.Random random = math.Random(3);
      const List<String> parts = ['/*', '*/', '\n', '"a"', '1', '{', '\n'];
      String text = '';
      final CodeLines lines = CodeLines(text, jsonColoring);
      for (int i = 0; i < 1500; i++) {
        final int from = random.nextInt(text.length + 1);
        final int to = from + random.nextInt(text.length - from + 1) ~/ 4;
        final String next = text.replaceRange(
          from,
          to,
          [
            for (int n = random.nextInt(3); n > 0; n--)
              parts[random.nextInt(parts.length)],
          ].join(),
        );
        lines.follow(next, CaretEdit.between(text, next));
        text = next;
        final CodeLines fresh = CodeLines(text, jsonColoring);
        // Only some lines are asked for, as on a screen.
        final int line = random.nextInt(fresh.length);
        List<Object> spans(CodeLines lines) => [
          for (final WorkSpan span in lines.spans(line))
            (span.start, span.end, span.ink),
        ];
        expect(lines.length, fresh.length);
        expect(spans(lines), spans(fresh), reason: '$line of "$text"');
      }
    });

    test('are read again only where they can have changed', () {
      int reads = 0;
      ({List<WorkSpan> spans, Object? open}) count(String line, Object? on) {
        reads++;
        return jsonColoring(line, on);
      }

      final String before = List<String>.filled(1000, '"a": 1,').join('\n');
      final CodeLines lines = CodeLines(before, count)..spans(999);
      expect(reads, 1000);
      final String typed = before.replaceRange(80, 80, '2');
      lines
        ..follow(typed, CaretEdit.between(before, typed))
        ..spans(999);
      expect(reads, 1001);
      final String opened = typed.replaceRange(80, 80, '/*');
      lines
        ..follow(opened, CaretEdit.between(typed, opened))
        ..spans(20);
      expect(reads, 1012, reason: 'The comment reaches what is in sight');
    });

    test('match brackets, but not those in a string', () {
      const String text = '{ "}": [1, {"a": 2}] }';
      final CodeLines lines = CodeLines(text, jsonColoring);
      expect(lines.brackets(0), (0, text.length - 1));
      expect(lines.brackets(text.length), (text.length - 1, 0));
      expect(lines.brackets(7), (7, 19));
      expect(lines.brackets(3), isNull);
      expect(CodeLines('(]', null).brackets(0), isNull);
      expect(CodeLines('(a\n[b]\n)', null).brackets(8), (7, 0));
    });
  });

  group('the Tab key', () {
    test('puts the step in at the caret', () {
      expect(
        indentCode(const CaretText('ab', caret: 1), '  ', out: false),
        const CaretText('a  b', caret: 3),
      );
    });

    test('moves all selected lines and keeps them selected', () {
      const CaretText now = CaretText('a\nb\n\nc', anchor: 0, caret: 6);
      final CaretText next = indentCode(now, '  ', out: false);
      expect(next.text, '  a\n  b\n\n  c');
      expect((next.anchor, next.caret), (0, 12));
      final CaretText back = indentCode(next, '  ', out: true);
      expect(back.text, now.text);
      expect((back.anchor, back.caret), (0, 6));
    });

    test('leaves out the line that a selection only touches', () {
      const CaretText now = CaretText('a\nb\nc', anchor: 0, caret: 4);
      expect(indentCode(now, '  ', out: false).text, '  a\n  b\nc');
    });

    test('takes back what there is, also a tab', () {
      CaretText out(String text, int caret) =>
          indentCode(CaretText(text, caret: caret), '    ', out: true);
      expect(out('  a', 3), const CaretText('a', caret: 1));
      expect(out('\t\ta', 1), const CaretText('\ta', caret: 0));
      expect(out('a', 1), const CaretText('a', caret: 1));
      expect(out('x\n      a', 3), const CaretText('x\n  a', caret: 2));
    });
  });

  group('the Enter key', () {
    test('begins the new line where the old one does', () {
      expect(
        breakCode(const CaretText('  a, b', caret: 4), '  '),
        const CaretText('  a,\n   b', caret: 7),
      );
      expect(
        breakCode(const CaretText('    ab', caret: 2), '  ').text,
        '  \n    ab',
      );
    });

    test('goes further in after an open bracket', () {
      expect(
        breakCode(const CaretText('  { ', caret: 4), '  '),
        const CaretText('  { \n    ', caret: 9),
      );
      expect(
        breakCode(const CaretText('  {}', caret: 3), '  '),
        const CaretText('  {\n    \n  }', caret: 8),
      );
    });
  });

  group('a problem', () {
    const String text = '{\n  "id": "a b", x\n}';
    test('marks the word at its column, or the next one', () {
      String at(int column) =>
          _marked(text, WorkProblem.at('', line: 2, column: column));
      expect(at(3), '"id"');
      expect(at(8), '"a b"');
      expect(at(9), '"a b"');
      expect(at(11), 'b', reason: 'Inside a string it is a word');
      expect(at(14), ',');
      expect(at(16), 'x');
      expect(at(99), '');
    });

    test('marks a line without the space before it', () {
      expect(
        _marked(text, const WorkProblem.at('', line: 2)),
        '"id": "a b", x',
      );
      expect(_marked(text, const WorkProblem.at('', line: 99)), '}');
      expect(_marked('', const WorkProblem.at('', line: 1, column: 4)), '');
    });
  });

  group('a field for code', () {
    test('indents with Tab, and Escape and Tab leave it', () {
      final _Code code = _Code('a');
      expect(code.press(BoxKey.tab), isTrue);
      expect(code.text, '  a');
      expect(code.press(BoxKey.escape), isTrue);
      expect(code.press(BoxKey.other), isFalse, reason: 'Only Shift');
      expect(code.press(BoxKey.tab), isFalse);
      expect(code.press(BoxKey.escape), isTrue);
      code.press(BoxKey.arrowDown);
      expect(code.press(BoxKey.tab), isTrue);
      expect(code.text, '    a');
    });

    test('that can only be read leaves Tab to the page', () {
      final _Code code = _Code('a', readOnly: true);
      expect(code.press(BoxKey.tab), isFalse);
      expect(code.press(BoxKey.enter), isFalse);
      expect(code.press(BoxKey.escape), isFalse);
      expect(code.field.semantics.describedBy, isNull);
    });

    test('marks its lines with the worst of their problems', () {
      final _Code code = _Code(
        'a\nb',
        problems: const [
          WorkProblem.at('Bad', line: 2),
          WorkProblem('Odd', start: 2, tone: WorkTone.warning),
        ],
      );
      final WorkColors c = WorkColors(benchTheme);
      expect(code.field.gutter!.flags, {1: c.problem});
      expect(code.field.marks.map((mark) => mark.reason), ['Bad', 'Odd']);
      expect(code.field.semantics.invalid, isTrue);
    });

    test('keeps a mark at its word while the check runs behind', () {
      final _Code code = _Code(
        'x\nbad',
        checked: 'bad',
        problems: const [WorkProblem('Wrong', start: 0, end: 3)],
      );
      CaretMark mark() => code.field.marks.single;
      expect((mark().start, mark().end), (2, 5));
      code.edit(const CaretText('x y\nbad', caret: 3));
      expect((mark().start, mark().end), (4, 7));
    });

    test('finds the lines of a file from Windows', () {
      final _Code code = _Code(
        '{\r\n"a": 1\r\n"b": 2\r\n}',
        problems: const [WorkProblem.at('No comma', line: 3, column: 1)],
      );
      final CaretMark mark = code.field.marks.single;
      expect(code.field.text, '{\n"a": 1\n"b": 2\n}');
      expect(code.field.text!.substring(mark.start, mark.end), '"b"');
      code.edit(code.value = CaretText(code.field.text!, caret: 0).insert(' '));
      expect(code.text, ' {\n"a": 1\n"b": 2\n}');
      final CaretMark moved = code.field.marks.single;
      expect(code.field.text!.substring(moved.start, moved.end), '"b"');
    });

    test('shows the two brackets at the caret', () {
      final _Code code = _Code('{ }')..select(3, 3, focuses: true);
      expect(code.field.inks.map((ink) => ink.start), [2, 0]);
      code.select(0, 2, focuses: true);
      expect(code.field.inks, isEmpty);
    });

    test('finds words, counts them and goes around', () {
      final _Code code = _Code('one two ONE\none');
      expect(code.press(BoxKey.other, place: 'f', control: true), isTrue);
      final FieldBench bench = code.bench;
      expect(bench.window.focused.single, bench.field.id);
      bench.type('one');
      expect(_says(bench, '1 of 3'), isTrue);
      expect(code.selected, ['one']);
      bench.press(BoxKey.enter);
      expect(code.selected.last, 'ONE');
      bench
        ..press(BoxKey.enter)
        ..press(BoxKey.enter);
      expect(_says(bench, '1 of 3'), isTrue);
      bench.press(BoxKey.enter, shift: true);
      expect(_says(bench, '3 of 3'), isTrue);
      bench.type('one.');
      expect(_says(bench, 'Not found'), isTrue);
      expect(bench.press(BoxKey.escape), isTrue);
      expect(bench.all.whereType<StyledField>(), isEmpty);
    });

    test('finds with Cmd on an Apple computer', () {
      final _Code code = _Code('one');
      expect(
        code.press(BoxKey.other, place: 'f', control: true, apple: true),
        isFalse,
      );
      expect(
        code.press(BoxKey.other, place: 'f', meta: true, apple: true),
        isTrue,
      );
    });
  });

  test('a control reaches a field that opens with it', () {
    final CaretControl control = CaretControl()..goTo(3);
    final _Code code = _Code('a\nb\nc');
    control.attach(code);
    expect(code.value.caret, 4);
  });

  test('the words of a code can be read on its ground', () {
    for (final WorkAccent accent in [
      WorkAccent.blue,
      WorkAccent.sky,
      WorkAccent.purple,
      WorkAccent.pink,
    ]) {
      for (final bool dark in [true, false]) {
        final WorkColors c = WorkColors(
          workbenchTheme('One', accent).preferences(dark: dark),
        );
        for (final WorkInk ink in WorkInk.values) {
          expect(
            contrastRatio(CodeLines.colorOf(ink, c).value, c.inset.value),
            greaterThanOrEqualTo(4.5),
            reason: '${ink.name}, dark: $dark',
          );
        }
        for (final Color ground in [c.selected, c.groundOf(WorkTone.warning)]) {
          expect(
            contrastRatio(c.ink.value, ground.value),
            greaterThanOrEqualTo(4.5),
          );
        }
      }
    }
  });
}

bool _says(FieldBench bench, String text) =>
    bench.all.any((one) => one is TextRun && one.text == text);
