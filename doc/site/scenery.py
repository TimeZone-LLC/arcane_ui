"""Recolor the guides' indexed pixel art without changing any pixels' positions."""

from PIL import Image


def render_scenery(source, out, name, themes):
    """Write art/<theme>.png and art/<theme>-dark.png for one guide.

    A theme's art entry lists 14 colors for each mode in the landscapes' index
    order: backdrop, upper sky, lake, sun, two horizon bands, six depth layers
    from mountains to foreground, window light, flag. A theme without an entry
    keeps the guide's own colors.
    """
    out.mkdir(exist_ok=True)
    for mode, suffix in (('light', ''), ('dark', '-dark')):
        with Image.open(source / f'{name}{suffix}.png') as image:
            if image.mode != 'P' or len(image.getpalette()) != 14 * 3:
                raise ValueError(f'{image.filename} must use the 14-color landscape palette')
            original = bytes(image.getpalette())
            for key, theme in themes.items():
                colors = bytes.fromhex(theme['art'][mode]) if 'art' in theme else original
                if len(colors) != len(original):
                    raise ValueError(f'{key}.json must list 14 {mode} art colors')
                image.putpalette(colors)
                image.save(out / f'{key}{suffix}.png', optimize=True)
