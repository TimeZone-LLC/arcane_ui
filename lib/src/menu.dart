import 'package:arcane_ui/src/glyph.dart';
import 'package:arcane_ui/src/navigation.dart';
import 'package:arcane_ui/src/page_window.dart';
import 'package:arcane_ui/src/runtime.dart';
import 'package:arcane_ui/src/screens.dart';
import 'package:arcane_ui/src/widgets.dart';

/// The edge that a menu shares with its trigger, [left] for the start. The page
/// mirrors both edges when it reads from right to left.
enum DropdownAlignment { left, right, center }

sealed class ArcaneMenuItem {
  const ArcaneMenuItem();

  String get label => '';
  ArcaneGlyph? get icon => null;

  /// A second line. In an item that is off it says why, and the menu opens for
  /// it even if nothing can be chosen.
  String? get description => null;

  /// See [MenuItemAction.shortcut].
  String? get shortcut => null;
  bool get enabled => false;

  /// Whether the arrow keys stop at the item.
  bool get reachable => enabled || description != null;

  /// Selection belongs to the caller. Both adapters use this dispatch so a
  /// disabled item or an already selected radio never changes shared state.
  void activate() {
    if (!enabled) return;
    switch (this) {
      case MenuItemAction(
        :final onSelect,
        :final destination,
        :final onNavigate,
      ):
        if (onSelect != null) {
          onSelect();
        } else if (destination != null && !destination.hasScheme) {
          onNavigate?.call(destination);
        }
      case MenuItemCheckbox(:final checked, :final onChanged):
        onChanged!(!checked);
      case MenuItemRadio(:final selected, :final value, :final onChanged):
        if (!selected) onChanged!(value);
      case MenuItemSeparator() || MenuItemLabel() || MenuItemSubmenu():
        return;
    }
  }
}

class MenuItemAction extends ArcaneMenuItem {
  @override
  final String label;
  @override
  final ArcaneGlyph? icon;
  @override
  final String? description;

  /// The keys that do the same, such as `Mod+D`, `Alt+Up` or `F2`. `Mod` is Cmd
  /// on an Apple computer and Ctrl elsewhere. The menu calls them as the
  /// computer does and leaves them out on a phone.
  @override
  final String? shortcut;
  final String? href;
  final ValueChanged<Uri>? onNavigate;
  final bool disabled, destructive;
  final VoidCallback? onSelect;
  const MenuItemAction({
    required this.label,
    this.icon,
    this.description,
    this.shortcut,
    this.disabled = false,
    this.destructive = false,
    this.onSelect,
    this.href,
    this.onNavigate,
  });
  Uri? get destination =>
      disabled || onSelect != null ? null : linkDestination(href);

  @override
  bool get enabled => !disabled && (onSelect != null || destination != null);

  /// Resolve against the current host before enabling a native menu choice.
  VoidCallback? action(BuildContext context) => disabled
      ? null
      : onSelect ??
            linkAction(context, destination, label, navigate: onNavigate);
}

class MenuItemSeparator extends ArcaneMenuItem {
  const MenuItemSeparator();
}

class MenuItemLabel extends ArcaneMenuItem {
  @override
  final String label;
  const MenuItemLabel({required this.label});
}

class MenuItemCheckbox extends ArcaneMenuItem {
  @override
  final String label;
  @override
  final ArcaneGlyph? icon;
  @override
  final String? description;

  /// See [MenuItemAction.shortcut].
  @override
  final String? shortcut;
  final bool checked, disabled;
  final ValueChanged<bool>? onChanged;
  const MenuItemCheckbox({
    required this.label,
    this.icon,
    this.description,
    required this.checked,
    this.disabled = false,
    this.shortcut,
    this.onChanged,
  });
  @override
  bool get enabled => !disabled && onChanged != null;
}

class MenuItemRadio extends ArcaneMenuItem {
  @override
  final String label;
  @override
  final ArcaneGlyph? icon;
  @override
  final String? description;
  final String group, value;
  final bool selected, disabled;
  final ValueChanged<String>? onChanged;
  const MenuItemRadio({
    required this.label,
    this.icon,
    this.description,
    required this.group,
    required this.value,
    required this.selected,
    this.disabled = false,
    this.onChanged,
  });
  @override
  bool get enabled => !disabled && onChanged != null;
}

class MenuItemSubmenu extends ArcaneMenuItem {
  @override
  final String label;
  @override
  final ArcaneGlyph? icon;
  final List<ArcaneMenuItem> children;
  final String? id;
  final bool disabled;

