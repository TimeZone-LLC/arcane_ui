import 'dart:math' as math;

import 'package:arcane_ui/arcane_ui.dart';
import 'package:arcane_ui/comic_face.dart';
import 'package:arcane_ui/neon_face.dart';
import 'package:arcane_ui/src/bevel.dart';
import 'package:arcane_ui/src/skin.dart';
import 'package:arcane_ui/studio_face.dart';

const _months = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];
const _weekdays = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];

/// The stylesheet composites all seven headings together. This keeps the
/// antialiasing of the text intact before it is blended with the surface.
class CalendarWeekdays extends Row {
  /// Width of the leading column of week numbers, if there is one.
  final double? lead;
  final double opacity;
  const CalendarWeekdays({
    required super.children,
    required super.spacing,
    this.lead,
    this.opacity = .7,
  });
}

/// How the band behind a chosen range meets one side of a day.
enum DayBandEdge {
  /// The range goes on in the next column.
  open,

  /// The week ends inside the range.
  closed,

  /// The range starts or ends on this day.
  middle,
}

/// The band of a range behind one day, from the start of the week to its end.
/// [reach] is how far it runs past an open side to meet the next day.
typedef DayBand = ({DayBandEdge start, DayBandEdge end, double reach});

/// The group around a month and its controls.
class CalendarGroup extends ControlGroup {
  const CalendarGroup({super.id, required super.child})
    : super(label: 'Calendar');
}

/// A dropdown or a dialog already draws the frame and the padding around a
/// month, and caps its width.
class CalendarPopup extends InheritedWidget {
  const CalendarPopup({required super.child});

  /// Room for seven days of 44 pixels and the well that Win95 draws around
  /// them. A popup on a phone gives up its padding for this.
  static const int phoneWidth = 312;

  /// Keeps words off the frame of a popup that a month fills from side to
  /// side.
  static Widget words(
    BuildContext context,
    BoxConstraints bounds,
    Widget child,
  ) {
    final bool full =
        bounds.touch &&
        bounds.maxWidth < phoneWidth + 20 &&
        context.dependOnInheritedWidgetOfExactType<CalendarPopup>() != null;
    return full
        ? Padding(
            padding: EdgeInsets.symmetric(
              horizontal: math.min(10, (phoneWidth + 20 - bounds.maxWidth) / 2),
            ),
            child: child,
          )
        : child;
  }

  /// Whether [content] is a month or lists one among its parts.
  static bool within(Widget? content) => switch (content) {
    CalendarPopup() => true,
    Collection() => content.children.any(within),
    _ => false,
  };

  @override
  bool updateShouldNotify(CalendarPopup oldWidget) => false;
}

/// Both adapters share the same month geometry and date styling. The host
/// supplies interactive button rendering and the calendar owns its state.
class CalendarFace extends Skin {
  const CalendarFace._(super.theme);

  static CalendarFace? resolve(ArcaneTheme theme) =>
      Skin.covers(theme) ? CalendarFace._(theme) : null;

  /// Width of a day under a finger where the phone has no room for 44 pixels.
  /// Its height stays 44. A narrower month scrolls sideways.
  static const double leastDay = 36;

  /// The same beside a column of week numbers.
  static const double leastDayByWeek = 33;

  /// Size of the number of a day in a month of [width] pixels.
  double _daySize(double width) => switch (style) {
    ButtonStyleId.ascii => (width * .044).clamp(13.0, 16.0),
    ButtonStyleId.minimalism => 13,
    ButtonStyleId.win95 || ButtonStyleId.shadcn || ButtonStyleId.neon => 14,
    ButtonStyleId.arcane || ButtonStyleId.studio => controls.fontSize,
    _ => 16,
  };

