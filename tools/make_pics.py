#!/usr/bin/env python3
"""Pre-renders the picture-word emojis (PICS in public/words.json) to PNGs for Godot.

The game shows a picture for every word (src/logic/words.js PICS). Godot's web build
has no colour-emoji font fallback, so each emoji the game uses is drawn once here with
Noto Color Emoji (system font, SIL Open Font License) at its native bitmap size (109)
and saved as godot/ui/pics/<word>.png, plus godot/ui/pics/pics.json ({words: word -> file, emoji: emoji -> file}).
Only the words in PICS are rendered; nothing else is shipped.

Run: python3 tools/make_pics.py
"""
import json
import os
import re
import sys

from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..'))
WORDS = os.path.join(ROOT, 'public', 'words.json')
OUT = os.path.join(ROOT, 'godot', 'ui', 'pics')
FONT = '/usr/share/fonts/truetype/noto/NotoColorEmoji.ttf'
SIZE = 109  # Noto Color Emoji's CBDT bitmap strike
PAD = 6


def sanitize(word: str) -> str:
    return re.sub(r'[^a-z0-9_-]', '_', word.lower())


def render(font, emoji: str) -> Image.Image:
    canvas = Image.new('RGBA', (SIZE * 2, SIZE * 2), (0, 0, 0, 0))
    ImageDraw.Draw(canvas).text((SIZE // 2, SIZE // 2), emoji, font=font, embedded_color=True)
    box = canvas.getbbox()
    if box is None:
        raise ValueError('nothing drawn for %r' % emoji)
    img = canvas.crop(box)
    w, h = img.size
    side = max(w, h) + PAD * 2  # square, centred, so every picture scales the same way
    sq = Image.new('RGBA', (side, side), (0, 0, 0, 0))
    sq.paste(img, ((side - w) // 2, (side - h) // 2))
    return sq


def main() -> int:
    pics = json.load(open(WORDS, encoding='utf-8'))['PICS']
    font = ImageFont.truetype(FONT, SIZE)
    os.makedirs(OUT, exist_ok=True)
    keep, mapping, by_emoji = set(), {}, {}
    for word, emoji in sorted(pics.items()):
        name = sanitize(word) + '.png'
        render(font, emoji).save(os.path.join(OUT, name), optimize=True)
        mapping[word] = name
        by_emoji.setdefault(emoji, name)
        keep.add(name)
    for f in os.listdir(OUT):  # drop pictures for words that left the list
        if f.endswith('.png') and f not in keep:
            os.remove(os.path.join(OUT, f))
    with open(os.path.join(OUT, 'pics.json'), 'w', encoding='utf-8') as fh:
        json.dump({'words': mapping, 'emoji': by_emoji}, fh, indent=0, sort_keys=True, ensure_ascii=False)
    print('wrote %d pictures to godot/ui/pics' % len(mapping))
    return 0


if __name__ == '__main__':
    sys.exit(main())
