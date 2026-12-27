import 'dart:async';

import 'package:arcane_ui/src/box_style.dart';
import 'package:arcane_ui/src/page_window.dart';
import 'package:arcane_ui/src/runtime.dart';
import 'package:arcane_ui/src/style_values.dart';
import 'package:arcane_ui/src/workbench/colors.dart';

enum _Step { rests, starts, moves }

/// Slides the edge of a part to another width or height.
///
/// A size slides only from one that was laid out. So a change begins with a
/// build at the old size, and the next one follows before the reader sees it.
class WorkSlide {
  /// The box whose edge slides.
  final String id;

  /// Builds the part again.
  final VoidCallback _rebuild;
  WorkSlide(this.id, this._rebuild);

  _Step _step = _Step.rests;
  Timer? _end;

  /// Whether the box needs a size of its own, and cuts what is beyond it.
  bool get moves => _step != _Step.rests;

  /// Whether the box still has the size that it had before the change.
  bool get starts => _step == _Step.starts;

  /// Begins a slide, or turns one around. [measure] runs between the two
  /// builds, where the parts in the box have their new size.
  void start(PageWindow window, [VoidCallback? measure]) {
    if (_step == _Step.starts) return;
    if (_step == _Step.rests) _step = _Step.starts;
    window.afterBuild(() {
      if (_step == _Step.rests) return;
      // Asking for the place of the box lays it out at the old size.
      window.areaOf(id);
      measure?.call();
      _step = _Step.moves;
      _wait();
      _rebuild();
    });
  }

  void _wait() {
    _end?.cancel();
    _end = Timer(WorkMotion.calm + const Duration(milliseconds: 20), () {
      _step = _Step.rests;
      _rebuild();
    });
  }

  /// Ends a slide at once, and rests until the next one.
  void stop() {
    _end?.cancel();
    _step = _Step.rests;
  }

  /// The box while its edge moves, before the size that it goes to.
  static const BoxStyle wide = BoxStyle(
    overflowX: BoxOverflow.clip,
    transitions: [
      BoxTransition(
        [BoxChange.width],
        duration: WorkMotion.calm,
        curve: WorkMotion.curve,
      ),
    ],
  );
  static const BoxStyle high = BoxStyle(
    overflowY: BoxOverflow.clip,
    transitions: [
      BoxTransition(
        [BoxChange.height],
        duration: WorkMotion.calm,
        curve: WorkMotion.curve,
      ),
    ],
  );

  /// Comes last, for a reader who wants no motion.
  static const BoxOn still = BoxOn(
    BoxWhen.reducedMotion,
    BoxStyle(transitions: []),
  );
}
