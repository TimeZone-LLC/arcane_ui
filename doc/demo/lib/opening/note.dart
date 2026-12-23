part of '../opening.dart';

class _NoteEditor extends StatefulWidget {
  const _NoteEditor();

  @override
  State<_NoteEditor> createState() => _NoteEditorState();
}

class _NoteEditorState extends State<_NoteEditor> {
  static const String _key = 'docs.note';

  String _note =
      '### Low tide\n\n'
      'Two **hermit crabs** under the north ledge.\n\n'
      '- Wind from the west';
  String? _saved;

  @override
  void initState() => _restore(context.services);

  Future<void> _restore(PlatformServices services) async {
    final Result<String?> saved = await services.call(Operation.read, _key);
    final String? note = saved.value;
    if (mounted && note != null) setState(() => _note = _saved = note);
  }

  Future<void> _save(PlatformServices services) async {
    final String note = _note;
    final Result<void> result = await services.call(Operation.write, (
      key: _key,
      value: note,
    ));
    if (mounted && result.ok) setState(() => _saved = note);
  }

  @override
  Widget build(BuildContext context) => _Panels(
    _Panel(<Widget>[
      TextArea(
        label: 'Note',
        rows: 6,
        resize: TextAreaResize.none,
        value: _note,
        onChanged: (String note) => setState(() => _note = note),
      ),
      _flow(<Widget>[
        Button(
          label: _saved == _note ? 'Saved' : 'Save',
          disabled: _saved == _note,
          onPressed: () => _save(context.services),
        ),
        Button.outline(
          label: 'Download',
          icon: ArcaneIcon.download(),
          onPressed: () => context.services.call(
            Operation.save,
            SharedFile.memory(
              'note.md',
              utf8.encode(_note),
              mimeType: 'text/markdown',
            ),
          ),
        ),
      ]),
    ]),
    _Panel(<Widget>[Markdown(_note)]),
  );
}
