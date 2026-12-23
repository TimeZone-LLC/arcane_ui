import 'package:arcane_ui/arcane_ui.dart';
import 'package:test/test.dart';

import 'nested.dart';

void main() {
  final context = BuildContext(
    (_) => null,
    services: PlatformServices(),
    confirm: (_, _) async => false,
    notify: (_) {},
  );

  List<ProgressBar> bars(List<num> data, {Color? color}) {
    final chart = ArcaneChart(
      color: color,
      points: [
        for (final (i, value) in data.indexed)
          ArcaneChartPoint(label: 'Day $i', value: value),
      ],
    );
    return nested(
      chart.build(context),
      context,
    ).whereType<ProgressBar>().toList();
  }

  test('positive chart values scale to the peak and honor explicit colors', () {
    final result = bars([
      -.4,
      0,
      .1,
      .4,
      double.nan,
      double.infinity,
    ], color: const Color(0x80123456));
    expect(result.map((b) => b.value), [0, 0, .25, 1, 0, 0]);
    expect(result.map((b) => b.indicatorColor), everyElement(0x80123456));
    expect(result[2].label, 'Day 2');
    expect(bars([-3, 0]).map((b) => b.value), [0, 0]);
    expect(
      bars([1]).single.indicatorColor,
      ArcaneTheme.shadcn.colors.roles!.primary,
    );
    expect(bars([]), isEmpty);
  });

  test('ASCII waveform and meters use the chart width and their own caps', () {
    const chart = ArcaneChart(
      points: [
        ArcaneChartPoint(label: 'May', value: 12),
        ArcaneChartPoint(label: 'June', value: 18),
      ],
    );
    final theme = ArcaneTheme(
      'ascii',
      columns: ArcaneTheme.grid,
      controls: const ControlConfig(buttonStyle: ButtonStyleId.ascii),
      colors: Palette.fromSeed(const ThemeSeed(primary: 0xff2563eb)),
    );
    final ascii = BuildContext(
      (_) => Theme(data: theme, child: chart),
      services: PlatformServices(),
      confirm: (_, _) async => false,
      notify: (_) {},
    );
    final layout = chart.build(ascii) as LayoutBuilder;
    for (final (width, waveSize) in [
      (248.0, 13.392),
      (303.0, 16.362),
      (448.0, 21.6),
    ]) {
      final view =
          layout.builder(ascii, BoxConstraints(maxWidth: width)) as Collection;
      final wave = view.children.first as Collection;
      final row = view.children.last as Row;
      final meter = row.children[1] as Flexible;
      expect(
        (wave.children.single as Text).style!.fontSize,
        closeTo(waveSize, .001),
      );
      expect((row.children.first as Flexible).flex, 3);
      expect(meter.flex, 7);
      final bar = meter.child as ProgressBar;
      expect((bar.label, bar.value), ('June', 1));
    }
  });

  test('the name column of a chart holds its longest word', () {
    const String name = 'Frankenstein';
    const chart = ArcaneChart(
      points: [
        ArcaneChartPoint(label: name, value: 24),
        ArcaneChartPoint(label: 'Pride and Prejudice', value: 61),
      ],
    );
    for (final ArcaneTheme theme in ArcaneTheme.presets) {
      for (final double scale in <double>[1, 2]) {
        final BuildContext context = BuildContext(
          (_) => Theme(data: theme, child: chart),
          services: PlatformServices(),
          confirm: (_, _) async => false,
          notify: (_) {},
        );
        final Widget built = chart.build(context);
        final Widget view = built is LayoutBuilder
            ? built.builder(
                context,
                BoxConstraints(maxWidth: 288, textScale: scale),
              )
            : built;
        final Iterable<Widget> parts = nested(view, context);
        final ChartColumn column = parts.whereType<ChartColumn>().first;
        final double size = parts
            .whereType<Text>()
            .firstWhere((Text part) => part.data == name)
            .style!
            .fontSize!;
        expect(
          column.width! * scale,
          built is LayoutBuilder && scale > 1
              ? closeTo(134.4, .1)
              : greaterThanOrEqualTo(
                  name.length *
                      size *
                      switch (theme.controls.buttonStyle) {
                        ButtonStyleId.ascii || ButtonStyleId.minimalism => .6,
                        _ => .53,
                      },
                ),
          reason: theme.name,
        );
      }
    }
  });

  test('text area bounds are finite, nonnegative and ordered', () {
    expect(() => TextArea(minWidth: -1), throwsA(isA<AssertionError>()));
    expect(() => TextArea(maxWidth: 0), throwsA(isA<AssertionError>()));
    expect(
      () => TextArea(minHeight: 120, maxHeight: 80),
      throwsA(isA<AssertionError>()),
    );
    expect(
      () => TextArea(maxHeight: double.infinity),
      throwsA(isA<AssertionError>()),
    );
    expect(
      () => TextArea(minHeight: double.nan),
      throwsA(isA<AssertionError>()),
    );
    expect(const TextArea(minWidth: 0, maxWidth: 180).maxWidth, 180);
  });

  test(
    'explicit control identifiers also drive the enclosing field labels',
    () {
      for (final (input, id) in const <(Widget, String)>[
        (TextInput(id: 'name'), 'name'),
        (TextArea(id: 'memo'), 'memo'),
        (ArcaneSelect(id: 'menu', options: []), 'menu'),
      ]) {
        final scope = ArcaneFormField(
          controlId: 'fallback',
          children: [
            const ArcaneFieldLabel('Field'),
            ArcaneFieldContent(children: [input]),
            const ArcaneFieldDescription('Help'),
          ],
        ).scope('generated');
        expect(scope.controlId, id);
        expect(scope.describedByIds, ['$id-description']);
      }
    },
  );
}
