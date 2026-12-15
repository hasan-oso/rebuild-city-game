"""R8: contact sheet per city (all building sprites of the city, rows = type, columns = level) on the map ground colour.
Run from the repo root:  python tools/r8_art_sheets.py   (needs Pillow)."""
import json, os
from PIL import Image, ImageDraw

SP = 'assets/sprites/'
OUT = 'docs/screenshots/r8_art_city%d.png'


def ground(n):
    """Mean colour of the middle of the stage backdrop (the map ground)."""
    im = Image.open('assets/stages/stage%d/bg.webp' % n).convert('RGB')
    w, h = im.size
    c = im.crop((w // 2 - 120, h // 2 - 120, w // 2 + 120, h // 2 + 120)).resize((1, 1), Image.BOX)
    return c.getpixel((0, 0))


def sheet(n):
    d = json.load(open('assets/config/city%d.json' % n, encoding='utf8'))
    bg = ground(n)
    rows = []
    for b in d['buildings']:
        base = b.get('sprite', b['id'])
        rows.append((b['id'], base, [SP + 'b_%s_%d.webp' % (base, l) for l in range(1, len(b['levels']) + 1)]))
    cols = 3
    cw, ch = 440, 460   # row height fits the tallest sprite (house_3 is 410 px)
    big = any(os.path.basename(f).startswith(('b_university', 'b_terminal', 'b_solarpark')) for _, _, fs in rows for f in fs)
    cw = 440
    per = 2 if len(rows) > 9 else 1  # type rows per sheet row block
    nrows = (len(rows) + 1) // 2
    W = 2 * (cols * cw + 90)
    H = nrows * ch + 20
    img = Image.new('RGB', (W, H), bg)
    dr = ImageDraw.Draw(img)
    for i, (tid, base, fs) in enumerate(rows):
        gx = (i % 2) * (cols * cw + 90)
        y0 = (i // 2) * ch + 10
        dr.text((gx + 8, y0 + 4), tid + ('' if tid == base else ' (art: %s)' % base), fill=(20, 20, 20))
        for l, f in enumerate(fs):
            s = Image.open(f).convert('RGBA')
            sc = 0.5 if s.width > 600 else 1.0  # L sprites are two pads wide: drawn at half size
            if sc != 1.0:
                s = s.resize((int(s.width * sc), int(s.height * sc)), Image.LANCZOS)
            x = gx + 80 + l * cw + (cw - s.width) // 2
            y = y0 + ch - 30 - s.height
            img.paste(s, (x, y), s)
            dr.text((x, y0 + ch - 24), 'L%d' % (l + 1), fill=(20, 20, 20))
    img.save(OUT % n)
    print(OUT % n, img.size, bg)


if __name__ == '__main__':
    for n in range(1, 6):
        sheet(n)
