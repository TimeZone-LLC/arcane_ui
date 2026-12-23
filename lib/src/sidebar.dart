import 'package:arcane_ui/sidebar_face.dart';
import 'package:arcane_ui/src/components.dart';
import 'package:arcane_ui/src/glyph.dart';
import 'package:arcane_ui/src/held_content.dart';
import 'package:arcane_ui/src/icons.dart';
import 'package:arcane_ui/src/runtime.dart';
import 'package:arcane_ui/src/skin.dart';
import 'package:arcane_ui/src/structure.dart';
import 'package:arcane_ui/src/widgets.dart';
import 'package:arcane_ui/src/navigation.dart';
import 'package:arcane_ui_theme/arcane_ui_theme.dart';

/// The rule between two groups of rows.
Widget _divider(BuildContext context) =>
    context.theme.controls.buttonStyle == ButtonStyleId.knowledgeBase
    ? const ArcaneSeparator.subtle(margin: 8)
    : const ArcaneSeparator();

/// A control of the navigation itself, which some skins draw as a row among
/// its links. [open] is the state a tree marks in front of the label.
Button _fold(
  SidebarFace? face, {
  required String name,
  required bool compact,
  required ArcaneGlyph? icon,
  required VoidCallback? onPressed,
  ButtonIconPosition iconPosition = ButtonIconPosition.leading,
  bool inside = true,
  bool? open,
}) {
  final bool row = face != null && face.folds(inside: inside);
  final Button control = Button(
    variant: row ? ButtonVariant.ghost : ButtonVariant.outline,
    icon: icon,
    label: compact ? null : name,
    semanticLabel: name,
    onPressed: onPressed,
    fullWidth: true,
    size: ButtonSize.sm,
    iconPosition: iconPosition,
  );
  return row
      ? SidebarButton(face, control, selected: false, open: open)
      : control;
}

/// A named navigation landmark. Width is capped by the surrounding layout.
class NavigationRegion extends Widget {
  final String label;
  final Widget child;
  final double? width;
  final bool rightSide;
  const NavigationRegion({
    required this.label,
    required this.child,
    this.width,
    this.rightSide = false,
    super.key,
  });
}

/// Shared metadata for buttons and links in navigation regions.
class NavigationAction extends Widget implements ButtonSource {
  @override
  final Button button;
  final Uri? location;

  /// Pass an empty text while the label is enough. A change from or to null
  /// builds a new control, which loses its focus.
  final String? tooltip;
  final bool tabStop, selected, external;
  final bool? expanded;
  const NavigationAction({
    required this.button,
    this.location,
    this.tooltip,
    this.tabStop = true,
    this.external = false,
    this.selected = false,
    this.expanded,
    super.key,
  });
}

class ArcaneSidebar extends StatefulWidget {
  final List<Widget> children;
  final Widget? header, footer;
  final bool collapsed, showCollapseToggle, rightSide;
  final ValueChanged<bool>? onCollapseChanged;
  final void Function()? onToggleCollapse;
  final bool _controlled;
  bool get isCollapsed => collapsed;
  final ValueChanged<Uri>? onNavigate;
  final double width, collapsedWidth;
  final String label;

  const ArcaneSidebar({
    required this.children,
    this.header,
    this.footer,
    this.collapsed = false,
    this.onCollapseChanged,
    this.width = 280,
    this.collapsedWidth = 64,
    this.showCollapseToggle = true,
    this.rightSide = false,
    this.label = 'Navigation',
    this.onNavigate,
    super.key,
  }) : _controlled = false,
       onToggleCollapse = null,
       assert(width > 0 && width < double.infinity),
       assert(collapsedWidth > 0 && collapsedWidth < double.infinity);

  /// Requests changes from the parent. [onToggleCollapse] takes precedence
  /// over [onCollapseChanged]. Only a new [isCollapsed] changes the layout.
  const ArcaneSidebar.controlled({
    required this.children,
    this.header,
    this.footer,
    bool isCollapsed = false,
    this.onToggleCollapse,
    this.onCollapseChanged,
    this.width = 280,
    this.collapsedWidth = 64,
    this.showCollapseToggle = true,
    this.rightSide = false,
    this.label = 'Navigation',
    this.onNavigate,
    super.key,
  }) : _controlled = true,
       collapsed = isCollapsed,
       assert(width > 0 && width < double.infinity),
       assert(collapsedWidth > 0 && collapsedWidth < double.infinity);
  @override
  State<ArcaneSidebar> createState() => _SidebarState();
}

