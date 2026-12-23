import 'dart:async';
import 'dart:js_interop';

import 'package:arcane_ui/arcane_ui.dart';
import 'package:arcane_ui_docs_demo/themes.dart';
import 'package:arcane_ui_jaspr/arcane_ui_jaspr.dart';
import 'package:jaspr/client.dart' as jaspr;
import 'package:web/web.dart' as web;

/// A key of [siteThemes] and the requested brightness.
typedef Appearance = ({String theme, bool dark});

typedef AppearanceBuilder = Widget Function(
  Appearance appearance,
  ValueChanged<String> selectTheme,
);

final Map<String, String> pageQuery = Uri.parse(web.window.location.href)
    .queryParameters;

/// Mounts an example on `#mount`.
///
/// The address decides the first appearance through `theme` and `mode`. A guide
/// that embeds the page then answers the `ready` message with its own.
void runExample(AppearanceBuilder builder) {
  jaspr.Jaspr.initializeApp();
  jaspr.runApp(ArcaneApp(child: _Example(builder)), attachTo: '#mount');
}

class _Example extends StatefulWidget {
  final AppearanceBuilder builder;
  const _Example(this.builder);

  @override
  State<_Example> createState() => _ExampleState();
}

class _ExampleState extends State<_Example> {
  static final web.Element _page = web.document.documentElement!;
  late Appearance appearance = _initial();
  StreamSubscription<web.MessageEvent>? _messages;

  static Appearance _initial() {
    final String? theme = pageQuery['theme'] ?? _savedTheme();
    final String? mode = pageQuery['mode'] ?? _page.getAttribute('data-mode');
    return (
      theme: siteThemes.containsKey(theme) ? theme! : siteThemes.keys.first,
      dark: mode == 'dark',
    );
  }

  static String? _savedTheme() {
    try {
      return web.window.localStorage.getItem('arcane-docs-theme');
    } catch (_) {
      return null; // Storage can be blocked for the whole site.
    }
  }

  @override
  void initState() {
    _markPage();
    final web.Window? parent = web.window.parent;
    if (parent == null || parent == web.window) return;
    final String origin = web.window.location.origin;
    _messages = web.window.onMessage.listen((web.MessageEvent event) {
      if (event.origin != origin || event.source != parent) return;
      if (event.data.dartify()
          case {
            'action': 'appearance',
            'theme': final String theme,
            'mode': final String mode && ('light' || 'dark'),
          }
          when siteThemes.containsKey(theme)) {
        _show((theme: theme, dark: mode == 'dark'));
      }
    });
    parent.postMessage(
      <String, String>{'action': 'ready'}.jsify(),
      origin.toJS,
    );
  }

  void _show(Appearance next) {
    if (next == appearance) return;
    setState(() => appearance = next);
    _markPage();
  }

  /// The page background and native form controls follow this attribute.
  void _markPage() =>
      _page.setAttribute('data-mode', appearance.dark ? 'dark' : 'light');

  @override
  void dispose() {
    _messages?.cancel();
  }

  @override
  Widget build(BuildContext context) {
    final SystemAppearance system = context.systemAppearance;
    return ArcaneThemeProvider(
      theme: siteThemes[appearance.theme]!,
      brightness: appearance.dark ? Brightness.dark : Brightness.light,
      highContrast: system.highContrast,
      reduceMotion: system.reduceMotion,
      child: widget.builder(
        appearance,
        (String theme) => _show((theme: theme, dark: appearance.dark)),
      ),
    );
  }
}
