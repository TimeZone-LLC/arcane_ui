import 'dart:math' as math;

import 'package:arcane_ui/src/art.dart';
import 'package:arcane_ui/src/grid.dart';
import 'package:arcane_ui/src/runtime.dart';
import 'package:arcane_ui/src/skin.dart';
import 'package:arcane_ui/src/widgets.dart';
import 'package:arcane_ui_theme/arcane_ui_theme.dart'
    show ArcaneTheme, AsciiAction, ButtonStyleId, ThemePalette;

class AsciiButton extends Button {
  final AsciiAction? appearance;

  /// Playback actions change their label, so they have no pressed state.
  final bool? motionPaused;
  const AsciiButton({
    required this.appearance,
    required super.label,
    this.motionPaused,
    super.variant,
    super.onPressed,
    super.semanticLabel,
    super.fullWidth,
    super.pressed,
    super.href,
    super.disabled,
    super.key,
  });
}

class AsciiSceneSelect extends ArcaneSelect {
  const AsciiSceneSelect({
    bool compact = false,
    required super.options,
    required super.value,
    required super.onChanged,
    required super.ariaLabel,
    super.key,
  }) : super(
         fullWidth: true,
         size: compact ? ComponentSize.sm : ComponentSize.md,
       );
}

/// Motion preferences resolved for an Ascii subtree. Hosts also check the
/// operating system's reduced-motion preference before starting a clock.
typedef AsciiMotionSettings = ({bool enabled, double intensity});

/// Each subtree can have its own animation controls without process globals.
/// The nearest scope wins. The theme can always disable motion.
class AsciiMotionScope extends InheritedWidget {
  final bool enabled;
  final double intensity;
  const AsciiMotionScope({
    this.enabled = true,
    this.intensity = 1,
    required super.child,
    super.key,
  }) : assert(intensity >= .1 && intensity <= 1);

  static AsciiMotionSettings of(BuildContext context) {
    final scope = context
        .dependOnInheritedWidgetOfExactType<AsciiMotionScope>();
    return (
      enabled: !context.theme.reducedMotion && (scope?.enabled ?? true),
      intensity: (scope?.intensity ?? 1.0).clamp(.1, 1.0),
    );
  }

  @override
  bool updateShouldNotify(AsciiMotionScope oldWidget) =>
      oldWidget.enabled != enabled || oldWidget.intensity != intensity;
}

/// Time spent decoding visible text. Hosts supply only active time so an
/// offscreen label resumes where it left off without a burst of missed steps.
class AsciiReveal {
  static const _stepMs = 100;
  double _elapsedMs = 0;
  int get step => (_elapsedMs ~/ _stepMs).clamp(0, 10);
  bool get complete => step == 10;

  /// Remaining animation time. Divide by the current intensity for wall time.
  double get millisecondsUntilStep =>
      complete ? 0 : (step + 1) * _stepMs - _elapsedMs;

  bool advance(double milliseconds, double intensity) {
    if (complete || milliseconds <= 0) return false;
    final before = step;
    _elapsedMs += milliseconds * intensity;
    return before != step;
  }
}

/// Preformatted artwork. Decorative blocks stay out of the accessibility tree.
class AsciiArt extends Widget {
  final String text;
  final String? label;
  final bool heading, clip;
  final AsciiLettering? lettering;
  final int? percent;
  final AsciiPicture? picture;
  final bool showcase;
  final AsciiPalette palette;
  const AsciiArt(
    this.text, {
    this.label,
    this.heading = false,
    this.lettering,
    this.clip = false,
    this.percent,
    this.picture,
    this.showcase = false,
    this.palette = AsciiPalette.deepSpace,
    super.key,
  });

  Iterable<(int, String)> get colors sync* {
    final image = picture;
    if (image == null) return;
    for (final (ink, text) in image.runs) {
      final color = switch (ink) {
        'violet' => palette.violet,
        'amber' => palette.amber,
        'green' => palette.green,
        'coral' => palette.coral,
        'cyan' || 'var(--cyan)' => palette.cyan,
        _ => _rgb(ink),
      };
      yield (color, text);
    }
  }

