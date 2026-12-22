import 'dart:async';
import 'dart:js_interop';

import 'package:arcane_ui/arcane_ui.dart';
import 'package:arcane_ui_jaspr/arcane_ui_jaspr.dart';
import 'package:arcane_ui_docs_demo/reading_list.dart';
import 'package:jaspr/client.dart' as jaspr;
import 'package:web/web.dart' as web;

void main() {
  jaspr.Jaspr.initializeApp();
  jaspr.runApp(const ArcaneApp(child: Preview()), attachTo: '#mount');
}

class Preview extends StatefulWidget {
  const Preview({super.key});

  @override
  State<Preview> createState() => _PreviewState();
}

class _PreviewState extends State<Preview> {
  static const styles = [
    ArcaneTheme.shadcn,
    ArcaneTheme.neuComic,
    ArcaneTheme.win95,
    ArcaneTheme.neon,
    ArcaneTheme.ascii,
    ArcaneTheme.minimalism,
    ArcaneTheme.neubrutalism,
    ArcaneTheme.knowledgeBase,
  ];
  int index = 0;
  bool dark = false;
  StreamSubscription<web.MessageEvent>? _appearance;

  @override
  void initState() {
    final parent = web.window.parent;
    if (parent == null || parent == web.window) return;
    final origin = web.window.location.origin;
    _appearance = web.window.onMessage.listen((event) {
      if (event.origin != origin || event.source != parent) return;
      if (event.data.dartify()
          case {
            'action': 'appearance',
            'theme': String theme,
            'mode': String mode,
          }
          when mode == 'light' || mode == 'dark') {
        final next = styles.indexWhere(
          (style) => style.name.toLowerCase().replaceAll(' ', '') == theme,
        );
        if (next < 0) return;
        setState(() {
          index = next;
          dark = mode == 'dark';
        });
      }
    });
    parent.postMessage({'action': 'ready'}.jsify(), origin.toJS);
  }

  @override
  void dispose() {
    _appearance?.cancel();
  }

  @override
  Widget build(BuildContext context) => Theme(
    data: styles[index].preferences(dark: dark),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        spacing: 24,
        children: [
          Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 12,
            children: [
              Button.outline(
                label: 'Next theme',
                onPressed: () =>
                    setState(() => index = (index + 1) % styles.length),
              ),
              Text(styles[index].name),
            ],
          ),
          const ReadingList(),
        ],
      ),
    ),
  );
}
