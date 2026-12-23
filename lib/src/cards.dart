import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:thumbhash/thumbhash.dart' as thumbhash;
import 'package:characters/characters.dart';
import 'package:arcane_ui/comic_face.dart';
import 'package:arcane_ui/card_face.dart';
import 'package:arcane_ui/src/avatar.dart';
import 'package:arcane_ui/src/bevel.dart';
import 'package:arcane_ui/src/check_list.dart'
    show ArcaneCheckItem, ArcaneFeatureRow;
import 'package:arcane_ui/src/components.dart';
import 'package:arcane_ui/src/feedback.dart' show Badge;
import 'package:arcane_ui/src/glyph.dart';
import 'package:arcane_ui/src/icons.dart';
import 'package:arcane_ui/src/navigation.dart';
import 'package:arcane_ui/src/runtime.dart';
import 'package:arcane_ui/src/sidebar.dart';
import 'package:arcane_ui/src/structure.dart';
import 'package:arcane_ui/src/tables.dart';
import 'package:arcane_ui/src/widgets.dart';
import 'package:arcane_ui/studio_face.dart';
import 'package:arcane_ui_theme/arcane_ui_theme.dart';

/// Whether marks have to come from the mono face, which has no `✓` or `★`.
bool _terminal(BuildContext context) =>
    context.theme.controls.buttonStyle == ButtonStyleId.ascii;

/// Shadcn and Studio set a semibold title over small muted copy.
bool _panel(BuildContext context) =>
    switch (context.theme.controls.buttonStyle) {
      ButtonStyleId.shadcn || ButtonStyleId.studio => true,
      _ => false,
    };

/// Room around the parts of a card that is ruled from edge to edge.
EdgeInsets _room(ArcaneTheme theme) => switch (theme.controls.buttonStyle) {
  ButtonStyleId.shadcn => const EdgeInsets.symmetric(
    horizontal: 24,
    vertical: 16,
  ),
  ButtonStyleId.studio => EdgeInsets.symmetric(
    horizontal: Skin(theme).denseInset,
    vertical: theme.gap,
  ),
  _ => const EdgeInsets.all(16),
};

class ArcaneStructuredCard extends StatelessWidget {
  final Widget? header, footer;
  final Widget body;
  final EdgeInsets? padding;
  final double? borderRadius;
  final bool border;
  final VoidCallback? onTap;

  const ArcaneStructuredCard({
    this.header,
    required this.body,
    this.footer,
    this.padding,
    this.borderRadius,
    this.border = true,
    this.onTap,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final Widget rule = switch (context.theme.controls.buttonStyle) {
      // The groove stops short of the two pixel edges of a Win95 panel.
      ButtonStyleId.win95 => const Padding(
        padding: EdgeInsets.symmetric(horizontal: 2),
        child: CardRule(),
      ),
      ButtonStyleId.knowledgeBase => const CardRule.subtle(),
      _ => const CardRule(),
    };
    final bool panel = _panel(context);
    final EdgeInsets inset = _room(context.theme);
    return Card(
      border: border,
      borderRadius: borderRadius,
      onTap: onTap,
      padding: EdgeInsets.zero,
      child: Collection(
        gap: 0,
        children: [
          if (header != null) ...[
            Padding(padding: inset, child: header!),
            rule,
          ],
          Padding(padding: padding ?? inset, child: body),
          if (footer != null) ...[
            rule,
            Padding(
              padding: panel
                  ? inset
                  : const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              // A lone button keeps the width of its label.
              child: footer is Button
                  ? Wrap(children: <Widget>[footer!])
                  : footer!,
            ),
          ],
        ],
      ),
    );
  }
}

/// A rule from edge to edge of a [Card] without padding. Under a drawn frame
/// it runs on to meet the sides.
class CardRule extends ArcaneSeparator {
  const CardRule({super.key});
  const CardRule.subtle({super.key}) : super.subtle();
}

/// Image fitting modes in Arcane Jaspr declaration order.
enum BoxFit {
  contain,
  cover,
  fill,
  fitHeight,
  fitWidth,
  none,
  scaleDown;

