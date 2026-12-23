part of '../gallery.dart';

List<GallerySpecimen> _surfaces() => <GallerySpecimen>[
  GallerySpecimen(
    'surfaces-cards',
    'Cards',
    wide: true,
    child: _Live<String>(
      'Walden',
      (String open, ValueChanged<String> change) => _stack(<Widget>[
        _Columns(
          minItemWidth: 160,
          gap: 24,
          children: <Widget>[
            Card.elevated(fillWidth: true, child: _cardBody('Elevated')),
            Card.flat(fillWidth: true, child: _cardBody('Flat')),
            Card.outlined(fillWidth: true, child: _cardBody('Outlined')),
            Card.ghost(fillWidth: true, child: _cardBody('Ghost')),
            Card.interactive(
              fillWidth: true,
              ariaLabel: 'Open Dracula',
              onTap: () => change('Dracula'),
              child: _cardBody('Interactive', 'Open: $open'),
            ),
            const ArcaneBox.card(child: Text.body('Box with card padding')),
          ],
        ),
        _Columns(
          minItemWidth: 260,
          gap: 24,
          children: <Widget>[
            ArcaneStructuredCard(
              header: const Text.label('Loan'),
              body: const Text.body('Dracula, due 24 April'),
              footer: Button.outline(
                label: 'Renew',
                onPressed: () => change('Renewed'),
              ),
            ),
            ArcaneImageCard(
              imageUrl: _landscape,
              alt: 'A castle above a lake at dusk',
              title: 'arcane_ui',
              subtitle: 'Core framework',
              height: 180,
            ),
            const CardSection(
              titleText: 'Due this week',
              subtitleText: 'Home shelf',
              children: <Widget>[
                Tile(titleText: 'Dracula', subtitleText: 'Bram Stoker'),
                Tile(titleText: 'Emma', subtitleText: 'Jane Austen'),
              ],
            ),
          ],
        ),
      ], gap: 24),
    ),
  ),
  GallerySpecimen(
    'surfaces-features',
    'Feature and action cards',
    wide: true,
    child: _Live<String>(
      'none',
      (String opened, ValueChanged<String> open) => _stack(<Widget>[
        _Columns(
          minItemWidth: 220,
          gap: 24,
          children: <Widget>[
            FeatureCard(
              title: 'Shared screens',
              description: 'One widget tree for Jaspr and Flutter.',
              icon: ArcaneIcon.layers(),
              onTap: () => open('Shared screens'),
            ),
            FeatureCard(
              title: 'Themes',
              description: 'Light and dark palettes from one definition.',
              icon: ArcaneIcon.palette(),
              horizontal: true,
              onTap: () => open('Themes'),
            ),
            FeatureCard.accented(
              title: 'Keyboard',
              description: 'Menus and dialogs move focus for you.',
              icon: ArcaneIcon.keyboard(),
              accentColor: const Color(0xff2f7d5b),
              ctaText: 'Read more',
              onTap: () => open('Keyboard'),
            ),
            IconCard(
              title: 'Command line',
              subtitle: 'arcane create my_app',
              icon: ArcaneIcon.terminal(),
              onTap: () => open('Command line'),
            ),
            CtaCard(
              title: 'Start a project',
              description: 'Create an app with web and native hosts.',
              icon: ArcaneIcon.plus(),
              ctaText: 'Create app',
              height: 260,
              onTap: () => open('Start a project'),
            ),
          ],
        ),
        Text.bodySmall('Opened: $opened'),
      ]),
    ),
  ),
  GallerySpecimen(
    'surfaces-stats',
    'Stat cards',
    wide: true,
    child: _stack(<Widget>[
      StatCardRow(
        columns: 3,
        cards: <StatCard>[
          StatCard(
            label: 'Themes',
            value: '${ArcaneTheme.presets.length}',
            icon: ArcaneIcon.palette(),
            description: 'Each with light and dark',
          ),
          StatCard(
            label: 'Books',
            value: '${_books.length}',
            icon: ArcaneIcon.book(),
            trend: '2 added',
          ),
          StatCard(
            label: 'Longest book',
            value: '61',
            unit: 'chapters',
            trend: '27 left',
            trendPositive: false,
          ),
        ],
      ),
    ]),
  ),
  GallerySpecimen(
    'surfaces-pricing',
    'Pricing cards',
    wide: true,
    child: _Live<String>(
      'none',
      (String chosen, ValueChanged<String> choose) => _stack(<Widget>[
        _Columns(
          minItemWidth: 280,
          gap: 24,
          children: <Widget>[
            PricingCard(
              title: 'arcane_ui',
              subtitle: 'GPL 3.0 license',
              price: r'$0',
              period: '',
              icon: ArcaneIcon.package(),
              features: const <String>['Web adapter', 'Flutter adapter'],
              excludedFeatures: const <String>['Hosted builds'],
              buttonText: 'Install',
              onButtonClick: () => choose('arcane_ui'),
            ),
            PricingCard.compact(
              title: 'arcane_ui_cli',
              price: r'$0',
              period: '',
              buttonText: 'Install the CLI',
              onButtonClick: () => choose('arcane_ui_cli'),
            ),
          ],
        ),
        Text.bodySmall('Chosen: $chosen'),
      ]),
    ),
  ),
  GallerySpecimen('surfaces-alerts', 'Alerts', child: const _AlertSpecimen()),
  GallerySpecimen(
    'surfaces-disclosure',
    'Disclosure',
    child: _stack(<Widget>[
      const ArcaneDisclosure(
        open: true,
        summary: Text('Default'),
        child: Text.body('Chapter notes'),
      ),
      const ArcaneDisclosure.minimal(
        summary: Text('Minimal'),
        child: Text.body('Chapter notes'),
      ),
      const ArcaneDisclosure.bordered(
        summary: Text('Bordered'),
        child: Text.body('Chapter notes'),
      ),
      const ArcaneDisclosure.filled(
        summary: Text('Filled'),
        child: Text.body('Chapter notes'),
      ),
      const ArcaneDisclosureGroup(
        initialOpenIndex: 0,
        variant: DisclosureVariant.bordered,
        items: <ArcaneDisclosureItem>[
          ArcaneDisclosureItem(
            summary: Text('First in a group'),
            content: Text.body('Part one'),
          ),
          ArcaneDisclosureItem(
            summary: Text('Second in a group'),
            content: Text.body('Part two'),
          ),
        ],
      ),
      const Expander(header: Text('Expander'), child: Text.body('Index')),
    ]),
  ),
  GallerySpecimen(
    'surfaces-items',
    'List items',
    child: _Live<String>(
      'Emma',
      (String selected, ValueChanged<String> select) => _stack(<Widget>[
        _stack(<Widget>[
          for (final _Book book in _books)
            Tile(
              leading: ArcaneIcon.book(),
              titleText: book.title,
              subtitleText: book.author,
              selected: selected == book.title,
              disabled: book.title == 'Treasure Island',
              onPressed: () => select(book.title),
            ),
        ], gap: 4),
        ArcaneItem(
          href: '#shelf',
          onNavigate: (Uri uri) => select(uri.fragment),
          child: const Text('Open the shelf'),
        ),
        ArcaneCheckList(
          items: const <String>['Light and dark', 'Keyboard focus'],
        ),
        const ArcaneFeatureRow(feature: 'Reduced motion'),
        const ArcaneFeatureRow(feature: 'Hosted builds', included: false),
      ], gap: 24),
    ),
  ),
  GallerySpecimen(
    'surfaces-quote',
    'Quote card',
    child: const TestimonialCard(
      quote:
          'I declare after all there is no enjoyment like reading! How much '
          'sooner one tires of any thing than of a book!',
      authorName: 'Jane Austen',
      authorTitle: 'Pride and Prejudice, 1813',
    ),
  ),
  GallerySpecimen(
    'surfaces-badges',
    'Badges',
    child: _stack(<Widget>[
      _flow(const <Widget>[
        ArcaneStatusBadge.success('Finished'),
        ArcaneStatusBadge.warning('Due soon'),
        ArcaneStatusBadge.error('Overdue'),
        ArcaneStatusBadge.info('Reserved'),
        ArcaneStatusBadge.offline('Archived'),
      ], gap: 8),
      _flow(const <Widget>[
        ArcaneStatusBadge.successSolid('Finished'),
        ArcaneStatusBadge.warningSolid('Due soon'),
        ArcaneStatusBadge.errorSolid('Overdue'),
        ArcaneStatusBadge.infoSolid('Reserved'),
      ], gap: 8),
      _flow(const <Widget>[
        ArcaneStatusBadge.primary('Primary'),
        ArcaneStatusBadge.secondary('Secondary'),
        ArcaneStatusBadge.outline('Outline'),
        ArcaneStatusBadge.custom(
          label: 'Custom',
          accentColor: Color(0xff8a4f9e),
        ),
        Badge(label: 'Plain'),
      ], gap: 8),
      _flow(<Widget>[
        const ArcaneStatusBadge.success('Small', size: ComponentSize.sm),
        const ArcaneStatusBadge.success('Medium'),
        const ArcaneStatusBadge.success('Large', size: ComponentSize.lg),
        ArcaneStatusBadge.info(
          'With icon',
          icon: ArcaneIcon.clock(),
          showDot: false,
        ),
      ], gap: 8),
    ]),
  ),
  GallerySpecimen(
    'surfaces-avatars',
    'Avatars',
    child: _stack(<Widget>[
      _flow(const <Widget>[
        ArcaneAvatar(initials: 'XS', label: 'Extra small', size: AvatarSize.xs),
        ArcaneAvatar(initials: 'SM', label: 'Small', size: AvatarSize.sm),
        ArcaneAvatar(initials: 'MD', label: 'Medium'),
        ArcaneAvatar(initials: 'LG', label: 'Large', size: AvatarSize.lg),
        ArcaneAvatar(initials: 'XL', label: 'Extra large', size: AvatarSize.xl),
      ]),
      _flow(const <Widget>[
        ArcaneAvatar.circle(
          initials: 'JA',
          label: 'Jane Austen',
          size: AvatarSize.lg,
          badge: ArcaneAvatarBadge.online(),
        ),
        ArcaneAvatar.rounded(
          imageUrl: _landscape,
          label: 'arcane_ui',
          size: AvatarSize.lg,
          badge: ArcaneAvatarBadge.count(3),
        ),
        ArcaneAvatar.square(
          initials: 'BS',
          label: 'Bram Stoker',
          size: AvatarSize.lg,
          badge: ArcaneAvatarBadge.busy(),
        ),
        ArcaneAvatar(
          initials: 'HT',
          label: 'Henry David Thoreau',
          size: AvatarSize.lg,
          badge: ArcaneAvatarBadge.away(),
        ),
      ], gap: 20),
      const ArcaneAvatarGroup(
        maxVisible: 3,
        avatars: <ArcaneAvatar>[
          ArcaneAvatar(initials: 'JA', label: 'Jane Austen'),
          ArcaneAvatar(initials: 'BS', label: 'Bram Stoker'),
          ArcaneAvatar(initials: 'HT', label: 'Henry David Thoreau'),
          ArcaneAvatar(initials: 'RS', label: 'Robert Louis Stevenson'),
        ],
      ),
    ]),
  ),
  GallerySpecimen(
    'surfaces-accordion',
    'Accordion',
    child: _stack(<Widget>[
      ArcaneAccordion(
        items: <ArcaneAccordionItem>[
          for (final (int index, _Book book) in _books.take(3).indexed)
            ArcaneAccordionItem(
              title: book.title,
              content: '${book.author}, ${book.year}',
              defaultOpen: index == 0,
            ),
        ],
      ),
      const ArcaneFaqAccordion(
        faqs: <({String answer, String question})>[
          (
            question: 'Which Dart version does Arcane UI need?',
            answer: 'Dart 3.13.',
          ),
          (
            question: 'Where do adapters go?',
            answer: 'In each host. Shared screens import arcane_ui only.',
          ),
        ],
      ),
    ], gap: 24),
  ),
  GallerySpecimen(
    'surfaces-marks',
    'Keys and separators',
    child: _stack(<Widget>[
      _flow(<Widget>[
        const ArcaneKbd('Esc'),
        const ArcaneKbd('Tab', variant: KbdStyle.flat),
        const ArcaneKbd('F2', variant: KbdStyle.outline),
        ArcaneKbd.combo(const <String>['Ctrl', 'K']),
        const ArcaneKbd('S', size: ComponentSize.sm),
        const ArcaneKbd('L', size: ComponentSize.lg),
      ]),
      const ArcaneSeparator(),
      const ArcaneSeparator.subtle(),
      const ArcaneSeparator.bold(),
      const ArcaneSeparator.dashed(),
      const ArcaneSeparator.withLabel(label: 'Part two'),
      ArcaneSeparator.withIcon(icon: ArcaneIcon.bookmark()),
      const SizedBox(
        height: 32,
        child: Row(
          spacing: 12,
          children: <Widget>[
            Text('Title'),
            ArcaneSeparator.vertical(height: 24),
            Text('Author'),
          ],
        ),
      ),
    ]),
  ),
  ..._data(),
  ..._stages(),
];

