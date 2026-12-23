part of '../gallery.dart';

enum _Order { title, author, year }

const Map<_Order, String> _orderNames = <_Order, String>{
  _Order.title: 'Title',
  _Order.author: 'Author',
  _Order.year: 'Year',
};

const Map<_Order, String> _orderNotes = <_Order, String>{
  _Order.title: 'A to Z',
  _Order.author: 'By last name',
  _Order.year: 'Oldest first',
};

List<GallerySpecimen> _choices() => <GallerySpecimen>[
  GallerySpecimen(
    'choices-checkbox',
    'Checkbox',
    child: _stack(<Widget>[
      _Live<Set<String>>(
        <String>{'Walden'},
        (Set<String> done, ValueChanged<Set<String>> change) => _stack(<Widget>[
          for (final _Book book in _books.take(3))
            ArcaneCheckbox(
              label: book.title,
              description: '${book.chapters} chapters',
              checked: done.contains(book.title),
              onChanged: (bool on) => change(<String>{
                ...done.difference(<String>{book.title}),
                if (on) book.title,
              }),
            ),
        ]),
      ),
      _Live<bool>(
        true,
        (bool on, ValueChanged<bool> change) => _stack(<Widget>[
          _flow(<Widget>[
            for (final (String name, ComponentSize size)
                in <(String, ComponentSize)>[
                  ('Small', ComponentSize.sm),
                  ('Medium', ComponentSize.md),
                  ('Large', ComponentSize.lg),
                ])
              ArcaneCheckbox(
                label: name,
                size: size,
                checked: on,
                onChanged: change,
              ),
          ]),
          _flow(<Widget>[
            ArcaneCheckbox.success(
              label: 'Success',
              checked: on,
              onChanged: change,
            ),
            ArcaneCheckbox.warning(
              label: 'Warning',
              checked: on,
              onChanged: change,
            ),
            ArcaneCheckbox.destructive(
              label: 'Destructive',
              checked: on,
              onChanged: change,
            ),
          ]),
          Checkbox(label: 'Plain checkbox', value: on, onChanged: change),
        ]),
      ),
      _flow(const <Widget>[
        ArcaneCheckbox(label: 'Locked on', checked: true, disabled: true),
        ArcaneCheckbox(label: 'Locked off', checked: false, disabled: true),
      ]),
    ]),
  ),
  GallerySpecimen(
    'choices-radio',
    'Radio',
    child: _Live<_Order>(
      _Order.title,
      (_Order order, ValueChanged<_Order> change) => _stack(<Widget>[
        ArcaneRadioGroup<_Order>(
          label: 'Sort by',
          helperText: _orderNotes[order],
          value: order,
          options: <RadioOption<_Order>>[
            for (final _Order entry in _Order.values)
              RadioOption<_Order>(value: entry, label: _orderNames[entry]!),
          ],
          onChanged: change,
        ),
        ArcaneRadioGroup<_Order>(
          label: 'Sort by, in a row',
          layout: RadioGroupLayout.horizontal,
          value: order,
          options: <RadioOption<_Order>>[
            for (final _Order entry in _Order.values)
              RadioOption<_Order>(
                value: entry,
                label: _orderNames[entry]!,
                disabled: entry == _Order.year,
              ),
          ],
          onChanged: change,
        ),
        ArcaneRadioGroup<_Order>(
          label: 'Group by',
          error: 'Choose a grouping',
          options: <RadioOption<_Order>>[
            for (final _Order entry in _Order.values.take(2))
              RadioOption<_Order>(value: entry, label: _orderNames[entry]!),
          ],
          onChanged: change,
        ),
        _set(
          'Single radios',
          _flow(<Widget>[
            ArcaneRadio(
              label: 'By title',
              selected: order == _Order.title,
              onSelected: () => change(_Order.title),
            ),
            ArcaneRadio(
              label: 'By year',
              selected: order == _Order.year,
              onSelected: () => change(_Order.year),
            ),
            const ArcaneRadio(label: 'Locked', selected: true, disabled: true),
          ]),
        ),
      ]),
    ),
  ),
  GallerySpecimen(
    'choices-cards',
    'Radio cards',
    child: _Live<_Order>(
      _Order.author,
      (_Order order, ValueChanged<_Order> change) => _stack(<Widget>[
        ArcaneRadioGroup<_Order>(
          label: 'Shelf order',
          variant: RadioGroupVariant.cards,
          value: order,
          options: <RadioOption<_Order>>[
            for (final _Order entry in _Order.values)
              RadioOption<_Order>(
                value: entry,
                label: _orderNames[entry]!,
                description: _orderNotes[entry],
                disabled: entry == _Order.year,
              ),
          ],
          onChanged: change,
        ),
        RadioCards<_Order>(
          label: 'Shelf order, compact',
          values: _Order.values,
          labelBuilder: (_Order entry) => _orderNames[entry]!,
          descriptionBuilder: (_Order entry) => _orderNotes[entry]!,
          value: order,
          onChanged: change,
        ),
      ]),
    ),
  ),
  GallerySpecimen(
    'choices-segmented',
    'Segmented',
    child: _Live<int>(
      1,
      (int index, ValueChanged<int> change) => _stack(<Widget>[
        for (final (String name, ComponentSize size)
            in <(String, ComponentSize)>[
              ('Small', ComponentSize.sm),
              ('Medium', ComponentSize.md),
              ('Large', ComponentSize.lg),
            ])
          _set(
            name,
            ArcaneToggleButtonGroup(
              options: const <String>['Day', 'Week', 'Month'],
              selectedIndex: index,
              size: size,
              onChanged: change,
            ),
          ),
        ArcaneRadioGroup<int>(
          label: 'Radio buttons',
          variant: RadioGroupVariant.buttons,
          layout: RadioGroupLayout.horizontal,
          value: index,
          options: const <RadioOption<int>>[
            RadioOption<int>(value: 0, label: 'Day'),
            RadioOption<int>(value: 1, label: 'Week'),
            RadioOption<int>(value: 2, label: 'Month'),
          ],
          onChanged: change,
        ),
      ]),
    ),
  ),
  GallerySpecimen(
    'choices-switch',
    'Switch',
    child: _Live<bool>(
      true,
      (bool on, ValueChanged<bool> change) => _stack(<Widget>[
        for (final (String name, ComponentSize size)
            in <(String, ComponentSize)>[
              ('Small', ComponentSize.sm),
              ('Medium', ComponentSize.md),
              ('Large', ComponentSize.lg),
            ])
          ArcaneToggleSwitch(
            label: name,
            size: size,
            value: on,
            onChanged: change,
          ),
        ArcaneToggleSwitch.success(
          label: 'Success',
          value: on,
          onChanged: change,
        ),
        ArcaneToggleSwitch.warning(
          label: 'Warning',
          value: on,
          onChanged: change,
        ),
        ArcaneToggleSwitch.destructive(
          label: 'Destructive',
          value: on,
          onChanged: change,
        ),
        ArcaneToggleSwitch(
          label: 'Label first',
          labelLeft: true,
          value: on,
          onChanged: change,
        ),
        ArcaneToggleSwitch(
          label: 'Named states',
          states: ('Lent', 'Shelved'),
          value: on,
          onChanged: change,
        ),
        ArcaneToggleSwitch(
          label: 'Invalid',
          invalid: true,
          value: false,
          onChanged: change,
        ),
        const ArcaneToggleSwitch(label: 'Locked', value: true, disabled: true),
        ToggleSwitch(label: 'Plain switch', value: on, onChanged: change),
      ]),
    ),
  ),
  GallerySpecimen(
    'choices-slider',
    'Slider',
    child: _Live<double>(
      42,
      (double value, ValueChanged<double> change) => _stack(<Widget>[
        ArcaneSlider(
          label: 'Text size',
          value: value,
          valueSuffix: '%',
          onChanged: change,
        ),
        for (final (String name, SliderVariant variant, ComponentSize size)
            in <(String, SliderVariant, ComponentSize)>[
              ('Success, small', SliderVariant.success, ComponentSize.sm),
              ('Warning', SliderVariant.warning, ComponentSize.md),
              ('Error, large', SliderVariant.error, ComponentSize.lg),
            ])
          ArcaneSlider(
            label: name,
            value: value,
            variant: variant,
            size: size,
            showBounds: false,
            onChanged: change,
          ),
        const ArcaneSlider(label: 'Locked', value: 30, disabled: true),
        Slider(
          label: 'Plain slider',
          max: 100,
          value: value,
          onChanged: change,
        ),
      ], gap: 20),
    ),
  ),
  GallerySpecimen(
    'choices-range',
    'Range and steps',
    child: _stack(<Widget>[
      _Live<(double, double)>(
        (1815, 1883),
        ((double, double) years, ValueChanged<(double, double)> change) =>
            ArcaneSlider.range(
              label: 'Published',
              min: 1800,
              max: 1900,
              minValue: years.$1,
              maxValue: years.$2,
              onRangeChanged: (double from, double to) => change((from, to)),
            ),
      ),
      _Live<double>(
        3,
        (double hours, ValueChanged<double> change) => ArcaneSlider(
          label: 'Hours a week',
          min: 0,
          max: 6,
          step: 1,
          showSteps: true,
          value: hours,
          onChanged: change,
        ),
      ),
    ], gap: 24),
  ),
  GallerySpecimen(
    'choices-rating',
    'Rating',
    child: _Live<int>(
      3,
      (int rating, ValueChanged<int> change) => _stack(<Widget>[
        RatingStars(
          rating: rating.toDouble(),
          size: 28,
          interactive: true,
          onRatingChanged: change,
        ),
        _set('Read only', RatingStars(rating: rating.toDouble())),
      ]),
    ),
  ),
];
