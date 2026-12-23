import 'package:arcane_ui/arcane_ui.dart';
import 'package:arcane_ui_docs_demo/appearance.dart';
import 'package:arcane_ui_docs_demo/opening.dart';
import 'package:arcane_ui_docs_demo/reading_list.dart';
import 'package:arcane_ui_docs_demo/themes.dart';

/// `opening=arcane_ui_cli` in the address shows the example that opens that
/// guide instead.
void main() {
  final String? package = pageQuery['opening'];
  runExample(
    package == null
        ? _preview
        : (Appearance _, ValueChanged<String> _) => opening(package),
  );
}

Widget _preview(Appearance appearance, ValueChanged<String> selectTheme) {
  final List<String> keys = siteThemes.keys.toList();
  final int next = (keys.indexOf(appearance.theme) + 1) % keys.length;
  return Padding(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 20),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      spacing: 24,
      children: <Widget>[
        Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          runSpacing: 12,
          children: <Widget>[
            Button.outline(
              label: 'Next theme',
              onPressed: () => selectTheme(keys[next]),
            ),
            Text(siteThemes[appearance.theme]!.name),
          ],
        ),
        const ReadingList(),
      ],
    ),
  );
}
