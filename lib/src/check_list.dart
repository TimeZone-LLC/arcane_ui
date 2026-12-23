import 'package:arcane_ui/src/floating.dart';
import 'package:arcane_ui/src/glyph.dart';
import 'package:arcane_ui/src/icons.dart';
import 'package:arcane_ui/src/runtime.dart';
import 'package:arcane_ui/src/skin.dart';
import 'package:arcane_ui/src/widgets.dart';
import 'package:arcane_ui_theme/arcane_ui_theme.dart';

enum CheckStyle {
  check,
  bullet,
  arrow,
  plus,
  star;

  ArcaneGlyph get glyph => switch (this) {
    check => ArcaneIcon.check(),
    bullet => ArcaneIcon.dot(),
    arrow => ArcaneIcon.arrowRight(),
    plus => ArcaneIcon.plus(),
    star => ArcaneIcon.star(),
  };
}

/// Decorative by default. A feature marker conveys availability even when
/// colors or a strikethrough cannot be seen.
class ListMarker extends Widget {
  final ArcaneGlyph glyph;
  final Color color;
  final double size;
  final String? label;
  final bool circular;

  /// Print the glyph on a square tile of this color, outlined in [line].
  final Color? fill, line;
  const ListMarker({
    required this.glyph,
    required this.color,
    required this.size,
    this.label,
    this.circular = false,
    super.key,
  }) : fill = null,
       line = null,
       assert(size > 0);

  const ListMarker.tile({
    required this.glyph,
    required this.color,
    required this.size,
    required Color this.fill,
    required Color this.line,
    this.label,
    super.key,
  }) : circular = false,
       assert(size > 0);
}

ListMarker _tile(
  ArcaneTheme theme,
  ArcaneGlyph glyph,
  double size, {
  int? fill,
  int? ink,
  String? label,
}) {
  final skin = Skin(theme);
  final p = skin.palette;
  final paint = fill ?? p.primary;
  return ListMarker.tile(
    glyph: glyph,
    label: label,
    size: size,
    fill: Color(paint),
    line: Color(skin.keyInk(paint)),
    color: Color(ink ?? Skin.readable(p.primaryForeground, paint)),
  );
}

bool _penned(ArcaneTheme theme) =>
    theme.controls.buttonStyle == ButtonStyleId.knowledgeBase;

class ArcaneCheckItem extends StatelessWidget {
  final String text;
  final CheckStyle icon;
  final Color? iconColor, textColor;
  final double? fontSize, gap;

  const ArcaneCheckItem({
    required this.text,
    this.icon = CheckStyle.check,
    this.iconColor,
    this.textColor,
    this.fontSize,
    this.gap,
    super.key,
  }) : assert(fontSize == null || fontSize > 0),
       assert(gap == null || gap >= 0);

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final palette = theme.colors;
    final double size =
        fontSize ??
        (theme.controls.buttonStyle == ButtonStyleId.studio
            ? theme.bodySize
            : 14);
    final Text words = Text(
      text,
      style: TextStyle(color: textColor, fontSize: size, height: 1.5),
    );
    return MarkRow(
      room: 4,
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: gap ?? 8,
      mark: Skin.slabs(theme)
          ? _tile(theme, icon.glyph, size * 1.5, fill: iconColor?.value)
          : ListMarker(
              glyph: icon.glyph,
              color: iconColor ?? Color(palette.accentInk),
              size: size * 1.5,
            ),
      // A pen mark stands on a line of the page, and so do its words.
      words: _penned(theme)
          ? words
          : Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [words],
            ),
    );
  }
}

/// An informational list. Its markers are not interactive checkboxes.
class ArcaneCheckList extends Widget {
  final List<String> items;
  final CheckStyle icon;
  final Color? iconColor, textColor;
  final double? fontSize, itemGap, listGap;
  final CrossAxisAlignment? alignItems;

  const ArcaneCheckList({
    required this.items,
    this.icon = CheckStyle.check,
    this.iconColor,
    this.textColor,
    this.fontSize,
    this.itemGap,
    this.listGap,
    this.alignItems,
    super.key,
  }) : assert(fontSize == null || fontSize > 0),
       assert(itemGap == null || itemGap >= 0),
       assert(listGap == null || listGap >= 0);

  Iterable<ArcaneCheckItem> get rows => items.map(
    (text) => ArcaneCheckItem(
      text: text,
      icon: icon,
      iconColor: iconColor,
      textColor: textColor,
      fontSize: fontSize,
      gap: itemGap,
    ),
  );
}

class ArcaneFeatureRow extends StatelessWidget {
  final String feature;
  final bool included, strikethrough, circularIcon;
  final Color? includedColor, excludedColor;
  final String? tooltip;
  final double? iconSize;

  const ArcaneFeatureRow({
    required this.feature,
    this.included = true,
    this.includedColor,
    this.excludedColor,
    this.strikethrough = true,
    this.circularIcon = true,
    this.tooltip,
    this.iconSize,
    super.key,
  }) : assert(iconSize == null || iconSize > 0);

  ArcaneFeatureRow copyWith({
    String? feature,
    bool? included,
    Color? includedColor,
    Color? excludedColor,
    bool? strikethrough,
    bool? circularIcon,
    String? tooltip,
    double? iconSize,
  }) => ArcaneFeatureRow(
    feature: feature ?? this.feature,
    included: included ?? this.included,
    includedColor: includedColor ?? this.includedColor,
    excludedColor: excludedColor ?? this.excludedColor,
    strikethrough: strikethrough ?? this.strikethrough,
    circularIcon: circularIcon ?? this.circularIcon,
    tooltip: tooltip ?? this.tooltip,
    iconSize: iconSize ?? this.iconSize,
    key: key,
  );

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final palette = theme.colors;
    final label = included ? 'Included' : 'Excluded';
    final color = included
        ? includedColor ??
              Color(palette.textInk(palette.fill(ButtonVariant.success)))
        : excludedColor ?? Color(palette.muted);
    final bool penned = _penned(theme);
    final MarkRow row = MarkRow(
      room: 4,
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: penned
          ? CrossAxisAlignment.start
          : CrossAxisAlignment.center,
      mark: Skin.slabs(theme) && circularIcon
          ? _tile(
              theme,
              included ? ArcaneIcon.check() : ArcaneIcon.x(),
              iconSize ?? 20,
              label: label,
              fill: included ? includedColor?.value : theme.colors.roles!.muted,
              ink: included ? null : color.value,
            )
          : ListMarker(
              glyph: included ? ArcaneIcon.check() : ArcaneIcon.x(),
              label: label,
              size: iconSize ?? (penned ? 22 : 18),
              color: color,
              circular: circularIcon && !penned,
            ),
      words: Text(
        feature,
        size: FontSize.sm,
        muted: !included,
        decoration: !included && strikethrough
            ? TextDecoration.lineThrough
            : null,
      ),
    );
    return tooltip == null || tooltip!.isEmpty
        ? row
        : ArcaneTooltip(text: tooltip, child: row);
  }
}