  /// CSS object-fit fallback for hosts without axis-specific layout.
  String get css => switch (this) {
    fitHeight || fitWidth => 'contain',
    scaleDown => 'scale-down',
    _ => name,
  };
}

class CardImage extends Widget {
  final String imageUrl, alt;
  final String? srcset, thumbHash;
  final bool lazy;
  final double height;
  final BoxFit fit;
  const CardImage({
    required this.imageUrl,
    required this.alt,
    required this.height,
    required this.fit,
    this.srcset,
    this.thumbHash,
    this.lazy = false,
    super.key,
  }) : assert(height > 0 && height < double.infinity);

  /// Decode on demand in the mounted adapter, never on each layout pass.
  /// A missing or damaged optional preview must not hide the original image.
  Uint8List? decodePreview() {
    final encoded = thumbHash;
    if (encoded == null || encoded.isEmpty || encoded.length > 64) return null;
    try {
      final bytes = base64Decode(base64.normalize(encoded));
      if (bytes.length < 6 || (bytes[3] & 7) == 0) return null;
      return thumbhash.rgbaToBmp(thumbhash.thumbHashToRGBA(bytes));
    } on FormatException {
      return null;
    } on RangeError {
      // A truncated hash may not have all the coefficients in its header.
      return null;
    }
  }
}

/// Captions flow below the image so enlarged text never covers the subject.
class ArcaneImageCard extends StatelessWidget {
  final String imageUrl;
  final String? title, subtitle, alt;
  final Widget? overlay;
  final double? height, borderRadius;
  final VoidCallback? onTap;
  final BoxFit fit;
  const ArcaneImageCard({
    required this.imageUrl,
    this.title,
    this.subtitle,
    this.alt,
    this.overlay,
    this.height,
    this.borderRadius,
    this.onTap,
    this.fit = BoxFit.cover,
    super.key,
  }) : assert(
         onTap == null || title != null || subtitle != null || alt != null,
       );

  @override
  Widget build(BuildContext context) {
    final CardImage image = CardImage(
      imageUrl: imageUrl,
      alt: alt ?? '',
      height: height ?? 180,
      fit: fit,
    );
    if (_panel(context)) {
      return Card(
        borderRadius: borderRadius,
        onTap: onTap,
        padding: EdgeInsets.zero,
        clipContent: true,
        child: Collection(
          gap: 0,
          children: <Widget>[
            image,
            if (title != null || subtitle != null || overlay != null)
              Padding(
                padding: _room(context.theme),
                child: Collection(
                  gap: 4,
                  children: <Widget>[
                    if (title case final String title)
                      Text(title, weight: FontWeight.w600),
                    if (subtitle case final String subtitle)
                      Text(subtitle, size: FontSize.sm, muted: true),
                    ?overlay,
                  ],
                ),
              ),
          ],
        ),
      );
    }
    return Card(
      borderRadius: borderRadius,
      onTap: onTap,
      child: Collection(
        gap: 8,
        children: [
          image,
          if (title != null) Text(title!, weight: FontWeight.bold),
          if (subtitle != null) Text(subtitle!, muted: true),
          ?overlay,
        ],
      ),
    );
  }
}

class FeatureCard extends StatelessWidget {
  final String title, description;
  final ArcaneGlyph? icon;
  final String? href, ctaText;
  final VoidCallback? onTap;
  final bool horizontal, isExternal, showCta;
  final Color? accentColor;

  const FeatureCard({
    required this.title,
    required this.description,
    this.icon,
    this.href,
    this.onTap,
    this.horizontal = false,
    this.accentColor,
    this.ctaText,
    this.isExternal = false,
    this.showCta = false,
    super.key,
  });

