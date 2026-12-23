import 'package:arcane_ui/arcane_ui.dart';
import 'package:arcane_ui/neon_face.dart';
import 'package:arcane_ui/src/skin.dart';
import 'package:arcane_ui/studio_face.dart';

typedef _TabMetrics = ({
  double gap,
  double inset,
  double panelGap,
  double frame,
  double frameRadius,
  double text,
  double line,
  int weight,
  double edge,
  double radius,
  double x,
  double height,
});

/// Tab strip metrics shared by the two rendering hosts.
class TabFace extends Skin {
  const TabFace._(super.theme);

  static TabFace? resolve(ArcaneTheme theme) =>
      Skin.covers(theme) ? TabFace._(theme) : null;

  bool get modern => shadcn;

  /// Tabs stand on one rule, and the selected one thickens its part of it.
  bool get ruled => minimal;
  int get rule => palette.input;
  int get ruleOn => palette.foreground;

  _TabMetrics get _m => switch (style) {
    // The selected tab opens a gap in the rule that carries the strip.
    ButtonStyleId.ascii => (
      gap: 0,
      inset: 0,
      panelGap: 16,
      frame: 0,
      frameRadius: 0,
      text: 16,
      line: 24,
      weight: 400,
      edge: 1.5,
      radius: 0,
      x: 19,
      height: 44,
    ),
    ButtonStyleId.minimalism => (
      gap: 0,
      inset: 0,
      panelGap: 16,
      frame: 0,
      frameRadius: 0,
      text: 13,
      line: 20,
      weight: 400,
      edge: 0,
      radius: 0,
      x: 14,
      height: 40,
    ),
    ButtonStyleId.win95 => (
      gap: 0,
      inset: 0,
      panelGap: 0,
      frame: 0,
      frameRadius: 0,
      text: 14,
      line: 16,
      weight: 400,
      edge: 0,
      radius: 0,
      x: 10,
      height: 24,
    ),
    ButtonStyleId.neon => (
      gap: 3,
      inset: 3,
      panelGap: 20,
      frame: 1,
      frameRadius: 4,
      text: 14,
      line: 20,
      weight: 600,
      edge: 1,
      radius: 2,
      x: 16,
      height: 38,
    ),
    ButtonStyleId.shadcn => (
      gap: 2,
      inset: 2,
      panelGap: 12,
      frame: 0,
      frameRadius: cornerMd,
      text: 14,
      line: 20,
      weight: 500,
      edge: 1,
      radius: cornerControl,
      x: 11,
      height: 32,
    ),
    ButtonStyleId.neucomic => (
      gap: 0,
      inset: 0,
      panelGap: 20,
      frame: 0,
      frameRadius: 0,
      text: 15,
      line: 20,
      weight: 700,
      edge: 2,
      radius: 2,
      x: 16,
      height: 44,
    ),
    ButtonStyleId.neubrutalism => (
      gap: 8,
      inset: 0,
      panelGap: 20,
      frame: 0,
      frameRadius: 0,
      text: 15,
      line: 20,
      weight: 700,
      edge: 3,
      radius: 0,
      x: 18,
      height: 44,
    ),
    ButtonStyleId.knowledgeBase => (
      gap: 4,
      inset: 0,
      panelGap: 0,
      frame: 0,
      frameRadius: 0,
      text: 15,
      line: 20,
      weight: 600,
      edge: 1,
      radius: 0,
      x: 16,
      height: 36,
    ),
    ButtonStyleId.arcane => (
      gap: 2,
      inset: 0,
      panelGap: theme.gap,
      frame: 0,
      frameRadius: 0,
      text: controls.fontSize,
      line: controls.fontSize * 1.4,
      weight: 600,
      edge: 0,
      radius: cornerSm,
      x: controls.paddingX,
      height: controls.heightMd,
    ),
    ButtonStyleId.studio => (
      gap: 0,
      inset: 0,
      panelGap: theme.gap,
      frame: 0,
      frameRadius: 0,
      text: denseText,
      line: denseLine,
      weight: 400,
      edge: 0,
      radius: 0,
      x: controls.paddingX + 3,
      height: controls.heightLg + 4,
    ),
  };

  /// Thickness of the bar under the selected tab, which covers the rule the
  /// strip ends in.
  double get marker => arcane
      ? 4
      : studio
      ? 2
      : 0;
  int get markerInk => studio ? palette.ring : palette.mark;

