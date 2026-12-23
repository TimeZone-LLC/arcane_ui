import 'package:arcane_ui/arcane_ui.dart';
import 'package:test/test.dart';

import 'nested.dart';

void main() {
  final context = BuildContext(
    (_) => null,
    services: PlatformServices(),
    confirm: (_, _) async => false,
    notify: (_) {},
  );
  test('indexed code proposes immutable lists after the original event', () {
    final events = <Object>[];
    late List<String> accepted;
    final binding = StateBinding(
      ArcaneOtpInput.indexed(
        length: 4,
        digits: const ['0', '', '4'],
        onInput: (index, text) => events.add((index, text)),
        onDigitsChanged: (values) {
          accepted = values;
          events.add(values);
        },
      ),
      context,
      (change) => change(),
    );
    addTearDown(binding.dispose);
    final slots = binding.build() as OtpSlots;
    slots.edit(1, '32');
    expect(events, [
      (1, '32'),
      ['0', '3', '2', ''],
    ]);
    expect(() => accepted[0] = '5', throwsUnsupportedError);
    binding.update(
      ArcaneOtpInput.indexed(
        length: 4,
        digits: accepted,
        onDigitsChanged: events.add,
      ),
    );
    final updated = binding.build() as OtpSlots;
    expect(updated.values, accepted);
    updated.edit(3, '9');
    expect(events.last, ['0', '3', '2', '9']);
    expect(accepted, ['0', '3', '2', '']);
  });

  test('indexed code preserves gaps and dispatches each paste only once', () {
    final events = <(int, String)>[];
    ArcaneOtpInput code(List<String> digits, {bool disabled = false}) =>
        ArcaneOtpInput.indexed(
          length: 5,
          digits: digits,
          disabled: disabled,
          onInput: (index, text) => events.add((index, text)),
        );
    final source = ['0', '', '4', '', '9'];
    final binding = StateBinding(code(source), context, (change) => change());
    OtpSlots view() => binding.build() as OtpSlots;
    final old = view();
    expect(old.values, source);
    expect(old.edit(1, '1-2'), (value: '1', focus: 3));
    expect(view().values, ['0', '1', '2', '', '']);
    expect(old.edit(2, '09 8765'), (value: '8', focus: 4));
    expect(view().values, ['0', '9', '8', '7', '6']);
    expect(view().edit(2, ''), (value: '', focus: null));
    expect(view().values, ['0', '9', '', '7', '6']);
    expect(source, ['0', '', '4', '', '9']);
    binding.update(code(['9', '', '2']));
    expect(old.edit(0, '2'), isNull);
    expect(view().values, ['9', '', '2', '', '']);
    expect(view().edit(-1, '1'), isNull);
    expect(view().edit(5, '1'), isNull);
    binding.update(code([], disabled: true));
    expect(view().edit(2, '45'), isNull);
    binding.update(const ArcaneOtpInput.indexed(digits: ['8']));
    expect(view().edit(0, '2'), isNull);
    binding.update(const ArcaneOtpInput.fourDigit(value: '0123'));
    expect((binding.build() as OtpField).value, '0123');
    binding.update(code(['2']));
    final closed = view();
    binding.dispose();
    expect(closed.edit(0, '2'), isNull);
    expect(events, [(1, '12'), (2, '098765'), (2, '')]);
  });

  test(
    'codes normalize pasted digits and report distinct completions only',
    () {
      final changes = <String>[], completions = <String>[];
      ArcaneOtpInput code({String? value, bool disabled = false}) =>
          ArcaneOtpInput.fourDigit(
            value: value,
            disabled: disabled,
            separator: '-',
            onChanged: changes.add,
            onComplete: completions.add,
          );
      final binding = StateBinding(code(), context, (change) => change());
      addTearDown(binding.dispose);
      OtpField field() => binding.build() as OtpField;
      expect(field().placeholder, '••-••');
      for (final input in ['0', '01-23 45', '0123', '012', '0124']) {
        field().onChanged!(input);
      }
      expect(changes, ['0', '0123', '012', '0124']);
      expect(completions, ['0123', '0124']);
      binding.update(code(value: '7 6', disabled: true));
      field().onChanged!('1234');
      expect(field().value, '76');
      expect(completions, hasLength(2));
      binding.update(code(value: ''));
      expect(field().value, isEmpty);
    },
  );

  test('a panel per digit keeps the gap left by a deleted digit', () {
    final BuildContext comic = BuildContext(
      (Type type) => type == Theme
          ? Theme(data: ArcaneTheme.neuComic, child: const SizedBox.shrink())
          : null,
      services: PlatformServices(),
      confirm: (_, _) async => false,
      notify: (_) {},
    );
    final List<String> changes = <String>[];
    final StateBinding binding = StateBinding(
      ArcaneOtpInput.fourDigit(value: '1234', onChanged: changes.add),
      comic,
      (void Function() change) => change(),
    );
    addTearDown(binding.dispose);
    OtpSlots view() => binding.build() as OtpSlots;
    expect(view().values, <String>['1', '2', '3', '4']);
    view().edit(1, '');
    expect(view().values, <String>['1', '', '3', '4']);
    expect(changes, <String>['134']);
    binding.update(
      ArcaneOtpInput.fourDigit(value: '134', onChanged: changes.add),
    );
    expect(view().values, <String>['1', '', '3', '4']);
  });

  test(
    'popup buttons own activation, preserve labels and disable empty actions',
    () {
      final trigger = IconButton.primary(
        icon: ArcaneIcon.plus(),
        tooltip: 'More',
      );
      final menu = PopupMenu(
        child: trigger,
        items: [MenuItemAction(label: 'Create', onSelect: () {})],
      ).build(context) as ArcaneDropdownMenu;
      var opened = 0;
      final button = menu.triggerButton(() => opened++);
      expect(button.semanticLabel, 'More');
      expect(button.variant, ButtonVariant.primary);
      expect(button.child, isNull);
      button.onPressed!();
      expect(opened, 1);
      final remove = const DeleteMenuButton().build(context) as IconButtonMenu;
      expect((remove.build(context) as ArcaneDropdownMenu).enabled, isFalse);
    },
  );

  test('each underlined style draws its own line', () {
    TextStyle resolved(MutableTextStyle variant) {
      final StateBinding binding = StateBinding(
        MutableText('Title', variant: variant),
        context,
        (void Function() change) => change(),
      );
      addTearDown(binding.dispose);
      return (binding.build() as Text).resolve(ArcaneTheme.ascii);
    }

    final TextStyle underline = resolved(MutableTextStyle.underline);
    final TextStyle dashed = resolved(MutableTextStyle.dashed);
    expect(underline.decoration, TextDecoration.underline);
    expect(underline.decorationStyle, isNull);
    expect(dashed.decoration, TextDecoration.underline);
    expect(dashed.decorationStyle, TextDecorationStyle.dashed);
    expect(dashed.height, underline.height);
  });

  test('grouped menus skip empty sections and separate populated groups', () {
    const menu = ArcaneMegaMenu(
      label: 'Actions',
      sections: [
        ArcaneMegaMenuSection(title: 'Empty', items: []),
        ArcaneMegaMenuSection(
          title: 'File',
          items: [MenuItemAction(label: 'Read')],
        ),
        ArcaneMegaMenuSection(
          title: 'Edit',
          items: [MenuItemAction(label: 'Cut')],
        ),
      ],
      footer: Text('Footer'),
    );
    final popup = menu.build(context) as ArcaneDropdownMenu;
    expect(popup.items.map((item) => item.label), [
      'File',
      'Read',
      '',
      'Edit',
      'Cut',
    ]);
    expect(popup.items[2], isA<MenuItemSeparator>());
    expect(popup.footer, same(menu.footer));
  });

  test('editable text in a frame has the edge of a text field', () {
    for (final ArcaneTheme preset in ArcaneTheme.presets) {
      for (final bool dark in [false, true]) {
        final ArcaneTheme theme = preset.preferences(dark: dark);
        final BuildContext themed = BuildContext(
          (Type type) =>
              type == Theme ? Theme(data: theme, child: const Text('')) : null,
          services: PlatformServices(),
          confirm: (_, _) async => false,
          notify: (_) {},
        );
        final StateBinding binding = StateBinding(
          const MutableText('Emma', variant: MutableTextStyle.input),
          themed,
          (VoidCallback change) => change(),
        );
        addTearDown(binding.dispose);
        final Widget value = (binding.build() as StatelessWidget).build(themed);
        final (Color edge, double width) = switch (value) {
          Container(:final BoxDecoration decoration) => (
            decoration.border!.color,
            decoration.border!.width,
          ),
          Collection(children: [..., Container(:final Color color)]) => (
            color,
            1,
          ),
          LayoutBuilder(:final builder) => (
            (builder(
              themed,
              const BoxConstraints(maxWidth: 480),
            ) as Card).borderColor!,
            1,
          ),
          AsciiFrame(style: AsciiFrameStyle.field, :final Color cornerColor) =>
            (cornerColor, 1.5),
          // One of the two rings of a Win95 well stands out in either mode.
          Container(decoration: null) => (
            nested(value, themed)
                .whereType<Container>()
                .map((Container ring) => ring.color)
                .nonNulls
                .reduce(
                  (Color a, Color b) =>
                      contrastRatio(a.value, theme.colors.background) >
                          contrastRatio(b.value, theme.colors.background)
                      ? a
                      : b,
                ),
            2,
          ),
          _ => fail('No frame in ${theme.name}'),
        };
        final FieldFace face = theme.fieldFace(ButtonSize.md)!;
        final String reason = '${theme.name} ${dark ? 'dark' : 'light'}';
        // The slab of a brutal field, the second rule of a book field.
        if (value case Container(
          decoration: BoxDecoration(:final List<BoxShadow> boxShadow),
        )) {
          expect(
            <(int, double, double)>[
              for (final BoxShadow shadow in boxShadow)
                (shadow.color.value, shadow.offsetX, shadow.offsetY),
            ],
            <(int, double, double)>[
              if (face.brutal) (face.shadowColor, 3, 3),
              if (face.book) (face.border, 0, 1),
            ],
            reason: reason,
          );
        }
        if (face.borderWidth > 0) {
          expect(edge, Color(face.border), reason: reason);
          expect(width, face.borderWidth, reason: reason);
        }
        expect(
          contrastRatio(edge.value, theme.colors.background),
          greaterThanOrEqualTo(3),
          reason: reason,
        );
      }
    }
  });
}
