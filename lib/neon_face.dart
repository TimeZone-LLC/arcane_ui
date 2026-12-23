import 'package:arcane_ui/src/skin.dart';
import 'package:arcane_ui_theme/arcane_ui_theme.dart';

/// Paints the Neon controls share, all taken from the palette.
extension NeonPaint on ThemePalette {
  /// Accent of an active control, for text as well as edges.
  int get glow => Skin.legible(this, ring, ring & 0xffffff | 0x1f000000);

  /// Boundary of a control at rest.
  int get controlLine => Skin.visible(this, input, [card, background]);

  /// Recessed bed of a row of keys.
  int get bed => isDark
      ? PaletteGenerator.blendColors(0xff000000, background, .45)
      : secondary;

  /// Inside of a field or an empty choice.
  int get well => isDark ? bed : popover;

  /// Fill of a control on [panel] while it is switched on.
  int latched(int panel) => PaletteGenerator.blendColors(ring, panel, .12);

  /// Face, label and edge of a key that is switched on. By day it is dark
  /// glass, as the slot of a live switch is.
  int get lit =>
      isDark ? PaletteGenerator.blendColors(ring, card, .18) : primary;
  int get litInk => isDark ? glow : primaryForeground;
  int get litLine => isDark ? ring : primary;

  /// [fill] of a control under the pointer, or deeper while it is [held].
  int touched(int fill, {bool held = false}) {
    if (fill == primary) {
      return held
          ? PaletteGenerator.blendColors(0xff000000, fill, .2)
          : PaletteGenerator.blendColors(
              isDark ? 0xffffffff : primaryForeground,
              fill,
              isDark ? .3 : .12,
            );
    }
    final double tint = held ? .24 : .1;
    return fill == 0
        ? ring & 0xffffff | (tint * 255).round() << 24
        : PaletteGenerator.blendColors(ring, fill, tint);
  }

  /// Label of a control that is held. [ink] moves toward the page ink until
  /// it reads on the deeper [fill].
  int heldInk(int ink, int fill) =>
      Skin.legible(this, ink, touched(fill, held: true));

  /// Indicator of a key.
  int lamp(bool on) => on
      ? (isDark ? ring : primaryForeground)
      : PaletteGenerator.blendColors(foreground, secondary, .22);
}
