import 'package:arcane_ui/arcane_ui.dart';
import 'package:arcane_ui/workbench.dart';
import 'package:test/test.dart';

import 'field_bench.dart';

void main() {
  group('settings in columns', () {
    /// The names in each column of [bench].
    List<List<String>> columns(FieldBench bench) => <List<String>>[
      for (final StyledBox box in bench.all.whereType<StyledBox>())
        if (box.children.any((Widget each) => each is Text))
          <String>[
            for (final Text each in box.children.whereType<Text>()) each.data,
          ],
    ];
    FieldBench bench(
      List<String> Function() names, {
      List<int> Function()? heights,
    }) {
      final FieldBench made = FieldBench(
        () => WorkColumns(
          heights: heights?.call(),
          children: <Widget>[
            for (final String each in names())
              Text(each, key: ValueKey<String>(each)),
          ],
        ),
      );
      addTearDown(made.dispose);
      return made;
    }

    test('a single one takes the whole width', () {
      expect(columns(bench(() => <String>['a'])), <List<String>>[
        <String>['a'],
      ]);
    });

    test('the first column takes the odd one', () {
      expect(columns(bench(() => <String>['a', 'b', 'c'])), <List<String>>[
        <String>['a', 'b'],
        <String>['c'],
      ]);
    });

    test('both are about equally tall', () {
      final FieldBench all = bench(
        () => <String>['a', 'b', 'c', 'd'],
        heights: () => <int>[6, 1, 2, 2],
      );
      expect(columns(all), <List<String>>[
        <String>['a'],
        <String>['b', 'c', 'd'],
      ]);
    });

    test('a group stays in its column while others come and go', () {
      List<String> names = <String>['a', 'b', 'c', 'd'];
      final FieldBench all = bench(() => names);
      expect(columns(all).last, <String>['c', 'd']);
      names = <String>['a', 'b', 'c', 'd', 'e', 'f'];
      expect(columns(all).last, <String>['c', 'd', 'e', 'f']);
      names = <String>['b', 'c', 'e'];
      expect(columns(all).last, <String>['c', 'e']);
    });

    test('many new groups at once divide the columns again', () {
      List<String> names = <String>['a', 'z'];
      final FieldBench all = bench(() => names);
      expect(columns(all).last, <String>['z']);
      names = <String>['a', 'b', 'c', 'd', 'e', 'z'];
      expect(columns(all).last, <String>['d', 'e', 'z']);
    });
  });

  group('tabs that fill their line', () {
    bool grows(FieldBench bench) => bench
        .boxes(BoxRole.tab)
        .every(
          (StyledBox tab) => tab.styles.any((BoxStyle each) => each.grow == 1),
        );
    FieldBench bench({required bool fills}) {
      final FieldBench made = FieldBench(
        () => WorkTabs<int>(
          id: 'lists',
          label: 'Lists',
          fills: fills,
          selected: 0,
          onSelected: (int _) {},
          tabs: const <WorkTab<int>>[
            WorkTab<int>(0, 'Files'),
            WorkTab<int>(1, 'Server'),
          ],
        ),
      );
      addTearDown(made.dispose);
      return made;
    }

    test('share its width', () => expect(grows(bench(fills: true)), isTrue));
    test(
      'keep their own width without it',
      () => expect(grows(bench(fills: false)), isFalse),
    );
  });
}
