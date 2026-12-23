"""Render one package's guide, search index and static assets."""
from hashlib import sha256
from html import escape, unescape
from itertools import cycle
import json
from pathlib import Path
import re
import shutil
from string import Template
import sys
import markdown
from characters import render_characters
from scenery import render_scenery
from pygments import highlight
from pygments.formatters import HtmlFormatter
from pygments.lexers import get_lexer_by_name

HERE = Path(__file__).resolve().parent
CORE = 'arcane_ui'
# Guide label, page title, introduction and the two sky colors in the artwork.
GUIDES = {
    CORE: ('Core framework', 'Arcane UI', 'Build shared Dart screens for the web with Jaspr and for desktop and mobile with Flutter.', '#efecff', '#212039'),
    'arcane_ui_cli': ('Command line', 'Arcane CLI', 'Create a project, run multiple hosts, check your themes and migrate an existing app.', '#edf3fe', '#212c38'),
    'arcane_ui_jaspr': ('Jaspr for web', 'Jaspr', 'Render shared widgets as HTML, then bring them to life in the browser with Dart.', '#edf8fe', '#213338'),
    'arcane_ui_flutter': ('Flutter for native', 'Flutter', 'Mount a shared screen in Flutter and connect it to native controls, storage and deep links.', '#f3edfe', '#262138'),
    'arcane_ui_theme': ('Themes', 'Themes', 'Choose a preset or design a palette that adapts to screen size, contrast and motion preferences.', '#feedfa', '#382134'),
    'arcane_ui_platform': ('Platform services', 'Platform', 'Connect shared widgets to files, protected storage and the lifecycle of each host.', '#edfefa', '#213830'),
    'arcane_ui_test': ('Testing', 'Testing', 'Exercise shared behavior, simulate unavailable services and measure frame timing.', '#fbedfe', '#312138'),
}
# Closes the Themes guide, whose Markdown lives in the theme package.
THEMES_GALLERY = '''

## Component gallery

Change the theme and mode in the header to compare the presets on the same components.

[GALLERY]
'''
# Stable storage keys in menu order. Each has a .css and a .json in assets/themes.
THEMES = ('arcane', 'studio', 'shadcn', 'ascii', 'minimalism', 'neon',
          'neubrutalism', 'neucomic', 'win95', 'knowledgebase')
ICONS = {
    'palette': 'M12 2a10 10 0 1 0 0 20c3 0 3-3 1.8-4.3S13 14 15.7 14H18c2.5 0 4-1.8 4-4C22 6 17.5 2 12 2ZM6.6 11h.1M10 7h.1m5 .5h.1',
    'chevron': 'M6 9l6 6 6-6',
    'core': 'M3 5h7l2 2 2-2h7v15h-7l-2 1-2-1H3ZM12 7v14',
    'cli': 'M4 4h16v16H4ZM7 9l3 3-3 3m6 0h4',
    'jaspr': 'M3 4h18v16H3ZM3 9h18M6 6.5h.1M9 6.5h.1',
    'flutter': 'M3 4h12v8M3 4v12h7m-4 4h4M8 16v4m5-12h8v13h-8Zm3 10h2',
    'theme': 'M4 3h6v15a3 3 0 1 1-6 0ZM10 10l6-6 4 4L9 20m4-5h8v6H7m0-4v1',
    'platform': 'M3 7l9-5 9 5-9 5ZM3 12l9 5 9-5M3 17l9 5 9-5',
    'test': 'M8 3h8M10 3v7L4 20q0 1 1 1h14q1 0 1-1l-6-10V3M8 14h8',
    'arrow': 'M4 12h16m-6-6 6 6-6 6',
    'back': 'M20 12H4m6-6-6 6 6 6',
    'out': 'M5 19 18 6M7 6h11v11',
    'menu': 'M3 6h18M3 12h18M3 18h18',
    'search': 'M17 10a7 7 0 1 1-14 0 7 7 0 0 1 14 0Zm-2 5 6 6',
    'moon': 'M21 14A9.3 9.3 0 0 1 10 3 9 9 0 1 0 21 14Z',
    'sun': 'M17 12a5 5 0 1 1-10 0 5 5 0 1 1 10 0ZM12 1v2m0 18v2M1 12h2m18 0h2M4 4l1.5 1.5m13 13L20 20M4 20l1.5-1.5m13-13L20 4',
    'close': 'M5 5l14 14M5 19 19 5',
    'copy': 'M8 8h12v13H8ZM4 16H3V3h12v1',
    'check': 'M4 12l5 5L20 6',
    'up': 'M12 20V4M5 11l7-7 7 7',
    'github': 'M12 .7a11.6 11.6 0 0 0-3.67 22.6c.58.11.8-.25.8-.56v-2.18c-3.24.7-3.92-1.38-3.92-1.38-.53-1.35-1.3-1.7-1.3-1.7-1.05-.72.08-.7.08-.7 1.16.08 1.78 1.2 1.78 1.2 1.04 1.78 2.72 1.27 3.38.97.1-.75.4-1.26.74-1.55-2.59-.3-5.3-1.3-5.3-5.76 0-1.27.45-2.31 1.2-3.13-.12-.3-.52-1.48.12-3.09 0 0 .98-.31 3.2 1.2a11.3 11.3 0 0 1 5.82 0c2.22-1.51 3.2-1.2 3.2-1.2.64 1.61.24 2.79.12 3.09.75.82 1.2 1.86 1.2 3.13 0 4.47-2.72 5.46-5.31 5.75.42.37.79 1.08.79 2.18v3.17c0 .31.21.68.8.56A11.6 11.6 0 0 0 12 .7Z',
}


