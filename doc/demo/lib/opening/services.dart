part of '../opening.dart';

class _Services extends StatefulWidget {
  const _Services();

  @override
  State<_Services> createState() => _ServicesState();
}

class _ServicesState extends State<_Services> {
  static const String _key = 'docs.chapter';

  String _chapter = 'Maps';
  String _operation = '';
  Result<Object?>? _result;

  @override
  void initState() => _call(context.services, Operation.read, _key);

  Future<void> _call<I, O>(
    PlatformServices services,
    Operation<I, O> operation,
    I input,
  ) async {
    final Result<O> result = await services.call(operation, input);
    if (!mounted) return;
    setState(() {
      _operation = operation.name;
      _result = result;
    });
  }

  @override
  Widget build(BuildContext context) {
    final PlatformServices services = context.services;
    final Result<Object?>? result = _result;
    return _Panels(
      _Panel(<Widget>[
        ArcaneSelect(
          label: 'Chapter',
          value: _chapter,
          fullWidth: true,
          options: <ArcaneSelectOption>[
            for (final String chapter in <String>[
              'Introduction',
              'Maps',
              'Tides',
            ])
              ArcaneSelectOption(label: chapter, value: chapter),
          ],
          onChanged: (String chapter) => setState(() => _chapter = chapter),
        ),
        _flow(<Widget>[
          Button(
            label: 'Write',
            onPressed: () =>
                _call(services, Operation.write, (key: _key, value: _chapter)),
          ),
          Button.outline(
            label: 'Read',
            onPressed: () => _call(services, Operation.read, _key),
          ),
          Button.outline(
            label: 'Secure read',
            onPressed: () => _call(services, Operation.secureRead, _key),
          ),
        ]),
        if (result != null)
          _Facts(<String, Widget>{
            'Operation': Text.label(_operation),
            'Status': Text.label(result.status.name),
            'Value': Text.label('${result.value}'),
          }),
      ]),
      _Panel(<Widget>[
        const Text.heading3('This browser'),
        _Facts(<String, Widget>{
          for (final (String name, bool supported) in <(String, bool)>[
            ('write', services.supports(Operation.write)),
            ('copy', services.supports(Operation.copy)),
            ('photo', services.supports(Operation.photo)),
            ('share', services.supports(Operation.share)),
            ('secureRead', services.supports(Operation.secureRead)),
          ])
            name: supported
                ? const ArcaneStatusBadge.success('Supported')
                : const Badge(label: 'Unavailable'),
        }),
      ]),
    );
  }
}
