import 'package:arcane_ui/arcane_ui.dart';
import 'package:arcane_ui/sidebar_face.dart';
import 'package:test/test.dart';

import 'nested.dart';

void main() {
  test('sidebar state survives parent builds and follows a changed collapse property', () {
    final changes = <bool>[];
    ArcaneSidebar sidebar(bool collapsed) => ArcaneSidebar(
      collapsed: collapsed,
      children: const [],
      onCollapseChanged: changes.add,
    );
    final context = BuildContext(
      (_) => null,
      services: PlatformServices(),
      confirm: (_, _) async => false,
      notify: (_) {},
    );
    final binding = StateBinding(sidebar(false), context, (change) => change());
    addTearDown(binding.dispose);
    NavigationRegion region() => binding.build() as NavigationRegion;
    final toggle = nested(region(), context).whereType<NavigationAction>();
    toggle.single.button.onPressed!();
    binding.update(sidebar(false));
    expect(region().width, 64);
    expect(changes, [true]);
    binding.update(sidebar(true));
    binding.update(sidebar(false));
    expect(region().width, 280);
    expect(changes, [true]);
  });
  test(
    'controlled sidebar waits for the parent and ignores obsolete requests',
    () {
      final events = <Object>[];
      ArcaneSidebar controlled(bool collapsed, {bool toggle = false}) =>
          ArcaneSidebar.controlled(
            children: const [],
            isCollapsed: collapsed,
            onToggleCollapse: toggle ? () => events.add('toggle') : null,
            onCollapseChanged: events.add,
          );
      final context = BuildContext(
        (_) => null,
        services: PlatformServices(),
        confirm: (_, _) async => false,
        notify: (_) {},
      );
      final binding = StateBinding(
        controlled(false, toggle: true),
        context,
        (f) => f(),
      );
      NavigationRegion region() => binding.build() as NavigationRegion;
      NavigationAction action() =>
          nested(region(), context).whereType<NavigationAction>().single;
      final stale = action().button.onPressed!;
      stale();
      expect(events, ['toggle']);
      expect(region().width, 280);
      binding.update(controlled(true));
      stale();
      expect(region().width, 64);
      expect(action().expanded, isFalse);
      final request = action().button.onPressed!;
      request();
      expect(region().width, 64);
      binding.update(const ArcaneSidebar.controlled(children: []));
      expect(action().button.onPressed, isNull);
      binding.update(const ArcaneSidebar(children: []));
      action().button.onPressed!();
      expect(region().width, 64);
      binding.update(controlled(false));
      expect(region().width, 280);
      final disposed = action().button.onPressed!;
      binding.dispose();
      disposed();
      expect(events, ['toggle', false]);
    },
  );
  test('sidebar links honor explicit actions, disabled state and supported locations', () {
    Uri? destination(String target) =>
        ArcaneSidebarItem(label: 'Link', href: target).destination;
    expect(destination('/inbox?unread=true'), Uri.parse('/inbox?unread=true'));
    expect(
      destination('https://example.com'),
      Uri.parse('https://example.com'),
    );
    expect(destination('custom:settings'), isNull);
    expect(destination('//other.example'), isNull);
    expect(
      const ArcaneSidebarItem(
        label: 'Link',
        href: '/inbox',
        disabled: true,
      ).destination,
      isNull,
    );
    expect(
      ArcaneSidebarItem(
        label: 'Link',
        href: '/inbox',
        onTap: () {},
      ).destination,
      isNull,
    );
  });
  test('rows outside a sidebar keep the navigation skin of every preset', () {
    for (final theme in ArcaneTheme.presets) {
      final context = BuildContext(
        (type) => type == Theme
            ? Theme(data: theme, child: const SizedBox.shrink())
            : null,
        services: PlatformServices(),
        confirm: (_, _) async => false,
        notify: (_) {},
      );
      final row = (const Tile(
        titleText: 'Emma',
        subtitleText: 'Jane Austen',
        href: '/emma',
      ).build(context) as ArcaneSidebarItem).build(context).button;
      expect(row, isA<SidebarButton>(), reason: theme.name);
      final button = row as SidebarButton;
      expect(button.label, 'Emma');
      expect(button.detail, 'Jane Austen');
      expect(button.accessibleName, 'Emma, Jane Austen');
      expect(button.fullWidth, isTrue, reason: theme.name);
      expect(button.branch, isNull);
    }
  });
  test('a section keeps its plain heading in high contrast', () {
    for (final ArcaneTheme preset in ArcaneTheme.presets) {
      final BuildContext context = BuildContext(
        (Type type) => type == Theme
            ? Theme(
                data: preset.preferences(highContrast: true),
                child: const SizedBox.shrink(),
              )
            : null,
        services: PlatformServices(),
        confirm: (_, _) async => false,
        notify: (_) {},
      );
      const ArcaneSidebarSection section = ArcaneSidebarSection(
        label: 'Packages',
        children: <Widget>[],
      );
      final Text title = nested(
        section.build(context),
        context,
      ).whereType<Text>().single;
      expect(title.data, 'Packages');
      expect(title.style, isNull, reason: preset.name);
    }
  });
  test('contents close their tree at the last entry', () {
    const toc = ArcaneToc(
      entries: [
        TocEntry(id: 'a', text: 'First', depth: 1),
        TocEntry(id: 'b', text: 'Last', depth: 1),
      ],
    );
    final context = BuildContext(
      (_) => null,
      services: PlatformServices(),
      confirm: (_, _) async => false,
      notify: (_) {},
    );
    final scope =
        (toc.build(context) as NavigationRegion).child as InheritedWidget;
    final List<ArcaneSidebarItem> items = nested(
      scope,
      context,
    ).whereType<ArcaneSidebarItem>().toList();
    BuildContext inside(Widget _) => BuildContext(
      (type) => type == scope.runtimeType ? scope : null,
      services: PlatformServices(),
      confirm: (_, _) async => false,
      notify: (_) {},
    );
    SidebarBranch? branch(ArcaneSidebarItem row) =>
        (row.build(inside(row)).button as SidebarButton).branch;
    expect(items.map(branch), [SidebarBranch.fork, SidebarBranch.end]);
  });
  test(
    'nested table of contents keeps depth, labels and fragment encoding',
    () {
      final data = <String, dynamic>{
        'id': 'start',
        'text': 'Start',
        'depth': 1,
        'children': [
          <String, dynamic>{'id': 'two words', 'text': 'Detail'},
        ],
      };
      final root = TocEntry.fromJson(data);
      final clone = TocEntry.fromJson(root.toJson());
      expect(clone.children.single.depth, 2);
      final Row row =
          ArcaneToc(entries: [clone])
                  .links(<TocEntry>[clone], 0, arrows: true)
                  .last
              as Row;
      expect((row.children.first as SizedBox).width, greaterThan(0));
      final ArcaneSidebarItem item =
          (row.children.last as Expanded).child as ArcaneSidebarItem;
      expect(item.destination.toString(), '#two%20words');
      expect(item.label, 'Detail');
    },
  );
}
