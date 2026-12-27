import 'dart:math' as math;

import 'package:arcane_ui/arcane_ui.dart';
import 'package:test/test.dart';

const Color _red = Color(0xffff0000), _blue = Color(0xff0000ff);

String _apply(String before, CaretEdit edit) =>
    before.replaceRange(edit.start, edit.end, edit.inserted);

/// A field that only remembers what it was asked for.
class _Host implements CaretHost {
  @override
  CaretText value;
  final List<String> asked = [];
  _Host(String text) : value = CaretText.atEnd(text);

  @override
  BoxArea? areaAt(int offset) => BoxArea(offset * 10, 0, 1, 18);
  @override
  void edit(CaretText next) => value = next;
  @override
  void select(int anchor, int caret, {required bool focuses}) {
    value = CaretText(value.text, anchor: anchor, caret: caret);
    asked.add('select $anchor $caret $focuses');
  }

  @override
  void reveal(int offset, {required bool centers}) =>
      asked.add('reveal $offset $centers');
  @override
  void focus() => asked.add('focus');
}

void main() {
  group('a text with its caret', () {
    test('puts a suggestion over the word that was typed', () {
      const CaretText now = CaretText('say <go to all', caret: 7);
      expect(
        now.replace(4, now.caret, '<gold>'),
        const CaretText('say <gold> to all', caret: 10),
      );
    });

    test('puts words around the selection and keeps its direction', () {
      const CaretText back = CaretText('make me bold', anchor: 12, caret: 8);
      expect(back.selected, 'bold');
      final CaretText bold = back.wrap('<b>', '</b>');
      expect(bold.text, 'make me <b>bold</b>');
      expect(bold.selected, 'bold');
      expect(bold.anchor, greaterThan(bold.caret));
    });

    test('ends its lines like a field, whatever a file has', () {
      const CaretField file = CaretField(
        text: 'one\r\ntwo\rthree\n',
        multiline: true,
        marks: [CaretMark(4, 7, 'Not two', tone: _red)],
      );
      expect(file.shown, 'one\ntwo\nthree\n');
      expect(
        [
          for (final CaretPiece one in file.paint(file.shown!).pieces(1))
            one.text,
        ],
        ['two'],
      );
      expect(file.reasonAt(file.shown!, 7), 'Not two');
      expect(const CaretField(text: 'one\r\ntwo').shown, 'onetwo');
      expect(const CaretField().shown, isNull);
    });

    test('puts the caret between the words around nothing', () {
      expect(
        const CaretText('ab', caret: 1).wrap('(', ')'),
        const CaretText('a()b', caret: 2),
      );
    });

    test('counts its line from 0 and keeps places in the text', () {
      expect(const CaretText('a\nb\nc', caret: 4).line, 2);
      expect(
        const CaretText('ab', anchor: -3, caret: 9).clamped(),
        const CaretText('ab', anchor: 0, caret: 2),
      );
    });
  });

  group('the difference of two texts', () {
    test('is the letter at the caret among equal ones', () {
      expect(CaretEdit.between('aaaa', 'aaaaa', caret: 2).start, 1);
      expect(CaretEdit.between('aaaa', 'aaaaa', caret: 5).start, 4);
    });

    test('never cuts a letter of two units', () {
      // Both faces begin with the same unit.
      final CaretEdit edit = CaretEdit.between('a\u{1f600}b', 'a\u{1f601}b');
      expect(edit.inserted, '\u{1f601}');
      expect((edit.start, edit.end), (1, 3));
    });

    test('leads from any text to any other', () {
      final math.Random random = math.Random(7);
      String some() => [
        for (int i = random.nextInt(9); i > 0; i--)
          const ['a', 'b', '\n', '\u{1f600}', '\u{1f601}'][random.nextInt(5)],
      ].join();
      for (int i = 0; i < 4000; i++) {
        final String before = some(), after = some();
        for (final int? caret in [null, random.nextInt(after.length + 1)]) {
          final CaretEdit edit = CaretEdit.between(before, after, caret: caret);
          expect(_apply(before, edit), after, reason: '$before > $after');
        }
      }
    });

    test('moves the places behind it', () {
      final CaretEdit edit = CaretEdit.between('one two', 'one large two');
      expect(edit.moved(2), 2);
      expect(edit.moved(7), 13);
      expect(edit.growth, 6);
    });

    test('does not give a marked word the letters beside it', () {
      (int, int) moved(String after) =>
          CaretEdit.between('a bad b', after).movedPart(2, 5);
      expect(moved('a xbad b'), (3, 6));
      expect(moved('a badx b'), (2, 5));
      expect(moved('a baxd b'), (2, 6));
      expect(moved('a  b'), (2, 2));
      expect(moved('a good b'), (2, 6));
    });
  });

  group('the looks of a text', () {
    test('are cut where one of them ends, and the later one wins', () {
      final List<CaretPiece> pieces = CaretPiece.of('abcdef', const [
        CaretInk(0, 4, color: _red),
        CaretInk(2, 6, color: _blue, strong: true),
        CaretInk(3, 3, ground: _red),
      ]);
      expect(pieces.map((piece) => piece.text), ['ab', 'cd', 'ef']);
      expect(pieces.map((piece) => piece.ink!.color), [_red, _blue, _blue]);
      expect(pieces.map((piece) => piece.ink!.strong), [false, true, true]);
    });

    test('stay with their letters while the reader types ahead', () {
      final CaretPaint paint = CaretPaint(
        'new\nfirst bad',
        from: 'first bad',
        marks: const [CaretMark(6, 9, 'Wrong', tone: _red)],
      );
      expect(paint.lines, 2);
      expect(paint.pieces(0).single.ink, isNull);
      final CaretPiece bad = paint.pieces(1).last;
      expect(bad.text, 'bad');
      expect(bad.ink!.underline, _red);
      expect(bad.ink!.wavy, isTrue);
    });

    test('show a mark that lies between two letters', () {
      String marked(String text, int at) =>
          CaretPaint(text, marks: [CaretMark(at, at, 'Missing', tone: _red)])
              .pieces(0)
              .where((piece) => piece.ink != null)
              .map((piece) => piece.text)
              .join();
      expect(marked('ab\nc', 1), 'b');
      expect(marked('ab\nc', 2), 'b');
      expect(marked('', 0), '');
    });

    test('of a line are asked for only when the line is shown', () {
      final List<int> asked = [];
      final CaretPaint paint = CaretPaint(
        'a\nb\nc',
        lineInks: (line, text) {
          asked.add(line);
          return [CaretInk(0, text.length, color: _red)];
        },
      );
      expect(asked, isEmpty);
      expect(paint.pieces(1).single.ink!.color, _red);
      expect(asked, [1]);
    });

    test('find the line of every place', () {
      final CaretPaint paint = CaretPaint('ab\n\ncd');
      expect(
        [for (int i = 0; i <= 6; i++) paint.lineAt(i)],
        [
          0, 0, 0, 1, 2, 2, 2, //
        ],
      );
      expect([for (int i = 0; i < 3; i++) paint.lineText(i)], ['ab', '', 'cd']);
    });
  });

  test('a field says the reasons at its caret once each', () {
    const CaretField field = CaretField(
      text: 'one two',
      marks: [
        CaretMark(0, 3, 'First', tone: _red),
        CaretMark(2, 7, 'Second', tone: _red),
        CaretMark(3, 3, 'First', tone: _red),
      ],
    );
    expect(field.reasonAt('one two', 3), 'First\nSecond');
    expect(field.reasonAt('one two', 1), 'First');
    expect(field.reasonAt('x one two', 9), 'Second');
  });

  group('a control', () {
    test('goes to a line that is not on screen yet', () {
      final CaretControl control = CaretControl()..goTo(2, column: 3);
      expect(control.value, isNull);
      final _Host host = _Host('one\ntwo\nthree');
      final VoidCallback leave = control.attach(host);
      expect(host.value.caret, 6);
      expect(host.asked, ['select 6 6 true', 'reveal 6 true']);
      expect(control.area!.left, 60);
      leave();
      expect(control.value, isNull);
    });

    test('stays in the text for a line or a column that is not there', () {
      final CaretControl control = CaretControl();
      final _Host host = _Host('one\ntwo');
      control
        ..attach(host)
        ..goTo(1, column: 99);
      expect(host.value.caret, 3);
      control.goTo(99);
      expect(host.value.caret, 4);
      control.edit(const CaretText('abc', caret: 40));
      expect(host.value, const CaretText('abc', caret: 3));
    });
  });
}