  /// Room for two digits of [size] pixels with the edge of the chosen day, or
  /// with a gap to the next number.
  double _digits(double size) {
    final double digits = switch (style) {
      ButtonStyleId.ascii ||
      ButtonStyleId.minimalism ||
      ButtonStyleId.neon ||
      ButtonStyleId.win95 => 1.21,
      ButtonStyleId.knowledgeBase => 1.1,
      ButtonStyleId.neubrutalism => 1.26,
      _ => 1.32,
    };
    final double edges = brutal
        ? 6
        : comic
        ? 4
        : 2;
    return size * digits + math.max(edges, size * .14);
  }

  /// How many letters of a weekday of [size] pixels fit in a column of [room]
  /// pixels and leave a gap to the next name.
  int _letters(double size, double room) {
    double name(int letters) => ascii || neon || minimal
        ? .602 * letters
        : const <double>[1.04, 1.7, 2.46][letters - 1];
    // Three families cut the weekdays to two letters.
    for (int n = classic || shadcn || studio ? 2 : 3; n > 1; n--) {
      if (size * name(n) + 4 <= room) return n;
    }
    return 1;
  }

  int get edge => outlineInk;
  double get corner => switch (style) {
    ButtonStyleId.neon => 4,
    ButtonStyleId.shadcn => cornerControl,
    ButtonStyleId.neucomic => 1,
    ButtonStyleId.knowledgeBase => 0,
    ButtonStyleId.arcane || ButtonStyleId.studio => cornerSm,
    _ => 0,
  };
  double get lineHeight => switch (style) {
    ButtonStyleId.win95 => 16 / 14,
    ButtonStyleId.neucomic => 1.5,
    ButtonStyleId.neubrutalism => 1.7,
    ButtonStyleId.knowledgeBase => 1.4,
    ButtonStyleId.arcane => 1.4,
    ButtonStyleId.studio => denseLeading,
    _ => 1.6,
  };

  /// Size of the month arrows.
  (double, double) get nav => switch (style) {
    ButtonStyleId.ascii => (44, 44),
    ButtonStyleId.minimalism => (36, 36),
    ButtonStyleId.win95 => (24, 22),
    ButtonStyleId.neon => (36, 36),
    ButtonStyleId.shadcn => (32, 32),
    ButtonStyleId.neucomic => (32, 36),
    ButtonStyleId.neubrutalism => (40, 40),
    ButtonStyleId.knowledgeBase => (32, 34),
    ButtonStyleId.arcane ||
    ButtonStyleId.studio => (controls.heightSm, controls.heightSm),
  };

  /// Size of the action that returns to the current month.
  (double, double) get todaySize => switch (style) {
    ButtonStyleId.ascii => (94.05, 44),
    ButtonStyleId.minimalism => (60, 36),
    ButtonStyleId.win95 => (64, 24),
    ButtonStyleId.neon => (62, 36),
    ButtonStyleId.shadcn => (60, 32),
    ButtonStyleId.neucomic => (72, 36),
    ButtonStyleId.neubrutalism => (76, 40),
    ButtonStyleId.knowledgeBase => (62, 34),
    ButtonStyleId.arcane => (controls.fontSize * 4.4, controls.heightSm),
    ButtonStyleId.studio => (controls.fontSize * 4, controls.heightSm),
  };

