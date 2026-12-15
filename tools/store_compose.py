"""Store kit composer: caption band + framed real game screen (1080x1920) and the 1024x500 feature graphics.

Input : docs/store/_raw/LANG/NN_name.png, cap_NN.png, feat_*.png (made by `flutter test test/tool/store_screens_test.dart`, texts in docs/store/captions.json)
Output: docs/store/screens/LANG/NN_name.png and docs/store/feature_LANG.png
Run   : python tools/store_compose.py
Needs Pillow only: every caption is rendered by the Flutter test (Pillow here has no raqm, so it cannot shape Arabic).
"""
import os

from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
RAW = os.path.join(ROOT, "docs", "store", "_raw")
OUT = os.path.join(ROOT, "docs", "store")
FONT = os.path.join(ROOT, "assets", "fonts", "Cairo-Variable.ttf")

# brand colours taken from the game (icon gradient, navy outlines, coin gold, button purple)
TEAL = (77, 195, 214)
GREEN = (116, 201, 94)
NAVY = (42, 35, 80)
GOLD = (247, 201, 72)
PURPLE = (70, 40, 170)

SHOTS = [
    "01_adjacency",
    "02_request",
    "03_emergency",
    "04_city_done",
    "05_challenges",
    "06_calendar",
    "07_council",
    "08_landmarks",
]



def font(size: int, weight: str = "Black") -> ImageFont.FreeTypeFont:
    f = ImageFont.truetype(FONT, size)
    f.set_variation_by_name(weight)
    return f


def text_w(draw, s, f, stroke=0):
    b = draw.textbbox((0, 0), s, font=f, stroke_width=stroke)
    return b[2] - b[0]


def trimmed(path: str) -> Image.Image:
    """Caption images are made by the Flutter test (real Cairo shaping, Arabic joins); trim to the ink."""
    im = Image.open(path).convert("RGBA")
    return im.crop(im.getbbox())


def gradient(w: int, h: int, top, bottom) -> Image.Image:
    img = Image.new("RGB", (w, h))
    px = img.load()
    for y in range(h):
        t = y / max(1, h - 1)
        c = tuple(int(top[i] + (bottom[i] - top[i]) * t) for i in range(3))
        for x in range(w):
            px[x, y] = c
    return img


def rounded(img: Image.Image, radius: int) -> Image.Image:
    mask = Image.new("L", img.size, 0)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, img.size[0] - 1, img.size[1] - 1), radius, fill=255)
    out = img.convert("RGBA")
    out.putalpha(mask)
    return out


