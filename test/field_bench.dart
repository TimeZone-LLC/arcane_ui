import 'package:arcane_ui/arcane_ui.dart';
import 'package:arcane_ui/workbench.dart';

import 'nested.dart';

/// A window whose boxes are where a test puts them.
class FieldWindow implements PageWindow {
  final Map<String, BoxArea> _areas = {};
  final List<(String, VoidCallback)> _sizes = [];
  final List<String> focused = [];

  @override
  double width = 1280;
  @override
  bool hovers = true;
  @override
  BoxArea? areaOf(String id) => _areas[id];

  /// Makes a box as wide as this and tells those who asked for it.
  void widen(String id, double width) {
    _areas[id] = BoxArea(0, 0, width, 28);
    for (final (String box, VoidCallback callback) in [..._sizes]) {
      if (box == id) callback();
    }
  }

  @override
  void focus(String id, {bool scrolls = true, bool selects = true}) =>
      focused.add(id);
  @override
  void reveal(String id, {bool smooth = false, bool nearest = false}) {}
  @override
  void afterBuild(VoidCallback callback) => callback();
  @override
  VoidCallback onResize(VoidCallback callback) => () {};
  @override
  VoidCallback onSize(String id, VoidCallback callback) {
    final (String, VoidCallback) one = (id, callback);
    _sizes.add(one);
    return () => _sizes.remove(one);
  }

  @override
  Object? noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final ArcaneTheme benchTheme = workbenchTheme(
  'Bench',
  WorkAccent.purple,
).preferences(dark: true);

/// What [root] shows, outermost first, up to the next stateful widgets.
Iterable<Widget> shown(Widget root, BuildContext context) sync* {
  yield root;
  final List<Widget> inner = switch (root) {
    StyledBox(:final List<Widget> children) => children,
    AreaLayer(:final Widget child) => [child],
    ArcaneTooltip(:final Widget child) => [child],
    InheritedWidget(:final Widget child) => [child],
    StatelessWidget() => [root.build(context)],
    _ => const [],
  };
  for (final Widget one in inner) {
    yield* shown(one, context);
  }
}

/// One stateful widget in an app that builds it again after each change.
class FieldBench {
  final StatefulWidget Function() maker;
  final FieldWindow window = FieldWindow();
  final List<InheritedWidget> scopes;
  late final BuildContext context = themed(benchTheme, _scopes);
  late final Map<Type, InheritedWidget> _scopes = {
    PageWindowScope: PageWindowScope(
      window: window,
      child: const SizedBox.shrink(),
    ),
    for (final InheritedWidget scope in scopes) scope.runtimeType: scope,
  };
  late final StateBinding _binding = StateBinding(
    maker(),
    context,
    (change) => change(),
  );
  bool _built = false;
  FieldBench(this.maker, {this.scopes = const []});

  /// Everything that the widget shows now, after another build of it.
  List<Widget> get all {
    if (_built) _binding.update(maker());
    _built = true;
    return shown(_binding.build(), context).toList();
  }

  T find<T extends Widget>([bool Function(T one)? test]) =>
      all.whereType<T>().firstWhere(test ?? (_) => true);
  Iterable<StyledBox> boxes(BoxRole role) =>
      all.whereType<StyledBox>().where((box) => box.semantics.role == role);
  StyledField get field => find<StyledField>();

  void type(String text) => field.onChanged!(text);
  bool press(
    BoxKey key, {
    bool shift = false,
    bool control = false,
    bool meta = false,
    bool apple = false,
    String? place,
  }) => field.onKey!(
    KeyPress(
      key,
      shift: shift,
      control: control,
      meta: meta,
      apple: apple,
      place: place,
    ),
  );
  void focus(bool on) => field.onFocus!(on);

  void dispose() => _binding.dispose();
}
