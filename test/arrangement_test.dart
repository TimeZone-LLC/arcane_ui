import 'package:arcane_ui/arcane_ui.dart';
import 'package:arcane_ui/picker_face.dart';
import 'package:arcane_ui/calendar_face.dart';
import 'package:arcane_ui/disclosure_face.dart';
import 'package:arcane_ui/sidebar_face.dart';
import 'package:test/test.dart';

import 'nested.dart';

const ArcaneTheme _plain = ArcaneTheme(
  'Plain',
  columns: Adaptive<int>(compact: 1),
);

List<ArcaneTheme> get _themes => <ArcaneTheme>[_plain, ...ArcaneTheme.presets];

/// How [bar] arranges its title and tools in a line of [width].
Widget _arranged(
  Bar bar,
  ArcaneTheme theme,
  double width, {
  double textScale = 1,
}) => built(bar, theme).whereType<LayoutBuilder>().first.builder(
  themed(theme),
  BoxConstraints(maxWidth: width, touch: true, textScale: textScale),
);

void main() {
  test('an app bar gives its title the width its tools leave over', () {
    const Bar bar = Bar(
      titleText: 'Library',
      leading: <Widget>[Text('Menu')],
      trailing: <Widget>[Text('Share')],
    );
    expect(_arranged(bar, ArcaneTheme.neon, 480), isA<Collection>());
    // The tools of the house family stay beside a title that leaves room.
    expect(
      _arranged(bar, _plain, 480),
      isA<Wrap>().having(
        (Wrap bar) => bar.alignment,
        'alignment',
        WrapAlignment.spaceBetween,
      ),
    );
    for (final ArcaneTheme theme in _themes) {
      for (final double width in <double>[600, 1024, 1440]) {
        final List<Flexible> parts = (_arranged(bar, theme, width) as Row)
            .children
            .cast<Flexible>();
        expect(parts.map((Flexible part) => part.flex), <int>[0, 2, 0]);
        final Iterable<double> tools = <Flexible>[parts.first, parts.last].map(
          (Flexible part) => (part.child as Container).constraints!.maxWidth,
        );
        expect(tools.reduce((double a, double b) => a + b), lessThan(width));
      }
    }
  });

  test('a few bare icons stay beside the title of a phone', () {
    final Button search = Button.ghost(
      icon: ArcaneIcon.search(),
      semanticLabel: 'Search',
      onPressed: () {},
    );
    for (final ArcaneTheme theme in ArcaneTheme.presets) {
      Widget phone(List<Widget> tools) =>
          _arranged(Bar(titleText: 'Library', trailing: tools), theme, 358);
      final (Matcher few, Matcher many) = switch (theme.controls.buttonStyle) {
        ButtonStyleId.win95 || ButtonStyleId.shadcn => (isA<Row>(), isA<Row>()),
        ButtonStyleId.arcane => (isA<Wrap>(), isA<Wrap>()),
        ButtonStyleId.studio => (isA<Row>(), isA<Wrap>()),
        _ => (isA<Row>(), isA<Collection>()),
      };

      expect(phone(<Widget>[search, search]), few, reason: theme.name);
      expect(
        phone(<Widget>[search, search, search, search]),
        many,
        reason: theme.name,
      );
      expect(
        phone(<Widget>[search, const Button(label: 'Share')]),
        many,
        reason: theme.name,
      );
    }
    for (final ArcaneTheme theme in ArcaneTheme.presets) {
      expect(
        _arranged(
          Bar(titleText: 'Library', trailing: <Widget>[search]),
          theme.preferences(highContrast: true),
          358,
        ),
        theme.controls.buttonStyle == ButtonStyleId.win95
            ? isA<Collection>()
            : isA<Row>(),
        reason: '${theme.name} in high contrast',
      );
    }
  });

  test('a title that would break in a word gets a line of its own', () {
    Widget phone(
      ArcaneTheme theme,
      String title, {
      double? width,
      double textScale = 1,
    }) => _arranged(
      Bar(
        titleText: title,
        leading: <Widget>[ArcaneIcon.bookOpen()],
        trailing: <Widget>[
          for (final String tool in <String>['Search', 'Settings'])
            IconButton.ghost(
              icon: ArcaneIcon.search(),
              tooltip: tool,
              onPressed: () {},
            ),
        ],
      ),
      theme,
      width ??
          (theme.controls.buttonStyle == ButtonStyleId.neubrutalism
              ? 254
              : 288),
      textScale: textScale,
    );
    for (final ArcaneTheme theme in ArcaneTheme.presets) {
      final bool wraps = theme.controls.buttonStyle == ButtonStyleId.arcane;
      final Matcher stacked =
          wraps || theme.controls.buttonStyle == ButtonStyleId.studio
          ? isA<Wrap>()
          : isA<Collection>();
      expect(
        phone(theme, 'Reading list'),
        wraps ? isA<Wrap>() : isA<Row>(),
        reason: theme.name,
      );
      expect(
        phone(theme, 'Electroencephalographically'),
        stacked,
        reason: theme.name,
      );
      expect(
        phone(theme, 'Documentation', textScale: 2),
        stacked,
        reason: '${theme.name} at 200%',
      );
    }
    // The brackets of the Ascii icons take more room in large text.
    expect(
      phone(ArcaneTheme.ascii, 'Reading list', width: 343, textScale: 2),
      isA<Collection>(),
    );
    for (final String title in <String>[
      'Components',
      'Appearance',
      'All notifications',
    ]) {
      expect(
        phone(ArcaneTheme.neubrutalism, title),
        isA<Collection>(),
        reason: title,
      );
    }
  });

  test('a mark stays beside the title when the tools go below it', () {
    final Bar bar = Bar(
      titleText: 'Library',
      leading: <Widget>[ArcaneIcon.book()],
      trailing: const <Widget>[
        Button(label: 'Share'),
        Button(label: 'Print'),
      ],
    );
    for (final ArcaneTheme theme in ArcaneTheme.presets) {
      final Widget phone = _arranged(bar, theme, 358);
      final Widget head = switch (phone) {
        Collection(:final List<Widget> children) => children.first,
        Wrap(:final List<Widget> children) => children.first,
        _ => phone,
      };
      expect(
        head,
        isA<Row>().having(
          (Row row) => row.children.length,
          'parts',
          greaterThan(1),
        ),
        reason: theme.name,
      );
    }
  });

  test('a grouped action goes to the field it stands beside', () {
    for (final ArcaneTheme theme in _themes) {
      const TextInput editor = TextInput(label: 'Tag', error: 'Required');
      final FieldAction group = const ArcaneInputGroup(
        gap: 6,
        children: <Widget>[
          editor,
          Button.primary(label: 'Add'),
        ],
      ).build(themed(theme)) as FieldAction;
      expect(group.child, same(editor), reason: theme.name);
      expect((group.action as Button).label, 'Add', reason: theme.name);
      expect(group.gap, 6, reason: theme.name);
      expect(
        group.width,
        theme.fieldFace(ButtonSize.md)?.groupedWidth ?? 240,
        reason: theme.name,
      );
    }
  });

  test('pickers hand their error and an empty value to the trigger', () {
    final BuildContext context = themed(ArcaneTheme.presets.first);
    ChoiceTrigger trigger(StatefulWidget picker) {
      final StateBinding binding = StateBinding(
        picker,
        context,
        (void Function() change) => change(),
      );
      addTearDown(binding.dispose);
      return nested(binding.build(), context).whereType<ChoiceTrigger>().single;
    }

    for (final String? error in <String?>[null, 'Required']) {
      for (final StatefulWidget picker in <StatefulWidget>[
        ArcaneCombobox<int>(options: const [], error: error),
        ArcaneDatePicker(error: error),
        ArcaneTimePicker(error: error),
      ]) {
        expect(
          trigger(picker).invalid,
          error != null,
          reason: '${picker.runtimeType}',
        );
        expect(trigger(picker).empty, isTrue, reason: '${picker.runtimeType}');
      }
    }
    for (final StatefulWidget picker in <StatefulWidget>[
      const ArcaneCombobox<int>(
        options: [ComboboxOption(value: 1, label: 'Emma')],
        value: 1,
      ),
      ArcaneDatePicker(value: DateTime(2026, 4, 24)),
      const ArcaneTimePicker(value: TimeOfDay(hour: 9, minute: 30)),
    ]) {
      expect(trigger(picker).empty, isFalse, reason: '${picker.runtimeType}');
    }
    expect(
      trigger(
        const ArcaneCombobox<int>(
          options: [ComboboxOption(value: 1, label: 'Emma')],
          value: 2,
        ),
      ).empty,
      isTrue,
      reason: 'the value names no option',
    );
  });

  test('triggers are rows or quiet buttons where their family has them', () {
    const ArcaneNavDropdown menu = ArcaneNavDropdown(
      label: 'Guides',
      width: 240,
      content: Text('Core'),
    );
    const Set<ButtonStyleId> quiet = <ButtonStyleId>{
      ButtonStyleId.minimalism,
      ButtonStyleId.arcane,
      ButtonStyleId.studio,
    };
    // These keep a submenu outside a sidebar as a button.
    const Set<ButtonStyleId> buttons = <ButtonStyleId>{
      ButtonStyleId.neon,
      ButtonStyleId.neucomic,
      ButtonStyleId.neubrutalism,
    };
    for (final ArcaneTheme theme in ArcaneTheme.presets) {
      final ButtonStyleId style = theme.controls.buttonStyle;
      expect(
        menu.trigger(theme, () {}).variant,
        quiet.contains(style) ? ButtonVariant.ghost : ButtonVariant.outline,
        reason: theme.name,
      );
      final StateBinding submenu = StateBinding(
        const ArcaneSidebarSubMenu(label: 'Components', children: <Widget>[]),
        themed(theme),
        (void Function() change) => change(),
      );
      addTearDown(submenu.dispose);
      final Button parent = nested(
        submenu.build(),
        themed(theme),
      ).whereType<NavigationAction>().single.button;
      expect(
        parent,
        buttons.contains(style)
            ? isNot(isA<SidebarButton>())
            : isA<SidebarButton>(),
        reason: theme.name,
      );
      expect(
        parent.iconPosition,
        buttons.contains(style) || style == ButtonStyleId.shadcn
            ? ButtonIconPosition.trailing
            : ButtonIconPosition.leading,
        reason: theme.name,
      );
    }
  });

  test('a sidebar heading starts where the text of its rows starts', () {
    final ArcaneTheme theme = ArcaneTheme.presets.first;
    final SidebarFace face = SidebarFace.resolve(theme)!;
    final SidebarButton row = SidebarButton(
      face,
      Button(label: 'Themes', onPressed: () {}),
      selected: false,
    );
    Matcher named(String text) =>
        isA<Text>().having((Text name) => name.data, 'data', text);
    for (final Widget heading in <Widget>[
      face.heading('Guides'),
      face.menuHeading('Guides'),
    ]) {
      expect(heading, isA<Padding>());
      expect((heading as Padding).padding!.left, row.pad);
      expect(heading.child, named('Guides'));
    }
    expect(face.submenuInset(inside: true), greaterThan(0));
    final SidebarFace plain = SidebarFace.resolve(ArcaneTheme.win95)!;
    expect(plain.heading('Guides'), named('Guides'));
    expect(plain.menuHeading('Guides'), named('Guides'));
    expect(plain.submenuInset(inside: true), 0);
  });

  test('date, time and searchable fields share a trigger and an error', () {
    for (final ArcaneTheme theme in ArcaneTheme.presets) {
      final BuildContext context = themed(theme);
      for (final ComponentSize size in ComponentSize.values) {
        for (final (StatefulWidget field, PickerKind kind)
            in <(StatefulWidget, PickerKind)>[
              (
                ArcaneTimePicker(
                  label: 'Opens',
                  error: 'Pick one',
                  size: size,
                  onChanged: (_) {},
                ),
                PickerKind.time,
              ),
              (
                ArcaneDatePicker(
                  label: 'Opens',
                  error: 'Pick one',
                  size: DatePickerSize.values.byName(size.name),
                  onChanged: (_) {},
                ),
                PickerKind.date,
              ),
              (
                ArcaneCombobox<int>(
                  label: 'Opens',
                  error: 'Pick one',
                  size: ComboboxSize.values.byName(size.name),
                  options: const <ComboboxOption<int>>[],
                  onChanged: (_) {},
                ),
                PickerKind.list,
              ),
            ]) {
          final String reason = '${theme.name} ${kind.name} ${size.name}';
          final StateBinding binding = StateBinding(
            field,
            context,
            (void Function() update) => update(),
          );
          addTearDown(binding.dispose);
          final PickerControl view = nested(
            binding.build(),
            context,
          ).whereType<PickerControl>().single;
          final PickerFace? face = view.trigger.face;
          expect(face?.kind, kind, reason: reason);
          expect(face!.caption, 'Opens', reason: reason);
          expect(view.gap, greaterThan(0), reason: reason);
          expect(
            view.children.whereType<ArcaneFieldError>().single.message,
            'Pick one',
            reason: reason,
          );
        }
      }
      final List<String> marks = <String>[
        for (final PickerKind kind in PickerKind.values)
          PickerFace.resolve(theme, ButtonSize.md, null, kind: kind)!.glyph,
      ];
      expect(marks.toSet(), hasLength(3), reason: theme.name);
      double height(ButtonSize size) => PickerFace.resolve(
        theme,
        size,
        null,
        kind: PickerKind.date,
      )!.field.height;
      expect(height(ButtonSize.sm), lessThan(height(ButtonSize.md)));
      expect(height(ButtonSize.lg), greaterThan(height(ButtonSize.md)));
    }
  });

  test('an action sheet draws a glyph inside its button', () {
    final BuildContext context = themed(_plain);
    final ArcaneSheet sheet = ArcaneActionSheet(
      isOpen: true,
      actions: <ActionSheetItem>[
        ActionSheetItem(label: 'Copy', trailing: ArcaneIcon.copy()),
        const ActionSheetItem(label: 'Sync', trailing: Text('Now')),
      ],
    ).build(context) as ArcaneSheet;
    final List<Widget> actions = (sheet.child! as Collection).children;
    final Button copy = actions.first as Button;
    expect(copy.icon?.name, 'copy');
    expect(copy.iconPosition, ButtonIconPosition.trailing);
    final List<Widget> sync = (actions[1] as Row).children;
    expect(((sync.first as Expanded).child as Button).icon, isNull);
    expect((sync.last as Text).data, 'Now');
  });

  test('a link without a style of its own is underlined in every theme', () {
    const ArcaneItem link = ArcaneItem(href: '/shelf', child: Text('Shelf'));
    for (final ArcaneTheme theme in _themes) {
      expect(
        (link.linkContent(theme) as Text).resolve(theme).decoration,
        TextDecoration.underline,
        reason: theme.name,
      );
    }
    expect(const Text.link('Shelf').decoration, TextDecoration.underline);
  });

  test('a switch without a label stands beside its text', () {
    const ArcaneToggleSwitch mark = ArcaneToggleSwitch(value: true);
    const ArcaneFieldDescription words = ArcaneFieldDescription(
      'Send a reminder',
    );
    Widget content(List<Widget> children) =>
        (ArcaneFormField(
                  orientation: FieldOrientation.horizontal,
                  children: children,
                ).scope('field').child
                as FieldLayout)
            .content;
    final Row leading = content(<Widget>[mark, words]) as Row;
    expect(leading.children.first, same(mark));
    expect(leading.children.last, isA<Expanded>());
    final Row trailing = content(<Widget>[words, mark]) as Row;
    expect(trailing.children.first, isA<Expanded>());
    expect(trailing.children.last, same(mark));
    expect(
      content(<Widget>[const TextInput(value: ''), words]),
      isA<ArcaneFieldContent>(),
    );
  });

  test('the plain theme titles charts and empty states below its headings', () {
    final BuildContext context = themed(_plain);
    for (final EmptyStateSize size in EmptyStateSize.values) {
      final Iterable<Text> words = nested(
        ArcaneEmptyState.noResults(size: size).build(context),
        context,
      ).whereType<Text>();
      expect(
        words.first.resolve(_plain).fontSize,
        lessThan(_plain.headingSize),
        reason: size.name,
      );
      for (final Text text in words) {
        expect(text.textAlign, TextAlign.center, reason: text.data);
      }
    }
    final Text title = nested(
      const ArcaneChart(
        title: 'Chapters per book',
        points: <ArcaneChartPoint>[ArcaneChartPoint(label: 'Emma', value: 55)],
      ).build(context),
      context,
    ).whereType<Text>().first;
    expect(title.data, 'Chapters per book');
    expect(title.resolve(_plain).fontSize, lessThan(_plain.headingSize));
  });

  test('high contrast sets the detail of a row at its end', () {
    final ArcaneTheme plain = _plain.preferences(highContrast: true);
    final BuildContext context = themed(plain);
    Button row(ArcaneSidebarItem item) => item.build(context).button;
    final Button result = row(
      const ArcaneSidebarItem(label: 'Emma', detail: 'Jane Austen'),
    );
    expect(result.label, isNull);
    expect(result.accessibleName, 'Emma, Jane Austen');
    List<Text> words(Button button) {
      final Row row = (button.child! as SizedBox).child! as Row;
      final Wrap ends = (row.children.last as Expanded).child as Wrap;
      expect(ends.alignment, WrapAlignment.spaceBetween);
      return ends.children.cast<Text>();
    }

    expect(words(result).map((Text text) => text.data), <String>[
      'Emma',
      'Jane Austen',
    ]);
    expect(words(result).last.resolve(plain).color, Color(plain.colors.muted));
    for (final Text text in words(
      row(
        const ArcaneSidebarItem(
          label: 'Emma',
          detail: 'Jane Austen',
          selected: true,
        ),
      ),
    )) {
      expect(
        text.resolve(plain).color,
        Color(plain.colors.foreground(ButtonVariant.primary)),
      );
    }
    expect(row(const ArcaneSidebarItem(label: 'Emma')).label, 'Emma');
  });

  test('chart values read the same as an int and as a double', () {
    String figure(num value) =>
        ArcaneChartPoint(label: 'Pages', value: value).figure;
    expect(figure(18), '18');
    expect(figure(18.0), '18');
    expect(figure(18.5), '18.5');
    expect(figure(double.infinity), 'Infinity');
  });

  test('a caption gives the rules of the print themes the ink of frames', () {
    const ArcaneSeparator captioned = ArcaneSeparator(label: 'Fiction');
    for (final ArcaneTheme theme in ArcaneTheme.presets) {
      final ButtonStyleId style = theme.controls.buttonStyle;
      final bool print =
          style == ButtonStyleId.neucomic ||
          style == ButtonStyleId.neubrutalism;
      expect(
        captioned.ruleColor(theme) == theme.colors.roles?.foreground,
        print,
        reason: theme.name,
      );
      expect(captioned.ruleWidth(theme), switch (style) {
        ButtonStyleId.neucomic => 2,
        ButtonStyleId.neubrutalism => 3,
        // The stroke of the drawn frames.
        ButtonStyleId.ascii => 1.5,
        _ => captioned.thickness,
      }, reason: theme.name);
    }
  });

  test('a caption is secondary text outside the print themes', () {
    const ArcaneSeparator captioned = ArcaneSeparator(label: 'Fiction');
    for (final ArcaneTheme theme in ArcaneTheme.presets) {
      expect(
        captioned.labelStyle(theme)?.color?.value,
        switch (theme.controls.buttonStyle) {
          ButtonStyleId.neucomic ||
          ButtonStyleId.neubrutalism => theme.colors.ink,
          _ => theme.colors.muted,
        },
        reason: theme.name,
      );
    }
  });

  test('a rule between field groups is the separator of its theme', () {
    const ArcaneSeparator plain = ArcaneSeparator(label: 'Reminders');
    const ArcaneFieldSeparator fields = ArcaneFieldSeparator(text: 'Reminders');
    const ArcaneFieldSeparator unnamed = ArcaneFieldSeparator();
    expect(fields.caption, 'Reminders');
    expect(fields.semantics, 'Reminders');
    expect(unnamed.caption, isNull);
    for (final ArcaneTheme theme in ArcaneTheme.presets) {
      final TextStyle? style = fields.labelStyle(theme);
      final TextStyle? base = plain.labelStyle(theme);
      final ButtonStyleId family = theme.controls.buttonStyle;
      expect(fields.ruleColor(theme), plain.ruleColor(theme));
      expect(unnamed.ruleWidth(theme), switch (family) {
        ButtonStyleId.ascii => 1.5,
        ButtonStyleId.neubrutalism => 3,
        _ => 1,
      }, reason: theme.name);
      expect(unnamed.ruleColor(theme), switch (family) {
        ButtonStyleId.minimalism || ButtonStyleId.arcane => theme.colors.muted,
        _ => const ArcaneSeparator().ruleColor(theme),
      }, reason: theme.name);
      expect(style?.fontSize, switch (family) {
        ButtonStyleId.neon => 16,
        ButtonStyleId.shadcn => 12,
        _ => base?.fontSize,
      }, reason: theme.name);
      expect(
        style?.color,
        family == ButtonStyleId.neon ? Color(theme.colors.ink) : base?.color,
        reason: theme.name,
      );
    }
    final ArcaneTheme contrast = ArcaneTheme.shadcn.preferences(
      highContrast: true,
    );
    expect(fields.labelStyle(contrast)?.fontSize, contrast.bodySize);
    expect(fields.labelStyle(contrast)?.color, Color(contrast.colors.ink));
    expect(fields.labelGap(contrast), 8);
    expect(fields.ruleColor(contrast), contrast.colors.muted);
  });

  test('a framed disclosure keeps its heading off the edge', () {
    for (final ArcaneTheme theme in ArcaneTheme.presets) {
      for (final DisclosureVariant variant in <DisclosureVariant>[
        DisclosureVariant.bordered,
        DisclosureVariant.filled,
      ]) {
        final DisclosureFace? face = DisclosureFace.resolve(
          theme,
          false,
          variant,
        );
        if (face == null) continue;
        if (face.frame(const Text('Part one')) case final AsciiFrame frame) {
          expect(frame.insets(theme).$1, greaterThanOrEqualTo(10));
          expect(frame.insets(theme).$2, greaterThanOrEqualTo(6));
          continue;
        }
        expect(face.horizontal, greaterThanOrEqualTo(10), reason: theme.name);
        expect(face.vertical, greaterThanOrEqualTo(6), reason: theme.name);
        final Container body =
            nested(face.content(const Text('Part one'), false), themed(theme))
                .whereType<Container>()
                .lastWhere((Container box) => box.padding != null);
        expect(
          body.padding!.left,
          greaterThanOrEqualTo(10),
          reason: theme.name,
        );
        if (face.ascii) expect(face.mark(true), isNot(face.mark(false)));
      }
    }
  });

  test('a NeuComic branch steps in from its heading', () {
    final ArcaneTheme theme = ArcaneTheme.presets.firstWhere(
      (ArcaneTheme theme) =>
          theme.controls.buttonStyle == ButtonStyleId.neucomic,
    );
    final DisclosureFace face = DisclosureFace.resolve(
      theme,
      false,
      DisclosureVariant.bordered,
    )!;
    double inset({required bool tree}) =>
        nested(face.content(const Text('Part one'), tree), themed(theme))
            .whereType<Container>()
            .lastWhere((Container box) => box.padding != null)
            .padding!
            .left;
    expect(inset(tree: true) - inset(tree: false), 6);
  });

  test('a month takes its frame from the popup around it', () {
    for (final ArcaneTheme theme in ArcaneTheme.presets) {
      final BuildContext page = themed(theme);
      final BuildContext popup = BuildContext(
        (Type type) => type == CalendarPopup
            ? const CalendarPopup(child: SizedBox.shrink())
            : page.dependOnInheritedWidgetOfExactType<Theme>(),
        services: PlatformServices(),
        confirm: (_, _) async => false,
        notify: (_) {},
      );
      final StateBinding month = StateBinding(
        ArcaneCalendar(selected: DateTime(2026, 4, 24), onSelect: (_) {}),
        page,
        (void Function() update) => update(),
      );
      int frames(BuildContext context) => nested(month.build(), context)
          .whereType<Container>()
          .where((Container box) => box.decoration?.boxShadow != null)
          .length;
      expect(frames(popup), 0, reason: theme.name);
      if (theme.controls.buttonStyle == ButtonStyleId.neubrutalism) {
        expect(frames(page), 1);
      }
      month.dispose();
    }
  });

  test('a box in a print theme has a black frame and a hard shadow', () {
    for (final ArcaneTheme theme in ArcaneTheme.presets) {
      final ButtonStyleId style = theme.controls.buttonStyle;
      if (style != ButtonStyleId.neucomic &&
          style != ButtonStyleId.neubrutalism) {
        continue;
      }
      for (final Shadow shadow in Shadow.values) {
        final BoxDecoration box = (ArcaneBox.card(
          shadow: shadow,
          child: const Text('Shelf'),
        ).build(themed(theme)) as Container).decoration!;
        expect(box.border!.width, greaterThan(1), reason: theme.name);
        for (final BoxShadow part in box.boxShadow ?? const <BoxShadow>[]) {
          expect(part.blurRadius, 0, reason: '${theme.name} $shadow');
        }
      }
    }
  });
}
