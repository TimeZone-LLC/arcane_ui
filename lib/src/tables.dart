import 'dart:math' as math;

import 'package:arcane_ui/src/bevel.dart';
import 'package:arcane_ui/src/components.dart';
import 'package:arcane_ui/src/inline_markdown.dart';
import 'package:arcane_ui/src/runtime.dart';
import 'package:arcane_ui/src/skin.dart';
import 'package:arcane_ui/src/widgets.dart';
import 'package:arcane_ui/studio_face.dart';
import 'package:arcane_ui_theme/arcane_ui_theme.dart';

/// An inline document table with rich cells. The first row labels the
/// columns. Hosts with intrinsic table layout can use [rows] directly;
/// the layout builder supplies a bounded, scrollable flex layout elsewhere.
class ProseTable extends LayoutBuilder {
  final List<List<Padding>> rows;
  final TextStyle textStyle;
  final Color? headingBackground;
  final Color line;
  final double frameWidth, cellBorder, rowDivider, headingDivider;
  final bool fixedColumns, breakWords, wrapCode, shrinkWrap, collapseBorders;

  const ProseTable({
    required this.rows,
    required this.textStyle,
    required this.line,
    required super.builder,
    this.headingBackground,
    this.frameWidth = 0,
    this.cellBorder = 1,
    this.rowDivider = 1,
    this.headingDivider = 1,
    this.fixedColumns = false,
    this.breakWords = false,
    this.wrapCode = false,
    this.shrinkWrap = false,
    this.collapseBorders = true,
    super.key,
  });
}

class StaticTable extends Widget {
  final List<String> headers;
  final String label;
  final double maxHeight;

  final List<List<Widget>> rows;
  final bool showDividers;
  final bool striped;
  final bool stickyHeader;
  final List<TextAlign>? alignments;
  final bool showHeader;

  const StaticTable({
    required this.headers,
    this.label = 'Table',
    this.maxHeight = 360,
    required this.rows,
    this.showDividers = true,
    this.striped = false,
    this.stickyHeader = false,
    this.alignments,
    this.showHeader = true,
    super.key,
  }) : assert(maxHeight > 0 && maxHeight < double.infinity);

  int get columnCount => rows.fold<int>(
    headers.length,
    (n, row) => n > row.length ? n : row.length,
  );
  TextAlign alignment(int i) {
    final values = alignments;
    return values != null && i < values.length ? values[i] : TextAlign.start;
  }

  String header(int i) => i < headers.length ? headers[i] : 'Column ${i + 1}';
  Widget cell(int row, int column) =>
      column < rows[row].length ? rows[row][column] : const SizedBox.shrink();
}

class KeyValueRow {
  final String key;
  final Widget value;

  const KeyValueRow({required this.key, required this.value});

  factory KeyValueRow.text(String key, String value) =>
      KeyValueRow(key: key, value: Text(value));
}

class KeyValueTable extends Widget {
  final List<KeyValueRow> rows;
  final double? keyWidth;
  final bool showDividers;

  const KeyValueTable({
    required this.rows,
    this.keyWidth,
    this.showDividers = true,
    super.key,
  }) : assert(keyWidth == null || (keyWidth > 0 && keyWidth < double.infinity));
}

class Markdown extends StatelessWidget {
  final String data;

  /// Follows links to a relative address or a heading.
  final ValueChanged<Uri>? onNavigate;

  const Markdown(this.data, {this.onNavigate, super.key});

  @override
  Widget build(BuildContext context) => Collection(
    gap: 12,
    children: _MarkdownBlockParser(onNavigate).parse(data),
  );
}

class ArcaneTableMd extends StatelessWidget {
  final String text;

  final ValueChanged<Uri>? onNavigate;

  const ArcaneTableMd(this.text, {this.onNavigate, super.key});

  @override
  Widget build(BuildContext context) {
    final List<String> lines = text
        .split('\n')
        .map((String line) => line.trim())
        .where((String line) => line.isNotEmpty)
        .toList();

    if (!_MarkdownBlockParser.isTableHeader(lines, 0)) {
      return Card(child: Text.body(text));
    }

    final List<String> headers = _MarkdownBlockParser.splitCells(lines.first)
        .map(plainMarkdown)
        .toList();
    final List<List<Widget>> rows = lines.skip(2).map((String line) {
      final List<String> cells = _MarkdownBlockParser.splitCells(line);
      return <Widget>[
        for (final String cell in cells)
          inlineMarkdown(cell, onNavigate: onNavigate),
      ];
    }).toList();

    final alignments = _MarkdownBlockParser.splitCells(lines[1]).map((cell) {
      if (!cell.endsWith(':')) return TextAlign.start;
      return cell.startsWith(':') ? TextAlign.center : TextAlign.end;
    }).toList();
    return StaticTable(headers: headers, rows: rows, alignments: alignments);
  }
}

