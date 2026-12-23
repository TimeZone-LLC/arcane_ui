import 'package:arcane_ui/arcane_ui.dart';
import 'package:arcane_ui/calendar_face.dart';
import 'package:arcane_ui/display_face.dart';
import 'package:test/test.dart';

import 'nested.dart';

ArcaneTheme _preset(ButtonStyleId style) => ArcaneTheme.presets.firstWhere(
  (ArcaneTheme theme) => theme.controls.buttonStyle == style,
);

final ArcaneTheme _shadcn = _preset(ButtonStyleId.shadcn);
final ArcaneTheme _other = _preset(ButtonStyleId.minimalism);

BuildContext _host(ArcaneTheme theme) => BuildContext(
  (Type type) =>
      type == Theme ? Theme(data: theme, child: const SizedBox.shrink()) : null,
  services: PlatformServices(),
  confirm: (_, _) async => false,
  notify: (_) {},
);

StateBinding _mount(StatefulWidget widget, ArcaneTheme theme) {
  final StateBinding binding = StateBinding(
    widget,
    _host(theme),
    (void Function() update) => update(),
  );
  addTearDown(binding.dispose);
  return binding;
}

void main() {
  test('copy inside a component is 14 pixels on a 20 pixel line', () {
    final Text plain = compactCopy(const Text('Walden'), _shadcn) as Text;
    final TextStyle style = plain.resolve(_shadcn);
    expect(style.fontSize, 14);
    expect(style.fontSize! * style.height!, closeTo(20, .01));
    const Text large = Text('Walden', size: FontSize.xl);
    const Text heading = Text('Walden', heading: true);
    expect(compactCopy(large, _shadcn), same(large));
    expect(compactCopy(heading, _shadcn), same(heading));
    const Text elsewhere = Text('Walden');
    expect(compactCopy(elsewhere, _other), same(elsewhere));
  });

  test('a mixed line takes the size of the copy around it', () {
    const RichText line = RichText(
      children: <Widget>[
        TextSpan('Run '),
        TextSpan('arcane', role: TextRole.code),
        TextSpan(' now', weight: FontWeight.bold),
      ],
    );
    final List<Text> runs = (compactCopy(line, _shadcn) as RichText).children
        .cast<Text>();
    expect(runs.first.resolve(_shadcn).fontSize, 14);
    expect(runs[1].resolve(_shadcn).fontSize, closeTo(12.25, .01));
    expect(runs.last.weight, FontWeight.bold);
  });

  test('inline code sits on a chip and a listing does not', () {
    const TextSpan code = TextSpan('arcane run', role: TextRole.code);
    final TextSpan chip = codeChip(code, _shadcn)!;
    expect(chip.data, 'arcane run');
    expect(chip.role, TextRole.code);
    expect(chip.decorated, isTrue);
    expect(chip.resolve(_shadcn).fontSize, 14);
    expect(
      chip.resolve(_shadcn).backgroundColor?.value,
      _shadcn.colors.roles!.muted,
    );
    expect(codeChip(code, _other), isNull);
    expect(codeChip(const TextSpan('plain'), _shadcn), isNull);
    expect(
      codeChip(
        const Text('a\nb', role: TextRole.code, whiteSpace: WhiteSpace.preWrap),
        _shadcn,
      ),
      isNull,
    );
  });

  test('a code block has the surface of the preset', () {
    Widget listing(ArcaneTheme theme) {
      final Collection blocks =
          const Markdown('```\nwalden\n```').build(_host(theme)) as Collection;
      return (blocks.children.single as StatelessWidget).build(_host(theme));
    }

    final Container panel = listing(_shadcn) as Container;
    expect(
      panel.decoration!.color!.value,
      _shadcn.colors.roles!.codeBackground,
    );
    expect((panel.child! as Text).resolve(_shadcn).fontSize, 14);
    expect(listing(_other), isA<Card>());
  });

  test('headings stop at semibold and close up their letters', () {
    const Text title = Text('Shelf', heading: true, size: FontSize.xl4);
    final TextStyle style = title.resolve(_shadcn);
    expect(style.fontWeight, FontWeight.w600);
    expect(style.letterSpacing, isNegative);
    expect(title.resolve(ArcaneTheme.win95).fontWeight, FontWeight.bold);
  });

  test('sheets leave part of the page in view', () {
    Panel sheet(ArcaneTheme theme, ArcaneDialog dialog) =>
        dialog.build(_host(theme)) as Panel;
    const ArcaneSheet bottom = ArcaneSheet.bottom(
      isOpen: true,
      child: Text('Shelf'),
    );
    const ArcaneSheet end = ArcaneSheet.end(isOpen: true, child: Text('Shelf'));
    const ArcaneDrawer drawer = ArcaneDrawer.left(
      isOpen: true,
      child: Text('Shelf'),
    );
    expect(sheet(_shadcn, bottom).maxWidth, 512);
    expect(sheet(_other, bottom).maxWidth, double.infinity);
    expect(sheet(_shadcn, end).width!.resolve(390), 312);
    expect(sheet(_shadcn, drawer).width!.resolve(390), 312);
    expect(sheet(_shadcn, drawer).width!.resolve(1440), 400);
    expect(sheet(_other, drawer).width!.resolve(390), 390);
  });

  test('a width the app asks for is kept', () {
    Panel panel(ArcaneDialog dialog) => dialog.build(_host(_shadcn)) as Panel;
    expect(
      panel(
        const ArcaneDrawer.left(
          isOpen: true,
          width: '100%',
          child: Text('Shelf'),
        ),
      ).width!.resolve(390),
      390,
    );
    expect(
      panel(
        const ArcaneSheet.bottom(
          isOpen: true,
          maxWidth: 900,
          child: Text('Shelf'),
        ),
      ).maxWidth,
      900,
    );
    expect(
      panel(
        const ArcaneSheet.bottom(
          isOpen: true,
          size: SheetSize.full,
          child: Text('Shelf'),
        ),
      ).maxWidth,
      double.infinity,
    );
  });

  test('clearing a draft is an action of the footer', () {
    Iterable<String?> actions(ArcaneTheme theme) =>
        (_mount(
                  DialogDate(
                    title: 'Return by',
                    value: DateTime(2026, 4, 24),
                    onConfirm: (_) {},
                  ),
                  theme,
                ).build()
                as ArcaneDialog)
            .actions!
            .cast<Button>()
            .map((Button action) => action.label);
    expect(actions(_shadcn).first, 'Clear');
    expect(actions(_other), isNot(contains('Clear')));
  });

  test('a dashed value is underlined with dashes', () {
    final StateBinding text = _mount(
      MutableText(
        'Walden',
        variant: MutableTextStyle.dashed,
        onChanged: (_) {},
      ),
      _shadcn,
    );
    final Text label = nested(text.build(), _host(_shadcn))
        .expand(
          (Widget part) => part is OnGesture
              ? nested(part.child, _host(_shadcn))
              : <Widget>[part],
        )
        .whereType<Text>()
        .first;
    final TextStyle style = label.resolve(_shadcn);
    expect(style.decoration, TextDecoration.underline);
    expect(style.decorationStyle, TextDecorationStyle.dashed);
  });

  test('one day of a month answers the Tab key', () {
    List<int> stops({int? chosen, int today = 2, int firstOpen = 1}) {
      final Widget month = CalendarFace.resolve(_shadcn)!.build(
        month: DateTime.utc(2026, 4),
        today: DateTime.utc(2026, 4, today),
        range: null,
        firstDay: DateTime.sunday,
        offset: 3,
        weekNumbers: false,
        showToday: false,
        previous: null,
        next: null,
        goToday: null,
        hint: null,
        day: (int day) => Button(
          label: '$day',
          pressed: day == chosen,
          disabled: day < firstOpen,
          onPressed: () {},
        ),
      );
      return <int>[
        for (final CalendarButton day in nested(
          month,
          _host(_shadcn),
        ).whereType<CalendarButton>())
          if (day.tabStop) day.date!.day,
      ];
    }

    expect(stops(chosen: 24), <int>[24]);
    expect(stops(), <int>[2]);
    expect(stops(firstOpen: 9), <int>[9]);
  });
}
