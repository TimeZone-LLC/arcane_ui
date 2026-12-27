import 'package:arcane_ui/arcane_ui.dart';
import 'package:arcane_ui/workbench.dart';
import 'package:test/test.dart';

import 'nested.dart';

const Map<String, WorkAccent> _accents = <String, WorkAccent>{
  'blue': WorkAccent.blue,
  'sky': WorkAccent.sky,
  'purple': WorkAccent.purple,
  'pink': WorkAccent.pink,
};

/// The bare texts in styled boxes, outermost first.
List<String> _words(Widget root) => switch (root) {
  TextRun(:final String text) => [text],
  StyledBox(:final List<Widget> children) => children.expand(_words).toList(),
  _ => const [],
};

void main() {
  for (final MapEntry(key: String name, value: WorkAccent accent)
      in _accents.entries) {
    group('the $name accent', () {
      final ArcaneTheme theme = workbenchTheme(name, accent);

      test('makes a valid theme with rows of 28 pixels', () {
        // A mouse needs less room than the 44 pixels of a finger. The rows and
        // the themed controls grow on a touch screen.
        expect(
          validateThemes([theme]).where(
            (issue) => !issue.endsWith('Check text, spacing and control size'),
          ),
          isEmpty,
        );
        expect(theme.targetSize, 28);
        expect(theme.controls.buttonStyle, ButtonStyleId.studio);
      });

      for (final bool dark in const [false, true]) {
        final WorkColors c = WorkColors(theme.preferences(dark: dark));
        // A button that is held down, or whose menu is open.
        final Color held = Color(c.theme.colors.roles!.accentHover);
        test('can be read ${dark ? 'on dark' : 'on light'} grounds', () {
          final Map<String, (Color, Color, double)> pairs = {
            'main action': (c.onAccent, c.accent, 4.5),
            'main action under the pointer': (c.onAccent, c.accentHover, 4.5),
            'link on the work': (c.link, c.editor, 4.5),
            'link on a bar': (c.link, c.panel, 4.5),
            'chosen row': (c.ink, c.selected, 4.5),
            'note in a chosen row': (c.muted, c.selected, 4.5),
            'row under the pointer': (c.muted, c.hover, 4.5),
            'focus on the work': (c.ring, c.editor, 3),
            'focus on a bar': (c.ring, c.panel, 3),
            for (int depth = 0; depth < 4; depth++)
              for (final bool odd in const [false, true])
                'setting $depth $odd': (c.muted, c.row(depth, odd: odd), 4.5),
            for (final WorkTone tone in WorkTone.values) ...{
              'mark of ${tone.name}': (c.inkOf(tone), c.panel, 4.5),
              'words on ${tone.name}': (c.ink, c.groundOf(tone), 4.5),
              'mark on ${tone.name}': (c.inkOf(tone), c.groundOf(tone), 3),
              '${tone.name} on hover': (c.inkOf(tone), c.hover, 4.5),
              '${tone.name} on a tool that is on': (
                c.inkOf(tone),
                c.toggle,
                4.5,
              ),
              '${tone.name} on a chosen row': (c.inkOf(tone), c.selected, 4.5),
              '${tone.name} on a held button': (c.inkOf(tone), held, 4.5),
            },
          };
          for (final MapEntry(:String key, :(Color, Color, double) value)
              in pairs.entries) {
            expect(
              contrastRatio(value.$1.value, value.$2.value),
              greaterThanOrEqualTo(value.$3),
              reason: key,
            );
          }
        });
      }
    });
  }

  test('a theme always has the same colors object', () {
    final ArcaneTheme theme = workbenchTheme(
      'One',
      WorkAccent.sky,
    ).preferences(dark: true);
    expect(WorkColors(theme), same(WorkColors(theme)));
  });

  test('settings inside others have deeper grounds without the accent', () {
    for (final bool dark in const [false, true]) {
      WorkColors colors(WorkAccent accent) =>
          WorkColors(workbenchTheme('One', accent).preferences(dark: dark));
      final WorkColors c = colors(WorkAccent.pink);
      List<int> grounds(WorkColors c) => [
        for (int depth = 0; depth < 4; depth++)
          for (final bool odd in const [false, true])
            c.row(depth, odd: odd).value,
      ];
      expect(grounds(c).toSet(), hasLength(8));
      expect(grounds(colors(WorkAccent.blue)), grounds(c));
      expect(c.row(9, odd: true), same(c.row(3, odd: true)));
    }
  });

  test('a part of the screen is built again only for other inputs', () {
    int builds = 0;
    WorkMemo part(Object inputs) =>
        WorkMemo(inputs: inputs, builder: () => Text('${++builds}'));
    final StateBinding binding = StateBinding(
      part((1, 'a')),
      themed(ArcaneTheme.studio),
      (change) => change(),
    );
    addTearDown(binding.dispose);
    final Widget first = binding.build();
    binding.update(part((1, 'a')));
    expect(binding.build(), same(first));
    binding.update(part((2, 'a')));
    expect(binding.build(), isNot(same(first)));
    expect(builds, 2);
  });

  test(
    'the most urgent notice comes first and equal ones keep their order',
    () {
      WorkNotice notice(String id, WorkTone tone) =>
          WorkNotice(id: id, tone: tone, text: id);
      expect(
        WorkNotice.ranked([
          notice('news', WorkTone.accent),
          notice('draft', WorkTone.warning),
          notice('lost', WorkTone.problem),
          notice('older', WorkTone.warning),
        ]).map((notice) => notice.id),
        ['lost', 'draft', 'older', 'news'],
      );
    },
  );

  test('a short wait shows nothing', () async {
    final StateBinding binding = StateBinding(
      const WorkLoading('Reading', after: Duration(milliseconds: 20)),
      themed(ArcaneTheme.studio),
      (change) => change(),
    );
    addTearDown(binding.dispose);
    expect(_words(binding.build()), isEmpty);
    await Future<void>.delayed(const Duration(milliseconds: 60));
    expect(_words(binding.build()), ['Reading']);
  });

  test('only what failed is an alert', () {
    final BuildContext context = themed(ArcaneTheme.studio);
    StyledBox box(WorkEmpty state) => state.build(context) as StyledBox;
    expect(box(const WorkEmpty(title: 'No files')).semantics.role, isNull);
    expect(
      box(const WorkEmpty.failed(title: 'Not read')).semantics.role,
      BoxRole.alert,
    );
  });
}