class _SidebarScope extends InheritedWidget {
  final bool collapsed;
  final ValueChanged<Uri>? navigate;
  final SidebarFace? face;
  final Widget? last;

  /// Whether the rows stand in a sidebar, and not alone on the page.
  final bool inside;

  /// Rows of a submenu start past the name of their parent.
  final bool nested;

  /// Whether the rows belong to a panel that opens over the page.
  final bool floating;

  /// The levels above the rows of a terminal tree.
  final List<bool> rails;
  const _SidebarScope(
    this.collapsed,
    this.navigate, {
    this.face,
    this.last,
    this.inside = false,
    this.nested = false,
    this.floating = false,
    this.rails = const [],
    required super.child,
  });
  static _SidebarScope? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_SidebarScope>();
  @override
  bool updateShouldNotify(_SidebarScope oldWidget) =>
      collapsed != oldWidget.collapsed ||
      navigate != oldWidget.navigate ||
      face?.theme != oldWidget.face?.theme ||
      last != oldWidget.last ||
      inside != oldWidget.inside ||
      nested != oldWidget.nested ||
      floating != oldWidget.floating ||
      !identical(rails, oldWidget.rails);
}

/// Whether [context] is inside a sidebar that shows icons only.
bool sidebarCollapsed(BuildContext context) =>
    _SidebarScope.of(context)?.collapsed ?? false;

class _SidebarState extends State<ArcaneSidebar> {
  final Object _header = Object(), _footer = Object();
  late bool collapsed = widget.collapsed;
  @override
  void didUpdateWidget(ArcaneSidebar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget._controlled || oldWidget.collapsed != widget.collapsed) {
      collapsed = widget.collapsed;
    }
  }

  void toggle(ArcaneSidebar source) {
    if (!mounted || !identical(source, widget)) return;
    final request = source.onToggleCollapse;
    if (request != null) {
      request();
      return;
    }
    final next = !collapsed;
    if (!source._controlled) setState(() => collapsed = next);
    source.onCollapseChanged?.call(next);
  }

  @override
  Widget build(BuildContext context) {
    final w = widget;
    final Widget? header = switch (w.header) {
      final Widget part? => HeldContent.wrap(_header, part),
      _ => null,
    };
    final Widget? footer = switch (w.footer) {
      final Widget part? => HeldContent.wrap(_footer, part),
      _ => null,
    };
    final action = collapsed ? 'Expand sidebar' : 'Collapse sidebar';
    final face = SidebarFace.resolve(context.theme);
    final bool tree = !collapsed && face?.ascii == true;
    final items = <Widget>[
      if (w.showCollapseToggle)
        NavigationAction(
          expanded: !collapsed,
          tooltip: collapsed ? action : '',
          button: _fold(
            face,
            name: action,
            compact: collapsed,
            icon: tree
                ? null
                : collapsed != w.rightSide
                ? ArcaneIcon.chevronRight()
                : ArcaneIcon.chevronLeft(),
            open: tree ? true : null,
            onPressed:
                w._controlled &&
                    w.onToggleCollapse == null &&
                    w.onCollapseChanged == null
                ? null
                : () => toggle(w),
          ),
        ),
      ...w.children,
    ];
    return NavigationRegion(
      width: collapsed ? w.collapsedWidth : w.width,
      rightSide: w.rightSide,
      label: w.label,
      child: _SidebarScope(
        collapsed,
        w.onNavigate,
        face: face,
        last: w.children.lastOrNull,
        inside: true,
        child:
            face?.panel(
              HeldContent(
                slot: this,
                child: Collection(gap: face.gap, children: items),
              ),
              header: header,
              footer: footer,
              right: w.rightSide,
              compact: collapsed,
            ) ??
            Collection(gap: 8, children: [?header, ...items, ?footer]),
      ),
    );
  }
}

