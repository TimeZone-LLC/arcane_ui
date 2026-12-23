import 'package:arcane_ui/arcane_ui.dart';
import 'package:arcane_ui/pagination_face.dart';
import 'package:arcane_ui/printed_arrows.dart';
import 'package:test/test.dart';

import 'nested.dart';

void main() {
  test('arrows along the line turn with the page', () {
    for (final ArcaneGlyph glyph in <ArcaneGlyph>[
      ArcaneIcon.arrowLeft(),
      ArcaneIcon.arrowRight(),
      ArcaneIcon.chevronLeft(),
      ArcaneIcon.chevronRight(),
      ArcaneIcon.chevronsLeft(),
      ArcaneIcon.chevronsRight(),
      ArcaneIcon.cornerDownRight(),
    ]) {
      expect(glyph.directional, isTrue, reason: glyph.name);
      expect(glyph.turns(ArcaneTheme.arcane), isTrue, reason: glyph.name);
    }
    for (final ArcaneGlyph glyph in <ArcaneGlyph>[
      ArcaneIcon.arrowUp(),
      ArcaneIcon.arrowUpRight(),
      ArcaneIcon.chevronDown(),
      ArcaneIcon.check(),
    ]) {
      expect(glyph.directional, isFalse, reason: glyph.name);
    }
  });

  test('text layout already turns the angle marks of Ascii', () {
    for (final ArcaneGlyph glyph in <ArcaneGlyph>[
      ArcaneIcon.chevronLeft(),
      ArcaneIcon.chevronRight(),
      ArcaneIcon.chevronsLeft(),
      ArcaneIcon.chevronsRight(),
    ]) {
      expect(glyph.turns(ArcaneTheme.ascii), isFalse, reason: glyph.name);
    }
    expect(ArcaneIcon.arrowRight().turns(ArcaneTheme.ascii), isTrue);
  });

  test('a printed arrow opens or ends a label', () {
    expect(printedArrows('← Previous'), (
      lead: '←',
      text: ' Previous',
      tail: '',
    ));
    expect(printedArrows('Next →'), (lead: '', text: 'Next ', tail: '→'));
    expect(printedArrows('←'), (lead: '←', text: '', tail: ''));
    expect(printedArrows('→'), (lead: '', text: '', tail: '→'));
    expect(printedArrows('A → B'), (lead: '', text: 'A → B', tail: ''));
    expect(turnArrows('← Previous'), '→ Previous');
    expect(turnArrows('Next →'), 'Next ←');
    // Written for a page that reads from right to left.
    expect(turnArrows('→ السابق'), '→ السابق');
    expect(turnArrows('12'), '12');
  });

  test('the arrow between crumbs is the only separator without a turn', () {
    for (final ArcaneTheme theme in ArcaneTheme.presets) {
      for (final BreadcrumbSeparator separator in BreadcrumbSeparator.values) {
        final BreadcrumbFace face = BreadcrumbFace(
          theme,
          BreadcrumbTrail(
            ArcaneBreadcrumbs(
              items: const <BreadcrumbItem>[BreadcrumbItem(label: 'Home')],
              separator: separator,
            ),
          ),
        );
        expect(
          face.turns,
          face.iconDivider || face.divider == '→',
          reason: '${theme.name} ${separator.name}',
        );
      }
    }
  });

  test('counters and ranges run in the direction of their own words', () {
    final Iterable<Widget> parts = <Widget>[
      const ArcaneSlider.range(minValue: 1815, maxValue: 1883, max: 1900),
      const ArcaneSlider(value: 20, max: 60, showValue: false),
    ];
    for (final ArcaneTheme theme in <ArcaneTheme>[
      ...ArcaneTheme.presets,
      ArcaneTheme.arcane.preferences(highContrast: true),
    ]) {
      for (final Widget part in parts) {
        final Iterable<Text> numbers = built(part, theme)
            .whereType<Text>()
            .where((Text text) => RegExp(r'^\d').hasMatch(text.data));
        expect(numbers, isNotEmpty, reason: '${theme.name} $part');
        for (final Text number in numbers) {
          expect(
            number.ownDirection,
            isTrue,
            reason: '${theme.name} ${number.data}',
          );
        }
      }
    }
  });

  test('a time keeps its order in a line that runs the other way', () {
    for (final ArcaneTheme theme in <ArcaneTheme>[
      ...ArcaneTheme.presets,
      ArcaneTheme.arcane.preferences(highContrast: true),
    ]) {
      final BuildContext context = themed(theme);
      final StateBinding picker = StateBinding(
        const ArcaneTimePicker(value: TimeOfDay(hour: 20, minute: 30)),
        context,
        (void Function() update) => update(),
      );
      addTearDown(picker.dispose);
      final ChoiceTrigger trigger = nested(
        picker.build(),
        context,
      ).whereType<ChoiceTrigger>().single;
      expect(trigger.ownDirection, isTrue, reason: theme.name);
    }
  });

  test('page steps of every theme have an arrow that turns', () {
    for (final ArcaneTheme theme in ArcaneTheme.presets) {
      final PaginationFace face = PaginationFace.resolve(theme)!;
      final ArcaneGlyph? drawn = face.glyph('←');
      expect(
        drawn?.turns(theme) ?? turnArrows('←') == '→',
        isTrue,
        reason: theme.name,
      );
    }
  });
}