  Widget build({
    required DateTime month,
    required DateTime? today,
    required int firstDay,
    required int offset,
    required bool weekNumbers,
    required bool showToday,
    required VoidCallback? previous,
    required VoidCallback? next,
    required VoidCallback? goToday,
    required String? hint,
    required DateRange? range,
    required Button Function(int) day,
  }) => LayoutBuilder(
    builder: (context, bounds) {
      final popup =
          context.dependOnInheritedWidgetOfExactType<CalendarPopup>() != null;
      final scale = math.max(1.0, bounds.textScale);
      final columns = weekNumbers ? 8 : 7;
      final bool drawn = classic || shadcn || neon || studio;
      final bool phone =
          bounds.touch ||
          bounds.maxWidth < 420 && (!popup || bounds.maxWidth >= 300);
      final bool framed = !ascii && !classic && !popup;
      // Each side of the two Win95 bevels, with the padding inside it.
      final double well = phone ? 2 : 3;
      final double rim = phone ? 2 : 4;
      final double line = framed
          ? (bold
                ? 3
                : minimal
                ? 0
                : 1)
          : classic
          ? (popup ? well : rim + well)
          : 0;
      final preferred = switch (style) {
        _ when ascii || phone && bounds.maxWidth < 420 => 384.0,
        _ when phone => 352.0,
        ButtonStyleId.win95 => 2 * line + columns * 32,
        ButtonStyleId.shadcn => (popup ? 0 : 26) + columns * 40 - 4,
        // Wide enough for the month, Today and both arrows in one row.
        ButtonStyleId.studio => (popup ? 0 : 18) + columns * 34,
        _ => 320.0,
      };
      final width = math.min(bounds.maxWidth, preferred * scale);
      final (minDayWidth, rowHeight) = switch (style) {
        ButtonStyleId.ascii => (30.0, 36.0),
        ButtonStyleId.win95 => (26.0, 24.0),
        ButtonStyleId.studio => (24.0, controls.heightMd),
        _ => (24.0, 36.0),
      };
      // On a phone the days come first. Week numbers, gaps and padding share
      // what seven targets of 44 pixels leave over.
      final double inner = width - 2 * line;
      final double spare = inner - 7 * math.max(44, minDayWidth * scale);
      // Below this many pixels two digits of a week number do not fit.
      final double least = (arcane ? 16 : 12) * scale;
      final double narrowWeek = !weekNumbers
          ? 0
          // Days that share a small phone leave room for two digits.
          : spare < least
          ? (inner - 7 * leastDay).clamp(20 * scale, 24 * scale)
          : math.min(spare, 24 * scale);
      // The days of a Minimalism range join into one band.
      final double gap = classic || minimal
          ? 0
          : phone
          ? (spare - narrowWeek < columns - 1 ? 0 : 1)
          : studio
          ? 2
          : 4;
      // The days of a printed week touch, so a range reads as one bar.
      double across = book ? 0 : gap;
      final double padding = !framed
          ? 0
          : phone
          ? ((spare - narrowWeek - across * (columns - 1)) / 2)
                .clamp(0, book ? 12 : 4)
                .toDouble()
          : studio
          ? 8
          : 12;
      final minDayHeight = phone ? 44.0 : rowHeight;
      final monthWidth = width / scale;
      final double digits = _digits(_daySize(monthWidth) * scale);
      // Compact dropdowns can narrow the day columns while retaining the
      // normal row height.
      final double minWidth = <double>[
        digits,
        if (!popup) minDayWidth,
        if (bounds.touch) weekNumbers ? leastDayByWeek : leastDay,
      ].reduce(math.max);
      final minHeight = minDayHeight * scale;
      final double room = width - 2 * (line + padding);
      // The gaps of a dropdown give way before a number breaks.
      if (!phone && room - across * (columns - 1) < columns * digits) {
        across = 0;
      }
      final double cells = room - across * (columns - 1);
      final double side = math.max(
        minWidth,
        phone ? (cells - narrowWeek) / 7 : cells / columns,
      );
      final double weekWidth = phone ? narrowWeek : side;
      final double span =
          7 * side + (weekNumbers ? weekWidth : 0) + across * (columns - 1);
      final dayHeight = classic || studio
          ? minHeight
          : math.max(side, minHeight);
      final labelHeight =
          switch (style) {
            ButtonStyleId.win95 => 20.0,
            ButtonStyleId.neucomic => 18.0,
            ButtonStyleId.neubrutalism => 20.4,
            ButtonStyleId.studio => 18.0,
            _ => 19.2,
          } *
          scale;
      final double nameSize = ascii
          ? (monthWidth * .046).clamp(12.0, 14.4)
          : classic
          ? 14
          : book
          ? math.min(14, (side / scale - 2) / 2)
          : comic
          ? 13
          : neon || minimal
          ? 11
          : studio
          ? denseTag
          : 12;
      // A book sizes its names by the column.
      final int letters = book ? 3 : _letters(nameSize * scale, side + across);
      Widget heading(String label, {bool week = false}) => Container(
        alignment: Alignment.center,
        width: week ? weekWidth : null,
        height: week
            ? dayHeight
            : ascii
            ? null
            : labelHeight,
        padding: ascii && !week
            ? EdgeInsets.symmetric(vertical: 7.2 * scale)
            : null,
        child: Text(
          comic || book || classic || shadcn || studio
              ? label
              : label.toUpperCase(),
          softWrap: false,
          style: TextStyle(
            fontFamily: bold || minimal
                ? fonts.controlOrSans
                : neon
                ? fonts.mono
                : null,
            fontSize: nameSize,
            fontWeight: bold
                ? FontWeight.bold
                : arcane
                ? FontWeight.w600
                : FontWeight.normal,
            smallCaps: book ? true : null,
            color: Color(
              ascii || shadcn || arcane || studio || week
                  ? palette.mutedForeground
                  : palette.foreground,
            ),
            height: lineHeight,
          ),
        ),
      );
      // A book heads its almanac with the month and keeps the turns together,
      // under the month when large type leaves no room beside it. They draw
      // closer on a small phone.
      final double turns =
          width -
          2 * math.max(padding, phone ? 10 : 0) -
          2 * math.max(bounds.touch ? 44 : 0, this.nav.$1);
      double head(double title, double today, double gap) => showToday
          ? (title + today) * scale + 3 * gap
          : title * scale + 2 * gap;
      final bool loose = turns >= head(134, todaySize.$1, 4);
      final bool snug = book && phone && !loose && turns >= head(128, 56, 2);
      CalendarButton nav(
        String label,
        String name,
        VoidCallback? callback, {
        bool today = false,
        ArcaneGlyph? icon,
        int turn = 0,
      }) => CalendarButton(
        this,
        Button(
          label: drawn && icon != null ? null : label,
          icon: drawn ? icon : null,
          semanticLabel: name,
          onPressed: callback,
          disabled: callback == null,
        ),
        // Large text leaves the month its width, an arrow only holds its mark.
        today
            ? (snug ? 56 : todaySize.$1) * scale
            : math.max(this.nav.$1, drawn ? IconSize.sm.pixels * scale : 0),
        (today ? todaySize : this.nav).$2 * scale,
        todayAction: today,
        turn: turn,
      );
      final days = DateTime(month.year, month.month + 1, 0).day;
      final List<Button> dates = <Button>[
        for (int i = 1 - offset; i < 43 - offset; i++) day(i),
      ];
      DateTime dateOf(int cell) =>
          DateTime.utc(month.year, month.month, cell + 1 - offset);
      final int? stop = MonthButton.stop(
        dates.sublist(offset, offset + days),
        today?.difference(dateOf(offset)).inDays,
      );
      DayBand? band(int cell) {
        bool chosen(int cell) => range!.contains(dateOf(cell));
        if (range == null || !chosen(cell)) return null;
        if (brutal) {
          return range.surrounds(dateOf(cell))
              ? (start: DayBandEdge.open, end: DayBandEdge.open, reach: across)
              : null;
        }
        if (!shadcn) return null;
        final bool first = !chosen(cell - 1), last = !chosen(cell + 1);
        if (first && last) return null;
        return (
          start: first
              ? DayBandEdge.middle
              : cell % 7 == 0
              ? DayBandEdge.closed
              : DayBandEdge.open,
          end: last
              ? DayBandEdge.middle
              : cell % 7 == 6
              ? DayBandEdge.closed
              : DayBandEdge.open,
          reach: across / 2,
        );
      }

      final grid = Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: gap,
        children: [
          for (int first = 0; first < dates.length; first += 7)
            Row(
              spacing: across,
              children: [
                if (weekNumbers)
                  heading(
                    '${isoWeek(dateOf(first + (4 - firstDay) % 7))}',
                    week: true,
                  ),
                for (int cell = first; cell < first + 7; cell++)
                  CalendarButton(
                    this,
                    dates[cell],
                    side,
                    dayHeight,
                    minHeight: minHeight,
                    monthWidth: monthWidth,
                    date: dateOf(cell),
                    column: cell - first,
                    tabStop: stop != null && cell == offset + stop,
                    outside: cell < offset || cell >= offset + days,
                    today: today == dateOf(cell),
                    within: range?.surrounds(dateOf(cell)) ?? false,
                    band: band(cell),
                  ),
              ],
            ),
        ],
      );
      final rule = Expanded(
        child: Center(
          child: Text(
            '┄' * 24,
            selectable: false,
            softWrap: false,
            overflow: TextOverflow.clip,
            style: TextStyle(
              fontSize: 16,
              height: 1.6,
              color: Color(
                PaletteGenerator.blendColors(
                  palette.primary,
                  palette.background,
                  .56,
                ),
              ),
            ),
          ),
        ),
      );
      final Text title = Text(
        '${_months[month.month - 1]} ${month.year}',
        style: TextStyle(
          fontFamily: comic
              ? fonts.headingOrSans
              : brutal || minimal
              ? fonts.controlOrSans
              : book
              ? fonts.sans
              : null,
          fontSize: comic
              ? 22
              : book
              ? 17.6
              : studio
              ? denseText
              : classic || shadcn || minimal
              ? 14
              : 16,
          height: comic ? 1.2 : lineHeight,
          color: classic ? Color(palette.primaryForeground) : null,
          letterSpacing: ascii
              ? .64
              : comic
              ? .4
              : 0,
          fontWeight: ascii || classic || minimal || brutal
              ? FontWeight.bold
              : book || neon || arcane || studio
              ? FontWeight.w600
              : comic
              ? FontWeight.normal
              : FontWeight.w500,
        ),
      );
      final CalendarButton todayAction = nav(
        'Today',
        'Today',
        goToday,
        today: true,
      );
      final CalendarButton back = nav(
        '‹',
        'Previous month',
        previous,
        turn: -1,
        icon: ArcaneIcon.chevronLeft(size: IconSize.sm),
      );
      final CalendarButton forward = nav(
        '›',
        'Next month',
        next,
        turn: 1,
        icon: ArcaneIcon.chevronRight(size: IconSize.sm),
      );
      // Shadcn, Studio and Neon keep the month and all three actions in one row
      // while they fit.
      final bool toolbar =
          showToday &&
          (shadcn && room >= 240 * scale ||
              studio && room >= 232 * scale ||
              neon && monthWidth >= (phone ? 300 : 276));
      final Row row = Row(
        spacing: classic
            ? 3
            : snug
            ? 2
            : book || shadcn || neon || studio
            ? 4
            : 0,
        children: [
          if (neon && phone) const SizedBox(width: 4),
          if (neon || book && (loose || snug))
            Expanded(child: title)
          else if (toolbar)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: title,
              ),
            ),
          if (toolbar) todayAction,
          back,
          if (book && showToday)
            todayAction
          else if (!neon && !book && !toolbar)
            Expanded(child: Center(child: title)),
          forward,
        ],
      );
      Widget hairline(int ink) => Container(
        height: 1,
        decoration: BoxDecoration(
          border: Border.ruled(color: Color(ink), foot: Color(ink), width: 0),
        ),
      );
      Widget weeks = Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: classic
            ? 3
            : studio
            ? 4
            : 8,
        children: [
          Padding(
            padding: EdgeInsets.symmetric(
              horizontal: classic ? well : 0,
              vertical: classic ? 2 : 0,
            ),
            child: CalendarWeekdays(
              spacing: across,
              lead: weekNumbers ? weekWidth : null,
              // These headings already have a quiet ink.
              opacity: ascii || shadcn || arcane || studio ? 1 : .7,
              children: [
                if (weekNumbers) heading('#'),
                for (int i = 0; i < 7; i++)
                  heading(_weekdays[(firstDay + i) % 7].substring(0, letters)),
              ],
            ),
          ),
          if (minimal)
            hairline(palette.border)
          else if (book)
            Container(height: 1, color: Color(palette.border)),
          if (classic)
            beveled(
              palette,
              Bevel.well,
              padding: EdgeInsets.all(well - 2),
              child: grid,
            )
          else
            grid,
        ],
      );
      if (span > room + .01) {
        weeks = SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SizedBox(
            // Win95 lays its parts on whole pixels.
            width: (span + (classic ? 2 * well : 0)).ceilToDouble(),
            child: weeks,
          ),
        );
      }
      final header = !book || loose || snug
          ? row
          : Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 4,
              children: [title, row],
            );
      // The days of a phone reach the frame. Its words stay clear of it.
      Widget words(Widget child) => book && framed
          ? Padding(
              padding: EdgeInsets.symmetric(
                horizontal: math.max(0, 10 - padding),
              ),
              child: child,
            )
          : CalendarPopup.words(context, bounds, child);
      // The slab of a button would run into the frame of a full popup.
      Widget actions(Widget row) => book || brutal ? words(row) : row;
      final body = Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: classic ? 3 : 8,
        children: [
          if (classic)
            Container(
              color: Color(palette.primary),
              padding: const EdgeInsets.all(2),
              child: header,
            )
          else if (neon)
            // The measured width decides where Today goes. Keep it out of this
            // column, where its row would push the focused day out of place.
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 8,
              children: [
                header,
                if (showToday && !toolbar) Row(children: [todayAction]),
              ],
            )
          else
            actions(header),
          if (showToday && !neon && !book && !toolbar)
            actions(
              Row(
                mainAxisAlignment: ascii || classic
                    ? MainAxisAlignment.center
                    : MainAxisAlignment.start,
                // The original ASCII separator leaves one monospace cell
                // between the rail and the Today action.
                spacing: ascii ? 16 * .602 : 8,
                children: [if (ascii) rule, todayAction, if (ascii) rule],
              ),
            ),
          if (hint != null)
            switch (style) {
              // In line with the word on the Today button.
              ButtonStyleId.arcane => Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: controls.fontSize * .8,
                ),
                child: Text(hint, muted: true),
              ),
              ButtonStyleId.shadcn => Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Text(
                  hint,
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.5,
                    color: Color(palette.mutedForeground),
                  ),
                ),
              ),
              ButtonStyleId.studio => Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Text(hint, style: Skin.remark(theme)),
              ),
              ButtonStyleId.minimalism => words(
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                  child: Text(hint, style: Skin.remark(theme)),
                ),
              ),
              // The 28 cells of the longest range are 17 em.
              ButtonStyleId.ascii => words(
                Text(
                  hint,
                  style: TextStyle(
                    fontSize: (monthWidth / 17).clamp(12.0, 16.0),
                    height: 1.6,
                  ),
                ),
              ),
              _ => words(Text(hint)),
            },
          if (minimal)
            hairline(palette.foreground)
          else if (book)
            Container(height: 1, color: Color(palette.border)),
          weeks,
        ],
      );
      Widget calendar = SizedBox(
        width: width,
        child: classic
            ? (popup
                  ? body
                  : beveled(
                      palette,
                      Bevel.raised,
                      padding: EdgeInsets.all(rim - 2),
                      child: body,
                    ))
            : ascii || popup
            ? body
            : Container(
                padding: EdgeInsets.symmetric(
                  horizontal: padding,
                  vertical: book ? math.max(padding, 10) : padding,
                ),
                decoration: comic
                    ? ComicDecoration.panel(inks)
                    : BoxDecoration(
                        color: Color(palette.card),
                        borderRadius: shadcn || neon || book || arcane || studio
                            ? Radius.md
                            : null,
                        border: minimal
                            ? panelBorder(edge)
                            : Border(color: Color(edge), width: brutal ? 3 : 1),
                        boxShadow: [
                          if (brutal)
                            BoxShadow(
                              color: Color(edge),
                              offsetX: 5,
                              offsetY: 5,
                            ),
                          if (arcane) ...lift(),
                        ],
                      ),
                child: body,
              ),
      );
      return Align(alignment: Alignment.topCenter, child: calendar);
    },
  );
}

