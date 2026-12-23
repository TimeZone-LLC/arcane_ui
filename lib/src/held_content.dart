import 'package:arcane_ui/src/runtime.dart';
import 'package:arcane_ui/src/widgets.dart';

/// Keeps [child] and all it holds when a theme or a new width puts other
/// widgets around it. Only one may use a [slot] at a time.
class HeldContent extends Widget {
  final Object slot;
  final Widget child;
  const HeldContent({required this.slot, required this.child, super.key});

  /// Text holds nothing, and its container styles it by its type.
  static Widget wrap(Object slot, Widget child) =>
      child is Text ? child : HeldContent(slot: slot, child: child);

  /// The widget a container lays out when it has [child].
  static Widget? inside(Widget? child) =>
      child is HeldContent ? child.child : child;
}
