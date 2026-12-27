import 'dart:math' as math;

import 'package:arcane_ui/card_face.dart';
import 'package:arcane_ui/comic_face.dart';
import 'package:arcane_ui/src/ascii_panel.dart';
import 'package:arcane_ui/src/ascii_widgets.dart';
import 'package:arcane_ui/src/bevel.dart';
import 'package:arcane_ui/src/components.dart';
import 'package:arcane_ui/src/glyph.dart';
import 'package:arcane_ui/src/held_content.dart';
import 'package:arcane_ui/src/indicators.dart';
import 'package:arcane_ui/src/running_head.dart';
import 'package:arcane_ui/src/runtime.dart';
import 'package:arcane_ui/src/screens.dart';
import 'package:arcane_ui/src/selection.dart';
import 'package:arcane_ui/src/structure.dart';
import 'package:arcane_ui/src/views.dart';
import 'package:arcane_ui/src/widgets.dart';
import 'package:arcane_ui_theme/arcane_ui_theme.dart';

enum GutterSize {
  xsmall(4),
  small(8),
  medium(16),
  large(24),
  xlarge(32);

  final double pixels;
  const GutterSize(this.pixels);
}

class Gutter extends StatelessWidget {
  final GutterSize size;
  final bool horizontal;

  const Gutter({
    this.size = GutterSize.medium,
    this.horizontal = false,
    super.key,
  });

  const Gutter.xsmall({this.horizontal = false, super.key})
    : size = GutterSize.xsmall;
  const Gutter.small({this.horizontal = false, super.key})
    : size = GutterSize.small;
  const Gutter.medium({this.horizontal = false, super.key})
    : size = GutterSize.medium;
  const Gutter.large({this.horizontal = false, super.key})
    : size = GutterSize.large;
  const Gutter.xlarge({this.horizontal = false, super.key})
    : size = GutterSize.xlarge;

  @override
  Widget build(BuildContext context) =>
      ArcaneGap(size.pixels, horizontal: horizontal);
}

class _StretchActions extends Wrap {
  _StretchActions(List<Widget> children, double gap)
    : super(
        children: children,
        spacing: gap,
        runSpacing: gap,
        crossAxisAlignment: WrapCrossAlignment.center,
      );
}

class ButtonGroup extends StatelessWidget {
  static bool stretches(Wrap row) => row is _StretchActions;

  final List<Widget> children;
  final bool vertical;
  final double spacing;

  const ButtonGroup({
    required this.children,
    this.vertical = false,
    this.spacing = 8,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final id = context.theme.controls.buttonStyle;
    final actions = vertical
        ? Collection(gap: spacing, children: children)
        : id == ButtonStyleId.neucomic
        ? _StretchActions(children, spacing)
        : Wrap(
            spacing: spacing,
            runSpacing: spacing,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: children,
          );
    return id == ButtonStyleId.neubrutalism
        ? _actionSurface(
            context.theme,
            panel: false,
            padding: null,
            child: actions,
          )
        : actions;
  }
}

class ButtonPanel extends StatelessWidget {
  final List<Widget> children;
  final MainAxisAlignment mainAxisAlignment;
  final double gap;
  final EdgeInsets? padding;

  const ButtonPanel({
    required this.children,
    this.mainAxisAlignment = MainAxisAlignment.end,
    this.gap = 8,
    this.padding,
    super.key,
  });

  // A panel is measured inside the surrounding content. The actions wrap
  // only when they cannot fit the available line.
  @override
  Widget build(BuildContext context) => _actionSurface(
    context.theme,
    panel: true,
    padding: padding,
    child: Wrap(
      spacing: gap,
      runSpacing: gap,
      alignment: WrapAlignment.values.byName(mainAxisAlignment.name),
      crossAxisAlignment: WrapCrossAlignment.center,
      children: children,
    ),
  );
}

class ArcaneToolbar extends StatefulWidget {
  final List<Widget> children;
  final MainAxisAlignment mainAxisAlignment;
  final CrossAxisAlignment crossAxisAlignment;
  final double gap;
  final EdgeInsets? padding;
  final Object? _slot;

  const ArcaneToolbar({
    required this.children,
    this.mainAxisAlignment = MainAxisAlignment.start,
    this.crossAxisAlignment = CrossAxisAlignment.center,
    this.gap = 8,
    this.padding,
    super.key,
  }) : _slot = null;

  /// The toolbar of a header that holds its tools in [slot].
  const ArcaneToolbar._within(
    Object slot, {
    required this.children,
    required this.mainAxisAlignment,
  }) : _slot = slot,
       crossAxisAlignment = CrossAxisAlignment.center,
       gap = 8,
       padding = null;

  /// The bar has the outline, so its buttons drop theirs.
  static Widget _withoutOutline(Widget child) => switch (child) {
    Button(variant: ButtonVariant.outline) when child.runtimeType == Button =>
      Button.from(child, variant: ButtonVariant.ghost),
    IconButton(variant: ButtonVariant.outline)
        when child.runtimeType == IconButton =>
      IconButton.ghost(
        icon: child.icon,
        onPressed: child.onPressed,
        preserveDefaultAction: child.preserveDefaultAction,
        onNavigate: child.onNavigate,
        size: child.size,
        disabled: child.disabled,
        loading: child.loading,
        href: child.href,
        tooltip: child.tooltip,
        semanticLabel: child.semanticLabel,
        id: child.id,
        pressed: child.pressed,
        key: child.key,
      ),
    _ => child,
  };

