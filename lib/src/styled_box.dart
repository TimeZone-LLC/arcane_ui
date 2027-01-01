import 'package:arcane_ui/src/box_style.dart';
import 'package:arcane_ui/src/page_window.dart';
import 'package:arcane_ui/src/runtime.dart';
import 'package:arcane_ui/src/typography.dart';
import 'package:arcane_ui/src/widgets.dart' show Axis, TextInputType;
import 'package:meta/meta.dart';

enum BoxKey {
  arrowUp,
  arrowDown,
  arrowLeft,
  arrowRight,
  home,
  end,
  pageUp,
  pageDown,
  enter,
  space,
  escape,
  tab,
  delete,
  backspace,
  f2,

  /// The key that asks for a menu. [StyledBox.onMenu] follows it as well.
  contextMenu,
  other,
}

/// A key as it goes down.
class KeyPress {
  final BoxKey key;

  /// What the key types, if anything.
  final String? character;

  /// The key by its place on an English keyboard, such as `k`, `7`, `f9` or
  /// `delete`. Unlike [character] it stays the same with other letters on the
  /// keys, and while another key changes what this one types.
  final String? place;
  final bool shift, control, alt, meta;

  /// Whether the keyboard is that of an Apple computer, where Cmd does what
  /// Ctrl does elsewhere.
  final bool apple;

  /// Whether the focus is in a field that takes text.
  final bool typing;

  /// Whether the focus is in a dialog that lies over the page.
  final bool covered;
  const KeyPress(
    this.key, {
    this.character,
    this.place,
    this.shift = false,
    this.control = false,
    this.alt = false,
    this.meta = false,
    this.apple = false,
    this.typing = false,
    this.covered = false,
  });
}

/// The keys that are down during a tap.
class HeldKeys {
  final bool shift, control, alt, meta;
  const HeldKeys({
    this.shift = false,
    this.control = false,
    this.alt = false,
    this.meta = false,
  });
}

/// Returns whether the key was used. Then it reaches no box further out and
/// loses its usual effect.
typedef KeyHandler = bool Function(KeyPress press);

/// Gets a text before it is pasted, and returns true to keep it out of the
/// field because the app has used it.
typedef PasteHandler = bool Function(String text);

/// A turn of the wheel over a box, or two fingers that move on a trackpad.
class WheelTurn {
  /// Where the pointer is, from the upper left corner of the window.
  final double x, y;

  /// How far a page would scroll to the right and down, in pixels.
  final double across, down;

  /// Fingers that pinch count as a turn with Ctrl, as most browsers tell it.
  final HeldKeys keys;
  const WheelTurn({
    required this.x,
    required this.y,
    this.across = 0,
    this.down = 0,
    this.keys = const HeldKeys(),
  });
}

/// Returns whether the turn was used. Then it reaches no box further out, and
/// nothing scrolls.
typedef WheelHandler = bool Function(WheelTurn turn);

/// What a box is for search engines and screen readers. None of them brings a
/// look of its own: no margins, bullets, frames or letter sizes.
enum BoxTag {
  div,
  section,
  article,
  main,
  nav,
  aside,
  header,
  footer,
  form,
  h1,
  h2,
  h3,
  h4,
  h5,
  h6,
  p,
  blockquote,
  figure,
  figcaption,
  pre,
  hr,
  ul,
  ol,
  li,
  dl,
  dt,
  dd,
  details,
  summary,

  /// Lies over the window and everything in it, whatever their layers, and
  /// keeps the reader inside for as long as it is there. It has no ground, and
  /// asks to go with [StyledBox.onDismiss].
  dialog,

  /// What finds something on the page or in the app.
  search,
  button,
  table(BoxLayoutKind.table),
  caption(BoxLayoutKind.tableCaption),
  thead(BoxLayoutKind.tableRows),
  tbody(BoxLayoutKind.tableRows),
  tfoot(BoxLayoutKind.tableRows),
  tr(BoxLayoutKind.tableRow),
  th(BoxLayoutKind.tableCell),
  td(BoxLayoutKind.tableCell),
  span(BoxLayoutKind.inline),
  a(BoxLayoutKind.inline),
  strong(BoxLayoutKind.inline),
  em(BoxLayoutKind.inline),

  /// Stands out, such as a name, and is no more important than what is around.
  b(BoxLayoutKind.inline),
  code(BoxLayoutKind.inline),
  kbd(BoxLayoutKind.inline),
  del(BoxLayoutKind.inline),