  const FeatureCard.accented({
    required String title,
    required String description,
    required ArcaneGlyph icon,
    required Color accentColor,
    String? href,
    VoidCallback? onTap,
    String? ctaText,
    bool isExternal = false,
    Key? key,
  }) : this(
         title: title,
         description: description,
         icon: icon,
         accentColor: accentColor,
         href: href,
         onTap: onTap,
         ctaText: ctaText,
         isExternal: isExternal,
         showCta: true,
         key: key,
       );

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final mark = icon == null ? null : cardMark(theme, icon!);
    final bool panel = _panel(context);
    final FontWeight strong = panel ? FontWeight.w600 : FontWeight.bold;
    final detail = Collection(
      gap: panel ? 6 : 8,
      children: [
        if (!horizontal && mark != null)
          panel
              ? Padding(padding: const EdgeInsets.only(bottom: 6), child: mark)
              : Row(children: [mark]),
        Text(
          title,
          size: panel ? FontSize.base : FontSize.lg,
          weight: strong,
          selectable: false,
        ),
        if (description.isNotEmpty)
          Text(
            description,
            size: panel ? FontSize.sm : null,
            muted: true,
            selectable: false,
          ),
        if (showCta)
          Text(
            ctaText ?? (isExternal ? 'View Docs' : 'Learn More'),
            size: panel ? FontSize.sm : null,
            color: TextColor.accent,
            weight: strong,
            decoration: Skin.slabs(theme) ? TextDecoration.underline : null,
            selectable: false,
          ),
      ],
    );
    return Card(
      href: href,
      onTap: href == null ? onTap : null,
      isExternal: isExternal,
      borderColor: _accentEdge(theme, accentColor),
      child: horizontal && mark != null
          ? MarkRow(
              spacing: 12,
              crossAxisAlignment: panel
                  ? CrossAxisAlignment.start
                  : CrossAxisAlignment.center,
              mark: mark,
              words: detail,
            )
          : detail,
    );
  }
}

/// The frames of Neubrutalism are all the same ink.
Color? _accentEdge(ArcaneTheme theme, Color? accent) =>
    Skin.slabs(theme) ? null : accent;

class IconCard extends StatelessWidget {
  final String title;
  final ArcaneGlyph icon;
  final String? subtitle, href;
  final VoidCallback? onTap;
  const IconCard({
    required this.title,
    required this.icon,
    this.subtitle,
    this.onTap,
    this.href,
    super.key,
  });

  @override
  Widget build(BuildContext context) => FeatureCard(
    title: title,
    description: subtitle ?? '',
    icon: icon,
    href: href,
    onTap: onTap,
    horizontal: true,
  );
}

Widget _cta(
  BuildContext context,
  String text,
  String? href,
  VoidCallback? action, {
  bool external = false,
}) {
  if (href == null) return Button(label: text, onPressed: action);
  final target = linkDestination(href);
  return NavigationAction(
    location: target,
    external: external,
    button: Button(label: text, onPressed: linkAction(context, target, text)),
  );
}

class CtaCard extends StatelessWidget {
  final ArcaneGlyph? icon;
  final String title, ctaText;
  final String? description, href;
  final VoidCallback? onTap;
  final double height;
  final Color? accentColor;
  final bool isExternal;
  const CtaCard({
    this.icon,
    required this.title,
    this.description,
    required this.ctaText,
    this.href,
    this.onTap,
    this.height = 420,
    this.accentColor,
    this.isExternal = false,
    super.key,
  }) : assert(height >= 0 && height < double.infinity);

  @override
  Widget build(BuildContext context) {
    final ArcaneTheme theme = context.theme;
    final bool panel = _panel(context);
    return Card(
      borderColor: _accentEdge(theme, accentColor),
      backgroundColor: switch (ComicPrint.of(theme)) {
        final ComicPrint print => Color(print.palette.muted),
        null => null,
      },
      child: Container(
        constraints: BoxConstraints(minHeight: height),
        alignment: Alignment.center,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 12,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            if (icon != null) cardMark(theme, icon!, burst: true),
            Text(
              title,
              weight: panel ? FontWeight.w600 : FontWeight.bold,
              size: panel ? FontSize.lg : FontSize.xl,
              textAlign: TextAlign.center,
            ),
            if (description != null)
              Text(
                description!,
                size: panel ? FontSize.sm : null,
                muted: true,
                textAlign: TextAlign.center,
              ),
            _cta(context, ctaText, href, onTap, external: isExternal),
          ],
        ),
      ),
    );
  }
}

