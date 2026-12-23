part of '../gallery.dart';

/// Tables, charts, dates and empty states.
List<GallerySpecimen> _data() => <GallerySpecimen>[
  GallerySpecimen(
    'surfaces-chart',
    'Chart',
    child: ArcaneChart(
      title: 'Chapters per book',
      points: <ArcaneChartPoint>[
        for (final _Book book in _books)
          ArcaneChartPoint(label: book.title, value: book.chapters.toDouble()),
      ],
    ),
  ),
  GallerySpecimen(
    'surfaces-table',
    'Tables',
    wide: true,
    child: _Columns(
      minItemWidth: 480,
      gap: 32,
      children: <Widget>[
        // The stack leaves the table its own height beside a taller column.
        _stack(<Widget>[
          StaticTable(
            label: 'Packages',
            striped: true,
            headers: const <String>['Package', 'Purpose'],
            rows: <List<Widget>>[
              for (final MapEntry<String, String> guide in _guides.entries)
                <Widget>[Text.code(guide.key), Text(guide.value)],
            ],
          ),
        ]),
        _stack(<Widget>[
          const ArcaneTableMd(
            '| Command | Result |\n'
            '| --- | --- |\n'
            '| arcane create | New project |\n'
            '| arcane run web | Local preview |',
          ),
          KeyValueTable(
            rows: <KeyValueRow>[
              KeyValueRow.text('Title', 'Walden'),
              KeyValueRow.text('Author', 'Henry David Thoreau'),
              KeyValueRow.text('Published', '1854'),
            ],
          ),
          _stack(const <Widget>[
            ArcaneSpecRow(label: 'Dart', value: '3.13'),
            ArcaneSpecRow(label: 'License', value: 'GPL 3.0', highlight: true),
          ], gap: 0),
        ], gap: 32),
      ],
    ),
  ),
  GallerySpecimen(
    'surfaces-data-table',
    'Data table',
    wide: true,
    child: _stack(<Widget>[
      DataTable<_Book>(
        label: 'Books',
        items: _books,
        selectable: true,
        rowLabel: (_Book book) => book.title,
        columns: <DataColumn<_Book>>[
          DataColumn<_Book>(
            header: 'Title',
            sortable: true,
            compare: (_Book a, _Book b) => a.title.compareTo(b.title),
            builder: (_Book book) => Text(book.title),
          ),
          DataColumn<_Book>(
            header: 'Author',
            builder: (_Book book) => Text(book.author),
          ),
          DataColumn<_Book>(
            header: 'Year',
            align: DataTableTextAlign.right,
            sortable: true,
            compare: (_Book a, _Book b) => a.year.compareTo(b.year),
            builder: (_Book book) => Text('${book.year}'),
          ),
        ],
      ),
      DataTable<_Book>(
        label: 'Loans',
        items: const <_Book>[],
        emptyMessage: 'No books on loan',
        columns: <DataColumn<_Book>>[
          DataColumn<_Book>(
            header: 'Title',
            builder: (_Book book) => Text(book.title),
          ),
          DataColumn<_Book>(
            header: 'Due',
            builder: (_Book book) => Text('${book.year}'),
          ),
        ],
      ),
    ], gap: 32),
  ),
  GallerySpecimen(
    'surfaces-calendar',
    'Calendar',
    wide: true,
    child: _Columns(
      minItemWidth: 300,
      gap: 24,
      children: <Widget>[
        _Live<DateTime>(
          DateTime(2026, 4, 24),
          (DateTime day, ValueChanged<DateTime> change) =>
              ArcaneCalendar(selected: day, onSelect: change),
        ),
        _Live<DateRange?>(
          DateRange(start: DateTime(2026, 5, 6), end: DateTime(2026, 5, 15)),
          (DateRange? days, ValueChanged<DateRange?> change) => ArcaneCalendar(
            mode: CalendarMode.range,
            month: DateTime(2026, 5),
            selectedRange: days,
            showWeekNumbers: true,
            disabledDates: (DateTime day) => day.weekday == DateTime.sunday,
            onRangeSelect: change,
          ),
        ),
      ],
    ),
  ),
  GallerySpecimen(
    'surfaces-empty',
    'Empty states',
    wide: true,
    child: _Columns(
      minItemWidth: 280,
      gap: 24,
      children: <Widget>[
        ArcaneEmptyState(
          title: 'No books yet',
          description: 'Add a title to start the list.',
          icon: ArcaneIcon.bookOpen(),
          action: Button.primary(label: 'Add a book', onPressed: () {}),
        ),
        ArcaneEmptyState.noResults(),
        ArcaneEmptyState.error(),
        ArcaneEmptyState.offline(variant: EmptyStateStyle.card),
        ArcaneEmptyState.noData(
          variant: EmptyStateStyle.compact,
          size: EmptyStateSize.sm,
        ),
        CenterBody(
          iconData: ArcaneIcon.folder,
          message: 'This folder is empty',
          actionText: 'Go up',
          onActionPressed: () {},
        ),
      ],
    ),
  ),
];

