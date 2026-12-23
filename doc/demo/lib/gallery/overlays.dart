part of '../gallery.dart';

List<GallerySpecimen> _overlays() => <GallerySpecimen>[
  GallerySpecimen('overlays-menu', 'Menus', child: const _MenuSpecimen()),
  GallerySpecimen('overlays-dialog', 'Dialogs', child: const _DialogSpecimen()),
  GallerySpecimen(
    'overlays-prompts',
    'Prompt dialogs',
    child: const _PromptSpecimen(),
  ),
  GallerySpecimen(
    'overlays-panels',
    'Sheets and drawers',
    child: const _PanelSpecimen(),
  ),
  GallerySpecimen(
    'overlays-floating',
    'Popover, hover card, tooltip',
    child: const _FloatingSpecimen(),
  ),
  GallerySpecimen('overlays-toast', 'Toasts', child: const _ToastSpecimen()),
  GallerySpecimen(
    'overlays-command',
    'Command palette',
    child: const _CommandSpecimen(),
  ),
];

class _MenuSpecimen extends StatefulWidget {
  const _MenuSpecimen();

  @override
  State<_MenuSpecimen> createState() => _MenuSpecimenState();
}

class _MenuSpecimenState extends State<_MenuSpecimen> {
  String result = 'None';
  String density = 'Cozy';
  bool covers = true;

  void pick(String value) => setState(() => result = value);

  List<ArcaneMenuItem> get _short => <ArcaneMenuItem>[
    MenuItemAction(
      label: 'Edit',
      icon: ArcaneIcon.pencil(),
      onSelect: () => pick('Edit'),
    ),
    MenuItemAction(
      label: 'Copy',
      icon: ArcaneIcon.copy(),
      onSelect: () => pick('Copy'),
    ),
    const MenuItemSeparator(),
    MenuItemAction(
      label: 'Remove',
      icon: ArcaneIcon.trash(),
      destructive: true,
      onSelect: () => pick('Remove'),
    ),
  ];

  List<ArcaneMenuItem> get _full => <ArcaneMenuItem>[
    const MenuItemLabel(label: 'Shelf'),
    MenuItemAction(
      label: 'New shelf',
      icon: ArcaneIcon.plus(),
      shortcut: 'Ctrl+N',
      onSelect: () => pick('New shelf'),
    ),
    MenuItemAction(
      label: 'Sort',
      description: 'Title, author, year',
      onSelect: () => pick('Sort'),
    ),
    const MenuItemAction(label: 'Merge', disabled: true),
    const MenuItemSeparator(),
    MenuItemCheckbox(
      label: 'Show covers',
      checked: covers,
      onChanged: (bool on) => setState(() => covers = on),
    ),
    for (final String name in <String>['Cozy', 'Compact'])
      MenuItemRadio(
        label: name,
        group: 'density',
        value: name,
        selected: density == name,
        onChanged: (String value) => setState(() => density = value),
      ),
    const MenuItemSeparator(),
    MenuItemSubmenu(
      label: 'Export',
      children: <ArcaneMenuItem>[
        for (final String kind in <String>['Markdown', 'CSV'])
          MenuItemAction(label: kind, onSelect: () => pick('Export $kind')),
      ],
    ),
  ];

  @override
  Widget build(BuildContext context) => _stack(<Widget>[
    _flow(<Widget>[
      ArcaneDropdownMenu(
        id: 'gallery-menu',
        trigger: const Text('Shelf options'),
        menuLabel: 'Shelf options',
        items: _full,
      ),
      OutlineButtonMenu(label: 'Outline menu', items: _short),
      TextButtonMenu(items: _short, child: const Text('Text menu')),
      IconButtonMenu(
        icon: ArcaneIcon.settings,
        semanticLabel: 'Icon menu',
        items: _short,
      ),
      PopupMenu(items: _short, child: const Text('Popup menu')),
    ]),
    ArcaneContextMenu(
      id: 'gallery-context',
      items: _short,
      trigger: const Card.outlined(
        fillWidth: true,
        child: Text('Right click or long press'),
      ),
    ),
    Text.bodySmall('Selected: $result'),
  ]);
}