  @override
  State<ArcaneToolbar> createState() => _ArcaneToolbarState();
}

class _ArcaneToolbarState extends State<ArcaneToolbar> {
  @override
  Widget build(BuildContext context) {
    final ArcaneTheme theme = context.theme;
    final bool classic = Skin.covers(theme) && Skin(theme).classic;
    final double space = switch (theme.controls.buttonStyle) {
      ButtonStyleId.win95 when classic => 2,
      ButtonStyleId.studio => math.min(widget.gap, 4),
      _ => widget.gap,
    };
    return _actionSurface(
      theme,
      panel: false,
      bare: WithinHead.of(context),
      padding: widget.padding,
      child: HeldContent(
        slot: widget._slot ?? this,
        child: Wrap(
          spacing: space,
          runSpacing: space,
          alignment: WrapAlignment.values.byName(widget.mainAxisAlignment.name),
          crossAxisAlignment: switch (widget.crossAxisAlignment) {
            CrossAxisAlignment.start => WrapCrossAlignment.start,
            CrossAxisAlignment.end => WrapCrossAlignment.end,
            _ => WrapCrossAlignment.center,
          },
          children: classic
              ? [
                  // The ridge a toolbar is dragged by.
                  SizedBox(
                    width: 7,
                    height: 24,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(1, 1, 3, 1),
                      child: beveled(
                        theme.colors.roles!,
                        Bevel.band,
                        child: const SizedBox(width: 1, height: 20),
                      ),
                    ),
                  ),
                  ...widget.children,
                ]
              : theme.controls.buttonStyle == ButtonStyleId.shadcn ||
                    theme.controls.buttonStyle == ButtonStyleId.studio
              ? [
                  for (final child in widget.children)
                    ArcaneToolbar._withoutOutline(child),
                ]
              : widget.children,
        ),
      ),
    );
  }
}

/// Actions of a page header or a [bar]. A header that ends in a rule leaves out
/// the rules a toolbar would add beside it, and a bar that is a surface of its
/// own leaves out the frame.
class HeaderTools extends StatefulWidget {
  final List<Widget> children;
  final MainAxisAlignment mainAxisAlignment;
  final bool bar;
  const HeaderTools({
    required this.children,
    this.mainAxisAlignment = MainAxisAlignment.start,
    this.bar = false,
    super.key,
  });

  /// The gap of tools without a toolbar around them.
  double? _gap(ArcaneTheme theme) {
    final bool covered = bar && Skin.covers(theme);
    return switch (theme.controls.buttonStyle) {
      ButtonStyleId.minimalism => 8,
      ButtonStyleId.arcane when covered => 4,
      ButtonStyleId.studio => 4,
      ButtonStyleId.neon || ButtonStyleId.neubrutalism when covered => 8,
      ButtonStyleId.win95 when covered => 2,
      ButtonStyleId.shadcn when bar => 8,
      _ => null,
    };
  }

  /// Width of the tools in [bounds] when every one of them is a bare icon.
  double bareWidth(ArcaneTheme theme, BoxConstraints bounds) {
    final double scale = math.max(1, bounds.textScale);
    final Skin? skin = Skin.covers(theme) ? Skin(theme) : null;
    double button(ButtonSize size) => <double>[
      theme.controlHeight(size),
      if (bounds.touch) 48,
      // The brackets around the icon grow with the text.
      if (skin?.ascii ?? false) 16 + 23.2 * scale,
    ].reduce(math.max);
    // Only the panel of NeuComic has a frame and padding at its sides.
    final double frame = skin?.comic ?? false ? 18 : 0;
    return children.fold(
      frame + (_gap(theme) ?? 8) * (children.length - 1),
      (double width, Widget tool) =>
          width +
          switch (tool) {
            ArcaneGlyph(:final IconSize size) =>
              size.pixels * (skin?.studio ?? false ? scale : 1),
            IconButton(:final ButtonSize size) => button(size),
            Button(:final ButtonSize size) => button(size),
            _ => 0,
          },
    );
  }

  @override
  State<HeaderTools> createState() => _HeaderToolsState();
}

class _HeaderToolsState extends State<HeaderTools> {
  @override
  Widget build(BuildContext context) {
    final ArcaneTheme theme = context.theme;
    final double? gap = widget._gap(theme);
    if (gap != null) {
      return HeldContent(
        slot: this,
        child: Wrap(
          spacing: gap,
          runSpacing: gap,
          alignment: WrapAlignment.values.byName(widget.mainAxisAlignment.name),
          crossAxisAlignment: WrapCrossAlignment.center,
          children: widget.children,
        ),
      );
    }
    final Widget tools = ArcaneToolbar._within(
      this,
      mainAxisAlignment: widget.mainAxisAlignment,
      children: widget.children,
    );
    return !widget.bar &&
            theme.controls.buttonStyle == ButtonStyleId.knowledgeBase
        ? WithinHead(child: tools)
        : tools;
  }
}

