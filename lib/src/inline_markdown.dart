import 'package:arcane_ui/src/runtime.dart';
import 'package:arcane_ui/src/screens.dart';
import 'package:arcane_ui/src/widgets.dart';

final RegExp _mark = RegExp(
  r'\\([\\`*_~\[\]])'
  r'|`([^`]+)`'
  r'|\[([^\]]+)\]\(([^)\s]+)\)'
  r'|\*\*(?=\S)(.+?)\*\*'
  r'|~~(?=\S)(.+?)~~'
  r'|\*(?=\S)([^*]+?)\*'
  r'|(?<![\p{L}\p{N}_])_(?=\S)([^_]+?)_(?![\p{L}\p{N}_])',
  unicode: true,
);

/// A paragraph with code, links and emphasis set apart from its words.
Widget inlineMarkdown(String source, {ValueChanged<Uri>? onNavigate}) {
  if (!_mark.hasMatch(source)) return Text.body(source);
  return RichText(
    role: TextRole.paragraph,
    style: const TextStyle(height: 1.625),
    children: _runs(source, onNavigate).toList(),
  );
}

/// The words of [source] for places that take plain text.
String plainMarkdown(String source) => source.replaceAllMapped(_mark, (match) {
  final String? inner = <int>[
    5,
    6,
    7,
    8,
    3,
  ].map(match.group).nonNulls.firstOrNull;
  return inner == null ? match[1] ?? match[2]! : plainMarkdown(inner);
});

Iterable<Widget> _runs(
  String source,
  ValueChanged<Uri>? onNavigate, {
  FontWeight? weight,
  FontStyle? slant,
  TextDecoration? line,
}) sync* {
  TextSpan run(String text) => TextSpan(
    text,
    color: TextColor.muted,
    size: FontSize.base,
    weight: weight,
    fontStyle: slant,
    decoration: line,
  );

  int start = 0;
  for (final RegExpMatch match in _mark.allMatches(source)) {
    if (match.start > start) yield run(source.substring(start, match.start));
    start = match.end;
    if (match[1] case final String escaped) {
      yield run(escaped);
    } else if (match[2] case final String code) {
      yield TextSpan(
        code,
        role: TextRole.code,
        family: FontFamily.mono,
        size: FontSize.sm,
        weight: weight,
      );
    } else if (match[3] case final String label) {
      yield ArcaneItem(
        href: match[4],
        onNavigate: onNavigate,
        child: Text(plainMarkdown(label)),
      );
    } else {
      yield* _runs(
        match[5] ?? match[6] ?? match[7] ?? match[8]!,
        onNavigate,
        weight: match[5] == null ? weight : FontWeight.bold,
        slant: match[7] == null && match[8] == null ? slant : FontStyle.italic,
        line: match[6] == null ? line : TextDecoration.lineThrough,
      );
    }
  }
  if (start < source.length) yield run(source.substring(start));
}
