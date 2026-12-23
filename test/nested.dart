import 'package:arcane_ui/arcane_ui.dart';
import 'package:arcane_ui/picker_face.dart';

/// A place in the tree under [theme] and the inherited widgets in [scopes].
BuildContext themed(
  ArcaneTheme theme, [
  Map<Type, InheritedWidget> scopes = const <Type, InheritedWidget>{},
]) => BuildContext(
  (Type type) => type == Theme
      ? Theme(data: theme, child: const SizedBox.shrink())
      : scopes[type],
  services: PlatformServices(),
  confirm: (_, _) async => false,
  notify: (_) {},
);

/// The first build of [root].
Widget firstBuild(StatefulWidget root, BuildContext context) =>
    StateBinding(root, context, (change) => change()).build();

/// Widgets inside the layout containers of [root], outermost first. Tests
/// find controls with this instead of depending on the frame of one theme.
Iterable<Widget> nested(
  Widget root,
  BuildContext context, {
  BoxConstraints bounds = const BoxConstraints(maxWidth: 480),
}) sync* {
  yield root;
  for (final Widget child in _inner(root, context, bounds)) {
    yield* nested(child, context, bounds: bounds);
  }
}

/// Everything [root] builds, composed widgets included. Inherited widgets
/// reach the parts below them.
Iterable<Widget> built(
  Widget root,
  ArcaneTheme theme, [
  Map<Type, InheritedWidget> scopes = const <Type, InheritedWidget>{},
]) sync* {
  yield root;
  final BuildContext context = themed(theme, scopes);
  final Map<Type, InheritedWidget> below = root is InheritedWidget
      ? <Type, InheritedWidget>{...scopes, root.runtimeType: root}
      : scopes;
  final Iterable<Widget> inner = switch (root) {
    StatelessWidget() => <Widget>[root.build(context)],
    Bar() ||
    ArcaneToolbar() ||
    HeaderTools() => <Widget>[firstBuild(root as StatefulWidget, context)],
    NavigationAction() => <Widget>[root.button],
    _ => _inner(root, context, const BoxConstraints(maxWidth: 480)),
  };
  for (final Widget child in inner) {
    yield* built(child, theme, below);
  }
}

Iterable<Widget> _inner(
  Widget root,
  BuildContext context,
  BoxConstraints bounds,
) => <Widget?>[
  ...switch (root) {
    Collection() => root.children,
    PickerControl() => root.children,
    Wrap() => root.children,
    Carpet() => root.children,
    Row() => root.children,
    Column() => root.children,
    Stack() => root.children,
    Container() => [root.child],
    Align() => [root.child],
    Flexible() => [root.child],
    HeldContent() => [root.child],
    Positioned() => [root.child],
    Card() => [root.content],
    ControlGroup() => [root.child],
    FieldAction() => [root.child, root.action],
    InheritedWidget() => [root.child],
    NavigationRegion() => [root.child],
    CarouselRegion() => [root.child],
    SingleChildScrollView() => [root.child],
    LayoutBuilder() => [root.builder(context, bounds)],
    _ => const [],
  },
].nonNulls;