  /// Whether both ends of the bar crumble into pixels. The plain one is as wide
  /// as its tab.
  bool get crumbles => arcane;

  String get font => fonts.controlOrSans;
  double get gap => _m.gap;
  double get inset => _m.inset;
  double get panelGap => _m.panelGap;
  double get frame => _m.frame;
  double get frameRadius => _m.frameRadius;
  double get fontSize => _m.text;
  double get lineHeight => _m.line;
  int weight(bool selected) => selected && minimal ? 700 : _m.weight;

  /// Whether the count after a name is set in quieter figures of its own. The
  /// other families print it as a part of the words.
  bool get tallies => studio;
  int get tallyInk => palette.mutedForeground;
  double get tallySize => denseNote;
  double get tallyGap => 6;
  double get edge => _m.edge;
  double get radius => _m.radius;

  // The selected Win95 tab stands two pixels over its neighbors on each side.
  double horizontal(bool selected) => classic && selected ? _m.x + 2 : _m.x;
  double height(bool selected) => _m.height + rise(selected);

  /// How much taller the selected tab is.
  double rise(bool selected) => !selected
      ? 0
      : switch (style) {
          // The lower two pixels cover the edge of the page.
          ButtonStyleId.win95 => 4,
          ButtonStyleId.neubrutalism => 8,
          // The current index card stands above the ones behind it.
          ButtonStyleId.knowledgeBase => 5,
          _ => 0,
        };

  int get frameFill => switch (style) {
    ButtonStyleId.neon => palette.bed,
    ButtonStyleId.shadcn => segmentTrack,
    ButtonStyleId.studio => palette.card,
    _ => 0,
  };

  int ink(bool selected) => switch (style) {
    ButtonStyleId.ascii => selected ? palette.primary : palette.foreground,
    ButtonStyleId.minimalism =>
      selected ? palette.foreground : palette.mutedForeground,
    ButtonStyleId.win95 => palette.foreground,
    ButtonStyleId.neon => selected ? palette.litInk : palette.mutedForeground,
    ButtonStyleId.shadcn =>
      selected ? palette.foreground : palette.mutedForeground,
    ButtonStyleId.neucomic =>
      selected ? palette.foreground : palette.mutedForeground,
    ButtonStyleId.neubrutalism =>
      selected ? palette.primaryForeground : palette.foreground,
    ButtonStyleId.knowledgeBase =>
      selected ? palette.primary : palette.mutedForeground,
    ButtonStyleId.arcane =>
      selected ? palette.inkOn(palette.background) : palette.mutedForeground,
    ButtonStyleId.studio =>
      selected ? palette.foreground : palette.mutedForeground,
  };

  /// Neon and Studio have faces of their own under the pointer and while held.
  int fill(bool selected, {bool hover = false, bool held = false}) {
    if (!hover && !held) return _fill(selected);
    if (neon) return palette.touched(_fill(selected), held: held);
    return studio && !selected
        ? (held ? denseHeld : palette.accent)
        : _fill(selected);
  }

  int _fill(bool selected) => switch (style) {
    ButtonStyleId.ascii => 0,
    ButtonStyleId.minimalism => 0,
    ButtonStyleId.win95 => palette.card,
    ButtonStyleId.neon => selected ? palette.lit : 0,
    ButtonStyleId.shadcn => selected ? segmentFill : 0,
    ButtonStyleId.neucomic => selected ? inks.tone : 0,
    ButtonStyleId.neubrutalism => selected ? palette.primary : palette.card,
    // Cards behind the current one lie in its shade.
    ButtonStyleId.knowledgeBase =>
      selected
          ? palette.card
          : dark
          ? 0
          : palette.muted,
    ButtonStyleId.arcane => 0,
    // The open document shows the color of the page below the strip.
    ButtonStyleId.studio => selected ? palette.background : 0,
  };

  double get shadowOffset => brutal ? 4 : 2;
  int get shadow => comic ? inks.line : outlineInk;

  int border(bool selected) => switch (style) {
    ButtonStyleId.neon => selected ? palette.litLine : 0,
    ButtonStyleId.shadcn => selected ? segmentEdge : 0,
    ButtonStyleId.neucomic => selected ? inks.line : 0,
    ButtonStyleId.neubrutalism =>
      selected ? keyInk(palette.primary) : outlineInk,
    ButtonStyleId.knowledgeBase => selected ? palette.input : palette.border,
    _ => 0,
  };
}