/// A day of a month, or an arrow that turns it. The days of a [CalendarGroup]
/// share one tab stop, and the host moves between them with the arrow, Home,
/// End and Page keys.
class MonthButton extends Button {
  /// The day this button chooses, in UTC. Null for the other controls.
  final DateTime? date;

  /// How many days the week of [date] has before it.
  final int column;

  /// Whether the Tab key reaches this day. Other keys move on from it.
  final bool tabStop;

  /// Belongs to the month before or after the one on show.
  final bool outside;

  /// How many months an arrow turns.
  final int turn;

  MonthButton(
    Button source, {
    super.size,
    this.date,
    this.column = 0,
    this.tabStop = false,
    this.outside = false,
    this.turn = 0,
  }) : super(
         label: source.label,
         icon: source.icon,
         semanticLabel: source.semanticLabel,
         pressed: source.pressed,
         disabled: source.disabled,
         onPressed: source.onPressed,
         variant: source.variant,
       );

  bool get day => pressed != null;

  /// The one of [days] that answers the Tab key: the chosen one, the one at
  /// [today] or the first that can be chosen.
  static int? stop(List<Button> days, int? today) {
    final Iterable<int> open = Iterable<int>.generate(days.length)
        .where((int day) => !days[day].disabled);
    return open.where((int day) => days[day].pressed == true).firstOrNull ??
        open.where((int day) => day == today).firstOrNull ??
        open.firstOrNull;
  }
}

