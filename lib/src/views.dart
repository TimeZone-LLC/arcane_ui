import 'dart:math' as math;

import 'package:arcane_ui_theme/arcane_ui_theme.dart';
import 'package:arcane_ui/comic_face.dart';
import 'package:arcane_ui/src/ascii_panel.dart';
import 'package:arcane_ui/src/bevel.dart';
import 'package:arcane_ui/src/components.dart';
import 'package:arcane_ui/src/disclosure.dart';
import 'package:arcane_ui/src/feedback.dart';
import 'package:arcane_ui/src/glyph.dart';
import 'package:arcane_ui/src/held_content.dart';
import 'package:arcane_ui/src/icons.dart';
import 'package:arcane_ui/src/layout.dart';
import 'package:arcane_ui/src/running_head.dart';
import 'package:arcane_ui/src/runtime.dart';
import 'package:arcane_ui/src/screens.dart';
import 'package:arcane_ui/src/sidebar.dart';
import 'package:arcane_ui/src/skin.dart';
import 'package:arcane_ui/src/text_width.dart';
import 'package:arcane_ui/src/widgets.dart';

class Expander extends StatelessWidget {
  final Widget header;
  final Widget child;
  final bool open;

  const Expander({
    required this.header,
    required this.child,
    this.open = false,
    super.key,
  });

  @override
  Widget build(BuildContext context) =>
      ArcaneDisclosure(summary: header, child: child, open: open);
}

class CenterBody extends StatelessWidget {
  final ArcaneGlyph? icon;
  final IconData? iconData;
  final String? message;
  final String? actionText;
  final void Function()? onActionPressed;
  final Widget? child;

  const CenterBody({
    this.icon,
    this.iconData,
    this.message,
    this.actionText,
    this.onActionPressed,
    this.child,
    super.key,
  }) : assert(
         icon != null || iconData != null || message != null || child != null,
       );

  @override
  Widget build(BuildContext context) {
    final String? title = message;
    final Widget? action = actionText == null
        ? null
        : Button.secondary(onPressed: onActionPressed, label: actionText!);
    if (title != null &&
        child == null &&
        switch (context.theme.controls.buttonStyle) {
          ButtonStyleId.shadcn || ButtonStyleId.studio => true,
          _ => false,
        }) {
      return ArcaneEmptyState(
        title: title,
        icon: icon ?? iconData?.call(),
        action: action,
      );
    }
    final ArcaneGlyph? mark = icon ?? iconData?.call(size: IconSize.xl2);
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        spacing: 16,
        children: <Widget>[
          if (mark != null)
            switch (ComicPrint.of(context.theme)) {
              final ComicPrint print => comicSymbol(print, mark, burst: true),
              null => mark,
            },
          if (title != null) Text.bodyLarge(title, textAlign: TextAlign.center),
          ?child,
          ?action,
        ],
      ),
    );
  }
}

class Tile extends StatelessWidget {
  final ArcaneGlyph? leading;
  final String? titleText;
  final String? subtitleText;
  final void Function()? onPressed;
  final String? href;
  final bool selected;
  final bool disabled;

  const Tile({
    this.leading,
    this.titleText,
    this.subtitleText,
    this.onPressed,
    this.href,
    this.selected = false,
    this.disabled = false,
    super.key,
  });

  /// The [parts] of a section, with tiles that follow each other as one list.
  static List<Widget> listed(List<Widget> parts) {
    final List<Widget> out = <Widget>[];
    for (int i = 0; i < parts.length; i++) {
      final List<Tile> run = parts
          .skip(i)
          .takeWhile((Widget part) => part is Tile)
          .cast<Tile>()
          .toList();
      if (run.length < 2) {
        out.add(parts[i]);
        continue;
      }
      out.add(Collection(gap: 2, children: run));
      i += run.length - 1;
    }
    return out;
  }

  @override
  Widget build(BuildContext context) => ArcaneSidebarItem(
    label: titleText ?? subtitleText ?? leading?.description ?? 'Item',
    detail: titleText == null ? null : subtitleText,
    icon: leading,
    href: href,
    selected: selected,
    disabled: disabled,
    onTap: onPressed,
  );
}

class CardSection extends StatelessWidget {
  final Widget? leading;
  final Widget? trailing;
  final Widget? title;
  final Widget? subtitle;
  final String? titleText;
  final String? subtitleText;
  final List<Widget> children;
  final void Function()? onPressed;

