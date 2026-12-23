import 'package:arcane_ui/src/fields.dart';
import 'package:arcane_ui/src/runtime.dart';
import 'package:arcane_ui/src/skin.dart';
import 'package:arcane_ui/src/widgets.dart';
import 'package:arcane_ui_theme/arcane_ui_theme.dart';

enum OtpInputSize { sm, md, lg }

/// One-time code input with a single editor or individually addressable digits.
class ArcaneOtpInput extends StatefulWidget {
  final int length;
  final void Function(String)? onComplete;
  final void Function(String)? onChanged;
  final String? value;
  final bool obscure;
  final OtpInputSize size;
  final bool disabled;
  final String? error;
  final String? label;
  final String? separator;
  final int? separatorPosition;

  final List<String> digits;
  final bool _indexed;
  final void Function(int index, String value)? onInput;

  /// The proposed list after a single edit or paste, with empty positions
  /// preserved. This immutable snapshot follows [onInput] when both are set.
  final ValueChanged<List<String>>? onDigitsChanged;
  bool get readOnly => _indexed && onInput == null && onDigitsChanged == null;

  /// Display individually editable positions, including gaps. A parent
  /// rebuild supplies the authoritative list. A paste reports all its
  /// digits in one [onInput] call at the original zero-based position.
  const ArcaneOtpInput.indexed({
    this.length = 6,
    this.digits = const [],
    this.onInput,
    this.onDigitsChanged,
    this.obscure = false,
    this.size = OtpInputSize.md,
    this.disabled = false,
    this.error,
    this.label,
    this.separator,
    this.separatorPosition,
    super.key,
  }) : assert(length > 0),
       _indexed = true,
       value = null,
       onChanged = null,
       onComplete = null;

  const ArcaneOtpInput({
    this.length = 6,
    this.onComplete,
    this.onChanged,
    this.value,
    this.obscure = false,
    this.size = OtpInputSize.md,
    this.disabled = false,
    this.error,
    this.label,
    this.separator,
    this.separatorPosition,
    super.key,
  }) : assert(length > 0),
       _indexed = false,
       digits = const [],
       onInput = null,
       onDigitsChanged = null;

  const ArcaneOtpInput.fourDigit({
    this.onComplete,
    this.onChanged,
    this.value,
    this.obscure = false,
    this.size = OtpInputSize.md,
    this.disabled = false,
    this.error,
    this.label,
    this.separator,
    this.separatorPosition,
    super.key,
  }) : length = 4,
       _indexed = false,
       digits = const [],
       onInput = null,
       onDigitsChanged = null;

  const ArcaneOtpInput.sixDigit({
    this.onComplete,
    this.onChanged,
    this.value,
    this.obscure = false,
    this.size = OtpInputSize.md,
    this.disabled = false,
    this.error,
    this.label,
    this.separator,
    this.separatorPosition,
    super.key,
  }) : length = 6,
       _indexed = false,
       digits = const [],
       onInput = null,
       onDigitsChanged = null;

  @override
  State<ArcaneOtpInput> createState() => _ArcaneOtpInputState();
}

class _ArcaneOtpInputState extends State<ArcaneOtpInput> {
  late String digits;
  List<String> slots = const [];

  void reset() {
    digits = OtpField.normalize(widget.value ?? '', widget.length);
    final source = widget._indexed ? widget.digits : digits.split('');
    slots = List.generate(
      widget.length,
      (i) => i < source.length ? OtpField.normalize(source[i], 1) : '',
    );
  }

  @override
  void initState() {
    super.initState();
    reset();
  }

