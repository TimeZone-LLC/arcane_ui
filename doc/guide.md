## Getting started

Build a reading list that runs in a browser and a native window. You’ll write the counter, layout and button behavior once in Dart.

These examples use Dart 3.13.7 and Flutter 3.47.9. Install Flutter and put its `bin` directory and the Pub cache’s `bin` directory on your PATH. Then create a project in a new directory.

```sh
dart pub global activate jaspr_cli 0.23.5
dart pub global activate arcane_ui_cli 0.8.1
arcane doctor
arcane create reading_room
cd reading_room
arcane check
arcane run web
```

Open the address printed by Jaspr. The starter dashboard includes a project form, session counter and theme controls. You’ll add the reading list to that dashboard without changing either host.

| Location | What goes here |
| --- | --- |
| `app/lib/` | Shared screens, state and application logic |
| `web/lib/` | Jaspr entry points, HTML and browser integration |
| `native/lib/` | Flutter entry point, platform services and native links |
| `web/test/`, `native/test/` | Tests for each renderer |
| `test/` | Browser, accessibility and performance scripts |

## Live example

Choose a theme in the header to apply it to the guides and the examples on this page. The button beside it switches light and dark mode. All ten themes ship as presets with the library.

Press **Mark as read** once, then **Next theme** to change just the example. The count should stay at two as you cycle through all ten themes. Finish the last two chapters to disable the button. **Reset** starts a fresh list.

[DEMO]

The example uses two independent pieces of state. The preview owns the theme choice and `ReadingList` owns the unread count. A theme change rebuilds the view while the reading list keeps its place.

## Add the widget to your app

Expand **ReadingList source** above and copy the code into `app/lib/reading_list.dart`. In `app/lib/app.dart`, add this import beside the existing imports.

```dart
import 'package:arcane_app/reading_list.dart';
```

The CLI names the shared Dart package `arcane_app`, even when the project directory is called `reading_room`. Find `Widget dashboard()` in the same file. Insert the following entry at the start of the outer `Column`’s children, immediately before `ResponsiveGrid`.

```dart
const ReadingList(),
```

Save both files and reopen the dashboard. The starter’s **Theme** picker now controls the reading list as well. The **Next theme** button belongs to the documentation preview, so you can use the starter’s picker without adding another selector.

To compare the two renderers, stop the current command with Ctrl+C. On a Mac with desktop support enabled, run both hosts together.

```sh
arcane run web macos
```

For a phone, replace `macos` with a connected device ID from `arcane doctor`. Each running app has its own state. Marking a chapter as read in the browser leaves the phone’s counter unchanged.

## Keep state with the right record

Use a `StatelessWidget` for output derived entirely from inputs. Use a `StatefulWidget` when an interaction changes a value that the widget owns. In the live example, `remaining` belongs to the state object. Putting it inside `build` would restore three unread chapters every time the view rebuilt.

When readers can reorder their books, give each row a stable identity. Add this helper below `ReadingList` in `reading_list.dart`.

```dart
Widget bookShelf(List<String> bookIds) => Column(
  spacing: 24,
  children: [
    for (final id in bookIds)
      Column(
        key: ValueKey(id),
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 8,
        children: [
          Text(id, heading: true),
          const ReadingList(),
        ],
      ),
  ],
);
```

Replace `const ReadingList(),` in the dashboard with `bookShelf(['Atlas', 'Field notes']),`. Each book now has its own counter. The key sits on the repeated row, where its parent can match the book across reorders. Use a unique, permanent ID in a real collection so a title edit keeps the same row.

State lasts while its widget is mounted. If you remove the dashboard when navigating away, place progress in a longer-lived parent or store it through a service.

## Design for the available width

The example uses `Wrap` so the two buttons can share a line when there’s room and move onto separate lines when the column narrows. `spacing` separates neighbors on one line. `runSpacing` controls the gap between lines.

For larger sections, give `ResponsiveGrid` an `Adaptive<int>` column count. This helper can live in the same file as the reading list.

