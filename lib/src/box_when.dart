part of 'box_style.dart';

/// A change of a [BoxStyle] while a condition holds.
@immutable
class BoxOn {
  final BoxWhen when;
  final BoxStyle style;
  const BoxOn(this.when, this.style);
  @override
  bool operator ==(Object other) =>
      other is BoxOn && when == other.when && style == other.style;
  @override
  int get hashCode => Object.hash(when, style);
}

/// A state of a box itself.
enum BoxState {
  hovered,

  /// Has the focus after a key press, and shows where the keyboard is.
  focused,

  /// Holds the focus itself or in one of its children.
  focusWithin,
  pressed,

  /// Has no effect for now, by [StyledBox.disabled] or by its semantics.
  disabled,

  /// Shows the part that it controls. A [StyledBox] says so in its semantics.
  open,

  /// Leads to the page or place that is on screen.
  current,
  selected,
  checked,
  invalid,
}

/// A preference or an ability of the device.
enum BoxDevice {
  reducedMotion,
  reducedTransparency,
  coarsePointer,
  forcedColors,
  dark,
  print,

  /// A web page whose scripts do not run.
  scriptless,
}

@immutable
sealed class BoxWhen {
  const BoxWhen();

  /// The window is at least this many pixels wide.
  const factory BoxWhen.atLeast(double width) = WindowAtLeast;
  const factory BoxWhen.atMost(double width) = WindowAtMost;

  /// The nearest [BoxStyle.container] is at least this wide inside.
  const factory BoxWhen.boxAtLeast(Length width, {String container}) =
      BoxAtLeast;
  const factory BoxWhen.boxAtMost(Length width, {String container}) = BoxAtMost;

  /// A state of a box around this one that has the name in its groups.
  const factory BoxWhen.around(String group, BoxState state) = GroupIs;

  /// A state of a box inside this one that has the name in its groups. With
  /// [of] it may be anywhere in a box around this one that has that name.
  const factory BoxWhen.inside(String group, BoxState state, {String? of}) =
      PartIs;
  const factory BoxWhen.all(List<BoxWhen> of) = WhenAll;
  const factory BoxWhen.any(List<BoxWhen> of) = WhenAny;
  const factory BoxWhen.not(BoxWhen of) = WhenNot;

  static const BoxWhen hovered = BoxIs(BoxState.hovered);
  static const BoxWhen focused = BoxIs(BoxState.focused);
  static const BoxWhen focusWithin = BoxIs(BoxState.focusWithin);
  static const BoxWhen pressed = BoxIs(BoxState.pressed);
  static const BoxWhen disabled = BoxIs(BoxState.disabled);
  static const BoxWhen open = BoxIs(BoxState.open);
  static const BoxWhen current = BoxIs(BoxState.current);
  static const BoxWhen selected = BoxIs(BoxState.selected);
  static const BoxWhen checked = BoxIs(BoxState.checked);
  static const BoxWhen invalid = BoxIs(BoxState.invalid);
  static const BoxWhen reducedMotion = DeviceIs(BoxDevice.reducedMotion);
  static const BoxWhen reducedTransparency = DeviceIs(
    BoxDevice.reducedTransparency,
  );
  static const BoxWhen coarsePointer = DeviceIs(BoxDevice.coarsePointer);
  static const BoxWhen forcedColors = DeviceIs(BoxDevice.forcedColors);
  static const BoxWhen dark = DeviceIs(BoxDevice.dark);
  static const BoxWhen print = DeviceIs(BoxDevice.print);
  static const BoxWhen scriptless = DeviceIs(BoxDevice.scriptless);
}

final class WindowAtLeast extends BoxWhen {
  final double width;
  const WindowAtLeast(this.width);
  @override
  bool operator ==(Object other) =>
      other is WindowAtLeast && width == other.width;
  @override
  int get hashCode => Object.hash(WindowAtLeast, width);
}

final class WindowAtMost extends BoxWhen {
  final double width;
  const WindowAtMost(this.width);
  @override
  bool operator ==(Object other) =>
      other is WindowAtMost && width == other.width;
  @override
  int get hashCode => Object.hash(WindowAtMost, width);
}

final class BoxAtLeast extends BoxWhen {
  final Length width;
  final String container;
  const BoxAtLeast(this.width, {this.container = ''});
  @override
  bool operator ==(Object other) =>
      other is BoxAtLeast &&
      width == other.width &&
      container == other.container;
  @override
  int get hashCode => Object.hash(BoxAtLeast, width, container);
}

final class BoxAtMost extends BoxWhen {
  final Length width;
  final String container;
  const BoxAtMost(this.width, {this.container = ''});
  @override
  bool operator ==(Object other) =>
      other is BoxAtMost &&
      width == other.width &&
      container == other.container;
  @override
  int get hashCode => Object.hash(BoxAtMost, width, container);
}

final class BoxIs extends BoxWhen {
  final BoxState state;
  const BoxIs(this.state);
  @override
  bool operator ==(Object other) => other is BoxIs && state == other.state;
  @override
  int get hashCode => Object.hash(BoxIs, state);
}

