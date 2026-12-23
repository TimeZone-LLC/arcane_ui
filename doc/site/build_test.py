"""Checks for the parts of build.py that rewrite the code in a guide."""
import re
import unittest
from pathlib import Path

from build import decorate, plain_text


def table(name):
    return decorate('<table><thead><tr><th>Name</th></tr></thead>'
                    f'<tbody><tr><td><code>{name}</code></td></tr></tbody></table>', {})


def cell(name):
    return re.search(r'<td[^>]*><code>(.*?)</code>', table(name))[1]


def breaks(name):
    return cell(name).replace('<wbr>', '|')


class TableNames(unittest.TestCase):
    def test_name_wraps_after_its_punctuation(self):
        self.assertEqual(breaks('packages/arcane_ui_jaspr/lucide.woff2'), 'packages/|arcane_|ui_|jaspr/|lucide.|woff2')
        self.assertEqual(breaks('press(label)'), 'press(|label)')

    def test_name_wraps_before_a_capital_inside_it(self):
        self.assertEqual(breaks('permissionDenied'), 'permission|Denied')
        self.assertEqual(breaks('MissingRecordProbe(events)'), 'Missing|Record|Probe(|events)')

    def test_name_stays_whole_elsewhere(self):
        self.assertEqual(breaks('app/lib/'), 'app/|lib/')
        self.assertEqual(breaks('HTTP'), 'HTTP')
        self.assertEqual(breaks('#/saved'), '#/saved')

    def test_breaks_leave_the_plain_name(self):
        self.assertEqual(plain_text(cell('secureRead')), 'secureRead')


class RunningNames(unittest.TestCase):
    long = '<code>https://example.org/notebook/#/notes/42</code>'
    held = '<span class="name"><code>https://example.<wbr>org/<wbr>notebook/#/notes/<wbr>42</code>'

    def test_only_a_long_name_wraps(self):
        for text in ('<p><code>dart test test/preferences_test.dart</code>.</p>', '<p><code>RouteHistory</code></p>'):
            self.assertEqual(decorate(text, {}), text)
        self.assertIn('browser_<wbr>test.<wbr>dart', decorate('<p><code>web/test/dashboard_browser_test.dart</code></p>', {}))

    def test_long_name_keeps_the_punctuation_after_it(self):
        self.assertEqual(decorate(f'<p>Open {self.long}. Then</p>', {}), f'<p>Open {self.held}.</span> Then</p>')
        self.assertEqual(decorate(f'<ul><li>{self.long} opens</li></ul>', {}), f'<ul><li>{self.held}</span> opens</li></ul>')

    def test_name_in_the_sentence_of_a_cell_is_held(self):
        row = '<table><tr><th>Symptom</th><th>Check</th></tr><tr><td>Boxes</td><td>{}</td></tr></table>'
        self.assertIn('Check <span class="name"><code>main.<wbr>client.<wbr>dart.<wbr>js</code></span> first',
                      decorate(row.format('Check <code>main.client.dart.js</code> first'), {}))
        self.assertNotIn('class="name"', decorate(row.format('<code>secureRead</code>, <code>secureDeleteEverything</code>'), {}))

    def test_long_name_alone_or_in_a_sample_is_not_held(self):
        self.assertNotIn('class="name"', table('web/test/dashboard_browser_test.dart'))
        sample = decorate('<pre><code class="language-sh">dart test web/test/dashboard_browser_test.dart</code></pre>', {})
        self.assertNotIn('<wbr>', sample)


class Flags(unittest.TestCase):
    def test_only_a_flag_is_kept_on_one_line(self):
        self.assertIn('<span class="flag">--no-codesign</span>', decorate('<p><code>build --no-codesign</code></p>', {}))
        self.assertNotIn('flag', decorate('<p><code>$HOME/.pub-cache/bin</code></p>', {}))


class Fonts(unittest.TestCase):
    def test_notices_name_every_face(self):
        fonts = Path(__file__).parent / 'assets/fonts'
        notices = (fonts / 'NOTICES.txt').read_text()
        for face in set(re.findall(r'font-family:"?([^";]+)', (fonts / 'fonts.css').read_text())):
            # A longer name on the same line, such as the Display cut, is not this face.
            self.assertTrue(re.search(rf'\b{face}\b(?! [A-Z])', notices), f'{face} is not in NOTICES.txt')


if __name__ == '__main__':
    unittest.main()