class CalendarButton extends MonthButton {
  final CalendarFace face;
  final double width, height, minHeight, monthWidth;
  final bool todayAction, today;

  /// Between the first and the last day of a selected range.
  final bool within;

  /// The band of a selected range, in the families that draw one.
  final DayBand? band;
  CalendarButton(
    this.face,
    super.source,
    this.width,
    this.height, {
    this.minHeight = 0,
    this.monthWidth = 384,
    super.date,
    super.column,
    super.tabStop,
    super.outside,
    super.turn,
    this.today = false,
    this.within = false,
    this.todayAction = false,
    this.band,
  });

  ThemePalette get palette => face.palette;

  /// Filled as a chosen day. Shadcn fills the ends of a range and leaves the
  /// days between them to the band.
  bool get active => pressed == true && !(face.shadcn && within);

  /// Minimalism, Studio and the house family tint the days between the two ends
  /// of a range. NeuComic prints dots over them.
  bool get tinted => within && (face.minimal || face.arcane || face.studio);
  bool get dotted => face.comic && active && within;

  /// Ascii sets today in brackets, or under a line where a column is too
  /// narrow for them. A chosen day is in reverse video.
  bool get underline =>
      _marked && monthWidth <= 272 || face.minimal && today && !active;
  bool get bracketed => _marked && !underline;
  bool get _marked => face.ascii && today && !active;
  bool get raised => !day && face.classic;
  String get caption => face.ascii && todayAction
      ? '[ Today ]'
      : bracketed
      ? '[$label]'
      : label ?? '';
  double get sizePx => switch (face.style) {
    _ when day => face._daySize(monthWidth),
    ButtonStyleId.ascii => todayAction ? 14.4 : 18.4,
    ButtonStyleId.minimalism => todayAction ? 12 : 18,
    ButtonStyleId.win95 => 14,
    ButtonStyleId.shadcn => 14,
    ButtonStyleId.neucomic => todayAction ? 14 : 16,
    ButtonStyleId.knowledgeBase => todayAction ? 15 : 16,
    ButtonStyleId.arcane || ButtonStyleId.studio => face.controls.fontSize,
    ButtonStyleId.neon when todayAction => 13,
    _ => 16,
  };

