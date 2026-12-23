part of '../gallery.dart';

final List<ArcaneSelectOption> _guideOptions = <ArcaneSelectOption>[
  for (final MapEntry<String, String> guide in _guides.entries)
    ArcaneSelectOption(label: guide.value, value: guide.key),
  const ArcaneSelectOption(label: 'Desktop shell', value: 'x', disabled: true),
];

List<GallerySpecimen> _fields() => <GallerySpecimen>[
  GallerySpecimen(
    'fields-text',
    'Text input',
    child: _Live<String>(
      '',
      (String title, ValueChanged<String> change) => _stack(<Widget>[
        TextInput(
          label: 'Title',
          placeholder: 'The Moonstone',
          helperText: title.isEmpty
              ? 'Shown on the shelf'
              : '${title.length} characters',
          value: title,
          fullWidth: true,
          onChanged: change,
        ),
        TextInput(
          label: 'Page',
          type: TextInputType.number,
          prefix: ArcaneIcon.book(),
          suffix: const Text.bodySmall('of 420'),
          value: '86',
          fullWidth: true,
          onChanged: (String _) {},
        ),
        TextInput(
          label: 'Passphrase',
          type: TextInputType.password,
          prefix: ArcaneIcon.lock(),
          value: 'gooseberry pie',
          fullWidth: true,
          onChanged: (String _) {},
        ),
      ]),
    ),
  ),
  GallerySpecimen(
    'fields-states',
    'Input states',
    child: _stack(<Widget>[
      TextInput(
        label: 'Publication year',
        type: TextInputType.number,
        value: '18681',
        error: 'Enter a four digit year',
        required: true,
        fullWidth: true,
        onChanged: (String _) {},
      ),
      const TextInput(
        label: 'Shelf',
        value: 'Archived',
        disabled: true,
        fullWidth: true,
      ),
      const TextInput(
        label: 'Package',
        value: 'arcane_ui',
        readOnly: true,
        fullWidth: true,
      ),
    ]),
  ),
  GallerySpecimen(
    'fields-sizes',
    'Input sizes',
    child: _stack(<Widget>[
      for (final (String name, ComponentSize size) in <(String, ComponentSize)>[
        ('Small', ComponentSize.sm),
        ('Medium', ComponentSize.md),
        ('Large', ComponentSize.lg),
      ])
        TextInput(
          label: name,
          size: size,
          placeholder: 'Chapter title',
          fullWidth: true,
          onChanged: (String _) {},
        ),
    ]),
  ),
  GallerySpecimen(
    'fields-multiline',
    'Text area',
    child: _stack(<Widget>[
      TextArea(
        label: 'Notes',
        placeholder: 'Quote, page, thought',
        rows: 4,
        onChanged: (String _) {},
      ),
      TextArea(
        label: 'Summary',
        rows: 2,
        value: 'Too short',
        error: 'Write at least 20 characters',
        onChanged: (String _) {},
      ),
      const TextArea(
        label: 'Locked summary',
        rows: 2,
        value: 'Finished in March',
        disabled: true,
      ),
    ]),
  ),
  GallerySpecimen(
    'fields-search',
    'Search',
    child: _Live<String>(
      '',
      (String query, ValueChanged<String> change) => _stack(<Widget>[
        Search(
          label: 'Find a book',
          placeholder: 'Title or author',
          value: query,
          showDropdown: query.isNotEmpty,
          onChanged: change,
          results: <SearchResult>[
            for (final _Book book in _books)
              if ('${book.title} ${book.author}'.toLowerCase().contains(
                query.toLowerCase(),
              ))
                SearchResult(
                  title: book.title,
                  subtitle: book.author,
                  onTap: () => change(book.title),
                ),
          ],
        ),
        const Search(
          label: 'Search is off',
          placeholder: 'No shelf open',
          disabled: true,
        ),
      ]),
    ),
  ),
  GallerySpecimen(
    'fields-otp',
    'One-time code',
    child: _stack(<Widget>[
      _Live<String>(
        '2718',
        (String code, ValueChanged<String> change) => ArcaneOtpInput(
          label: 'Six digits',
          value: code,
          separator: '-',
          separatorPosition: 3,
          onChanged: change,
        ),
      ),
      const ArcaneOtpInput.fourDigit(
        label: 'Four digits, hidden',
        value: '31',
        obscure: true,
        size: OtpInputSize.sm,
      ),
      const ArcaneOtpInput.fourDigit(
        label: 'Rejected code',
        value: '0000',
        error: 'The code does not match',
        size: OtpInputSize.lg,
      ),
      const ArcaneOtpInput.fourDigit(
        label: 'Expired code',
        value: '1234',
        disabled: true,
      ),
    ]),
  ),
  GallerySpecimen(
    'fields-select',
    'Select',
    child: _Live<String>(
      'arcane_ui_theme',
      (String guide, ValueChanged<String> change) => _stack(<Widget>[
        for (final (String name, ComponentSize size)
            in <(String, ComponentSize)>[
              ('Guide', ComponentSize.md),
              ('Guide, small', ComponentSize.sm),
              ('Guide, large', ComponentSize.lg),
            ])
          ArcaneSelect(
            label: name,
            size: size,
            options: _guideOptions,
            value: guide,
            fullWidth: true,
            onChanged: change,
          ),
        ArcaneSelect(
          label: 'Next guide',
          placeholder: 'Choose a guide',
          error: 'Choose a guide to continue',
          options: _guideOptions,
          fullWidth: true,
          onChanged: change,
        ),
        ArcaneSelect(
          label: 'Archived guide',
          options: _guideOptions,
          value: 'arcane_ui_test',
          disabled: true,
          fullWidth: true,
        ),
      ]),
    ),
  ),
  GallerySpecimen(
    'fields-selector',
    'Selector',
    child: _Live<String?>(
      null,
      (String? theme, ValueChanged<String?> change) => Selector<String>(
        label: 'Theme',
        placeholder: 'Any theme',
        canUnselect: true,
        values: const <String>['Arcane', 'Ascii', 'Minimalism', 'Neon'],
        labelBuilder: (String name) => name,
        value: theme,
        onChanged: change,
      ),
    ),
  ),
  GallerySpecimen(
    'fields-combobox',
    'Combobox',
    child: _Live<String?>(
      'Emma',
      (String? title, ValueChanged<String?> change) => _stack(<Widget>[
        ArcaneCombobox<String>(
          label: 'Book',
          placeholder: 'Choose a book',
          searchPlaceholder: 'Search titles',
          clearable: true,
          value: title,
          options: <ComboboxOption<String>>[
            for (final _Book book in _books)
              ComboboxOption<String>(
                value: book.title,
                label: book.title,
                description: book.author,
              ),
          ],
          onChanged: change,
        ),
        ArcaneCombobox<String>(
          label: 'Lender',
          placeholder: 'Choose a library',
          error: 'Pick a library',
          options: const <ComboboxOption<String>>[
            ComboboxOption<String>(value: 'city', label: 'City library'),
            ComboboxOption<String>(value: 'home', label: 'Home shelf'),
          ],
          onChanged: (String? _) {},
        ),
        const ArcaneCombobox<String>(
          label: 'Edition',
          disabled: true,
          value: 'first',
          options: <ComboboxOption<String>>[
            ComboboxOption<String>(value: 'first', label: 'First edition'),
          ],
        ),
      ]),
    ),
  ),
  GallerySpecimen(
    'fields-select-dialog',
    'Select dialog',
    child: _Live<({bool open, Set<String> targets})>(
      (open: false, targets: <String>{'Web'}),
      (
        ({bool open, Set<String> targets}) state,
        ValueChanged<({bool open, Set<String> targets})> change,
      ) => ArcaneSelectDialog<String>(
        label: 'Build targets',
        placeholder: 'Choose targets',
        multiSelect: true,
        values: state.targets.toList(),
        isOpen: state.open,
        options: _targets,
        filteredOptions: _targets,
        onToggle: () => change((open: !state.open, targets: state.targets)),
        onSelect: (String target) => change((
          open: state.open,
          targets: state.targets.contains(target)
              ? state.targets.difference(<String>{target})
              : <String>{...state.targets, target},
        )),
      ),
    ),
  ),
  GallerySpecimen(
    'fields-date',
    'Date',
    child: _stack(<Widget>[
      _Live<DateTime?>(
        DateTime(2026, 4, 24),
        (DateTime? day, ValueChanged<DateTime?> change) =>
            ArcaneDatePicker(label: 'Return by', value: day, onChanged: change),
      ),
      _Live<DateRange?>(
        DateRange(start: DateTime(2026, 4, 6), end: DateTime(2026, 4, 17)),
        (DateRange? days, ValueChanged<DateRange?> change) =>
            ArcaneDatePicker.range(
              label: 'Reading weeks',
              rangeValue: days,
              onRangeChanged: change,
            ),
      ),
      ArcaneDatePicker(
        label: 'Started',
        error: 'Choose a day before the return date',
        onChanged: (DateTime? _) {},
      ),
      ArcaneDatePicker(
        label: 'Added',
        value: DateTime(2026, 4, 1),
        disabled: true,
      ),
      _Live<DateTime>(
        DateTime(2026, 5, 4),
        (DateTime day, ValueChanged<DateTime> change) =>
            DatePicker(label: 'Platform picker', value: day, onChanged: change),
      ),
    ]),
  ),
  GallerySpecimen(
    'fields-time',
    'Time',
    child: _Live<TimeOfDay?>(
      const TimeOfDay(hour: 20, minute: 30),
      (TimeOfDay? time, ValueChanged<TimeOfDay?> change) => _stack(<Widget>[
        ArcaneTimePicker(
          label: 'Reading time',
          value: time,
          minuteInterval: 5,
          onChanged: change,
        ),
        ArcaneTimePicker(
          label: '24 hour clock',
          value: time,
          use24Hour: true,
          onChanged: change,
        ),
        ArcaneTimePicker(
          label: 'Quiet hours',
          error: 'Choose a time after 20:00',
          onChanged: (TimeOfDay? _) {},
        ),
        const ArcaneTimePicker(
          label: 'Library closes',
          value: TimeOfDay(hour: 18, minute: 0),
          disabled: true,
        ),
      ]),
    ),
  ),
  GallerySpecimen(
    'fields-group',
    'Input group',
    child: _Live<String>(
      '',
      (String tag, ValueChanged<String> change) => ArcaneInputGroup(
        children: <Widget>[
          TextInput(
            label: 'Tag',
            placeholder: 'gothic',
            value: tag,
            fullWidth: true,
            onChanged: change,
          ),
          Button.secondary(label: 'Clear', onPressed: () => change('')),
        ],
      ),
    ),
  ),
  GallerySpecimen(
    'fields-composed',
    'Composed fields',
    child: const _ComposedFields(),
  ),
  GallerySpecimen(
    'fields-form',
    'Form',
    child: _Live<String>(
      'Draft',
      (String status, ValueChanged<String> change) => _stack(<Widget>[
        FormHeader(
          titleText: 'Add a book',
          subtitleText: 'Reading list',
          trailing: ArcaneStatusBadge.info(status, showDot: false),
        ),
        ArcaneForm(
          submitText: 'Add book',
          onSubmit: () => change('Added'),
          onCancel: () => change('Draft'),
          children: <Widget>[
            TextInput(
              label: 'Book title',
              placeholder: 'Middlemarch',
              fullWidth: true,
              onChanged: (String _) {},
            ),
            TextInput(
              label: 'Author',
              placeholder: 'George Eliot',
              fullWidth: true,
              onChanged: (String _) {},
            ),
          ],
        ),
      ]),
    ),
  ),
  GallerySpecimen(
    'fields-provider',
    'Stored fields',
    child: const _StoredFields(),
  ),
  GallerySpecimen(
    'fields-mutable',
    'Editable text',
    child: _Live<String>(
      'Books for the train',
      (String name, ValueChanged<String> change) => _stack(<Widget>[
        for (final (String label, MutableTextStyle style)
            in <(String, MutableTextStyle)>[
              ('Inline', MutableTextStyle.inline),
              ('Subtle', MutableTextStyle.subtle),
              ('Underline', MutableTextStyle.underline),
              ('Dashed', MutableTextStyle.dashed),
              ('Input', MutableTextStyle.input),
            ])
          _set(label, MutableText(name, variant: style, onChanged: change)),
      ]),
    ),
  ),
];