class _CodeListing extends StatelessWidget {
  final String source;
  const _CodeListing(this.source);

  @override
  Widget build(BuildContext context) {
    final ArcaneTheme theme = context.theme;
    final Skin? skin = Skin.covers(theme) ? Skin(theme) : null;
    final bool panel = skin?.shadcn == true;
    final Text text = Text(
      source,
      family: FontFamily.mono,
      size: panel ? FontSize.sm : null,
      role: TextRole.code,
      whiteSpace: WhiteSpace.preWrap,
    );
    return skin?.classic == true
        ? beveled(
            theme.colors.roles!,
            Bevel.well,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            child: text,
          )
        : panel
        ? Container(
            padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
            decoration: BoxDecoration(
              color: Color(skin!.palette.codeBackground),
              border: Border.all(color: Color(skin.palette.border)),
              borderRadius: Radius.md,
            ),
            child: text,
          )
        : Card(child: text);
  }
}

/// Marker and words of one list row.
typedef _MarkdownItem = (String marker, String text);

class _MarkdownBlockParser {
  const _MarkdownBlockParser(this.onNavigate);

  final ValueChanged<Uri>? onNavigate;
  static final RegExp _bullet = RegExp(r'^(?:([-*+])|(\d+)[.)])\s+(.*)$');

  List<Widget> parse(String data) {
    final List<String> lines = data.replaceAll('\r\n', '\n').split('\n');
    final List<Widget> widgets = <Widget>[];
    final List<String> paragraphLines = <String>[];
    final List<_MarkdownItem> listItems = <_MarkdownItem>[];
    final List<String> codeLines = <String>[];
    bool inCodeBlock = false;
    int index = 0;

    while (index < lines.length) {
      final String line = lines[index];
      final String trimmed = line.trim();

      if (trimmed.startsWith('```')) {
        _flushParagraph(paragraphLines, widgets);
        _flushList(listItems, widgets);
        if (inCodeBlock) {
          widgets.add(_CodeListing(codeLines.join('\n')));
          codeLines.clear();
        }
        inCodeBlock = !inCodeBlock;
        index += 1;
        continue;
      }

      if (inCodeBlock) {
        codeLines.add(line);
        index += 1;
        continue;
      }

      if (isTableHeader(lines, index)) {
        _flushParagraph(paragraphLines, widgets);
        _flushList(listItems, widgets);
        final List<String> tableLines = <String>[
          lines[index],
          lines[index + 1],
        ];
        index += 2;
        while (index < lines.length && lines[index].trim().contains('|')) {
          tableLines.add(lines[index]);
          index += 1;
        }
        widgets.add(
          ArcaneTableMd(tableLines.join('\n'), onNavigate: onNavigate),
        );
        continue;
      }

      if (trimmed.isEmpty) {
        _flushParagraph(paragraphLines, widgets);
        _flushList(listItems, widgets);
        index += 1;
        continue;
      }

      if (trimmed.startsWith('# ')) {
        _flushParagraph(paragraphLines, widgets);
        _flushList(listItems, widgets);
        widgets.add(Text.pageTitle(plainMarkdown(trimmed.substring(2))));
        index += 1;
        continue;
      }

      if (trimmed.startsWith('## ')) {
        _flushParagraph(paragraphLines, widgets);
        _flushList(listItems, widgets);
        widgets.add(Text.sectionTitle(plainMarkdown(trimmed.substring(3))));
        index += 1;
        continue;
      }

      if (trimmed.startsWith('### ')) {
        _flushParagraph(paragraphLines, widgets);
        _flushList(listItems, widgets);
        widgets.add(Text.heading2(plainMarkdown(trimmed.substring(4))));
        index += 1;
        continue;
      }

      if (trimmed.startsWith('> ')) {
        _flushParagraph(paragraphLines, widgets);
        _flushList(listItems, widgets);
        widgets.add(Card(child: _inline(trimmed.substring(2))));
        index += 1;
        continue;
      }

      if (_bullet.firstMatch(trimmed) case final RegExpMatch item) {
        _flushParagraph(paragraphLines, widgets);
        listItems.add((item[1] == null ? '${item[2]}.' : '•', item[3]!.trim()));
        index += 1;
        continue;
      }

      _flushList(listItems, widgets);
      paragraphLines.add(trimmed);
      index += 1;
    }

    _flushParagraph(paragraphLines, widgets);
    _flushList(listItems, widgets);

    if (inCodeBlock && codeLines.isNotEmpty) {
      widgets.add(_CodeListing(codeLines.join('\n')));
    }

    return widgets;
  }

