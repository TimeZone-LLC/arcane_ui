import 'package:arcane_ui/src/box_style.dart';
import 'package:arcane_ui/src/page_window.dart';
import 'package:arcane_ui/src/runtime.dart';
import 'package:arcane_ui/src/typography.dart';
import 'package:arcane_ui/src/widgets.dart' show TextInputType;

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
  other,
}

/// A key as it goes down.
class KeyPress {
  final BoxKey key;

  /// What the key types, if anything.
  final String? character;
  final bool shift, control, alt, meta;
  const KeyPress(
    this.key, {
    this.character,
    this.shift = false,
    this.control = false,
    this.alt = false,
    this.meta = false,
  });
}

/// Returns whether the key was used. Then it reaches no box further out and
/// loses its usual effect.
typedef KeyHandler = bool Function(KeyPress press);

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
  code(BoxLayoutKind.inline),
  kbd(BoxLayoutKind.inline),
  del(BoxLayoutKind.inline),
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
  combobox('combobox'),
  dialog('dialog'),
  group('group'),
  img('img'),
  link('link'),
  list('list'),
  listbox('listbox'),
  listItem('listitem'),
  log('log'),
  menu('menu'),
  menuItem('menuitem'),
  none('none'),
  note('note'),
  option('option'),
  progressbar('progressbar'),
  region('region'),
  search('search'),
  separator('separator'),
  status('status'),
  tab('tab'),
  tabList('tablist'),
  tabPanel('tabpanel'),
  tooltip('tooltip'),
  tree('tree'),
  treeItem('treeitem');

  final String name;
  const BoxRole(this.name);
}

/// The place that a link leads to, as seen from the page on screen.
enum BoxCurrent { page, location, step, item }

enum BoxLive { polite, assertive }

enum BoxPopup { menu, listbox, dialog }

/// What a screen reader is told beyond the text and tag of a box.
class BoxSemantics {
  final BoxRole? role;
  final String? label, labelledBy, describedBy, controls, activeChild;
  final String? roleDescription;
  final bool? expanded, selected, pressed, checked;
  final BoxCurrent? current;
  final BoxLive? live;
  final BoxPopup? popup;

  /// Reads the whole box after a change in one part of it.
  final bool atomic;
  final bool busy, invalid, modal;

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
    this.live,
    this.popup,
    this.atomic = false,
    this.busy = false,
    this.invalid = false,
    this.modal = false,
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
  final VoidCallback? onTap;

  /// Runs after a tap anywhere else on the page, once the boxes there have
  /// had it. A finger that scrolls taps nothing.
  final VoidCallback? onTapOutside;

  /// Follows a pointer that can rest over the box. A finger cannot.
  final ValueChanged<bool>? onHover;
  final BoxDrag? drag;

  /// Whether the pointer can drag a copy of the link out of the page.
  final bool draggable;

  /// Follows the focus of the box and everything in it.
  final ValueChanged<bool>? onFocus;

  /// Follows the keys while the box or something in it has the focus.
  final KeyHandler? onKey;

  /// Null leaves the order to the tag. A box with -1 takes the focus only from
  /// code, and one with 0 also from the Tab key.
  final int? tabIndex;
  final bool disabled;

  /// Takes the box and everything in it away from the keyboard and pointer.
  final bool inert;

  /// Text that a browser shows next to the pointer.
  final String? title;

  /// Whether a box with the tag [BoxTag.details] starts unfolded.
  final bool open;
  final ValueChanged<bool>? onToggle;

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
    this.children = const [],
    this.id,
    this.groups = const [],
    this.semantics = const BoxSemantics(),
    this.href,
    this.newTab = false,
    this.relation,
    this.onTap,
    this.onTapOutside,
    this.onHover,
    this.drag,
    this.draggable = true,
    this.onFocus,
    this.onKey,
    this.tabIndex,
    this.disabled = false,
    this.inert = false,
    this.title,
    this.open = false,
    this.onToggle,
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
    String? id,
    List<String> groups = const [],
    BoxSemantics semantics = const BoxSemantics(),
    String? href,
    bool newTab = false,
    VoidCallback? onTap,
    String? title,
    Key? key,
  }) : this(
         tag: tag,
         styles: styles,
         children: [TextRun(text)],
         id: id,
         groups: groups,
         semantics: semantics,
         href: href,
         newTab: newTab,
         onTap: onTap,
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
    super.key,
  });
}

/// A line drawing in the color of the text around it.
class StyledDrawing extends Widget {
  /// The outlines in the notation of an SVG path.
  final List<String> paths;

  /// The side of the square that [paths] are drawn in.
  final double grid;
  final double stroke;

  /// The side of the drawing on the page.
  final double size;
  final List<BoxStyle> styles;
  const StyledDrawing(
    this.paths, {
    this.grid = 24,
    this.stroke = 2,
    this.size = 16,
    this.styles = const [],
    super.key,
  });
}

/// A line of text to fill in. Like [StyledBox] it has no look of its own: no
/// frame, no padding, and the letters of the text around it.
class StyledField extends Widget {
  final TextInputType type;

  /// The text to show. A field without it keeps what the reader types.
  final String? value;
  final String? placeholder, name, id;
  final BoxSemantics semantics;

  /// What a browser may fill in, such as `email`, or `off`.
  final String? autocomplete;
  final bool spellcheck, autofocus, required, readOnly, disabled;

  /// Shows a button that empties the field once it holds text. It needs the
  /// type [TextInputType.search].
  final bool clearable;
  final int? tabIndex;
  final ValueChanged<String>? onChanged, onSubmitted;
  final ValueChanged<bool>? onFocus;
  final KeyHandler? onKey;
  final VoidCallback? onTap;
  final List<BoxStyle> styles;

  /// The look of [placeholder] over that of the field. Only its text fields
  /// and its opacity apply.
  final BoxStyle? placeholderStyle;
  const StyledField({
    this.type = TextInputType.text,
    this.value,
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
    this.clearable = false,
    this.tabIndex,
    this.onChanged,
    this.onSubmitted,
    this.onFocus,
    this.onKey,
    this.onTap,
    this.styles = const [],
    this.placeholderStyle,
    super.key,
  }) : assert(!clearable || type == TextInputType.search);
}

/// Bare text in the look of the [StyledBox] around it.
class TextRun extends Widget {
  final String text;
  const TextRun(this.text, {super.key});
}

/// The colors of the bars of a page that scrolls.
class PageScrollbar {
  final Color thumb, track;
  final bool thin;
  const PageScrollbar({
    required this.thumb,
    this.track = const Color(0x00000000),
    this.thin = true,
  });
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

  /// Whether controls that the platform draws are the dark ones.
  final bool dark;

  /// Space that a link to a place on the page leaves above it.
  final double scrollInset;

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
    this.onKey,
    this.routes,
    super.key,
  });
}