enum _Prompt {
  dialog,
  alert,
  confirm,
  danger,
  text,
  email,
  phrase,
  date,
  range,
  dates,
  time,
}

class _DialogSpecimen extends StatelessWidget {
  const _DialogSpecimen();

  @override
  Widget build(BuildContext context) =>
      _Live<_Prompt?>(null, (_Prompt? open, ValueChanged<_Prompt?> change) {
        void close() => change(null);
        return _stack(<Widget>[
          _flow(<Widget>[
            Button.primary(
              label: 'Open dialog',
              onPressed: () => change(_Prompt.dialog),
            ),
            Button.outline(
              label: 'Open alert',
              onPressed: () => change(_Prompt.alert),
            ),
            Button.outline(
              label: 'Open confirm',
              onPressed: () => change(_Prompt.confirm),
            ),
            Button.destructive(
              label: 'Delete list',
              onPressed: () => change(_Prompt.danger),
            ),
          ]),
          ArcaneDialog(
            isOpen: open == _Prompt.dialog,
            title: 'Edit book',
            onClose: close,
            actions: <Widget>[
              Button.outline(label: 'Cancel', onPressed: close),
              Button.primary(label: 'Save changes', onPressed: close),
            ],
            child: _stack(<Widget>[
              TextInput(
                label: 'Edited title',
                value: 'Walden',
                fullWidth: true,
                onChanged: (String _) {},
              ),
              TextInput(
                label: 'Edited author',
                value: 'Henry David Thoreau',
                fullWidth: true,
                onChanged: (String _) {},
              ),
            ]),
          ),
          ArcaneAlertDialog(
            isOpen: open == _Prompt.alert,
            title: 'Shelf is full',
            message: 'Remove a book before adding another.',
            buttonText: 'Close',
            icon: ArcaneIcon.info(),
            onDismiss: close,
          ),
          ArcaneConfirmDialog(
            isOpen: open == _Prompt.confirm,
            title: 'Archive this list?',
            message: 'Archived lists stay in the library.',
            confirmText: 'Archive',
            onConfirm: close,
            onCancel: close,
          ),
          ArcaneConfirmDialog(
            isOpen: open == _Prompt.danger,
            title: 'Delete this list?',
            message: 'Its five books are removed with it.',
            confirmText: 'Delete',
            destructive: true,
            icon: ArcaneIcon.triangleAlert(),
            onConfirm: close,
            onCancel: close,
          ),
        ]);
      });
}

class _PromptSpecimen extends StatelessWidget {
  const _PromptSpecimen();

  static const Map<_Prompt, String> _names = <_Prompt, String>{
    _Prompt.text: 'Rename list',
    _Prompt.email: 'Send list',
    _Prompt.phrase: 'Type to confirm',
    _Prompt.date: 'Pick a day',
    _Prompt.range: 'Pick a range',
    _Prompt.dates: 'Pick days',
    _Prompt.time: 'Pick a time',
  };

  @override
  Widget build(BuildContext context) =>
      _Live<_Prompt?>(null, (_Prompt? open, ValueChanged<_Prompt?> change) {
        void close() => change(null);
        void done(Object? _) => change(null);
        return _stack(<Widget>[
          _flow(<Widget>[
            for (final MapEntry<_Prompt, String> entry in _names.entries)
              Button.outline(
                label: entry.value,
                onPressed: () => change(entry.key),
              ),
          ]),
          DialogText(
            title: 'Rename list',
            initialValue: 'Summer reading',
            isOpen: open == _Prompt.text,
            onConfirm: done,
            onCancel: close,
          ),
          DialogEmail(
            title: 'Send list',
            isOpen: open == _Prompt.email,
            onConfirm: done,
            onCancel: close,
          ),
          ConfirmText(
            title: 'Delete the archive',
            confirmPhrase: 'delete archive',
            isOpen: open == _Prompt.phrase,
            onConfirm: done,
            onCancel: close,
          ),
          DialogDate(
            title: 'Return day',
            value: DateTime(2026, 4, 24),
            isOpen: open == _Prompt.date,
            onConfirm: done,
            onCancel: close,
          ),
          DialogDateRange(
            title: 'Reading weeks',
            value: DateRange(
              start: DateTime(2026, 4, 6),
              end: DateTime(2026, 4, 17),
            ),
            isOpen: open == _Prompt.range,
            onConfirm: done,
            onCancel: close,
          ),
          DialogDateMulti(
            title: 'Club days',
            values: <DateTime>[DateTime(2026, 4, 7), DateTime(2026, 4, 21)],
            isOpen: open == _Prompt.dates,
            onConfirm: done,
            onCancel: close,
          ),
          DialogTime(
            title: 'Reading time',
            value: const TimeOfDay(hour: 20, minute: 30),
            isOpen: open == _Prompt.time,
            onConfirm: done,
            onCancel: close,
          ),
        ]);
      });
}

