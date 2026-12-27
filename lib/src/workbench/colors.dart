import 'package:arcane_ui/src/runtime.dart';
import 'package:arcane_ui/src/style_values.dart';
import 'package:arcane_ui/src/widgets.dart';
import 'package:arcane_ui_theme/arcane_ui_theme.dart';
import 'package:meta/meta.dart';

/// One accent on the greys of a light or a dark workbench.
@immutable
class WorkTones {
  /// The ground of the main action, the text on it, and the ground while the
  /// pointer is over it.
  final int fill, onFill, hover;

  /// The ground of a chosen row.
  final int soft;

  /// Links and other words in the accent.
  final int text;

  /// The ring of the keyboard focus and the line under a chosen tab.
  final int line;
  const WorkTones({
    required this.fill,
    this.onFill = 0xffffffff,
    required this.hover,
    required this.soft,
    required this.text,
    required this.line,
  });
}

/// The color that tells one workbench from another.
@immutable
class WorkAccent {
  final WorkTones light, dark;
  const WorkAccent({required this.light, required this.dark});

  static const WorkAccent blue = WorkAccent(
    light: WorkTones(
      fill: 0xff285fc4,
      hover: 0xff1e4fa8,
      soft: 0xffd4e2ff,
      text: 0xff2456a9,
      line: 0xff285fc4,
    ),
    dark: WorkTones(
      fill: 0xff3164c6,
      hover: 0xff2a55a8,
      soft: 0xff293c63,
      text: 0xff8bbaff,
      line: 0xff548af7,
    ),
  );
  static const WorkAccent sky = WorkAccent(
    light: WorkTones(
      fill: 0xff0a6d99,
      hover: 0xff085a7f,
      soft: 0xffcdebfa,
      text: 0xff075a80,
      line: 0xff0a6d99,
    ),
    dark: WorkTones(
      fill: 0xff0e759f,
      hover: 0xff0b6186,
      soft: 0xff184257,
      text: 0xff7dd3fc,
      line: 0xff2ba6dd,
    ),
  );
  static const WorkAccent purple = WorkAccent(
    light: WorkTones(
      fill: 0xff6f42c8,
      hover: 0xff5c34ab,
      soft: 0xffe6dcff,
      text: 0xff5f37b0,
      line: 0xff6f42c8,
    ),
    dark: WorkTones(
      fill: 0xff7a4fd0,
      hover: 0xff6841b5,
      soft: 0xff3b3162,
      text: 0xffc0a8ff,
      line: 0xff9a73f0,
    ),
  );
  static const WorkAccent pink = WorkAccent(
    light: WorkTones(
      fill: 0xffb8326f,
      hover: 0xff9b275c,
      soft: 0xffffdcec,
      text: 0xff9d2a5f,
      line: 0xffb8326f,
    ),
    dark: WorkTones(
      fill: 0xffc13a7c,
      hover: 0xffa42f69,
      soft: 0xff552a42,
      text: 0xffff9fcb,
      line: 0xffe85a9f,
    ),
  );
}

/// The base has these a step too close to each other in the light. A held
/// button may carry words in the color of a tone.
const ({int held, int problem, int success, int warning}) _day = (
  held: 0xffd4d6de,
  problem: 0xffb02323,
  success: 0xff2b663a,
  warning: 0xff7d4f00,
);

ThemePalette _tinted(ThemePalette base, WorkTones tones) => ThemePalette(
  isDark: base.isDark,
  background: base.background,
  backgroundSecondary: base.backgroundSecondary,
  backgroundTertiary: base.backgroundTertiary,
  foreground: base.foreground,
  card: base.card,
  cardForeground: base.cardForeground,
  cardHover: base.cardHover,
  popover: base.popover,
  popoverForeground: base.popoverForeground,
  primary: tones.fill,
  primaryForeground: tones.onFill,
  primaryContainer: tones.soft,
  secondary: base.secondary,
  secondaryForeground: base.secondaryForeground,
  secondaryContainer: base.secondaryContainer,
  accent: base.accent,
  accentForeground: base.accentForeground,
  accentHover: base.isDark ? base.accentHover : _day.held,
  accentContainer: tones.soft,
  muted: base.muted,
  mutedForeground: base.mutedForeground,
  destructive: base.isDark ? base.destructive : _day.problem,
  destructiveForeground: base.destructiveForeground,
  destructiveHover: base.destructiveHover,
  destructiveContainer: base.destructiveContainer,
  success: base.isDark ? base.success : _day.success,
  successForeground: base.successForeground,
  successHover: base.successHover,
  successContainer: base.successContainer,
  warning: base.isDark ? base.warning : _day.warning,
  warningForeground: base.warningForeground,
  warningHover: base.warningHover,
  warningContainer: base.warningContainer,
  info: tones.text,
  infoForeground: base.infoForeground,
  infoHover: tones.text,
  infoContainer: tones.soft,
  border: base.border,
  input: base.input,
  ring: tones.line,
  overlay: base.overlay,
  navbar: base.navbar,
  codeBackground: base.codeBackground,
  textInks: {tones.fill: tones.text},
);

