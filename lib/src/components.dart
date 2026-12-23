import 'dart:math' as math;

import 'package:arcane_ui/src/art.dart' show asciiWaveform;

import 'package:arcane_ui/calendar_face.dart';
import 'package:arcane_ui/card_face.dart' show CardFace;
import 'package:arcane_ui/comic_face.dart';
import 'package:arcane_ui/neon_face.dart';
import 'package:arcane_ui/pagination_face.dart';
import 'package:arcane_ui/src/bevel.dart';
import 'package:arcane_ui/src/runtime.dart';
import 'package:arcane_ui/src/skin.dart';
import 'package:arcane_ui/src/fields.dart' show ArcaneFieldScope;
import 'package:arcane_ui/src/glyph.dart';
import 'package:arcane_ui/src/icons.dart';
import 'package:arcane_ui/src/navigation.dart';
import 'package:arcane_ui/src/text_width.dart';
import 'package:arcane_ui/src/widgets.dart';
import 'package:arcane_ui/studio_face.dart';
import 'package:arcane_ui_theme/arcane_ui_theme.dart';

export 'package:arcane_ui/src/data_table.dart';

part 'package:arcane_ui/src/chart_layout.dart';

class Collection extends StatelessWidget {
  final List<Widget> children;
  final double gap;
  final bool fillWidth;
  const Collection({
    this.children = const [],
    this.gap = 16,
    this.fillWidth = true,
    super.key,
  });
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: fillWidth
        ? CrossAxisAlignment.stretch
        : CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    spacing: gap,
    children: children,
  );
}

class ArcaneCheckbox extends StatelessWidget {
  final bool checked, disabled;
  final String? id, label, ariaLabel, group, value, description;
  final ComponentSize size;
  final ColorVariant color;
  final ValueChanged<bool>? onChanged;
  const ArcaneCheckbox({
    this.id,
    required this.checked,
    this.label,
    this.ariaLabel,
    this.description,
    this.size = ComponentSize.md,
    this.color = ColorVariant.primary,
    this.disabled = false,
    this.group,
    this.value,
    this.onChanged,
    super.key,
  });
  const ArcaneCheckbox.primary({
    this.id,
    required this.checked,
    this.label,
    this.ariaLabel,
    this.description,
    this.size = ComponentSize.md,

    this.disabled = false,
    this.group,
    this.value,
    this.onChanged,
    super.key,
  }) : color = ColorVariant.primary;
  const ArcaneCheckbox.success({
    this.id,
    required this.checked,
    this.label,
    this.ariaLabel,
    this.description,
    this.size = ComponentSize.md,

    this.disabled = false,
    this.group,
    this.value,
    this.onChanged,
    super.key,
  }) : color = ColorVariant.success;
  const ArcaneCheckbox.warning({
    this.id,
    required this.checked,
    this.label,
    this.ariaLabel,
    this.description,
    this.size = ComponentSize.md,

    this.disabled = false,
    this.group,
    this.value,
    this.onChanged,
    super.key,
  }) : color = ColorVariant.warning;
  const ArcaneCheckbox.destructive({
    this.id,
    required this.checked,
    this.label,
    this.ariaLabel,
    this.description,
    this.size = ComponentSize.md,

    this.disabled = false,
    this.group,
    this.value,
    this.onChanged,
    super.key,
  }) : color = ColorVariant.destructive;
  @override
  Widget build(BuildContext context) => ArcaneFieldScope.bind(
    context,
    this,
    Checkbox(
      id: id,
      label: label ?? '',
      ariaLabel: ariaLabel,
      description: description,
      value: checked,
      size: size,
      color: color,
      group: group,
      itemValue: value,
      onChanged: disabled ? null : onChanged,
    ),
  );
}

class ArcaneToggleSwitch extends StatelessWidget {
  /// Explicit input ID when the renderer's logical ID is different.
  final String? controlId;

  /// Space-separated IDs of additional descriptions in the web host.
  final String? describedBy;
  final bool invalid;
  String? get inputId => controlId ?? id;

  final bool value, disabled, labelLeft;
  final String? id, label, ariaLabel, group, itemValue;
  final ComponentSize size;
  final ColorVariant color;

  /// Names of the two states, for the families that write them in the switch.
  final (String on, String off) states;
  final ValueChanged<bool>? onChanged;
  const ArcaneToggleSwitch({
    this.id,
    this.controlId,
    this.describedBy,
    this.invalid = false,
    required this.value,
    this.label,
    this.ariaLabel,
    this.labelLeft = false,
    this.states = const ('On', 'Off'),
    this.size = ComponentSize.md,
    this.color = ColorVariant.primary,
    this.disabled = false,
    this.group,
    this.itemValue,
    this.onChanged,
    super.key,
  });
  const ArcaneToggleSwitch.primary({
    this.id,
    this.controlId,
    this.describedBy,
    this.invalid = false,
    required this.value,
    this.label,
    this.ariaLabel,
    this.labelLeft = false,
    this.states = const ('On', 'Off'),
    this.size = ComponentSize.md,

    this.disabled = false,
    this.group,
    this.itemValue,
    this.onChanged,
    super.key,
  }) : color = ColorVariant.primary;
  const ArcaneToggleSwitch.success({
    this.id,
    this.controlId,
    this.describedBy,
    this.invalid = false,
    required this.value,
    this.label,
    this.ariaLabel,
    this.labelLeft = false,
    this.states = const ('On', 'Off'),
    this.size = ComponentSize.md,

    this.disabled = false,
    this.group,
    this.itemValue,
    this.onChanged,
    super.key,
  }) : color = ColorVariant.success;
  const ArcaneToggleSwitch.warning({
    this.id,
    this.controlId,
    this.describedBy,
    this.invalid = false,
    required this.value,
    this.label,
    this.ariaLabel,
    this.labelLeft = false,
    this.states = const ('On', 'Off'),
    this.size = ComponentSize.md,

    this.disabled = false,
    this.group,
    this.itemValue,
    this.onChanged,
    super.key,
  }) : color = ColorVariant.warning;
  const ArcaneToggleSwitch.destructive({
    this.id,
    this.controlId,
    this.describedBy,
    this.invalid = false,
    required this.value,
    this.label,
    this.ariaLabel,
    this.labelLeft = false,
    this.states = const ('On', 'Off'),
    this.size = ComponentSize.md,

    this.disabled = false,
    this.group,
    this.itemValue,
    this.onChanged,
    super.key,
  }) : color = ColorVariant.destructive;
  @override
  Widget build(BuildContext context) => ArcaneFieldScope.bind(
    context,
    this,
    ToggleSwitch(
      id: inputId,
      describedBy: describedBy,
      invalid: invalid,
      label: label ?? '',
      ariaLabel: ariaLabel,
      labelLeft: labelLeft,
      states: states,
      value: value,
      size: size,
      color: color,
      group: group,
      itemValue: itemValue,
      onChanged: disabled ? null : onChanged,
    ),
  );
}