/// The number a card is about. Win95 sets it in a sunken readout.
/// A figure with its [unit]. Studio sets both in one line of text, so the unit
/// stands on the baseline of the figure.
Widget _measured(
  ArcaneTheme theme,
  String value,
  String? unit, {
  required FontSize? note,
  required bool quiet,
  required double spacing,
  FontSize size = FontSize.xl2,
  TextStyle? style,
}) {
  if (unit != null && theme.controls.buttonStyle == ButtonStyleId.studio) {
    return RichText(
      children: <Widget>[
        TextSpan(value, size: size, weight: FontWeight.w600),
        TextSpan(' $unit', size: note, color: quiet ? TextColor.muted : null),
      ],
    );
  }
  return Wrap(
    spacing: spacing,
    crossAxisAlignment: WrapCrossAlignment.end,
    children: <Widget>[
      _figure(theme, value, size: size, style: style),
      if (unit != null) Text(unit, size: note, muted: quiet),
    ],
  );
}

Widget _figure(
  ArcaneTheme theme,
  String value, {
  FontSize size = FontSize.xl2,
  TextStyle? style,
}) {
  if (theme.controls.buttonStyle == ButtonStyleId.shadcn) {
    return Text(
      value,
      style: const TextStyle(
        fontSize: 30,
        fontWeight: FontWeight.w600,
        letterSpacing: -.75,
        height: 1.2,
      ),
    );
  }
  return Skin.covers(theme) && Skin(theme).classic
      ? readout(
          theme.colors.roles!,
          Text(value, size: FontSize.xl3, lineHeight: LineHeight.none),
        )
      : Text(
          value,
          size: size,
          weight: theme.controls.buttonStyle == ButtonStyleId.studio
              ? FontWeight.w600
              : FontWeight.bold,
          style: style,
        );
}

/// The icon beside a stat. Win95 raises it on a thin chip.
Widget _chip(ArcaneTheme theme, ArcaneGlyph icon) =>
    Skin.covers(theme) && Skin(theme).classic
    ? beveled(
        theme.colors.roles!,
        Bevel.band,
        padding: const EdgeInsets.all(3),
        child: icon,
      )
    : cardMark(theme, icon, side: 36);

class StatCard extends StatelessWidget {
  final String label, value;
  final String? unit, trend, description;
  final ArcaneGlyph? icon;
  final bool trendPositive;
  final Widget? footer;
  final int? labelLines;
  const StatCard({
    required this.label,
    required this.value,
    this.unit,
    this.icon,
    this.trend,
    this.trendPositive = true,
    this.description,
    this.footer,
    this.labelLines,
    super.key,
  }) : assert(labelLines == null || labelLines > 0);

  @override
  Widget build(BuildContext context) {
    final ArcaneTheme theme = context.theme;
    final bool panel = _panel(context);
    final FontSize? small = panel ? FontSize.sm : null;
    final Text title = Text(
      label,
      size: small,
      weight: panel ? FontWeight.w500 : FontWeight.bold,
      muted: panel,
      maxLines: labelLines,
      overflow: labelLines == null ? null : TextOverflow.ellipsis,
    );
    return Card(
      child: Collection(
        gap: panel ? 6 : 8,
        children: [
          switch (icon) {
            null => title,
            final ArcaneGlyph icon when panel => Row(
              spacing: 8,
              children: [
                Expanded(child: title),
                Icon.catalogue(
                  ({IconSize size = IconSize.sm}) => icon.sized(size),
                  size: IconSize.sm,
                  tint: Color(theme.colors.muted),
                ),
              ],
            ),
            final ArcaneGlyph icon => MarkRow(
              mark: _chip(theme, icon),
              words: title,
            ),
          },
          _measured(
            theme,
            value,
            unit,
            size: Skin.slabs(theme) ? FontSize.xl3 : FontSize.xl2,
            note: small,
            quiet: panel,
            spacing: 6,
          ),
          if (trend != null)
            Text(
              '${trendPositive ? "↑" : "↓"} $trend',
              size: small,
              weight: panel ? FontWeight.w500 : null,
              color: trendPositive ? TextColor.success : TextColor.error,
            ),
          if (description != null) Text(description!, size: small, muted: true),
          ?footer,
        ],
      ),
    );
  }
}

class StatCardRow extends StatelessWidget {
  final List<Widget> cards;
  final int columns;
  final double? gap;

