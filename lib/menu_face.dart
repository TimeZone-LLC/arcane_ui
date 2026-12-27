import 'package:arcane_ui/arcane_ui.dart';
import 'package:arcane_ui/src/skin.dart';
import 'package:arcane_ui/studio_face.dart';

export 'package:arcane_ui/src/key_chord.dart' show WorkKeyNames, keysOnDevice;

typedef _TriggerMetrics = ({
  double text,
  double line,
  double height,
  double x,
  double edge,
  double radius,
  double tracking,
  int weight,
});

/// The navigation trigger and the desktop command strip have separate type
/// scales and hit areas even when both open the same menu.
class MenuFace extends Skin {
  final bool nav;
  const MenuFace(super.theme, {this.nav = false});
  ButtonStyleId get id => style;
  bool get modern => simple;

  _TriggerMetrics get _m => switch (style) {
    ButtonStyleId.ascii => (
      text: 16,
      line: 25.6,
      height: 44,
      x: 11.2,
      edge: 0,
      radius: 0,
      tracking: 0,
      weight: 400,
    ),
    ButtonStyleId.minimalism => (
      text: 13,
      line: 20,
      height: 36,
      x: 14,
      edge: 0,
      radius: 0,
      tracking: 0,
      weight: 400,
    ),
    ButtonStyleId.win95 => (
      text: 14,
      line: 16,
      height: 22,
      x: 8,
      edge: 0,
      radius: 0,
      tracking: 0,
      weight: 400,
    ),
    ButtonStyleId.neon => (
      text: 14,
      line: 20,
      height: 30,
      x: 10,
      edge: 0,
      radius: 4,
      tracking: 0,
      weight: 500,
    ),
    ButtonStyleId.shadcn => (
      text: 14,
      line: 20,
      height: 28,
      x: 8,
      edge: 0,
      radius: 6,
      tracking: 0,
      weight: 500,
    ),
    ButtonStyleId.neucomic => (
      text: 15,
      line: 20,
      height: 34,
      x: 12,
      edge: 2,
      radius: 2,
      tracking: .3,
      weight: 700,
    ),
    ButtonStyleId.neubrutalism => (
      text: 15,
      line: 20,
      height: 44,
      x: 16,
      edge: 0,
      radius: 0,
      tracking: 0,
      weight: 700,
    ),
    ButtonStyleId.knowledgeBase => (
      text: 15,
      line: 21,
      height: 30,
      x: 10,
      edge: 0,
      radius: 0,
      tracking: 0,
      weight: 600,
    ),
    ButtonStyleId.arcane => (
      text: controls.fontSize,
      line: controls.fontSize * 1.4,
      height: controls.heightSm,
      x: controls.paddingX * .85,
      edge: 0,
      radius: cornerSm,
      tracking: 0,
      weight: 500,
    ),
    ButtonStyleId.studio => (
      text: denseText,
      line: denseLine,
      height: controls.heightMd,
      x: controls.paddingX,
      edge: 0,
      radius: cornerSm,
      tracking: 0,
      weight: 400,
    ),
  };

  /// NeuComic and Studio letter both triggers alike.
  bool get _text => nav && !comic && !studio;

  /// Neubrutalism draws a navigation trigger like the ghost buttons beside it.
  String get font =>
      _text && !minimal && !brutal ? fonts.sans : fonts.controlOrSans;
  double get size => !_text || minimal || arcane
      ? _m.text
      : brutal
      ? 16
      : book
      ? 15
      : 14;
  double get line => !_text || classic
      ? _m.line
      : switch (style) {
          ButtonStyleId.neubrutalism => 22,
          ButtonStyleId.shadcn => 20,
          _ => 22.4,
        };
  double get height => !_text
      ? _m.height
      : classic
      ? 28
      : line + (brutal ? 26 : 16);
  double get padding => !_text
      ? _m.x
      : switch (style) {
          ButtonStyleId.win95 => 10,
          ButtonStyleId.shadcn => 12,
          ButtonStyleId.neubrutalism => 20,
          _ => 16,
        };
  double get edge => _text ? (brutal ? 3 : 0) : _m.edge;
  double get radius => !_text
      ? _m.radius
      : shadcn
      ? cornerControl
      : cornerSm;

  /// Ink of a navigation trigger at rest.
  int get navInk =>
      shadcn || bold || studio ? theme.colors.ink : theme.colors.muted;

  /// Size of the chevron beside a navigation trigger.
  double get chevron => comic
      ? 20
      : shadcn || brutal || studio
      ? 16
      : 12;
  double get tracking => _text ? 0 : _m.tracking;
  int get weight => _text && !minimal && !classic && !brutal ? 500 : _m.weight;
}
