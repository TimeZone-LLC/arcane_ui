import 'dart:async';

import 'package:arcane_ui/src/box_style.dart';
import 'package:arcane_ui/src/runtime.dart';
import 'package:arcane_ui/src/style_values.dart';
import 'package:arcane_ui/src/styled_box.dart';
import 'package:arcane_ui/src/workbench/row_look.dart';

/// Lights the box around it once each time [value] changes to a new one that
/// is not null. That box has a [BoxStyle.position] and a [BoxStyle.layer].
class RowShine extends StatefulWidget {
  final Object? value;
  const RowShine(this.value, {super.key});

  @override
  State<RowShine> createState() => _RowShineState();
}

class _RowShineState extends State<RowShine> {
  int _count = 0;
  Timer? _end;

  @override
  void didUpdateWidget(RowShine oldWidget) {
    if (widget.value == oldWidget.value || widget.value == null) return;
    _count++;
    _end?.cancel();
    _end = Timer(RowLook.lightTime + const Duration(milliseconds: 100), () {
      _end = null;
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() => _end?.cancel();

  static const BoxStyle _place = BoxStyle(
    position: BoxPosition.absolute,
    top: Length.zero,
    right: Length.zero,
    bottom: Length.zero,
    left: Length.zero,
    layer: -1,
    catchesPointer: false,
  );
  static const BoxStyle _square = BoxStyle(corners: BoxCorners.square);

  @override
  Widget build(BuildContext context) => StyledBox(
    semantics: BoxSemantics.decoration,
    styles: const [_place],
    children: [
      if (_end != null)
        StyledBox(
          key: ValueKey<int>(_count),
          styles: [RowLook.light, RowLook.of(context).lit, _square],
        ),
    ],
  );
}