enum _Edge { bottom, top, end, left, right, low, actions }

class _PanelSpecimen extends StatelessWidget {
  const _PanelSpecimen();

  static const Map<_Edge, String> _names = <_Edge, String>{
    _Edge.bottom: 'Bottom sheet',
    _Edge.top: 'Top sheet',
    _Edge.end: 'Side sheet',
    _Edge.left: 'Left drawer',
    _Edge.right: 'Right drawer',
    _Edge.low: 'Bottom drawer',
    _Edge.actions: 'Action sheet',
  };

  static Widget _filters(VoidCallback close) => _stack(<Widget>[
    ArcaneCheckbox(label: 'Unread only', checked: true, onChanged: (bool _) {}),
    ArcaneSlider(
      label: 'Longest book',
      min: 10,
      max: 60,
      value: 40,
      valueSuffix: ' chapters',
      onChanged: (double _) {},
    ),
    Button.primary(label: 'Apply filters', onPressed: close),
  ]);

  @override
  Widget build(BuildContext context) =>
      _Live<_Edge?>(null, (_Edge? open, ValueChanged<_Edge?> change) {
        void close() => change(null);
        final Widget filters = _filters(close);
        return _stack(<Widget>[
          _flow(<Widget>[
            for (final MapEntry<_Edge, String> entry in _names.entries)
              Button.outline(
                label: entry.value,
                onPressed: () => change(entry.key),
              ),
          ]),
          ArcaneSheet.bottom(
            isOpen: open == _Edge.bottom,
            title: 'Filters',
            onClose: close,
            child: filters,
          ),
          ArcaneSheet.top(
            isOpen: open == _Edge.top,
            title: 'Filters',
            onClose: close,
            child: filters,
          ),
          ArcaneSheet.end(
            isOpen: open == _Edge.end,
            title: 'Filters',
            onClose: close,
            child: filters,
          ),
          ArcaneDrawer.left(
            isOpen: open == _Edge.left,
            header: const Text.heading3('Filters'),
            onClose: close,
            child: filters,
          ),
          ArcaneDrawer.right(
            isOpen: open == _Edge.right,
            header: const Text.heading3('Filters'),
            onClose: close,
            child: filters,
          ),
          ArcaneDrawer.bottom(
            isOpen: open == _Edge.low,
            header: const Text.heading3('Filters'),
            onClose: close,
            child: filters,
          ),
          ArcaneActionSheet(
            isOpen: open == _Edge.actions,
            title: 'Walden',
            onClose: close,
            actions: <ActionSheetItem>[
              ActionSheetItem(
                label: 'Mark as read',
                trailing: ArcaneIcon.check(),
                onTap: close,
              ),
              ActionSheetItem(
                label: 'Move to shelf',
                trailing: ArcaneIcon.folder(),
                onTap: close,
              ),
              const ActionSheetItem(label: 'Lend', disabled: true),
              ActionSheetItem(
                label: 'Remove book',
                trailing: ArcaneIcon.trash(),
                destructive: true,
                onTap: close,
              ),
            ],
          ),
        ]);
      });
}

class _FloatingSpecimen extends StatelessWidget {
  const _FloatingSpecimen();