class ArcaneSidebarGroup extends StatelessWidget {
  final String? label;
  final List<Widget> children;
  final bool collapsed;
  const ArcaneSidebarGroup({
    this.label,
    required this.children,
    this.collapsed = false,
    super.key,
  });
  @override
  Widget build(BuildContext context) {
    final scope = _SidebarScope.of(context);
    final compact = collapsed || (scope?.collapsed ?? false);
    final SidebarFace? face = SidebarFace.resolve(context.theme);
    final group = Collection(
      gap: scope?.face?.rowGap ?? 4,
      children: [
        if (label case final String text when !compact)
          face == null
              ? SidebarFace.plainTitle(text, muted: true)
              : scope?.inside ?? false
              ? face.heading(text, muted: true)
              : face.title(text, muted: true),
        ...children,
      ],
    );
    return _SidebarScope(
      compact,
      scope?.navigate,
      face: scope?.face,
      last: children.lastOrNull,
      inside: scope?.inside ?? false,
      child: group,
    );
  }
}

class ArcaneSidebarItem extends StatelessWidget {
  final String label;
  final ArcaneGlyph? icon;
  final VoidCallback? onTap;

  /// Follows a relative [href]. The surrounding sidebar supplies its own.
  final ValueChanged<Uri>? onNavigate;
  final String? href, badge, tooltip;

  /// Secondary text at the end of the row, such as an author or a path.
  final String? detail;
  final bool selected, disabled, collapsed, tabStop, isExternal;

  /// A row of a dropdown, which marks the active row the way menus do.
  final bool menu;
  const ArcaneSidebarItem({
    required this.label,
    this.icon,
    this.onTap,
    this.onNavigate,
    this.href,
    this.detail,
    this.selected = false,
    this.disabled = false,
    this.badge,
    this.collapsed = false,
    this.tooltip,
    this.tabStop = true,
    this.isExternal = false,
    this.menu = false,
    super.key,
  });

  Uri? get destination =>
      disabled || onTap != null ? null : linkDestination(href);