Widget _actionSurface(
  ArcaneTheme theme, {
  required bool panel,
  bool bare = false,
  required EdgeInsets? padding,
  required Widget child,
}) {
  if (!Skin.covers(theme)) {
    return Padding(padding: padding ?? EdgeInsets.zero, child: child);
  }
  final skin = Skin(theme);
  if (!panel && (skin.ascii || skin.book)) {
    final Widget row = padding == null
        ? child
        : Padding(padding: padding, child: child);
    if (bare) return row;
    return skin.ascii
        ? AsciiBar(rule: AsciiBarRule.dashed, child: row)
        : RunningHead(
            padding: padding ?? const EdgeInsets.fromLTRB(0, 4, 0, 6),
            child: child,
          );
  }
  final p = skin.palette;
  const bar = EdgeInsets.symmetric(horizontal: 10, vertical: 6);
  final (EdgeInsets inset, int? fill, double border) = switch (skin.style) {
    ButtonStyleId.minimalism => (
      const EdgeInsets.symmetric(vertical: 6),
      null,
      1,
    ),
    ButtonStyleId.win95 => (EdgeInsets.zero, null, 0),
    ButtonStyleId.neon => (bar, p.card, 1),
    ButtonStyleId.shadcn => (const EdgeInsets.all(3), p.background, 1),
    ButtonStyleId.neucomic => (const EdgeInsets.all(6), p.card, 3),
    ButtonStyleId.neubrutalism => (const EdgeInsets.all(8), p.card, 3),
    ButtonStyleId.ascii || ButtonStyleId.knowledgeBase => (bar, null, 0),
    ButtonStyleId.arcane => (const EdgeInsets.all(6), p.muted, 1),
    ButtonStyleId.studio => (const EdgeInsets.all(4), p.card, 1),
  };
  if (skin.comic) {
    return Container(
      padding: padding ?? (panel ? null : inset),
      decoration: panel ? null : ComicDecoration.panel(skin.inks),
      child: child,
    );
  }
  if (skin.classic && !panel) {
    return beveled(
      p,
      Bevel.band,
      padding:
          padding ?? const EdgeInsets.symmetric(horizontal: 3, vertical: 2),
      child: child,
    );
  }
  // Only Neubrutalism keeps its toolbar surface around an action row.
  final surface = !panel || skin.brutal;
  final edge = Color(skin.outlineInk);
  return Container(
    padding:
        padding ??
        (panel && !skin.brutal
            ? const EdgeInsets.symmetric(vertical: 8)
            : inset),
    decoration: BoxDecoration(
      color: surface && fill != null ? Color(fill) : null,
      border: !surface || border == 0
          ? null
          : skin.minimal
          ? Border.ruled(color: Color(p.foreground), foot: edge)
          : Border.all(color: edge, width: border),
      borderRadius: !surface
          ? null
          : skin.neon
          ? Radius.sm
          : skin.arcane || skin.shadcn || skin.studio
          ? Radius.md
          : null,
      boxShadow: skin.brutal
          ? [BoxShadow(color: edge, offsetX: 5, offsetY: 5)]
          : null,
    ),
    child: child,
  );
}

class FormHeader extends StatelessWidget {
  final Widget? title;
  final Widget? subtitle;
  final String? titleText;
  final String? subtitleText;
  final Widget? trailing;

  const FormHeader({
    this.title,
    this.subtitle,
    this.titleText,
    this.subtitleText,
    this.trailing,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final heading = Collection(
      gap: 6,
      children: [
        if (title != null)
          title!
        else if (titleText != null)
          Text.sectionTitle(titleText!),
        if (subtitle != null)
          subtitle!
        else if (subtitleText != null)
          Text.body(subtitleText!),
      ],
    );
    final action = trailing;
    if (action == null) return heading;
    return ResponsiveBuilder(
      builder: (_, size) => size == WidthClass.compact
          ? Collection(gap: 8, children: [heading, action])
          : Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 12,
              children: [
                Expanded(child: heading),
                Flexible(child: action),
              ],
            ),
    );
  }
}

class Section extends StatelessWidget {
  final Widget? title;
  final Widget? subtitle;
  final String? titleText;
  final String? subtitleText;
  final Widget? trailing;
  final List<Widget> children;
  final bool card;
  final bool showDivider;
  final double gap;

  const Section({
    this.title,
    this.subtitle,
    this.titleText,
    this.subtitleText,
    this.trailing,
    this.children = const <Widget>[],
    this.card = false,
    this.showDivider = false,
    this.gap = 16,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final String? name = titleText, note = subtitleText;
    // ShadCN and Studio name the card at the size of their other cards.
    final bool panel =
        card &&
        switch (context.theme.controls.buttonStyle) {
          ButtonStyleId.shadcn || ButtonStyleId.studio => true,
          _ => false,
        };
    final header =
        title != null ||
        subtitle != null ||
        titleText != null ||
        subtitleText != null ||
        trailing != null;
    final bool dense =
        context.theme.controls.buttonStyle == ButtonStyleId.studio;
    final body = Collection(
      gap: dense ? math.min(gap, context.theme.gap * 1.5) : gap,
      children: [
        if (header)
          FormHeader(
            title:
                title ??
                (name == null
                    ? null
                    : panel
                    ? Text(
                        name,
                        heading: true,
                        size: FontSize.base,
                        weight: FontWeight.w600,
                      )
                    : Text.heading2(name)),
            subtitle:
                subtitle ??
                (panel && note != null
                    ? Text(note, size: FontSize.sm, muted: true)
                    : null),
            subtitleText: note,
            trailing: trailing,
          ),
        if (header && showDivider && children.isNotEmpty)
          ArcaneSeparator(
            variant:
                context.theme.controls.buttonStyle == ButtonStyleId.neubrutalism
                ? SeparatorVariant.standard
                : SeparatorVariant.subtle,
          ),
        ...dense ? Tile.listed(children) : children,
      ],
    );
    return card ? Card(child: body) : body;
  }
}

class RadioCards<T> extends StatelessWidget {
  final List<T> values;
  final String? label;
  final T? value;
  final void Function(T)? onChanged;
  final String Function(T) labelBuilder;
  final String Function(T)? descriptionBuilder;