  @override
  void didUpdateWidget(ArcaneOtpInput oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget._indexed ||
        oldWidget._indexed ||
        oldWidget.length != widget.length ||
        // The code a parent hands back keeps the gaps it was reported from.
        oldWidget.value != widget.value &&
            OtpField.normalize(widget.value ?? '', widget.length) != digits) {
      reset();
    }
  }

  void update(String raw) {
    if (!mounted || widget._indexed) return;
    final next = OtpField.normalize(raw, widget.length);
    if (widget.disabled || next == digits) return;
    final complete = next.length == widget.length ? widget.onComplete : null;
    setState(() {
      digits = next;
      slots = [
        for (var i = 0; i < widget.length; i++) i < next.length ? next[i] : '',
      ];
    });
    widget.onChanged?.call(next);
    complete?.call(next);
  }

  OtpEdit? edit(ArcaneOtpInput owner, int index, String raw) {
    if (!mounted ||
        !identical(widget, owner) ||
        owner.disabled ||
        owner.readOnly ||
        index < 0 ||
        index >= slots.length) {
      return null;
    }
    final input = raw.replaceAll(RegExp('[^0-9]'), '');
    final next = List.of(slots);
    final start = input.length >= next.length ? 0 : index;
    if (input.length > 1) {
      // A partial paste replaces the suffix. A full code starts at zero
      // even if the user had a later position selected.
      for (var i = start; i < next.length; i++) {
        next[i] = i - start < input.length ? input[i - start] : '';
      }
    } else {
      next[index] = input;
    }
    final code = next.join();
    final changed = !owner._indexed && code != digits;
    setState(() {
      slots = next;
      if (!owner._indexed) digits = code;
    });
    owner.onInput?.call(index, input);
    owner.onDigitsChanged?.call(List.unmodifiable(next));
    if (changed) {
      owner.onChanged?.call(code);
      if (code.length == owner.length) owner.onComplete?.call(code);
    }
    return (
      value: next[index],
      focus: input.isEmpty
          ? null
          : (start + input.length).clamp(0, next.length - 1),
    );
  }

  @override
  Widget build(BuildContext context) {
    final owner = widget;
    return ArcaneFieldScope.bind(
      context,
      owner,
      // Neubrutalism and NeuComic print every code in a row of slots.
      !owner._indexed &&
              !Skin.slabs(context.theme) &&
              context.theme.controls.buttonStyle != ButtonStyleId.neucomic
          ? OtpField(owner, digits, update)
          : OtpSlots._(
              owner,
              List.unmodifiable(slots),
              (i, raw) => edit(owner, i, raw),
            ),
    );
  }
}

/// The originating editor must replace pasted text even when its own
/// digit did not change. Other positions update during the shared rebuild.
typedef OtpEdit = ({String value, int? focus});

class OtpSlots extends Widget {
  final ArcaneOtpInput config;
  final List<String> values;
  final OtpEdit? Function(int index, String raw) edit;
  const OtpSlots._(this.config, this.values, this.edit);

  /// A plain code splits in the middle unless it says where.
  int? get separatorPosition =>
      config.separatorPosition ?? (config._indexed ? null : config.length ~/ 2);
  String name(int i, String? label) =>
      '${config.label ?? label ?? "Verification code"}, digit ${i + 1} of ${values.length}';
}

/// Hosts render a single native text control. Grouping is a formatting hint
/// only, so callbacks, selection and autofill always operate on plain digits.
class OtpField extends TextInput {
  final int length;
  OtpField(ArcaneOtpInput config, String digits, ValueChanged<String> change)
    : length = config.length,
      super(
        label: config.label ?? 'Verification code',
        type: config.obscure ? TextInputType.password : TextInputType.tel,
        error: config.error,
        disabled: config.disabled,
        value: digits,
        size: ComponentSize.values.byName(config.size.name),
        placeholder: hint(config),
        onChanged: change,
      );

  static String normalize(String raw, int length) {
    final digits = raw.replaceAll(RegExp('[^0-9]'), '');
    return digits.length <= length ? digits : digits.substring(0, length);
  }

  static String hint(ArcaneOtpInput config) {
    final split = config.separatorPosition ?? config.length ~/ 2;
    return [
      for (var i = 0; i < config.length; i++) ...[
        if (i > 0 && i == split && config.separator != null) config.separator!,
        '•',
      ],
    ].join();
  }
}