/// Larger compositions that arrange other components.
List<GallerySpecimen> _stages() => <GallerySpecimen>[
  GallerySpecimen(
    'surfaces-carousel',
    'Carousels',
    wide: true,
    child: _Columns(
      minItemWidth: 480,
      gap: 32,
      children: <Widget>[
        _set('Free scroll', CardCarousel(children: _covers('Free'))),
        _set(
          'Paged',
          LayoutBuilder(
            builder: (BuildContext context, BoxConstraints bounds) =>
                ArcaneNavigableCarousel(
                  label: 'Paged',
                  visibleItems: bounds.maxWidth < 640
                      ? 1
                      : bounds.maxWidth < 1100
                      ? 2
                      : 3,
                  children: _covers('Paged'),
                ),
          ),
        ),
        ArcaneCarouselSection(
          label: 'Autoplay',
          title: 'Next up',
          carousel: ArcaneHeroCarousel(
            label: 'Next up',
            height: 200,
            autoPlayInterval: 0,
            children: _covers('Hero'),
          ),
        ),
        _set(
          'Continuous',
          ArcaneInfiniteCarousel(
            label: 'Continuous',
            children: _covers('Continuous'),
          ),
        ),
      ],
    ),
  ),
  GallerySpecimen(
    'surfaces-gallery',
    'Image gallery',
    wide: true,
    child: _Live<String>(
      'none',
      (String opened, ValueChanged<String> open) => _stack(<Widget>[
        LayoutBuilder(
          builder: (BuildContext context, BoxConstraints bounds) =>
              ArcaneGallery(
                ariaLabel: 'Landscapes',
                minColumnWidth: 160 * bounds.textScale,
                tiles: <ArcaneGalleryTile>[
                  for (final (String name, double ratio) in <(String, double)>[
                    ('Castle', 248 / 144),
                    ('Lake', 1),
                    ('Forest', 4 / 3),
                    ('Mountain', 3 / 4),
                  ])
                    ArcaneGalleryTile(
                      title: name,
                      meta: '${(ratio * 100).round()} to 100',
                      media: ArcaneGalleryMedia(
                        src: _landscape,
                        alt: name,
                        aspectRatio: ratio,
                      ),
                      onTap: () => open(name),
                    ),
                ],
              ),
        ),
        Text.bodySmall('Opened: $opened'),
      ]),
    ),
  ),
  GallerySpecimen(
    'surfaces-flexi',
    'Expanding cards',
    wide: true,
    child: ArcaneFlexiCards(
      items: <FlexiCardItem>[
        FlexiCardItem(
          icon: ArcaneIcon.globe(),
          shortText: 'Web',
          longText: 'Semantic HTML from the Jaspr adapter.',
        ),
        FlexiCardItem(
          icon: ArcaneIcon.smartphone(),
          shortText: 'Phone',
          longText: 'Native controls from the Flutter adapter.',
        ),
        FlexiCardItem(
          icon: ArcaneIcon.terminal(),
          shortText: 'Command line',
          longText: 'Project creation and builds.',
        ),
      ],
    ),
  ),
  GallerySpecimen(
    'surfaces-resizable',
    'Resizable panels',
    wide: true,
    child: _Columns(
      minItemWidth: 300,
      gap: 24,
      children: <Widget>[
        ArcaneResizable(
          height: 220,
          panels: <ResizablePanelData>[
            ResizablePanelData(
              label: 'Notes',
              defaultSize: 40,
              minSize: 20,
              child: _pane('Notes'),
            ),
            ResizablePanelData(
              label: 'Reader',
              defaultSize: 60,
              minSize: 20,
              child: _pane('Reader'),
            ),
          ],
        ),
        ArcaneResizable.splitView(
          height: 220,
          top: _pane('Chapter'),
          bottom: _pane('Footnotes'),
        ),
      ],
    ),
  ),
  GallerySpecimen(
    'surfaces-page',
    'Page and missing page',
    wide: true,
    child: _Columns(
      minItemWidth: 320,
      gap: 32,
      children: <Widget>[
        ArcanePage(
          standalone: false,
          title: 'Shelf settings',
          description: 'Home shelf',
          actions: <Widget>[
            Button.outline(label: 'Rename shelf', onPressed: () {}),
          ],
          body: const Section(
            titleText: 'Order',
            subtitleText: 'Applies to every list',
            children: <Widget>[Text.body('By title, A to Z')],
          ),
        ),
        ArcaneNotFoundPage(
          standalone: false,
          applicationName: 'Reading list',
          requestedPath: '/shelf/7',
          onNavigate: (Uri _) {},
        ),
      ],
    ),
  ),
  GallerySpecimen(
    'surfaces-scenes',
    'Scenes and frames',
    wide: true,
    child: _stack(<Widget>[
      _Columns(
        minItemWidth: 160,
        gap: 24,
        children: <Widget>[
          for (final AsciiEffect effect in <AsciiEffect>[
            AsciiEffect.nebula,
            AsciiEffect.wave,
          ])
            AsciiField(
              effect: effect,
              height: 180,
              label: 'Scene ${effect.name}',
            ),
          AsciiImage(_moon(), label: 'Crescent moon'),
          const SizedBox(height: 180, child: MinimalismOrbit()),
        ],
      ),
      _Columns(
        minItemWidth: 160,
        gap: 24,
        children: <Widget>[
          for (final AsciiFrameStyle style in <AsciiFrameStyle>[
            AsciiFrameStyle.corners,
            AsciiFrameStyle.single,
            AsciiFrameStyle.heavy,
          ])
            AsciiFrame(style: style, child: Text('Frame ${style.name}')),
          const MinimalismDatum(label: 'Chapters', value: '18'),
        ],
      ),
    ], gap: 24),
  ),
];

AsciiPicture _moon() {
  const int size = 96;
  final Uint8List pixels = Uint8List(size * size * 4);
  bool inside(int x, int y, int centerX, int radius) {
    final int dx = x - centerX;
    final int dy = y - size ~/ 2;
    return dx * dx + dy * dy < radius * radius;
  }

  for (int y = 0; y < size; y++) {
    for (int x = 0; x < size; x++) {
      if (!inside(x, y, 48, 44) || inside(x, y, 68, 38)) continue;
      final int light = 255 - x * 2;
      pixels.setAll((y * size + x) * 4, <int>[light, light, light, 255]);
    }
  }
  return AsciiRaster(size, size, pixels).convert(columns: 32);
}

List<Widget> _covers(String prefix) => <Widget>[
  for (final _Book book in _books)
    Card.outlined(
      key: ValueKey<String>('$prefix ${book.title}'),
      fillWidth: true,
      child: Collection(
        gap: 4,
        children: <Widget>[
          Text.label(book.title),
          Text.bodySmall('${book.author}, ${book.year}'),
        ],
      ),
    ),
];

Widget _pane(String label) =>
    Padding(padding: const EdgeInsets.all(16), child: Text.label(label));