  /// What does not hold any more, such as an old price.
  s(BoxLayoutKind.inline),
  sup(BoxLayoutKind.inline),
  sub(BoxLayoutKind.inline),
  time(BoxLayoutKind.inline),
  label(BoxLayoutKind.inline);

  /// How the box is laid out until a style gives it a display.
  final BoxLayoutKind layout;
  const BoxTag([this.layout = BoxLayoutKind.block]);

  /// The level of a heading, or null for any other box.
  int? get headingLevel =>
      index >= h1.index && index <= h6.index ? index - h1.index + 1 : null;
}

enum BoxLayoutKind {
  block,
  inline,
  table,
  tableCaption,
  tableRows,
  tableRow,
  tableCell,
}

enum BoxRole {
  alert('alert'),
  button('button'),
  cell('cell'),

  /// Says with [BoxSemantics.checked] or [BoxSemantics.mixed] what it stands at.
  checkbox('checkbox'),
  columnHeader('columnheader'),
  combobox('combobox'),
  dialog('dialog'),

  /// A table whose cells take the focus. Its cells are [gridCell]s.
  grid('grid'),
  gridCell('gridcell'),
  group('group'),
  img('img'),
  link('link'),
  list('list'),
  listbox('listbox'),
  listItem('listitem'),
  log('log'),
  menu('menu'),
  meter('meter'),
  menuItem('menuitem'),
  none('none'),
  note('note'),
  option('option'),
  progressbar('progressbar'),
  radio('radio'),
  radioGroup('radiogroup'),
  region('region'),
  row('row'),
  rowGroup('rowgroup'),
  rowHeader('rowheader'),
  search('search'),
  separator('separator'),
  slider('slider'),
  spinButton('spinbutton'),
  status('status'),
  table('table'),
  tab('tab'),
  tabList('tablist'),
  tabPanel('tabpanel'),

  /// Turns something on or off at once, by [BoxSemantics.checked].
  toggle('switch'),
  tooltip('tooltip'),
  tree('tree'),
  treeItem('treeitem');

  final String name;
  const BoxRole(this.name);
}

/// What the current one of several boxes stands for.
enum BoxCurrent {
  /// The page on screen, in the link to it.
  page('page'),
  location('location'),
  step('step'),

  /// Anything else, such as the picture of a row that is seen in large.
  item('true');

  final String name;
  const BoxCurrent(this.name);
}

enum BoxLive { polite, assertive }

enum BoxPopup { menu, listbox, dialog }

/// How the rows of a table are sorted by a column.
enum BoxSort { none, ascending, descending }

/// The side from which a box is read.
enum BoxReading {
  /// By the first letter, for a name that may be of any language. The text
  /// still stands on the side where the page begins.
  ofText('auto'),

  /// Turns the text and the boxes inside, such as for code or a stage.
  leftToRight('ltr'),
  rightToLeft('rtl');

  final String css;
  const BoxReading(this.css);

  static final RegExp _letter = RegExp(r'\p{L}', unicode: true);
  static final RegExp _fromRight = RegExp(
    r'[\p{Script=Arabic}\p{Script=Hebrew}\p{Script=Nko}\p{Script=Syriac}'
    r'\p{Script=Thaana}]',
    unicode: true,
  );

  /// The side from which the first letter of [words] is read, or null without
  /// a letter.
  static BoxReading? sideOf(String words) =>
      switch (_letter.stringMatch(words)) {
        null => null,
        final String letter when _fromRight.hasMatch(letter) => rightToLeft,
        _ => leftToRight,
      };
}

/// Where a control stands between two ends, such as a slider or a bar of
/// progress. An end that is null is open, as in a number without a limit.
@immutable
class BoxRange {
  final double value;
  final double? min, max;

  /// Reads better than the number, such as `240 pixels`.
  final String? text;
  const BoxRange(this.value, {this.min = 0, this.max = 100, this.text});
  @override
  bool operator ==(Object other) =>
      other is BoxRange &&
      value == other.value &&
      min == other.min &&
      max == other.max &&
      text == other.text;
  @override
  int get hashCode => Object.hash(value, min, max, text);
}

