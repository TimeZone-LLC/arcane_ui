import 'package:arcane_ui/arcane_ui.dart';
import 'package:test/test.dart';

void main() {
  final context = BuildContext(
    (_) => null,
    services: PlatformServices(),
    confirm: (_, _) async => false,
    notify: (_) {},
  );
  test('ragged tables retain extra data and fill absent cells', () {
    const table = StaticTable(
      headers: ['A'],
      rows: [
        [Text('first')],
        [Text('second'), Text('extra')],
      ],
    );
    expect(table.columnCount, 2);
    expect(table.header(1), 'Column 2');
    expect(table.cell(0, 1), isA<SizedBox>());
    expect((table.cell(1, 1) as Text).data, 'extra');
    expect(table.alignment(1), TextAlign.start);
  });
  test('markdown alignment and escaped pipes survive CRLF', () {
    const source =
        '| Text | Count | Owner |\r\n| :-- | --: | :-: |\r\n| x\\|y | 2 | Jo |';
    final table = const ArcaneTableMd(source).build(context) as StaticTable;
    expect(table.headers, ['Text', 'Count', 'Owner']);
    expect(table.alignments, [
      TextAlign.start,
      TextAlign.end,
      TextAlign.center,
    ]);
    expect((table.cell(0, 0) as Text).data, 'x|y');
    expect(const ArcaneTableMd('a|b\n--|oops').build(context), isA<Card>());
  });
  test('a paragraph after a list and an unclosed code block retain order', () {
    final ticks = String.fromCharCodes([96, 96, 96]);
    final blocks = Markdown(
      '- one\nparagraph\n$ticks\n  value\n  other',
    ).build(context) as Collection;
    expect(blocks.children.first, isA<Column>());
    expect((blocks.children[1] as Text).data, 'paragraph');
    final Container listing =
        (blocks.children.last as StatelessWidget).build(context) as Container;
    expect((listing.child! as Text).data, '  value\n  other');
  });
  test('markdown sets code, links and emphasis apart from plain words', () {
    List<Widget> runs(String source) =>
        ((Markdown(
                  source,
                  onNavigate: (_) {},
                ).build(context) as Collection).children.single
                as RichText)
            .children;
    String words(List<Widget> runs) =>
        runs.whereType<Text>().map((run) => run.data).join();
    final mixed = runs(
      'Use `a * b`, **bold _and_ thin** or ~~old~~ [docs](#x).',
    );
    expect(words(mixed), 'Use a * b, bold and thin or old .');
    final spans = mixed.whereType<TextSpan>().toList();
    TextSpan span(String text) =>
        spans.singleWhere((run) => run.data.trim() == text);
    expect(span('a * b').role, TextRole.code);
    expect(span('a * b').family, FontFamily.mono);
    expect(span('bold').weight, FontWeight.bold);
    expect(span('and').weight, FontWeight.bold);
    expect(span('and').fontStyle, FontStyle.italic);
    expect(span('old').decoration, TextDecoration.lineThrough);
    final link = mixed.whereType<ArcaneItem>().single;
    expect(link.href, '#x');
    expect((link.child as Text).data, 'docs');
    expect(
      words(runs(r'\*kept\* and snake_case_name `x`')),
      contains('*kept*'),
    );
    expect(
      (Markdown(
        'snake_case_name * 2',
      ).build(context) as Collection).children.single,
      isA<Text>().having((text) => text.data, 'data', 'snake_case_name * 2'),
    );
  });
  test('markdown keeps the numbers of an ordered list', () {
    final blocks = const Markdown(
      '3. Pack\n4. Ship\n\n## The `end`',
    ).build(context) as Collection;
    final rows = (blocks.children.first as Column).children.cast<Row>();
    expect(rows.map((row) => (row.children.first as Text).data), ['3.', '4.']);
    expect((rows.last.children.last as Expanded).child, isA<Text>());
    expect((blocks.children.last as Text).data, 'The end');
    expect((blocks.children.last as Text).heading, isTrue);
  });
}
