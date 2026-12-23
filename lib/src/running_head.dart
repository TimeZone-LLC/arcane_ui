import 'package:arcane_ui/src/components.dart';
import 'package:arcane_ui/src/runtime.dart';
import 'package:arcane_ui/src/widgets.dart';

/// A strip of commands set as the running head of a page, with a thick and a
/// thin rule under it instead of a frame around it.
class RunningHead extends StatelessWidget {
  final EdgeInsets padding;
  final Widget child;
  const RunningHead({required this.padding, required this.child, super.key});

  @override
  Widget build(BuildContext context) {
    final color = Color(context.theme.colors.ink);
    return Collection(
      gap: 0,
      children: [
        Padding(
          padding: padding,
          child: WithinHead(child: child),
        ),
        Container(height: 2, color: color),
        const SizedBox(height: 2),
        Container(height: 1, color: color),
      ],
    );
  }
}

/// Toolbars inside a ruled bar share its rules instead of drawing their own.
class WithinHead extends InheritedWidget {
  const WithinHead({required super.child, super.key});

  static bool of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<WithinHead>() != null;

  @override
  bool updateShouldNotify(WithinHead oldWidget) => false;
}