  const RadioCards({
    required this.values,
    required this.labelBuilder,
    this.value,
    this.label,
    this.onChanged,
    this.descriptionBuilder,
    super.key,
  });

  @override
  Widget build(BuildContext context) => ArcaneRadioGroup<T>(
    label: label,
    value: value,
    onChanged: onChanged,
    layout: RadioGroupLayout.grid,
    variant: RadioGroupVariant.cards,
    options: [
      for (final item in values)
        RadioOption<T>(
          value: item,
          label: labelBuilder(item),
          description: descriptionBuilder?.call(item),
        ),
    ],
  );
}

class FancyProgressBar extends StatelessWidget {
  final double value;
  final String? label;
  final bool showValue;

  const FancyProgressBar({
    required this.value,
    this.label,
    this.showValue = true,
    super.key,
  });

  @override
  Widget build(BuildContext context) => Collection(
    gap: 8,
    children: [
      if (label != null) Text.label(label!),
      ArcaneProgressBar(
        value: value,
        label: label ?? 'Progress',
        showValue: showValue,
      ),
    ],
  );
}

class Carpet extends Widget {
  final List<Widget> children;
  final double gap;
  final double minItemWidth;

  const Carpet({
    required this.children,
    this.gap = 16,
    this.minItemWidth = 240,
    super.key,
  }) : assert(minItemWidth > 0 && minItemWidth < double.infinity),
       assert(gap >= 0 && gap < double.infinity);

  int columns(double width) {
    if (!width.isFinite || children.isEmpty) return 1;
    return ((width + gap) / (minItemWidth + gap)).floor().clamp(
      1,
      children.length,
    );
  }
}

enum ArcaneDirectionValue { ltr, rtl, auto }

class ArcaneDirection extends Widget {
  final ArcaneDirectionValue value;
  final List<Widget> children;
  const ArcaneDirection({
    required this.children,
    this.value = ArcaneDirectionValue.ltr,
    super.key,
  });
}

enum ArcanePageWidth {
  standard(1152),
  wide(1440),
  reading(768),
  workbench(1600),
  full(double.infinity),
  media(double.infinity);

  final double maxWidth;
  const ArcanePageWidth(this.maxWidth);
}

class ArcanePage extends Widget {
  final String? id;
  final String? eyebrow;
  final String title;
  final String? description;
  final List<Widget> actions;
  final Widget body;
  final ArcanePageWidth width;

  /// Emits a top-level `<main>` and an `<h1>` when true. Set this to false when
  /// the page is nested inside a scaffold that already owns the main landmark;
  /// the root then becomes a labeled `<section>` with an `<h2>`.
  final bool standalone;

  /// Overrides the accessible name of the page landmark.
  ///
  /// When omitted, [title] is used.
  final String? semanticLabel;

  const ArcanePage({
    this.id,
    this.eyebrow,
    required this.title,
    this.description,
    this.actions = const <Widget>[],
    required this.body,
    this.width = ArcanePageWidth.standard,
    this.standalone = true,
    this.semanticLabel,
    super.key,
  });

