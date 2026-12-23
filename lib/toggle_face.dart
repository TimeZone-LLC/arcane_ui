import 'dart:math' as math;

import 'package:arcane_ui/arcane_ui.dart';
import 'package:arcane_ui/neon_face.dart';
import 'package:arcane_ui/src/skin.dart';
import 'package:arcane_ui/studio_face.dart';

// Keep the original toggle's state, callbacks, keys and field ownership.
// Other buttons using aria-pressed (for example a pause action) keep their
// ordinary button styles.
Widget renderToggle(StatelessWidget owner, BuildContext context) {
  final theme = context.theme;
  final result = owner.build(context);
  if (!Skin.covers(theme)) return result;
  final skin = Skin(theme);
  final node = result is InheritedWidget ? result.child : result;
  if (owner is ArcaneToggleButton && node is Button) {
    return ArcaneFieldScope.bind(context, owner, ToggleFace(node, theme));
  }
  if (owner is! ArcaneToggleGroup ||
      node is! ControlGroup ||
      node.child is! Wrap) {
    return result;
  }
  final bool outline = owner.variant == ToggleGroupVariant.outline;
  // Shadcn keeps its toggles apart.
  final bool joined = owner.joined && !skin.shadcn;
  // One choice of several reads as a segmented control. Independent switches
  // stay apart, because more than one of them can be on.
  final bool bedded = skin.shadcn
      ? !outline && (owner.joined || owner.type == ToggleGroupType.single)
      : joined && (skin.neon || skin.arcane || skin.studio);
  final gap = bedded
      ? (skin.neon
            ? 3.0
            : skin.shadcn
            ? 2.0
            : 0.0)
      : joined
      ? 0.0
      : switch (skin.style) {
          ButtonStyleId.ascii => 7.70625,
          // Open segments share one rule. Outlined ones stand apart.
          ButtonStyleId.minimalism => outline ? 4.0 : 0.0,
          ButtonStyleId.win95 => 0.0,
          ButtonStyleId.neon => 6.0,
          ButtonStyleId.shadcn => 4.0,
          ButtonStyleId.neucomic => 6.0,
          ButtonStyleId.neubrutalism => 4.0,
          ButtonStyleId.knowledgeBase => 4.0,
          ButtonStyleId.arcane => 4.0,
          ButtonStyleId.studio => 4.0,
        };
  final List<Widget> buttons = (node.child as Wrap).children;
  final Wrap row = Wrap(
    crossAxisAlignment: WrapCrossAlignment.center,
    spacing: gap,
    runSpacing: gap,
    children: [
      for (final (index, item) in buttons.indexed)
        if (item is Button)
          ToggleFace(
            item,
            theme,
            grouped: true,
            joined: joined,
            follows: joined && index > 0 && _active(buttons[index - 1]),
            outline: outline,
            bedded: bedded,
          )
        else
          item,
    ],
  );
  Widget items = row;
  Widget? touch;
  final ToggleFace? first = row.children.whereType<ToggleFace>().firstOrNull;
  if (bedded && first != null) items = ToggleBed(first, child: row);
  if (skin.brutal) {
    final Color edge = Color(skin.outlineInk);
    Container frame(double above) => Container(
      padding: EdgeInsets.symmetric(horizontal: 4, vertical: above),
      decoration: BoxDecoration(
        color: Color(skin.palette.card),
        border: Border.all(color: edge, width: 3),
        boxShadow: [BoxShadow(color: edge, offsetX: 3, offsetY: 3)],
      ),
      child: row,
    );
    final double height = row.children
        .whereType<ToggleFace>()
        .map((ToggleFace item) => item.faceHeight)
        .fold(48, math.min);
    items = frame(4);
    touch = frame(math.max(0, 4 - (48 - height) / 2));
  }
  return ArcaneFieldScope.bind(
    context,
    owner,
    ToggleRow(id: node.id, label: node.label, touch: touch, child: items),
  );
}

