"""Render one package's guide, search index and static assets."""
from html import escape, unescape
import json
from pathlib import Path
import re
import shutil
from string import Template
import sys
import markdown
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
ICONS = {
    CORE: 'M3 5h7l2 2 2-2h7v15h-7l-2 1-2-1H3ZM12 7v14',
    'arcane_ui_cli': 'M4 4h16v16H4ZM7 9l3 3-3 3m6 0h4',
    'arcane_ui_jaspr': 'M3 4h18v16H3ZM3 9h18M6 6.5h.1M9 6.5h.1',
    'arcane_ui_flutter': 'M3 4h12v8M3 4v12h7m-4 4h4M8 16v4m5-12h8v13h-8Zm3 10h2',
    'arcane_ui_theme': 'M4 3h6v15a3 3 0 1 1-6 0ZM10 10l6-6 4 4L9 20m4-5h8v6H7m0-4v1',
    'arcane_ui_platform': 'M3 7l9-5 9 5-9 5ZM3 12l9 5 9-5M3 17l9 5 9-5',
    'arcane_ui_test': 'M8 3h8M10 3v7L4 20q0 1 1 1h14q1 0 1-1l-6-10V3M8 14h8',
    'arrow': 'M4 12h16m-6-6 6 6-6 6',
    'out': 'M5 19 18 6M7 6h11v11',
    'menu': 'M3 6h18M3 12h18M3 18h18',
    'search': 'M17 10a7 7 0 1 1-14 0 7 7 0 0 1 14 0Zm-2 5 6 6',
    'moon': 'M21 14A9.3 9.3 0 0 1 10 3 9 9 0 1 0 21 14Z',
    'sun': 'M17 12a5 5 0 1 1-10 0 5 5 0 1 1 10 0ZM12 1v2m0 18v2M1 12h2m18 0h2M4 4l1.5 1.5m13 13L20 20M4 20l1.5-1.5m13-13L20 4',
    'close': 'M5 5l14 14M5 19 19 5',
    'copy': 'M8 8h12v13H8ZM4 16H3V3h12v1',
    'check': 'M4 12l5 5L20 6',
    'up': 'M12 20V4M5 11l7-7 7 7',
}


def icon(key):
    return (f'<svg class="icon {key}" viewBox="0 0 24 24" aria-hidden="true">'
            f'<path d="{ICONS[key]}"/></svg>')


def code_block(lang, source):
    label = {'sh': 'Terminal', 'dart': 'Dart', 'yaml': 'YAML'}.get(lang, lang)
    raw = source.rstrip()
    code = highlight(raw, get_lexer_by_name(lang), HtmlFormatter(nowrap=True)).rstrip()
    return (f'<div class="snippet"><div class="bar"><span>{escape(label)}</span>'
            f'<button type="button" class="copy-btn" aria-label="Copy {escape(label)} code">'
            f'{icon("copy")}<span>Copy</span></button></div>'
            f'<pre tabindex="0" aria-label="{escape(label)} code"><code>{code}</code></pre></div>')


def demo(out):
    fonts = out / 'packages/arcane_ui_jaspr/fonts'
    fonts.mkdir(parents=True, exist_ok=True)
    for name in ('lucide.woff2', 'LICENSE.txt'):
        shutil.copy(HERE / 'demo-font' / name, fonts / name)
    shutil.copy(HERE / 'demo.html', out)
    code = (HERE.parent / 'demo/lib/reading_list.dart').read_text()
    return ('<iframe title="Reading list rendered by Arcane UI" src="demo.html" '
            'loading="lazy" height="306"></iframe><details><summary>ReadingList source</summary>'
            + code_block('dart', code) + '</details>')


def render(repo, out):
    name = re.search(r'^name: (\w+)', (repo/'pubspec.yaml').read_text(), re.M)[1]
    version = re.search(r'^version: ([\w.+-]+)', (repo/'pubspec.yaml').read_text(), re.M)[1]
    label, title, intro, sky, night = GUIDES[name]
    out.mkdir(exist_ok=True, parents=True)
    shutil.copytree(HERE/'assets', out, dirs_exist_ok=True)
    for suffix in ('', '-dark'):
        shutil.copy(HERE/'landscapes'/f'{name}{suffix}.png', out/f'scenery{suffix}.png')
    md = markdown.Markdown(extensions=['tables', 'fenced_code', 'toc', 'sane_lists'])
    article = md.convert((repo / 'doc/guide.md').read_text())
    article = re.sub(r'<pre><code class="language-([\w-]+)">(.*?)</code></pre>', lambda m: code_block(m[1], unescape(m[2])), article, flags=re.S)
    article = article.replace('<table>', '<div class="table" tabindex="0"><table>').replace('</table>', '</table></div>')
    headings = [h for h in md.toc_tokens if h['level'] == 2]
    if not headings or headings[0]['id'] != 'getting-started':
        raise ValueError('Start each guide with ## Getting started')
    sections = ''.join(f'<a href="#{h["id"]}">{h["name"]}</a>' for h in headings)
    search = [dict(title=title, id='', text=intro)]
    for h, block in zip(headings, re.split('<h2 ', article)[1:], strict=True):
        text = ' '.join(unescape(re.sub('<[^>]+>', '', block.split('</h2>', 1)[1])).split())
        search.append(dict(title=unescape(h['name']), id=h['id'], text=text))
    (out / 'search.json').write_text(json.dumps(search, ensure_ascii=False))
    article = re.sub(r'<h([23]) id="([^"]+)">(.*?)</h\1>', lambda m:
        f'<h{m[1]} id="{m[2]}">{m[3]}<a class="hash" aria-label="Link to {m[3]}" href="#{m[2]}">#</a></h{m[1]}>', article)
    api = f'https://pub.dev/documentation/{name}/latest/'
    second = ('<a href="#live-example">Live example</a>' if name == CORE else
              f'<a href="{api}">API reference {icon("out")}</a>')
    if name == CORE:
        if article.count('<p>[DEMO]</p>') != 1:
            raise ValueError('Include one [DEMO] placeholder in the core guide')
        article = article.replace('<p>[DEMO]</p>', demo(out))
    packages = ''.join('<a href="../' + key + '/" data-package="' + key + '"'
                       + (' aria-current="page"' if key == name else '') + '>'
                       + icon(key) + data[0] + '</a>' for key, data in GUIDES.items())
    page = Template((HERE/'layout.html').read_text()).substitute(
        name=name, title=title, label=label, intro=intro, version=escape(version),
        sky=sky, night=night, packages=packages, sections=sections, article=article,
        api=api, second=second, **{'i_'+key: icon(key) for key in ICONS})
    (out/'index.html').write_text(page)


if __name__ == '__main__':
    render(Path(sys.argv[1]), Path(sys.argv[2]))
