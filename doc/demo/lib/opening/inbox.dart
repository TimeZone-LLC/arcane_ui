part of '../opening.dart';

enum _SortOrder {
  newest('Newest first'),
  oldest('Oldest first'),
  title('Title');

  final String label;
  const _SortOrder(this.label);
}

typedef _Note = ({String title, String day});

// Oldest first.
const List<_Note> _notes = <_Note>[
  (title: 'Low tide', day: '12 May'),
  (title: 'North ledge', day: '3 June'),
  (title: 'Cormorant nest', day: '21 June'),
];

class _Inbox extends StatefulWidget {
  const _Inbox();

  @override
  State<_Inbox> createState() => _InboxState();
}

class _InboxState extends State<_Inbox> {
  final Set<_Note> _archived = <_Note>{};
  _SortOrder _order = _SortOrder.newest;
  bool _dates = true;

  void _move(_Note note) => setState(() {
    if (!_archived.remove(note)) _archived.add(note);
  });

  List<_Note> _sorted() => switch (_order) {
    _SortOrder.newest => _notes.reversed.toList(),
    _SortOrder.oldest => _notes,
    _SortOrder.title => <_Note>[
      ..._notes,
    ]..sort((_Note a, _Note b) => a.title.compareTo(b.title)),
  };

  Widget _row(_Note note, {required bool archived}) => Row(
    key: ValueKey<_Note>(note),
    spacing: 12,
    children: <Widget>[
      Expanded(child: Text.label(note.title)),
      if (_dates) Text.bodySmall(note.day),
      IconButton(
        icon: archived ? ArcaneIcon.archiveRestore() : ArcaneIcon.archive(),
        semanticLabel:
            '${archived ? 'Move to inbox' : 'Archive'}: ${note.title}',
        onPressed: () => _move(note),
      ),
    ],
  );

  Widget _list({required bool archived}) {
    final List<Widget> rows = <Widget>[
      for (final _Note note in _sorted())
        if (_archived.contains(note) == archived)
          _row(note, archived: archived),
    ];
    return SizedBox(
      height: 148,
      child: rows.isEmpty
          ? const Center(child: Text.bodySmall('No notes yet'))
          : _stack(rows, gap: 8),
    );
  }

  @override
  Widget build(BuildContext context) => _Panels(
    _Panel(<Widget>[
      ArcaneTabs(
        label: 'Notes',
        tabs: <ArcaneTabItem>[
          ArcaneTabItem(label: 'Inbox', content: _list(archived: false)),
          ArcaneTabItem(label: 'Archive', content: _list(archived: true)),
        ],
      ),
    ]),
    _Panel(<Widget>[
      ArcaneRadioGroup<_SortOrder>(
        label: 'Sort order',
        value: _order,
        options: <RadioOption<_SortOrder>>[
          for (final _SortOrder order in _SortOrder.values)
            RadioOption<_SortOrder>(value: order, label: order.label),
        ],
        onChanged: (_SortOrder order) => setState(() => _order = order),
      ),
      ArcaneToggleSwitch(
        label: 'Show dates',
        value: _dates,
        onChanged: (bool on) => setState(() => _dates = on),
      ),
    ]),
  );
}
