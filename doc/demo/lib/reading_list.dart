import 'package:arcane_ui/arcane_ui.dart';

class ReadingList extends StatefulWidget {
  const ReadingList({super.key});

  @override
  State<ReadingList> createState() => _ReadingListState();
}

class _ReadingListState extends State<ReadingList> {
  int remaining = 3;

  @override
  Widget build(BuildContext context) => Column(
    spacing: 16,
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.center,
    children: [
      Text(remaining == 0 ? 'All caught up' : 'Unread chapters: $remaining'),
      Wrap(
        alignment: WrapAlignment.center,
        spacing: 12,
        runSpacing: 12,
        children: [
          Button(
            label: 'Mark as read',
            disabled: remaining == 0,
            onPressed: () => setState(() => remaining--),
          ),
          Button.outline(
            label: 'Reset',
            onPressed: () => setState(() => remaining = 3),
          ),
        ],
      ),
    ],
  );
}