class ArcaneScaffold extends StatelessWidget {
  final String? title;
  final Widget? navigation, actions, sidebar, secondary, footer, floatingAction;
  final Widget body;
  const ArcaneScaffold({
    this.title,
    this.navigation,
    this.actions,
    this.sidebar,
    required this.body,
    this.secondary,
    this.footer,
    this.floatingAction,
    super.key,
  });
  @override
  Widget build(BuildContext context) => SafeArea(
    child: Stack(
      children: [
        LayoutBuilder(
          builder: (c, b) {
            final content = [?sidebar, body, ?secondary];
            return Collection(
              children: [
                if (title != null) Text(title!, heading: true),
                ?navigation,
                ?actions,
                if (b.maxWidth < 800)
                  Collection(children: content)
                else
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: c.theme.gap,
                    children: [
                      for (final pane in content)
                        Expanded(
                          flex: identical(body, pane) ? 3 : 1,
                          child: pane,
                        ),
                    ],
                  ),
                ?footer,
              ],
            );
          },
        ),
        if (floatingAction != null)
          Positioned(right: 16, bottom: 16, child: floatingAction!),
      ],
    ),
  );
}

class ArcaneTabBarItem {
  final String label;
  final ArcaneGlyph? icon;
  final String? badge;
  final bool disabled;
  const ArcaneTabBarItem({
    required this.label,
    this.icon,
    this.badge,
    this.disabled = false,
  });
  String get caption => [label, ?badge].join(' ');
}

/// Host adapters handle focus and semantics. Selection is owned by the caller.
class ArcaneTabBar extends Widget {
  final List<ArcaneTabBarItem> tabs;
  final int selectedIndex;
  final ValueChanged<int> onChanged;
  final bool fill;

  /// Space between the strip and the selected panel. Defaults to the theme.
  final double? panelGap;
  final String? label;
  final Widget? panel;
  const ArcaneTabBar({
    required this.tabs,
    required this.selectedIndex,
    required this.onChanged,
    this.fill = false,
    this.panelGap,
    this.label,
    this.panel,
    super.key,
  }) : assert(panelGap == null || panelGap >= 0),
       _controlled = false;

  // A controlled panel can remain visible after its tab becomes disabled.
  // Keyboard entry should still land on an enabled tab.
  ArcaneTabBar._controlled(ArcaneTabs owner)
    : tabs = owner.tabs,
      selectedIndex = owner.selectedIndex!,
      onChanged = ((i) => owner.onChanged?.call(i)),
      fill = owner.fill,
      panelGap = owner.panelGap,
      label = owner.label,
      panel = owner.selectedIndex! < 0
          ? null
          : owner.tabs.elementAtOrNull(owner.selectedIndex!)?.content,
      _controlled = true;

  final bool _controlled;
  int get active =>
      _controlled ? (panel == null ? -1 : selectedIndex) : tabStop;
  int get tabStop => resolveIndex(tabs, selectedIndex);
  static int resolveIndex(List<ArcaneTabBarItem> tabs, int index) {
    if (tabs.isEmpty) return -1;
    final start = index.clamp(0, tabs.length - 1);
    for (var i = 0; i < tabs.length; i++) {
      final candidate = (start + i) % tabs.length;
      if (!tabs[candidate].disabled) return candidate;
    }
    return -1;
  }

  int? destination(int from, String key, {bool rtl = false}) {
    if (tabs.isEmpty) return null;
    if (key == 'Home') {
      return tabs.indexWhere((tab) => !tab.disabled).nonNegative;
    }
    if (key == 'End') {
      return tabs.lastIndexWhere((tab) => !tab.disabled).nonNegative;
    }
    if (key != 'ArrowLeft' && key != 'ArrowRight') return null;
    final step = (key == 'ArrowRight') != rtl ? 1 : -1;
    for (var i = 1; i <= tabs.length; i++) {
      final index = (from + step * i) % tabs.length;
      if (!tabs[index].disabled) return index;
    }
    return null;
  }

  void select(int index) {
    if (index >= 0 &&
        index < tabs.length &&
        !tabs[index].disabled &&
        (_controlled || index != active)) {
      onChanged(index);
    }
  }
}