def icon(key):
    return (f'<span class="icon icon-{key}" aria-hidden="true"><svg viewBox="0 0 24 24">'
            f'<path d="{ICONS[key]}"/></svg></span>')


def guide_icon(name):
    return icon('core' if name == CORE else name.removeprefix('arcane_ui_'))


def versioned(out, path):
    """Tie a cached asset to the page that was built with it."""
    return f'{path}?v={sha256((out / path).read_bytes()).hexdigest()[:8]}'


def check_scope(key, css):
    """Reject rules that would reach another theme.

    A sheet stays in the page after the reader switches away from it.
    """
    scope = re.compile(rf'(:root)?\[data-theme={key}\]')
    css = re.sub(r'/\*.*?\*/', '', css, flags=re.S)
    css = re.sub(r'"[^"]*"|\'[^\']*\'', lambda m: re.sub(r'[{};,]', '', m[0][1:-1]), css)
    blocks = []
    for prelude, brace in re.findall(r'([^{};]*)([{};])', css):
        prelude = prelude.strip()
        if brace == '}':
            blocks.pop()
        elif brace == '{':
            group = prelude.startswith(('@media', '@supports', '@container'))
            if all(blocks) and not group:
                named = re.fullmatch(r'@(?:keyframes|property) (?:--)?([\w-]+)', prelude)
                parts = re.split(r',(?![^()]*\))', prelude)
                if not (named and named[1].startswith(key)) and not (
                        all(scope.match(part.strip()) for part in parts)):
                    raise ValueError(f'{key}.css: start "{prelude}" with [data-theme={key}]')
            blocks.append(group)


def load_themes():
    themes = {}
    for key in THEMES:
        themes[key] = json.loads((HERE / f'assets/themes/{key}.json').read_text())
        check_scope(key, (HERE / f'assets/themes/{key}.css').read_text())
        if not (HERE / 'assets/fonts' / themes[key]['preload']).is_file():
            raise ValueError(f'{key}.json: preload must name a file in assets/fonts')
    return themes


def frame(kind, title, body, action=''):
    return (f'<figure class="frame frame-{kind}"><figcaption class="frame-bar">'
            f'<span class="frame-title">{title}</span>{action}</figcaption>'
            f'<div class="frame-body">{body}</div></figure>')


def code_block(lang, source):
    label = escape({'sh': 'Terminal', 'dart': 'Dart', 'yaml': 'YAML', 'css': 'CSS'}.get(lang, lang))
    code = highlight(source.rstrip(), get_lexer_by_name(lang), HtmlFormatter(nowrap=True)).rstrip()
    # The shell lexer ends a version number at its first dot.
    code = re.sub(r'<span class="m">(\d+)</span>((?:\.\d+)+[\w.+-]*)', r'<span class="m">\1\2</span>', code)
    lines = '\n'.join(f'<span class="line">{line}</span>' for line in code.split('\n'))
    return frame(f'code lang-{lang}', label,
                 f'<pre tabindex="0" aria-label="{label} code"><code>{lines}</code></pre>',
                 f'<button type="button" class="copy" aria-label="Copy {label} code">'
                 f'{icon("copy")}<span class="label">Copy</span></button>')


def live_example(key, title, src, height):
    return frame(f'live live-{key}', title, f'<iframe title="{title}, rendered by Arcane UI" src="{src}" '
                 f'loading="lazy" height="{height}"></iframe>')


def reading_list(out):
    code = (HERE.parent / 'demo/lib/reading_list.dart').read_text()
    return (live_example('list', 'Reading list', versioned(out, 'demo.html'), 200)
            + '<details class="source"><summary>ReadingList source</summary>'
            + code_block('dart', code) + '</details>')