/// Track behind a row of joined keys: the tray of the house family, the track
/// of a Shadcn control, the frame of a Studio one or the bed of Neon keys. A
/// host that pads its keys for fingers fits the Neon bed to the painted height
/// of the [face]. The others grow with their keys.
class ToggleBed extends Container {
  final ToggleFace face;
  ToggleBed(this.face, {required super.child})
    : super(
        padding: EdgeInsets.all(face.bedPad),
        decoration: BoxDecoration(
          color: Color(switch (face.style) {
            ButtonStyleId.neon => face.palette.bed,
            ButtonStyleId.shadcn => face.skin.segmentTrack,
            ButtonStyleId.studio => face.palette.background,
            _ => face.palette.muted,
          }),
          border: face.shadcn
              ? null
              : Border.all(
                  color: Color(
                    face.skin.neon
                        ? face.palette.controlLine
                        : face.palette.input,
                  ),
                ),
          borderRadius: face.shadcn ? Radius.md : Radius.sm,
        ),
      );
}

bool _active(Widget item) => item is Button && item.pressed == true;

/// Buttons that keep their own width in a wider column.
class ToggleRow extends ControlGroup {
  const ToggleRow({
    super.id,
    required super.label,
    required super.child,
    this.touch,
  });

  /// The row for a host that pads each item to a 48px target itself.
  final Widget? touch;
}

typedef _ToggleMetrics = ({
  double height,
  double x,
  double text,
  double line,
  double tracking,
  int weight,
});

class ToggleFace extends Button {
  final Skin skin;
  final bool grouped, outline;

  /// Lies on a [ToggleBed].
  final bool bedded;

  /// Shares its side edges, or a [ToggleBed], with the toggles beside it.
  final bool joined;

  /// Stands after the active toggle of a joined row, so the edge between them
  /// belongs to that one.
  final bool follows;
  ToggleFace(
    Button button,
    ArcaneTheme theme, {
    this.grouped = false,
    this.joined = false,
    this.follows = false,
    this.outline = false,
    this.bedded = false,
  }) : skin = Skin(theme),
       super(
         id: button.id,
         key: button.key,
         label: button.label,
         icon: button.icon,
         child: button.child,
         pressed: button.pressed,
         disabled: button.disabled,
         variant: button.variant,
         size: button.size,
         onPressed: button.onPressed,
       );

  /// Whether a switch shows its two states side by side, as a [SegmentFace].
  static bool segments(ArcaneTheme theme) =>
      Skin.covers(theme) && Skin(theme).studio;

  ButtonStyleId get style => skin.style;
  ThemePalette get palette => skin.palette;
  bool get ascii => skin.ascii;
  bool get classic => skin.classic;
  bool get comic => skin.comic;
  bool get brutal => skin.brutal;
  bool get minimal => skin.minimal;
  bool get shadcn => skin.shadcn;
  bool get dark => skin.dark;
  bool get active => pressed == true;

  /// Space between the edge of the bed and its keys.
  double get bedPad => skin.neon
      ? 3
      : skin.studio
      ? 1
      : 2;
  bool get framed => ascii;
  int get edge => active ? skin.keyInk(fill) : skin.outlineInk;
  double get shadow => brutal && !grouped ? 3 : 0;

  /// A toggle that is on stays pushed down into its slab.
  bool get sunk => shadow > 0 && active;

  /// The raised segment and a free switch that is off lie above the page.
  bool get lifted => shadcn && (bedded ? active : !grouped && !active);

  double get factor => switch (size) {
    ButtonSize.small || ButtonSize.iconSm => classic ? 24 / 28 : .875,
    ButtonSize.large || ButtonSize.iconLg => classic ? 34 / 28 : 1.15,
    _ => 1,
  };