extension on int {
  int? get nonNegative => this < 0 ? null : this;
}

class ArcaneTabItem extends ArcaneTabBarItem {
  final Widget content;
  const ArcaneTabItem({
    required super.label,
    required this.content,
    super.icon,
    super.badge,
    super.disabled,
  });
}

class ArcaneTabs extends StatefulWidget {
  final List<ArcaneTabItem> tabs;
  final int initialIndex;
  final int? selectedIndex;
  final String? label;
  final ValueChanged<int>? onChanged;
  final bool fill;

  /// Space between the strip and the selected panel. Defaults to the theme.
  final double? panelGap;
  const ArcaneTabs({
    required this.tabs,
    this.initialIndex = 0,
    this.label,
    this.onChanged,
    this.fill = false,
    this.panelGap,
    super.key,
  }) : assert(panelGap == null || panelGap >= 0),
       selectedIndex = null;

  /// The parent owns selection. An enabled tab requests a selection, even
  /// when pressed again. Only a new [selectedIndex] changes the visible panel.
  const ArcaneTabs.controlled({
    required this.tabs,
    required int this.selectedIndex,
    this.label,
    this.onChanged,
    this.fill = false,
    this.panelGap,
    super.key,
  }) : assert(panelGap == null || panelGap >= 0),
       initialIndex = 0;

  @override
  State<ArcaneTabs> createState() => _TabsState();
}

class _TabsState extends State<ArcaneTabs> {
  late int index = ArcaneTabBar.resolveIndex(widget.tabs, widget.initialIndex);

  @override
  void didUpdateWidget(ArcaneTabs previous) {
    if (widget.selectedIndex == null) {
      index = ArcaneTabBar.resolveIndex(
        widget.tabs,
        previous.selectedIndex ?? index,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.selectedIndex != null) return ArcaneTabBar._controlled(widget);
    return ArcaneTabBar(
      tabs: widget.tabs,
      selectedIndex: index,
      label: widget.label,
      fill: widget.fill,
      panelGap: widget.panelGap,
      onChanged: (i) {
        setState(() => index = i);
        widget.onChanged?.call(i);
      },
      panel: index < 0 ? null : widget.tabs[index].content,
    );
  }
}

class BreadcrumbItem {
  final String label;
  final String? href;
  final ArcaneGlyph? icon;
  const BreadcrumbItem({required this.label, this.href, this.icon});
}

enum BreadcrumbSeparator { slash, chevron, arrow, dot }

enum BreadcrumbSize { sm, md, lg }

class ArcaneBreadcrumbs extends StatelessWidget {
  final List<BreadcrumbItem> items;
  final BreadcrumbSeparator separator;
  final BreadcrumbSize size;
  final bool showHomeIcon;
  final Widget? customSeparator;
  final String label;

  /// Handles ordinary activation of a parent, taking precedence over its URI.
  final void Function(BreadcrumbItem, int)? onItemClick;
  final ValueChanged<Uri>? onNavigate;
  const ArcaneBreadcrumbs({
    required this.items,
    this.separator = BreadcrumbSeparator.chevron,
    this.size = BreadcrumbSize.md,
    this.showHomeIcon = false,
    this.customSeparator,
    this.onItemClick,
    this.onNavigate,
    this.label = 'Breadcrumb',
    super.key,
  });
  @override
  Widget build(BuildContext context) =>
      items.isEmpty ? const SizedBox.shrink() : BreadcrumbTrail(this);
}

/// Both adapters use the same link policy. The current page stays inert even
/// when its model carries the URI used at an earlier navigation depth.
class BreadcrumbTrail extends Widget {
  final ArcaneBreadcrumbs source;
  const BreadcrumbTrail(this.source, {super.key});

  String get divider => switch (source.separator) {
    BreadcrumbSeparator.slash => '/',
    BreadcrumbSeparator.chevron => '›',
    BreadcrumbSeparator.arrow => '→',
    BreadcrumbSeparator.dot => '·',
  };

  ({bool current, ArcaneGlyph? icon, Uri? destination, VoidCallback? activate})
  entry(int index) {
    final item = source.items[index];
    final current = index == source.items.length - 1;
    final uri = current ? null : linkDestination(item.href);
    final click = source.onItemClick;
    final navigate = source.onNavigate;
    VoidCallback? activate;
    if (!current && click != null) {
      activate = () => click(item, index);
    } else if (uri != null && !uri.hasScheme && navigate != null) {
      activate = () => navigate(uri);
    }
    return (
      current: current,
      destination: uri,
      activate: activate,
      icon:
          item.icon ??
          (index == 0 && source.showHomeIcon
              ? ArcaneIcon.house(size: IconSize.sm)
              : null),
    );
  }
}

/// The navigation trail keeps the active sheet's text metrics and divider,
/// including when its links are embedded in a differently styled document.
class BreadcrumbFace {
  final ArcaneTheme theme;
  final BreadcrumbTrail trail;
  const BreadcrumbFace(this.theme, this.trail);

  ButtonStyleId? get style =>
      Skin.covers(theme) ? theme.controls.buttonStyle : null;
  ThemePalette? get palette => theme.colors.roles;
  bool get themed => style != null;
  bool get ascii => style == ButtonStyleId.ascii;
  bool get classic => style == ButtonStyleId.win95;
  bool get minimal => style == ButtonStyleId.minimalism;
  bool get studio => style == ButtonStyleId.studio;
  bool get compact => minimal || style == ButtonStyleId.shadcn;
  bool get _chevron => trail.source.separator == BreadcrumbSeparator.chevron;
  bool get iconDivider =>
      _chevron &&
      (style == ButtonStyleId.shadcn ||
          studio ||
          style == ButtonStyleId.knowledgeBase ||
          style == ButtonStyleId.arcane);
  String get divider => iconDivider
      ? ArcaneIcon.chevronRight().character
      : minimal && _chevron
      ? '/'
      : trail.divider;