  @override
  NavigationAction build(BuildContext context) {
    final scope = _SidebarScope.of(context);
    final compact = collapsed || (scope?.collapsed ?? false);
    final text = badge == null ? label : '$label ($badge)';
    final name = detail == null ? text : '$text, $detail';
    final uri = destination;
    final navigate = onNavigate ?? scope?.navigate;
    final action = onTap ?? linkAction(context, uri, label, navigate: navigate);
    final face = scope?.face ?? SidebarFace.resolve(context.theme);
    // Navigation skins set the detail themselves.
    final String? end = compact || face != null ? null : detail;
    final ButtonVariant variant = selected
        ? ButtonVariant.primary
        : ButtonVariant.ghost;
    final TextStyle ink = TextStyle(
      color: Color(context.theme.colors.foreground(variant)),
    );
    final button = Button(
      variant: variant,
      label: compact || end != null ? null : text,
      semanticLabel: name,
      icon: end != null
          ? null
          : icon ?? (compact ? ArcaneIcon.fileText() : null),
      child: end == null
          ? null
          : SizedBox(
              width: double.infinity,
              child: Row(
                spacing: 8,
                children: [
                  ?icon,
                  // A long detail moves below the label.
                  Expanded(
                    child: Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      children: [
                        Text(text, selectable: false, style: ink),
                        Text(
                          end,
                          muted: true,
                          selectable: false,
                          style: selected ? ink : null,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
      disabled: disabled,
      fullWidth: true,
      size: ButtonSize.sm,
      onPressed: action,
      onNavigate: isExternal ? null : navigate,
    );
    return NavigationAction(
      location: uri,
      external: isExternal,
      tabStop: tabStop,
      selected: selected,
      // A row of a dropdown never folds.
      tooltip:
          tooltip ?? (compact ? name : (scope?.floating ?? false ? null : '')),
      button: face == null
          ? button
          : SidebarButton(
              face,
              button,
              detail: compact ? null : detail,
              selected: selected,
              nested: scope?.nested ?? false,
              divided:
                  scope == null ||
                  !scope.floating &&
                      (scope.nested || !identical(scope.last, this)),
              menu: menu,
              rails: scope?.rails ?? const [],
              branch: switch (scope?.last) {
                null => null,
                final Widget end when identical(end, this) => SidebarBranch.end,
                _ => SidebarBranch.fork,
              },
            ),
    );
  }
}

class ArcaneSidebarExpanded extends StatelessWidget {
  final List<Widget> children;
  const ArcaneSidebarExpanded({required this.children, super.key});
  @override
  Widget build(BuildContext context) =>
      _SidebarScope.of(context)?.collapsed == true
      ? const SizedBox.shrink()
      : Collection(gap: 4, children: children);
}

class ArcaneSidebarCollapsed extends StatelessWidget {
  final List<Widget> children;
  const ArcaneSidebarCollapsed({required this.children, super.key});
  @override
  Widget build(BuildContext context) =>
      _SidebarScope.of(context)?.collapsed == true
      ? Collection(gap: 4, children: children)
      : const SizedBox.shrink();
}

class ArcaneSidebarSeparator extends StatelessWidget {
  const ArcaneSidebarSeparator({super.key});
  @override
  Widget build(BuildContext context) => _divider(context);
}

class ArcaneSidebarSubMenu extends StatefulWidget {
  final String label;
  final ArcaneGlyph? icon;
  final List<Widget> children;
  final bool defaultOpen, collapsed;
  final String? badge;
  const ArcaneSidebarSubMenu({
    required this.label,
    required this.children,
    this.icon,
    this.defaultOpen = false,
    this.collapsed = false,
    this.badge,
    super.key,
  });
  @override
  State<ArcaneSidebarSubMenu> createState() => _SubMenuState();
}

class _SubMenuState extends State<ArcaneSidebarSubMenu> {
  late bool open = widget.defaultOpen;
  @override
  Widget build(BuildContext context) {
    final w = widget;
    final scope = _SidebarScope.of(context);
    final compact = w.collapsed || (scope?.collapsed ?? false);
    final name = w.badge == null ? w.label : '${w.label} (${w.badge})';
    final face = scope?.face ?? SidebarFace.resolve(context.theme);
    final arrow = open ? ArcaneIcon.chevronDown() : ArcaneIcon.chevronRight();
    final bool inside = scope?.inside ?? false;
    final double gap = face?.rowGap ?? 4;
    final double inset = compact ? 0 : face?.submenuInset(inside: inside) ?? 0;
    final rows = Collection(gap: gap, children: w.children);
    final bool tree = !compact && face != null && (face.ascii || face.classic);
    return Collection(
      gap: gap,
      children: [
        NavigationAction(
          expanded: open,
          tooltip: compact ? name : '',
          button: _fold(
            face,
            inside: inside,
            name: name,
            compact: compact,
            icon: compact
                ? w.icon ?? arrow
                : !tree
                ? arrow
                : face.classic
                ? w.icon
                : null,
            // Shadcn and the families with buttons put the arrow at the end.
            iconPosition:
                face != null && !face.shadcn && face.folds(inside: inside)
                ? ButtonIconPosition.leading
                : ButtonIconPosition.trailing,
            open: tree ? open : null,
            onPressed: () => setState(() => open = !open),
          ),
        ),
        if (open)
          _SidebarScope(
            compact,
            scope?.navigate,
            face: face,
            last: w.children.lastOrNull,
            inside: inside,
            nested: true,
            // Past the stem that the submenu itself hangs from.
            rails: face?.classic == true ? const [false] : const [],
            child: inset == 0
                ? rows
                : Row(
                    children: [
                      SizedBox(width: inset),
                      Expanded(child: rows),
                    ],
                  ),
          ),
      ],
    );
  }
}

class ArcaneSidebarSection extends StatelessWidget {
  final String label;
  final ArcaneGlyph? icon;
  final List<Widget> children;
  const ArcaneSidebarSection({
    required this.label,
    required this.children,
    this.icon,
    super.key,
  });
  @override
  Widget build(BuildContext context) {
    final _SidebarScope? scope = _SidebarScope.of(context);
    final SidebarFace? face = SidebarFace.resolve(context.theme);
    final bool compact = scope?.collapsed ?? false;
    final Widget group = Collection(
      gap: switch (scope?.face?.style) {
        ButtonStyleId.win95 => 0,
        ButtonStyleId.shadcn || ButtonStyleId.studio => 2,
        _ => 6,
      },
      children: [
        if (!compact)
          face?.heading(label, icon: icon, inside: scope?.inside ?? false) ??
              SidebarFace.beside(icon, SidebarFace.plainTitle(label)),
        ...children,
      ],
    );
    if (face == null || !face.ascii && !face.classic) return group;
    // The branches of a tree end with their section.
    return _SidebarScope(
      compact,
      scope?.navigate,
      face: scope?.face,
      last: children.lastOrNull,
      inside: scope?.inside ?? false,
      rails: scope?.rails ?? const [],
      child: group,
    );
  }
}

/// Represents a heading entry for the table of contents.
class TocEntry {
  /// The unique ID for the heading (used for anchor links).
  final String id;

  /// The display text of the heading.
  final String text;

  /// The depth level (1-6 corresponding to h1-h6).
  final int depth;

  /// Child entries for nested headings.
  final List<TocEntry> children;

  const TocEntry({
    required this.id,
    required this.text,
    required this.depth,
    this.children = const [],
  });

  /// Create a TocEntry from a map (for JSON deserialization).
  factory TocEntry.fromJson(Map<String, dynamic> json) {
    return TocEntry(
      id: json['id'] as String,
      text: json['text'] as String,
      depth: json['depth'] as int? ?? 2,
      children:
          (json['children'] as List<dynamic>?)
              ?.map((dynamic e) => TocEntry.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const [],
    );
  }

  /// Convert to JSON map.
  Map<String, dynamic> toJson() => {
    'id': id,
    'text': text,
    'depth': depth,
    'children': children.map((TocEntry e) => e.toJson()).toList(),
  };
}

/// Supply onNavigate to connect a heading to a scroll controller or router.
/// Without it, the web host emits document fragment links.
class ArcaneToc extends StatelessWidget {
  final List<TocEntry> entries;
  final String title;
  final bool showTreeLines;
  final Widget? customContent;
  final ValueChanged<String>? onNavigate;
  final String? activeId;
  const ArcaneToc({
    this.entries = const [],
    this.title = 'On this page',
    this.showTreeLines = true,
    this.customContent,
    this.onNavigate,
    this.activeId,
    super.key,
  });
  const ArcaneToc.custom({
    required Widget content,
    String title = 'On this page',
    bool showTreeLines = true,
    Key? key,
  }) : this(
         customContent: content,
         title: title,
         showTreeLines: showTreeLines,
         key: key,
       );

  ArcaneSidebarItem _link(TocEntry node, [ArcaneGlyph? icon]) =>
      ArcaneSidebarItem(
        label: node.text,
        selected: node.id == activeId,
        href: Uri(fragment: node.id).toString(),
        onTap: onNavigate == null ? null : () => onNavigate!(node.id),
        icon: icon,
      );

  Iterable<Widget> links(
    List<TocEntry> nodes,
    int level, {
    required bool arrows,
  }) sync* {
    for (final node in nodes) {
      final Widget item = _link(
        node,
        arrows && level > 0 ? ArcaneIcon.cornerDownRight() : null,
      );
      yield level == 0
          ? item
          : Row(
              children: <Widget>[
                SizedBox(width: 12.0 * level.clamp(0, 5)),
                Expanded(child: item),
              ],
            );
      yield* links(node.children, level + 1, arrows: arrows);
    }
  }

  /// Terminal rows carry the lines of the levels above them.
  Iterable<Widget> _branches(List<TocEntry> nodes, List<bool> rails) sync* {
    for (final node in nodes) {
      final ArcaneSidebarItem link = _link(node);
      final bool end = identical(node, nodes.last);
      yield _SidebarScope(
        false,
        null,
        last: end ? link : const SizedBox.shrink(),
        rails: rails,
        child: link,
      );
      yield* _branches(node.children, [...rails, !end]);
    }
  }

  @override
  Widget build(BuildContext context) {
    final SidebarFace? face = SidebarFace.resolve(context.theme);
    final Widget words = face?.title(title) ?? SidebarFace.plainTitle(title);
    if (showTreeLines && customContent == null && face?.ascii == true) {
      return NavigationRegion(
        label: title,
        child: Collection(
          gap: 4,
          children: [words, ..._branches(entries, const [])],
        ),
      );
    }
    // Shadcn shows the levels by their indent alone.
    final bool plain = face?.shadcn == true;
    final bool close = plain || face?.studio == true;
    final List<Widget> rows = links(
      entries,
      0,
      arrows: showTreeLines && !plain,
    ).toList();
    return NavigationRegion(
      label: title,
      child: _SidebarScope(
        false,
        null,
        last: switch (rows.lastOrNull) {
          Row(children: [..., Expanded(:final Widget child)]) => child,
          final Widget? item => item,
        },
        child: Collection(
          gap: close ? 2 : 4,
          children: [
            words,
            if (customContent case final Widget content) content else ...rows,
          ],
        ),
      ),
    );
  }
}

/// An anchored navigation panel. Content may include arbitrary shared widgets.
class ArcaneNavDropdown extends Widget {
  final String label;
  final double width;
  final Widget content;
  final bool alignRight;
  final ValueChanged<Uri>? onNavigate;
  const ArcaneNavDropdown({
    required this.label,
    required this.width,
    required this.content,
    this.alignRight = false,
    this.onNavigate,
    super.key,
  }) : assert(width > 0 && width < double.infinity);

  Button trigger(ArcaneTheme theme, VoidCallback toggle) => Button(
    // The same quiet trigger as a menu beside it.
    variant: switch (theme.controls.buttonStyle) {
      ButtonStyleId.minimalism => ButtonVariant.ghost,
      ButtonStyleId.arcane ||
      ButtonStyleId.studio when Skin.covers(theme) => ButtonVariant.ghost,
      _ => ButtonVariant.outline,
    },
    label: label,
    icon: ArcaneIcon.chevronDown(),
    iconPosition: ButtonIconPosition.trailing,
    onPressed: toggle,
  );

  Widget panel(VoidCallback close) {
    final navigate = onNavigate;
    return _SidebarScope(
      false,
      navigate == null
          ? null
          : (uri) {
              close();
              navigate(uri);
            },
      floating: true,
      child: content,
    );
  }
}

class ArcaneDropdownSectionHeader extends StatelessWidget {
  final String title;
  const ArcaneDropdownSectionHeader({required this.title, super.key});
  @override
  Widget build(BuildContext context) =>
      SidebarFace.resolve(context.theme)?.menuHeading(title) ??
      SidebarFace.plainTitle(title);
}

class ArcaneDropdownDivider extends StatelessWidget {
  const ArcaneDropdownDivider({super.key});
  @override
  Widget build(BuildContext context) => _divider(context);
}

enum ArcaneDropdownItemStyle { simple, compact }

class ArcaneDropdownItem extends StatelessWidget {
  final String label, href;
  final ArcaneGlyph icon;
  final String? description;
  final bool isExternal;
  final ArcaneDropdownItemStyle variant;
  const ArcaneDropdownItem({
    required this.label,
    required this.href,
    required this.icon,
    this.description,
    this.isExternal = false,
    this.variant = ArcaneDropdownItemStyle.simple,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final compact = variant == ArcaneDropdownItemStyle.compact;
    final SidebarFace? face = SidebarFace.resolve(context.theme);
    if (face != null && face.minimal) {
      return ArcaneSidebarItem(
        label: label,
        icon: compact ? icon.sized(IconSize.sm) : icon,
        href: href,
        detail: compact ? null : description,
        tooltip: compact ? description : null,
        isExternal: isExternal,
        menu: true,
      );
    }
    final bool small =
        compact ||
        face != null && (face.arcane || face.classic || face.studio) ||
        context.theme.controls.buttonStyle == ButtonStyleId.knowledgeBase;
    final item = ArcaneSidebarItem(
      label: label,
      icon: small ? icon.sized(IconSize.sm) : icon,
      href: href,
      tooltip: compact ? description : null,
      isExternal: isExternal,
      menu: true,
    );
    final String? note = compact ? null : description;
    if (face != null && (face.shadcn || face.studio) && note != null) {
      final action = item.build(context);
      return NavigationAction(
        location: action.location,
        external: action.external,
        tabStop: action.tabStop,
        button: SidebarButton(
          face,
          action.button,
          selected: false,
          menu: true,
          note: note,
        ),
      );
    }
    final EdgeInsets? inset = face?.noteInset(icon);
    return Collection(
      gap: inset == null
          ? 6
          : face!.neon || face.comic
          ? 2
          : 0,
      children: [
        item,
        if (note != null)
          if (inset == null)
            Text(note, muted: true)
          else
            Padding(
              padding: inset,
              child: Text(
                note,
                muted: true,
                size: face!.classic || face.book ? null : FontSize.sm,
                style: face.book
                    ? const TextStyle(fontSize: 14, height: 1.4)
                    : null,
              ),
            ),
      ],
    );
  }
}
