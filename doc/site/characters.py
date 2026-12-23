"""Redraw the guides' pixel landscapes as text for the Ascii theme."""

from collections import Counter

from PIL import Image

# Indexes into the landscapes' 14 colors. See render_scenery for their order.
SUN, WINDOW, FLAG = 3, 12, 13
LAND = range(6, 12)
WATER = (1, 2, 4, 6, 7)
# Two alternating glyphs for each index. On paper the darkest layer carries the
# most ink. On a dark screen the lit surfaces do.
FILL = {
    'light': ('  ', '  ', '· ', 'o°', '- ', '==', '^^', '++', 'xx', '%%', '##', '@@'),
    'dark': ('  ', '  ', '· ', '@@', ': ', '==', '^^', '%%', 'xx', '++', '::', '· '),
}
CASTLE = {'light': FILL['light'], 'dark': (*FILL['dark'][:7], '##', '%x', '++', '==', ':·')}
WAVES = {'light': ' ·-~~', 'dark': '~~-~·'}
# Which of a cell's 2 by 4 samples each thin glyph covers, row by row.
EDGES = {
    '.': '00000010', ',': '00000001', '_': '00000011', "'": '10000000', '`': '01000000', '"': '11000000',
    '-': '00110000', '=': '00111100', '|': '10101010', '!': '01010101', '/': '01011010', '\\': '10100101',
    'd': '01011111', 'b': '10101111', 'P': '11111010', '9': '11110101',
}


def edge(mask, fill):
    """Trace the outline of a layer that covers only a part of the cell."""
    if sum(mask) > 6:
        return fill
    return min(EDGES, key=lambda glyph: sum(a != (b == '1') for a, b in zip(mask, EDGES[glyph])))


def sun_center(pixels):
    """The top of the sun's disc is flat and always at the same height."""
    top = [x for x in range(70, 130) if pixels[x, 16] != SUN and all(pixels[x, 17 + n] == SUN for n in range(6))]
    return sum(top) / len(top), 42


class Landscape:
    def __init__(self, image, mode, sun):
        self.size, self.pixels, self.mode, self.sun = image.size, image.load(), mode, sun
        self.shore = next(y for y in range(92, 130) if sum(
            self.pixels[x, y] in (*WATER, SUN) for x in range(100, 190)) > 70)

    def nearby(self, x, y, colors):
        width, height = self.size
        return sum(self.pixels[a, b] in colors for a in range(max(0, x - 5), min(width, x + 7))
                   for b in range(max(0, y - 5), min(height, y + 9)))

    def cell(self, column, row):
        """Return the glyph, its color index and whether it moves with the water."""
        x, y = column * 2, row * 4
        found = [self.pixels[x + i, y + j] for j in range(4) for i in range(2)]
        count = Counter(found)
        # Repeats too rarely for the eye to pick out a pattern.
        noise = (column * 7 + row * 13 + column * row) % 11
        alternate = (column + row) % 2
        if count[FLAG] > 1:
            return '≈', FLAG, False
        if y >= self.shore - 2 and sum(count[index] for index in (*WATER, SUN, WINDOW)) > 4:
            return self.lake(x, count, noise)
        if count[WINDOW]:
            return '▪', WINDOW, False
        land = Counter(index for index in found if index in LAND)
        if land:
            return self.land(x, y, found, land.most_common(1)[0][0], alternate, noise)
        return self.sky(x, y, found, count, alternate)

    def lake(self, x, count, noise):
        if count[SUN] + count[WINDOW] > 1 and x < 116:
            return '=≈='[noise % 3], SUN, True
        depth = min(4, (count[6] + count[7] + noise % 3) // 2)
        return WAVES[self.mode][depth], 9 if depth > 2 else 2, True

    def land(self, x, y, found, index, alternate, noise):
        if y < self.shore - 8 and self.nearby(x, y, LAND) < 10:
            return 'v', 9, False
        mask = [value in LAND for value in found]
        fills = CASTLE if 100 < x < 190 and y < self.shore - 14 else FILL
        fill = fills[self.mode][index][alternate]
        if 0 in found and x < 64:
            # The left side dissolves into the page.
            return (fill if noise < sum(mask) else ' '), index, False
        return edge(mask, fill), index, False

    def sky(self, x, y, found, count, alternate):
        if not count[SUN]:
            index = count.most_common(1)[0][0]
            return FILL[self.mode][index][alternate], index, False
        mask = [value == SUN for value in found]
        if (x + 1 - self.sun[0]) ** 2 + (y + 2 - self.sun[1]) ** 2 < 27 ** 2:
            return edge(mask, FILL[self.mode][SUN][alternate]), SUN, False
        if self.mode == 'light':
            return ' ', SUN, False
        if self.nearby(x, y, (SUN,)) < 12:
            return ('·' if count[SUN] < 2 else '+' if count[SUN] < 4 else '✦'), SUN, True
        return edge(mask, 'o'), SUN, False


def quote(rows):
    text = '\n'.join(''.join(row).rstrip() for row in rows)
    return '"' + text.replace('\\', '\\\\').replace('"', '\\"').replace('\n', '\\a ') + '"'


def render_characters(source, out, name, art):
    """Replace the Ascii theme's artwork for one guide.

    Writes art/ascii.css with the scene as two layers of text, and one pixel per
    glyph to art/ascii.png and art/ascii-dark.png for the theme to clip to them.
    """
    css = ''
    with Image.open(source / f'{name}.png') as image:
        sun = sun_center(image.load())
    for mode, suffix, scope in (('light', '', ''), ('dark', '-dark', '[data-mode=dark]')):
        with Image.open(source / f'{name}{suffix}.png') as image:
            scene = Landscape(image, mode, sun)
            columns, rows = image.width // 2, image.height // 4
        ink = Image.new('P', (columns, rows))
        ink.putpalette(bytes.fromhex(art[mode]))
        still = [[' '] * columns for _ in range(rows)]
        moving = [[' '] * columns for _ in range(rows)]
        for row in range(rows):
            for column in range(columns):
                glyph, index, moves = scene.cell(column, row)
                (moving if moves else still)[row][column] = glyph
                ink.putpixel((column, row), index)
        ink.save(out / f'ascii{suffix}.png', optimize=True)
        css += f'[data-theme=ascii]{scope}{{--ascii-still:{quote(still)};--ascii-moving:{quote(moving)}}}\n'
    (out / 'ascii.css').write_text(css)