  _ToggleMetrics get _m => switch (style) {
    ButtonStyleId.ascii => (
      height: 32,
      x: 6,
      text: 16,
      line: 1.6,
      tracking: 0,
      weight: 400,
    ),
    ButtonStyleId.minimalism => (
      height: 36,
      x: 12,
      text: 13,
      line: 20 / 13,
      tracking: 0,
      weight: active ? 700 : 400,
    ),
    ButtonStyleId.win95 => (
      height: 28,
      x: 12,
      text: 14,
      line: 16 / 14,
      tracking: 0,
      weight: 400,
    ),
    ButtonStyleId.neon => (
      height: 40,
      x: 16,
      text: 14,
      line: 1.4,
      tracking: 0,
      weight: 600,
    ),
    ButtonStyleId.shadcn => (
      height: 36,
      x: 10,
      text: 14,
      line: 20 / 14,
      tracking: 0,
      weight: 500,
    ),
    ButtonStyleId.neucomic => (
      height: grouped ? 40 : 42,
      x: 16,
      text: 15,
      line: 1.3,
      tracking: .3,
      weight: 700,
    ),
    ButtonStyleId.neubrutalism => (
      height: grouped ? 38 : 48,
      x: grouped ? 14 : 18,
      text: 15,
      line: 1.2,
      tracking: 0,
      weight: 700,
    ),
    ButtonStyleId.knowledgeBase => (
      height: 36,
      x: 14,
      text: 15,
      line: 1.4,
      tracking: 0,
      weight: 600,
    ),
    ButtonStyleId.arcane => (
      // The three sizes come from the theme, not from [factor].
      height: _themed / factor,
      x: skin.controls.paddingX,
      text: skin.controls.fontSize / factor,
      line: 1.4,
      tracking: 0,
      weight: 600,
    ),
    ButtonStyleId.studio => (
      height: _themed / factor,
      x: skin.controls.paddingX / factor,
      text: _tool.size / factor,
      line: skin.denseLeading,
      tracking: 0,
      // Keys in one frame keep their weight, so none of them moves.
      weight: joined ? 500 : 400,
    ),
  };

  /// Height the theme sets for this size.
  double get _themed => size.pick(
    skin.controls.heightSm,
    skin.controls.heightMd,
    skin.controls.heightLg,
  );

  /// A Studio toggle is a flat tool that is filled while it is on. In a joined
  /// row the choice takes the primary fill.
  ButtonFace get _tool => skin.theme.buttonFace(
    !active
        ? ButtonVariant.ghost
        : joined
        ? ButtonVariant.primary
        : ButtonVariant.secondary,
    size,
  )!;

  /// Neon keys have an even height, so their lines stay sharp when a key is
  /// centered in its touch target. The other keys fit into their bed.
  double get faceHeight => skin.neon
      ? (factor * _m.height / 2).round() * 2.0
      : factor * _m.height -
            (bedded ? 2 * bedPad + (skin.arcane || skin.studio ? 2 : 0) : 0);
  double get minimum =>
      skin.simple || skin.arcane || skin.studio || grouped && skin.bold
      ? faceHeight
      : 0;
  double get paddingX =>
      classic ? (factor * _m.x).roundToDouble() : factor * _m.x;
  double get fontSize => classic ? _m.text : factor * _m.text;
  double get line => _m.line;
  double get tracking => _m.tracking;
  int get weight => _m.weight;
  String get font => skin.fonts.controlOrSans;

  int get ink => switch (style) {
    ButtonStyleId.ascii =>
      active
          ? palette.background
          : disabled
          ? palette.mutedForeground
          : palette.foreground,
    ButtonStyleId.minimalism =>
      active ? palette.accentForeground : palette.foreground,
    ButtonStyleId.win95 => palette.foreground,
    ButtonStyleId.neon => active ? palette.litInk : palette.foreground,
    ButtonStyleId.shadcn =>
      active || !grouped ? palette.foreground : palette.mutedForeground,
    ButtonStyleId.neucomic => palette.foreground,
    ButtonStyleId.neubrutalism =>
      active ? palette.primaryForeground : palette.foreground,
    ButtonStyleId.knowledgeBase =>
      active ? palette.primaryForeground : palette.foreground,
    ButtonStyleId.arcane =>
      active
          ? palette.inkOn(joined ? palette.card : palette.accent)
          : palette.foreground,
    ButtonStyleId.studio => _tool.ink,
  };

