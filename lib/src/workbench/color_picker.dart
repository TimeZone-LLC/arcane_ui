import 'package:arcane_ui/src/box_style.dart';
import 'package:arcane_ui/src/page_window.dart';
import 'package:arcane_ui/src/runtime.dart';
import 'package:arcane_ui/src/style_values.dart';
import 'package:arcane_ui/src/styled_box.dart';
import 'package:arcane_ui/src/widgets.dart';
import 'package:arcane_ui/src/workbench/color.dart';
import 'package:arcane_ui/src/workbench/colors.dart';
import 'package:arcane_ui/src/workbench/field_styles.dart';

/// Squares behind a color that lets them through.
const DrawingFill _squares = DrawingFill(
  ['M0 2h4M4 6h4'],
  grid: 8,
  stroke: 4,
  color: Color(0xffb8bcc4),
  place: FillPlace(width: Length.px(8), height: Length.px(8)),
);

/// The ground, the edge and the mark of a color. They are the same in light
/// and dark, since what they have to stand out from is the color itself.
const Color _white = Color(0xffffffff);
const Color _edge = Color(0xff777b86);

/// A color as a picture, for the pictures under and over it.
LinearFill _flat(Color color) =>
    LinearFill(0, [ColorStop(color), ColorStop(color)]);

/// A small square of a color, or an empty one.
class ColorChip extends StatelessWidget {
  final Color? color;
  final double size;
  const ColorChip(this.color, {this.size = 16, super.key});

  static const BoxStyle _box = BoxStyle(
    display: BoxDisplay.block,
    shrink: 0,
    corners: BoxCorners.all(Length.px(3)),
    border: BoxLines.all(BoxLine(1, _edge)),
    overflowX: BoxOverflow.hidden,
    overflowY: BoxOverflow.hidden,
    keepsColors: true,
  );
  static const BoxStyle _empty = BoxStyle(
    border: BoxLines.all(BoxLine(1, _edge, LineStyle.dashed)),
  );

  @override
  Widget build(BuildContext context) => StyledBox(
    tag: BoxTag.span,
    semantics: BoxSemantics.decoration,
    styles: [
      _box,
      if (color == null) _empty,
      BoxStyle(
        width: Length.px(size),
        height: Length.px(size),
        background: color == null ? null : _white,
        fills: switch (color) {
          final Color color => [_flat(color), if (color.alpha < 0xff) _squares],
          null => null,
        },
      ),
    ],
  );
}

/// The way to a color with the pointer and the arrow keys.
class ColorPicker extends StatefulWidget {
  final String id;
  final Color? value;

  /// Where the way begins while there is no [value].
  final Color start;
  final bool alpha;
  final List<WorkSwatch> swatches;
  final WorkColorWords words;
  final ValueChanged<Color?> onChanged;
  final VoidCallback? onSettled;
  const ColorPicker({
    required this.id,
    required this.value,
    required this.start,
    required this.alpha,
    required this.swatches,
    required this.words,
    required this.onChanged,
    this.onSettled,
    super.key,
  });

  @override
  State<ColorPicker> createState() => _ColorPickerState();
}

class _ColorPickerState extends State<ColorPicker> {
  late HueColor _at = HueColor.of(
    widget.value ??
        (widget.alpha ? widget.start : widget.start.withAlpha(0xff)),
  );

  @override
  void didUpdateWidget(ColorPicker oldWidget) {
    final Color? value = widget.value;
    if (value != null && value != _at.color) _at = _at.becomes(value);
  }

  void _set(HueColor next) {
    final Color before = _at.color;
    setState(() => _at = next);
    if (next.color != before || widget.value == null) {
      widget.onChanged(next.color);
    }
  }

  void _choose(Color color) {
    _set(_at.becomes(widget.alpha ? color : color.withAlpha(0xff)));
    widget.onSettled?.call();
  }

  /// Where a pointer is in a box, as shares of its width and height.
  void _point(
    String part,
    PointerSpot spot,
    void Function(double x, double y) onPlace,
  ) {
    final BoxArea? area = PageWindow.of(context).areaOf('${widget.id}-$part');
    if (area == null || area.width == 0) return;
    onPlace(
      ((spot.x - area.left) / area.width).clamp(0, 1),
      ((spot.y - area.top) / area.height).clamp(0, 1),
    );
  }

  /// Follows the pointer in a part, from the press on.
  BoxDrag _drag(String part, void Function(double x, double y) onPlace) =>
      BoxDrag(
        slack: 0,
        onPress: (spot) {
          PageWindow.of(context).focus('${widget.id}-$part', scrolls: false);
          _point(part, spot, onPlace);
        },
        onMove: (spot) => _point(part, spot, onPlace),
        onRelease: (_) => widget.onSettled?.call(),
      );

  /// Ten steps at a time with Shift.
  bool _keys(KeyPress press, bool Function(BoxKey key, int steps) onStep) {
    if (press.control || press.alt || press.meta) return false;
    if (!onStep(press.key, press.shift ? 10 : 1)) return false;
    widget.onSettled?.call();
    return true;
  }