  int _rgb(String ink) {
    final channels = ink
        .substring(4, ink.length - 1)
        .split(' ')
        .map(int.parse)
        .toList();
    return 0xff000000 | (channels[0] << 16) | (channels[1] << 8) | channels[2];
  }
}

class AsciiImage extends StatelessWidget {
  final AsciiPicture picture;
  final String label;
  final AsciiPalette? palette;

  /// Fit large artwork to the column and the available screen height.
  final bool showcase;
  const AsciiImage(
    this.picture, {
    required this.label,
    this.showcase = false,
    this.palette,
    super.key,
  });
  @override
  Widget build(BuildContext context) => AsciiArt(
    picture.text,
    label: label,
    picture: picture,
    palette: palette ?? AsciiPalette.screen(context.theme),
    showcase: showcase,
  );
}

/// Two display cells per pixel, followed by the half-block stroke below it.
/// Keep the seven-row copyable banner separate from the display lettering.
class AsciiLettering {
  final List<List<String>> rows;
  final List<int> inks;
  final bool showcase;
  int get columns => rows.first.length * 12 - 2;
  double get maximumSize => showcase ? 18.72 : 24;
  double get widthFactor => showcase ? 1.50 : 1.55;
  double get lineHeight => .93;
  const AsciiLettering._(this.rows, this.inks, this.showcase);

  factory AsciiLettering(
    String banner,
    int length,
    AsciiPalette palette, {
    bool showcase = false,
    int? ink,
  }) {
    final lines = banner.split('\n');
    bool lit(int y, int x) =>
        y >= 0 && y < lines.length && x < lines[y].length && lines[y][x] == '█';
    String pixel(int y, int x) => lit(y, x)
        ? '██'
        : lit(y - 1, x)
        ? '▀▀'
        : '  ';
    return AsciiLettering._(
      [
        for (int y = 0; y < 8; y++)
          [
            for (int i = 0; i < length; i++)
              [
                if (i > 0) '  ',
                for (int x = 0; x < 5; x++) pixel(y, i * 6 + x),
              ].join(),
          ],
      ],
      ink != null
          ? [ink]
          : [
              palette.cyan,
              palette.violet,
              palette.coral,
              palette.amber,
              palette.green,
            ],
      showcase,
    );
  }
}

class AsciiHeading extends StatelessWidget {
  final String title;
  final AsciiPalette? palette;
  final bool showcase;
  const AsciiHeading(
    this.title, {
    this.palette,
    this.showcase = false,
    super.key,
  });
  @override
  Widget build(BuildContext context) {
    final banner = asciiBanner(title);
    if (banner == title) return Text.pageTitle(title);
    final ThemePalette? roles = context.theme.colors.roles;
    final AsciiPalette colors =
        palette ??
        (roles?.isDark == true
            ? AsciiPalette.deepSpace
            : AsciiPalette.porcelain);
    final lettering = AsciiLettering(
      banner,
      title.toUpperCase().length,
      colors,
      showcase: showcase,
      // Neon lights a sign in its own accent.
      ink:
          palette == null &&
              context.theme.controls.buttonStyle == ButtonStyleId.neon
          ? roles?.ring
          : null,
    );
    return AsciiArt(
      lettering.rows.map((line) => line.join()).join('\n'),
      label: title,
      heading: true,
      lettering: lettering,
      palette: colors,
    );
  }
}

class AsciiDivider extends StatelessWidget {
  final String pattern;
  const AsciiDivider({this.pattern = '─', super.key});
  @override
  Widget build(BuildContext context) => AsciiArt(pattern * 320, clip: true);
}

enum AsciiFrameStyle {
  corners,
  single,
  heavy,
  dotted,
  diagonal,

  /// The square frame of a text field, with a tick over its first letter.
  field,
}