  const StatCardRow({
    required this.cards,
    this.columns = 4,
    this.gap,
    super.key,
  }) : assert(columns > 0),
       assert(gap == null || (gap >= 0 && gap < double.infinity));

  @override
  Widget build(BuildContext context) {
    if (cards.isEmpty) return const SizedBox.shrink();
    final count = columns.clamp(1, cards.length);
    return ResponsiveGrid(
      children: cards,
      spacing: gap ?? context.theme.gap,
      columns: Adaptive(
        compact: 1,
        medium: count.clamp(1, 2),
        expanded: count.clamp(1, 4),
        wide: count,
      ),
    );
  }
}

enum PricingCardVariant { compact, standard }

class SpecEntry {
  final String label, value;
  const SpecEntry({required this.label, required this.value});
}

class PricingTier {
  final String name, period, currency, description, ctaText;
  final double? price;
  final List<String> features;
  const PricingTier({
    required this.name,
    this.price,
    this.period = 'month',
    this.currency = r'$',
    required this.description,
    required this.features,
    this.ctaText = 'Get Started',
  });
}

class PricingCard extends StatelessWidget {
  final PricingTier? tier;
  final VoidCallback? onCtaPressed, onButtonClick;
  final String? title, subtitle, price, buttonLink;
  final String period, buttonText;
  final List<String> features, excludedFeatures;
  final List<SpecEntry>? specs;
  final PricingCardVariant variant;
  final ArcaneGlyph? icon;

  const PricingCard({
    this.tier,
    this.onCtaPressed,
    this.title,
    this.subtitle,
    this.price,
    this.period = '/month',
    this.features = const [],
    this.excludedFeatures = const [],
    this.specs,
    this.buttonText = 'Get Started',
    this.buttonLink,
    this.onButtonClick,
    this.variant = PricingCardVariant.standard,
    this.icon,
    super.key,
  });

  const PricingCard.compact({
    required String this.title,
    required String this.price,
    this.subtitle,
    this.period = '/month',
    this.features = const [],
    this.excludedFeatures = const [],
    this.specs,
    this.buttonText = 'Get Started',
    this.buttonLink,
    this.onButtonClick,
    this.icon,
    super.key,
  }) : tier = null,
       onCtaPressed = null,
       variant = PricingCardVariant.compact;

  @override
  Widget build(BuildContext context) {
    final name = title ?? tier?.name;
    final detail = subtitle ?? tier?.description;
    final amount =
        price ??
        (tier?.price == null ? null : '${tier!.currency}${tier!.price}');
    final interval = tier == null ? period : '/${tier!.period}';
    final included = features.isEmpty
        ? tier?.features ?? const <String>[]
        : features;
    final cta = buttonText == 'Get Started'
        ? tier?.ctaText ?? buttonText
        : buttonText;
    final compact = variant == PricingCardVariant.compact;
    final ArcaneTheme theme = context.theme;
    final bool slabs = Skin.slabs(theme);
    final bool penned =
        theme.controls.buttonStyle == ButtonStyleId.knowledgeBase;
    final bool panel = _panel(context);
    final FontSize? small = panel ? FontSize.sm : null;
    final bool dense = theme.controls.buttonStyle == ButtonStyleId.studio;
    // Shadcn marks a feature with an icon instead of a character.
    Widget line(IconData mark, String feature, {bool excluded = false}) =>
        MarkRow(
          room: 4,
          crossAxisAlignment: CrossAxisAlignment.start,
          mark: Container(
            width: 16,
            height: dense ? 18 : 20,
            alignment: Alignment.center,
            child: Icon.catalogue(
              mark,
              size: IconSize.sm,
              label: excluded ? 'Excluded' : null,
              tint: excluded ? Color(theme.colors.muted) : null,
            ),
          ),
          words: Collection(
            children: <Widget>[
              Text(
                feature,
                size: FontSize.sm,
                lineHeight: dense ? LineHeight.normal : null,
                muted: excluded,
              ),
            ],
          ),
        );
    return Card(
      padding: compact
          ? EdgeInsets.all(
              theme.controls.buttonStyle == ButtonStyleId.shadcn ? 16 : 12,
            )
          : null,
      child: Collection(
        gap: compact ? 8 : 16,
        children: [
          if (icon != null) Row(children: [cardMark(context.theme, icon!)]),
          if (name != null)
            Text(
              name,
              weight: panel ? FontWeight.w600 : FontWeight.bold,
              size: panel ? FontSize.base : FontSize.lg,
            ),
          if (amount != null && amount.isNotEmpty)
            _measured(
              theme,
              amount,
              interval.isEmpty ? null : interval,
              style: slabs && !compact
                  ? const TextStyle(fontSize: 36, height: 1.1)
                  : null,
              note: small,
              quiet: true,
              spacing: 4,
            ),
          if (detail != null) Text(detail, size: small, muted: true),
          if (panel) ...[
            if (included.length + excludedFeatures.length > 0)
              Collection(
                gap: 8,
                children: <Widget>[
                  for (final String feature in included)
                    line(ArcaneIcon.check, feature),
                  for (final String feature in excludedFeatures)
                    line(ArcaneIcon.x, feature, excluded: true),
                ],
              ),
          ] else ...[
            for (final feature in included)
              if (slabs)
                ArcaneFeatureRow(feature: feature)
              else if (penned)
                ArcaneCheckItem(text: feature, fontSize: theme.bodySize)
              else
                Text('${_terminal(context) ? '√' : '✓'} $feature'),
            for (final feature in excludedFeatures)
              if (slabs)
                ArcaneFeatureRow(feature: feature, included: false)
              else
                Text(
                  'Excluded: $feature',
                  muted: true,
                  decoration: TextDecoration.lineThrough,
                ),
          ],
          if (specs?.isNotEmpty ?? false)
            KeyValueTable(
              rows: [
                for (final entry in specs!)
                  KeyValueRow.text(entry.label, entry.value),
              ],
            ),
          _cta(context, cta, buttonLink, onButtonClick ?? onCtaPressed),
        ],
      ),
    );
  }
}