final class GroupIs extends BoxWhen {
  final String group;
  final BoxState state;
  const GroupIs(this.group, this.state);
  @override
  bool operator ==(Object other) =>
      other is GroupIs && group == other.group && state == other.state;
  @override
  int get hashCode => Object.hash(GroupIs, group, state);
}

final class PartIs extends BoxWhen {
  final String group;
  final BoxState state;
  final String? of;
  const PartIs(this.group, this.state, {this.of});
  @override
  bool operator ==(Object other) =>
      other is PartIs &&
      group == other.group &&
      state == other.state &&
      of == other.of;
  @override
  int get hashCode => Object.hash(PartIs, group, state, of);
}

final class DeviceIs extends BoxWhen {
  final BoxDevice device;
  const DeviceIs(this.device);
  @override
  bool operator ==(Object other) => other is DeviceIs && device == other.device;
  @override
  int get hashCode => Object.hash(DeviceIs, device);
}

final class WhenAll extends BoxWhen {
  final List<BoxWhen> of;
  const WhenAll(this.of);
  @override
  bool operator ==(Object other) => other is WhenAll && sameItems(of, other.of);
  @override
  int get hashCode => Object.hash(WhenAll, Object.hashAll(of));
}

final class WhenAny extends BoxWhen {
  final List<BoxWhen> of;
  const WhenAny(this.of);
  @override
  bool operator ==(Object other) => other is WhenAny && sameItems(of, other.of);
  @override
  int get hashCode => Object.hash(WhenAny, Object.hashAll(of));
}

final class WhenNot extends BoxWhen {
  final BoxWhen of;
  const WhenNot(this.of);
  @override
  bool operator ==(Object other) => other is WhenNot && of == other.of;
  @override
  int get hashCode => Object.hash(WhenNot, of);
}

/// One step of a look: its fields hold while [when] does, or always.
typedef BoxLayer = ({BoxWhen? when, BoxStyle style});

/// Puts the styles of a box in the order in which they apply. Neighbors with
/// the same condition become one layer.
List<BoxLayer> layersOf(List<BoxStyle> styles) {
  final List<BoxLayer> layers = [];
  void add(BoxWhen? when, BoxStyle style) {
    if (layers.isNotEmpty && layers.last.when == when) {
      final BoxStyle before = layers.removeLast().style;
      layers.add((when: when, style: before._under(style)));
    } else {
      layers.add((when: when, style: const BoxStyle()._under(style)));
    }
    for (final BoxOn change in style.on) {
      add(
        when == null ? change.when : BoxWhen.all([when, change.when]),
        change.style,
      );
    }
  }

  for (final BoxStyle style in styles) {
    add(null, style);
  }
  return layers;
}

/// One moment of an animation, from 0 at its start to 1 at its end.
@immutable
class BoxFrame {
  final double at;
  final BoxStyle style;
  const BoxFrame(this.at, this.style);
  @override
  bool operator ==(Object other) =>
      other is BoxFrame && at == other.at && style == other.style;
  @override
  int get hashCode => Object.hash(at, style);
}

/// The scroll distance that drives an animation instead of time, as shares of
/// the way that the box takes to come fully into view.
@immutable
class EntryRange {
  final double start, end;
  const EntryRange(this.start, this.end);
  @override
  bool operator ==(Object other) =>
      other is EntryRange && start == other.start && end == other.end;
  @override
  int get hashCode => Object.hash(start, end);
}

@immutable
class BoxAnimation {
  final List<BoxFrame> frames;
  final Duration duration, delay;
  final BoxCurve curve;

  /// Null repeats it without an end.
  final int? count;
  final bool alternates;

  /// Shows the first frame during the delay, and the last one afterwards.
  final bool holdsStart, holdsEnd;

  /// Where a renderer cannot follow the scroll position, the box stays as it
  /// is without the animation.
  final EntryRange? entry;
  const BoxAnimation(
    this.frames, {
    this.duration = Duration.zero,
    this.delay = Duration.zero,
    this.curve = BoxCurve.ease,
    this.count = 1,
    this.alternates = false,
    this.holdsStart = false,
    this.holdsEnd = false,
    this.entry,
  });

  /// Stops an animation that an earlier style has started.
  static const BoxAnimation none = BoxAnimation([]);

  @override
  bool operator ==(Object other) =>
      other is BoxAnimation &&
      sameItems(frames, other.frames) &&
      duration == other.duration &&
      delay == other.delay &&
      curve == other.curve &&
      count == other.count &&
      alternates == other.alternates &&
      holdsStart == other.holdsStart &&
      holdsEnd == other.holdsEnd &&
      entry == other.entry;
  @override
  int get hashCode => Object.hash(
    Object.hashAll(frames),
    duration,
    delay,
    curve,
    count,
    alternates,
    holdsStart,
    holdsEnd,
    entry,
  );
}