  int get fill => switch (style) {
    // Reverse video marks what is on.
    ButtonStyleId.ascii =>
      !active
          ? 0
          : disabled
          ? palette.mutedForeground
          : palette.secondaryForeground,
    ButtonStyleId.minimalism => active ? palette.accent : 0,
    ButtonStyleId.win95 => palette.card,
    ButtonStyleId.neon =>
      active
          ? palette.lit
          : joined
          ? 0
          : dark
          ? palette.secondary
          : palette.card,
    ButtonStyleId.shadcn =>
      active
          ? bedded
                ? skin.segmentFill
                : palette.accentHover
          : bedded || grouped && !outline
          ? 0
          : dark
          ? PaletteGenerator.blendColors(palette.background, palette.input, .3)
          : palette.background,
    ButtonStyleId.neucomic => active ? skin.inks.tone : palette.card,
    ButtonStyleId.neubrutalism =>
      active
          ? palette.primary
          : grouped
          ? 0
          : palette.card,
    ButtonStyleId.knowledgeBase => active ? palette.primary : palette.popover,
    ButtonStyleId.arcane when joined => active ? palette.card : 0,
    ButtonStyleId.arcane => active ? palette.accent : palette.card,
    ButtonStyleId.studio => _tool.fill,
  };

  /// Fill under the pointer.
  int get hoverFill => skin.neon
      ? palette.touched(fill)
      : active && !skin.arcane && !skin.studio
      ? (skin.book
            ? skin.theme.buttonFace(ButtonVariant.primary, size)!.hoverFill
            : fill)
      : switch (style) {
          ButtonStyleId.ascii => palette.accentContainer,
          ButtonStyleId.minimalism => palette.muted,
          ButtonStyleId.win95 => PaletteGenerator.blendColors(
            0xffffffff,
            fill,
            dark ? .07 : .3,
          ),
          ButtonStyleId.neon => fill,
          ButtonStyleId.shadcn =>
            bedded
                ? Color(skin.segmentFill).withAlpha(128).value
                : palette.accent,
          ButtonStyleId.neucomic => skin.inks.hover,
          ButtonStyleId.neubrutalism => palette.muted,
          ButtonStyleId.knowledgeBase => palette.muted,
          ButtonStyleId.arcane =>
            joined
                ? palette.accent
                : active
                ? palette.accentHover
                : palette.muted,
          ButtonStyleId.studio => _tool.hoverFill,
        };

  /// Fill of a button that is held down.
  int get heldFill => skin.neon
      ? palette.touched(fill, held: true)
      : skin.arcane
      ? palette.accentHover
      : skin.studio
      ? _tool.heldFill
      : hoverFill;

  int get borderInk {
    final loose = !grouped || outline;
    return switch (style) {
      ButtonStyleId.ascii => 0,
      ButtonStyleId.minimalism =>
        !loose
            ? 0
            : active
            ? palette.foreground
            : palette.input,
      ButtonStyleId.win95 => 0,
      ButtonStyleId.neon =>
        active
            ? palette.litLine
            : joined
            ? 0
            : palette.controlLine,
      ButtonStyleId.shadcn =>
        bedded
            ? (active ? skin.segmentEdge : 0)
            : active
            ? palette.ring
            : loose
            ? palette.input
            : 0,
      ButtonStyleId.neucomic => edge,
      ButtonStyleId.neubrutalism => loose || active ? edge : 0,
      ButtonStyleId.knowledgeBase => active ? palette.primary : palette.input,
      ButtonStyleId.arcane =>
        active
            ? palette.mark
            : joined
            ? 0
            : palette.input,
      ButtonStyleId.studio =>
        joined
            ? 0
            : active
            ? palette.ring
            : outline
            ? palette.input
            : 0,
    };
  }

  /// Weight of the rule under a pressed button, and of the hairline the rest of
  /// a joined group stands on.
  double get rule => !minimal
      ? 0
      : active
      ? 3
      : grouped && !outline
      ? 1
      : 0;
  int get ruleInk => active ? palette.foreground : palette.input;

  double get borderSize => switch (style) {
    ButtonStyleId.ascii => 0,
    ButtonStyleId.minimalism => grouped && !outline ? 0 : 1,
    ButtonStyleId.win95 => 0,
    ButtonStyleId.neucomic => 2,
    ButtonStyleId.neubrutalism => 3,
    _ => 1,
  };
  double get corner => switch (style) {
    ButtonStyleId.neucomic => 2,
    ButtonStyleId.neon => joined ? 2 : 4,
    ButtonStyleId.shadcn => skin.cornerControl,
    ButtonStyleId.knowledgeBase => 0,
    ButtonStyleId.arcane || ButtonStyleId.studio =>
      joined ? math.max(0, skin.cornerSm - bedPad - 1) : skin.cornerSm,
    _ => 0,
  };
}
