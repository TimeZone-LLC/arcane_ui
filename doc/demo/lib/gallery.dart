import 'dart:math' as math;
import 'dart:typed_data';

import 'package:arcane_ui/arcane_ui.dart';

part 'gallery/actions.dart';
part 'gallery/bars.dart';
part 'gallery/choices.dart';
part 'gallery/fields.dart';
part 'gallery/overlays.dart';
part 'gallery/pages.dart';
part 'gallery/plate.dart';
part 'gallery/prose.dart';
part 'gallery/surfaces.dart';

/// One labeled example. Its [id] starts with the id of its section.
class GallerySpecimen {
  final String id, title;
  final Widget child;

  /// Takes the full row instead of sharing it with its neighbors.
  final bool wide;
  const GallerySpecimen(
    this.id,
    this.title, {
    required this.child,
    this.wide = false,
  });
}

class GallerySection {
  final String id, title;
  final List<GallerySpecimen> specimens;
  const GallerySection(this.id, this.title, this.specimens);

  /// This section with one specimen, or null when [target] is not one of them.
  GallerySection? only(String? target) {
    final List<GallerySpecimen> matches = <GallerySpecimen>[
      for (final GallerySpecimen specimen in specimens)
        if (specimen.id == target) specimen,
    ];
    return matches.isEmpty ? null : GallerySection(id, title, matches);
  }
}

List<GallerySection> gallerySections() => <GallerySection>[
  GallerySection('actions', 'Actions', _actions()),
  GallerySection('fields', 'Fields', _fields()),
  GallerySection('choices', 'Choices', _choices()),
  GallerySection('bars', 'Bars and meters', _bars()),
  GallerySection('overlays', 'Overlays', _overlays()),
  GallerySection('surfaces', 'Surfaces', _surfaces()),
  GallerySection('type', 'Type', _prose()),
];

/// Every user-facing component in its real states, one section at a time.
///
/// [section] names the section to open first, such as `fields`, and falls back
/// to the first one. `all` puts every section on one page. A specimen id such as
/// `fields-text` shows that specimen alone.
class ComponentGallery extends StatelessWidget {
  final String? section;

  /// Leaves the heading to the surrounding page and always shows the index.
  final bool embedded;

  /// Receives the id of each section opened from the index.
  final ValueChanged<String>? onOpen;
  const ComponentGallery({
    this.section,
    this.embedded = false,
    this.onOpen,
    super.key,
  });

