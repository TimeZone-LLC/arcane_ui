part of '../gallery.dart';

const String _article = '''
## Shared screens

Build screens from `StatelessWidget` or `StatefulWidget`. Import **arcane_ui**
in the shared app and choose an *adapter* in each host. The
[theme guide](#themes) lists the palettes.

1. Add the package
2. Write a screen
3. Run each host

- Keep a stable `ValueKey` on every editable record
- Read `BoxConstraints` for local width decisions

> Arcane UI targets Dart 3.13.

```dart
void main() => runApp(
  const ArcaneApp(child: ReadingList()),
);
```

| Key | Action |
| --- | --- |
| Tab | Next control |
| Esc | Close the menu |
''';

List<GallerySpecimen> _prose() => <GallerySpecimen>[
  GallerySpecimen(
    'type-headings',
    'Headings',
    child: _stack(const <Widget>[
      Text.pageTitle('Component gallery'),
      Text.sectionTitle('Section title'),
      Text.heading('Heading'),
      Text.heading2('Second heading'),
      Text.heading3('Third heading'),
      Text.subheading('Subheading'),
    ], gap: 12),
  ),
  GallerySpecimen(
    'type-text',
    'Text',
    child: _stack(<Widget>[
      const Text.bodyLarge('Large body text for an opening paragraph.'),
      const Text.body('Body text for everything that follows it.'),
      const Text.bodySmall('Small text for supporting details.'),
      const Text.label('Label'),
      const Text.caption('Caption'),
      const Text.code("import 'package:arcane_ui/arcane_ui.dart';"),
      ArcaneItem(
        href: '#type',
        onNavigate: (Uri _) {},
        child: const Text.link('Text link'),
      ),
      const Text.truncated(
        'A single line that ends early when the column is narrower than '
        'the sentence, no matter which adapter draws it on the screen.',
      ),
      const RichText(
        children: <TextSpan>[
          TextSpan('Regular, '),
          TextSpan('bold, ', weight: FontWeight.bold),
          TextSpan('italic, ', fontStyle: FontStyle.italic),
          TextSpan('struck, ', decoration: TextDecoration.lineThrough),
          TextSpan('code', role: TextRole.code),
        ],
      ),
    ], gap: 12),
  ),
  GallerySpecimen(
    'type-colors',
    'Text colors',
    child: _stack(<Widget>[
      for (final (String name, TextColor color) in <(String, TextColor)>[
        ('Primary', TextColor.primary),
        ('Secondary', TextColor.secondary),
        ('Muted', TextColor.muted),
        ('Accent', TextColor.accent),
        ('Success', TextColor.success),
        ('Warning', TextColor.warning),
        ('Error', TextColor.error),
        ('Info', TextColor.info),
      ])
        Text(name, color: color),
    ], gap: 8),
  ),
  GallerySpecimen(
    'type-prose',
    'Prose, links, lists and code',
    wide: true,
    child: Markdown(_article, onNavigate: (Uri _) {}),
  ),
  GallerySpecimen(
    'type-display',
    'Display type',
    wide: true,
    child: _stack(const <Widget>[
      AsciiHeading('Arcane'),
      AsciiText('Typed text', animated: false),
      MinimalismText('Decoded text', motion: MinimalismTextMotion.none),
      AsciiDivider(),
      Image(
        src: _landscape,
        alt: 'A castle above a lake at dusk',
        width: 248,
        height: 144,
      ),
    ]),
  ),
  GallerySpecimen(
    'type-direction',
    'Right to left',
    child: const ArcaneDirection(
      value: ArcaneDirectionValue.rtl,
      children: <Widget>[
        Text.heading3('قائمة القراءة'),
        Text.body('والدن، هنري ديفيد ثورو'),
        ArcaneProgressBar(value: .4, label: 'والدن'),
      ],
    ),
  ),
];