  /// The way out of the submenu for a finger, which sees one level at a time.
  /// Null for 'Back to' with the name of the level before.
  final String? backLabel;
  const MenuItemSubmenu({
    required this.label,
    this.icon,
    required this.children,
    this.disabled = false,
    this.id,
    this.backLabel,
  });
  @override
  bool get enabled => !disabled && children.any((item) => item.reachable);
}

class ArcaneDropdownMenu extends Widget {
  final String? id;

  /// Null for a menu that only hangs [at] a point. It takes no room on the page
  /// and needs a [menuLabel] and [isOpen].
  final Widget? trigger;

  /// When provided, the trigger supplies its own appearance. The host
  /// supplies a single focusable button with this accessible name.
  final String? triggerLabel;

  /// Current value announced alongside a custom trigger.
  final String? triggerDescription;

  /// Accessible popup name, defaulting to the trigger's name.
  final String? menuLabel;
  final Widget? footer;
  final List<ArcaneMenuItem> items;
  final DropdownAlignment alignment;
  final double? width;
  final bool initiallyOpen, keepOpenOnAction, fullWidth;
  final bool inMenubar;

  /// A supplied value updates the popup when the parent changes it.
  /// Leave null to let the host manage visibility after [initiallyOpen].
  final bool? isOpen;

  /// Reports user opens and dismissals, including outside presses and Escape.
  /// Applying a value supplied through [isOpen] does not echo an event.
  final ValueChanged<bool>? onOpenChange;

  /// Where a menu that opens through [isOpen] hangs, such as at the pointer of
  /// a right press. The focus then goes back to what had it, and not to the
  /// trigger.
  final PointerSpot? at;
  const ArcaneDropdownMenu({
    this.inMenubar = false,
    this.id,
    this.trigger,
    this.triggerLabel,
    this.triggerDescription,
    this.menuLabel,
    this.footer,
    required this.items,
    this.alignment = DropdownAlignment.left,
    this.width,
    this.initiallyOpen = false,
    this.isOpen,
    this.onOpenChange,
    this.at,
    this.keepOpenOnAction = false,
    this.fullWidth = false,
    super.key,
  }) : assert(width == null || width > 0),
       assert(
         trigger != null ||
             menuLabel != null &&
                 (isOpen == false || isOpen == true && at != null),
         'A menu without a trigger needs a menuLabel, isOpen and at',
       );

  Button? get _source => switch (trigger) {
    final Button button => button,
    final ButtonSource source => source.button,
    _ => null,
  };

  /// The tooltip of an icon that opens the menu. A host shows it like the title
  /// of a box, so that it is gone once the menu is there.
  String? get triggerHint => switch (trigger) {
    IconButton(:final String? tooltip) ||
    Button(:final String? tooltip) => tooltip,
    _ => null,
  };

  bool _canOpen(Button? button) {
    if (button != null && (button.disabled || button.loading)) return false;
    return items.any((item) => item.reachable);
  }

  /// Whether the menu opens.
  bool get enabled => _canOpen(_source);

  Button triggerButton(VoidCallback toggle) {
    final button = _source;
    final enabled = _canOpen(button);
    if (button == null) {
      return Button.ghost(
        child: trigger,
        fullWidth: fullWidth,
        disabled: !enabled,
        onPressed: toggle,
      );
    }
    return Button(
      id: button.id == id ? null : button.id,
      label: button.label,
      semanticLabel: button.semanticLabel,
      icon: button.icon,
      iconPosition: button.iconPosition,
      child: button.child,
      variant: button.variant,
      size: button.size,
      disabled: !enabled,
      loading: button.loading,
      truncate: button.truncate,
      loadingLabel: button.loadingLabel,
      minWidth: button.minWidth,
      autofocus: button.autofocus,
      fullWidth: fullWidth || button.fullWidth,
      onPressed: toggle,
    );
  }
}

/// Use secondary click, long press, the menu key or Shift+F10 to open
/// contextual actions. A button's original primary action remains available.
class ArcaneContextMenu extends ArcaneDropdownMenu {
  const ArcaneContextMenu({
    super.id,
    required super.trigger,
    required super.items,
    super.keepOpenOnAction,
    super.key,
  });

  @override
  Button triggerButton(VoidCallback toggle) {
    final source = trigger;
    if (source is Button && source.enabled) return source;
    return super.triggerButton(toggle);
  }
}