def gallery(out, name):
    # Every other guide borrows the gallery compiled for the core site.
    src = versioned(out, 'gallery.html') if name == CORE else f'../{CORE}/gallery.html'
    return live_example('gallery', 'Components', src, 1900)


def copy_frames(out):
    fonts = out / 'packages/arcane_ui_jaspr/fonts'
    for folder in ('assets/fonts', 'demo-font'):
        shutil.copytree(HERE / folder, fonts, dirs_exist_ok=True,
                        ignore=shutil.ignore_patterns('*.css'))
    for name in ('demo.html', 'gallery.html', 'frame.css', 'frame.js'):
        shutil.copy(HERE / name, out)


def label_cells(table):
    """Name each cell's column, for themes that stack the rows of a narrow table."""
    names = cycle(escape(plain_text(name)) for name in re.findall(r'<th[^>]*>(.*?)</th>', table))
    return re.sub('<td', lambda _: f'<td data-label="{next(names)}"', table)


def decorate(block, examples):
    """Add frames, scroll areas and heading links to converted Markdown."""
    block = re.sub(r'<code>(.*?)</code>', keep_flags, block)
    block = re.sub(r'<pre><code class="language-([\w-]+)">(.*?)</code></pre>',
                   lambda m: code_block(m[1], unescape(m[2])), block, flags=re.S)
    block = re.sub(r'<table>.*?</table>', lambda m: label_cells(m[0]), block, flags=re.S)
    # What can be wider than the first column of a phone and than another column.
    block = re.sub(r'<tr>\s*<td.*?</td>', lambda m: wrap_names(m[0], 1), block, flags=re.S)
    block = re.sub(r'<td.*?</td>', lambda m: keep_names(wrap_names(m[0], 17)), block, flags=re.S)
    block = re.sub(r'<(p|li)>.*?</\1>', lambda m: keep_names(wrap_names(m[0], 29)), block, flags=re.S)
    block = block.replace('<table>', '<div class="table" tabindex="0"><table>').replace('</table>', '</table></div>')
    block = re.sub(r'<h3 id="([^"]+)">(.*?)</h3>',
                   lambda m: f'<h3 id="{m[1]}">{m[2]}{heading_link(m[1], m[2])}</h3>', block)
    return re.sub(r'<p>\[(DEMO|GALLERY)\]</p>', lambda m: examples[m[1]](), block)


def keep_flags(code):
    """Let a command break at its spaces and not after the hyphens of a flag."""
    return '<code>' + re.sub(r'(?<!\S)-[^\s<>]{1,19}(?!\S)', r'<span class="flag">\g<0></span>',
                             code[1]) + '</code>'


def wrap_names(block, least):
    """Let a name of this length wrap after its punctuation and before a capital inside it."""
    def wrap(name):
        return re.sub(r'(?<=\w[/.(_])(?=\w)|(?<=[a-z])(?=[A-Z])', '<wbr>', name[0])
    return re.sub(r'<code>.*?</code>', lambda code: re.sub(rf'[^\s<>]{{{least},}}', wrap, code[0]), block)


def keep_names(text):
    """Hold each name that can wrap in a sentence together with the punctuation after it."""
    if not re.search(r'\w', plain_text(re.sub(r'<code>.*?</code>', '', text))):
        return text
    return re.sub(r'<code>(?=\S*<wbr>)\S*</code>[.,;:]?', r'<span class="name">\g<0></span>', text)


def heading_link(target, title):
    return f'<a class="hash" aria-label="Link to {title}" href="#{target}">#</a>'


def plain_text(block):
    return ' '.join(unescape(re.sub(r'<[^>]+>|\[(?:DEMO|GALLERY)\]', '', block)).split())


def toc_entries(headings):
    return ''.join(
        f'<li><a href="#{h["id"]}"><span class="label">{h["name"]}</span></a>'
        + (f'<ul>{toc_entries(h["children"])}</ul>' if h['children'] else '') + '</li>'
        for h in headings)


def guide_entries(current):
    return ''.join(
        f'<li><a href="../{key}/" data-package="{key}"'
        + (' aria-current="page"' if key == current else '')
        + f'>{guide_icon(key)}<span class="label">{guide[0]}</span></a></li>'
        for key, guide in GUIDES.items())


def pager(current):
    order = list(GUIDES)
    at = order.index(current)

    def link(rel, word, name, arrow):
        return (f'<a class="pager-{rel}" rel="{rel}" href="../{name}/">{icon(arrow)}'
                f'<span class="pager-word">{word}</span>'
                f'<span class="pager-title">{GUIDES[name][0]}</span></a>')
    return ((link('prev', 'Previous', order[at - 1], 'back') if at else '')
            + (link('next', 'Next', order[at + 1], 'arrow') if at + 1 < len(order) else ''))


