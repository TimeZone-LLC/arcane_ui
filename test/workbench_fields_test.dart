import 'package:arcane_ui/arcane_ui.dart';
import 'package:arcane_ui/src/workbench/color.dart';
import 'package:arcane_ui/studio_face.dart';
import 'package:arcane_ui/workbench.dart';
import 'package:test/test.dart';

import 'field_bench.dart';

/// The numbers and problems that a [WorkNumber] has reported.
class _Heard {
  double? value;
  final List<double?> values = [];
  final List<String?> problems = [];
  _Heard(this.value);

  FieldBench field({
    double? min,
    double? max,
    double step = 1,
    bool whole = false,
    bool required = false,
    bool live = true,
    bool readOnly = false,
    String? placeholder,
  }) {
    final FieldBench bench = FieldBench(
      () => WorkNumber(
        label: 'Size',
        value: value,
        min: min,
        max: max,
        step: step,
        whole: whole,
        required: required,
        live: live,
        readOnly: readOnly,
        placeholder: placeholder,
        onProblem: problems.add,
        onChanged: (next) => values.add(value = next),
      ),
    );
    addTearDown(bench.dispose);
    bench.focus(true);
    return bench;
  }
}

void main() {
  group('a number', () {
    test('is read as people write it', () {
      final Map<String, double?> texts = {
        '1,5': 1.5,
        ' 12 ': 12,
        '-.5': -.5,
        '\u22123': -3,
        '+4': 4,
        '5.': 5,
        '1e3': 1000,
        '2.5E-1': .25,
        '': null,
        '-': null,
        '.': null,
        '1.2.3': null,
        '1,000.5': null,
        '0x10': null,
        'NaN': null,
        'Infinity': null,
        '1e999': null,
      };
      for (final MapEntry(key: String text, value: double? value)
          in texts.entries) {
        expect(WorkNumber.read(text), value, reason: '"$text"');
      }
    });

    test('is written without zeros at its end, and read back the same', () {
      expect(WorkNumber.write(5), '5');
      expect(WorkNumber.write(-0.25), '-0.25');
      for (final double value in [0, 1.5, -12, 1e21, 1e-7, 123456789.125]) {
        expect(WorkNumber.read(WorkNumber.write(value)), value);
      }
    });

    test('is reported while it is typed, and stays as it was typed', () {
      final _Heard heard = _Heard(5);
      final FieldBench bench = heard.field();
      bench
        ..type('5,')
        ..type('5,5');
      expect(heard.values, [5.5]);
      expect(bench.field.value, '5,5');
      bench.focus(false);
      expect(bench.field.value, '5.5');
      expect(heard.values, [5.5]);
    });

    test('that is no value stays in the field and says why', () {
      final _Heard heard = _Heard(5);
      final FieldBench bench = heard.field(min: 0, max: 10, whole: true);
      for (final (String text, String problem) in [
        ('x', 'Not a number'),
        ('11', 'At most 10'),
        ('-1', 'At least 0'),
        ('1.5', 'Needs a whole number'),
      ]) {
        bench.type(text);
        expect(heard.problems.last, problem);
        expect(bench.field.value, text);
        expect(bench.field.semantics.invalid, isTrue);
      }
      expect(bench.press(BoxKey.enter), isTrue);
      expect(bench.field.value, '1.5', reason: 'Enter does not throw it away');
      expect(heard.values, isEmpty);
      bench.focus(false);
      expect(bench.field.value, '5');
      expect(heard.problems.last, isNull);
      expect(heard.value, 5);
    });

    test('names the one end that it has', () {
      expect(WorkNumber.say(.range, '3', null), 'At least 3');
      expect(WorkNumber.say(.range, null, '9'), 'At most 9');
    });

    test('that is missing means not set, unless it is required', () {
      final _Heard free = _Heard(5), bound = _Heard(5);
      free.field(min: 1).type('');
      expect(free.values, [null]);
      expect(free.problems, isEmpty);
      bound.field(required: true).type(' ');
      expect(bound.values, isEmpty);
      expect(bound.problems, ['Needs a number']);
    });

    test('goes up and down in steps without an error in the last place', () {
      final _Heard heard = _Heard(.1);
      final FieldBench bench = heard.field(max: 1.35, step: .1);
      bench
        ..press(BoxKey.arrowUp)
        ..press(BoxKey.arrowUp);
      expect(heard.values, [.2, .3]);
      expect(bench.field.value, '0.3');
      bench.press(BoxKey.arrowUp, shift: true);
      expect(heard.values.last, 1.3);
      bench.press(BoxKey.arrowUp, shift: true);
      expect(heard.values.last, 1.35);
      expect(bench.press(BoxKey.arrowDown, control: true), isFalse);
    });

    test('steps from what the empty field shows', () {
      final _Heard heard = _Heard(null);
      heard.field(placeholder: '320').press(BoxKey.arrowDown);
      expect(heard.values, [319]);
    });

    test('waits for Enter or the end of the typing when it should', () {
      final _Heard heard = _Heard(5);
      final FieldBench bench = heard.field(live: false)..type('7');
      expect(heard.values, isEmpty);
      expect(bench.press(BoxKey.enter), isTrue);
      expect(heard.values, [7]);
      expect(
        bench.press(BoxKey.enter),
        isFalse,
        reason: 'A dialog may want it',
      );
      bench
        ..type('8')
        ..focus(false);
      expect(heard.values, [7, 8]);
    });

    test('comes back with Escape', () {
      final _Heard heard = _Heard(5);
      final FieldBench bench = heard.field(live: false)..type('70');
      expect(bench.press(BoxKey.escape), isTrue);
      expect(bench.field.value, '5');
      expect(bench.press(BoxKey.escape), isFalse);
    });

    test('from elsewhere takes the place of what is being typed', () async {
      final _Heard heard = _Heard(5);
      final FieldBench bench = heard.field(max: 10)..type('99');
      expect(heard.problems, ['At most 10']);
      heard.value = 3;
      expect(bench.field.value, '3');
      await Future<void>.value();
      expect(heard.problems.last, isNull);
    });

    test('that can only be read does not change', () {
      final _Heard heard = _Heard(5);
      expect(heard.field(readOnly: true).press(BoxKey.arrowUp), isTrue);
      expect(heard.values, isEmpty);
    });

    test('has the keys that a phone needs for it', () {
      FieldKeypad keys({double? min, bool whole = false}) =>
          _Heard(1).field(min: min, whole: whole).field.keypad;
      expect(keys(min: 0, whole: true), FieldKeypad.whole);
      expect(keys(min: 0), FieldKeypad.decimal);
      expect(keys(whole: true), FieldKeypad.letters);
      expect(keys(min: -4), FieldKeypad.letters);
    });
  });

  group('a color', () {
    test('is read with and without its sign, alpha first', () {
      expect(WorkColor.read('#ffaa00')!.value, 0xffffaa00);
      expect(WorkColor.read('80FFAA00')!.value, 0x80ffaa00);
      expect(WorkColor.read(' #fa0 ')!.value, 0xffffaa00);
      for (final String text in ['', '#', '#ffaa0', '#ffaa001', 'gold']) {
        expect(WorkColor.read(text), isNull, reason: text);
      }
      expect(WorkColor.write(const Color(0xff00000a)), '#00000A');
      expect(WorkColor.write(const Color(0x0000000a)), '#0000000A');
    });

    test('is the same after a way through its hue', () {
      for (int red = 0; red < 256; red += 15) {
        for (int green = 0; green < 256; green += 17) {
          for (int blue = 0; blue < 256; blue += 5) {
            final Color color = Color.fromARGB(0x80, red, green, blue);
            expect(HueColor.of(color).color.value, color.value);
          }
        }
      }
    });

    test('keeps its hue while it is black or grey', () {
      final HueColor sky = HueColor.of(const Color(0xff38bdf8));
      final HueColor black = sky.becomes(const Color(0xff000000));
      expect((black.hue, black.saturation), (sky.hue, sky.saturation));
      expect(sky.becomes(const Color(0xff808080)).hue, sky.hue);
    });

    FieldBench bench(
      List<Color?> heard,
      List<String?> problems, {
      bool alpha = false,
    }) {
      final FieldBench bench = FieldBench(
        () => ColorField(
          label: 'Glow',
          value: heard.last,
          alpha: alpha,
          words: const WorkColorWords(),
          onProblem: problems.add,
          onChanged: heard.add,
        ),
      );
      addTearDown(bench.dispose);
      bench.focus(true);
      return bench;
    }

    test('counts in its field once it has all of its digits', () {
      final List<Color?> heard = [const Color(0xffffaa00)];
      final List<String?> problems = [];
      final FieldBench field = bench(heard, problems)..type('#0f0');
      expect(heard, hasLength(1));
      expect(problems, isEmpty);
      field.focus(false);
      expect(heard.last!.value, 0xff00ff00);
      expect(field.field.value, '#00FF00');
    });

    test('with an alpha is a mistake where there is none', () {
      final List<Color?> heard = [null];
      final List<String?> problems = [];
      bench(heard, problems).type('#80FFAA00');
      expect(problems, ['Needs #RRGGBB']);
      expect(heard, [null]);
      bench(heard, problems, alpha: true).type('#80FFAA00');
      expect(heard.last!.value, 0x80ffaa00);
    });
  });

  group('a choice', () {
    late String value;
    FieldBench bench({bool iconsOnly = false}) {
      value = 'b';
      final FieldBench bench = FieldBench(
        () => WorkChoice<String>(
          id: 'side',
          label: 'Side',
          value: value,
          iconsOnly: iconsOnly,
          options: [
            const WorkOption('a', 'Left', icon: ArcaneIcon.arrowLeft),
            const WorkOption('b', 'Middle', icon: ArcaneIcon.minus),
            const WorkOption('c', 'Never', icon: ArcaneIcon.x, disabled: true),
            const WorkOption('d', 'Right', icon: ArcaneIcon.arrowRight),
          ],
          onChanged: (next) => value = next,
        ),
      );
      addTearDown(bench.dispose);
      return bench;
    }

    test('is a group of radio buttons with one stop for Tab', () {
      final FieldBench side = bench();
      expect(side.boxes(BoxRole.radioGroup).single.semantics.label, 'Side');
      final List<StyledBox> radios = side.boxes(BoxRole.radio).toList();
      expect(radios.map((one) => one.semantics.checked), [
        false, true, false, false, //
      ]);
      expect(radios.map((one) => one.tabIndex), [-1, 0, -1, -1]);
    });

    test('goes on with the arrow keys past what cannot be chosen', () {
      final FieldBench side = bench();
      bool press(int from, BoxKey key) =>
          side.boxes(BoxRole.radio).elementAt(from).onKey!(KeyPress(key));
      expect(press(1, BoxKey.arrowRight), isTrue);
      expect(value, 'd');
      expect(side.window.focused, ['side-3']);
      press(3, BoxKey.arrowDown);
      expect(value, 'a');
      expect(press(0, BoxKey.enter), isFalse);
    });

    test('names an icon and shows the name in a hint', () {
      final FieldBench side = bench(iconsOnly: true);
      expect(side.boxes(BoxRole.radio).map((one) => one.semantics.label), [
        'Left',
        'Middle',
        'Never',
        'Right',
      ]);
      expect(side.all.whereType<ArcaneTooltip>(), hasLength(4));
      expect(side.all.whereType<TextRun>(), isEmpty);
    });

    test('becomes a select where the words do not fit', () async {
      final FieldBench side = bench();
      Future<void> widen(double width) {
        side.window.widen('side', width);
        return Future<void>.delayed(Duration.zero);
      }

      side.window.widen('side-words', 200);
      await widen(200);
      expect(side.all.whereType<ArcaneSelect>(), isEmpty);
      await widen(161);
      expect(side.boxes(BoxRole.radio), hasLength(4));
      side.window.hovers = false;
      await widen(162);
      expect(side.boxes(BoxRole.radio), isEmpty);
      side.window.hovers = true;
      await widen(120);
      final ArcaneSelect select = side.find<ArcaneSelect>();
      expect(select.ariaLabel, 'Side');
      select.onChanged!('3');
      expect(value, 'd');
      await widen(200);
      expect(side.boxes(BoxRole.radio), hasLength(4));
    });
  });

  test('a choice says why one of its values is off', () {
    int value = 0;
    final FieldBench side = FieldBench(
      () => WorkChoice<int>(
        id: 'range',
        label: 'Range',
        value: value,
        options: const [
          WorkOption(0, 'Hour'),
          WorkOption(1, 'Month', disabledBecause: 'Nothing is that old'),
          WorkOption(2, 'Day'),
        ],
        onChanged: (next) => value = next,
      ),
    );
    addTearDown(side.dispose);
    expect(side.find<ArcaneTooltip>().text, 'Nothing is that old');
    StyledBox month() => side.boxes(BoxRole.radio).elementAt(1);
    expect((month().disabled, month().semantics.disabled), (false, true));
    expect(month().onTap, isNull);
    side.boxes(BoxRole.radio).first.onKey!(const KeyPress(BoxKey.arrowRight));
    expect(side.window.focused, ['range-1']);
    expect(value, 0);
    month().onKey!(const KeyPress(BoxKey.arrowRight));
    expect(value, 2);
  });

  group('suggestions', () {
    late List<WorkMatch<int>> matches;
    late String word;
    late List<int> chosen;
    KeyHandler? keys;
    BoxSemantics? said;
    bool takesFirst = true;

    setUp(() {
      word = 'di';
      chosen = [];
      takesFirst = true;
      matches = const [
        WorkMatch(1, 'Diamond', group: 'Items'),
        WorkMatch(2, 'Dirt', group: 'Blocks'),
        WorkMatch(3, 'Disc', group: 'Blocks'),
      ];
    });

    /// A field with the focus in which the reader has typed [word].
    FieldBench bench({BoxArea? Function()? at, bool types = true}) {
      final String typed = word;
      if (types) word = '';
      final FieldBench bench = FieldBench(
        () => WorkSuggest<int>(
          label: 'Items',
          matches: matches,
          word: word,
          takesFirst: takesFirst,
          at: at,
          onChosen: chosen.add,
          builder: (onKey, semantics) {
            keys = onKey;
            said = semantics;
            return const SizedBox.shrink();
          },
        ),
      );
      addTearDown(bench.dispose);
      (bench.all.first as StyledBox).onFocus!(true);
      if (types) {
        expect(bench.all, isNotEmpty);
        word = typed;
      }
      expect(bench.all, isNotEmpty);
      return bench;
    }

    bool press(BoxKey key) => keys!(KeyPress(key));
    Iterable<bool?> active(FieldBench bench) =>
        bench.boxes(BoxRole.option).map((one) => one.semantics.selected);

    test('let the Tab key pass until the reader types or asks', () {
      final FieldBench list = bench(types: false);
      expect(active(list), [false, false, false]);
      expect(said!.activeChild, isNull);
      expect(press(BoxKey.tab), isFalse);
      expect(press(BoxKey.enter), isFalse);
      word = 'dia';
      expect(active(list), [true, false, false]);
    });

    test('open with the focus and tell which row is the active one', () {
      final FieldBench list = bench();
      expect(active(list), [true, false, false]);
      expect(said!.role, BoxRole.combobox);
      expect(said!.expanded, isTrue);
      expect(said!.activeChild, list.boxes(BoxRole.option).first.id);
      expect(list.boxes(BoxRole.group).map((one) => one.semantics.label), [
        'Items',
        'Blocks',
      ]);
      expect(press(BoxKey.arrowUp), isTrue);
      expect(active(list), [false, false, true]);
      press(BoxKey.arrowDown);
      expect(active(list), [true, false, false]);
    });

    test('take a match with Enter or Tab and close until the word changes', () {
      final FieldBench list = bench();
      press(BoxKey.arrowDown);
      active(list);
      expect(press(BoxKey.tab), isTrue);
      expect(chosen, [2]);
      expect(active(list), isEmpty);
      expect(press(BoxKey.enter), isFalse);
      expect(press(BoxKey.arrowDown), isTrue, reason: 'Opens it again');
      expect(active(list), hasLength(3));
    });

    test('close with Escape and open with the next letter', () {
      final FieldBench list = bench();
      expect(press(BoxKey.escape), isTrue);
      expect(active(list), isEmpty);
      expect(press(BoxKey.escape), isFalse);
      word = 'dir';
      expect(active(list), hasLength(3));
    });

    test('leave Enter to the field where it may have words of its own', () {
      takesFirst = false;
      final FieldBench list = bench();
      expect(active(list), [false, false, false]);
      expect(said!.activeChild, isNull);
      expect(press(BoxKey.enter), isFalse);
      press(BoxKey.arrowDown);
      active(list);
      expect(press(BoxKey.enter), isTrue);
      expect(chosen, [1]);
    });

    test('at a caret leave the keys alone while it is out of sight', () {
      BoxArea? caret;
      final FieldBench list = bench(at: () => caret);
      expect(said!.role, isNull);
      expect(press(BoxKey.arrowDown), isFalse);
      caret = const BoxArea(0, 0, 1, 18);
      expect(press(BoxKey.arrowDown), isTrue);
      expect(active(list), [false, true, false]);
    });

    test('start at the first row again for other matches', () {
      final FieldBench list = bench();
      press(BoxKey.arrowDown);
      matches = matches.sublist(1);
      expect(active(list), [true, false]);
    });

    test('open on request, and say so when there is nothing', () {
      int asks = 0;
      final List<WorkMatch<int>> found = matches;
      matches = const [];
      final FieldBench list = FieldBench(
        () => WorkSuggest<int>(
          label: 'Items',
          matches: matches,
          word: word,
          onAsked: () => asks++,
          emptyLabel: 'Nothing fits here',
          onChosen: chosen.add,
          builder: (onKey, semantics) {
            keys = onKey;
            said = semantics;
            return const SizedBox.shrink();
          },
        ),
      );
      bool says() => list.all.whereType<TextRun>().any(
        (one) => one.text == 'Nothing fits here',
      );
      bool ask() => keys!(const KeyPress(BoxKey.space, control: true));
      (list.all.first as StyledBox).onFocus!(true);
      expect(says(), isFalse);
      expect(ask(), isTrue);
      expect((asks, says()), (1, true));
      expect(said!.expanded, isFalse);
      expect(press(BoxKey.enter), isFalse);
      expect(press(BoxKey.escape), isTrue);
      expect(says(), isFalse);
      ask();
      word = 'dis';
      expect(says(), isFalse, reason: 'The reader types on');
      ask();
      matches = found;
      expect(active(list), [true, false, false]);
    });

    test('stay open for what comes after a choice', () {
      matches = const [
        WorkMatch(1, 'folder/', keepsOpen: true),
        WorkMatch(2, 'file'),
      ];
      final FieldBench list = bench();
      press(BoxKey.enter);
      word = 'folder/';
      matches = const [WorkMatch(3, 'folder/one'), WorkMatch(4, 'folder/two')];
      expect(active(list), [true, false]);
      press(BoxKey.enter);
      word = 'folder/one';
      expect(active(list), isEmpty);
      expect(chosen, [1, 3]);
    });

    test('show no more than a reader can look through', () {
      matches = [for (int i = 0; i < 5000; i++) WorkMatch(i, 'Row $i')];
      expect(active(bench()), hasLength(WorkSuggest.most));
    });
  });

  test('a number names the end that was missed', () {
    for (final (String text, String? min, String? max) in [
      ('-1', '0', null),
      ('11', null, '10'),
    ]) {
      (String?, String?)? ends;
      FieldBench(
        () => WorkNumber(
          value: 1,
          min: 0,
          max: 10,
          words: (_, String? min, String? max) {
            ends = (min, max);
            return 'No';
          },
          onChanged: (_) {},
        ),
      ).type(text);
      expect(ends, (min, max));
    }
  });

  test('a number names its value whenever it has one', () {
    BoxRange? said(double? value, {double? min, double? max, String? unit}) =>
        FieldBench(
          () => WorkNumber(
            value: value,
            min: min,
            max: max,
            unit: unit,
            onChanged: (_) {},
          ),
        ).field.semantics.range;
    expect(said(3), const BoxRange(3, min: null, max: null));
    expect(said(3, min: 1), const BoxRange(3, min: 1, max: null));
    expect(said(3, max: 9), const BoxRange(3, min: null, max: 9));
    expect(
      said(3, min: 1, unit: 's'),
      const BoxRange(3, min: 1, max: null, text: '3 s'),
    );
    expect(said(null, min: 1), isNull);
  });

  test('a pasted text can fill more than one field', () {
    final List<String> pasted = [];
    double value = 1;
    final FieldBench x = FieldBench(
      () => WorkNumber(
        value: value,
        letter: 'X',
        label: 'Place X',
        onPaste: (text) {
          pasted.add(text);
          return text.contains(' ');
        },
        onChanged: (next) => value = next!,
      ),
    )..type('1x');
    expect(x.field.onPaste!('12 64 -8'), isTrue);
    expect(x.field.value, '1', reason: 'What was typed is gone');
    expect(x.field.onPaste!('12'), isFalse);
    expect(pasted, ['12 64 -8', '12']);
    expect(x.field.semantics.label, 'Place X');
  });

  test('a flat text has no frame until it is used', () {
    BoxStyle look({required bool flat}) =>
        FieldBench(() => WorkText(value: 'Hi', flat: flat, onChanged: (_) {}))
            .find<CaretField>()
            .styles
            .reduce((a, b) => a.under(b));
    expect(look(flat: false).border!.top!.color.value, isNot(0));
    expect(look(flat: true).border!.top!.color.value, 0);
    expect(look(flat: true).background, isNull);
  });

  test('a search tells which row the arrow keys have reached', () {
    final FieldBench search = FieldBench(
      () => WorkSearch(
        label: 'Search files',
        value: 'a',
        semantics: const BoxSemantics(
          role: BoxRole.combobox,
          expanded: true,
          controls: 'files',
          activeChild: 'files-2',
        ),
        onChanged: (_) {},
      ),
    );
    final BoxSemantics said = search.field.semantics;
    expect((said.label, said.role), ('Search files', BoxRole.combobox));
    expect((said.controls, said.activeChild), ('files', 'files-2'));
  });

  test('the words in every field can be read', () {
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
        final BoxStyle frame = FieldLook(c).frame();
        final BoxStyle option = FieldLook(c).option;
        final SegmentFace half = SegmentFace.resolve(
          c.theme,
          ToggleSwitch(value: true, label: '', onChanged: (_) {}),
        )!;
        expect(option.background!.value, half.fill(true));
        expect(option.color!.value, half.ink(true));
        for (final (String name, Color ink, Color ground, double least) in [
          ('words', c.ink, frame.background!, 4.5),
          ('placeholder and unit', c.muted, frame.background!, 4.5),
          ('edge', frame.border!.top!.color, c.editor, 3.0),
          ('chosen option', option.color!, option.background!, 4.5),
          ('chosen suggestion', c.ink, c.selected, 4.5),
          ('note in the chosen row', c.muted, c.selected, 4.5),
        ]) {
          expect(
            contrastRatio(ink.value, ground.value),
            greaterThanOrEqualTo(least),
            reason: '$name, dark: $dark',
          );
        }
      }
    }
  });
}