class AsciiFrame extends Widget {
  final Widget child;
  final AsciiFrameStyle style;
  final double horizontalPadding;
  final double? verticalPadding;
  final Color? cornerColor;
  final ThemePalette? palette;

  /// Decorative text repeated at opposite corners, behind the frame content.
  final String? motif;

  /// Optional second frame. With motion disabled both corners show [motif].
  final String? alternateMotif;

  const AsciiFrame({
    required this.child,
    this.style = AsciiFrameStyle.single,
    this.horizontalPadding = 14,
    this.verticalPadding,
    this.cornerColor,
    this.palette,
    this.motif,
    this.alternateMotif,
    super.key,
  }) : assert(alternateMotif == null || motif != null);

  bool get _closed =>
      style != AsciiFrameStyle.corners && style != AsciiFrameStyle.diagonal;

  /// Whether the sides are drawn from character cells. Closed frames in other
  /// themes are a border with [corners] set inside it.
  bool cells(ArcaneTheme theme) =>
      _closed && Skin.covers(theme) && Skin(theme).ascii;

  double get cornerSize => switch (style) {
    AsciiFrameStyle.single ||
    AsciiFrameStyle.heavy ||
    AsciiFrameStyle.field => 14,
    _ => 16,
  };

  List<String> get corners => switch (style) {
    AsciiFrameStyle.corners => const ['╭', '╮', '╰', '╯'],
    AsciiFrameStyle.heavy => const ['╔', '╗', '╚', '╝'],
    AsciiFrameStyle.dotted => const ['╭── ✧ ', '╮', '╰── +', '╯'],
    AsciiFrameStyle.diagonal => const ['┌──', '', '', '──┘'],
    AsciiFrameStyle.single ||
    AsciiFrameStyle.field => const ['┌', '┐', '└', '┘'],
  };

  /// Horizontal and vertical room between the frame and its content.
  (double, double) insets(ArcaneTheme theme) => switch (style) {
    AsciiFrameStyle.dotted ||
    AsciiFrameStyle.diagonal => (horizontalPadding, horizontalPadding),
    _ when style != AsciiFrameStyle.field && cells(theme) => (
      math.max(12, horizontalPadding),
      math.max(16, verticalPadding ?? 14),
    ),
    _ => (horizontalPadding, verticalPadding ?? 14),
  };
}

class AsciiRadialMeter extends StatelessWidget {
  final double value;
  final String label;

  /// Use the full-size, green meter from the live signal showcase.
  final AsciiPalette? showcasePalette;

  const AsciiRadialMeter(
    this.value, {
    required this.label,
    this.showcasePalette,
    super.key,
  });
  @override
  Widget build(BuildContext context) {
    final fraction = value.clamp(0.0, 1.0);
    final pct = (fraction * 100).round();
    final Skin? skin = Skin.covers(context.theme) ? Skin(context.theme) : null;
    final List<List<String>> rows = skin != null && skin.ascii
        ? _dottedRing(fraction)
        : _blockRing(fraction);
    final text = '$pct%';
    rows[3].setAll(7 - text.length ~/ 2, text.split(''));
    return AsciiArt(
      rows.map((r) => r.join()).join('\n'),
      label: label,
      percent: pct,
      showcase: showcasePalette != null,
      palette: showcasePalette ?? AsciiPalette.deepSpace,
    );
  }
}

/// Fifteen by seven cells of two by four braille dots, a nearly square canvas.
/// The part past [fraction] is a single dot wide.
List<List<String>> _dottedRing(double fraction) {
  const List<List<int>> dots = [
    [0x01, 0x02, 0x04, 0x40],
    [0x08, 0x10, 0x20, 0x80],
  ];
  String cell(int column, int row) {
    int code = 0;
    for (int x = 0; x < 2; x++) {
      for (int y = 0; y < 4; y++) {
        final double dx = column * 2 + x - 14.5;
        final double dy = row * 4 + y - 13.5;
        final double radius = math.sqrt(dx * dx + dy * dy);
        final double turn = (math.atan2(dx, -dy) / (2 * math.pi)) % 1.0;
        final bool lit = turn < fraction
            ? radius > 10 && radius < 14.4
            : radius > 11.6 && radius < 12.5;
        if (lit) code |= dots[x][y];
      }
    }
    return code == 0 ? ' ' : String.fromCharCode(0x2800 + code);
  }

  return [
    for (int row = 0; row < 7; row++)
      [for (int column = 0; column < 15; column++) cell(column, row)],
  ];
}

