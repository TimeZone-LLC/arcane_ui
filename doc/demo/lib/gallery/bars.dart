part of '../gallery.dart';

const Map<ProgressVariant, String> _progressNames = <ProgressVariant, String>{
  ProgressVariant.primary: 'Primary',
  ProgressVariant.success: 'Success',
  ProgressVariant.warning: 'Warning',
  ProgressVariant.error: 'Error',
  ProgressVariant.info: 'Info',
};

List<GallerySpecimen> _bars() => <GallerySpecimen>[
  GallerySpecimen(
    'bars-progress',
    'Progress bar',
    child: _Live<double>(
      .4,
      (double value, ValueChanged<double> change) => _stack(<Widget>[
        ArcaneProgressBar(value: value, label: 'Walden', showValue: true),
        for (final (String name, ComponentSize size)
            in <(String, ComponentSize)>[
              ('Small', ComponentSize.sm),
              ('Large', ComponentSize.lg),
            ])
          _set(name, ArcaneProgressBar(value: value, label: name, size: size)),
        FancyProgressBar(value: value, label: 'Labeled'),
        _set('Plain', ProgressBar(value: value, label: 'Plain')),
        _flow(<Widget>[
          Button.secondary(
            label: 'Read a chapter',
            disabled: value >= 1,
            onPressed: () => change((value + .1).clamp(0, 1)),
          ),
          Button.ghost(label: 'Start over', onPressed: () => change(0)),
        ]),
      ]),
    ),
  ),
  GallerySpecimen(
    'bars-status',
    'Progress status',
    child: _stack(<Widget>[
      for (final (int index, MapEntry<ProgressVariant, String> entry)
          in _progressNames.entries.indexed)
        _set(
          entry.value,
          ArcaneProgressBar(
            value: .9 - index * .15,
            label: entry.value,
            variant: entry.key,
            showValue: true,
          ),
        ),
      _set(
        'Indeterminate',
        const ArcaneProgressBar(
          value: 0,
          label: 'Building',
          indeterminate: true,
        ),
      ),
    ]),
  ),
  GallerySpecimen(
    'bars-meters',
    'Circular and meters',
    child: _stack(<Widget>[
      _flow(const <Widget>[
        ArcaneCircularProgress(value: .25, size: 56),
        ArcaneCircularProgress(value: .5, size: 80, label: 'Read'),
        ArcaneCircularProgress(value: 1, size: 104, strokeWidth: 10),
      ], gap: 20),
      const AsciiRadialMeter(.62, label: 'Chapter'),
      AsciiSignal(
        label: 'Signal',
        sample: (double seconds) => .5 + .4 * math.sin(seconds),
        history: <double>[
          for (int i = 0; i < 36; i++) .5 + .4 * math.sin(i / 4),
        ],
      ),
    ], gap: 24),
  ),
  GallerySpecimen(
    'bars-loading',
    'Loading',
    child: _stack(<Widget>[
      _flow(const <Widget>[
        ArcaneLoadingSpinner(),
        ArcaneLoadingSpinner(size: 32, label: 'Loading shelf'),
        ArcaneSpinner(size: 48, label: 'Loading covers'),
      ], gap: 20),
      const Row(
        spacing: 12,
        children: <Widget>[
          ArcaneSkeleton.circle(height: 48),
          Expanded(
            child: Collection(
              gap: 8,
              children: <Widget>[
                ArcaneSkeleton.line(widthFactor: .9),
                ArcaneSkeleton.line(widthFactor: .6),
              ],
            ),
          ),
        ],
      ),
      const ArcaneSkeletonText(),
      const ArcaneSkeletonCard(),
    ], gap: 24),
  ),
  GallerySpecimen(
    'bars-scroll',
    'Scroll areas',
    wide: true,
    child: _Columns(
      minItemWidth: 260,
      gap: 24,
      children: <Widget>[
        for (final (String name, ScrollbarStyle style)
            in <(String, ScrollbarStyle)>[
              ('Default scrollbar', ScrollbarStyle.default_),
              ('Thin scrollbar', ScrollbarStyle.thin),
              ('Minimal scrollbar', ScrollbarStyle.minimal),
            ])
          _set(
            name,
            ArcaneScrollArea.vertical(
              label: name,
              height: 180,
              scrollbar: ScrollbarVisibility.always,
              scrollbarStyle: style,
              padding: const EdgeInsets.only(right: 16),
              child: _chapters(24),
            ),
          ),
        _set(
          'Scrollbar on hover',
          ArcaneScrollArea.vertical(
            label: 'Scrollbar on hover',
            height: 180,
            padding: const EdgeInsets.only(right: 16),
            child: _chapters(24),
          ),
        ),
        _set(
          'Horizontal',
          ArcaneScrollArea(
            label: 'Horizontal',
            direction: ScrollDirection.horizontal,
            scrollbar: ScrollbarVisibility.always,
            padding: const EdgeInsets.only(bottom: 16),
            child: Row(
              spacing: 8,
              children: <Widget>[
                for (int i = 1; i <= 24; i++)
                  ArcaneStatusBadge.outline('Chapter $i'),
              ],
            ),
          ),
        ),
        _set(
          'Virtual list',
          ArcaneVirtualScroll<int>(
            items: <int>[for (int i = 1; i <= 500; i++) i],
            itemHeight: 36,
            height: 180,
            itemBuilder: (BuildContext _, int page, int _) =>
                Text('Page $page'),
          ),
        ),
        _set(
          'Lazy list',
          ListView.builder(
            itemCount: 500,
            itemExtent: 36,
            height: 180,
            itemBuilder: (BuildContext _, int index) =>
                Text('Page ${index + 1}'),
          ),
        ),
      ],
    ),
  ),
  GallerySpecimen(
    'bars-top',
    'App bar and menus',
    wide: true,
    child: _Live<String>(
      'Library',
      (String place, ValueChanged<String> go) => _stack(<Widget>[
        Bar(
          titleText: 'Reading list',
          subtitleText: place,
          leading: <Widget>[ArcaneIcon.bookOpen()],
          trailing: <Widget>[
            IconButton.ghost(
              icon: ArcaneIcon.search(),
              tooltip: 'Search',
              onPressed: () => go('Search'),
            ),
            IconButton.ghost(
              icon: ArcaneIcon.settings(),
              tooltip: 'Settings',
              onPressed: () => go('Settings'),
            ),
          ],
        ),
        ArcaneMenubar(
          menus: <ArcaneMenubarMenu>[
            ArcaneMenubarMenu(
              label: 'File',
              items: <ArcaneMenuItem>[
                MenuItemAction(
                  label: 'New list',
                  shortcut: 'Ctrl+N',
                  icon: ArcaneIcon.plus(),
                  onSelect: () => go('New list'),
                ),
                MenuItemAction(
                  label: 'Save',
                  shortcut: 'Ctrl+S',
                  icon: ArcaneIcon.save(),
                  onSelect: () => go('Saved'),
                ),
                const MenuItemSeparator(),
                const MenuItemAction(label: 'Print', disabled: true),
              ],
            ),
            ArcaneMenubarMenu(
              label: 'Edit',
              items: <ArcaneMenuItem>[
                MenuItemAction(label: 'Undo', onSelect: () => go('Undo')),
                MenuItemAction(label: 'Redo', onSelect: () => go('Redo')),
              ],
            ),
            ArcaneMenubarMenu(
              label: 'View',
              items: <ArcaneMenuItem>[
                MenuItemCheckbox(
                  label: 'Library',
                  checked: place == 'Library',
                  onChanged: (bool on) => go(on ? 'Library' : 'Shelf'),
                ),
              ],
            ),
          ],
        ),
        _flow(<Widget>[
          ArcaneMegaMenu(
            label: 'Packages',
            sections: <ArcaneMegaMenuSection>[
              ArcaneMegaMenuSection(
                title: 'Render',
                items: <ArcaneMenuItem>[
                  for (final String name in <String>[
                    'arcane_ui_jaspr',
                    'arcane_ui_flutter',
                  ])
                    MenuItemAction(
                      label: name,
                      description: _guides[name],
                      onSelect: () => go(name),
                    ),
                ],
              ),
              ArcaneMegaMenuSection(
                title: 'Tools',
                items: <ArcaneMenuItem>[
                  for (final String name in <String>[
                    'arcane_ui_cli',
                    'arcane_ui_test',
                  ])
                    MenuItemAction(
                      label: name,
                      description: _guides[name],
                      onSelect: () => go(name),
                    ),
                ],
              ),
            ],
          ),
          ArcaneNavDropdown(
            label: 'Guides',
            width: 280,
            onNavigate: (Uri uri) => go(uri.fragment),
            content: Collection(
              gap: 4,
              children: <Widget>[
                const ArcaneDropdownSectionHeader(title: 'Start'),
                ArcaneDropdownItem(
                  label: 'Themes',
                  description: 'Palettes and controls',
                  href: '#themes',
                  icon: ArcaneIcon.palette(),
                ),
                const ArcaneDropdownDivider(),
                ArcaneDropdownItem(
                  label: 'Testing',
                  href: '#testing',
                  icon: ArcaneIcon.check(),
                  variant: ArcaneDropdownItemStyle.compact,
                ),
              ],
            ),
          ),
        ]),
        ArcaneToolbar(
          children: <Widget>[
            IconButton.outline(
              icon: ArcaneIcon.undo(),
              tooltip: 'Undo edit',
              onPressed: () => go('Undo'),
            ),
            IconButton.outline(
              icon: ArcaneIcon.redo(),
              tooltip: 'Redo edit',
              onPressed: () => go('Redo'),
            ),
            Button.outline(label: 'Share', onPressed: () => go('Share')),
          ],
        ),
      ], gap: 24),
    ),
  ),
  GallerySpecimen('bars-tabs', 'Tabs', child: const _TabSpecimen()),
  GallerySpecimen(
    'bars-paths',
    'Breadcrumbs',
    child: _Live<String>(
      'Buttons',
      (String page, ValueChanged<String> open) => _stack(<Widget>[
        for (final (BreadcrumbSeparator separator, BreadcrumbSize size)
            in <(BreadcrumbSeparator, BreadcrumbSize)>[
              (BreadcrumbSeparator.chevron, BreadcrumbSize.md),
              (BreadcrumbSeparator.slash, BreadcrumbSize.sm),
              (BreadcrumbSeparator.arrow, BreadcrumbSize.md),
              (BreadcrumbSeparator.dot, BreadcrumbSize.lg),
            ])
          ArcaneBreadcrumbs(
            label: 'Breadcrumb, ${separator.name}',
            separator: separator,
            size: size,
            items: <BreadcrumbItem>[
              const BreadcrumbItem(label: 'Guide', href: '#guide'),
              const BreadcrumbItem(label: 'Components', href: '#components'),
              BreadcrumbItem(label: page),
            ],
            onNavigate: (Uri uri) =>
                open(uri.fragment == 'guide' ? 'Overview' : 'All'),
          ),
      ]),
    ),
  ),
  GallerySpecimen(
    'bars-pagination',
    'Pagination',
    wide: true,
    child: _Live<int>(
      4,
      (int page, ValueChanged<int> turn) => _stack(<Widget>[
        for (final (String name, PaginationStyle style)
            in <(String, PaginationStyle)>[
              ('Outline', PaginationStyle.outline),
              ('Filled', PaginationStyle.filled),
              ('Ghost', PaginationStyle.ghost),
            ])
          _set(
            name,
            ArcanePagination(
              currentPage: page,
              totalPages: 12,
              variant: style,
              onPageChange: turn,
            ),
          ),
        _set(
          'Simple',
          ArcanePagination.simple(
            currentPage: page,
            totalPages: 12,
            onPageChange: turn,
          ),
        ),
      ]),
    ),
  ),
  GallerySpecimen(
    'bars-sidebar',
    'Sidebar',
    wide: true,
    child: const _SidebarSpecimen(),
  ),
  GallerySpecimen('bars-rail', 'Scroll rail', child: const _RailSpecimen()),
  GallerySpecimen(
    'bars-contents',
    'Table of contents',
    child: _Live<String>(
      'themes',
      (String active, ValueChanged<String> change) => ArcaneToc(
        activeId: active,
        onNavigate: change,
        entries: const <TocEntry>[
          TocEntry(id: 'install', text: 'Install', depth: 0),
          TocEntry(
            id: 'themes',
            text: 'Themes',
            depth: 0,
            children: <TocEntry>[
              TocEntry(id: 'palettes', text: 'Palettes', depth: 1),
              TocEntry(id: 'fonts', text: 'Fonts', depth: 1),
            ],
          ),
          TocEntry(id: 'layout', text: 'Layout', depth: 0),
        ],
      ),
    ),
  ),
  GallerySpecimen(
    'bars-announcement',
    'Announcements',
    wide: true,
    child: _Live<int>(
      0,
      (int opened, ValueChanged<int> open) => _stack(<Widget>[
        ArcaneTopAnnouncementBar(
          message: 'Arcane UI targets Dart 3.13',
          ctaText: 'Requirements',
          onCtaClick: () => open(opened + 1),
        ),
        ArcaneInlineHeroBanner(
          message: 'Ten themes share one set of widgets',
          ctaText: 'See themes',
          icon: ArcaneIcon.palette(),
          onCtaClick: () => open(opened + 1),
        ),
        Text.bodySmall('Links opened: $opened'),
      ]),
    ),
  ),
  GallerySpecimen(
    'bars-counters',
    'Counters',
    wide: true,
    child: _stack(<Widget>[
      ArcaneSlotCounterRow(
        counters: <ArcaneSlotCounter>[
          for (final (int value, String label) in <(int, String)>[
            (ArcaneTheme.presets.length, 'Themes'),
            (_guides.length, 'Packages'),
          ])
            ArcaneSlotCounter(
              fixedValue: value,
              label: label,
              autoStart: false,
              minDigits: 2,
            ),
        ],
      ),
      ArcaneSlotCounterCard(
        showBorder: true,
        showBackground: true,
        counter: ArcaneSlotCounter(
          fixedValue: _books.length,
          label: 'Books',
          autoStart: false,
          minDigits: 2,
        ),
      ),
    ]),
  ),
];