  /// Null when the button takes the typeface around it.
  String? get font => face.minimal || face.neon && day
      ? face.fonts.mono
      : face.brutal
      ? face.fonts.controlOrSans
      : null;
  double get lineHeight => face.comic && todayAction ? 1.35 : face.lineHeight;
  int get weight => bold
      ? 700
      : face.shadcn && (todayAction || today || active)
      ? 500
      : 400;
  bool get bold =>
      face.bold ||
      (face.neon || face.book || face.arcane) && active ||
      face.studio && active && !tinted ||
      face.minimal && (active && !tinted || underline);
  double get opacity => disabled ? .5 : 1;
  double get shadow => face.brutal && !day ? 2 : 0;
  int get ink {
    if (face.brutal && within) return palette.foreground;
    if (active) {
      if (tinted) {
        return face.minimal || face.studio
            ? palette.accentForeground
            : palette.inkOn(palette.accent);
      }
      if (face.book && within) return palette.accentForeground;
      if (face.ascii) return palette.background;
      if (dotted) return palette.foreground;
      if (face.neon && within) return palette.glow;
      return palette.primaryForeground;
    }
    if ((face.ascii || face.book) && !day) return palette.primary;
    if (face.arcane && !day) return palette.inkOn(palette.card);
    if (outside && face.classic) return face.dark ? 0xff8c929c : 0xff6b6b6b;
    if (outside && !face.shadcn && !face.comic) {
      return palette.mutedForeground;
    }
    if (face.studio && today) return palette.info;
    return palette.foreground;
  }