  /// Whether the separator needs mirroring on a right-to-left page.
  bool get turns => iconDivider || divider == '→';
  String get font => minimal || printStyle
      ? theme.typefaces.controlOrSans
      : theme.typefaces.sans;
  double get fontSize => crispSize(font, switch (trail.source.size) {
    BreadcrumbSize.sm => 12,
    BreadcrumbSize.md when studio => theme.controls.fontSize,
    BreadcrumbSize.md => 14,
    BreadcrumbSize.lg => 16,
  });
  double get gap => switch (style) {
    null => 8,
    ButtonStyleId.win95 => 6,
    ButtonStyleId.knowledgeBase => 8,
    ButtonStyleId.arcane => 8,
    ButtonStyleId.studio => 4,
    _ => 10,
  };
  double get height => switch (style) {
    ButtonStyleId.minimalism => 20 / 14,
    ButtonStyleId.shadcn => 20 / 14,
    ButtonStyleId.neucomic => 1.5,
    ButtonStyleId.neubrutalism => 1.7,
    ButtonStyleId.knowledgeBase => 1.5,
    ButtonStyleId.win95 => 16 / 14,
    ButtonStyleId.studio => Skin(theme).denseLeading,
    _ => 1.6,
  };
  int get current => ascii
      ? palette!.secondaryForeground
      : palette?.foreground ?? theme.colors.ink;
  int get link => switch (style) {
    ButtonStyleId.win95 || ButtonStyleId.neubrutalism => current,
    ButtonStyleId.ascii || ButtonStyleId.knowledgeBase => palette!.primary,
    _ => palette?.mutedForeground ?? theme.colors.muted,
  };

  /// Label of a link under the pointer, focused or held.
  int get hover => switch (style) {
    ButtonStyleId.neon => palette!.glow,
    ButtonStyleId.neubrutalism => palette!.primaryForeground,
    ButtonStyleId.ascii ||
    ButtonStyleId.arcane ||
    ButtonStyleId.studio => current,
    _ => compact ? current : link,
  };
  int get held => ascii ? palette!.success : hover;
  bool get hoverUnderline =>
      minimal ||
      studio ||
      style == ButtonStyleId.arcane ||
      style == ButtonStyleId.neon;
  int get separator => switch (style) {
    ButtonStyleId.win95 => palette!.mutedForeground,
    ButtonStyleId.neucomic => current & 0xffffff | 0x99000000,
    ButtonStyleId.neubrutalism => current,
    ButtonStyleId.ascii ||
    ButtonStyleId.knowledgeBase => palette!.mutedForeground,
    _ => link,
  };
  bool get printStyle =>
      style == ButtonStyleId.neucomic || style == ButtonStyleId.neubrutalism;
  int get dividerWeight => printStyle ? 900 : 400;

  /// Links in the color of the text need a line to tell them apart.
  bool get underlined => style == ButtonStyleId.neubrutalism;
  int weight(bool active) => active
      ? switch (style) {
          ButtonStyleId.win95 => 700,
          ButtonStyleId.neucomic => 700,
          ButtonStyleId.minimalism => 700,
          ButtonStyleId.shadcn => 400,
          _ => 600,
        }
      : (printStyle ? 700 : 400);
}

enum PaginationStyle { outline, filled, ghost, simple }

enum PaginationSize {
  sm(ButtonSize.sm),
  md(ButtonSize.md),
  lg(ButtonSize.lg);

  final ButtonSize buttonSize;
  const PaginationSize(this.buttonSize);
}

/// Exposes the current page to each host’s accessibility tree.
class PageButton extends Button {
  final PaginationFace? face;
  final bool current;
  const PageButton({
    this.face,
    required this.current,
    required super.label,
    required super.semanticLabel,
    required super.variant,
    required super.size,
    required super.onPressed,
    required super.disabled,
  });
}

class ArcanePagination extends StatelessWidget {
  final int currentPage, totalPages, siblingCount;
  final bool showFirstLast, showPrevNext, showPageCount;
  final String previousText, nextText;
  final PaginationStyle variant;
  final PaginationSize size;
  final ValueChanged<int>? onPageChange;
  final List<int?>? _pageNumbers;

  /// Provide [pageNumbers] to choose the exact sequence of numbered buttons.
  /// A null entry is an ellipsis. An empty list leaves only the other controls.
  /// Omit the list to calculate a window around [currentPage].
  const ArcanePagination({
    required this.currentPage,
    required this.totalPages,
    this.onPageChange,
    this.variant = PaginationStyle.outline,
    this.size = PaginationSize.md,
    this.siblingCount = 1,
    this.showFirstLast = true,
    this.showPrevNext = true,
    this.showPageCount = false,
    this.previousText = '\u{2190}',
    this.nextText = '\u{2192}',
    this._pageNumbers,
    super.key,
  }) : assert(
         currentPage >= 1 && currentPage <= totalPages && siblingCount >= 0,
       );

  const ArcanePagination.simple({
    required int currentPage,
    required int totalPages,
    ValueChanged<int>? onPageChange,
    PaginationSize size = PaginationSize.md,
    String previousText = '\u{2190} Previous',
    String nextText = 'Next \u{2192}',
    Key? key,
  }) : this(
         currentPage: currentPage,
         totalPages: totalPages,
         onPageChange: onPageChange,
         size: size,
         previousText: previousText,
         nextText: nextText,
         variant: PaginationStyle.simple,
         siblingCount: 0,
         showFirstLast: false,
         showPageCount: true,
         key: key,
       );