Widget _chapters(int count) => Collection(
  gap: 10,
  children: <Widget>[for (int i = 1; i <= count; i++) Text('Chapter $i')],
);

class _TabSpecimen extends StatelessWidget {
  const _TabSpecimen();

  @override
  Widget build(BuildContext context) => _stack(<Widget>[
    ArcaneTabs(
      label: 'Book details',
      tabs: <ArcaneTabItem>[
        ArcaneTabItem(
          label: 'Chapters',
          badge: '18',
          icon: ArcaneIcon.book(),
          content: const Text.body('Economy opens the book.'),
        ),
        ArcaneTabItem(
          label: 'Notes',
          icon: ArcaneIcon.pencil(),
          content: const Text.body('No notes for this book.'),
        ),
        const ArcaneTabItem(
          label: 'Reviews',
          disabled: true,
          content: SizedBox.shrink(),
        ),
      ],
    ),
    _Live<int>(
      0,
      (int index, ValueChanged<int> change) => ArcaneTabBar(
        label: 'Shelves',
        fill: true,
        selectedIndex: index,
        onChanged: change,
        tabs: const <ArcaneTabBarItem>[
          ArcaneTabBarItem(label: 'Open'),
          ArcaneTabBarItem(label: 'Finished'),
        ],
      ),
    ),
  ], gap: 24);
}