  const CardSection({
    this.leading,
    this.trailing,
    this.title,
    this.subtitle,
    this.titleText,
    this.subtitleText,
    this.children = const <Widget>[],
    this.onPressed,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final name =
        titleText ?? (title is Text ? (title as Text).data : 'details');
    return Section(
      card: true,
      title: title,
      subtitle: subtitle,
      titleText: titleText,
      subtitleText: subtitleText,
      trailing: trailing,
      showDivider: children.isNotEmpty,
      children: [
        ?leading,
        ...children,
        if (onPressed != null)
          Button.outline(
            label: 'Open',
            semanticLabel: 'Open $name',
            onPressed: onPressed,
          ),
      ],
    );
  }
}

enum BarBackButtonMode { always, never, auto }

class Bar extends StatefulWidget {
  final List<Widget> trailing;
  final List<Widget> leading;
  final Widget? child;
  final Widget? title;
  final Widget? barHeader;
  final Widget? barFooter;
  final String? titleText;
  final String? headerText;
  final String? subtitleText;
  final Widget? header;
  final Widget? subtitle;
  final bool trailingExpanded;
  final bool centerTitle;
  final BarBackButtonMode backButton;
  final void Function()? onBack;

  const Bar({
    this.trailing = const <Widget>[],
    this.leading = const <Widget>[],
    this.child,
    this.title,
    this.barHeader,
    this.barFooter,
    this.titleText,
    this.headerText,
    this.subtitleText,
    this.header,
    this.subtitle,
    this.trailingExpanded = false,
    this.centerTitle = false,
    this.backButton = BarBackButtonMode.never,
    this.onBack,
    super.key,
  });

  @override
  State<Bar> createState() => _BarState();

  Widget _build(BuildContext context, _BarState state) {
    final before = [
      if (backButton != BarBackButtonMode.never && onBack != null)
        Button.ghost(
          icon: ArcaneIcon.chevronLeft(),
          semanticLabel: 'Back',
          onPressed: onBack,
        ),
      ...leading,
    ];
    final ArcaneTheme theme = context.theme;
    final ButtonStyleId? style = Skin.covers(theme)
        ? theme.controls.buttonStyle
        : null;
    final bool dense = style == ButtonStyleId.studio;
    final titleBlock =
        child ??
        Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: centerTitle
              ? CrossAxisAlignment.center
              : CrossAxisAlignment.start,
          spacing: dense ? 0 : 4,
          children: [
            if (header != null)
              header!
            else if (headerText != null)
              Text.label(headerText!),
            if (title != null)
              title!
            else if (titleText != null)
              Text.heading3(
                titleText!,
                style: dense
                    ? TextStyle(fontSize: theme.controls.fontSize)
                    : null,
              ),
            if (subtitle != null)
              subtitle!
            else if (subtitleText != null)
              Text.bodySmall(subtitleText!),
          ],
        );
    final HeaderTools tray = HeaderTools(bar: true, children: before);
    final HeaderTools actions = HeaderTools(
      bar: true,
      mainAxisAlignment: MainAxisAlignment.end,
      children: trailing,
    );
    final Widget middle = HeldContent.wrap(state.title, titleBlock);
    final HeldContent end = HeldContent(slot: state.tools, child: actions);
    bool bare(Widget tool) => switch (tool) {
      ArcaneGlyph() || IconButton() => true,
      Button() => tool.label == null && tool.child == null,
      _ => false,
    };
    // A few bare icons leave a phone enough room for the title beside them.
    final List<Widget> around = <Widget>[...before, ...trailing];
    final bool slim = around.length <= 3 && around.every(bare);
    final double? phone = switch (theme.controls.buttonStyle) {
      ButtonStyleId.win95 => style == null ? null : 140,
      ButtonStyleId.shadcn => 160,
      ButtonStyleId.arcane when style != null => null,
      _ => slim ? 176 : null,
    };
    final double spacing = switch (theme.controls.buttonStyle) {
      ButtonStyleId.neubrutalism when style != null => 16,
      ButtonStyleId.neon when style != null => 14,
      ButtonStyleId.shadcn => 12,
      _ => 8,
    };
    final double word = titleBlock is Column
        ? titleBlock.children
              .whereType<Text>()
              .map((Text line) => longestWord(line.data, line.resolve(theme)))
              .fold(0, math.max)
        : 0;
    // Between bare icons a phone would break a longer word in two. The word
    // is an estimate, so it gets some room to spare.
    bool whole(BoxConstraints bounds) {
      double side(HeaderTools tools) =>
          tools.children.isEmpty ? 0 : tools.bareWidth(theme, bounds) + spacing;
      return !slim ||
          word * 1.05 * math.max(1, bounds.textScale) +
                  side(tray) +
                  side(actions) <=
              bounds.maxWidth;
    }