/// The Studio family with rows of 28 pixels and an accent of its own.
///
/// Keep the result in one place. A new theme object builds every widget on
/// screen again, also when its values are the same.
ArcaneTheme workbenchTheme(String name, WorkAccent accent) {
  const ArcaneTheme base = ArcaneTheme.studio;
  return ArcaneTheme(
    name,
    columns: base.columns,
    surfaceStyle: base.surfaceStyle,
    colors: Palette.fromThemePalette(_tinted(base.colors.roles!, accent.light)),
    darkColors: Palette.fromThemePalette(
      _tinted(base.darkColors.roles!, accent.dark),
    ),
    fonts: base.fonts,
    radii: base.radii,
    controls: base.controls,
    motion: base.motion,
    gap: base.gap,
    bodySize: base.bodySize,
    headingSize: base.headingSize,
    targetSize: 28,
  );
}

/// What a message or a mark is about.
enum WorkTone { neutral, accent, success, warning, problem }

/// The colors of a workbench by what they are for.
class WorkColors {
  final ArcaneTheme theme;
  final bool dark;
  final ThemePalette _roles;
  WorkColors._(this.theme, this._roles) : dark = _roles.isDark;

  static final Expando<WorkColors> _known = Expando<WorkColors>();

  /// The colors of [theme], the same object each time.
  factory WorkColors(ArcaneTheme theme) =>
      _known[theme] ??= WorkColors._(theme, theme.colors.roles!);
  factory WorkColors.of(BuildContext context) => WorkColors(context.theme);

  /// The ground of the work itself, and of fields.
  late final Color editor = Color(_roles.background);

  /// Bars, islands and menus.
  late final Color panel = Color(_roles.card);

  /// The side column, around its islands.
  late final Color navigation = Color(_roles.backgroundSecondary);

  /// Every second row of a table.
  late final Color stripe = Color(_roles.backgroundTertiary);

  /// Pictures, code and other content that lies deeper than the page.
  late final Color inset = Color(dark ? 0xff202125 : 0xfffafbfc);
  late final Color ink = Color(_roles.foreground);
  late final Color muted = Color(_roles.mutedForeground);

  /// The main action, and the text on it.
  late final Color accent = Color(_roles.primary);
  late final Color onAccent = Color(_roles.primaryForeground);
  late final Color accentHover = _mix(
    accent,
    const Color(0xff000000),
    dark ? .16 : .18,
  );
  late final Color link = Color(_roles.info);

  /// The keyboard focus, the line under a chosen tab and a dragged edge.
  late final Color ring = Color(_roles.ring);

  /// The outline of a control or an island.
  late final Color border = Color(_roles.border);

  /// A line between two parts.
  late final Color divider = Color(dark ? 0xff383b3f : 0xffdfe3e9);
  late final Color selected = Color(_roles.primaryContainer);
  late final Color hover = Color(_roles.accent);

  /// A tool that is switched on.
  late final Color toggle = Color(_roles.secondary);
  late final Color problem = Color(_roles.destructive);
  late final Color warning = Color(_roles.warning);
  late final Color success = Color(_roles.success);

  /// The page behind a dialog or a drawer.
  late final Color shade = Color(_roles.overlay);

  /// The words and the mark of a tone.
  Color inkOf(WorkTone tone) => switch (tone) {
    WorkTone.neutral => muted,
    WorkTone.accent => link,
    WorkTone.success => success,
    WorkTone.warning => warning,
    WorkTone.problem => problem,
  };

  /// The ground under a message of a tone.
  Color groundOf(WorkTone tone) => Color(switch (tone) {
    WorkTone.neutral => _roles.muted,
    WorkTone.accent => _roles.infoContainer,
    WorkTone.success => _roles.successContainer,
    WorkTone.warning => _roles.warningContainer,
    WorkTone.problem => _roles.destructiveContainer,
  });

  late final List<Color> _nested = <Color>[
    for (final double share in const <double>[.2, .36, .4, .56, .6, .76])
      _mix(stripe, hover, share),
  ];

  /// The ground of a row in a table of settings. Settings that belong to
  /// another one stand out from it by [depth] steps, without a color.
  Color row(int depth, {required bool odd}) => depth == 0
      ? (odd ? stripe : editor)
      : _nested[(depth - 1).clamp(0, 2) * 2 + (odd ? 1 : 0)];
}

Color _mix(Color from, Color to, double share) {
  int channel(int shift) {
    final int a = from.value >> shift & 0xff, b = to.value >> shift & 0xff;
    return (a + (b - a) * share).round() << shift;
  }

  return Color(0xff000000 | channel(16) | channel(8) | channel(0));
}

/// The steps in which a workbench is laid out, in pixels.
abstract final class WorkSize {
  /// The bar over everything, with its line.
  static const double toolbar = 38;

  /// The bar over a part of the work, with its line.
  static const double header = 38;

  /// The bar under everything, with its line.
  static const double footer = 26;

  /// Rows, buttons and fields.
  static const double row = 28;

  /// The height of a [row] and what [grown] makes of it.
  static const Length rowHeight = Length.max([
    Length.px(row),
    Length.rem(row / 16),
  ]);

  /// As high as [size], and higher for a reader with larger letters.
  static Length grown(double size) =>
      Length.max([Length.px(size), Length.rem(size / 16)]);

  /// The space around an island, and between two of them.
  static const double gap = 6;

  /// From the edge of an island to the words in it.
  static const double inset = 12;

  /// Up to this width the side column lies over the work instead of next to
  /// it.
  static const double narrow = 760;
}

/// How the parts of a workbench move. A change of color is immediate, as in a
/// desktop editor. Only what comes and goes takes time.
abstract final class WorkMotion {
  static const Duration quick = Duration(milliseconds: 120);
  static const Duration calm = Duration(milliseconds: 160);
  static const BoxCurve curve = BoxCurve.easeOut;
}
