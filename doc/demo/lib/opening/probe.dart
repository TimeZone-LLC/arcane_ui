part of '../opening.dart';

class _Reorder extends StatefulWidget {
  const _Reorder();

  @override
  State<_Reorder> createState() => _ReorderState();
}

class _ReorderState extends State<_Reorder> {
  final StreamController<String> _events = StreamController<String>();
  bool _changed = false;

  void _record(String event) {
    if (!_events.isClosed) _events.add(event);
  }

  @override
  void dispose() => _events.close();

  @override
  Widget build(BuildContext context) {
    final SystemAppearance system = context.systemAppearance;
    final ArcaneTheme own = context.theme;
    final ArcaneTheme other = own.name == ArcaneTheme.ascii.name
        ? ArcaneTheme.shadcn
        : ArcaneTheme.ascii;
    return _Panels(
      ArcaneThemeProvider(
        theme: _changed ? other : own,
        brightness: context.brightness,
        highContrast: system.highContrast,
        reduceMotion: system.reduceMotion,
        child: _Probes(
          _record,
          onTheme: () => setState(() => _changed = !_changed),
        ),
      ),
      _Log(_events.stream),
    );
  }
}

/// Keeps the order below the theme, so that moving a row leaves the theme alone.
class _Probes extends StatefulWidget {
  final ValueChanged<String> record;
  final VoidCallback onTheme;
  const _Probes(this.record, {required this.onTheme});

  @override
  State<_Probes> createState() => _ProbesState();
}

class _ProbesState extends State<_Probes> {
  List<String> _ids = <String>['A', 'B'];

  @override
  Widget build(BuildContext context) => _Panel(<Widget>[
    const Text.heading3('Probe'),
    _stack(<Widget>[
      for (final String id in _ids)
        _Probe(id, widget.record, key: ValueKey<String>(id)),
    ], gap: 8),
    _flow(<Widget>[
      Button.outline(
        label: 'Reorder',
        onPressed: () => setState(() => _ids = _ids.reversed.toList()),
      ),
      Button.outline(label: 'Change theme', onPressed: widget.onTheme),
    ]),
  ]);
}

/// Counts presses and reports its own lifecycle.
class _Probe extends StatefulWidget {
  final String id;
  final ValueChanged<String> record;
  const _Probe(this.id, this.record, {super.key});

  @override
  State<_Probe> createState() => _ProbeState();
}

class _ProbeState extends State<_Probe> {
  int _count = 0;
  String? _theme;

  @override
  void initState() => widget.record('init ${widget.id}');

  @override
  void didChangeDependencies() {
    final String theme = context.theme.name;
    if (theme == _theme) return;
    _theme = theme;
    widget.record('dependencies ${widget.id}');
  }

  @override
  void dispose() => widget.record('dispose ${widget.id}');

  @override
  Widget build(BuildContext context) => Button.secondary(
    label: '${widget.id} $_count ${context.theme.name}',
    onPressed: () => setState(() => _count++),
  );
}

/// The last events of the probes.
class _Log extends StatefulWidget {
  final Stream<String> events;
  const _Log(this.events);

  @override
  State<_Log> createState() => _LogState();
}

class _LogState extends State<_Log> {
  static const int _lines = 5;
  final List<String> _shown = <String>[];
  late final StreamSubscription<String> _subscription;

  @override
  void initState() => _subscription = widget.events.listen(
    (String event) => setState(() {
      _shown.add(event);
      if (_shown.length > _lines) _shown.removeAt(0);
    }),
  );

  @override
  void dispose() => _subscription.cancel();

  @override
  Widget build(BuildContext context) => _Panel(<Widget>[
    const Text.heading3('Log'),
    SizedBox(height: 120, child: _Listing(_shown.join('\n'))),
  ]);
}
