import 'dart:convert';
import 'dart:typed_data';

import 'package:arcane_ui/arcane_ui.dart';
import 'package:arcane_ui/workbench.dart';
import 'package:test/test.dart';

import 'nested.dart';

/// A window that only knows its size and its keyboard.
class _Window implements PageWindow {
  @override
  double width;
  @override
  final bool isApple;
  final List<VoidCallback> resized = [];
  _Window({this.width = 1280, this.isApple = false});

  @override
  VoidCallback onResize(VoidCallback callback) {
    resized.add(callback);
    return () => resized.remove(callback);
  }

  @override
  VoidCallback onKey(KeyHandler handler) => () {};
  @override
  void afterBuild(VoidCallback callback) {}

  @override
  Object? noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final ArcaneTheme _theme = workbenchTheme(
  'Bench',
  WorkAccent.purple,
).preferences();

BuildContext _on(
  PageWindow window, [
  Map<Type, InheritedWidget> scopes = const {},
]) => themed(_theme, {
  PageWindowScope: PageWindowScope(
    window: window,
    child: const SizedBox.shrink(),
  ),
  ...scopes,
});

KeyPress _typed(
  String character, {
  bool shift = false,
  bool control = false,
  bool alt = false,
  bool meta = false,
  bool apple = false,
  bool typing = false,
  String? place,
}) => KeyPress(
  BoxKey.other,
  character: character,
  place: place,
  shift: shift,
  control: control,
  alt: alt,
  meta: meta,
  apple: apple,
  typing: typing,
);

bool _asks(String keys, KeyPress press) =>
    WorkShortcut(keys, 'Test').matches(press);

void main() {
  group('a shortcut', () {
    test('takes Cmd on an Apple computer and Ctrl elsewhere', () {
      expect(_asks('Mod+S', _typed('s', control: true)), isTrue);
      expect(_asks('Mod+S', _typed('s', meta: true)), isFalse);
      expect(_asks('Mod+S', _typed('s', meta: true, apple: true)), isTrue);
      expect(_asks('Mod+S', _typed('s', control: true, apple: true)), isFalse);
      expect(_asks('Mod+S', _typed('s')), isFalse);
      expect(
        _asks('Mod+S', _typed('S', control: true, shift: true)),
        isFalse,
        reason: 'Shift makes another shortcut',
      );
      expect(
        _asks('Mod+Shift+S', _typed('S', control: true, shift: true)),
        isTrue,
      );
    });

    test('follows a sign however the keyboard types it', () {
      expect(_asks('?', _typed('?', shift: true)), isTrue);
      expect(_asks('?', _typed('?')), isTrue);
      expect(_asks('Mod+/', _typed('/', control: true, shift: true)), isTrue);
      final KeyPress altGr = _typed('[', control: true, alt: true);
      expect(_asks('[', altGr), isTrue, reason: 'AltGr on a German keyboard');
      expect(_asks('Mod+[', altGr), isFalse);
      expect(_asks('1', _typed('1', shift: true)), isTrue, reason: 'French');
      expect(_asks('Mod++', _typed('+', control: true)), isTrue);
    });

    test('goes by the place of a key where it types another alphabet', () {
      expect(_asks('Mod+K', _typed('л', control: true, place: 'k')), isTrue);
      expect(_asks('Alt+K', _typed('˚', alt: true, place: 'k')), isTrue);
      // On a French keyboard A is where an English one has Q.
      expect(_asks('Mod+Q', _typed('a', control: true, place: 'q')), isFalse);
      expect(_asks('Shift+7', _typed('/', shift: true, place: '7')), isTrue);
    });

    test('knows the keys that type nothing', () {
      expect(_asks('Delete', const KeyPress(BoxKey.delete)), isTrue);
      expect(_asks('Delete', const KeyPress(BoxKey.backspace)), isFalse);
      expect(
        _asks('Delete', const KeyPress(BoxKey.backspace, apple: true)),
        isTrue,
        reason: 'The key of that name on a Mac',
      );
      expect(_asks('F9', const KeyPress(BoxKey.other, place: 'f9')), isTrue);
      expect(_asks('F9', const KeyPress(BoxKey.other, place: 'f8')), isFalse);
      expect(_asks('F2', const KeyPress(BoxKey.f2)), isTrue);
      expect(
        _asks('Mod+Up', const KeyPress(BoxKey.arrowUp, control: true)),
        isTrue,
      );
    });

    test('leaves a field alone while a person types', () {
      expect(_asks('G', _typed('g', typing: true)), isFalse);
      expect(_asks('Mod+Z', _typed('z', control: true, typing: true)), isFalse);
      expect(_asks('Mod+S', _typed('s', control: true, typing: true)), isTrue);
      expect(
        _asks('F9', const KeyPress(BoxKey.other, place: 'f9', typing: true)),
        isTrue,
      );
      expect(
        const WorkShortcut(
          'Mod+Z',
          'Undo',
          restsWhileTyping: false,
        ).matches(_typed('z', control: true, typing: true)),
        isTrue,
      );
    });

    test('has the words of the computer and of the language', () {
      final BuildContext other = _on(_Window());
      final BuildContext apple = _on(_Window(isApple: true));
      const WorkShortcut redo = WorkShortcut('Mod+Shift+Z', 'Redo');
      expect(redo.tip(other), 'Redo (Ctrl+Shift+Z)');
      expect(redo.tip(apple), 'Redo (Shift+Cmd+Z)');
      expect(const WorkShortcut('Alt+pageup', 'Up').words(apple), [
        'Option',
        'Page Up',
      ]);
      final BuildContext german = _on(_Window(), {
        WorkKeyNames: const WorkKeyNames(
          names: {'Ctrl': 'Strg', 'Delete': 'Entf'},
          child: SizedBox.shrink(),
        ),
      });
      expect(const WorkShortcut('Mod+Delete', 'x').words(german), [
        'Strg',
        'Entf',
      ]);
    });

    test('says at once that it does not know a key', () {
      expect(
        () => _asks('Hyper+K', _typed('k')),
        throwsA(isA<AssertionError>()),
      );
      expect(
        () => _asks('Mod+Sve', _typed('k')),
        throwsA(isA<AssertionError>()),
      );
    });
  });

  group('the shortcuts of a page', () {
    test('run the first one that has an effect', () {
      final List<String> ran = [];
      final WorkShortcuts all = WorkShortcuts([
        const WorkShortcut('Delete', 'Delete the row', group: 'List'),
        WorkShortcut('Delete', 'Delete the box', action: () => ran.add('box')),
        WorkShortcut('Mod+D', 'Copy', also: ['F7'], action: () => ran.add('d')),
      ]);
      expect(all.handle(const KeyPress(BoxKey.delete)), isTrue);
      expect(all.handle(const KeyPress(BoxKey.other, place: 'f7')), isTrue);
      expect(ran, ['box', 'd']);
      expect(all.handle(_typed('d')), isFalse);
    });

    test('keep Ctrl+S from the browser while there is nothing to save', () {
      const WorkShortcuts all = WorkShortcuts([
        WorkShortcut('Mod+S', 'Save'),
        WorkShortcut('Space', 'Play'),
      ]);
      expect(all.handle(_typed('s', control: true)), isTrue);
      // The space bar still scrolls the page.
      expect(all.handle(const KeyPress(BoxKey.space)), isFalse);
    });

    test('rest under a dialog', () {
      bool ran = false;
      final WorkShortcuts all = WorkShortcuts([
        WorkShortcut('F9', 'Run', action: () => ran = true),
      ]);
      expect(
        all.handle(const KeyPress(BoxKey.other, place: 'f9', covered: true)),
        isFalse,
      );
      expect(ran, isFalse);
    });

    test('stand under their headings in the order of the table', () {
      const WorkShortcuts all = WorkShortcuts([
        WorkShortcut('A', 'a', group: 'File'),
        WorkShortcut('B', 'b', group: 'Edit'),
        WorkShortcut('C', 'c', group: 'File'),
      ]);
      expect(
        all.groups.map(
          (name, list) => MapEntry(name, [for (final s in list) s.label]),
        ),
        {
          'File': ['a', 'c'],
          'Edit': ['b'],
        },
      );
    });
  });

  group('the tools of a bar', () {
    Set<int> tucked(List<WorkTool> tools, double room, {double each = 28}) =>
        WorkTools.tucked(
          tools,
          widths: List<double>.filled(tools.length, each),
          menu: 28,
          room: room,
        );
    void act() {}
    final List<WorkTool> tools = [
      WorkTool('Undo', onPressed: act, priority: 2),
      WorkTool('Redo', onPressed: act),
      WorkTool('Grid', onPressed: act, startsGroup: true),
      WorkTool('Save', onPressed: act, main: true, startsGroup: true),
    ];

    test('all stay while they fit', () {
      // Four tools, three spaces and two lines with a space each.
      const double all = 4 * 28 + 3 * 4 + 2 * 13;
      expect(tucked(tools, all), isEmpty);
      expect(tucked(tools, all - 1), {2});
    });

    test('leave by priority, the last of equal ones first', () {
      final List<Set<int>> steps = [];
      for (double room = 200; room >= 0; room -= 1) {
        final Set<int> now = tucked(tools, room);
        if (steps.isEmpty || steps.last.length != now.length) steps.add(now);
      }
      expect(steps, [
        <int>{},
        {2},
        {2, 1},
        {2, 1, 0},
        {2, 1, 0, 3},
      ]);
    });

    test('never take more than there is, and never less than they could', () {
      for (double room = 0; room < 200; room += 3) {
        final Set<int> out = tucked(tools, room);
        final Set<int> wider = tucked(tools, room + 3);
        expect(out.containsAll(wider), isTrue, reason: 'at $room');
      }
    });

    test('below zero are always in the menu', () {
      final List<WorkTool> some = [
        WorkTool('Undo', onPressed: act),
        WorkTool('Export', onPressed: act, priority: -1),
      ];
      expect(tucked(some, 999), {1});
      expect(tucked(some, 60), {1});
      expect(tucked(some, 59), {0, 1});
    });
  });

  group('a meter', () {
    StyledBox box(WorkMeter meter) => meter.build(themed(_theme)) as StyledBox;

    test('keeps its share between nothing and all', () {
      BoxRange? range(double share) =>
          box(WorkMeter(share, label: 'Memory')).semantics.range;
      expect(range(.4), const BoxRange(40, text: '40%'));
      expect(range(7), const BoxRange(100, text: '100%'));
      expect(range(-1), const BoxRange(0, text: '0%'));
      expect(range(double.nan), const BoxRange(0, text: '0%'));
    });

    test('is a decoration beside words that say the same', () {
      expect(box(const WorkMeter(.4)).semantics.hidden, isTrue);
      expect(
        box(const WorkMeter.progress(.4, label: 'Upload')).semantics.role,
        BoxRole.progressbar,
      );
    });
  });

  test('a changing count stays out of what is announced', () {
    final StateBinding binding = StateBinding(
      const WorkLoading(
        'Reading',
        share: .35,
        detail: '120 of 340',
        after: Duration.zero,
      ),
      themed(_theme),
      (change) => change(),
    );
    addTearDown(binding.dispose);
    final StyledBox box = binding.build() as StyledBox;
    final WorkMeter bar = box.children.whereType<WorkMeter>().single;
    expect((bar.share, bar.value), (.35, '120 of 340'));
    final [StyledBox status, StyledBox detail] = box.children
        .whereType<StyledBox>()
        .toList();
    expect(status.semantics.role, BoxRole.status);
    expect(detail.semantics.hidden, isTrue);
  });

  test('questions wait for each other', () async {
    final WorkQuestions questions = WorkQuestions();
    final List<String?> seen = [];
    final VoidCallback stop = questions.follow(
      () => seen.add(questions.current?.title),
    );
    final Future<WorkAnswer> first = questions.ask(
      const WorkQuestion('Delete?', main: 'Delete', destructive: true),
    );
    final Future<WorkAnswer> second = questions.ask(
      const WorkQuestion('Leave?', main: 'Leave'),
    );
    expect(questions.current?.title, 'Delete?');
    questions.answer(WorkAnswer.other);
    expect(await first, WorkAnswer.other);
    expect(questions.current?.title, 'Leave?');
    questions.dispose();
    expect(await second, WorkAnswer.cancel);
    expect(seen, ['Delete?', 'Leave?', null]);
    stop();
  });

  test('a question draws Cancel as the other dialogs do', () {
    final WorkQuestions questions = WorkQuestions();
    addTearDown(questions.dispose);
    questions.ask(const WorkQuestion('Leave?', main: 'Leave')).ignore();
    final StateBinding binding = StateBinding(
      WorkQuestionDialog(questions),
      _on(_Window(width: 800)),
      (change) => change(),
    );
    addTearDown(binding.dispose);
    final ArcaneDialog dialog = binding.build() as ArcaneDialog;
    final Button cancel = dialog.actions!.whereType<Button>().first;
    expect((cancel.label, cancel.variant), ('Cancel', ButtonVariant.outline));
  });

  group('a column that is a tab', () {
    WorkFrame frame({bool asTab = true}) => WorkFrame(
      toolbar: const WorkBar(),
      content: const TextRun('Work'),
      dock: WorkPane(
        label: 'Details',
        coversBelow: 1000,
        asTab: asTab,
        child: const TextRun('Settings'),
      ),
    );
    (WorkPane?, String) drawn(_Window window, {bool asTab = true}) {
      final InheritedWidget scope =
          StateBinding(
                frame(asTab: asTab),
                _on(window),
                (change) => change(),
              ).build()
              as InheritedWidget;
      return (
        WorkFrame.dockTabOf(_on(window, {scope.runtimeType: scope})),
        _ids(scope.child).join(' '),
      );
    }

    test('is out of the frame only while the window is narrow', () {
      final (WorkPane? wide, String ids) = drawn(_Window(width: 1001));
      expect(wide, isNull);
      expect(ids, contains(WorkFrame.dockId));
      final (WorkPane? narrow, String left) = drawn(_Window(width: 1000));
      expect(narrow?.label, 'Details');
      expect(left, isNot(contains(WorkFrame.dockId)));
    });

    test('stays in the frame on a server, which knows no width', () {
      final (WorkPane? tab, String ids) = drawn(_Window(width: 0));
      expect(tab, isNull);
      expect(ids, contains(WorkFrame.dockId));
    });

    test('is a drawer without the wish', () {
      final (WorkPane? tab, String ids) = drawn(
        _Window(width: 400),
        asTab: false,
      );
      expect(tab, isNull);
      expect(ids, contains(WorkFrame.dockId));
    });
  });

  group('files', () {
    test('come with their place in a folder and with their bytes', () async {
      final PageFile file = PageFile.memory(
        'pack/biomes/plains.json',
        utf8.encode('{"name":"Ebene ä"}'),
      );
      expect(
        (file.name, file.path),
        ('plains.json', 'pack/biomes/plains.json'),
      );
      expect(await file.readText(), '{"name":"Ebene ä"}');
      expect(PageFile('a.txt', 0, () => const Stream.empty()).path, 'a.txt');
    });

    test('may be larger than what other services take', () async {
      final Uint8List data = Uint8List(20 * 1024 * 1024);
      expect((await PageFile.memory('big', data).read()).length, data.length);
    });

    test('are picked and saved by the host', () async {
      final PlatformServices services = PlatformServices();
      final Files files = Files(services);
      expect(files.picksFolders, isFalse);
      expect((await files.pick()).status, ServiceStatus.unavailable);
      FileChoice? asked;
      SharedFile? kept;
      services
        ..register(Files.choosing, (FileChoice choice) async {
          asked = choice;
          return Result<List<PageFile>>.success([
            PageFile.memory('a.json', Uint8List(1)),
          ]);
        })
        ..register(Files.saving, (SharedFile file) async {
          kept = file;
          return const Result<void>.success(null);
        });
      final Result<List<PageFile>> picked = await files.pick(
        accept: const ['.json'],
        several: true,
      );
      expect(picked.value?.single.name, 'a.json');
      expect(asked?.accept, ['.json']);
      expect(asked?.several, isTrue);
      await files.save('pack.zip', Uint8List(3), type: 'application/zip');
      expect((kept?.name, kept?.mimeType), ('pack.zip', 'application/zip'));
    });
  });
}

Iterable<String> _ids(Widget root) => switch (root) {
  StyledBox(:final String? id, :final List<Widget> children) => [
    ?id,
    ...children.expand(_ids),
  ],
  _ => const [],
};