List<List<String>> _blockRing(double fraction) {
  final List<List<String>> rows = List.generate(7, (_) => List.filled(15, ' '));
  for (int i = 0; i < 32; i++) {
    final double angle = i * math.pi / 16;
    rows[3 - (3 * math.cos(angle)).round()][7 + (7 * math.sin(angle)).round()] =
        i < 32 * fraction ? '█' : '·';
  }
  return rows;
}

class AsciiSignal extends Widget {
  final double Function(double seconds) sample;
  final String label;
  final int columns;
  final List<double> history;

  /// Custom plot presentation. Both hosts still sample only while visible
  /// and pass the current window of values in chronological order.
  final Widget Function(AsciiSignal signal, List<double> values)? plotBuilder;

  const AsciiSignal({
    required this.label,
    required this.sample,
    this.columns = 36,
    this.history = const [],
    this.plotBuilder,
    super.key,
  }) : assert(columns > 0);
}

/// One series per mounted plot. Adapters only advance it while visible.
class SignalSeries {
  final List<double> values;
  double _seconds = 0;
  SignalSeries(AsciiSignal signal)
    : values = [
        for (
          var i = signal.history.length - signal.columns;
          i < signal.history.length;
          i++
        )
          i < 0 ? 0 : signal.history[i].clamp(0.0, 1.0),
      ] {
    advance(signal, 0);
  }
  void advance(AsciiSignal signal, double elapsed) {
    _seconds += elapsed;
    values.add(signal.sample(_seconds).clamp(0.0, 1.0));
    if (values.length > signal.columns) {
      values.removeRange(0, values.length - signal.columns);
    }
  }

  Widget plot(AsciiSignal signal) =>
      signal.plotBuilder?.call(signal, List.unmodifiable(values)) ??
      Wrap(
        spacing: 16,
        runSpacing: 8,
        children: [
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(signal.label),
              AsciiArt(asciiWaveform(values, columns: signal.columns, rows: 5)),
              AsciiArt(asciiSparkline(values)),
            ],
          ),
          AsciiRadialMeter(values.last, label: signal.label),
        ],
      );
}

/// A field retains at most one outgoing frame. Time comes from the host.
class AsciiTransition {
  AsciiSnapshot? previous;
  AsciiEffect? _effect;
  double progress = 1;
  void update(
    AsciiGrid grid,
    AsciiEffect next,
    double elapsedMs, {
    required bool moving,
  }) {
    if (!moving) {
      previous = null;
      progress = 1;
    } else if (_effect != null && _effect != next) {
      previous = grid.snapshot();
      progress = 0;
    } else if (previous != null) {
      progress = (progress + elapsedMs / 340).clamp(0.0, 1.0);
      if (progress >= 1) previous = null;
    }
    _effect = next;
  }
}

/// Sample decorative animation more cheaply under sustained load. A single
/// long frame is common during navigation. Require headroom before increasing
/// detail again so the two resolutions do not alternate frame by frame.
class AsciiSampling {
  int _pressure = 0;
  int _recovery = 0;
  bool get compact => _pressure == 5;

  void record({required bool slow, required bool fast}) {
    if (compact) {
      _recovery = fast && !slow ? _recovery + 1 : 0;
      if (_recovery >= 90) reset();
    } else if (slow) {
      _pressure++;
    } else if (_pressure > 0) {
      _pressure--;
    }
  }

  void reset() {
    _pressure = 0;
    _recovery = 0;
  }
}
