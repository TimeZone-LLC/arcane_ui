import 'dart:math' as math;

import 'package:arcane_ui/arcane_ui.dart';
import 'package:arcane_ui/card_face.dart';
import 'package:arcane_ui/neon_face.dart';

/// Splitter visuals are narrower than the accessible pointer target.
class ResizeFace extends CardFace {
  const ResizeFace(super.theme);

  static ResizeFace? resolve(ArcaneTheme theme) =>
      Skin.covers(theme) ? ResizeFace(theme) : null;

  BoxShadow? get panelShadow => brutal ? shadows.single : null;
  double get frame => bold ? 3 : 0;

  /// Whether a grip rides on the line. The pointer finds a Studio line by its
  /// cursor alone.
  bool get gripped => !studio;

  /// Width a mouse can catch the line on. Null leaves the finger target of the
  /// layout.
  double? get target => studio ? 6 : null;
  double get breadth => bold
      ? 14
      : classic
      ? 8
      : 12;
  double get length => switch (style) {
    ButtonStyleId.ascii => 18,
    ButtonStyleId.minimalism => 24,
    ButtonStyleId.win95 => 18,
    ButtonStyleId.neon => 24,
    ButtonStyleId.shadcn => 16,
    ButtonStyleId.neucomic => 24,
    ButtonStyleId.neubrutalism => 32,
    ButtonStyleId.knowledgeBase => 22,
    ButtonStyleId.arcane => 28,
    ButtonStyleId.studio => 0,
  };
  double get stroke => switch (style) {
    ButtonStyleId.studio => 0,
    ButtonStyleId.ascii => 0,
    ButtonStyleId.win95 => 0,
    ButtonStyleId.neucomic => 2,
    ButtonStyleId.neubrutalism => 2,
    _ => 1,
  };
  double get corner => switch (style) {
    ButtonStyleId.neon => 2,
    ButtonStyleId.shadcn => cornerXs,
    ButtonStyleId.neucomic => 2,
    ButtonStyleId.knowledgeBase => 0,
    ButtonStyleId.arcane => cornerXs,
    _ => 0,
  };
  double get spacing => simple ? 1 : 2;
  int get outline => neon ? colors.controlLine : edge;
  int get track => switch (style) {
    ButtonStyleId.neucomic => colors.background,
    ButtonStyleId.win95 => colors.card,
    ButtonStyleId.knowledgeBase => colors.muted,
    ButtonStyleId.shadcn ||
    ButtonStyleId.neubrutalism ||
    ButtonStyleId.arcane ||
    ButtonStyleId.studio => edge,
    _ => 0,
  };

  /// Stroke of the [edge] line that a grip rides on, in place of a filled
  /// track. Ascii dashes it.
  double get rail => ascii
      ? 1.5
      : minimal || neon
      ? 1
      : 0;

  /// Three strokes of a scale cross the rail instead of a grip.
  bool get ticked => minimal;
  int get tick => colors.foreground;

  /// A styled sidebar or split view measures its sized pane against the
  /// whole frame. Its unbounded sibling absorbs the divider width.
  int? sizedPane(ArcaneResizable config) {
    final panels = config.panels;
    if (panels.length != 2) return null;
    final index = panels.first.defaultSize != null ? 0 : 1;
    final other = panels[1 - index];
    if (panels[index].defaultSize == null ||
        other.defaultSize != null ||
        other.minimum != 0 ||
        other.maximum != 100) {
      return null;
    }
    return index;
  }

  /// Line in [outline] on the two long sides of a gutter.
  double get gutterEdge => comic
      ? 2
      : book
      ? 1
      : 0;

  // Keep the full pointer target inside the layout when an end panel closes.
  static double alignment(ResizableLayout layout, int index) {
    if (index == 0 && layout.sizes.first == 0) return -1;
    if (index == layout.sizes.length - 2 && layout.sizes.last == 0) return 1;
    return 0;
  }

  int get fill => switch (style) {
    ButtonStyleId.ascii => colors.background,
    ButtonStyleId.minimalism => 0,
    ButtonStyleId.win95 => 0,
    ButtonStyleId.neon => dark ? colors.accent : colors.popover,
    ButtonStyleId.shadcn => colors.card,
    ButtonStyleId.neucomic => inks.caption,
    ButtonStyleId.neubrutalism => colors.card,
    ButtonStyleId.knowledgeBase => colors.muted,
    ButtonStyleId.arcane => colors.card,
    ButtonStyleId.studio => 0,
  };
  int get dot => switch (style) {
    ButtonStyleId.ascii => colors.primary,
    ButtonStyleId.win95 => edges.shade,
    ButtonStyleId.neucomic => inks.captionInk,
    ButtonStyleId.neubrutalism => edge,
    ButtonStyleId.neon => colors.glow,
    ButtonStyleId.knowledgeBase => colors.primary,
    ButtonStyleId.arcane => colors.mark,
    _ => colors.mutedForeground,
  };

  /// Shadcn separates its panes with a hairline that the grip straddles, and
  /// Studio with nothing but the line.
  double width(ArcaneResizable config) => shadcn || studio
      ? 1
      : math.max(
          math.max(config.handleSize, classic ? 6 : 0),
          config.showGrip ? breadth : 0,
        );
}