  static bool isTableHeader(List<String> lines, int index) {
    if (index + 1 >= lines.length) {
      return false;
    }
    final String header = lines[index].trim();
    final String divider = lines[index + 1].trim();
    if (!header.contains('|')) return false;
    final cells = splitCells(divider);
    return cells.isNotEmpty &&
        cells.length == splitCells(header).length &&
        cells.every((cell) => RegExp(r'^:?-+:?$').hasMatch(cell));
  }

  static List<String> splitCells(String line) {
    final text = line.trim();
    final cells = <String>[];
    final cell = StringBuffer();
    for (int i = text.startsWith('|') ? 1 : 0; i < text.length; i++) {
      if (text[i] == '\\' && i + 1 < text.length && text[i + 1] == '|') {
        cell.write('|');
        i++;
      } else if (text[i] == '|') {
        cells.add(cell.toString().trim());
        cell.clear();
      } else {
        cell.write(text[i]);
      }
    }
    if (cell.isNotEmpty || !text.endsWith('|')) {
      cells.add(cell.toString().trim());
    }
    return cells;
  }

  Widget _inline(String text) => inlineMarkdown(text, onNavigate: onNavigate);

  void _flushParagraph(List<String> paragraphLines, List<Widget> widgets) {
    if (paragraphLines.isEmpty) {
      return;
    }
    widgets.add(_inline(paragraphLines.join(' ')));
    paragraphLines.clear();
  }

  void _flushList(List<_MarkdownItem> listItems, List<Widget> widgets) {
    if (listItems.isEmpty) {
      return;
    }
    widgets.add(
      Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 8,
        children: listItems
            .map(
              (_MarkdownItem item) => Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 8,
                children: <Widget>[
                  Text.body(
                    item.$1,
                    style: const TextStyle(tabularFigures: true),
                  ),
                  Expanded(child: _inline(item.$2)),
                ],
              ),
            )
            .toList(),
      ),
    );
    listItems.clear();
  }
}

/// A label and value that move onto separate lines when space is limited.
class ArcaneSpecRow extends StatelessWidget {
  final String label, value;
  final bool highlight;
  final Color? labelColor, valueColor;
  final double? fontSize;

  const ArcaneSpecRow({
    required this.label,
    required this.value,
    this.highlight = false,
    this.labelColor,
    this.valueColor,
    this.fontSize,
    super.key,
  }) : assert(fontSize == null || (fontSize > 0 && fontSize < double.infinity));

  ArcaneSpecRow copyWith({
    String? label,
    String? value,
    bool? highlight,
    Color? labelColor,
    Color? valueColor,
    double? fontSize,
  }) => ArcaneSpecRow(
    key: key,
    label: label ?? this.label,
    value: value ?? this.value,
    highlight: highlight ?? this.highlight,
    labelColor: labelColor ?? this.labelColor,
    valueColor: valueColor ?? this.valueColor,
    fontSize: fontSize ?? this.fontSize,
  );

  @override
  Widget build(BuildContext context) {
    final ButtonStyleId style = context.theme.controls.buttonStyle;
    final bool minimal = style == ButtonStyleId.minimalism;
    final bool plain = minimal || style == ButtonStyleId.studio;
    final FontSize size = minimal ? FontSize.xs : FontSize.sm;
    final FontFamily? family = plain ? FontFamily.mono : null;
    final Text name = Text(
      label,
      size: size,
      family: family,
      color: TextColor.muted,
      style: TextStyle(color: labelColor, fontSize: fontSize),
    );
    final Text figure = Text(
      value,
      size: size,
      family: family,
      weight: plain && !highlight ? FontWeight.w400 : FontWeight.w600,
      color: highlight ? TextColor.accent : TextColor.primary,
      style: TextStyle(color: valueColor, fontSize: fontSize),
    );
    if (minimal) return LeaderRow(label: name, value: figure);
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 8,
      runSpacing: 4,
      children: [name, figure],
    );
  }
}

/// A label and its value at both ends of a line, joined by a dotted leader.
class LeaderRow extends Widget {
  final Text label, value;
  const LeaderRow({required this.label, required this.value, super.key});
}

