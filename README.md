# arcane_ui

Shared Dart widgets, lifecycle, layouts, navigation and Ascii scenes for Arcane applications using Flutter and Jaspr.

[Guide](https://timezone-llc.github.io/arcane_ui/) · [API reference](https://pub.dev/documentation/arcane_ui/latest/) · [pub.dev](https://pub.dev/packages/arcane_ui)

Build screens from `StatelessWidget` or `StatefulWidget`. Keep a stable `ValueKey` on each editable record. Use `LayoutBuilder` for local width decisions and `ResponsiveGrid` for columns. Import this package in the shared app and choose an adapter in each host.

Version 0.6.1 targets Dart 3.13. Use the same version of every Arcane UI package across the shared app and hosts. The 0.1.0 preview ran under Wine as a cross-compiled Windows x64 build. Version 0.6.1 has not been tested on Windows or on a physical phone.

## Development

Each package has its own repository. A checkout resolves companion packages from pub.dev.

| Package | Purpose |
| --- | --- |
| [arcane_ui_theme](https://github.com/TimeZone-LLC/arcane_ui_theme) | Theme tokens, color, and responsive layout |
| [arcane_ui_platform](https://github.com/TimeZone-LLC/arcane_ui_platform) | Platform service contracts |
| [arcane_ui_jaspr](https://github.com/TimeZone-LLC/arcane_ui_jaspr) | Web rendering |
| [arcane_ui_flutter](https://github.com/TimeZone-LLC/arcane_ui_flutter) | Flutter rendering |
| [arcane_ui_test](https://github.com/TimeZone-LLC/arcane_ui_test) | Shared testing tools |
| [arcane_ui_cli](https://github.com/TimeZone-LLC/arcane_ui_cli) | Project creation, builds, and migration |

To start an app from the command line, install Dart and Flutter and run

```sh
dart pub global activate jaspr_cli 0.23.5
dart pub global activate arcane_ui_cli 0.6.1
arcane create my_app
```

Run the package checks from this directory.

```sh
dart pub get
dart analyze
dart test
```