/// What a screen reader is told beyond the text and tag of a box.
class BoxSemantics {
  final BoxRole? role;
  final String? label, labelledBy, describedBy, controls, activeChild;
  final String? roleDescription;
  final bool? expanded, selected, pressed, checked;
  final BoxCurrent? current;

  /// The keys that do something with the box while it has the focus, such as
  /// `ArrowLeft Delete`.
  final String? keys;
  final BoxLive? live;
  final BoxPopup? popup;
  final BoxRange? range;

  /// For the [BoxRole.columnHeader] of a column that sorts the rows.
  final BoxSort? sort;

  /// The direction in which a line, a slider or a list runs.
  final Axis? axis;

  /// Reads the whole box after a change in one part of it.
  final bool atomic;
  final bool busy, invalid, modal;

  /// Whether only some of what a checkbox stands for is chosen. It wins over
  /// [checked].
  final bool mixed;

  /// Says that a control has no effect for now. Unlike [StyledBox.disabled] it
  /// can still take the focus, so a reader can find it.
  final bool disabled;

  /// Leaves out a decoration.
  final bool hidden;
  const BoxSemantics({
    this.role,
    this.label,
    this.labelledBy,
    this.describedBy,
    this.controls,
    this.activeChild,
    this.roleDescription,
    this.expanded,
    this.selected,
    this.pressed,
    this.checked,
    this.current,
    this.keys,
    this.live,
    this.popup,
    this.range,
    this.sort,
    this.axis,
    this.atomic = false,
    this.busy = false,
    this.invalid = false,
    this.modal = false,
    this.mixed = false,
    this.disabled = false,
    this.hidden = false,
  });
  static const BoxSemantics decoration = BoxSemantics(hidden: true);
}

/// A box that looks the way its [styles] say and in no other way. It takes
/// nothing from a [Theme], so an app can own its look down to the pixel.
///
/// Text in it follows the text fields of the nearest styles around it.
class StyledBox extends Widget {
  final BoxTag tag;

  /// Later styles win over earlier ones.
  final List<BoxStyle> styles;

  /// The part of the look that changes from frame to frame, such as the place
  /// of a mark under the pointer. It wins over [styles], and its [BoxStyle.on]
  /// does not count.
  ///
  /// A browser gets it on the box itself. Each new style in [styles] is a rule
  /// that stays in its sheet, and only there it takes an animation, a fold, a
  /// [BoxStyle.scrollFade] or the pieces [BoxStyle.before] and
  /// [BoxStyle.after].
  final BoxStyle? moving;

  /// Null reads as the page does.
  final BoxReading? reading;
  final List<Widget> children;

  /// The target of a `#name` link, and the name for [BoxSemantics] fields.
  final String? id;

  /// Names that the boxes inside can follow with [BoxWhen.around].
  final List<String> groups;
  final BoxSemantics semantics;

  /// Where a box with the tag [BoxTag.a] leads.
  final String? href;

  /// Opens the link in a new tab, without a way back to this page.
  final bool newTab;

  /// What the linked page is to this one, such as `next` or `license`.
  final String? relation;

  /// On a link it takes the place of the way to [href], so the page stays. A
  /// tap that asks for a tab or window of its own still opens the link there.
  final VoidCallback? onTap;

  /// Runs instead of [onTap] and the link for a press of the pointer while
  /// Shift, Ctrl or Cmd is down.
  final ValueChanged<HeldKeys>? onHeldTap;

  /// Asks for the menu of the box: a right press, a long press on a touch
  /// screen, or the menu key and Shift+F10 while something in the box has the
  /// focus. The keys give the lower corner of what has it.
  ///
  /// The innermost box with a menu gets it, and the platform shows none of its
  /// own. A field for text keeps that of the platform.
  final ValueChanged<PointerSpot>? onMenu;

  /// Runs after a tap anywhere else on the page, once the boxes there have
  /// had it. A finger that scrolls taps nothing.
  final VoidCallback? onTapOutside;

  /// Follows a pointer that can rest over the box. A finger cannot.
  final ValueChanged<bool>? onHover;
  final BoxDrag? drag;

  /// Follows the wheel over the box, such as to zoom a map. A finger has none,
  /// so the page needs another way to do the same.
  final WheelHandler? onWheel;

  /// Whether the pointer can drag a copy of the link out of the page.
  final bool draggable;

  /// Follows the focus of the box and everything in it.
  final ValueChanged<bool>? onFocus;

