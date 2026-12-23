/// An arrow that opens [label] on the way back, or ends it on the way on.
/// Text layout turns angle marks on a right-to-left page, but not arrows.
({String lead, String text, String tail}) printedArrows(String label) {
  final String lead = label.startsWith('←') ? '←' : '';
  final String tail = label.endsWith('→') ? '→' : '';
  return (
    lead: lead,
    text: label.substring(lead.length, label.length - tail.length),
    tail: tail,
  );
}

/// [label] as it is set on a right-to-left page.
String turnArrows(String label) {
  final (:String lead, :String text, :String tail) = printedArrows(label);
  return '${lead.isEmpty ? '' : '→'}$text${tail.isEmpty ? '' : '←'}';
}