  double inset(double available) => switch (width) {
    ArcanePageWidth.full => 0,
    ArcanePageWidth.media => (available * .015).clamp(8, 24),
    _ => (available * .04).clamp(16, 48),
  };
  Widget get content => Collection(
    gap: 20,
    children: [
      if (eyebrow != null) Text(eyebrow!, muted: true),
      standalone ? Text.pageTitle(title) : Text.heading(title),
      if (description != null) Text.body(description!),
      if (actions.isNotEmpty)
        ControlGroup(
          label: 'Page actions',
          child: HeaderTools(children: actions),
        ),
      const ArcaneSeparator(),
      body,
    ],
  );
}

enum PaddingPreset {
  none(EdgeInsets.all(0)),
  xs(EdgeInsets.all(4)),
  sm(EdgeInsets.all(8)),
  md(EdgeInsets.all(16)),
  lg(EdgeInsets.all(24)),
  xl(EdgeInsets.all(32)),
  xxl(EdgeInsets.all(48)),
  xxxl(EdgeInsets.all(64)),
  xsMd(EdgeInsets.symmetric(vertical: 4, horizontal: 16)),
  smMd(EdgeInsets.symmetric(vertical: 8, horizontal: 16)),
  mdLg(EdgeInsets.symmetric(vertical: 16, horizontal: 24)),
  lgXl(EdgeInsets.symmetric(vertical: 24, horizontal: 32)),
  xsSm(EdgeInsets.symmetric(vertical: 4, horizontal: 8)),
  buttonSm(EdgeInsets.symmetric(vertical: 6, horizontal: 12)),
  buttonMd(EdgeInsets.symmetric(vertical: 10, horizontal: 16)),
  buttonLg(EdgeInsets.symmetric(vertical: 12, horizontal: 24)),
  card(EdgeInsets.symmetric(vertical: 16, horizontal: 32)),
  section(EdgeInsets.symmetric(vertical: 24, horizontal: 48)),
  sectionY(EdgeInsets.symmetric(vertical: 80, horizontal: 24)),
  heroY(EdgeInsets.symmetric(vertical: 120, horizontal: 24)),
  hugeY(EdgeInsets.symmetric(vertical: 96, horizontal: 0)),
  horizontalSm(EdgeInsets.symmetric(vertical: 0, horizontal: 8)),
  horizontalMd(EdgeInsets.symmetric(vertical: 0, horizontal: 16)),
  horizontalLg(EdgeInsets.symmetric(vertical: 0, horizontal: 24)),
  verticalMd(EdgeInsets.symmetric(vertical: 16, horizontal: 0)),
  verticalLg(EdgeInsets.symmetric(vertical: 24, horizontal: 0)),
  topSm(EdgeInsets.fromLTRB(0, 8, 0, 0)),
  topMd(EdgeInsets.fromLTRB(0, 16, 0, 0)),
  topLg(EdgeInsets.fromLTRB(0, 24, 0, 0)),
  smLg(EdgeInsets.symmetric(vertical: 8, horizontal: 24)),
  mdXl(EdgeInsets.symmetric(vertical: 16, horizontal: 32)),
  horizontalXl(EdgeInsets.symmetric(vertical: 0, horizontal: 32)),
  bottomMd(EdgeInsets.fromLTRB(0, 0, 0, 16)),
  badge(EdgeInsets.symmetric(vertical: 2, horizontal: 8)),
  inlineCode(EdgeInsets.symmetric(vertical: 2, horizontal: 6));

  final EdgeInsets insets;
  const PaddingPreset(this.insets);
}

/// Fixed edges remain ordinary insets. Automatic pairs divide the remaining
/// space along each selected axis of a bounded parent.
class AutoMargin extends EdgeInsets {
  final bool horizontal, vertical;
  const AutoMargin({
    this.horizontal = false,
    this.vertical = false,
    super.bottom,
  }) : assert(horizontal || vertical),
       assert(!vertical || bottom == 0),
       super.only();
}

enum MarginPreset {
  none(EdgeInsets.all(0)),
  xs(EdgeInsets.all(4)),
  sm(EdgeInsets.all(8)),
  md(EdgeInsets.all(16)),
  lg(EdgeInsets.all(24)),
  xl(EdgeInsets.all(32)),
  autoX(AutoMargin(horizontal: true)),
  autoY(AutoMargin(vertical: true)),
  auto(AutoMargin(horizontal: true, vertical: true)),
  topSm(EdgeInsets.fromLTRB(0, 8, 0, 0)),
  topMd(EdgeInsets.fromLTRB(0, 16, 0, 0)),
  topLg(EdgeInsets.fromLTRB(0, 24, 0, 0)),
  bottomXs(EdgeInsets.fromLTRB(0, 0, 0, 4)),
  bottomSm(EdgeInsets.fromLTRB(0, 0, 0, 8)),
  bottomMd(EdgeInsets.fromLTRB(0, 0, 0, 16)),
  bottomLg(EdgeInsets.fromLTRB(0, 0, 0, 24)),
  bottomXl(EdgeInsets.fromLTRB(0, 0, 0, 32)),
  bottomXxl(EdgeInsets.fromLTRB(0, 0, 0, 48)),
  bottomXxxl(EdgeInsets.fromLTRB(0, 0, 0, 64)),
  topXs(EdgeInsets.fromLTRB(0, 4, 0, 0)),
  topXl(EdgeInsets.fromLTRB(0, 32, 0, 0)),
  topXxl(EdgeInsets.fromLTRB(0, 48, 0, 0)),
  verticalSm(EdgeInsets.symmetric(vertical: 8, horizontal: 0)),
  verticalMd(EdgeInsets.symmetric(vertical: 16, horizontal: 0)),
  verticalLg(EdgeInsets.symmetric(vertical: 24, horizontal: 0)),
  verticalXl(EdgeInsets.symmetric(vertical: 32, horizontal: 0)),
  horizontalSm(EdgeInsets.symmetric(vertical: 0, horizontal: 8)),
  horizontalMd(EdgeInsets.symmetric(vertical: 0, horizontal: 16)),
  horizontalLg(EdgeInsets.symmetric(vertical: 0, horizontal: 24)),
  rightSm(EdgeInsets.fromLTRB(0, 0, 8, 0)),
  rightMd(EdgeInsets.fromLTRB(0, 0, 16, 0)),
  rightLg(EdgeInsets.fromLTRB(0, 0, 24, 0)),
  leftSm(EdgeInsets.fromLTRB(8, 0, 0, 0)),
  leftMd(EdgeInsets.fromLTRB(16, 0, 0, 0)),
  leftLg(EdgeInsets.fromLTRB(24, 0, 0, 0)),
  centerBottomMd(AutoMargin(horizontal: true, bottom: 16)),
  centerBottomLg(AutoMargin(horizontal: true, bottom: 24)),
  centerBottomXl(AutoMargin(horizontal: true, bottom: 32)),
  centerBottomXxl(AutoMargin(horizontal: true, bottom: 48));