```dart
Widget libraryGrid(List<Widget> books) => ResponsiveGrid(
  columns: const Adaptive(
    compact: 1,
    medium: 2,
    expanded: 3,
    wide: 4,
  ),
  spacing: 16,
  children: books,
);
```

The four width classes start at 0, 600, 1024 and 1440 logical pixels. Try resizing across a boundary with long book titles and enlarged text. For a control inside a narrow sidebar on a wide desktop, use `LayoutBuilder` and read `constraints.maxWidth` to see how much space the control actually has.

## Set the theme

Wrap a subtree in `Theme` to give it a local appearance. For example, replace the dashboard entry with this expression to preview a single list in the Ascii style.

```dart
const Theme(
  data: ArcaneTheme.ascii,
  child: ReadingList(),
),
```

The nearest theme supplies the controls’ appearance. Remove this wrapper when the list should follow the dashboard picker again. For custom controls, read `context.theme` during the build so changes reach the widget. The [theme guide](../arcane_ui_theme/) covers presets, brightness, contrast and reduced motion.

## Draw your own look

A website with its own design needs none of the themes. Build it from `StyledBox`. Each box takes an HTML tag and a list of `BoxStyle` values, and later styles win over earlier ones. The web renderer writes them as CSS rules, so columns and hover colors are right before the scripts load. The Flutter renderer lays out the same values itself.

```dart
const Color ink = Color(0xff1d1a16);

const BoxStyle plans = BoxStyle(
  display: BoxDisplay.grid,
  columns: Track.one,
  rowGap: Length.px(16),
  columnGap: Length.px(16),
  on: [BoxOn(BoxWhen.atLeast(768), BoxStyle(columns: Track.two))],
);

const BoxStyle plan = BoxStyle(
  display: BoxDisplay.block,
  padding: Insets.all(Length.px(24)),
  border: BoxLines.all(BoxLine(1, Color(0xffd8d0c4))),
  corners: BoxCorners.all(Length.px(6)),
  color: ink,
  on: [BoxOn(BoxWhen.hovered, BoxStyle(border: BoxLines.all(BoxLine(1, ink))))],
);

Widget planLink(String name, String price, String href) => StyledBox(
  tag: BoxTag.a,
  href: href,
  styles: const [plan],
  children: [
    StyledBox(tag: BoxTag.h2, children: [TextRun(name)]),
    TextRun(price),
  ],
);
```

`on` holds the changes for a condition. `BoxWhen` covers window and container widths, hover, focus, pressed and open boxes, and preferences such as reduced motion. A box can also follow another one: name that box in its `groups`, then use `BoxWhen.around` in a box within it or `BoxWhen.inside` in a box around it.

A tag says what a box is and gives it no look. `BoxTag.b` stays as light as the words around it, and `BoxTag.sup` stays on the line until `LineSeat` moves it:

```dart
const Widget squareMetres = StyledBox(
  tag: BoxTag.span,
  children: [
    TextRun('40 m'),
    StyledBox(
      tag: BoxTag.sup,
      styles: [
        BoxStyle(fontSize: Length.em(.7), lineSeat: LineSeat.raised),
      ],
      children: [TextRun('2')],
    ),
  ],
);
```

`LineSeat.lowered` does the same below the line. In a row of links or pictures, `BoxSemantics.current` tells a screen reader which one is on screen: `BoxCurrent.page` for a link to the open page, and `BoxCurrent.item` for anything without a name of its own.

Put a `StyledPage` at the root in place of a `Theme`. Its style fills the window, and `focus` draws the keyboard focus on every box that has no focus style of its own.

```dart
Widget page(Widget content) => StyledPage(
  style: const BoxStyle(
    background: Color(0xfffbf8f2),
    color: ink,
    fonts: ['Charter', 'Georgia', 'serif'],
  ),
  focus: const BoxStyle(outline: BoxLine(2, ink), outlineGap: 2),
  child: content,
);
```