  static double _share(double value, int percent) =>
      ((value * 100).round() + percent).clamp(0, 100) / 100;

  bool _stepArea(BoxKey key, int steps) {
    final double x = _at.saturation, y = _at.brightness;
    final HueColor? next = switch (key) {
      BoxKey.arrowRight => _at.copyWith(saturation: _share(x, steps)),
      BoxKey.arrowLeft => _at.copyWith(saturation: _share(x, -steps)),
      BoxKey.arrowUp => _at.copyWith(brightness: _share(y, steps)),
      BoxKey.arrowDown => _at.copyWith(brightness: _share(y, -steps)),
      BoxKey.home => _at.copyWith(saturation: 0),
      BoxKey.end => _at.copyWith(saturation: 1),
      BoxKey.pageUp => _at.copyWith(brightness: _share(y, 10)),
      BoxKey.pageDown => _at.copyWith(brightness: _share(y, -10)),
      _ => null,
    };
    if (next != null) _set(next);
    return next != null;
  }

  /// The place that a key leads to on a line of [most] steps.
  static int? _stepLine(BoxKey key, int steps, int now, int most) =>
      switch (key) {
        BoxKey.arrowRight || BoxKey.arrowUp => now + steps,
        BoxKey.arrowLeft || BoxKey.arrowDown => now - steps,
        BoxKey.pageUp => now + 10,
        BoxKey.pageDown => now - 10,
        BoxKey.home => 0,
        BoxKey.end => most,
        _ => null,
      }?.clamp(0, most);

  static const BoxStyle _stack = BoxStyle(
    display: BoxDisplay.flex,
    direction: FlexDirection.column,
    rowGap: Length.px(10),
    fontSize: Length.rem(13 / 16),
  );
  static const BoxStyle _plane = BoxStyle(
    position: BoxPosition.relative,
    height: Length.px(136),
    corners: BoxCorners.all(Length.px(3)),
    cursor: BoxCursor.pointer,
    touchPanning: TouchPanning.none,
    textPicking: TextPicking.none,
    keepsColors: true,
    outlineGap: 1,
    on: [BoxOn(FieldStyles.touch, BoxStyle(height: Length.px(200)))],
  );
  static const LinearFill _dark = LinearFill(0, [
    ColorStop(Color(0xff000000)),
    ColorStop(Tint(0x000000, 0)),
  ]);
  static const LinearFill _pale = LinearFill(90, [
    ColorStop(_white),
    ColorStop(Tint(0xffffff, 0)),
  ]);
  static const LinearFill _hues = LinearFill(90, [
    ColorStop(Color(0xffff0000)),
    ColorStop(Color(0xffffff00)),
    ColorStop(Color(0xff00ff00)),
    ColorStop(Color(0xff00ffff)),
    ColorStop(Color(0xff0000ff)),
    ColorStop(Color(0xffff00ff)),
    ColorStop(Color(0xffff0000)),
  ]);

  /// The room for a finger around a line that is easier on the eye.
  static const BoxStyle _line = BoxStyle(
    position: BoxPosition.relative,
    display: BoxDisplay.flex,
    align: BoxAlign.center,
    height: Length.px(16),
    corners: BoxCorners.all(Length.px(3)),
    cursor: BoxCursor.pointer,
    touchPanning: TouchPanning.none,
    textPicking: TextPicking.none,
    outlineGap: 1,
    on: [BoxOn(FieldStyles.touch, BoxStyle(height: Length.px(44)))],
  );
  static const BoxStyle _track = BoxStyle(
    grow: 1,
    height: Length.px(12),
    corners: BoxCorners.all(Length.px(3)),
    keepsColors: true,
    on: [BoxOn(FieldStyles.touch, BoxStyle(height: Length.px(24)))],
  );
  static const BoxStyle _hueTrack = BoxStyle(fills: [_hues]);

  /// The mark at the chosen place. Its two rings show on any color.
  static const BoxStyle _mark = BoxStyle(
    position: BoxPosition.absolute,
    width: Length.px(14),
    height: Length.px(14),
    margin: Insets.only(left: Length.px(-7), top: Length.px(-7)),
    corners: BoxCorners.round,
    border: BoxLines.all(BoxLine(2, _white)),
    shadows: [Shade(Color(0xff33363d), spread: 1)],
    keepsColors: true,
    catchesPointer: false,
  );

  /// Holds the mark at its distance from the left.
  static const BoxStyle _column = BoxStyle(
    position: BoxPosition.absolute,
    top: Length.zero,
    bottom: Length.zero,
    width: Length.zero,
    catchesPointer: false,
  );

  /// Four hundred places are close enough together for the eye. Each one costs
  /// a host a rule, and a drag goes through many.
  static Length _shareOf(double share) =>
      Length.percent((share * 400).round() / 4);

