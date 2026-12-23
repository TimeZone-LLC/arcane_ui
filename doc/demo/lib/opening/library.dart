part of '../opening.dart';

typedef _Book = ({String title, String author, int chapters, int read});

// Public domain titles and their chapter counts.
const List<_Book> _books = <_Book>[
  (title: 'Walden', author: 'Henry David Thoreau', chapters: 18, read: 4),
  (title: 'Dracula', author: 'Bram Stoker', chapters: 27, read: 12),
  (
    title: 'Treasure Island',
    author: 'Robert Louis Stevenson',
    chapters: 34,
    read: 34,
  ),
  (title: 'Emma', author: 'Jane Austen', chapters: 55, read: 0),
];

class _Library extends StatefulWidget {
  const _Library();

  @override
  State<_Library> createState() => _LibraryState();
}

class _LibraryState extends State<_Library> {
  final List<int> _read = <int>[for (final _Book book in _books) book.read];
  int _open = 0;

  void _mark(int chapters) => setState(() => _read[_open] = chapters);

  @override
  Widget build(BuildContext context) {
    final _Book book = _books[_open];
    final int unread = book.chapters - _read[_open];
    return _Panels(
      _Panel(<Widget>[
        _stack(<Widget>[
          for (final (int index, _Book entry) in _books.indexed)
            Tile(
              leading: ArcaneIcon.book(),
              titleText: entry.title,
              subtitleText: '${_read[index]} of ${entry.chapters}',
              selected: index == _open,
              onPressed: () => setState(() => _open = index),
            ),
        ], gap: 4),
      ]),
      _Panel(<Widget>[
        _stack(<Widget>[
          Text.heading3(book.title),
          Text.bodySmall(book.author),
        ], gap: 2),
        ArcaneProgressBar(
          value: _read[_open] / book.chapters,
          label: 'Chapters read',
          showValue: true,
        ),
        Text(unread == 0 ? 'All caught up' : 'Unread chapters: $unread'),
        _flow(<Widget>[
          Button(
            label: 'Mark as read',
            disabled: unread == 0,
            onPressed: () => _mark(_read[_open] + 1),
          ),
          Button.outline(
            label: 'Reset',
            disabled: _read[_open] == 0,
            onPressed: () => _mark(0),
          ),
        ]),
      ]),
    );
  }
}
