import 'package:arcane_ui/arcane_ui.dart';
import 'package:arcane_ui_jaspr/arcane_ui_jaspr.dart';
import 'package:arcane_ui_docs_demo/reading_list.dart';
import 'package:jaspr/client.dart' as jaspr;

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

  @override
  Widget build(BuildContext context) => Theme(
    data: styles[index],
    child: Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 24,
        children: [
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 18,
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
