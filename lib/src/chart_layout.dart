part of 'package:arcane_ui/src/components.dart';

/// The bar of a chart row, which draws its own frame around it.
class ChartBar extends ProgressBar {
  const ChartBar({
    required super.value,
    required super.label,
    required super.indicatorColor,
    required super.trackColor,
    required super.height,
    super.key,
  });
}

/// Room for the name or the figure of a chart row. It is measured in type, so
/// hosts let it grow with enlarged text.
class ChartColumn extends SizedBox {
  const ChartColumn({required double super.width, required super.child});
}

/// Match the original sheets' row labels, bars and value columns.
Widget _chartLayout(ArcaneChart chart, ArcaneTheme theme) {
  final points = chart.points;
  final values = [
    for (final point in points)
      point.value.isFinite ? point.value.toDouble() : 0.0,
  ];
  final low = values.fold<double>(0, math.min);
  final high = values.fold<double>(0, math.max);
  final peak = math.max(-low, high);
  final face = CardFace(theme);
  final palette = face.palette;
  final ink = Color(palette.foreground);
  final ascii = face.ascii, classic = face.classic, book = face.book;
  final comic = face.comic, brutal = face.brutal, bold = face.bold;
  final outline = Color(face.edge);
  final minimal = face.minimal, studio = face.studio;
  final leading = studio
      ? face.denseLeading
      : comic
      ? 1.5
      : brutal
      ? 1.7
      : classic
      ? 16 / 14
      : 1.6;
  // A dark Win95 primary is as dark as its track, so bars take the accent.
  final fill =
      chart.color ??
      Color(
        studio
            ? palette.ring
            : face.arcane
            ? palette.mark
            : classic && palette.isDark
            ? palette.accent
            : palette.primary,
      );
  final font = minimal || brutal ? face.fonts.controlOrSans : theme.font;
  // Names wrap between words, so their column holds the longest one.
  final int letters = points
      .expand((ArcaneChartPoint point) => point.label.split(RegExp(r'\s+')))
      .fold(0, (int most, String word) => math.max(most, word.length));
  // The typewriter faces set wide letters.
  final double nameWidth = letters * (ascii || minimal ? .61 : .58);
  Widget text(
    String value,
    double size, {
    Color? color,
    FontWeight weight = FontWeight.w400,
    bool end = false,
    bool heading = false,
    bool prose = false,
  }) {
    final typography = TextStyle(
      fontSize: size,
      height: chart.lineHeight ?? leading,
      fontFamily: heading && bold
          ? theme.fonts?.headingOrSans
          : prose && minimal
          ? theme.font
          : font,
      fontWeight: heading && comic ? FontWeight.w400 : weight,
      color: color ?? ink,
      letterSpacing: heading && comic ? .4 : 0,
      tabularFigures: end && (minimal || classic || bold || studio)
          ? true
          : null,
    );
    return Collection(
      children: [
        Text(
          value,
          role: TextRole.paragraph,
          textAlign: end ? TextAlign.end : TextAlign.start,
          style: typography,
        ),
      ],
    );
  }

  Widget row(int i, BoxConstraints bounds) {
    final point = points[i];
    // The terminal marks a negative value with its sign and draws the size.
    final length = ascii ? values[i].abs() : math.max(0.0, values[i]);
    final scale = ascii ? peak : high;
    final fraction = scale == 0 ? 0.0 : length / scale;
    if (ascii) {
      const double gap = 9.6, size = 15;
      final double word = nameWidth * size;
      final double share = math.max(0, bounds.maxWidth - 2 * gap) / 12;
      final Widget label = text(point.label, size);
      return Row(
        spacing: gap,
        children: [
          if (word * bounds.textScale <= share * 3)
            Expanded(flex: 3, child: label)
          else
            ChartColumn(
              width: math.min(word, share * 6 / bounds.textScale),
              child: label,
            ),
          Expanded(
            flex: 7,
            child: ProgressBar(
              value: fraction,
              label: point.label,
              indicatorColor: fill.value,
            ),
          ),
          Expanded(
            flex: 2,
            child: text(
              point.figure,
              15,
              end: true,
              color: Color(palette.warning),
            ),
          ),
        ],
      );
    }
    final size = classic || book || brutal
        ? 14.0
        : comic
        ? 13.0
        : studio
        ? face.denseNote
        : 12.0;
    return Row(
      spacing: bold ? 10 : 8,
      children: [
        ChartColumn(
          width: (nameWidth * size).clamp(80.0, 144.0),
          child: text(
            point.label,
            size,
            color: classic || brutal ? ink : Color(palette.mutedForeground),
            weight: brutal ? FontWeight.w700 : FontWeight.w400,
          ),
        ),
        Expanded(
          child: bold || face.neon
              // The meters of these families bring their own frame.
              ? ProgressBar(
                  value: fraction,
                  label: point.label,
                  indicatorColor: face.neon ? chart.color?.value : fill.value,
                  trackColor: comic ? palette.card : null,
                  height: brutal
                      ? 24
                      : comic
                      ? 18
                      : 14,
                )
              : ChartBar(
                  value: fraction,
                  label: point.label,
                  indicatorColor: fill.value,
                  trackColor: book
                      ? 0
                      : minimal
                      ? palette.border
                      : palette.muted,
                  height: classic
                      ? 14
                      : minimal || book
                      ? 10
                      : 8,
                ),
        ),
        // The numeric face advances by .562em per digit. The simple
        // sheets reserve three digits and the heavy sheets reserve two.
        ChartColumn(
          width: classic
              ? 32
              : size *
                    (brutal
                        ? 2
                        : comic
                        ? 1.125
                        : minimal
                        ? 2.41
                        : 1.685),
          child: text(
            point.figure,
            size,
            end: true,
            weight: classic || brutal ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Collection chartBody(BoxConstraints bounds) => Collection(
    gap: ascii
        ? 8.8
        : classic || studio
        ? 8
        : bold
        ? 14
        : 12,
    children: [
      if (chart.title case final title?)
        text(
          title,
          studio
              ? theme.bodySize
              : classic
              ? 14
              : book
              ? 18
              : brutal
              ? 20
              : minimal
              ? 14
              : comic
              ? 22
              : 16,
          heading: true,
          color: face.simple ? Color(palette.cardForeground) : ink,
          weight: ascii || classic || minimal || brutal
              ? FontWeight.w700
              : FontWeight.w600,
        ),
      if (chart.description case final description?)
        text(
          description,
          studio ? face.denseNote : 14,
          color: Color(palette.mutedForeground),
          prose: true,
        ),
      if (ascii && values.length > 1)
        Collection(
          children: [
            Text(
              asciiWaveform([
                for (final value in values)
                  high == low ? 0 : (value - low) / (high - low),
              ]),
              role: TextRole.paragraph,
              whiteSpace: WhiteSpace.pre,
              selectable: false,
              style: TextStyle(
                fontSize: math.min(21.6, bounds.maxWidth * .054),
                fontFamily: font,
                height: 1,
                color: Color(palette.accentForeground),
              ),
            ),
          ],
        ),
      for (int i = 0; i < points.length; i++) row(i, bounds),
    ],
  );
  // Both ASCII faces are sized relative to the chart, including when the
  // chart sits in a narrow card on a wide screen.
  if (ascii) {
    return LayoutBuilder(builder: (_, bounds) => chartBody(bounds));
  }
  final content = chartBody(const BoxConstraints());
  if (classic) {
    return beveled(
      palette,
      Bevel.well,
      padding: const EdgeInsets.all(10),
      child: content,
    );
  }
  if (comic) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: ComicDecoration.panel(face.inks),
      child: content,
    );
  }
  return Container(
    padding: EdgeInsets.all(
      brutal
          ? 20
          : studio
          ? face.padding
          : 16,
    ),
    decoration: BoxDecoration(
      color: Color(palette.card),
      border: face.ruled
          ? Border.ruled(color: Color(face.head), foot: Color(face.foot))
          : Border.all(color: outline, width: brutal ? 3 : 1),
      borderRadius: face.shadcn || face.neon || book || face.arcane || studio
          ? Radius.md
          : Radius.none,
      boxShadow: brutal
          ? [BoxShadow(color: outline, offsetX: 5, offsetY: 5)]
          : face.shadows,
    ),
    child: content,
  );
}