class PricingGrid extends StatelessWidget {
  final List<PricingTier> tiers;
  final ValueChanged<PricingTier>? onTierSelected;
  final int? columns;
  const PricingGrid({
    required this.tiers,
    this.onTierSelected,
    this.columns,
    super.key,
  }) : assert(columns == null || columns > 0);

  @override
  Widget build(BuildContext context) => StatCardRow(
    columns: columns ?? (tiers.isEmpty ? 1 : tiers.length),
    cards: [
      for (final tier in tiers)
        PricingCard(
          tier: tier,
          onCtaPressed: onTierSelected == null
              ? null
              : () => onTierSelected!(tier),
        ),
    ],
  );
}

/// One star of a rating. It shows its value by its fill, so themes that put
/// marks around a quiet label leave them out here.
class RatingButton extends Button {
  const RatingButton({
    required super.semanticLabel,
    required super.size,
    required super.pressed,
    required super.child,
    required super.onPressed,
  }) : super.ghost();
}

class RatingStars extends StatelessWidget {
  final double rating, size;
  final int maxStars;
  final bool interactive;
  final ValueChanged<int>? onRatingChanged;
  const RatingStars({
    required this.rating,
    this.maxStars = 5,
    this.size = 16,
    this.interactive = false,
    this.onRatingChanged,
    super.key,
  }) : assert(maxStars > 0),
       assert(size > 0 && size < double.infinity),
       assert(rating >= 0 && rating <= maxStars);