    final LayoutBuilder layout = LayoutBuilder(
      builder: (_, BoxConstraints bounds) {
        // Tools keep their own width up to this limit, so the title takes
        // the rest and the trailing tools end at the edge.
        final double? limit = switch (bounds.category) {
          WidthClass.compact => whole(bounds) ? phone : null,
          WidthClass.medium => 240,
          WidthClass.expanded => 440,
          WidthClass.wide => 640,
        };
        Widget tools(Widget child) => Flexible(
          flex: 0,
          child: Container(
            constraints: BoxConstraints(maxWidth: limit!),
            child: child,
          ),
        );
        if (limit != null) {
          return Row(
            spacing: spacing,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              if (before.isNotEmpty) tools(tray),
              Expanded(flex: 2, child: middle),
              if (trailing.isNotEmpty)
                trailingExpanded ? Expanded(child: end) : tools(end),
            ],
          );
        }
        // Arcane and Studio keep the tools beside a title that leaves room.
        if (style == ButtonStyleId.arcane || style == ButtonStyleId.studio) {
          return Wrap(
            spacing: 8,
            runSpacing: 4,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 10,
                children: [
                  ...before,
                  Flexible(child: middle),
                ],
              ),
              if (trailing.isNotEmpty) end,
            ],
          );
        }
        return Collection(
          gap: 8,
          children: [
            if (before.isNotEmpty && before.every(bare))
              Row(
                spacing: 12,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Flexible(flex: 0, child: tray),
                  Expanded(child: middle),
                ],
              )
            else ...[
              if (before.isNotEmpty) tray,
              middle,
            ],
            if (trailing.isNotEmpty) end,
          ],
        );
      },
    );
    final HeldContent row = HeldContent(slot: state.row, child: layout);
    // Neubrutalism builds the whole bar as one slab, Win95 as one raised strip,
    // Neon as one panel and Studio as a panel strip over a rule.
    final Widget body = switch (style) {
      ButtonStyleId.neubrutalism => Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: Color(theme.colors.surface),
          border: Border.all(color: Color(theme.borderColor), width: 3),
          boxShadow: [
            BoxShadow(color: Color(theme.borderColor), offsetX: 5, offsetY: 5),
          ],
        ),
        child: row,
      ),
      ButtonStyleId.neon => Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: Color(theme.colors.roles!.card),
          border: Border.all(color: Color(theme.colors.roles!.border)),
          borderRadius: Radius.sm,
        ),
        child: row,
      ),
      ButtonStyleId.win95 => beveled(
        theme.colors.roles!,
        Bevel.band,
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
        child: row,
      ),
      ButtonStyleId.studio => Container(
        padding: EdgeInsets.symmetric(
          horizontal: theme.controls.paddingX,
          vertical: 4,
        ),
        decoration: BoxDecoration(
          color: Color(theme.colors.roles!.card),
          border: Border.ruled(
            color: Color(theme.borderColor),
            foot: Color(theme.borderColor),
            width: 0,
          ),
        ),
        child: row,
      ),
      _ => row,
    };
    final Collection bar = Collection(
      gap: 8,
      children: [
        ?barHeader,
        body,
        if (style == ButtonStyleId.arcane)
          Container(height: 1, color: Color(theme.borderColor)),
        ?barFooter,
      ],
    );
    return switch (theme.controls.buttonStyle) {
      ButtonStyleId.ascii when style != null => AsciiBar(
        rule: AsciiBarRule.twin,
        child: bar,
      ),
      ButtonStyleId.knowledgeBase => RunningHead(
        padding: const EdgeInsets.only(bottom: 10),
        child: bar,
      ),
      ButtonStyleId.minimalism when style != null => Container(
        padding: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          border: Border.ruled(
            color: Color(theme.colors.ink),
            foot: Color(theme.colors.ink),
            width: 0,
          ),
        ),
        child: bar,
      ),
      _ => bar,
    };
  }
}

class _BarState extends State<Bar> {
  final Object row = Object(), title = Object(), tools = Object();

  @override
  Widget build(BuildContext context) => widget._build(context, this);
}
