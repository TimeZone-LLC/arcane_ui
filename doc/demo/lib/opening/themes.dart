part of '../opening.dart';

class _Themes extends StatefulWidget {
  const _Themes();

  @override
  State<_Themes> createState() => _ThemesState();
}

class _ThemesState extends State<_Themes> {
  static const List<ArcaneTheme> _presets = ArcaneTheme.presets;

  ArcaneTheme? _site;
  late int _index;
  bool? _dark;

  /// Opens on the theme of the guide and follows when the reader switches it.
  @override
  void didChangeDependencies() {
    final ArcaneTheme site = ArcaneThemeProvider.of(context)!.theme;
    if (site == _site) return;
    _site = site;
    _index = _presets.indexOf(site);
  }

  void _open(int index) => setState(() => _index = index % _presets.length);

  @override
  Widget build(BuildContext context) {
    final SystemAppearance system = context.systemAppearance;
    final bool dark = _dark ?? context.brightness == Brightness.dark;
    final ArcaneTheme preset = _presets[_index];
    final FontConfig fonts = preset.typefaces;
    return _Panels(
      _Panel(<Widget>[
        ArcaneToggleGroup(
          ariaLabel: 'Presets',
          variant: ToggleGroupVariant.outline,
          value: '$_index',
          items: <ToggleGroupItem>[
            for (final (int index, ArcaneTheme entry) in _presets.indexed)
              ToggleGroupItem(
                value: '$index',
                child: _Swatch(
                  entry.name,
                  (dark ? entry.darkColors : entry.colors).accent,
                ),
              ),
          ],
          onChanged: (String? index) {
            if (index != null) _open(int.parse(index));
          },
        ),
      ]),
      ArcaneThemeProvider(
        theme: preset,
        brightness: dark ? Brightness.dark : Brightness.light,
        highContrast: system.highContrast,
        reduceMotion: system.reduceMotion,
        child: _Panel(<Widget>[
          Text.heading3(preset.name),
          _Facts(<String, Widget>{
            'Headings': Text.label(fonts.headingOrSans),
            'Controls': Text.label(fonts.controlOrSans),
            'Corners': Text.label('${preset.radius.round()} px'),
          }),
          Row(
            spacing: 16,
            children: <Widget>[
              Button(label: 'Next preset', onPressed: () => _open(_index + 1)),
              ArcaneToggleSwitch(
                label: 'Dark',
                value: dark,
                onChanged: (bool on) => setState(() => _dark = on),
              ),
            ],
          ),
        ]),
      ),
    );
  }
}

class _Swatch extends StatelessWidget {
  final String name;
  final int color;
  const _Swatch(this.name, this.color);

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    spacing: 6,
    children: <Widget>[
      Container(
        width: 12,
        height: 12,
        decoration: BoxDecoration(color: Color(color), borderRadius: Radius.sm),
      ),
      Text(
        name,
        role: TextRole.inline,
        size: FontSize.sm,
        weight: FontWeight.w500,
      ),
    ],
  );
}
