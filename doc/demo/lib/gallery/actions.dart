part of '../gallery.dart';

const Map<ButtonVariant, String> _variantNames = <ButtonVariant, String>{
  ButtonVariant.primary: 'Primary',
  ButtonVariant.secondary: 'Secondary',
  ButtonVariant.outline: 'Outline',
  ButtonVariant.ghost: 'Ghost',
  ButtonVariant.destructive: 'Destructive',
  ButtonVariant.link: 'Link',
  ButtonVariant.success: 'Success',
  ButtonVariant.warning: 'Warning',
  ButtonVariant.info: 'Info',
};

List<GallerySpecimen> _actions() => <GallerySpecimen>[
  GallerySpecimen(
    'actions-variants',
    'Button variants',
    child: _Live<String>(
      'Primary',
      (String last, ValueChanged<String> press) => _stack(<Widget>[
        _flow(<Widget>[
          for (final MapEntry<ButtonVariant, String> entry
              in _variantNames.entries)
            Button(
              label: entry.value,
              variant: entry.key,
              onPressed: () => press(entry.value),
            ),
        ]),
        Text.bodySmall('Last pressed: $last'),
      ]),
    ),
  ),
  GallerySpecimen(
    'actions-sizes',
    'Button sizes',
    child: _Live<String>(
      'Medium',
      (String last, ValueChanged<String> press) => _stack(<Widget>[
        for (final ButtonVariant variant in <ButtonVariant>[
          ButtonVariant.primary,
          ButtonVariant.secondary,
          ButtonVariant.outline,
          ButtonVariant.destructive,
        ])
          _flow(<Widget>[
            for (final (String name, ButtonSize size) in <(String, ButtonSize)>[
              ('Small', ButtonSize.small),
              ('Medium', ButtonSize.medium),
              ('Large', ButtonSize.large),
            ])
              Button(
                label: name,
                size: size,
                variant: variant,
                onPressed: () => press(name),
              ),
          ]),
        Text.bodySmall('Last pressed: $last'),
      ]),
    ),
  ),
  GallerySpecimen(
    'actions-icons',
    'Icon buttons',
    child: _Live<bool>(
      false,
      (bool saved, ValueChanged<bool> save) => _stack(<Widget>[
        _flow(<Widget>[
          Button.primary(
            icon: ArcaneIcon.bookmark(),
            label: saved ? 'Saved' : 'Save guide',
            pressed: saved,
            onPressed: () => save(!saved),
          ),
          Button.outline(
            icon: ArcaneIcon.chevronRight(),
            iconPosition: ButtonIconPosition.trailing,
            label: 'Next chapter',
            onPressed: () => save(false),
          ),
        ]),
        _flow(<Widget>[
          IconButton.primary(
            icon: ArcaneIcon.bookmark(),
            tooltip: 'Save',
            onPressed: () => save(true),
          ),
          IconButton.secondary(
            icon: ArcaneIcon.share(),
            tooltip: 'Mark for sharing',
            onPressed: () => save(true),
          ),
          IconButton.outline(
            icon: ArcaneIcon.pencil(),
            tooltip: 'Edit',
            onPressed: () => save(false),
          ),
          IconButton.ghost(
            icon: ArcaneIcon.undo(),
            tooltip: 'Undo',
            onPressed: () => save(false),
          ),
          IconButton.destructive(
            icon: ArcaneIcon.trash(),
            tooltip: 'Remove',
            onPressed: () => save(false),
          ),
        ]),
        _flow(<Widget>[
          for (final (String name, ButtonSize size) in <(String, ButtonSize)>[
            ('Small settings', ButtonSize.iconSmall),
            ('Medium settings', ButtonSize.iconMedium),
            ('Large settings', ButtonSize.iconLarge),
          ])
            Button.outline(
              icon: ArcaneIcon.settings(),
              semanticLabel: name,
              size: size,
              onPressed: () => save(!saved),
            ),
          DeleteIconButton(onPressed: () => save(false)),
          DeleteMenuButton(onPressed: () => save(false)),
        ]),
      ]),
    ),
  ),
  GallerySpecimen(
    'actions-states',
    'Button states',
    child: _stack(<Widget>[
      _set(
        'Disabled',
        _flow(<Widget>[
          for (final MapEntry<ButtonVariant, String> entry
              in _variantNames.entries)
            Button(label: entry.value, variant: entry.key, disabled: true),
        ]),
      ),
      _set(
        'Loading',
        _flow(const <Widget>[
          Button.primary(label: 'Saving', loading: true),
          Button.secondary(label: 'Saving', loading: true),
          Button.outline(label: 'Saving', loading: true),
        ]),
      ),
    ]),
  ),
  GallerySpecimen(
    'actions-width',
    'Full width and truncated',
    child: _Live<int>(
      0,
      (int count, ValueChanged<int> change) => _stack(<Widget>[
        Button.primary(
          label: 'Add a chapter, $count added',
          fullWidth: true,
          onPressed: () => change(count + 1),
        ),
        Button.outline(
          label: 'Reset the number of chapters added from this example',
          fullWidth: true,
          truncate: true,
          onPressed: () => change(0),
        ),
      ]),
    ),
  ),
  GallerySpecimen(
    'actions-links',
    'Links as buttons',
    child: _Live<String>(
      'none',
      (String page, ValueChanged<String> open) => _stack(<Widget>[
        _flow(<Widget>[
          for (final (String label, String route, ButtonVariant variant)
              in <(String, String, ButtonVariant)>[
                ('Theme guide', '#/guides/themes', ButtonVariant.link),
                ('Test guide', '#/guides/testing', ButtonVariant.outline),
              ])
            Button(
              label: label,
              href: route,
              variant: variant,
              onNavigate: (Uri uri) => open(uri.path),
            ),
        ]),
        Text.bodySmall('Route: $page'),
      ]),
    ),
  ),
  GallerySpecimen(
    'actions-groups',
    'Button groups',
    child: _Live<int>(1, (int page, ValueChanged<int> turn) {
      final List<Widget> actions = <Widget>[
        Button.secondary(
          label: 'Back',
          disabled: page == 1,
          onPressed: () => turn(page - 1),
        ),
        Button.primary(label: 'Continue', onPressed: () => turn(page + 1)),
      ];
      return _stack(<Widget>[
        _set('Group', ButtonGroup(children: actions)),
        _set('Vertical group', ButtonGroup(vertical: true, children: actions)),
        _set('Panel', ButtonPanel(children: actions)),
        Text.bodySmall('Chapter $page'),
      ]);
    }),
  ),
  GallerySpecimen('actions-toggles', 'Toggles', child: const _ToggleSpecimen()),
  GallerySpecimen(
    'actions-cycle',
    'Cycle buttons',
    child: _Live<String>(
      'System',
      (String mode, ValueChanged<String> change) => _flow(<Widget>[
        for (final CycleButtonVariant variant in CycleButtonVariant.values)
          ArcaneCycleButton<String>(
            variant: variant,
            value: mode,
            options: <CycleOption<String>>[
              CycleOption<String>(
                value: 'System',
                label: 'System',
                icon: ArcaneIcon.monitor(),
              ),
              CycleOption<String>(
                value: 'Light',
                label: 'Light',
                icon: ArcaneIcon.sun(),
              ),
              CycleOption<String>(
                value: 'Dark',
                label: 'Dark',
                icon: ArcaneIcon.moon(),
              ),
            ],
            onChanged: change,
          ),
      ]),
    ),
  ),
  GallerySpecimen(
    'actions-floating',
    'Floating action',
    child: _Live<int>(
      0,
      (int notes, ValueChanged<int> change) => _stack(<Widget>[
        FabSocket(
          child: Fab(
            icon: ArcaneIcon.plus(),
            label: 'Add note',
            onPressed: () => change(notes + 1),
          ),
        ),
        Text.bodySmall('Notes: $notes'),
      ]),
    ),
  ),
];