  /// Follows the keys while the box or something in it has the focus.
  final KeyHandler? onKey;

  /// Null leaves the order to the tag. A box with -1 takes the focus only from
  /// code, and one with 0 also from the Tab key.
  final int? tabIndex;

  /// Whether the Tab key passes over everything in the box. The pointer, code
  /// and a screen reader still get there, so it suits the tools of the rows
  /// beside the one with the focus.
  final bool tabPasses;
  final bool disabled;

  /// Takes the box and everything in it away from the keyboard and pointer.
  final bool inert;

  /// Text that a browser shows next to the pointer.
  final String? title;

  /// Whether a box with the tag [BoxTag.details] starts unfolded.
  final bool open;
  final ValueChanged<bool>? onToggle;

  /// Asks to close a box with the tag [BoxTag.dialog], by the Escape key or the
  /// way back of a phone. The box stays until the app leaves it out.
  final VoidCallback? onDismiss;

  /// The machine form of a date in a box with the tag [BoxTag.time].
  final String? dateTime;

  /// The field that a box with the tag [BoxTag.label] names.
  final String? labelFor;
  final int columnSpan, rowSpan;

  /// The number in front of a box with the tag [BoxTag.li] where its marker is
  /// [BoxMarker.number]. Without it the box counts on from the one before.
  final int? number;

  const StyledBox({
    this.tag = BoxTag.div,
    this.styles = const [],
    this.moving,
    this.reading,
    this.children = const [],
    this.id,
    this.groups = const [],
    this.semantics = const BoxSemantics(),
    this.href,
    this.newTab = false,
    this.relation,
    this.onTap,
    this.onHeldTap,
    this.onMenu,
    this.onTapOutside,
    this.onHover,
    this.drag,
    this.onWheel,
    this.draggable = true,
    this.onFocus,
    this.onKey,
    this.tabIndex,
    this.tabPasses = false,
    this.disabled = false,
    this.inert = false,
    this.title,
    this.open = false,
    this.onToggle,
    this.onDismiss,
    this.dateTime,
    this.labelFor,
    this.columnSpan = 1,
    this.rowSpan = 1,
    this.number,
    super.key,
  }) : assert(href == null || tag == BoxTag.a);

  /// A box around one piece of text.
  StyledBox.text(
    String text, {
    BoxTag tag = BoxTag.span,
    List<BoxStyle> styles = const [],
    BoxReading? reading,
    String? id,
    List<String> groups = const [],
    BoxSemantics semantics = const BoxSemantics(),
    String? href,
    bool newTab = false,
    VoidCallback? onTap,
    int? tabIndex,
    String? title,
    Key? key,
  }) : this(
         tag: tag,
         styles: styles,
         reading: reading,
         children: [TextRun(text)],
         id: id,
         groups: groups,
         semantics: semantics,
         href: href,
         newTab: newTab,
         onTap: onTap,
         tabIndex: tabIndex,
         title: title,
         key: key,
       );
}

/// A file of a picture with [density] pixels per pixel of the page.
class ImageDensity {
  final double density;
  final String source;
  const ImageDensity(this.density, this.source);
}

/// A picture that looks the way its [styles] say and in no other way.
class StyledImage extends Widget {
  final String source;

  /// What the picture shows. An empty text marks a decoration.
  final String alt;

  /// The pixels of the file. They keep its place free until it has loaded.
  /// Without them the page makes room once the file is there.
  final double? width, height;

  /// Sharper files of the same picture.
  final List<ImageDensity> densities;

  /// Loads the picture once it comes near the window.
  final bool lazy;

  /// Loads the picture before the others on the page.
  final bool urgent;

  /// Whether the pointer can drag a copy of the picture out of the page.
  final bool draggable;

  /// Runs once the picture is there, also if it came from a cache.
  final VoidCallback? onLoaded;
  final List<BoxStyle> styles;

  /// As in [StyledBox].
  final BoxStyle? moving;
  final String? id;
  final List<String> groups;
  const StyledImage(
    this.source, {
    required this.alt,
    this.width,
    this.height,
    this.densities = const [],
    this.lazy = false,
    this.urgent = false,
    this.draggable = true,
    this.onLoaded,
    this.styles = const [],
    this.moving,
    this.id,
    this.groups = const [],
    super.key,
  });
}

/// How an open line of a [StyledDrawing] ends.
enum DrawingEnds {
  round('round'),