For a light and a dark page, give a color its two values once. `DuoColor` takes the light one first, and `dark` on the page chooses. Styles stay constant, and everything from borders to drawings follows.

```dart
const DuoColor paper = DuoColor(0xfffbf8f2, 0xff161412);
const DuoColor words = DuoColor(0xff1d1a16, 0xfff1ece4);

Widget page(Widget content, {required bool dark}) => StyledPage(
  dark: dark,
  style: const BoxStyle(background: paper, color: words),
  child: content,
);
```

`PictureFill` has a `dark` picture of its own for the same page. Without one it shows the first picture in both.

A box with a `container` lends its size to the boxes inside: `Length.cqw` and `Length.cqh` are shares of it, and `BoxWhen.boxAtLeast` and `BoxWhen.boxAtMost` follow it. `before` and `after` draw a line or a sign that belongs to the look and not to the text. `clip` cuts a box to a shape and `blend` mixes it with what lies behind it.

```dart
const BoxStyle poster = BoxStyle(
  position: BoxPosition.relative,
  aspectRatio: 16 / 9,
  container: '',
  containsHeight: true,
);

const BoxStyle posterTitle = BoxStyle(
  fontSize: Length.min([Length.cqw(12), Length.cqh(24)]),
  after: BoxPiece(
    BoxStyle(
      position: BoxPosition.absolute,
      left: Length.zero,
      bottom: Length.zero,
      width: Length.full,
      height: Length.px(3),
      background: ink,
      clip: BoxClip.inset(Insets.only(right: Length.full)),
      transitions: [
        BoxTransition([BoxChange.clip], duration: Duration(milliseconds: 200)),
      ],
      on: [BoxOn(BoxWhen.hovered, BoxStyle(clip: BoxClip.inset(Insets.zero)))],
    ),
  ),
);
```

`StyledImage` and `StyledDrawing` cover pictures and vector drawings. A drawing has lines, a `fill` or both, in a grid of any shape. Give its circles as `circles`, such as `DrawingCircle(8, 8, 6)` under the handle of a lens, because a browser draws them rounder than arcs in a path. `StyledField` takes a line of text, or a longer one with `lines`. `StyledSelect` opens the list of choices of the platform, and shows its `value` until you give it another one. It has no look of its own, so lay it over the box that shows the choice, with an opacity of 0:

```dart
Widget country(String? chosen, ValueChanged<String> onChanged) => StyledBox(
  styles: const [
    BoxStyle(
      position: BoxPosition.relative,
      padding: Insets.all(Length.px(12)),
      border: BoxLines.all(BoxLine(1, ink)),
      on: [
        BoxOn(BoxWhen.focusWithin, BoxStyle(shadows: [Shade(ink, spread: 1)])),
      ],
    ),
  ],
  children: [
    StyledBox(
      semantics: BoxSemantics.decoration,
      children: [TextRun(chosen ?? 'Country')],
    ),
    StyledSelect(
      items: const [SelectItem('Austria'), SelectItem('Norway')],
      value: chosen,
      placeholder: 'Country',
      semantics: const BoxSemantics(label: 'Country'),
      onChanged: onChanged,
      styles: const [
        BoxStyle(
          position: BoxPosition.absolute,
          top: Length.zero,
          left: Length.zero,
          width: Length.full,
          height: Length.full,
          opacity: 0,
        ),
      ],
    ),
  ],
);
```

A box with the tag `BoxTag.dialog` lies over the window for as long as the app has it, and asks to go with `onDismiss`.

To scroll, measure or find a box from code, use `PageWindow.of(context)`. Its `focus` selects the text of a field with one line. Pass `selects: false` to leave the caret where it was. Choose column counts with `BoxWhen` and not with `LayoutBuilder`, because the server does not know the window of the visitor.

## Build an editor or a console

`package:arcane_ui/workbench.dart` holds the parts of a program that fills the window: a toolbar, panes at both sides, lists, settings and a status line. The controls inside them are the ordinary ones of the library. This editor keeps a shelf of books.

