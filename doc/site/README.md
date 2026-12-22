# Arcane UI guide builder

Each package owns its guide in `doc/guide.md`. Start with `## Getting started`. Use level two headings for navigation, level three headings for subsections, and fenced examples with a language such as `dart`, `sh` or `yaml`. The core guide includes a single `[DEMO]` paragraph. The builder reads the embedded example and its source from the same Dart widget.

A push to `main` that changes the guide, workflow or package manifest deploys that package through GitHub Pages. Each companion workflow pins the shared builder to a commit in the core repository. To adopt a newer design there, change the checkout ref in its `.github/workflows/pages.yml`. All guides link to sibling sites by path. The search dialog fetches each site's public `search.json` on first use.

The palette button changes the guide and its live example. All seven sites share the same origin, so the browser remembers the theme and light or dark mode across guides. Arcane is the default and uses ShadCN in the example. Inter stays consistent across presets. Code uses the system monospace font.

To add a preset, use its lowercase name without spaces in `THEMES` in `build.py`, add the artwork palettes in `scenery.py`, and define both modes in `assets/themes.css`. Include the matching Dart preset in `doc/demo/main.dart`.

## Preview locally

From the core repository root with Python 3.12 and Dart 3.13.7, use a directory outside the checkout for build output.

```sh
work="$(mktemp -d)"
python3 -m venv "$work/env"
"$work/env/bin/python" -m pip install -r doc/site/requirements.txt
"$work/env/bin/python" doc/site/build.py . "$work/www/arcane_ui"
(cd doc/demo && dart pub get && dart compile js -O2 main.dart -o "$work/www/arcane_ui/demo.js")
for repo in ../arcane_ui_*; do
  if [ -f "$repo/doc/guide.md" ]; then
    "$work/env/bin/python" doc/site/build.py "$repo" "$work/www/$(basename "$repo")"
  fi
done
python3 -m http.server 19857 --bind 127.0.0.1 --directory "$work/www"
```

Open <http://127.0.0.1:19857/arcane_ui/>. For cross-package navigation and search, keep the other package checkouts next to this repository. A single package can also be rendered by passing its checkout path and destination directory to the builder.

The illustrations are original pixel art for the guides. Inter ships with its SIL Open Font License in `assets/`. The demo includes the Arcane Jaspr adapter's Lucide font and its notices under `demo-font/`.