Widget _cardBody(String title, [String detail = 'Walden, 18 chapters']) =>
    Collection(
      gap: 4,
      children: <Widget>[Text.label(title), Text.bodySmall(detail)],
    );

class _AlertSpecimen extends StatelessWidget {
  const _AlertSpecimen();

  @override
  Widget build(BuildContext context) => _Live<bool>(
    true,
    (bool shown, ValueChanged<bool> show) => _stack(<Widget>[
      const ArcaneAlert.info(
        title: 'New chapter',
        message: 'Three notes were imported.',
      ),
      const ArcaneAlert.success(message: 'Walden is finished.'),
      const ArcaneAlert.warning(message: 'One book is due tomorrow.'),
      ArcaneAlert.error(
        title: 'Sync failed',
        message: 'The last change is only on this device.',
        action: Button.outline(
          label: 'Retry sync',
          onPressed: () => show(true),
        ),
      ),
      for (final (String name, AlertStyle style) in <(String, AlertStyle)>[
        ('Solid', AlertStyle.solid),
        ('Outline', AlertStyle.outline),
        ('Accent', AlertStyle.accent),
      ])
        ArcaneAlert.info(message: name, variant: style),
      if (shown)
        ArcaneAlert.info(
          message: 'The shelf moved to the first floor.',
          dismissible: true,
          onDismiss: () => show(false),
        )
      else
        Button.ghost(label: 'Show the alert', onPressed: () => show(true)),
    ], gap: 12),
  );
}