  @override
  Widget build(BuildContext context) {
    final filled = rating.round().clamp(0, maxStars);
    final bool panel = _panel(context);
    final (String on, String off) = _terminal(context)
        ? ('✦', '✧')
        : ('★', '☆');
    final label = rating == rating.truncate()
        ? rating.toInt().toString()
        : rating.toString();
    final bool drawn = ComicPrint.of(context.theme) != null;
    // Yellow stars would vanish on the yellow face of a pressed button.
    final bool dense =
        context.theme.controls.buttonStyle == ButtonStyleId.studio;
    final TextColor? ink = Skin.slabs(context.theme)
        ? null
        : dense
        ? TextColor.accent
        : panel
        ? TextColor.onBackground
        : TextColor.star;
    if (!interactive) {
      if (drawn) {
        return InkStars(
          filled: filled,
          count: maxStars,
          label: '$label out of $maxStars stars',
          size: size,
        );
      }
      return Icon(
        on * filled + off * (maxStars - filled),
        label: '$label out of $maxStars stars',
        size: size,
        color: ink,
      );
    }
    return Wrap(
      spacing: dense
          ? 0
          : panel
          ? 8
          : 4,
      runSpacing: 8,
      children: [
        for (var i = 1; i <= maxStars; i++)
          RatingButton(
            semanticLabel: 'Rate $i out of $maxStars',
            size: panel ? ButtonSize.icon : ButtonSize.sm,
            pressed: i == filled,
            child: drawn
                ? InkStars(
                    filled: i <= filled ? 1 : 0,
                    count: 1,
                    label: '',
                    size: size,
                  )
                : Icon(
                    i <= filled ? on : off,
                    label: 'Rate $i out of $maxStars',
                    color: ink,
                    size: dense ? math.min(size, 18) : size,
                  ),
            onPressed: onRatingChanged == null
                ? null
                : () => onRatingChanged!(i),
          ),
      ],
    );
  }
}

class TestimonialCard extends StatelessWidget {
  final String quote, authorName;
  final String? authorTitle, authorCompany, avatarUrl;
  final int? rating;
  final bool showQuotes, showRatingBadge, showAccentBorder;
  final Color? accentColor;
  const TestimonialCard({
    required this.quote,
    required this.authorName,
    this.authorTitle,
    this.authorCompany,
    this.avatarUrl,
    this.rating,
    this.showQuotes = true,
    this.showRatingBadge = false,
    this.showAccentBorder = false,
    this.accentColor,
    super.key,
  }) : assert(rating == null || (rating >= 0 && rating <= 5));

  @override
  Widget build(BuildContext context) {
    final bool panel = _panel(context);
    final detail = [?authorTitle, ?authorCompany].join(' · ');
    final words = authorName
        .trim()
        .split(RegExp(r'\s+'))
        .where((s) => s.isNotEmpty)
        .toList();
    final initials = words.length < 2
        ? authorName
        : '${words.first.characters.first}${words.last.characters.first}';
    final Widget speaker = Row(
      spacing: 12,
      children: [
        ArcaneAvatar(
          imageUrl: avatarUrl,
          label: authorName,
          initials: initials,
        ),
        Expanded(
          child: Collection(
            gap: panel ? 0 : 4,
            children: [
              Text(
                authorName,
                size: panel ? FontSize.sm : null,
                weight: panel ? FontWeight.w500 : FontWeight.bold,
              ),
              if (detail.isNotEmpty)
                Text(detail, size: panel ? FontSize.sm : null, muted: true),
            ],
          ),
        ),
      ],
    );
    final Widget? stars = rating == null
        ? null
        : showRatingBadge
        ? Badge(label: '$rating out of 5 stars')
        : RatingStars(rating: rating!.toDouble());
    final Color? edge = showAccentBorder
        ? accentColor ?? Color(context.theme.colors.accent)
        : null;
    if (ComicPrint.of(context.theme) case final ComicPrint print) {
      return Collection(
        gap: 6,
        children: [
          ComicBalloon(
            print: print,
            line: edge?.value,
            child: Collection(
              gap: 12,
              children: [
                ?stars,
                Row(
                  spacing: 14,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (showQuotes)
                      Stack(
                        // The mark is taller than a single line of words.
                        clipOverflow: false,
                        children: [
                          const SizedBox(width: 34, height: 28),
                          Positioned(
                            top: 0,
                            left: 0,
                            child: Text(
                              '“',
                              selectable: false,
                              style: TextStyle(
                                fontFamily:
                                    context.theme.typefaces.headingOrSans,
                                fontSize: 76,
                                height: .68,
                                color: Color(print.palette.primary),
                              ),
                            ),
                          ),
                        ],
                      ),
                    Expanded(
                      child: Text(
                        quote,
                        size: FontSize.lg,
                        lineHeight: LineHeight.normal,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: speaker,
          ),
        ],
      );
    }
    return Card(
      borderColor: edge,
      child: Collection(
        gap: 12,
        children: [?stars, Text(showQuotes ? '“$quote”' : quote), speaker],
      ),
    );
  }
}