  /// Null marks a gap. Near either end, expand the visible range inward
  /// so that navigation does not change width as the current page moves.
  List<int?> get pageNumbers {
    final supplied = _pageNumbers;
    if (supplied != null) return supplied;
    if (variant == PaginationStyle.simple) return const [];
    final span = 3 + 2 * siblingCount;
    if (totalPages <= span + 2) return List.generate(totalPages, (i) => i + 1);
    final left = currentPage - siblingCount > 2;
    final right = currentPage + siblingCount < totalPages - 1;
    final start = !left
        ? 1
        : right
        ? currentPage - siblingCount
        : totalPages - span + 1;
    final end = !right
        ? totalPages
        : left
        ? currentPage + siblingCount
        : span;
    return [
      if (left) ...[1, null],
      for (int i = start; i <= end; i++) i,
      if (right) ...[null, totalPages],
    ];
  }

  @override
  Widget build(BuildContext context) {
    // Renderer lists control the numbers independently of button styling.
    final simple = _pageNumbers == null && variant == PaginationStyle.simple;
    final face = PaginationFace.resolve(
      context.theme,
      variant: variant,
      size: size,
    );
    final ends = !simple && showFirstLast && totalPages > 2;
    Widget go(int n, [String? text, String? name]) {
      final current = text == null && n == currentPage;
      final enabled =
          n >= 1 && n <= totalPages && n != currentPage && onPageChange != null;
      return PageButton(
        face: face,
        current: current,
        label: text ?? '$n',
        semanticLabel: name ?? text ?? 'Page $n',
        size: size.buttonSize,
        variant: switch (variant) {
          PaginationStyle.outline =>
            current ? ButtonVariant.primary : ButtonVariant.outline,
          PaginationStyle.filled =>
            current ? ButtonVariant.primary : ButtonVariant.secondary,
          PaginationStyle.ghost =>
            current ? ButtonVariant.outline : ButtonVariant.ghost,
          PaginationStyle.simple when face?.classic ?? false =>
            ButtonVariant.outline,
          PaginationStyle.simple => ButtonVariant.link,
        },
        disabled: !enabled,
        onPressed: enabled ? () => onPageChange!(n) : null,
      );
    }

    final TextStyle? words = switch (face) {
      final PaginationFace face when face.minimal => TextStyle(
        fontFamily: face.font,
        fontSize: face.fontSize,
      ),
      final PaginationFace face when face.shadcn => TextStyle(
        fontSize: face.fontSize,
        height: 20 / face.fontSize,
        tabularFigures: true,
        color: Color(face.palette.mutedForeground),
      ),
      final PaginationFace face when face.studio => TextStyle(
        fontSize: face.fontSize,
        tabularFigures: true,
        color: Color(face.palette.mutedForeground),
      ),
      _ => null,
    };
    final count = Text('Page $currentPage of $totalPages', style: words);
    // The words between two Win95 buttons need more air than two numbers.
    final double gap = simple && face?.classic == true ? 8 : face?.gap ?? 4;
    final bool leading = face != null && (face.ascii || face.print);
    final double rowGap = face?.print == true ? 12 : gap;
    Wrap line(List<Widget> children, {double? apart}) => Wrap(
      alignment: leading ? WrapAlignment.start : WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: apart ?? gap,
      runSpacing: rowGap,
      children: children,
    );
    final Widget previous = go(
      currentPage - 1,
      previousText,
      previousText == '←' ? 'Previous page' : null,
    );
    final Widget next = go(
      currentPage + 1,
      nextText,
      nextText == '→' ? 'Next page' : null,
    );
    // Where one line is too short, the count goes below, so that Next never
    // stands alone.
    final Widget buttons = simple && showPrevNext && showPageCount
        ? LayoutBuilder(
            builder: (BuildContext context, BoxConstraints bounds) {
              final ArcaneTheme theme = context.theme;
              // The widths are estimates, so they get some room to spare.
              final double scale = 1.03 * math.max(1, bounds.textScale);
              double step(String label) => PaginationFace(
                theme,
                variant: variant,
                size: size,
              ).stepWidth(label, scale);
              final double words =
                  textWidth(count.data, count.resolve(theme)) * scale;
              return step(previousText) + words + step(nextText) + 2 * gap <=
                      bounds.maxWidth
                  ? line([previous, count, next])
                  : Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: leading
                          ? CrossAxisAlignment.start
                          : CrossAxisAlignment.center,
                      spacing: rowGap,
                      children: [
                        line([previous, next], apart: math.max(gap, 8)),
                        count,
                      ],
                    );
            },
          )
        : line([
            if (ends) go(1, '«', 'First page'),
            if (showPrevNext) previous,
            for (final page in pageNumbers)
              page == null ? face?.ellipsis ?? const Text('…') : go(page),
            if (showPrevNext) next,
            if (ends) go(totalPages, '»', 'Last page'),
            if (showPageCount) count,
          ]);
    if (face?.print == true) {
      return Padding(padding: const EdgeInsets.all(4), child: buttons);
    }
    if (face?.modern == true) {
      return SizedBox(width: double.infinity, child: buttons);
    }
    return buttons;
  }
}

class ArcaneChartPoint {
  final String label;
  final num value;
  const ArcaneChartPoint({required this.label, required this.value});