```dart
import 'package:arcane_ui/arcane_ui.dart';
import 'package:arcane_ui/workbench.dart';

final ArcaneTheme _studio = workbenchTheme('Shelf', WorkAccent.sky);
final ArcaneTheme shelfLight = _studio.preferences();
final ArcaneTheme shelfDark = _studio.preferences(dark: true);

final class Book {
  final String id;
  String title;
  double? pages;
  Book(this.id, this.title, [this.pages]);
}

class ShelfEditor extends StatefulWidget {
  final bool dark;
  const ShelfEditor({this.dark = true});

  @override
  State<ShelfEditor> createState() => _ShelfEditorState();
}

class _ShelfEditorState extends State<ShelfEditor> {
  final ToastManager toasts = ToastManager();
  final WorkQuestions questions = WorkQuestions();
  final List<Book> books = [
    Book('atlas', 'Atlas', 320),
    Book('notes', 'Field notes'),
  ];
  String at = 'atlas';
  String? pagesProblem;
  bool shelf = true, shelfDrawer = false;

  Book? get book => books.where((Book one) => one.id == at).firstOrNull;

  Future<void> remove(Book gone) async {
    final WorkAnswer answer = await questions.ask(
      WorkQuestion('Delete ${gone.title}?', main: 'Delete', destructive: true),
    );
    if (answer != WorkAnswer.main || !mounted) return;
    final int place = books.indexOf(gone);
    setState(() => books.remove(gone));
    toasts.success(
      'Deleted ${gone.title}',
      action: ToastAction(
        label: 'Undo',
        onPressed: () => setState(() => books.insert(place, gone)),
      ),
    );
  }

  @override
  void dispose() {
    questions.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => WorkPage(
    theme: widget.dark ? shelfDark : shelfLight,
    overlays: [ArcaneSonner(manager: toasts), WorkQuestionDialog(questions)],
    child: WorkFrame(
      toolbar: WorkBar(
        start: [
          WorkToolButton(
            WorkTool(
              'Shelf',
              id: 'show-shelf',
              icon: ArcaneIcon.panelLeft,
              onPressed: () => setState(() {
                shelf = !shelf;
                shelfDrawer = !shelfDrawer;
              }),
            ),
          ),
        ],
        middle: const Text('Reading room'),
      ),
      side: WorkPane(
        label: 'Shelf',
        open: shelf,
        drawer: shelfDrawer,
        onDrawer: (bool open) => setState(() => shelfDrawer = open),
        opener: 'show-shelf',
        child: WorkScroll(child: _shelf()),
      ),
      content: book == null
          ? const WorkEmpty(title: 'No book selected')
          : WorkScroll(child: _details(book!)),
    ),
  );

  Widget _shelf() => WorkList(
    label: 'Books',
    onMove: (int from, int to) =>
        setState(() => books.insert(to, books.removeAt(from))),
    children: [
      for (final Book one in books)
        WorkRow(
          id: one.id,
          name: one.title,
          active: one.id == at,
          onTap: () => setState(() => at = one.id),
          onRename: (String title) => setState(() => one.title = title),
          menu: [
            const WorkRenameItem(),
            const WorkMoveItem.up(),
            const WorkMoveItem.down(),
            MenuItemAction(label: 'Delete', onSelect: () => remove(one)),
          ],
        ),
    ],
  );

  Widget _details(Book book) => WorkProperties(
    children: [
      WorkProperty(
        label: 'Pages',
        controlId: 'pages',
        problem: pagesProblem,
        onReset: book.pages == null
            ? null
            : () => setState(() => book.pages = null),
        control: WorkNumber(
          id: 'pages',
          value: book.pages,
          min: 1,
          whole: true,
          onProblem: (String? text) => setState(() => pagesProblem = text),
          onChanged: (double? next) => setState(() => book.pages = next),
        ),
      ),
    ],
  );
}
```

`workbenchTheme` builds the theme from a name and an accent. Keep its light and its dark version in two variables for the life of the app, because the library caches looks by theme object.

