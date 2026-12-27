import 'package:arcane_ui/src/glyph.dart';
import 'package:arcane_ui/src/key_chord.dart';
import 'package:arcane_ui/src/overlay.dart';
import 'package:arcane_ui/src/page_window.dart';
import 'package:arcane_ui/src/runtime.dart';
import 'package:arcane_ui/src/styled_box.dart';
import 'package:arcane_ui/src/widgets.dart';
import 'package:arcane_ui/src/workbench/parts.dart';
import 'package:arcane_ui/src/workbench/row_list.dart';
import 'package:arcane_ui/src/workbench/rows.dart';

/// Something that a key does anywhere on the page.
///
/// One table of these feeds the keys, the dialog that lists them and the hints
/// on the tools, so the three never differ.
class WorkShortcut {
  /// The key with what is held down, such as `Mod+Shift+K`, `F9`, `Delete` or
  /// `?`. `Mod` is Cmd on an Apple computer and Ctrl elsewhere.
  ///
  /// A letter follows what is printed on the key. A sign such as `?` counts
  /// however the keyboard types it, so leave Shift out there.
  final String keys;

  /// Other keys that do the same. The dialog leaves them out.
  final List<String> also;
  final String label;

  /// The heading that it stands under in the dialog.
  final String group;
  final IconData? icon;

  /// Null while it has no effect. The dialog still lists it.
  final VoidCallback? action;

  /// Whether the key belongs to the field while a person types. By itself that
  /// is so for a bare key and for those that edit a text, such as `Mod+C` and
  /// `Mod+Z`, and not for `Mod+S` or `F9`.
  final bool? restsWhileTyping;
  const WorkShortcut(
    this.keys,
    this.label, {
    this.group = '',
    this.also = const [],
    this.icon,
    this.action,
    this.restsWhileTyping,
  });

  /// Whether a key asks for this one, and it may answer now.
  bool matches(KeyPress press) => [keys, ...also].any((String text) {
    final KeyChord chord = KeyChord.of(text);
    return chord.fits(press) &&
        !(press.typing && (restsWhileTyping ?? chord.types));
  });

  /// The keys as they are called where the page runs, one word for each.
  List<String> words(BuildContext context) => KeyChord.of(keys).words(
    apple: PageWindow.of(context).isApple,
    names: WorkKeyNames.of(context),
  );

  /// The keys in one piece: `Ctrl+S`. A menu takes [keys] and does this itself.
  String text(BuildContext context) => words(context).join('+');

  /// The hint on a control that does the same: `Save (Ctrl+S)`.
  String tip(BuildContext context) => '$label (${text(context)})';
}

/// The shortcuts of a page.
class WorkShortcuts {
  /// In the order of the dialog. Of two with the same key the first one that
  /// has an effect counts.
  final List<WorkShortcut> all;
  const WorkShortcuts(this.all);

  /// Runs what a key asks for. Meant for [WorkPage.onKey], which gets only the
  /// keys that no control has used.
  ///
  /// It does nothing while a dialog lies over the page. A key with Ctrl or Cmd
  /// that has no effect for now counts as used, or `Mod+S` would bring up the
  /// window of the browser that saves the page.
  bool handle(KeyPress press) {
    if (press.covered) return false;
    bool idle = false;
    for (final WorkShortcut shortcut in all) {
      if (!shortcut.matches(press)) continue;
      if (shortcut.action case final VoidCallback action) {
        action();
        return true;
      }
      idle = true;
    }
    return idle && (press.control || press.meta);
  }

  /// The shortcuts under their headings, in the order of the table.
  Map<String, List<WorkShortcut>> get groups {
    final Map<String, List<WorkShortcut>> groups = {};
    for (final WorkShortcut shortcut in all) {
      (groups[shortcut.group] ??= []).add(shortcut);
    }
    return groups;
  }
}

/// Lists the shortcuts of a page. A row does what its key does, and one without
/// an [WorkShortcut.action] only tells the key.
class WorkShortcutsDialog extends StatelessWidget {
  final WorkShortcuts shortcuts;
  final bool open;
  final VoidCallback onClose;
  final String title, closeLabel;
  const WorkShortcutsDialog(
    this.shortcuts, {
    required this.open,
    required this.onClose,
    this.title = 'Shortcuts',
    this.closeLabel = 'Close',
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final PageWindow window = PageWindow.of(context);
    // The names stay in one line below each other.
    final bool icons = shortcuts.all.any((shortcut) => shortcut.icon != null);
    return ArcaneDialog(
      isOpen: open,
      onClose: onClose,
      title: title,
      closeLabel: closeLabel,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (open)
            for (final MapEntry(key: String name, value: List<WorkShortcut> all)
                in shortcuts.groups.entries) ...[
              if (name.isNotEmpty) WorkHeading(name, tag: BoxTag.h3),
              WorkList(
                label: name.isEmpty ? title : name,
                children: [
                  for (final WorkShortcut shortcut in all)
                    WorkRow(
                      name: shortcut.label,
                      leading: switch (shortcut.icon) {
                        final IconData icon => icon(size: IconSize.sm),
                        null when icons => const SizedBox(width: 16),
                        null => null,
                      },
                      marks: [WorkKeys(shortcut.words(context))],
                      onTap: shortcut.action == null
                          ? null
                          : () {
                              onClose();
                              // The dialog gives the focus back first.
                              window.afterBuild(() => shortcut.action?.call());
                            },
                    ),
                ],
              ),
            ],
        ],
      ),
    );
  }
}