  final EdgeInsets insets;
  const MarginPreset(this.insets);

  String get css => switch (this) {
    MarginPreset.none => '0',
    MarginPreset.xs => '4px',
    MarginPreset.sm => '8px',
    MarginPreset.md => '16px',
    MarginPreset.lg => '24px',
    MarginPreset.xl => '32px',
    MarginPreset.autoX => '0 auto',
    MarginPreset.autoY => 'auto 0',
    MarginPreset.auto => 'auto',
    MarginPreset.topXs => '4px 0 0 0',
    MarginPreset.topSm => '8px 0 0 0',
    MarginPreset.topMd => '16px 0 0 0',
    MarginPreset.topLg => '24px 0 0 0',
    MarginPreset.topXl => '32px 0 0 0',
    MarginPreset.topXxl => '48px 0 0 0',
    MarginPreset.bottomXs => '0 0 4px 0',
    MarginPreset.bottomSm => '0 0 8px 0',
    MarginPreset.bottomMd => '0 0 16px 0',
    MarginPreset.bottomLg => '0 0 24px 0',
    MarginPreset.bottomXl => '0 0 32px 0',
    MarginPreset.bottomXxl => '0 0 48px 0',
    MarginPreset.bottomXxxl => '0 0 64px 0',
    MarginPreset.verticalSm => '8px 0',
    MarginPreset.verticalMd => '16px 0',
    MarginPreset.verticalLg => '24px 0',
    MarginPreset.verticalXl => '32px 0',
    MarginPreset.horizontalSm => '0 8px',
    MarginPreset.horizontalMd => '0 16px',
    MarginPreset.horizontalLg => '0 24px',
    MarginPreset.rightSm => '0 8px 0 0',
    MarginPreset.rightMd => '0 16px 0 0',
    MarginPreset.rightLg => '0 24px 0 0',
    MarginPreset.leftSm => '0 0 0 8px',
    MarginPreset.leftMd => '0 0 0 16px',
    MarginPreset.leftLg => '0 0 0 24px',
    MarginPreset.centerBottomMd => '0 auto 16px auto',
    MarginPreset.centerBottomLg => '0 auto 24px auto',
    MarginPreset.centerBottomXl => '0 auto 32px auto',
    MarginPreset.centerBottomXxl => '0 auto 48px auto',
  };
}

enum BorderPreset {
  none,
  subtle,
  standard,
  medium,
  light,
  accent,
  success,
  warning,
  error,
  info,
  focus,
  accentThick,
  dashedSubtle,
  dashedStandard,
  brand,
  brandThick;

  String get css => switch (this) {
    BorderPreset.none => 'none',
    BorderPreset.subtle => '1px solid var(--input)',
    BorderPreset.standard => '1px solid var(--border)',
    BorderPreset.medium =>
      '1px solid color-mix(in srgb, var(--foreground) 10%, transparent)',
    BorderPreset.light =>
      '1px solid color-mix(in srgb, var(--foreground) 15%, transparent)',
    BorderPreset.accent => '1px solid var(--primary)',
    BorderPreset.success => '1px solid var(--success)',
    BorderPreset.warning => '1px solid var(--warning)',
    BorderPreset.error => '1px solid var(--destructive)',
    BorderPreset.info => '1px solid var(--info)',
    BorderPreset.focus => '2px solid var(--ring)',
    BorderPreset.accentThick => '2px solid var(--primary)',
    BorderPreset.dashedSubtle => '1px dashed var(--input)',
    BorderPreset.dashedStandard => '1px dashed var(--border)',
    BorderPreset.brand => '1px solid var(--qn-border, rgba(5, 150, 105, 0.25))',
    BorderPreset.brandThick => '2px solid var(--primary)',
  };
}

enum Background {
  transparent,
  background,
  backgroundSecondary,
  backgroundTertiary,
  surface,
  surfaceVariant,
  card,
  cardHover,
  cardAlt,
  input,
  navbar,
  primary,
  secondary,
  tertiary,
  accent,
  accentContainer,
  success,
  successContainer,
  warning,
  error,
  info,
  overlay,
  tooltip,
  code,
  white,
  black,
  muted,
  brandPrimary,
  brandSecondary,
  destructive;

