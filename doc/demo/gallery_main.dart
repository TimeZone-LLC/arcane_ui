import 'package:arcane_ui/arcane_ui.dart';
import 'package:arcane_ui_docs_demo/appearance.dart';
import 'package:arcane_ui_docs_demo/gallery.dart';
import 'package:web/web.dart' as web;

/// The frame of a guide on this site, or null when the page stands alone.
final web.Element? _frame = web.window.frameElement;

/// The window whose address the reader sees and shares.
final web.Window _reader = _frame == null ? web.window : web.window.parent!;

final String? _section = Uri.parse(_reader.location.href)
    .queryParameters['section'];

void main() => runExample(
  (Appearance _, ValueChanged<String> _) => ComponentGallery(
    section: _section,
    embedded: _frame != null,
    onOpen: _address,
  ),
);

/// Points the address at the open section. In a guide it also names the heading
/// above the frame, so that a copied link scrolls there.
void _address(String section) {
  final Uri address = Uri.parse(_reader.location.href);
  _reader.history.replaceState(
    _reader.history.state,
    '',
    address
        .replace(
          queryParameters: <String, String>{
            ...address.queryParameters,
            'section': section,
          },
          fragment: _frame?.closest('section[id]')?.id,
        )
        .toString(),
  );
}
