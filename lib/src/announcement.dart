import 'package:arcane_ui/comic_face.dart';
import 'package:arcane_ui/neon_face.dart';
import 'package:arcane_ui/src/bevel.dart';
import 'package:arcane_ui/src/components.dart';
import 'package:arcane_ui/src/glyph.dart';
import 'package:arcane_ui/src/icons.dart';
import 'package:arcane_ui/src/navigation.dart';
import 'package:arcane_ui/src/runtime.dart';
import 'package:arcane_ui/src/screens.dart';
import 'package:arcane_ui/src/sidebar.dart';
import 'package:arcane_ui/src/skin.dart';
import 'package:arcane_ui/src/widgets.dart';
import 'package:arcane_ui/studio_face.dart';
import 'package:arcane_ui_theme/arcane_ui_theme.dart';

class ArcaneInlineHeroBanner extends StatefulWidget {
  final String message;
  final String? ctaText, ctaHref;
  final VoidCallback? onCtaClick, onDismiss;
  final bool dismissible;
  final ArcaneGlyph? icon;
  const ArcaneInlineHeroBanner({
    required this.message,
    this.ctaText,
    this.ctaHref,
    this.onCtaClick,
    this.onDismiss,
    this.dismissible = true,
    this.icon,
    super.key,
  });
  @override
  State<ArcaneInlineHeroBanner> createState() => _AnnouncementState();
}

class ArcaneTopAnnouncementBar extends ArcaneInlineHeroBanner {
  const ArcaneTopAnnouncementBar({
    required super.message,
    super.ctaText,
    super.ctaHref,
    super.onCtaClick,
    super.onDismiss,
    super.key,
  });
}

class _AnnouncementState extends State<ArcaneInlineHeroBanner> {
  bool dismissed = false;

  @override
  void didUpdateWidget(ArcaneInlineHeroBanner previous) {
    super.didUpdateWidget(previous);
    if (previous.message != widget.message || !widget.dismissible) {
      dismissed = false;
    }
  }

  void close() {
    if (dismissed) return;
    setState(() => dismissed = true);
    widget.onDismiss?.call();
  }

  Widget _action(
    BuildContext context,
    Uri? target,
    String label, {
    bool poster = false,
  }) {
    final VoidCallback? press =
        widget.onCtaClick ?? linkAction(context, target, label);
    return NavigationAction(
      location: target,
      button: poster
          ? Button.outline(label: label, size: ButtonSize.sm, onPressed: press)
          : Button.link(label: label, onPressed: press),
    );
  }

  Widget _dismiss({bool poster = false, bool dense = false}) => IconButton(
    icon: ArcaneIcon.x(),
    size: dense ? ButtonSize.iconSm : ButtonSize.icon,
    tooltip: 'Dismiss announcement',
    variant: poster ? ButtonVariant.outline : ButtonVariant.ghost,
    onPressed: close,
  );

  /// Neon, Shadcn and Studio hold the message and its link on one line where
  /// they fit.
  Widget _slim(
    BuildContext context,
    ThemePalette p,
    Uri? target, {
    required bool lit,
  }) {
    final ArcaneGlyph? icon = widget.icon;
    final Skin skin = Skin(context.theme);
    final bool dense = skin.studio;
    final Text message = Text(
      widget.message,
      style: TextStyle(
        fontSize: lit
            ? 15
            : dense
            ? skin.denseText
            : 14,
        height: lit
            ? 1.5
            : dense
            ? skin.denseLeading
            : 20 / 14,
        fontWeight: lit ? FontWeight.w500 : null,
        color: Color(p.foreground),
      ),
    );
    return Container(
      padding: EdgeInsets.symmetric(
        vertical: lit
            ? 8
            : dense
            ? 3
            : 7,
        horizontal: 12,
      ),
      decoration: BoxDecoration(
        color: Color(
          lit
              ? p.latched(p.card)
              : widget is ArcaneTopAnnouncementBar
              ? (dense ? p.infoContainer : p.muted)
              : p.card,
        ),
        border: Border.all(color: Color(lit ? p.ring : p.border)),
        borderRadius: Radius.md,
      ),
      child: Row(
        spacing: 10,
        children: [
          if (icon != null) lit ? icon : icon.sized(IconSize.sm),
          Expanded(
            child: Wrap(
              spacing: lit ? 8 : 12,
              runSpacing: lit || dense ? 0 : 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                // As high as the link beside it, on a line of its own too.
                if (dense)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 5),
                    child: message,
                  )
                else
                  message,
                if (widget.ctaText case final String label)
                  _action(context, target, label),
              ],
            ),
          ),
          if (widget.dismissible) _dismiss(dense: dense),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (dismissed) return const SizedBox.shrink();
    final target = widget.onCtaClick == null
        ? linkDestination(widget.ctaHref)
        : null;
    final label = widget.ctaText;
    final ArcaneTheme theme = context.theme;
    final ButtonStyleId style = theme.controls.buttonStyle;
    if (theme.colors.roles case final ThemePalette p
        when style == ButtonStyleId.neon ||
            style == ButtonStyleId.shadcn ||
            style == ButtonStyleId.studio) {
      return _slim(context, p, target, lit: style == ButtonStyleId.neon);
    }
    final bool strip = widget is ArcaneTopAnnouncementBar;
    final Skin? skin = Skin.covers(theme) ? Skin(theme) : null;
    // Neubrutalism prints the strip on yellow, where its own ink and the
    // card fill of an outlined button stay legible in both modes.
    final bool poster = strip && skin?.brutal == true;
    final body = Row(
      spacing: 8,
      children: [
        ?widget.icon,
        Expanded(
          child: Collection(
            gap: poster ? 8 : 4,
            children: [
              Text(
                widget.message,
                weight: poster ? FontWeight.bold : null,
                color: poster ? TextColor.onPrimary : null,
              ),
              if (label != null)
                Wrap(
                  children: [_action(context, target, label, poster: poster)],
                ),
            ],
          ),
        ),
        if (widget.dismissible) _dismiss(poster: poster),
      ],
    );
    if (skin != null && skin.classic) {
      return beveled(
        skin.palette,
        Bevel.band,
        padding: const EdgeInsets.fromLTRB(8, 6, 6, 6),
        child: body,
      );
    }
    final bool ruled = skin?.minimal == true;
    if (!strip && !ruled) return body;
    final int fill = switch (skin?.style) {
      ButtonStyleId.arcane => skin!.palette.accent,
      ButtonStyleId.ascii => skin!.palette.primaryContainer,
      ButtonStyleId.neubrutalism => skin!.palette.primary,
      _ => theme.colors.surface,
    };
    final Widget bar = Container(
      decoration: skin != null && skin.comic
          ? ComicDecoration.panel(skin.inks, fill: skin.inks.hover, weight: 2)
          : BoxDecoration(
              color: strip ? Color(fill) : null,
              border: poster
                  ? Border.all(color: Color(skin!.keyInk(fill)), width: 3)
                  : ruled
                  ? skin!.panelBorder(theme.borderColor)
                  : null,
            ),
      padding: EdgeInsets.symmetric(vertical: 12, horizontal: strip ? 12 : 0),
      child: body,
    );
    if (style != ButtonStyleId.knowledgeBase) return bar;
    // A notice printed above the page sits between two rules.
    final rule = Container(height: 1, color: Color(theme.colors.ink));
    return Collection(gap: 0, children: [rule, bar, rule]);
  }
}