  String get css => switch (this) {
    Background.transparent => 'transparent',
    Background.background => 'var(--background)',
    Background.backgroundSecondary =>
      'var(--arcane-background-secondary, var(--muted))',
    Background.backgroundTertiary =>
      'var(--arcane-background-tertiary, var(--secondary))',
    Background.surface => 'var(--card)',
    Background.surfaceVariant => 'var(--secondary)',
    Background.card => 'var(--card)',
    Background.cardHover => 'var(--arcane-card-hover, var(--secondary))',
    Background.cardAlt => 'var(--arcane-card-alt, var(--secondary))',
    Background.input => 'var(--input)',
    Background.navbar => 'var(--arcane-navbar, color-mix(in srgb, var(--background) 80%, transparent))',
    Background.primary => 'var(--primary)',
    Background.secondary => 'var(--secondary)',
    Background.tertiary => 'var(--accent)',
    Background.accent => 'var(--primary)',
    Background.accentContainer => 'var(--arcane-accent-container, color-mix(in srgb, var(--primary) 10%, transparent))',
    Background.success => 'var(--success)',
    Background.successContainer => 'var(--arcane-success-container, color-mix(in srgb, var(--success) 10%, transparent))',
    Background.warning => 'var(--warning)',
    Background.error => 'var(--destructive)',
    Background.info => 'var(--info)',
    Background.overlay => 'var(--arcane-overlay, rgba(0, 0, 0, 0.5))',
    Background.tooltip => 'var(--popover)',
    Background.code => 'var(--arcane-code-background, var(--secondary))',
    Background.white => '#FFFFFF',
    Background.black => '#000000',
    Background.muted => 'var(--muted)',
    Background.brandPrimary => 'var(--qn-primary, #059669)',
    Background.brandSecondary => 'var(--qn-secondary, #047857)',
    Background.destructive => 'var(--destructive)',
  };

  /// Resolve the same semantic roles on both adapters. Compact palettes
  /// use the nearest surface or an alpha tint of the corresponding fill.
  int? resolve(Palette colors) {
    final roles = colors.roles;
    final secondary = colors.fill(ButtonVariant.secondary);
    int tint(int color, int alpha) => (color & 0xffffff) | (alpha << 24);
    return switch (this) {
      transparent => null,
      background => colors.background,
      backgroundSecondary => roles?.backgroundSecondary ?? secondary,
      backgroundTertiary => roles?.backgroundTertiary ?? secondary,
      muted => roles?.muted ?? secondary,
      surfaceVariant || cardAlt || Background.secondary => secondary,
      surface || card => colors.surface,
      cardHover => roles?.cardHover ?? secondary,
      input => roles?.input ?? colors.surface,
      navbar => roles?.navbar ?? tint(colors.background, 204),
      primary || accent => colors.accent,
      tertiary => roles?.accent ?? colors.accent,
      accentContainer => roles?.primaryContainer ?? tint(colors.accent, 26),
      success => colors.fill(ButtonVariant.success),
      successContainer =>
        roles?.successContainer ?? tint(colors.fill(ButtonVariant.success), 26),
      warning => colors.fill(ButtonVariant.warning),
      error || destructive => colors.fill(ButtonVariant.destructive),
      info => colors.fill(ButtonVariant.info),
      overlay => roles?.overlay ?? 0x80000000,
      tooltip => roles?.popover ?? colors.surface,
      code => roles?.codeBackground ?? secondary,
      white => 0xffffffff,
      black => 0xff000000,
      brandPrimary => 0xff059669,
      brandSecondary => 0xff047857,
    };
  }
}

enum Shadow { none, xs, sm, md, lg, xl, card }

class ArcaneBox extends StatelessWidget {
  final Widget? child;
  final List<Widget>? children;
  final PaddingPreset? padding;
  final MarginPreset? margin;
  final Background? background;
  final BorderPreset? border;
  final Radius? borderRadius;
  final Shadow? shadow;
  final double? width, height, maxWidth;
  const ArcaneBox({
    this.child,
    this.children,
    this.padding,
    this.margin,
    this.background,
    this.border,
    this.borderRadius,
    this.shadow,
    this.width,
    this.height,
    this.maxWidth,
    super.key,
  }) : assert((child == null) != (children == null));