class _SidebarSpecimen extends StatelessWidget {
  const _SidebarSpecimen();

  static Widget _contents(String page, ValueChanged<String> open) =>
      ArcaneSidebar(
        label: 'Guide pages',
        width: 260,
        header: Logo(title: 'arcane_ui', icon: ArcaneIcon.layers()),
        footer: const ArcaneSidebarExpanded(
          children: <Widget>[Text.caption('Beta')],
        ),
        children: <Widget>[
          ArcaneSidebarGroup(
            label: 'Guide',
            children: <Widget>[
              for (final (String name, ArcaneGlyph icon)
                  in <(String, ArcaneGlyph)>[
                    ('Overview', ArcaneIcon.house()),
                    ('Themes', ArcaneIcon.palette()),
                    ('Icons', ArcaneIcon.image()),
                  ])
                ArcaneSidebarItem(
                  label: name,
                  icon: icon,
                  selected: page == name,
                  onTap: () => open(name),
                ),
              ArcaneSidebarItem(
                label: 'Print view',
                icon: ArcaneIcon.fileText(),
                disabled: true,
              ),
            ],
          ),
          const ArcaneSidebarSeparator(),
          ArcaneSidebarSubMenu(
            label: 'Components',
            icon: ArcaneIcon.layoutGrid(),
            defaultOpen: true,
            children: <Widget>[
              for (final String name in <String>['Actions', 'Fields'])
                ArcaneSidebarItem(
                  label: name,
                  selected: page == name,
                  onTap: () => open(name),
                ),
            ],
          ),
          ArcaneSidebarSection(
            label: 'Packages',
            children: <Widget>[
              ArcaneSidebarItem(
                label: 'Command line',
                icon: ArcaneIcon.terminal(),
                selected: page == 'Command line',
                onTap: () => open('Command line'),
              ),
            ],
          ),
        ],
      );

