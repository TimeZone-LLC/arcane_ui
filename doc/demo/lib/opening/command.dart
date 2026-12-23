part of '../opening.dart';

const Map<String, String> _targets = <String, String>{
  'web': 'Web',
  'android': 'Android',
  'ios': 'iOS',
  'macos': 'macOS',
  'windows': 'Windows',
  'linux': 'Linux',
};

class _Command extends StatefulWidget {
  const _Command();

  @override
  State<_Command> createState() => _CommandState();
}

class _CommandState extends State<_Command> {
  // The rule `arcane create` applies to a new project.
  static final RegExp _allowed = RegExp(r'^[a-z][a-z0-9_]*$');

  String _name = 'field_notes';
  bool _workflow = true;
  Set<String> _chosen = <String>{'web', 'android'};
  bool _copied = false;

  bool get _named => _allowed.hasMatch(_name);

  void _change(VoidCallback update) => setState(() {
    update();
    _copied = false;
  });

  String get _script => <String>[
    'arcane create $_name${_workflow ? ' --ci' : ''}',
    'cd $_name',
    'arcane check',
    if (_chosen.isNotEmpty)
      'arcane build ${_targets.keys.where(_chosen.contains).join(' ')}',
  ].join('\n');

  Future<void> _copy(PlatformServices services) async {
    final Result<void> result = await services.call(Operation.copy, _script);
    if (mounted) setState(() => _copied = result.ok);
  }

  @override
  Widget build(BuildContext context) => _Panels(
    _Panel(<Widget>[
      TextInput(
        label: 'Project name',
        value: _name,
        error: _named ? null : 'Use lowercase letters, digits and underscores',
        fullWidth: true,
        onChanged: (String name) => _change(() => _name = name),
      ),
      ArcaneToggleGroup.multiple(
        ariaLabel: 'Build targets',
        variant: ToggleGroupVariant.outline,
        items: <ToggleGroupItem>[
          for (final MapEntry<String, String> target in _targets.entries)
            ToggleGroupItem.text(target.key, label: target.value),
        ],
        values: _chosen,
        onMultiChanged: (Set<String> next) => _change(() => _chosen = next),
      ),
      ArcaneCheckbox(
        label: 'GitHub Actions workflow',
        checked: _workflow,
        onChanged: (bool on) => _change(() => _workflow = on),
      ),
    ]),
    _Panel(<Widget>[
      const Text.heading3('Terminal'),
      SizedBox(height: 104, child: _Listing(_script)),
      _flow(<Widget>[
        Button.outline(
          label: _copied ? 'Copied' : 'Copy',
          icon: _copied ? ArcaneIcon.check() : ArcaneIcon.copy(),
          disabled: !_named,
          onPressed: () => _copy(context.services),
        ),
      ]),
    ]),
  );
}