/// Read-only grids with plain text size their columns to their contents.
/// Interactive records retain the adaptive record layout, including its
/// sorting, sticky headers, selection and narrow-screen actions.
class TableLayout {
  final ArcaneTheme theme;
  final TableFace face;
  final String label;
  final List<String> headers;
  final List<List<Widget>> rows;
  final List<TextAlign> alignments;
  final bool data;
  const TableLayout._(
    this.theme,
    this.face,
    this.label,
    this.headers,
    this.rows,
    this.alignments,
    this.data,
  );

  static TableLayout? resolve(Widget table, ArcaneTheme theme) {
    final data = table is DataTableView;
    final face = TableFace.resolve(theme, data: data);
    if (face == null || theme.colors.roles == null) return null;
    late final TableLayout result;
    if (table is StaticTable &&
        !table.stickyHeader &&
        !table.striped &&
        table.showHeader &&
        table.showDividers &&
        table.headers.isNotEmpty) {
      result = TableLayout._(
        theme,
        face,
        table.label,
        table.headers,
        table.rows,
        List.generate(table.columnCount, table.alignment),
        false,
      );
    } else if (table is DataTableView &&
        !table.selectable &&
        !table.hasAction &&
        table.showHeader &&
        table.showDividers &&
        table.canStack &&
        table.headings.every((h) => h.width == null)) {
      result = TableLayout._(
        theme,
        face,
        table.label,
        [for (final col in table.headings) col.title],
        [for (final row in table.rows) row.cells],
        [
          for (final col in table.headings)
            TextAlign.values.byName(col.align.name),
        ],
        true,
      );
    } else {
      return null;
    }
    if (result.rows.isEmpty ||
        result.rows.any(
          (r) => r.length != result.headers.length || !r.every(_plain),
        )) {
      return null;
    }
    return result;
  }

  static bool _plain(Widget cell) =>
      cell is Text &&
      cell.role == TextRole.inline &&
      cell.style == null &&
      cell.size == null &&
      cell.weight == null &&
      cell.family == null &&
      cell.color == null &&
      cell.lineHeight == null &&
      cell.textAlign == null &&
      cell.fontStyle == null &&
      cell.letterSpacing == null &&
      cell.overflow == null &&
      cell.decoration == null &&
      cell.transform == null &&
      cell.maxLines == null &&
      cell.whiteSpace == null &&
      cell.softWrap == null &&
      !cell.heading &&
      !cell.muted &&
      cell.selectable;

  ButtonStyleId get style => theme.controls.buttonStyle;
  ThemePalette get colors => theme.colors.roles!;
  bool get ascii => style == ButtonStyleId.ascii;
  bool get classic => style == ButtonStyleId.win95;
  bool get minimal => style == ButtonStyleId.minimalism;
  bool get shadcn => style == ButtonStyleId.shadcn;
  bool get neon => style == ButtonStyleId.neon;
  bool get comic => style == ButtonStyleId.neucomic;
  bool get brutal => style == ButtonStyleId.neubrutalism;
  bool get arcane => style == ButtonStyleId.arcane;
  bool get studio => style == ButtonStyleId.studio;
  bool get expanded => minimal || shadcn;
  bool get dark => colors.isDark;

  /// The grid hangs from an ink rule and closes with a hairline.
  bool get ruled => minimal;
  double get frame => switch (style) {
    ButtonStyleId.neon => 1,
    ButtonStyleId.shadcn => 1,
    ButtonStyleId.neucomic => 3,
    ButtonStyleId.neubrutalism => 3,
    ButtonStyleId.arcane || ButtonStyleId.studio => theme.borderWidth,
    _ => 0,
  };

  /// Whether every other row of any table is filled. Studio reads long lists
  /// that way, the other families only where the table [asked] for it.
  static bool stripes(ArcaneTheme theme, {bool asked = false}) =>
      asked || Skin.covers(theme) && Skin(theme).studio;

