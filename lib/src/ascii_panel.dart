import 'package:arcane_ui/src/ascii_widgets.dart';
import 'package:arcane_ui/src/components.dart';
import 'package:arcane_ui/src/running_head.dart';
import 'package:arcane_ui/src/runtime.dart';
import 'package:arcane_ui/src/skin.dart';
import 'package:arcane_ui/src/structure.dart';
import 'package:arcane_ui/src/widgets.dart';
import 'package:arcane_ui_theme/arcane_ui_theme.dart';

/// How a bar of the terminal family is ruled off from the page.
enum AsciiBarRule { single, twin, dashed }

/// A row of controls closed by a rule: twin under a title, single under a
/// menu, dashed around tools.
class AsciiBar extends StatelessWidget {
  final Widget child;
  final AsciiBarRule rule;
  const AsciiBar({
    required this.child,
    this.rule = AsciiBarRule.single,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final Color ink = Color(Skin(context.theme).outlineInk);
    final Widget line = rule == AsciiBarRule.dashed
        ? ArcaneSeparator.dashed(color: ink)
        : Container(height: 1, color: ink);
    return Collection(
      gap: 0,
      children: [
        if (rule == AsciiBarRule.dashed) line,
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: WithinHead(child: child),
        ),
        line,
        if (rule == AsciiBarRule.twin) ...[const SizedBox(height: 2), line],
      ],
    );
  }
}

/// The drawn frame of a terminal panel, in the line color of the theme.
Widget asciiPanel(
  ArcaneTheme theme,
  Widget child, {
  double horizontal = 20,
  double vertical = 18,
}) => AsciiFrame(
  horizontalPadding: horizontal,
  verticalPadding: vertical,
  cornerColor: Color(Skin(theme).outlineInk),
  child: child,
);
