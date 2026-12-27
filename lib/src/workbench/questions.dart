import 'dart:async';

import 'package:arcane_ui/src/overlay.dart';
import 'package:arcane_ui/src/page_window.dart';
import 'package:arcane_ui/src/runtime.dart';
import 'package:arcane_ui/src/widgets.dart';
import 'package:arcane_ui_theme/arcane_ui_theme.dart';

/// What a person has answered to a [WorkQuestion].
enum WorkAnswer { main, other, cancel }

/// A question that has to be answered before anything goes on.
class WorkQuestion {
  /// The question itself, such as `Delete lobby.json?`.
  final String title;

  /// A sentence for what the title cannot say, such as what is lost.
  final String? text;

  /// What the answers do, such as `Delete` or `Save`, and never just `Yes`.
  final String main;
  final String? other;
  final String cancel;

  /// Whether [main] destroys something. It turns red, and the focus starts on
  /// [cancel].
  final bool destructive;
  const WorkQuestion(
    this.title, {
    this.text,
    required this.main,
    this.other,
    this.cancel = 'Cancel',
    this.destructive = false,
  });
}

/// Asks the questions of a page one after the other. Keep one of these for the
/// page and show it with a [WorkQuestionDialog].
class WorkQuestions {
  final List<(WorkQuestion, Completer<WorkAnswer>)> _waiting = [];
  final Set<VoidCallback> _listeners = {};

  /// The one on screen.
  WorkQuestion? get current => _waiting.firstOrNull?.$1;

  /// Shows a question and waits for the answer. The Escape key and a press
  /// beside the dialog are [WorkAnswer.cancel].
  Future<WorkAnswer> ask(WorkQuestion question) {
    final Completer<WorkAnswer> answer = Completer<WorkAnswer>();
    _waiting.add((question, answer));
    if (_waiting.length == 1) _tell();
    return answer.future;
  }

  void answer(WorkAnswer answer) {
    if (_waiting.isEmpty) return;
    final Completer<WorkAnswer> done = _waiting.removeAt(0).$2;
    _tell();
    done.complete(answer);
  }

  VoidCallback follow(VoidCallback onChange) {
    _listeners.add(onChange);
    return () => _listeners.remove(onChange);
  }

  void _tell() {
    for (final VoidCallback listener in _listeners.toList()) {
      listener();
    }
  }

  /// Cancels every question that still waits.
  void dispose() {
    while (_waiting.isNotEmpty) {
      answer(WorkAnswer.cancel);
    }
    _listeners.clear();
  }
}

/// Shows what [questions] asks. It goes into [WorkPage.overlays], after the
/// toasts.
class WorkQuestionDialog extends StatefulWidget {
  final WorkQuestions questions;
  const WorkQuestionDialog(this.questions, {super.key});

  @override
  State<WorkQuestionDialog> createState() => _WorkQuestionDialogState();
}

class _WorkQuestionDialogState extends State<WorkQuestionDialog> {
  static const String _mainId = 'work-question-main';
  static const String _cancelId = 'work-question-cancel';
  late VoidCallback _stop;
  Object? _focused;

  @override
  void initState() => _stop = widget.questions.follow(_onChange);

  @override
  void didUpdateWidget(WorkQuestionDialog oldWidget) {
    if (oldWidget.questions == widget.questions) return;
    _stop();
    _stop = widget.questions.follow(_onChange);
  }

  @override
  void dispose() => _stop();

  void _onChange() {
    if (mounted) setState(() {});
  }

  /// The first key goes to the answer that does no harm.
  void _enter(WorkQuestion question, Object asked) {
    if (asked == _focused) return;
    _focused = asked;
    final PageWindow window = PageWindow.of(context);
    window.afterBuild(() {
      if (!mounted) return;
      window.focus(question.destructive ? _cancelId : _mainId);
    });
  }

  @override
  Widget build(BuildContext context) {
    if (widget.questions._waiting.isEmpty) return const SizedBox.shrink();
    final (WorkQuestion question, Object asked) =
        widget.questions._waiting.first;
    _enter(question, asked);
    void answer(WorkAnswer answer) => widget.questions.answer(answer);
    return ArcaneDialog(
      // Asked twice, the same question is another dialog.
      key: ValueKey<Object>(asked),
      isOpen: true,
      alert: true,
      title: question.title,
      showCloseButton: false,
      onClose: () => answer(WorkAnswer.cancel),
      child: switch (question.text) {
        final String text => Text(text),
        null => null,
      },
      actions: [
        Button.outline(
          id: _cancelId,
          label: question.cancel,
          onPressed: () => answer(WorkAnswer.cancel),
        ),
        if (question.other case final String other)
          Button.outline(
            label: other,
            onPressed: () => answer(WorkAnswer.other),
          ),
        Button(
          id: _mainId,
          label: question.main,
          variant: question.destructive
              ? ButtonVariant.destructive
              : ButtonVariant.primary,
          onPressed: () => answer(WorkAnswer.main),
        ),
      ],
    );
  }
}
