# Arcane UI guide builder

Each package owns its guide in `doc/guide.md`. Start with `## Getting started`. Use level two headings for navigation, level three headings for subsections, and fenced examples with a language such as `dart`, `sh` or `yaml`. The core guide includes one `[DEMO]` paragraph for the reading list and one `[GALLERY]` paragraph for the component gallery. The builder adds the same gallery to the end of the Themes guide.

A push to `main` that changes the guide, workflow or package manifest deploys that package through GitHub Pages. Each companion workflow pins the shared builder to a commit in the core repository. To adopt a newer design there, change the checkout ref in its `.github/workflows/pages.yml`. All guides link to sibling sites by path. The search dialog fetches each site's public `search.json` on first use.

All seven sites share an origin, so the browser remembers the theme and the light or dark mode across guides. Arcane is the default and the only theme without JavaScript.

## Themes

A theme is a pair of files in `assets/themes`, named after its storage key.

- `<key>.css` holds the whole look. The page loads the active theme's sheet only, and fetches another when the reader chooses it.
- `<key>.json` holds the menu name, the two swatch colors, the font file to preload, the font families to wait for before a switch, and the colors for the pixel art. Bold and italic files that the guides use are listed as CSS fonts in `cuts`, since text that changes its width after the switch moves the page. The order of the 14 art colors is documented in `scenery.py`. Without an `art` entry the theme keeps each guide's own colors.

`assets/style.css` contains structure, accessibility and default tokens in one cascade layer. Rules in a theme file are outside the layer, so they win at any specificity and never need `!important`. A sheet stays in the page after a switch. The build therefore rejects any selector that does not start with `[data-theme=<key>]`, and any `@keyframes` or `@property` name that does not start with the key.

```css
[data-theme=arcane]{
  --page:#fefeff;
  &[data-mode=dark]{--page:#14131c}
  .hero{border-radius:1rem}
}
```

The tokens at the top of `style.css` cover colors, type, sizes, focus, selection, scrollbars, code, tables, quotes and icon strokes. Icons are `span.icon.icon-<name>` around an inline SVG. A theme can hide the SVG and paint the span.

The shell is a grid with named lines, so a theme can move any part of the page without changing the reading order:

- Columns are `full`, `rail` and `page`.
- Rows are `titlebar`, `masthead`, `menubar`, `lead`, `body`, `trail`, `colophon` and `statusbar`.
- `lead` and `trail` are empty until `.page` uses a subgrid to put the hero above the rail or the pager below it.
- `.titlebar`, `.menubar` and `.statusbar` are hidden bars for decoration. Each has the slots `.slot-guide`, `.slot-section`, `.slot-package` and `.slot-end`. The section slot follows the reader.
- `.launcher` is a hidden start menu for a taskbar. It holds the guide links, the API reference and search.

A table is the container `table`. In a narrow one a long name in the first column wraps after punctuation or before a capital inside it, and a table of three or more columns stacks its rows. Every cell has its column name in `data-label` for that. A theme styles the stacked rows in `@container table (width<29rem)`.

A name of 29 characters or more in running text, or of 17 in the sentence of a table cell, sits in a `.name` with the punctuation after it. On a phone or in a narrow table it moves whole to the next line. `site.js` marks one that no line can hold with `.wide`, and that one stays in its sentence and wraps there.

While a dialog is open, also one of an example, the root element has `data-held` and the page does not scroll.

Keep the document as the scrolling element. If a theme changes the height of the masthead, set `--head`. The section tracker and heading links read it through `scroll-padding-top`.

Two more hooks stay hidden until a theme displays them:

- `.open-guides` lists the guides opened in this browser tab as documents. `site.js` keeps the list, and a close button appears from the second guide on.
- `.rail-tabs` holds two buttons that set `data-show` on `.rail` to `guides` or `toc`, so a theme can show one list at a time.

Three custom properties connect a theme sheet with `site.js`:

- Set `--columns:2` on the root element to split each `.section-body` that has code, tables or examples. They go to `::part(source)` and the text to `::part(text)`, in the same document order. Select these sections with `.section-body[data-split]`. A media query can switch it on and off.
- Set `--after-hero` to `rail` or `toc` where the hero stands above that part. The hero then precedes it in the document too, so that Tab follows the page from top to bottom.
- `--example` is the height of the example in `.hero-demo`, for a theme that shows it in a pane of fixed size.

Ascii draws the pixel art as text. `characters.py` writes the glyphs to `art/ascii.css`, which the sheet imports, and one pixel of color per glyph to `art/ascii.png` and `art/ascii-dark.png`.

To add a theme, create both files, add the key to `THEMES` in `build.py`, and map it to a preset in `doc/demo/lib/themes.dart`.

## Fonts

`assets/fonts/fonts.css` declares every face. The browser downloads a face when the active theme uses it. Put new WOFF2 files in the same folder, declare them there, and add the license to `NOTICES.txt`. Theme files cannot contain `@font-face`.

## Live examples

`demo.html` and `gallery.html` load `demo.js` and `gallery.js`, compiled from `main.dart` and `gallery_main.dart` in `doc/demo`. They share `frame.css` and `frame.js`. The guide sends each frame the theme and mode, and each frame reports its height so that it never scrolls on its own. While a dialog is open, `frame.js` fits the frame to the visible part of the page.

The gallery opens one group of components at a time and keeps the choice in the address of the guide, for example `?section=fields#component-gallery`. On its own, `gallery.html?section=all` puts every group on one page and `?section=fields-text` shows a single specimen.

`.hero-demo` is an empty, hidden slot after the hero artwork. When a theme displays it, `site.js` fills it with the example that belongs to the guide, such as `demo.html?opening=arcane_ui_cli`. The examples live in `doc/demo/lib/opening`. Themes that keep it hidden never load the example there, and a switch to one of them removes it. Reserve its height in the theme.

## Preview locally

From the core repository root with Python 3.12 and Dart 3.13.7, use a directory outside the checkout for build output.

```sh
work="$(mktemp -d)"
python3 -m venv "$work/env"
"$work/env/bin/python" -m pip install -r doc/site/requirements.txt
"$work/env/bin/python" doc/site/build.py . "$work/www/arcane_ui"
(cd doc/demo && dart pub get \
  && dart compile js -O2 main.dart -o "$work/www/arcane_ui/demo.js" \
  && dart compile js -O2 gallery_main.dart -o "$work/www/arcane_ui/gallery.js")
for repo in ../arcane_ui_*; do
  if [ -f "$repo/doc/guide.md" ]; then
    "$work/env/bin/python" doc/site/build.py "$repo" "$work/www/$(basename "$repo")"
  fi
done
python3 -m http.server 19857 --bind 127.0.0.1 --directory "$work/www"
```

`"$work/env/bin/python" doc/site/build_test.py` checks how the builder rewrites names and flags.

Open <http://127.0.0.1:19857/arcane_ui/>. For cross-package navigation, search and the gallery on the Themes guide, keep the other package checkouts next to this repository. A single package can also be rendered by passing its checkout path and destination directory to the builder.

The illustrations are original pixel art for the guides. Font licenses are in `assets/fonts/NOTICES.txt`. The examples include the Arcane Jaspr adapter's Lucide font and its notices under `demo-font/`.
