import 'package:arcane_ui/src/runtime.dart';

/// A part of the screen that is built again only when its [inputs] change.
///
/// Whatever [build] shows has to be among the inputs, as a record or as any
/// other value with an equality of its own. A callback in there reads
/// everything else when it runs. Widgets inside still follow their own state
/// and the theme.
class WorkMemo extends StatefulWidget {
  final Object? inputs;
  final Widget Function() builder;
  const WorkMemo({required this.inputs, required this.builder, super.key});

  @override
  State<WorkMemo> createState() => _WorkMemoState();
}

class _WorkMemoState extends State<WorkMemo> {
  Widget? _child;

  @override
  void didUpdateWidget(WorkMemo oldWidget) {
    if (oldWidget.inputs != widget.inputs) _child = null;
  }

  // A host leaves a widget alone that is still the same object.
  @override
  Widget build(BuildContext context) => _child ??= widget.builder();
}
