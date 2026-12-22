"""Recolor the guides' indexed pixel art without changing any pixels' positions."""

from PIL import Image

# Each pair contains the day and night palettes. The shared index order is
# backdrop, upper sky, lake, sun, two horizon bands, six depth layers from
# mountains to foreground, window light, flag. The backdrop matches the hero.
PALETTES = {
    'shadcn': (
        'f4f4f5 e4e4e7 d0d1d7 ffffff ebe6df d4c8bd b4b7c0 9295a0 696c76 494b56 32333b 18181b fff0bc d05f49',
        '18181b 222228 36373f fff9eb 56545c 867c78 565660 484955 3b3d45 2c2d36 202126 101014 ffd693 f79073',
    ),
    'ascii': (
        'f7f5ef e1efe8 b6e1df fffff8 e8dff5 b7a2de 8abfbe 5b969e 387285 3f4a71 2e3356 182031 72fbda 6941b8',
        '090c13 0b1a22 102e39 9cffe6 35305c 694f97 246269 1a4757 133245 14243a 11192b 060911 80ffd4 b89aff',
    ),
    'minimalism': (
        'eeefe9 e2e7de d0dbd2 fffef7 f0e3ca dcc7a6 b6c7b9 8da79b 668575 466653 305848 1b352d ffe6ab b9674c',
        '17201d 1e302c 284339 fff4d2 535c50 927959 496e61 355749 2c493e 22392f 182b24 0b1916 ffd78e e99c76',
    ),
    'neon': (
        'e0fbff b2f5ff 75deff ffffff fdcafa ff89ca 9ca0ff 8163fa 633bce 501e93 311763 1a0c3f 5ffbf1 ff2385',
        '1b1037 2a1452 45238b 9dfffc 8d2db0 f349a3 5a45c6 442b99 372477 2b155e 1b1146 0e0827 5ffbf1 ff50b8',
    ),
    'neubrutalism': (
        'fff1b9 ffe386 ffcf39 ffffff ffad6b ff7752 ff9f48 d66c35 9f472a 622d28 322020 101010 ffec68 f42f37',
        '25221b 352d23 534231 fff2b2 916337 d88b3d 926133 774825 54311d 41231b 281917 100f10 ffcf39 ff6249',
    ),
    'neucomic': (
        'ffe4de ffc7bc ff998b fff9e4 ffe698 ffb053 f88482 d75667 a5355e 722649 491e3c 221a2a ffd967 ff303c',
        '311c22 451f34 61284c fff4e4 a83155 f45f54 97395c 722551 571944 421733 2c1127 160d19 ffce66 ff7060',
    ),
    'win95': (
        'd4e5f6 a9d5ff 68aeff ffffff b2eeef 71cbd2 5995dd 326cba 284d9c 000080 10155f 00002e ffff65 ff3434',
        '102c48 0a3958 14527c ffffff 008080 48b2a0 1e5aac 244592 1c397a 13275c 10174c 00002e ffff65 ff5858',
    ),
    'knowledgebase': (
        'f6f1e7 ede4d3 cad7e3 fffffb f7dbae ebb98e a8bcd2 7b97ba 496f99 2e5782 163c70 0d254a ffd388 b74532',
        '1d2735 213349 2e4b70 f6f0e2 5a6177 b8806b 516d91 3e587b 314766 233655 192a47 0c172a ffe2a0 f2876e',
    ),
}


def render_scenery(source, out, name):
    for mode, suffix in enumerate(('', '-dark')):
        with Image.open(source / f'{name}{suffix}.png') as image:
            if image.mode != 'P' or len(image.getpalette()) != 14 * 3:
                raise ValueError(f'{image.filename} must use the 14-color landscape palette')
            for theme, palettes in PALETTES.items():
                image.putpalette(bytes.fromhex(palettes[mode]))
                image.save(out / f'{theme}{suffix}.png', optimize=True)
