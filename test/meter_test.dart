import 'package:arcane_ui/arcane_ui.dart';
import 'package:arcane_ui/meter_face.dart';
import 'package:arcane_ui/src/text_width.dart';
import 'package:test/test.dart';

void main() {
  test('a small Neubrutalism ring leaves room for its label', () {
    (double, double, double) type(ArcaneCircularProgress ring) {
      final MeterFace face = MeterFace.circle(ArcaneTheme.neubrutalism, ring)!;
      return (face.ringStroke(ring), face.percentSize, face.labelSize);
    }

    expect(
      type(const ArcaneCircularProgress(value: .5, size: 80, label: 'Read')),
      (14, 18, 12),
    );
    // Without a label the figure has the opening to itself.
    expect(type(const ArcaneCircularProgress(value: 1, size: 64)), (
      14,
      18,
      12,
    ));
    for (final double size in <double>[56, 64, 72, 80, 96, 120]) {
      for (final double value in <double>[.05, .5, 1]) {
        final ArcaneCircularProgress ring = ArcaneCircularProgress(
          value: value,
          size: size,
          label: 'Read',
        );
        final (double stroke, double percent, double label) = type(ring);
        final double opening = size - 2 * stroke;
        expect(
          percent * 1.2 + 2 + label * 1.2,
          lessThan(opening * .86),
          reason: '$size $value',
        );
        expect(
          textWidth(
            ring.percentage,
            TextStyle(fontFamily: 'Space Grotesk', fontSize: percent),
          ),
          lessThan(opening * .9),
          reason: '$size $value',
        );
        expect(label, greaterThanOrEqualTo(10), reason: '$size $value');
      }
    }
  });
}