  /// A whole number reads the same whether it came as an int or a double.
  String get figure => value.isFinite && value == value.roundToDouble()
      ? value.toStringAsFixed(0)
      : '$value';
}

class ArcaneChart extends StatelessWidget {
  static bool usesTabularFigures(Text text) =>
      text.style?.tabularFigures == true;

  final List<ArcaneChartPoint> points;
  final String? title, description;
  final Color? color;

  /// Line height multiplier for the chart title and value labels.
  final double? lineHeight;
  const ArcaneChart({
    required this.points,
    this.title,
    this.description,
    this.color,
    this.lineHeight,
    super.key,
  }) : assert(lineHeight == null || lineHeight > 0);
  @override
  Widget build(BuildContext context) {
    if (Skin.covers(context.theme)) return _chartLayout(this, context.theme);
    final labelStyle = lineHeight == null
        ? null
        : TextStyle(height: lineHeight);
    final peak = points.fold<num>(
      0,
      (v, item) => item.value.isFinite ? math.max(v, item.value) : v,
    );
    return Collection(
      gap: 8,
      children: [
        if (title != null)
          Text(title!, heading: true, size: FontSize.lg, style: labelStyle),
        if (description != null)
          Text(description!, muted: true, style: labelStyle),
        for (final point in points) ...[
          Text('${point.label}  ${point.figure}', style: labelStyle),
          ProgressBar(
            value: peak > 0 && point.value.isFinite && point.value > 0
                ? point.value / peak
                : 0,
            label: point.label,
            indicatorColor: color?.value,
          ),
        ],
      ],
    );
  }
}

enum CalendarMode { single, range }

class DateRange {
  final DateTime start, end;
  const DateRange({required this.start, required this.end});
  factory DateRange.ordered(DateTime a, DateTime b) =>
      _civil(a).isAfter(_civil(b))
      ? DateRange(start: b, end: a)
      : DateRange(start: a, end: b);
  bool contains(DateTime date) =>
      !_civil(date).isBefore(_civil(start)) &&
      !_civil(date).isAfter(_civil(end));

  /// Whether [date] lies between the first and the last day.
  bool surrounds(DateTime date) =>
      _civil(date).isAfter(_civil(start)) && _civil(date).isBefore(_civil(end));
}

// Calendar values represent local dates. Compare their components rather
// than elapsed time so daylight-saving transitions do not shift a day.
DateTime _civil(DateTime date) => DateTime.utc(date.year, date.month, date.day);

int isoWeek(DateTime date) {
  final day = _civil(date);
  final thursday = day.add(Duration(days: DateTime.thursday - day.weekday));
  return 1 + thursday.difference(DateTime.utc(thursday.year)).inDays ~/ 7;
}

String calendarDateLabel(DateTime date) {
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  return '${months[date.month - 1]} ${date.day}, ${date.year}';
}

class ArcaneCalendar extends StatefulWidget {
  final String? id;
  final bool showWeekNumbers, showToday;
  final CalendarMode mode;
  final DateRange? selectedRange;
  final ValueChanged<DateRange>? onRangeSelect;

  /// Called on the first selection, when a complete range is still pending.
  final ValueChanged<DateTime>? onRangeStart;

  final DateTime? selected, month, minDate, maxDate;

  /// Further chosen days, for a picker of several dates.
  final List<DateTime> selectedDates;
  final ValueChanged<DateTime>? onSelect, onMonthChange;
  final bool Function(DateTime)? disabledDates;
  final int firstDayOfWeek;
  final bool _controlled;
  final DateTime? rangeStart;
  final VoidCallback? onPreviousMonth, onNextMonth, onGoToToday;
  final ValueChanged<DateTime>? onSelectDate;

  const ArcaneCalendar({
    this.id,
    this.selected,
    this.selectedDates = const [],
    this.month,
    this.minDate,
    this.maxDate,
    this.onSelect,
    this.onMonthChange,
    this.disabledDates,
    this.firstDayOfWeek = 0,
    this.showWeekNumbers = false,
    this.showToday = true,
    this.mode = CalendarMode.single,
    this.selectedRange,
    this.onRangeSelect,
    this.onRangeStart,
    super.key,
  }) : _controlled = false,
       rangeStart = null,
       onPreviousMonth = null,
       onNextMonth = null,
       onGoToToday = null,
       onSelectDate = null,
       assert(firstDayOfWeek >= 0 && firstDayOfWeek < 7);

  /// Each tap reports one day. The parent supplies the next month and
  /// selection, including an unfinished range across month boundaries.
  const ArcaneCalendar.controlled({
    this.id,
    required DateTime this.month,
    this.selected,
    this.selectedDates = const [],
    this.minDate,
    this.maxDate,
    this.disabledDates,
    this.firstDayOfWeek = 0,
    this.showWeekNumbers = false,
    this.showToday = true,
    this.mode = CalendarMode.single,
    this.selectedRange,
    this.rangeStart,
    this.onSelectDate,
    this.onPreviousMonth,
    this.onNextMonth,
    this.onGoToToday,
    super.key,
  }) : _controlled = true,
       onSelect = null,
       onMonthChange = null,
       onRangeSelect = null,
       onRangeStart = null,
       assert(firstDayOfWeek >= 0 && firstDayOfWeek < 7);

  @override
  State<ArcaneCalendar> createState() => _CalendarState();
}

class _CalendarState extends State<ArcaneCalendar> {
  late DateTime month =
      widget.month ??
      widget.selectedRange?.start ??
      widget.selected ??
      DateTime.now();
  late DateTime? anchor = widget.rangeStart;