  Widget _index(List<GallerySection> sections) {
    final String? first = section?.split('-').first;
    return ArcaneTabs(
      label: 'Component groups',
      initialIndex: math.max(
        0,
        sections.indexWhere((GallerySection entry) => entry.id == first),
      ),
      onChanged: (int index) => onOpen?.call(sections[index].id),
      tabs: <ArcaneTabItem>[
        for (final GallerySection entry in sections)
          ArcaneTabItem(
            label: entry.title,
            content: Padding(
              padding: const EdgeInsets.only(top: 24),
              child: _SectionView(entry, titled: false),
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final List<GallerySection> sections = gallerySections();
    final GallerySection? single = embedded
        ? null
        : sections
              .map((GallerySection entry) => entry.only(section))
              .nonNulls
              .firstOrNull;
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints bounds) => Padding(
        padding: EdgeInsets.symmetric(
          horizontal: (bounds.maxWidth * .04).clamp(16, 64),
          vertical: (bounds.maxWidth * .03).clamp(20, 48),
        ),
        child: Collection(
          gap: 56,
          children: <Widget>[
            if (single != null)
              _SectionView(single)
            else ...<Widget>[
              if (!embedded) const Text.pageTitle('Component gallery'),
              if (section == 'all' && !embedded)
                for (final GallerySection entry in sections) _SectionView(entry)
              else
                _index(sections),
            ],
          ],
        ),
      ),
    );
  }
}

class _SectionView extends StatelessWidget {
  final GallerySection section;

  /// False below the index, where the selected tab already names the section.
  final bool titled;
  _SectionView(this.section, {this.titled = true})
    : super(key: ValueKey<String>(section.id));

  List<Widget> _rows() {
    final List<Widget> rows = <Widget>[];
    List<Widget> shared = <Widget>[];
    void flush() {
      if (shared.isEmpty) return;
      rows.add(_Columns(minItemWidth: 340, gap: 40, children: shared));
      shared = <Widget>[];
    }

    for (final GallerySpecimen specimen in section.specimens) {
      if (specimen.wide) {
        flush();
        rows.add(_SpecimenView(specimen, topLevel: !titled));
      } else {
        shared.add(_SpecimenView(specimen, topLevel: !titled));
      }
    }
    flush();
    return rows;
  }

  @override
  Widget build(BuildContext context) => GalleryRegion(
    id: section.id,
    label: section.title,
    child: Collection(
      gap: 40,
      children: <Widget>[
        if (titled) Text.sectionTitle(section.title),
        ..._rows(),
      ],
    ),
  );
}

class _SpecimenView extends StatelessWidget {
  final GallerySpecimen specimen;

  /// Whether no section title stands between this heading and the page's.
  final bool topLevel;
  _SpecimenView(this.specimen, {required this.topLevel})
    : super(key: ValueKey<String>(specimen.id));

  @override
  Widget build(BuildContext context) => ControlGroup(
    id: specimen.id,
    label: specimen.title,
    child: Collection(
      gap: 16,
      children: <Widget>[
        if (topLevel)
          Text.heading(specimen.title)
        else
          Text.heading2(specimen.title),
        specimen.child,
      ],
    ),
  );
}

/// Columns that widen with the text, so that large type does not break its words.
class _Columns extends StatelessWidget {
  final double minItemWidth, gap;
  final List<Widget> children;
  const _Columns({
    required this.minItemWidth,
    required this.gap,
    required this.children,
  });

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (BuildContext context, BoxConstraints bounds) => Carpet(
      minItemWidth: minItemWidth * bounds.textScale,
      gap: gap,
      children: children,
    ),
  );
}

/// Owns the value of one interactive example.
class _Live<T> extends StatefulWidget {
  final T initial;
  final Widget Function(T value, ValueChanged<T> change) example;
  const _Live(this.initial, this.example);

  @override
  State<_Live<T>> createState() => _LiveState<T>();
}

class _LiveState<T> extends State<_Live<T>> {
  late T value = widget.initial;

  @override
  Widget build(BuildContext context) =>
      widget.example(value, (T next) => setState(() => value = next));
}

Widget _stack(List<Widget> children, {double gap = 16}) =>
    Collection(gap: gap, children: children);

Widget _flow(List<Widget> children, {double gap = 12}) => Wrap(
  spacing: gap,
  runSpacing: gap,
  crossAxisAlignment: WrapCrossAlignment.center,
  children: children,
);

Widget _set(String label, Widget child) =>
    Collection(gap: 8, children: <Widget>[Text.label(label), child]);

typedef _Book = ({String title, String author, int year, int chapters});

// Public domain titles with their first publication years.
const List<_Book> _books = <_Book>[
  (title: 'Walden', author: 'Henry David Thoreau', year: 1854, chapters: 18),
  (title: 'Dracula', author: 'Bram Stoker', year: 1897, chapters: 27),
  (
    title: 'Treasure Island',
    author: 'Robert Louis Stevenson',
    year: 1883,
    chapters: 34,
  ),
  (title: 'Emma', author: 'Jane Austen', year: 1815, chapters: 55),
  (
    title: 'Pride and Prejudice',
    author: 'Jane Austen',
    year: 1813,
    chapters: 61,
  ),
];

const Map<String, String> _guides = <String, String>{
  'arcane_ui': 'Core framework',
  'arcane_ui_theme': 'Themes',
  'arcane_ui_jaspr': 'Jaspr for web',
  'arcane_ui_flutter': 'Flutter for native',
  'arcane_ui_platform': 'Platform services',
  'arcane_ui_cli': 'Command line',
  'arcane_ui_test': 'Testing',
};
