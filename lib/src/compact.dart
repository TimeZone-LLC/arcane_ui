import 'package:arcane_ui/src/runtime.dart';
import 'package:arcane_ui/src/screens.dart' show ArcaneItem;
import 'package:arcane_ui/src/widgets.dart';
import 'package:arcane_ui_theme/arcane_ui_theme.dart';

const double _line = 20 / 14;

/// Shadcn keeps the copy inside a component at 14px on a 20px line. Text with
/// a size or a style of its own is left alone.
Widget compactCopy(Widget copy, ArcaneTheme theme) {
  if (theme.controls.buttonStyle != ButtonStyleId.shadcn) return copy;
  if (copy is RichText) {
    return RichText(
      key: copy.key,
      role: copy.role,
      style: (copy.style ?? const TextStyle()).copyWith(height: _line),
      children: <Widget>[
        for (final Widget run in copy.children) _run(run, theme),
      ],
    );
  }
  if (copy is! Text || copy is TextSpan || !_unsized(copy)) return copy;
  return Text(
    copy.data,
    key: copy.key,
    size: FontSize.sm,
    style: const TextStyle(height: _line),
    weight: copy.weight,
    color: copy.color,
    muted: copy.muted,
    family: copy.family,
    fontStyle: copy.fontStyle,
    decoration: copy.decoration,
    transform: copy.transform,
    letterSpacing: copy.letterSpacing,
    textAlign: copy.textAlign,
    whiteSpace: copy.whiteSpace,
    softWrap: copy.softWrap,
    overflow: copy.overflow,
    maxLines: copy.maxLines,
    selectable: copy.selectable,
    excludeSemantics: copy.excludeSemantics,
    ownDirection: copy.ownDirection,
    role: copy.role,
  );
}

/// Code within a sentence or a cell sits on a small muted chip in Shadcn. A
/// listing has a surface of its own.
TextSpan? codeChip(Text code, ArcaneTheme theme, {FontSize? beside}) {
  final ThemePalette? roles = theme.colors.roles;
  if (roles == null ||
      theme.controls.buttonStyle != ButtonStyleId.shadcn ||
      code.role != TextRole.code ||
      code.style != null ||
      code.whiteSpace != null ||
      code is TextSpan && code.decorated) {
    return null;
  }
  return TextSpan(
    code.displayed,
    key: code.key,
    role: TextRole.code,
    family: FontFamily.mono,
    weight: code.weight,
    color: code.color,
    padding: const EdgeInsets.symmetric(vertical: 2, horizontal: 6),
    borderRadius: 4,
    style: TextStyle(
      fontSize: theme.bodySize * (beside?.scale ?? 1) * .875,
      backgroundColor: Color(roles.muted),
    ),
  );
}

bool _unsized(Text text) =>
    !text.heading &&
    text.role != TextRole.code &&
    text.style == null &&
    (text.size == null || text.size == FontSize.base) &&
    (text.lineHeight == null || text.lineHeight == LineHeight.relaxed);

Widget _run(Widget run, ArcaneTheme theme) {
  if (run is ArcaneItem) {
    final Widget label = run.linkContent(theme);
    if (label is! Text || identical(label, run.child)) return run;
    return ArcaneItem(
      key: run.key,
      href: run.href,
      external: run.external,
      onNavigate: run.onNavigate,
      semanticLabel: run.semanticLabel,
      child: Text(
        label.data,
        style: label.style?.copyWith(
          fontSize: theme.bodySize * FontSize.sm.scale,
          height: _line,
        ),
      ),
    );
  }
  if (run is! TextSpan) return run;
  if (!_unsized(run)) return codeChip(run, theme, beside: FontSize.sm) ?? run;
  return TextSpan(
    run.data,
    key: run.key,
    size: FontSize.sm,
    weight: run.weight,
    color: run.color,
    family: run.family,
    fontStyle: run.fontStyle,
    decoration: run.decoration,
    role: run.role,
    padding: run.padding,
    border: run.border,
    borderRadius: run.borderRadius,
  );
}
