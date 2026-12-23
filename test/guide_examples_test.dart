import 'package:arcane_ui/arcane_ui.dart';
import 'package:test/test.dart';

import '../doc/demo/lib/gallery.dart';
import '../doc/demo/lib/opening.dart';
import '../doc/demo/lib/themes.dart';
import 'nested.dart';

StateBinding _bind(Widget widget, BuildContext context) {
  final StateBinding binding = StateBinding(
    widget as StatefulWidget,
    context,
    (VoidCallback change) => change(),
  );
  addTearDown(binding.dispose);
  return binding;
}

void main() {
  test('the Themes example opens on the theme of the guide and follows it', () {
    late InheritedWidget guide;
    final BuildContext page = BuildContext(
      (Type type) => type == Theme ? guide : null,
      services: PlatformServices(),
      confirm: (_, _) async => false,
      notify: (_) {},
    );
    void choose(ArcaneTheme theme) => guide =
        _bind(
              ArcaneThemeProvider(theme: theme, child: const Text('')),
              themed(theme),
            ).build()
            as InheritedWidget;
    for (final ArcaneTheme theme in siteThemes.values) {
      choose(theme);
      final StateBinding example = _bind(opening('arcane_ui_theme'), page);
      ArcaneThemeProvider preview() =>
          built(example.build(), theme).whereType<ArcaneThemeProvider>().single;
      example.state.didChangeDependencies();
      expect(preview().theme, same(theme));

      built(preview().child, theme).whereType<Button>().single.onPressed!();
      final ArcaneTheme next = preview().theme;
      expect(next, isNot(same(theme)));
      example.state.didChangeDependencies();
      expect(preview().theme, same(next), reason: 'the reader chose it');

      choose(ArcaneTheme.presets.firstWhere((ArcaneTheme it) => it != theme));
      example.state.didChangeDependencies();
      expect(preview().theme, same(ArcaneThemeProvider.of(page)!.theme));
    }
  });

  test('the command specimen names the command that was chosen', () {
    final BuildContext context = themed(ArcaneTheme.arcane);
    final GallerySpecimen specimen = gallerySections()
        .expand((GallerySection section) => section.specimens)
        .singleWhere((GallerySpecimen it) => it.id == 'overlays-command');
    final Map<Type, StateBinding> states = <Type, StateBinding>{};
    Widget settle(Widget widget) {
      switch (widget) {
        case StatelessWidget():
          return settle(widget.build(context));
        case StatefulWidget():
          final StateBinding state = states.putIfAbsent(
            widget.runtimeType,
            () => _bind(widget, context),
          );
          return settle((state..update(widget)).build());
        default:
          return widget;
      }
    }

    Iterable<Widget> parts() => nested(settle(specimen.child), context);
    ArcaneCommand palette() => parts().whereType<ArcaneCommand>().single;

    parts().whereType<Button>().single.onPressed!();
    expect(palette().isOpen, isTrue);
    final ArcaneDialog dialog =
        _bind(palette(), context).build() as ArcaneDialog;
    final Collection rows = (dialog.child as CommandRegion).child as Collection;
    rows.children.whereType<Button>().first.onPressed!();
    expect(palette().isOpen, isFalse);
    expect(
      parts().whereType<Text>().single.data,
      'Last command: ${palette().groups.first.items.first.label}',
    );
  });
}