`WorkFrame` lays out the window. Up to 760 pixels the side pane becomes a drawer over the content, and `drawer` decides instead of `open`. Give the drawer the `id` of the button that opens it as `opener`, so that the focus returns there. `dock` takes a second pane at the other side, and `footer` a status line.

Put messages, questions and dialogs into `WorkPage.overlays`. A toast answers an action and can offer Undo. A `WorkNotice` stays until its cause is gone, such as a lost connection; pass a `WorkNotices` as `notice` of the frame. A `WorkQuestion` waits for an answer before anything goes on.

| Part | Use |
| --- | --- |
| `WorkBar`, `WorkTools` | Toolbars whose tools move into a menu when the room ends |
| `WorkShortcuts` | One table of keys for the page, the hints and the shortcut dialog |
| `WorkList`, `WorkLongList` | Rows to select, rename, reorder and drop; from about 200 rows use the long one |
| `WorkOrder` | Settings that open in place and change their order |
| `WorkGroup`, `WorkProperty` | Settings with a name, a problem, a tip and a reset |
| `WorkColumns` | Groups of settings in two columns on a wide page |
| `WorkNumber`, `WorkColor`, `WorkChoice`, `WorkText`, `WorkSuggest`, `WorkCode` | Fields for settings and files |
| `WorkLoading`, `WorkEmpty`, `WorkProgress` | What a pane shows before, instead of and during work |
| `WorkSplit`, `WorkPopover`, `WorkDrop` | A movable line between two parts, settings behind a button, files dropped on the page |

Give the reason why a value is refused to `problem` of its `WorkProperty`. The field in the row is marked by it, and a row with several fields marks all of them. A text that the app refuses stays in the field until the reader has left it. To take a letter away at once, give the field a corrected text.

Every word that a part shows or reads out is a parameter with an English default. A label that contains a name is a function, such as `resetLabel: (String name) => 'Reset $name'`, so a translation can order its words.

A row moves with Alt and the arrow keys as well as with the pointer. The [testing guide](../arcane_ui_test/) runs this editor in memory with `PageDriver`.

## Save progress on the device

Use `context.services` to reach the current host. The following helper saves a count as a string under a book-specific key. Put it below the widget in the shared file.

```dart
Future<Result<void>> saveProgress(
  PlatformServices services,
  String bookId,
  int remaining,
) {
  return services.call(
    Operation.write,
    (key: 'reading.$bookId', value: remaining.toString()),
  );
}
```

Call it from an action after updating the count. Check `result.ok` before displaying a saved indicator. If you await the result before updating the view, check `mounted` first. On restore, call `Operation.read` with the same key, check the status and parse the value with `int.tryParse`. A missing entry on the first visit is a normal reason to use the initial count.

The [platform guide](../arcane_ui_platform/) shows how to register a service, handle missing capabilities and distinguish a cancelled request from a failed one.

## Check both renderers

From the project root, run the shared checks and build the web host.

```sh
arcane check
arcane build web
```

For a behavior test, start with three chapters, press the primary action three times and check for **All caught up**. Verify that a fourth press cannot decrement the count. Reset the list, change the theme and check that the restored count survives.

The [testing guide](../arcane_ui_test/) includes runnable examples for in-memory storage and state preservation. For release builds and commands that target specific devices, see the [CLI guide](../arcane_ui_cli/).

## Explore the hosts

Use the [Jaspr guide](../arcane_ui_jaspr/) for server-rendered pages, browser interaction and hydration. Use the [Flutter guide](../arcane_ui_flutter/) for native startup, device permissions and platform configuration.

Keeping host imports in their own directories lets the same shared package run with the standalone Dart SDK. If a shared screen needs a browser API or native plugin, pass the data through a typed operation and implement the handler in the host that supports it.

## Component gallery

The gallery renders the library’s components with the theme and mode selected in the header. Every control works, so you can compare hover, focus, disabled and invalid states before choosing a preset.

[GALLERY]
