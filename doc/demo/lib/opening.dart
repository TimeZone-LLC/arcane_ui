import 'dart:async';
import 'dart:convert';

import 'package:arcane_ui/arcane_ui.dart';

part 'opening/command.dart';
part 'opening/inbox.dart';
part 'opening/library.dart';
part 'opening/note.dart';
part 'opening/probe.dart';
part 'opening/services.dart';
part 'opening/themes.dart';

/// The working example at the top of the guide for [package].
Widget opening(String package) => switch (package) {
  'arcane_ui_cli' => const _Command(),
  'arcane_ui_jaspr' => const _NoteEditor(),
  'arcane_ui_flutter' => const _Inbox(),
  'arcane_ui_theme' => const _Themes(),
  'arcane_ui_platform' => const _Services(),
  'arcane_ui_test' => const _Reorder(),
  _ => const _Library(),
};

/// Two cards side by side, or one above the other on a phone.
class _Panels extends StatelessWidget {
  final Widget first, second;
  const _Panels(this.first, this.second);

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 4),
    child: Carpet(minItemWidth: 310, children: <Widget>[first, second]),
  );
}

class _Panel extends StatelessWidget {
  final List<Widget> children;
  const _Panel(this.children);

  @override
  Widget build(BuildContext context) => Card(
    fillWidth: true,
    padding: const EdgeInsets.all(20),
    child: _stack(children),
  );
}

/// Short names with their values at the end of the line.
class _Facts extends StatelessWidget {
  final Map<String, Widget> values;
  const _Facts(this.values);

  @override
  Widget build(BuildContext context) => _stack(<Widget>[
    for (final MapEntry<String, Widget> fact in values.entries)
      Row(
        spacing: 12,
        children: <Widget>[
          Expanded(child: Text.bodySmall(fact.key)),
          fact.value,
        ],
      ),
  ], gap: 10);
}

/// Terminal text that keeps its line breaks.
class _Listing extends StatelessWidget {
  final String text;
  const _Listing(this.text);

  @override
  Widget build(BuildContext context) => Text(
    text,
    family: FontFamily.mono,
    role: TextRole.code,
    style: const TextStyle(fontSize: 13, height: 1.6),
    whiteSpace: WhiteSpace.preWrap,
  );
}

Widget _stack(List<Widget> children, {double gap = 16}) =>
    Collection(gap: gap, children: children);

Widget _flow(List<Widget> children) => Wrap(
  spacing: 8,
  runSpacing: 8,
  crossAxisAlignment: WrapCrossAlignment.center,
  children: children,
);