def chrome(kind, title, name, version):
    return (f'<div class="chrome {kind}" aria-hidden="true">'
            f'<i class="slot-guide" data-text="{title}"></i>'
            f'<i class="slot-section" data-text="Overview"></i>'
            f'<i class="slot-package" data-text="{name} {version}"></i>'
            f'<i class="slot-end"></i></div>')


def render(repo, out):
    manifest = (repo/'pubspec.yaml').read_text()
    name = re.search(r'^name: (\w+)', manifest, re.M)[1]
    version = escape(re.search(r'^version: ([\w.+-]+)', manifest, re.M)[1])
    label, title, intro, sky, night = GUIDES[name]
    themes = load_themes()
    out.mkdir(exist_ok=True, parents=True)
    shutil.copytree(HERE/'assets', out, dirs_exist_ok=True,
                    ignore=shutil.ignore_patterns('*.json'))
    render_scenery(HERE/'landscapes', out/'art', name, themes)
    render_characters(HERE/'landscapes', out/'art', name, themes['ascii']['art'])
    if name == CORE:
        copy_frames(out)

    md = markdown.Markdown(extensions=['tables', 'fenced_code', 'toc', 'sane_lists'])
    guide = (repo / 'doc/guide.md').read_text()
    if name == 'arcane_ui_theme':
        guide += THEMES_GALLERY
    lead, *blocks = re.split(r'(?=<h2 )', md.convert(guide))
    headings = [h for h in md.toc_tokens if h['level'] == 2]
    if lead.strip() or not headings or headings[0]['id'] != 'getting-started':
        raise ValueError('Start each guide with ## Getting started')
    if name == CORE and any(sum(block.count(f'<p>[{key}]</p>') for block in blocks) != 1
                            for key in ('DEMO', 'GALLERY')):
        raise ValueError('Include one [DEMO] and one [GALLERY] placeholder in the core guide')
    examples = {'DEMO': lambda: reading_list(out), 'GALLERY': lambda: gallery(out, name)}
    search = [dict(title=title, id='', text=intro)]
    article = ''
    for heading, block in zip(headings, blocks, strict=True):
        body = block.split('</h2>', 1)[1]
        search.append(dict(title=unescape(heading['name']), id=heading['id'], text=plain_text(body)))
        article += (f'<section class="section" id="{heading["id"]}"><h2><span>{heading["name"]}</span>'
                    f'{heading_link(heading["id"], heading["name"])}</h2>'
                    f'<div class="section-body">{decorate(body, examples)}</div></section>')
    (out / 'search.json').write_text(json.dumps(search, ensure_ascii=False))

    api = f'https://pub.dev/documentation/{name}/latest/'
    second = ('<a class="secondary" href="#live-example">Live example</a>' if name == CORE else
              f'<a class="secondary" href="{api}">API reference {icon("out")}</a>')
    demo = versioned(out, 'demo.html') + '&amp;' if name == CORE else f'../{CORE}/demo.html?'
    options = ''.join(
        f'<button type="button" role="menuitemradio" aria-checked="false" tabindex="-1" data-value="{key}">'
        f'<span class="swatch" style="--a:{theme["swatch"][0]};--b:{theme["swatch"][1]}"></span>'
        f'<span class="label">{theme["name"]}</span>{icon("check")}</button>'
        for key, theme in themes.items())
    files = {key: dict(name=theme['name'], css=versioned(out, f'themes/{key}.css'),
                       font='fonts/' + theme['preload'], faces=theme['faces'], cuts=theme.get('cuts', []))
             for key, theme in themes.items()}
    page = Template((HERE/'layout.html').read_text()).substitute(
        name=name, title=title, label=label, intro=intro, version=version, sky=sky, night=night,
        packages=guide_entries(name), sections=toc_entries(headings), article=article,
        pager=pager(name), themes=json.dumps(files), theme_options=options, api=api, second=second,
        demo=f'{demo}opening={name}',
        arcane_css=files['arcane']['css'], arcane_font=files['arcane']['font'],
        style_css=versioned(out, 'style.css'), site_js=versioned(out, 'site.js'),
        fonts_css=versioned(out, 'fonts/fonts.css'),
        **{bar: chrome(bar, title, name, version) for bar in ('titlebar', 'menubar', 'statusbar')},
        **{'i_'+key: icon(key) for key in ICONS})
    (out/'index.html').write_text(page)


if __name__ == '__main__':
    render(Path(sys.argv[1]), Path(sys.argv[2]))