  /// At its last point.
  flat('butt'),

  /// Half the width of the line behind it.
  square('square');

  final String css;
  const DrawingEnds(this.css);
}

/// The corners between two lines of a [StyledDrawing].
enum DrawingCorners {
  round('round'),
  sharp('miter'),
  cut('bevel');

  final String css;
  const DrawingCorners(this.css);
}

/// A circle in a [StyledDrawing], with its middle in the grid of the paths.
@immutable
class DrawingCircle {
  final double x, y, radius;
  const DrawingCircle(this.x, this.y, this.radius);
  @override
  bool operator ==(Object other) =>
      other is DrawingCircle &&
      x == other.x &&
      y == other.y &&
      radius == other.radius;
  @override
  int get hashCode => Object.hash(x, y, radius);
}

/// A drawing in the color of the text around it.
class StyledDrawing extends Widget {
  /// The outlines in the notation of an SVG path.
  final List<String> paths;

  /// Lie under the [paths]. A browser draws them rounder than arcs in a path.
  final List<DrawingCircle> circles;

  /// The side of the square that the drawing is made in, or its width where
  /// [gridHeight] is another one.
  final double grid;
  final double? gridHeight;

  /// The width of the lines. A drawing with 0 has none and shows by its [fill].
  final double stroke;
  final DrawingEnds ends;
  final DrawingCorners corners;

  /// The color inside the outlines, such as [TextInk].
  final Color? fill;

  /// The side of the drawing on the page, unless it has a [width] or [height]
  /// of its own.
  final double size;
  final double? width, height;
  final List<BoxStyle> styles;

  /// As in [StyledBox].
  final List<String> groups;
  const StyledDrawing(
    this.paths, {
    this.circles = const [],
    this.grid = 24,
    this.gridHeight,
    this.stroke = 2,
    this.ends = DrawingEnds.round,
    this.corners = DrawingCorners.round,
    this.fill,
    this.size = 16,
    this.width,
    this.height,
    this.styles = const [],
    this.groups = const [],
    super.key,
  });
}

/// The keys that a phone shows for a field.
enum FieldKeypad {
  letters,

  /// Digits only. A field that takes a minus sign needs [letters].
  whole,
  decimal,

  /// With a slash and a dot at hand, for a link.
  address,
}

/// A line of text to fill in. Like [StyledBox] it has no look of its own: no
/// frame, no padding, and the letters of the text around it.
class StyledField extends Widget {
  final TextInputType type;

  /// Takes a text on several lines and shows this many of them, until a style
  /// gives the field a height. The Enter key then starts a new line, so
  /// [onSubmitted] does not run.
  final int? lines;
  final FieldKeypad keypad;

  /// The text to show. A field without it keeps what the reader types.
  final String? value;

  /// Keeps the order of a number or a code on a page that reads from right to
  /// left. The text still begins at the side where the page does.
  final bool leftToRight;
  final String? placeholder, name, id;
  final BoxSemantics semantics;

  /// What a browser may fill in, such as `email`, or `off`.
  final String? autocomplete;
  final bool spellcheck, autofocus, required, readOnly, disabled;

  /// The most letters that the reader can type.
  final int? maxLength;

  /// Shows a button that empties the field once it holds text. It needs the
  /// type [TextInputType.search].
  final bool clearable;
  final int? tabIndex;
  final ValueChanged<String>? onChanged, onSubmitted;
  final ValueChanged<bool>? onFocus;
  final KeyHandler? onKey;
  final PasteHandler? onPaste;
  final VoidCallback? onTap;
  final List<BoxStyle> styles;

  /// The look of [placeholder] over that of the field. Only its text fields
  /// and its opacity apply.
  final BoxStyle? placeholderStyle;

  /// As in [StyledBox].
  final List<String> groups;
  const StyledField({
    this.type = TextInputType.text,
    this.lines,
    this.keypad = FieldKeypad.letters,
    this.value,
    this.leftToRight = false,
    this.placeholder,
    this.name,
    this.id,
    this.semantics = const BoxSemantics(),
    this.autocomplete,
    this.spellcheck = true,
    this.autofocus = false,
    this.required = false,
    this.readOnly = false,
    this.disabled = false,
    this.maxLength,
    this.clearable = false,
    this.tabIndex,
    this.onChanged,
    this.onSubmitted,
    this.onFocus,
    this.onKey,
    this.onPaste,
    this.onTap,
    this.styles = const [],
    this.placeholderStyle,
    this.groups = const [],
    super.key,
  }) : assert(!clearable || type == TextInputType.search),
       assert(
         lines == null || type == TextInputType.text,
         'Only a plain text goes over several lines.',
       ),
       assert(lines == null || lines > 0, 'A field shows at least one line.'),
       assert(
         maxLength == null || maxLength > 0,
         'A field takes at least one letter.',
       );
}