const List<ComboboxOption<String>> _targets = <ComboboxOption<String>>[
  ComboboxOption<String>(value: 'Web', label: 'Web'),
  ComboboxOption<String>(value: 'iOS', label: 'iOS'),
  ComboboxOption<String>(value: 'Android', label: 'Android'),
  ComboboxOption<String>(value: 'macOS', label: 'macOS'),
  ComboboxOption<String>(value: 'Linux', label: 'Linux'),
];

class _ComposedFields extends StatelessWidget {
  const _ComposedFields();

  @override
  Widget build(BuildContext context) => ArcaneFieldSet(
    children: <Widget>[
      const ArcaneFieldLegend('Loan details'),
      ArcaneFieldGroup(
        children: <Widget>[
          ArcaneFormField(
            controlId: 'loan-borrower',
            children: <Widget>[
              const ArcaneFieldLabel(
                'Borrower',
                forId: 'loan-borrower',
                required: true,
              ),
              TextInput(
                id: 'loan-borrower',
                placeholder: 'Card number',
                fullWidth: true,
                onChanged: (String _) {},
              ),
              const ArcaneFieldDescription('Printed on the back of the card'),
            ],
          ),
          ArcaneFormField(
            controlId: 'loan-days',
            invalid: true,
            children: <Widget>[
              const ArcaneFieldLabel('Days', forId: 'loan-days'),
              TextInput(
                id: 'loan-days',
                type: TextInputType.number,
                value: '90',
                fullWidth: true,
                onChanged: (String _) {},
              ),
              const ArcaneFieldError('Loans last up to 28 days'),
            ],
          ),
          const ArcaneFieldSeparator(text: 'Reminders'),
          _Live<bool>(
            true,
            (bool on, ValueChanged<bool> change) => ArcaneFormField(
              controlId: 'loan-remind',
              orientation: FieldOrientation.horizontal,
              children: <Widget>[
                ArcaneToggleSwitch(
                  controlId: 'loan-remind',
                  ariaLabel: 'Remind me',
                  value: on,
                  onChanged: change,
                ),
                const ArcaneFieldContent(
                  children: <Widget>[
                    ArcaneFieldTitle('Remind me'),
                    ArcaneFieldDescription('Two days before the return date'),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
      ArcaneFormSection(
        title: 'Collection',
        children: <Widget>[
          ArcaneFieldWrapper(
            labelText: 'Pickup desk',
            description: 'Ground floor',
            field: TextInput(
              value: 'Front desk',
              fullWidth: true,
              onChanged: (String _) {},
            ),
          ),
        ],
      ),
    ],
  );
}

class _StoredFields extends StatefulWidget {
  const _StoredFields();

  @override
  State<_StoredFields> createState() => _StoredFieldsState();
}

class _StoredFieldsState extends State<_StoredFields> {
  final Map<String, dynamic> storage = <String, dynamic>{};
  late final ArcaneFieldMapProvider<String> name =
      ArcaneFieldMapProvider<String>(
        defaultValue: 'Summer reading',
        storage: storage,
      );
  late final ArcaneFieldMapProvider<bool> shared = ArcaneFieldMapProvider<bool>(
    defaultValue: true,
    storage: storage,
  );
  late final ArcaneFieldMapProvider<String> order =
      ArcaneFieldMapProvider<String>(defaultValue: 'Title', storage: storage);
  late final ArcaneFieldMapProvider<DateTime> due =
      ArcaneFieldMapProvider<DateTime>(
        defaultValue: DateTime(2026, 8, 31),
        storage: storage,
      );
  late final ArcaneFieldMapProvider<TimeOfDay> alarm =
      ArcaneFieldMapProvider<TimeOfDay>(
        defaultValue: const TimeOfDay(hour: 21, minute: 0),
        storage: storage,
      );
  late final ArcaneFieldMapProvider<Color> cover =
      ArcaneFieldMapProvider<Color>(
        defaultValue: const Color(0xff6244c9),
        storage: storage,
      );

  @override
  Widget build(BuildContext context) => _stack(<Widget>[
    ArcaneStringField(name: 'List name', provider: name),
    ArcaneBoolField(name: 'Shared', provider: shared),
    ArcaneEnumField<String>(
      name: 'Order',
      provider: order,
      options: const <String>['Title', 'Author', 'Year'],
    ),
    ArcaneDateField(name: 'Finish by', provider: due),
    ArcaneTimeField(name: 'Alarm', provider: alarm),
    ArcaneColorField(name: 'Cover', provider: cover),
  ]);

  @override
  void dispose() {
    for (final ArcaneFieldProvider<Object?> provider
        in <ArcaneFieldProvider<Object?>>[
          name,
          shared,
          order,
          due,
          alarm,
          cover,
        ]) {
      provider.dispose();
    }
  }
}