  @override
  void didUpdateWidget(ArcaneCalendar oldWidget) {
    if (widget._controlled) {
      month = widget.month!;
      anchor = widget.rangeStart;
      return;
    }
    if (oldWidget._controlled) anchor = null;
    if (widget.month != null && oldWidget.month != widget.month) {
      month = widget.month!;
    }
    final clearedForStart =
        anchor != null &&
        widget.onRangeStart != null &&
        widget.selectedRange == null;
    final replaced =
        widget.selectedRange?.start != oldWidget.selectedRange?.start ||
        widget.selectedRange?.end != oldWidget.selectedRange?.end;
    if (oldWidget.mode != widget.mode ||
        (replaced && !clearedForStart) ||
        anchor != null && blocked(anchor!)) {
      anchor = null;
    }
  }

  void display(DateTime next) {
    setState(() => month = DateTime(next.year, next.month));
    widget.onMonthChange?.call(month);
  }

  void move(int delta) => display(DateTime(month.year, month.month + delta));

  bool blocked(DateTime date) =>
      widget.disabledDates?.call(date) == true ||
      widget.minDate != null &&
          _civil(date).isBefore(_civil(widget.minDate!)) ||
      widget.maxDate != null && _civil(date).isAfter(_civil(widget.maxDate!));

  void select(DateTime value) {
    if (blocked(value)) return;
    if (widget._controlled) {
      widget.onSelectDate?.call(value);
      return;
    }
    if (widget.mode == CalendarMode.single) {
      widget.onSelect?.call(value);
      return;
    }
    final first = anchor;
    setState(() => anchor = first == null ? value : null);
    if (first != null) {
      widget.onRangeSelect?.call(DateRange.ordered(first, value));
    } else {
      widget.onRangeStart?.call(value);
    }
  }

  @override
  Widget build(BuildContext context) {
    final owner = widget;
    final shown = month;
    bool current() => mounted && identical(widget, owner) && month == shown;
    VoidCallback? navigation(VoidCallback? request, VoidCallback local) {
      final callback = owner._controlled ? request : local;
      if (callback == null) return null;
      return () {
        if (current()) callback();
      };
    }

    final offset =
        (DateTime(month.year, month.month).weekday - widget.firstDayOfWeek) % 7;
    final days = DateTime(month.year, month.month + 1, 0).day;
    final range = widget.mode == CalendarMode.range;
    final Set<DateTime> chosen = {
      if (range) ?anchor else ...[?widget.selected, ...widget.selectedDates],
    }.map(_civil).toSet();
    final span = range && anchor == null ? widget.selectedRange : null;
    final today = widget.showToday ? _civil(DateTime.now()) : null;
    Button day(int n) {
      final date = DateTime(shown.year, shown.month, n);
      final selected =
          chosen.contains(_civil(date)) || span?.contains(date) == true;
      final isToday = today == _civil(date);
      return Button(
        label: '${date.day}',
        semanticLabel: '${calendarDateLabel(date)}${isToday ? ", today" : ""}',
        pressed: selected,
        variant: selected
            ? ButtonVariant.primary
            : isToday
            ? ButtonVariant.outline
            : ButtonVariant.ghost,
        size: ButtonSize.sm,
        disabled:
            blocked(date) ||
            (owner._controlled
                ? owner.onSelectDate == null
                : range
                ? owner.onRangeSelect == null
                : owner.onSelect == null),
        onPressed: () {
          if (current()) select(date);
        },
      );
    }

    final previous = navigation(owner.onPreviousMonth, () => move(-1));
    final next = navigation(owner.onNextMonth, () => move(1));
    final goToday = navigation(
      owner.onGoToToday,
      () => display(DateTime.now()),
    );
    final hint = !range
        ? null
        : span != null
        ? '${calendarDateLabel(span.start)} to ${calendarDateLabel(span.end)}'
        : anchor == null
        ? 'Choose a start date'
        : 'Start ${calendarDateLabel(anchor!)}. Choose an end date.';
    final face = CalendarFace.resolve(context.theme);
    if (face != null) {
      return ArcaneFieldScope.bind(
        context,
        widget,
        CalendarGroup(
          id: widget.id,
          child: face.build(
            month: shown,
            today: today,
            firstDay: owner.firstDayOfWeek,
            offset: offset,
            weekNumbers: owner.showWeekNumbers,
            showToday: owner.showToday,
            previous: previous,
            next: next,
            goToday: goToday,
            hint: hint,
            range: span,
            day: day,
          ),
        ),
      );
    }

    final List<Button> dates = [for (int n = 1; n <= days; n++) day(n)];
    final int? stop = MonthButton.stop(
      dates,
      today?.difference(DateTime.utc(shown.year, shown.month)).inDays,
    );
    Widget turn(String label, VoidCallback? press, int months) => MonthButton(
      Button.outline(label: label, onPressed: press),
      turn: months,
    );
    final calendar = LayoutBuilder(
      builder: (BuildContext context, BoxConstraints bounds) {
        final double scale = math.max(1, bounds.textScale);
        // Week numbers give way before a day gets smaller than a finger.
        final double lead = widget.showWeekNumbers
            ? (bounds.maxWidth - 7 * 44 * scale).clamp(20 * scale, 50 * scale)
            : 0;
        final double cell = ((bounds.maxWidth - lead) / 7).clamp(
          CalendarFace.leastDay * scale,
          50 * scale,
        );
        final double width = lead + 7 * cell;
        Widget label(double width, String text) => Container(
          width: width,
          alignment: Alignment.center,
          child: Text(text, muted: true),
        );
        final Widget weeks = SizedBox(
          width: width,
          child: Collection(
            gap: 4,
            children: [
              Row(
                children: [
                  if (widget.showWeekNumbers) label(lead, '#'),
                  for (int col = 0; col < 7; col++)
                    label(
                      cell,
                      const [
                        'Su',
                        'Mo',
                        'Tu',
                        'We',
                        'Th',
                        'Fr',
                        'Sa',
                      ][(col + widget.firstDayOfWeek) % 7],
                    ),
                ],
              ),
              for (int n = 1 - offset; n <= days; n += 7)
                Row(
                  children: [
                    if (widget.showWeekNumbers)
                      label(
                        lead,
                        '${isoWeek(DateTime(month.year, month.month, n + (4 - widget.firstDayOfWeek) % 7))}',
                      ),
                    for (int k = 0; k < 7; k++)
                      SizedBox(
                        width: cell,
                        child: n + k < 1 || n + k > days
                            ? const SizedBox.shrink()
                            : MonthButton(
                                dates[n + k - 1],
                                size: ButtonSize.sm,
                                date: DateTime.utc(
                                  shown.year,
                                  shown.month,
                                  n + k,
                                ),
                                column: k,
                                tabStop: n + k - 1 == stop,
                              ),
                      ),
                  ],
                ),
            ],
          ),
        );
        return Collection(
          children: [
            CalendarPopup.words(
              context,
              bounds,
              Wrap(
                spacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  turn('Previous', previous, -1),
                  Text('${month.year} / ${month.month}', ownDirection: true),
                  turn('Next', next, 1),
                  if (widget.showToday)
                    Button.ghost(label: 'Today', onPressed: goToday),
                ],
              ),
            ),
            if (hint != null) CalendarPopup.words(context, bounds, Text(hint)),
            if (width <= bounds.maxWidth)
              weeks
            else
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: weeks,
              ),
          ],
        );
      },
    );
    return ArcaneFieldScope.bind(
      context,
      widget,
      CalendarGroup(id: widget.id, child: calendar),
    );
  }
}