  @override
  Widget build(BuildContext context) => _Live<String>(
    'Themes',
    (String page, ValueChanged<String> open) => LayoutBuilder(
      builder: (BuildContext context, BoxConstraints bounds) {
        final Widget sidebar = _contents(page, open);
        final Widget article = Collection(
          gap: 8,
          children: <Widget>[
            Text.heading3(page),
            const Text.body('Last edited in April'),
          ],
        );
        return bounds.maxWidth < 640
            ? _stack(<Widget>[sidebar, article])
            : Row(
                spacing: 32,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  sidebar,
                  Expanded(child: article),
                ],
              );
      },
    ),
  );
}

class _RailSpecimen extends StatelessWidget {
  const _RailSpecimen();

  @override
  Widget build(BuildContext context) => _Live<int>(
    1,
    (int chapter, ValueChanged<int> open) => ArcaneScrollRailLayout(
      railWidth: 150,
      rail: ArcaneScrollRail(
        label: 'Chapters',
        width: 150,
        height: 280,
        padding: const EdgeInsets.all(8),
        children: <Widget>[
          for (int i = 1; i <= 18; i++)
            Tile(
              titleText: 'Chapter $i',
              selected: chapter == i,
              onPressed: () => open(i),
            ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Text.body('Chapter $chapter of Walden'),
      ),
    ),
  );
}