  /// Fill of a body row, 0 for the plain [background].
  int fill(int row) =>
      row.isOdd && stripes(theme) ? colors.backgroundTertiary : 0;
  double get corner => shadcn || neon || arcane || studio ? theme.radius : 0;
  double get shadow => brutal ? 5 : 0;
  int get edge => switch (style) {
    ButtonStyleId.win95 => edges.shade,
    ButtonStyleId.neucomic => ComicPrint(colors).rule,
    _ => theme.borderColor,
  };
  ClassicEdges get edges => ClassicEdges.of(colors);
  int get background => switch (style) {
    ButtonStyleId.win95 => colors.input,
    ButtonStyleId.arcane ||
    ButtonStyleId.neon ||
    ButtonStyleId.neucomic ||
    ButtonStyleId.neubrutalism => colors.card,
    ButtonStyleId.studio => colors.background,
    _ => 0,
  };
  int get headerFill => switch (style) {
    ButtonStyleId.win95 || ButtonStyleId.studio => colors.card,
    ButtonStyleId.neucomic => colors.border,
    ButtonStyleId.neubrutalism => colors.primary,
    ButtonStyleId.arcane => colors.muted,
    ButtonStyleId.neon => colors.secondary,
    _ => 0,
  };
  int get headerInk => switch (style) {
    ButtonStyleId.ascii => colors.primary,
    ButtonStyleId.neucomic => colors.card,
    ButtonStyleId.neubrutalism => colors.primaryForeground,
    ButtonStyleId.neon ||
    ButtonStyleId.minimalism ||
    ButtonStyleId.studio => colors.mutedForeground,
    _ => colors.foreground,
  };
  int get headerEdge => switch (style) {
    ButtonStyleId.knowledgeBase => colors.foreground,
    ButtonStyleId.minimalism => colors.input,
    _ => edge,
  };
  double get headerRule => switch (style) {
    ButtonStyleId.minimalism => 1,
    ButtonStyleId.shadcn => 1,
    ButtonStyleId.neon => 1,
    ButtonStyleId.neubrutalism => 3,
    ButtonStyleId.knowledgeBase => 1,
    ButtonStyleId.arcane => 1,
    ButtonStyleId.studio => 1,
    _ => 0,
  };
  bool get book => style == ButtonStyleId.knowledgeBase;

  /// Weight of the rules that open and close a printed table.
  double get closingRule => book ? 2 : 0;
  double get rowRule => switch (style) {
    ButtonStyleId.ascii => 0,
    ButtonStyleId.neubrutalism => 2,
    _ => 1,
  };
  double get typeSize => switch (style) {
    ButtonStyleId.ascii => 16,
    ButtonStyleId.win95 => 14,
    ButtonStyleId.neucomic => 15,
    ButtonStyleId.knowledgeBase => 15,
    ButtonStyleId.arcane || ButtonStyleId.studio => theme.controls.fontSize,
    _ => 14,
  };
  double get line => switch (style) {
    ButtonStyleId.neucomic => 1.5,
    ButtonStyleId.neubrutalism => 1.5,
    ButtonStyleId.knowledgeBase => 1.5,
    ButtonStyleId.win95 => 16 / 14,
    ButtonStyleId.arcane => 1.5,
    ButtonStyleId.studio => Skin(theme).denseLeading,
    _ => 1.6,
  };
  double get tracking => switch (style) {
    ButtonStyleId.minimalism => .66,
    ButtonStyleId.knowledgeBase => .4,
    ButtonStyleId.neon => .44,
    _ => 0,
  };
  String get headerFont => minimal || comic || brutal
      ? theme.typefaces.controlOrSans
      : neon
      ? theme.typefaces.mono
      : theme.typefaces.sans;
  double get horizontal => switch (style) {
    ButtonStyleId.minimalism => 8,
    ButtonStyleId.win95 => 6,
    ButtonStyleId.shadcn => 8,
    ButtonStyleId.neon => 12,
    ButtonStyleId.neucomic => 16,
    ButtonStyleId.knowledgeBase => 10,
    ButtonStyleId.arcane || ButtonStyleId.studio => theme.controls.paddingX,
    _ => data ? 20 : 24,
  };
  double get vertical => switch (style) {
    ButtonStyleId.minimalism => 8,
    ButtonStyleId.win95 => 4,
    ButtonStyleId.shadcn => 8,
    ButtonStyleId.neon => 10,
    ButtonStyleId.neucomic => 12,
    ButtonStyleId.knowledgeBase => 8,
    ButtonStyleId.arcane => theme.controls.paddingX * .75,
    // A row and its rule take the height of a control.
    ButtonStyleId.studio => math.max(
      2,
      (face.rowHeight - rowRule - Skin(theme).denseLine) / 2,
    ),
    _ => data ? 14 : 16,
  };
  double left(bool header, int column) =>
      ascii && column > 0 ? 24 : right(header);
  double right(bool header) => header && ascii ? 12 : horizontal;
  double top(bool header) => header && ascii
      ? 9.6
      : header && (expanded || neon)
      ? 0
      : vertical;
  double bottom(bool header) => header && ascii ? 20 : top(header);
  String value(int row, int col) => row < 0
      ? (minimal || neon ? headers[col].toUpperCase() : headers[col])
      : (rows[row][col] as Text).data;
}