  /// The color shows through the middle of the mark.
  static Widget _markAt(double x, double y) => StyledBox(
    semantics: BoxSemantics.decoration,
    styles: [
      _column,
      BoxStyle(left: _shareOf(x)),
    ],
    children: [
      StyledBox(
        styles: [
          _mark,
          BoxStyle(top: _shareOf(y)),
        ],
      ),
    ],
  );

  Widget _slider({
    required String part,
    required String label,
    required int value,
    required int most,
    required String unit,
    required List<BoxStyle> track,
    required ValueChanged<double> onShare,
  }) => StyledBox(
    id: '${widget.id}-$part',
    tabIndex: 0,
    semantics: BoxSemantics(
      role: BoxRole.slider,
      label: label,
      range: BoxRange(
        value.toDouble(),
        max: most.toDouble(),
        text: '$value$unit',
      ),
    ),
    drag: _drag(part, (x, _) => onShare(x)),
    onKey: (press) => _keys(press, (key, steps) {
      final int? next = _stepLine(key, steps, value, most);
      if (next != null) onShare(next / most);
      return next != null;
    }),
    styles: const [_line],
    children: [
      StyledBox(styles: [_track, ...track]),
      _markAt(value / most, .5),
    ],
  );

  static const BoxStyle _swatchRow = BoxStyle(
    display: BoxDisplay.flex,
    wrap: true,
    columnGap: Length.px(4),
    rowGap: Length.px(4),
  );
  static const BoxStyle _swatch = BoxStyle(
    display: BoxDisplay.flex,
    align: BoxAlign.center,
    justify: BoxAlign.center,
    width: Length.px(24),
    height: Length.px(24),
    corners: BoxCorners.all(Length.px(4)),
    cursor: BoxCursor.pointer,
    on: [
      BoxOn(
        FieldStyles.touch,
        BoxStyle(width: Length.px(44), height: Length.px(44)),
      ),
    ],
  );

  Widget _swatchBox(WorkSwatch swatch, FieldLook look) {
    final bool chosen = widget.value == swatch.color;
    final String code = WorkColor.write(swatch.color);
    final String name = switch (swatch.name) {
      final String name => '$name, $code',
      null => code,
    };
    return StyledBox(
      tag: BoxTag.button,
      title: name,
      semantics: BoxSemantics(label: name, pressed: chosen),
      onTap: () => _choose(swatch.color),
      styles: [_swatch, look.hovered, if (chosen) look.picked],
      children: [ColorChip(swatch.color, size: 18)],
    );
  }

  @override
  Widget build(BuildContext context) {
    final FieldLook look = FieldLook(WorkColors.of(context));
    final WorkColorWords words = widget.words;
    final int saturation = (_at.saturation * 100).round();
    final int brightness = (_at.brightness * 100).round();
    final Color solid = _at.copyWith(alpha: 1).color;
    final Color hue = HueColor(_at.hue.roundToDouble(), 1, 1, 1).color;
    return StyledBox(
      styles: const [_stack],
      children: [
        StyledBox(
          id: '${widget.id}-area',
          tabIndex: 0,
          semantics: BoxSemantics(
            role: BoxRole.slider,
            label: words.area,
            range: BoxRange(
              saturation.toDouble(),
              text: words.place(saturation, brightness),
            ),
          ),
          drag: _drag(
            'area',
            (x, y) => _set(_at.copyWith(saturation: x, brightness: 1 - y)),
          ),
          onKey: (press) => _keys(press, _stepArea),
          styles: [
            _plane,
            BoxStyle(fills: [_dark, _pale, _flat(hue)]),
          ],
          children: [_markAt(_at.saturation, 1 - _at.brightness)],
        ),
        _slider(
          part: 'hue',
          label: words.hue,
          value: _at.hue.round(),
          most: 360,
          unit: '\u00b0',
          track: const [_hueTrack],
          onShare: (share) => _set(_at.copyWith(hue: share * 360)),
        ),
        if (widget.alpha)
          _slider(
            part: 'alpha',
            label: words.alpha,
            value: (_at.alpha * 100).round(),
            most: 100,
            unit: '%',
            track: [
              BoxStyle(
                background: _white,
                fills: [
                  LinearFill(90, [
                    ColorStop(Tint(solid.value & 0xffffff, 0)),
                    ColorStop(solid),
                  ]),
                  _squares,
                ],
              ),
            ],
            onShare: (share) => _set(_at.copyWith(alpha: share)),
          ),
        ColorField(
          value: widget.value,
          label: words.code,
          alpha: widget.alpha,
          words: words,
          onChanged: widget.onChanged,
          onSettled: widget.onSettled,
        ),
        if (widget.swatches.isNotEmpty)
          StyledBox(
            semantics: BoxSemantics(role: BoxRole.group, label: words.swatches),
            styles: const [_swatchRow],
            children: [
              for (final WorkSwatch swatch in widget.swatches)
                _swatchBox(swatch, look),
            ],
          ),
      ],
    );
  }
}