  int get heldInk => face.neon ? palette.heldInk(ink, fill) : ink;

  int get fill {
    if (face.brutal && within) {
      return PaletteGenerator.blendColors(palette.primary, palette.card, .35);
    }
    if (raised) return palette.card;
    if (face.shadcn && today && !active && band == null) return palette.accent;
    if (!active) return 0;
    if (tinted) {
      return face.studio
          ? palette.accentContainer
          : face.minimal
          ? palette.accentHover
          : palette.accent;
    }
    if (face.book && within) return palette.accent;
    if (face.ascii) return palette.secondaryForeground;
    if (dotted) return face.inks.tone;
    if (face.neon && within) return palette.latched(palette.card);
    return palette.primary;
  }

  /// Paint under the pointer or while [held]. Null keeps the resting paint and
  /// draws a line inside the edge instead.
  ({int fill, int ink})? touched({required bool held}) {
    if (face.shadcn) {
      return (
        fill: active
            ? PaletteGenerator.blendColors(
                palette.primary,
                palette.card,
                held ? .8 : .9,
              )
            : held || band != null
            ? palette.accentHover
            : palette.accent,
        ink: ink,
      );
    }
    if (!face.arcane && !face.studio) return null;
    if (active && !tinted) {
      final ButtonFace solid = face.theme.buttonFace(
        ButtonVariant.primary,
        ButtonSize.sm,
      )!;
      return (fill: held ? solid.heldFill : solid.hoverFill, ink: ink);
    }
    final int tint = !held && !tinted
        ? palette.accent
        : face.studio
        ? face.denseHeld
        : palette.accentHover;
    return (fill: tint, ink: face.studio ? ink : palette.inkOn(tint));
  }

  double get lineWidth =>
      face.minimal ||
          face.ascii ||
          face.shadcn && (day ? band != null : !todayAction)
      ? 0
      : face.brutal
      ? (active && !within || today || !day ? 3 : 0)
      : face.comic && (active && !dotted || today)
      ? 2
      : today && !active ||
            !day && !face.comic && !raised && !face.arcane && !face.studio
      ? 1
      : 0;
  int get lineColor => face.shadcn
      ? palette.input
      : face.brutal
      ? (active && !within ? face.keyInk(fill) : face.edge)
      : today && !active
      ? (face.neon || face.studio
            ? palette.ring
            : face.arcane
            ? palette.mark
            : palette.primary)
      : active
      ? face.edge
      : palette.border;
}