  const ArcaneBox.card({
    this.child,
    this.children,
    this.padding = PaddingPreset.lg,
    this.margin,
    this.shadow = Shadow.md,
    this.width,
    this.height,
    this.maxWidth,
    super.key,
  }) : background = Background.card,
       border = BorderPreset.subtle,
       borderRadius = Radius.md,
       assert((child == null) != (children == null));

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final colors = theme.colors;
    final fill = background?.resolve(colors);
    // The card constructor takes the frame of the other Shadcn cards.
    final bool framed =
        theme.controls.buttonStyle == ButtonStyleId.shadcn &&
        background == Background.card &&
        border == BorderPreset.subtle;
    final stroke = switch (border) {
      null || BorderPreset.none => null,
      BorderPreset.subtle when framed => theme.borderColor,
      BorderPreset.subtle ||
      BorderPreset.dashedSubtle => colors.roles?.input ?? theme.borderColor,
      BorderPreset.dashedStandard => colors.roles?.border ?? theme.borderColor,
      BorderPreset.success => colors.fill(ButtonVariant.success),
      BorderPreset.warning => colors.fill(ButtonVariant.warning),
      BorderPreset.error => colors.fill(ButtonVariant.destructive),
      BorderPreset.info => colors.fill(ButtonVariant.info),
      BorderPreset.accent ||
      BorderPreset.accentThick ||
      BorderPreset.brand ||
      BorderPreset.brandThick ||
      BorderPreset.focus => colors.accent,
      BorderPreset.medium => colors.ink,
      BorderPreset.light => colors.muted,
      _ => theme.borderColor,
    };
    final thick =
        border == BorderPreset.accentThick ||
        border == BorderPreset.brandThick ||
        border == BorderPreset.focus;
    final style = theme.controls.buttonStyle;
    final ascii = style == ButtonStyleId.ascii && stroke != null;
    // The print families draw every frame in ink and never blur a shadow.
    final CardFace? face = Skin.covers(theme) ? CardFace(theme) : null;
    final CardFace? print = face?.bold == true ? face : null;
    final CardFace? book = face?.book == true ? face : null;
    // The house family stands every panel on a lip.
    final CardFace? house = face?.arcane == true ? face : null;
    final int? line = switch (border) {
      BorderPreset.subtle || BorderPreset.standard => switch (face) {
        final CardFace face when face.bold || face.arcane || face.studio =>
          face.outlineInk,
        final CardFace face when face.book => face.edge,
        _ => stroke,
      },
      // Studio draws an edge where the others cast a shadow.
      null
          when face?.studio == true && (shadow ?? Shadow.none) != Shadow.none =>
        face!.outlineInk,
      _ => stroke,
    };
    BoxShadow offset(double distance) => BoxShadow(
      color: Color(print!.comic ? print.inks.grain : print.outlineInk),
      offsetX: distance,
      offsetY: distance,
    );
    final content = child ?? Collection(children: children!);
    // Win95 raises a surface with a bevel. It never blurs a shadow.
    if (style == ButtonStyleId.win95 &&
        Skin.covers(theme) &&
        shadow != null &&
        shadow != Shadow.none) {
      return Container(
        width: width,
        height: height,
        constraints: maxWidth == null
            ? null
            : BoxConstraints(maxWidth: maxWidth!),
        margin: margin?.insets,
        child: beveled(
          colors.roles!,
          Bevel.raised,
          fill: fill,
          padding: padding?.insets ?? EdgeInsets.zero,
          child: content,
        ),
      );
    }
    // The original structural shadows use neutral ink and two offset layers.
    BoxShadow shade(double y, double blur, int alpha) =>
        BoxShadow(color: Color(alpha << 24), offsetY: y, blurRadius: blur);
    // Minimalism has one sheet of paper, so a raised box takes a rule instead.
    final ThemePalette? minimal = style == ButtonStyleId.minimalism
        ? colors.roles
        : null;
    final shadows = switch (shadow) {
      null || Shadow.none => null,
      _ when style == ButtonStyleId.studio => null,
      Shadow.xs when print != null => [offset(1)],
      Shadow.sm when print != null => [offset(2)],
      Shadow.md when print != null => [offset(3)],
      Shadow.lg when print != null => [offset(5)],
      Shadow.xl when print != null => [offset(8)],
      Shadow.xs || Shadow.sm || Shadow.md when house != null => house.shadows,
      Shadow.lg || Shadow.xl when house != null => house.lift(floating: true),
      Shadow.xs || Shadow.sm when book != null => book.stack(2),
      Shadow.md when book != null => book.stack(3),
      Shadow.lg when book != null => book.stack(4),
      Shadow.xl when book != null => book.stack(6),
      Shadow.xs || Shadow.sm when minimal != null => null,
      Shadow.md when minimal != null => [
        BoxShadow(color: Color(minimal.border), offsetY: 1),
      ],
      Shadow.lg || Shadow.xl when minimal != null => [
        BoxShadow(color: Color(minimal.foreground), offsetY: 1),
      ],
      Shadow.md when framed => CardFace(theme).shadows,
      Shadow.xs => [shade(1, 2, 13)],
      Shadow.sm => [shade(1, 3, 26), shade(1, 2, 15)],
      Shadow.md => [shade(4, 6, 26), shade(2, 4, 15)],
      Shadow.lg => [shade(10, 15, 26), shade(4, 6, 13)],
      Shadow.xl => [shade(20, 25, 38), shade(8, 10, 10)],
      Shadow.card when face != null => face.shadows,
      Shadow.card => [
        BoxShadow(
          color: Color(theme.shadowColor),
          blurRadius: theme.shadowBlur,
          spreadRadius: theme.shadowSpread,
        ),
      ],
    };
    // A framed box is drawn as a panel, which casts no shadow.
    final bool panel =
        print != null &&
        print.comic &&
        (border == BorderPreset.subtle || border == BorderPreset.standard) &&
        (borderRadius == null ||
            borderRadius == Radius.none ||
            borderRadius == Radius.md);
    return Container(
      width: width,
      height: height,
      constraints: maxWidth == null
          ? null
          : BoxConstraints(maxWidth: maxWidth!),
      margin: margin?.insets,
      padding: ascii ? null : padding?.insets,
      decoration: panel
          ? ComicDecoration.panel(print.inks, fill: fill ?? 0)
          : BoxDecoration(
              color: ascii || fill == null ? null : Color(fill),
              borderRadius: borderRadius,
              border: line == null
                  ? null
                  : Border.all(
                      color: Color(ascii ? 0 : line),
                      width: print?.border ?? (thick ? 2 : 1),
                      dashed:
                          border == BorderPreset.dashedSubtle ||
                          border == BorderPreset.dashedStandard,
                    ),
              boxShadow: ascii ? null : shadows,
            ),
      child: ascii
          ? AsciiFrame(
              style: AsciiFrameStyle.diagonal,
              horizontalPadding: 0,
              child: Container(padding: padding?.insets, child: content),
            )
          : content,
    );
  }
}
