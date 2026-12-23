import 'dart:math' as math;

import 'package:arcane_ui/arcane_ui.dart';
import 'package:arcane_ui/src/skin.dart';
import 'package:arcane_ui/toggle_face.dart';

/// Measures the Studio parts share. They follow the theme, so the preset is
/// the only place that names a height or a type size.
extension StudioSkin on Skin {
  double get denseText => controls.fontSize;

  /// Hints, counts and captions.
  double get denseNote => controls.fontSize - 1;

  /// Badges and keycaps.
  double get denseTag => controls.fontSize - 2;

  /// Line boxes in whole pixels, so text in a row stays on the pixel grid.
  double get denseLine => (denseText * 1.4).roundToDouble();
  double get denseLeading => denseLine / denseText;

  /// Room beside the text of a row and of a panel.
  double get densePad => math.max(2, controls.paddingX - 2);
  double get denseInset => theme.gap * 1.5;

  /// Room between the icon of a row and its label.
  double get denseGap => 7;

  /// Bar with the title of a dialog or a sheet, above its rule.
  double get denseBar => controls.heightLg + 2;

  /// Row with the editor of a list that is searched in place.
  double get denseSearch => controls.heightLg;

  /// The command palette, its search row and the row of hints under it.
  double get paletteWidth => 576;
  double get paletteSearch => denseBar + 2;
  double get paletteFoot => controls.heightMd + 2;

  /// Least width of a menu.
  double get menuWidth => 180;

  /// Room in rem that keys and values need to stand in two columns.
  double get pairRoom => 28;

  /// Fill of a flat row or tab that is held down. Muted and linked text reads
  /// on it, which the full step of the palette is too dark for in light mode.
  int get denseHeld =>
      PaletteGenerator.blendColors(palette.accentHover, palette.accent, .5);
}

/// A switch that names both of its states and fills the chosen one. Its two
/// halves are equally wide, so it keeps its size when it changes.
class SegmentFace extends Skin {
  final ToggleSwitch toggle;

  /// Whether the switch or the field around it holds a wrong value.
  final bool invalid;
  const SegmentFace._(super.theme, this.toggle, this.invalid);

  /// Null in the families that slide a thumb.
  static SegmentFace? resolve(
    ArcaneTheme theme,
    ToggleSwitch toggle, {
    bool invalid = false,
  }) => ToggleFace.segments(theme)
      ? SegmentFace._(theme, toggle, invalid || toggle.invalid)
      : null;

  double get height =>
      toggle.size.buttonSize.pick(
        controls.heightSm,
        controls.heightMd,
        controls.heightLg,
      ) -
      2;

  /// Least width of a half. A longer name widens both.
  double get halfWidth => toggle.size.buttonSize.pick(42, 50, 58);
  double get stroke => math.max(1, theme.borderWidth);

  /// Room between the edge and the halves.
  double get inset => 1;
  double get radius => cornerSm;
  double get halfRadius => math.max(0, cornerSm - stroke - inset);

  String get font => fonts.controlOrSans;
  double get fontSize => denseNote;
  int weight(bool chosen) => chosen ? 600 : 400;

  int get ground => palette.background;
  int get edge => invalid ? palette.destructive : palette.input;

  /// Edge under the pointer.
  int get hoverEdge => invalid ? edge : palette.ring;

  int fill(bool chosen, {bool hover = false, bool held = false}) => chosen
      ? _tone.fill
      : held
      ? palette.accentHover
      : hover
      ? palette.accent
      : 0;
  int ink(bool chosen) => chosen ? _tone.ink : palette.foreground;

  /// On takes the color of the switch. Off is chosen like any other value.
  ({int fill, int ink}) get _tone {
    final ButtonVariant role = toggle.value
        ? ButtonVariant.values.byName(toggle.color.name)
        : ButtonVariant.primary;
    return (fill: theme.colors.fill(role), ink: theme.colors.foreground(role));
  }
}