  @override
  Widget build(BuildContext context) => _stack(<Widget>[
    _Live<bool>(
      false,
      (bool open, ValueChanged<bool> change) => ArcanePopover(
        id: 'gallery-popover',
        isOpen: open,
        onOpenChange: change,
        trigger: const Text('Open popover'),
        content: _stack(<Widget>[
          const Text.label('Page width'),
          ArcaneToggleGroup(
            ariaLabel: 'Page width',
            value: 'wide',
            items: <ToggleGroupItem>[
              ToggleGroupItem.text('narrow', label: 'Narrow'),
              ToggleGroupItem.text('wide', label: 'Wide'),
            ],
            onChanged: (String? _) => change(false),
          ),
        ]),
      ),
    ),
    ArcaneHoverCard.hovercard(
      id: 'gallery-hovercard',
      trigger: const Text.link('Walden'),
      content: _stack(const <Widget>[
        Text.label('Walden'),
        Text.bodySmall('Henry David Thoreau, 1854'),
      ], gap: 4),
    ),
    _flow(<Widget>[
      for (final (String name, FloatingPosition position)
          in <(String, FloatingPosition)>[
            ('Tooltip above', FloatingPosition.top),
            ('Tooltip below', FloatingPosition.bottom),
            ('Tooltip beside', FloatingPosition.right),
          ])
        ArcaneTooltip(
          text: 'Saved to the reading list',
          position: position,
          child: Button.outline(label: name, onPressed: () {}),
        ),
    ]),
    Tooltip(
      message: 'Eighteen chapters',
      child: Button.ghost(label: 'Plain tooltip', onPressed: () {}),
    ),
  ]);
}

class _ToastSpecimen extends StatefulWidget {
  const _ToastSpecimen();

  @override
  State<_ToastSpecimen> createState() => _ToastSpecimenState();
}

class _ToastSpecimenState extends State<_ToastSpecimen> {
  final ToastManager manager = ToastManager();

  static const Map<ToastVariant, String> _messages = <ToastVariant, String>{
    ToastVariant.info: 'Three books are due this week',
    ToastVariant.success: 'Walden added to the list',
    ToastVariant.warning: 'One book is overdue',
    ToastVariant.error: 'The list was not saved',
    ToastVariant.loading: 'Saving the list',
  };

  @override
  Widget build(BuildContext context) => _stack(<Widget>[
    _flow(<Widget>[
      for (final ToastVariant variant in ToastVariant.values)
        Button.outline(
          label: 'Show ${variant.name}',
          onPressed: () {
            manager.dismiss(variant.name);
            manager.show(
              ToastData(
                id: variant.name,
                message: _messages[variant]!,
                variant: variant,
                action: variant == ToastVariant.error
                    ? ToastAction(
                        label: 'Try again',
                        onPressed: () => manager.dismiss(variant.name),
                      )
                    : null,
              ),
            );
          },
        ),
      Button.ghost(label: 'Clear toasts', onPressed: manager.dismissAll),
    ]),
    ArcaneSonner(manager: manager),
  ]);

  @override
  void dispose() => manager.dispose();
}

class _CommandSpecimen extends StatelessWidget {
  const _CommandSpecimen();

  @override
  Widget build(BuildContext context) => _Live<bool>(
    false,
    (bool open, ValueChanged<bool> show) => _Live<String>('None', (
      String last,
      ValueChanged<String> choose,
    ) {
      CommandItem item(String label, ArcaneGlyph icon, [String? shortcut]) =>
          CommandItem(
            label: label,
            icon: icon,
            shortcut: shortcut,
            onSelect: () => choose(label),
          );
      return _stack(<Widget>[
        Button.outline(
          icon: ArcaneIcon.search(),
          label: 'Open commands',
          onPressed: () => show(true),
        ),
        Text.bodySmall('Last command: $last'),
        ArcaneCommand(
          isOpen: open,
          onClose: () => show(false),
          groups: <CommandGroup>[
            CommandGroup(
              heading: 'Lists',
              items: <CommandItem>[
                item('New list', ArcaneIcon.plus(), 'Ctrl+N'),
                item('Find a book', ArcaneIcon.search(), 'Ctrl+F'),
              ],
            ),
            CommandGroup(
              heading: 'Appearance',
              items: <CommandItem>[
                item('Use light mode', ArcaneIcon.sun()),
                item('Use dark mode', ArcaneIcon.moon()),
                const CommandItem(label: 'Use paper mode', disabled: true),
              ],
            ),
          ],
        ),
      ]);
    }),
  );
}
