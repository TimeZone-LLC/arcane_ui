import 'package:arcane_ui/comic_face.dart';
import 'package:arcane_ui/menu_face.dart';
import 'package:arcane_ui/src/skin.dart';
import 'package:arcane_ui_theme/arcane_ui_theme.dart';
import 'package:arcane_ui/src/ascii_panel.dart';
import 'package:arcane_ui/src/bevel.dart';
import 'package:arcane_ui/src/glyph.dart';
import 'package:arcane_ui/src/icons.dart';
import 'package:arcane_ui/src/menu.dart';
import 'package:arcane_ui/src/running_head.dart';
import 'package:arcane_ui/src/runtime.dart';
import 'package:arcane_ui/src/screens.dart';
import 'package:arcane_ui/src/widgets.dart';

class PopupMenu extends StatelessWidget {
  final Widget child;
  final List<ArcaneMenuItem> items;
  const PopupMenu({required this.child, required this.items, super.key});

  @override
  Widget build(BuildContext context) =>
      ArcaneDropdownMenu(trigger: child, items: items);
}

class IconButtonMenu extends StatelessWidget {
  final IconData icon;
  final List<ArcaneMenuItem> items;
  final String? semanticLabel;
  const IconButtonMenu({
    required this.icon,
    required this.items,
    this.semanticLabel,
    super.key,
  });
  @override
  Widget build(BuildContext context) => ArcaneDropdownMenu(
    items: items,
    trigger: Button.ghost(
      icon: icon(size: IconSize.md),
      size: ButtonSize.icon,
      semanticLabel: semanticLabel ?? 'More actions',
    ),
  );
}

class TextButtonMenu extends PopupMenu {
  const TextButtonMenu({required super.child, required super.items, super.key});
}

class OutlineButtonMenu extends StatelessWidget {
  final String label;
  final List<ArcaneMenuItem> items;
  const OutlineButtonMenu({
    required this.label,
    required this.items,
    super.key,
  });
  @override
  Widget build(BuildContext context) => ArcaneDropdownMenu(
    items: items,
    trigger: Button.outline(label: label),
  );
}

class DeleteIconButton extends StatelessWidget implements ButtonSource {
  final VoidCallback? onPressed;
  const DeleteIconButton({this.onPressed, super.key});
  IconButton get _icon => IconButton.destructive(
    icon: ArcaneIcon.trash2(),
    tooltip: 'Delete',
    onPressed: onPressed,
  );
  @override
  Button get button => _icon.button;
  @override
  Widget build(BuildContext context) => _icon;
}

class DeleteMenuButton extends StatelessWidget {
  final VoidCallback? onPressed;
  final String label;
  const DeleteMenuButton({this.onPressed, this.label = 'Delete', super.key});
  @override
  Widget build(BuildContext context) => IconButtonMenu(
    icon: ArcaneIcon.moreHorizontal,
    items: [
      MenuItemAction(
        label: label,
        destructive: true,
        onSelect: onPressed,
        icon: ArcaneIcon.trash2(),
      ),
    ],
  );
}

class ArcaneMenubarMenu {
  final String label;
  final List<ArcaneMenuItem> items;
  const ArcaneMenubarMenu({required this.label, required this.items});
}

/// Each trigger is a separate keyboard stop. Wrap onto additional lines
/// instead of clipping commands when text is enlarged.
class ArcaneMenubar extends StatelessWidget {
  final List<ArcaneMenubarMenu> menus;
  final int? openMenuIndex;
  final ValueChanged<int?>? onMenuChange;

  const ArcaneMenubar({
    required this.menus,
    this.openMenuIndex,
    this.onMenuChange,
    super.key,
  });
  @override
  Widget build(BuildContext context) {
    final items = [
      for (final (index, menu) in menus.indexed)
        ArcaneDropdownMenu(
          inMenubar: true,
          isOpen: onMenuChange == null && openMenuIndex == null
              ? null
              : openMenuIndex == index,
          onOpenChange: (open) {
            // A late dismissal from a sibling must not clear its replacement.
            if (open || openMenuIndex == index) {
              onMenuChange?.call(open ? index : null);
            }
          },
          trigger: Button.ghost(label: menu.label),
          items: menu.items,
        ),
    ];
    final theme = context.theme;
    if (!Skin.covers(theme)) {
      return Wrap(spacing: 4, runSpacing: 4, children: items);
    }
    final skin = Skin(theme);
    final palette = skin.palette;
    final group = Wrap(
      spacing: skin.classic
          ? 0
          : skin.ascii
          ? 5.78
          : 4,
      runSpacing: 4,
      children: items,
    );
    if (skin.ascii) return AsciiBar(child: group);
    if (skin.book) {
      return RunningHead(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: group,
      );
    }
    if (skin.classic) {
      return beveled(palette, Bevel.band, child: group);
    }
    if (skin.brutal) {
      final Color ink = Color(skin.outlineInk);
      return Wrap(
        children: [
          Container(
            decoration: BoxDecoration(
              color: Color(palette.card),
              border: Border.all(color: ink, width: 3),
              boxShadow: [BoxShadow(color: ink, offsetX: 5, offsetY: 5)],
            ),
            child: Wrap(
              children: [
                for (final (index, item) in items.indexed) ...[
                  if (index > 0)
                    Container(
                      width: 3,
                      height: MenuFace(theme).height,
                      color: ink,
                    ),
                  item,
                ],
              ],
            ),
          ),
        ],
      );
    }
    if (skin.comic) {
      return Container(
        padding: const EdgeInsets.all(4),
        decoration: ComicDecoration.panel(skin.inks),
        child: group,
      );
    }
    final int? fill = switch (skin.style) {
      ButtonStyleId.neon || ButtonStyleId.studio => palette.card,
      ButtonStyleId.shadcn => palette.background,
      ButtonStyleId.arcane => palette.muted,
      _ => null,
    };
    return Container(
      padding: skin.minimal
          ? EdgeInsets.zero
          : const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
      decoration: BoxDecoration(
        color: fill == null ? null : Color(fill),
        borderRadius: skin.minimal ? Radius.none : Radius.md,
        boxShadow: skin.shadcn
            ? const [
                BoxShadow(color: Color(0x0d000000), offsetY: 1, blurRadius: 2),
              ]
            : null,
        border: skin.minimal
            ? Border.ruled(
                color: Color(palette.foreground),
                foot: Color(palette.input),
              )
            : Border.all(color: Color(skin.outlineInk)),
      ),
      child: group,
    );
  }
}

class ArcaneMegaMenuSection {
  final String? title;
  final List<ArcaneMenuItem> items;
  const ArcaneMegaMenuSection({this.title, required this.items});
}

class ArcaneMegaMenu extends StatelessWidget {
  final String label;
  final List<ArcaneMegaMenuSection> sections;
  final Widget? footer;
  const ArcaneMegaMenu({
    required this.label,
    required this.sections,
    this.footer,
    super.key,
  });
  @override
  Widget build(BuildContext context) {
    final entries = <ArcaneMenuItem>[];
    for (final section in sections) {
      if (section.items.isEmpty) continue;
      if (entries.isNotEmpty) entries.add(const MenuItemSeparator());
      if (section.title != null) {
        entries.add(MenuItemLabel(label: section.title!));
      }
      entries.addAll(section.items);
    }
    return ArcaneDropdownMenu(
      trigger: Button.ghost(
        label: label,
        icon: ArcaneIcon.chevronDown(),
        iconPosition: ButtonIconPosition.trailing,
      ),
      width: 420,
      items: entries,
      footer: footer,
    );
  }
}