def phone(raw: Image.Image, height: int) -> Image.Image:
    """The raw screen with a navy frame and rounded corners, with a soft shadow around it."""
    w = round(raw.size[0] * height / raw.size[1])
    scr = raw.convert("RGB").resize((w, height), Image.LANCZOS)
    pad = max(8, height // 110)
    r = height // 16
    framed = Image.new("RGBA", (w + 2 * pad, height + 2 * pad), (0, 0, 0, 0))
    ImageDraw.Draw(framed).rounded_rectangle((0, 0, framed.size[0] - 1, framed.size[1] - 1), r + pad, fill=NAVY + (255,))
    framed.alpha_composite(rounded(scr, r), (pad, pad))
    return framed


def with_shadow(base: Image.Image, layer: Image.Image, xy, blur=24, offset=(0, 14), alpha=110):
    sh = Image.new("RGBA", base.size, (0, 0, 0, 0))
    a = layer.split()[3].point(lambda v: v * alpha // 255)
    blk = Image.new("RGBA", layer.size, (10, 10, 40, 255))
    blk.putalpha(a)
    sh.alpha_composite(blk, (xy[0] + offset[0], xy[1] + offset[1]))
    sh = sh.filter(ImageFilter.GaussianBlur(blur))
    base.alpha_composite(sh)
    base.alpha_composite(layer, xy)


def screenshot(lang: str, idx: int) -> Image.Image:
    W, H = 1080, 1920
    bg = gradient(W, H, TEAL, GREEN).convert("RGBA")
    # soft light blobs for depth
    blob = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    bd = ImageDraw.Draw(blob)
    bd.ellipse((-200, -250, 700, 450), fill=(255, 255, 255, 40))
    bd.ellipse((600, 1300, 1400, 2100), fill=(255, 255, 255, 30))
    bg.alpha_composite(blob.filter(ImageFilter.GaussianBlur(60)))
    # caption, vertically centred in the band above the phone
    cap = trimmed(os.path.join(RAW, lang, f"cap_{idx + 1:02d}.png"))
    bg.alpha_composite(cap, ((W - cap.size[0]) // 2, 40 + (300 - cap.size[1]) // 2))
    # the phone
    raw = Image.open(os.path.join(RAW, lang, SHOTS[idx] + ".png"))
    ph = phone(raw, 1490)
    x = (W - ph.size[0]) // 2
    with_shadow(bg, ph, (x, 380), blur=22, offset=(0, 12))
    return bg.convert("RGB")


def feature(lang: str) -> Image.Image:
    W, H = 1024, 500
    base = Image.open(os.path.join(OUT, "..", "store-assets", "feature-graphic-1024x500.png")).convert("RGBA").resize((W, H))
    # darken to teal-navy for text contrast, stronger on the text side
    shade = Image.new("RGBA", (W, H))
    px = shade.load()
    rtl = lang == "ar"
    for x in range(W):
        t = (W - 1 - x) / W if rtl else x / W
        a = int(235 * max(0.0, 1.0 - t * 1.25))
        for y in range(H):
            px[x, y] = (30, 70, 120, a)
    base.alpha_composite(shade)
    d = ImageDraw.Draw(base)
    # two phones on the far side
    p1 = phone(Image.open(os.path.join(RAW, lang, "02_request.png")), 400)
    p2 = phone(Image.open(os.path.join(RAW, lang, "03_emergency.png")), 400)
    right_x = 40 if rtl else W - 40 - p2.size[0]
    with_shadow(base, p1, (right_x - (p1.size[0] - 60 if not rtl else -(p2.size[0] - 60)), 70), blur=14, offset=(0, 8))
    with_shadow(base, p2, (right_x, 40), blur=14, offset=(0, 8))
    # icon + title + tagline on the text side
    icon = Image.open(os.path.join(OUT, "..", "store-assets", "icon-512.png")).convert("RGB").resize((150, 150), Image.LANCZOS)
    icon = rounded(icon, 34)
    f1 = font(86)
    title = "Rebuild City"
    tag = trimmed(os.path.join(RAW, lang, "feat_tag.png"))
    sub = trimmed(os.path.join(RAW, lang, "feat_sub.png"))
    tw = text_w(d, title, f1, 6)
    if not rtl:
        x0 = 50
        base.alpha_composite(icon, (x0, 60))
        d.text((x0, 225), title, font=f1, fill=(255, 255, 255), stroke_width=6, stroke_fill=NAVY)
        base.alpha_composite(tag, (x0, 358))
        base.alpha_composite(sub, (x0, 418))
    else:
        x1 = W - 50
        base.alpha_composite(icon, (x1 - 150, 60))
        d.text((x1 - tw, 225), title, font=f1, fill=(255, 255, 255), stroke_width=6, stroke_fill=NAVY)
        base.alpha_composite(tag, (x1 - tag.size[0], 358))
        base.alpha_composite(sub, (x1 - sub.size[0], 418))
    return base.convert("RGB")


def main():
    for lang in ("en", "ar", "tr"):
        os.makedirs(os.path.join(OUT, "screens", lang), exist_ok=True)
        for i, name in enumerate(SHOTS):
            screenshot(lang, i).save(os.path.join(OUT, "screens", lang, name + ".png"), optimize=True)
        feature(lang).save(os.path.join(OUT, f"feature_{lang}.png"), optimize=True)
        print("done", lang)


if __name__ == "__main__":
    main()