/// One line of a [StyledSelect].
@immutable
class SelectItem {
  final String value;

  /// What the reader sees, or null for [value].
  final String? text;
  final bool disabled;
  const SelectItem(this.value, {this.text, this.disabled = false});
  @override
  bool operator ==(Object other) =>
      other is SelectItem &&
      value == other.value &&
      text == other.text &&
      disabled == other.disabled;
  @override
  int get hashCode => Object.hash(value, text, disabled);
}

/// Chooses one of several in the list of the platform, which looks and works
/// as its readers know it.
///
/// The control has no look of its own. To give the chosen value another one,
/// put it over the box that shows it, as large as that and with an opacity
/// of 0. The keyboard and screen readers still find it there.
class StyledSelect extends Widget {
  final List<SelectItem> items;

  /// What the list shows until the app gives another one, whatever the reader
  /// picks. Null where nothing is chosen yet. Then it begins with
  /// [placeholder].
  final String? value;
  final String placeholder;
  final ValueChanged<String>? onChanged;
  final String? name, id;
  final BoxSemantics semantics;
  final bool disabled;
  final int? tabIndex;
  final ValueChanged<bool>? onFocus;
  final List<BoxStyle> styles;

  /// As in [StyledBox].
  final List<String> groups;
  const StyledSelect({
    required this.items,
    required this.value,
    this.placeholder = '',
    this.onChanged,
    this.name,
    this.id,
    this.semantics = const BoxSemantics(),
    this.disabled = false,
    this.tabIndex,
    this.onFocus,
    this.styles = const [],
    this.groups = const [],
    super.key,
  });
}

/// Bare text in the look of the [StyledBox] around it.
class TextRun extends Widget {
  final String text;
  const TextRun(this.text, {super.key});
}

/// The colors of the bars of a page that scrolls.
@immutable
class PageScrollbar {
  final Color thumb, track;
  final bool thin;

  /// Leaves the room of the bar free on a page that does not scroll, so that
  /// nothing moves aside once it does.
  final bool keepsRoom;
  const PageScrollbar({
    required this.thumb,
    this.track = const Color(0x00000000),
    this.thin = true,
    this.keepsRoom = false,
  });
  @override
  bool operator ==(Object other) =>
      other is PageScrollbar &&
      thumb == other.thumb &&
      track == other.track &&
      thin == other.thin &&
      keepsRoom == other.keepsRoom;
  @override
  int get hashCode => Object.hash(thumb, track, thin, keepsRoom);
}

/// The root of an app that is built from [StyledBox] and has no [Theme]. Its
/// style reaches the edges of the window, also behind a page that is short.
class StyledPage extends Widget {
  final BoxStyle style;

  /// The look of selected text. Only its colors apply.
  final BoxStyle? selection;

  /// Changes a box that has the keyboard focus, unless it has a look of its
  /// own for [BoxWhen.focused].
  final BoxStyle? focus;
  final PageScrollbar? scrollbar;

  /// Whether the page is a dark one. Controls that the platform draws are dark
  /// then, and each [DuoColor] and [PictureFill] has its second value.
  final bool dark;

  /// Space that a link to a place on the page leaves above it. The
  /// [BoxStyle.scrollPadding] of [style] does the same for every side, and can
  /// change with the window.
  final double scrollInset;

  /// Leaves out the [BoxStyle.transitions] of all boxes for a reader who asks
  /// for less motion.
  final bool sparesMotion;

  /// Follows the keys that no box on the page has used.
  final KeyHandler? onKey;

  /// Null leaves every link to the platform.
  final PageRoutes? routes;
  final Widget child;
  const StyledPage({
    required this.style,
    required this.child,
    this.selection,
    this.focus,
    this.scrollbar,
    this.dark = false,
    this.scrollInset = 0,
    this.sparesMotion = false,
    this.onKey,
    this.routes,
    super.key,
  });
}