class ArcaneForm extends StatelessWidget {
  final List<Widget> children;
  final String? submitText, cancelText;
  final VoidCallback? onSubmit, onCancel, onReset;
  final bool showActions;
  final double spacing;
  const ArcaneForm({
    required this.children,
    this.submitText = 'Submit',
    this.cancelText = 'Cancel',
    this.onSubmit,
    this.onCancel,
    this.onReset,
    this.showActions = true,
    this.spacing = 16,
    super.key,
  });
  @override
  Widget build(BuildContext context) {
    final parent = FormActions.of(context);
    return FormActions(
      submit: onSubmit ?? parent?.submit,
      reset: onReset ?? parent?.reset,
      child: Collection(
        gap: spacing,
        children: [
          ...children,
          if (showActions)
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (cancelText != null && onCancel != null)
                  Button.outline(label: cancelText, onPressed: onCancel),
                if (submitText != null)
                  Button.primary(
                    label: submitText,
                    type: ButtonType.submit,
                    disabled: onSubmit == null && parent?.submit == null,
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

/// An inline action retains the original button's link and form handling.
class InputGroupButton extends Button {
  InputGroupButton._(super.button, this.editorHeight) : super.from();

  final double editorHeight;

  // The original Ascii input group uses 1.65ch instead of 2.4ch.
  static const paddingX = 15.8941;
}

/// Hands [action] to the [TextInput] below it. The field centers it on the
/// editor, between its label and its message. The editor stays where it is
/// when the action comes and goes.
class FieldAction extends InheritedWidget {
  const FieldAction({
    required this.action,
    required this.width,
    required this.gap,
    required super.child,
    super.key,
  });

  final Widget? action;

  /// Largest width of the editor. An infinite one fills the row.
  final double width;
  final double gap;

  static FieldAction? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<FieldAction>();

  @override
  bool updateShouldNotify(FieldAction oldWidget) =>
      action != oldWidget.action ||
      width != oldWidget.width ||
      gap != oldWidget.gap;
}

class ArcaneInputGroup extends StatelessWidget {
  final List<Widget> children;
  final double gap;
  const ArcaneInputGroup({required this.children, this.gap = 8, super.key});
  @override
  Widget build(BuildContext context) {
    final input = children.whereType<TextInput>().firstOrNull;
    if (input == null) {
      return ResponsiveBuilder(
        builder: (_, size) => size == WidthClass.compact
            ? Collection(gap: gap, children: children)
            : Row(
                spacing: gap,
                children: [
                  for (final child in children)
                    Expanded(key: child.key, child: child),
                ],
              ),
      );
    }
    final FieldFace? face = context.theme.fieldFace(input.size.buttonSize);
    final double width = face?.groupedWidth ?? 240;
    // The stylesheet lets the editor shrink before the action. Preserve
    // wrapping for composite groups with additional controls.
    Widget action(Button button) =>
        face != null &&
            (face.ascii || face.comic || face.classic) &&
            button.runtimeType == Button
        ? InputGroupButton._(button, face.height)
        : button;
    if (children case [final TextInput editor, final Button button]) {
      return FieldAction(
        action: action(button),
        width: width,
        gap: gap,
        child: editor,
      );
    }
    return Wrap(
      spacing: gap,
      runSpacing: gap,
      crossAxisAlignment:
          input.label == null && input.error == null && input.helperText == null
          ? WrapCrossAlignment.center
          : WrapCrossAlignment.start,
      children: [
        for (final child in children)
          if (child is TextInput)
            Container(key: child.key, width: width, child: child)
          else if (child is Button)
            action(child)
          else
            child,
      ],
    );
  }
}
