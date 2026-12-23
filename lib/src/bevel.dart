import 'package:arcane_ui/src/runtime.dart';
import 'package:arcane_ui/src/widgets.dart';
import 'package:arcane_ui_theme/arcane_ui_theme.dart';

/// The edge styles Windows 95 drew around its surfaces.
enum Bevel {
  /// A panel or a button standing off the page.
  raised,

  /// A list, a chart or a text area below the page.
  well,

  /// A toolbar or a column header, one pixel high.
  band,

  /// A status bar pane, one pixel deep.
  pane;

  List<(int, int)> _rings(ClassicEdges e) => switch (this) {
    raised => <(int, int)>[(e.highlight, e.dark), (e.light, e.shade)],
    well => <(int, int)>[(e.shade, e.highlight), (e.dark, e.light)],
    band => <(int, int)>[(e.highlight, e.shade)],
    pane => <(int, int)>[(e.shade, e.highlight)],
  };
}

/// A number in a sunken window, the way a Win95 panel shows a reading.
Widget readout(ThemePalette palette, Widget figure) => beveled(
  palette,
  Bevel.well,
  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
  child: figure,
);

/// [child] on a [fill] inside whole pixel edges.
Widget beveled(
  ThemePalette palette,
  Bevel bevel, {
  required Widget child,
  int? fill,
  EdgeInsets padding = EdgeInsets.zero,
}) {
  Widget result = Container(
    color: Color(fill ?? (bevel == Bevel.well ? palette.input : palette.card)),
    padding: padding,
    child: child,
  );
  final List<(int, int)> rings = bevel._rings(ClassicEdges.of(palette));
  for (final (int lit, int shaded) in rings.reversed) {
    result = Container(
      color: Color(shaded),
      padding: const EdgeInsets.only(right: 1, bottom: 1),
      child: Container(
        color: Color(lit),
        padding: const EdgeInsets.only(left: 1, top: 1),
        child: result,
      ),
    );
  }
  return result;
}
