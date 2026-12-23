import 'dart:math' as math;

import 'package:arcane_ui/comic_face.dart';
import 'package:arcane_ui/src/ascii_panel.dart';
import 'package:arcane_ui/src/browsing.dart';
import 'package:arcane_ui/src/components.dart';
import 'package:arcane_ui/src/runtime.dart';
import 'package:arcane_ui/src/skin.dart';
import 'package:arcane_ui/src/widgets.dart';
import 'package:arcane_ui_theme/arcane_ui_theme.dart';

enum ScrollRailPosition { left, right }

enum ScrollRailSize {
  narrow(200),
  sm(240),
  md(280),
  lg(320),
  xl(360);

  final double pixels;
  const ScrollRailSize(this.pixels);
}

class ArcaneScrollRail extends StatelessWidget {
  final List<Widget> children;
  final ScrollRailPosition position;
  final ScrollRailSize size;
  final double? width;
  final double height, topOffset, bottomOffset;
  final bool showBorder, customScrollbar;
  final Color? background;
  final EdgeInsets padding;
  final String? scrollPersistenceId;
  final String label;

  const ArcaneScrollRail({
    required this.children,
    this.position = ScrollRailPosition.left,
    this.size = ScrollRailSize.md,
    this.width,
    this.height = 320,
    this.topOffset = 0,
    this.bottomOffset = 0,
    this.showBorder = true,
    this.background,
    this.padding = const EdgeInsets.all(16),
    this.customScrollbar = true,
    this.scrollPersistenceId,
    this.label = 'Navigation rail',
    super.key,
  }) : assert(width == null || width > 0),
       assert(height > 0 && height < double.infinity),
       assert(topOffset >= 0 && bottomOffset >= 0);

  const ArcaneScrollRail.left({
    required List<Widget> children,
    ScrollRailSize size = ScrollRailSize.md,
    double? width,
    double height = 320,
    double topOffset = 0,
    double bottomOffset = 0,
    bool showBorder = true,
    Color? background,
    EdgeInsets padding = const EdgeInsets.all(16),
    bool customScrollbar = true,
    String? scrollPersistenceId,
    String label = 'Navigation rail',
    Key? key,
  }) : this(
         children: children,
         position: ScrollRailPosition.left,
         size: size,
         width: width,
         height: height,
         topOffset: topOffset,
         bottomOffset: bottomOffset,
         showBorder: showBorder,
         background: background,
         padding: padding,
         customScrollbar: customScrollbar,
         scrollPersistenceId: scrollPersistenceId,
         label: label,
         key: key,
       );
  const ArcaneScrollRail.right({
    required List<Widget> children,
    ScrollRailSize size = ScrollRailSize.md,
    double? width,
    double height = 320,
    double topOffset = 0,
    double bottomOffset = 0,
    bool showBorder = true,
    Color? background,
    EdgeInsets padding = const EdgeInsets.all(16),
    bool customScrollbar = true,
    String? scrollPersistenceId,
    String label = 'Navigation rail',
    Key? key,
  }) : this(
         children: children,
         position: ScrollRailPosition.right,
         size: size,
         width: width,
         height: height,
         topOffset: topOffset,
         bottomOffset: bottomOffset,
         showBorder: showBorder,
         background: background,
         padding: padding,
         customScrollbar: customScrollbar,
         scrollPersistenceId: scrollPersistenceId,
         label: label,
         key: key,
       );
  @override
  Widget build(BuildContext context) {
    final ArcaneTheme theme = context.theme;
    final Skin? skin = Skin.covers(theme) ? Skin(theme) : null;
    final bool drawn = showBorder && skin?.ascii == true;
    final bool rows = skin?.shadcn == true || skin?.studio == true;
    final Color fill = background ?? Color(theme.colors.surface);
    final Widget list = ArcaneScrollArea(
      label: label,
      // The frame already stands a cell clear of the rows.
      padding: drawn ? const EdgeInsets.only(right: 8) : padding,
      height: drawn ? math.max(64, height - 32) : height,
      scrollPersistenceId: scrollPersistenceId,
      scrollbar: customScrollbar
          ? ScrollbarVisibility.hover
          : ScrollbarVisibility.auto_,
      child: Collection(
        gap: drawn
            ? 0
            : rows
            ? 2
            : 8,
        children: children,
      ),
    );
    return Align(
      alignment: position == ScrollRailPosition.left
          ? Alignment.topLeft
          : Alignment.topRight,
      child: Container(
        width: width ?? size.pixels,
        margin: EdgeInsets.only(top: topOffset, bottom: bottomOffset),
        // The scroll area of a Win95 rail draws the well around it.
        decoration: skin?.classic == true
            ? null
            : (showBorder ? comicPanel(theme, fill: fill.value) : null) ??
                  BoxDecoration(
                    color: fill,
                    border: !showBorder || drawn
                        ? null
                        : skin?.panelBorder(theme.borderColor) ??
                              Border.all(color: Color(theme.borderColor)),
                    borderRadius:
                        theme.controls.buttonStyle == ButtonStyleId.arcane ||
                            showBorder && rows
                        ? Radius.md
                        : null,
                  ),
        child: drawn
            ? asciiPanel(theme, list, horizontal: 14, vertical: 16)
            : list,
      ),
    );
  }
}

/// Ordinary rail content gets its own scroll viewport. An existing
/// ArcaneScrollRail retains its own scrolling, padding and persistence policy.
class ArcaneScrollRailLayout extends StatelessWidget {
  final Widget rail, child;
  final ScrollRailPosition railPosition;
  final ScrollRailSize railSize;
  final double? railWidth;
  final double headerHeight;
  final bool showBorder;
  final Color? railBackground, contentBackground;
  const ArcaneScrollRailLayout({
    required this.rail,
    required this.child,
    this.railPosition = ScrollRailPosition.left,
    this.railSize = ScrollRailSize.md,
    this.railWidth,
    this.headerHeight = 0,
    this.showBorder = true,
    this.railBackground,
    this.contentBackground,
    super.key,
  }) : assert(headerHeight >= 0),
       assert(railWidth == null || railWidth > 0);

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(top: headerHeight),
    child: LayoutBuilder(
      builder: (_, size) {
        final compact = size.category == WidthClass.compact;
        final width = compact
            ? size.maxWidth
            : math.min(size.maxWidth * 0.42, railWidth ?? railSize.pixels);
        final side = SizedBox(
          key: const Key('rail'),
          width: width,
          child: rail is ArcaneScrollRail
              ? rail
              : ArcaneScrollRail(
                  position: railPosition,
                  width: width,
                  background: railBackground,
                  height: compact ? 180 : 320,
                  showBorder: showBorder,
                  children: [rail],
                ),
        );
        // Preserve both subtrees while the host measures the available
        // width. Replacing the rail here loses input before the scroll event.
        final body = Flexible(
          key: const Key('content'),
          flex: compact ? 0 : 1,
          fit: compact ? FlexFit.loose : FlexFit.tight,
          child: Container(color: contentBackground, child: child),
        );
        final first = compact || railPosition == ScrollRailPosition.left;
        return Flex(
          direction: compact ? Axis.vertical : Axis.horizontal,
          mainAxisSize: compact ? MainAxisSize.min : MainAxisSize.max,
          crossAxisAlignment: compact
              ? CrossAxisAlignment.stretch
              : CrossAxisAlignment.start,
          spacing: 16,
          children: first ? [side, body] : [body, side],
        );
      },
    ),
  );
}