class _ToggleSpecimen extends StatelessWidget {
  const _ToggleSpecimen();

  static final List<ToggleGroupItem> _alignments = <ToggleGroupItem>[
    ToggleGroupItem.text('left', label: 'Left'),
    ToggleGroupItem.text('center', label: 'Center'),
    ToggleGroupItem.text('right', label: 'Right'),
  ];

  @override
  Widget build(BuildContext context) => _stack(<Widget>[
    _set(
      'Single toggles',
      _Live<Set<String>>(
        <String>{'Bold'},
        (Set<String> on, ValueChanged<Set<String>> change) => _flow(<Widget>[
          for (final (String name, ArcaneGlyph icon) in <(String, ArcaneGlyph)>[
            ('Bold', ArcaneIcon.bold()),
            ('Italic', ArcaneIcon.italic()),
          ])
            ArcaneToggleButton(
              value: on.contains(name),
              label: name,
              icon: icon,
              onChanged: (bool value) => change(<String>{
                ...on.difference(<String>{name}),
                if (value) name,
              }),
            ),
          const ArcaneToggleButton(
            value: false,
            label: 'Strikethrough',
            disabled: true,
          ),
        ]),
      ),
    ),
    _Live<String>('left', (String value, ValueChanged<String> change) {
      void pick(String? next) {
        if (next != null) change(next);
      }

      return _stack(<Widget>[
        _set(
          'Exclusive group',
          ArcaneToggleGroup(
            ariaLabel: 'Alignment',
            items: _alignments,
            value: value,
            onChanged: pick,
          ),
        ),
        _set(
          'Outline group',
          ArcaneToggleGroup(
            ariaLabel: 'Outlined alignment',
            items: _alignments,
            value: value,
            variant: ToggleGroupVariant.outline,
            onChanged: pick,
          ),
        ),
        for (final (String name, ToggleGroupSize size)
            in <(String, ToggleGroupSize)>[
              ('Small joined group', ToggleGroupSize.sm),
              ('Large joined group', ToggleGroupSize.lg),
            ])
          _set(
            name,
            ArcaneToggleGroup(
              ariaLabel: name,
              items: _alignments,
              value: value,
              size: size,
              joined: true,
              onChanged: pick,
            ),
          ),
        _set(
          'Disabled group',
          ArcaneToggleGroup(
            ariaLabel: 'Disabled alignment',
            items: _alignments,
            value: value,
            disabled: true,
          ),
        ),
      ]);
    }),
    _set(
      'Multiple selection',
      _Live<Set<String>>(
        <String>{'web', 'macos'},
        (Set<String> values, ValueChanged<Set<String>> change) =>
            ArcaneToggleGroup.multiple(
              ariaLabel: 'Targets',
              values: values,
              items: <ToggleGroupItem>[
                ToggleGroupItem.text('web', label: 'Web'),
                ToggleGroupItem.text('ios', label: 'iOS'),
                ToggleGroupItem.text('macos', label: 'macOS'),
              ],
              onMultiChanged: change,
            ),
      ),
    ),
  ]);
}
