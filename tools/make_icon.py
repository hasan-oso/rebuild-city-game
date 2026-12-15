"""App icon + store graphics composed from the Blender renders (no code-drawn art).

    python tools/make_icon.py

Reads assets/stages/stage*/ (bg.webp, layers.json, scene.json) and assets/sprites/ui_coin.webp.
Writes: android mipmap launcher icons (legacy + adaptive foreground), docs/store-assets/icon-512.png,
docs/store-assets/feature-graphic-1024x500.png.
"""
import json
import os
from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def load_layer(stage, lane, kind, form=None):
    d = os.path.join(ROOT, "assets", "stages", f"stage{stage}")
    layers = json.load(open(os.path.join(d, "layers.json"), encoding="utf-8"))["layers"]
    for m in layers:
        if m["lane"] == lane and m["kind"] == kind and (form is None or m.get("form") == form):
            return Image.open(os.path.join(d, m["file"])).convert("RGBA"), m
    raise KeyError((stage, lane, kind, form))


def compose_stage(stage, forms=3):
    d = os.path.join(ROOT, "assets", "stages", f"stage{stage}")
    bg = Image.open(os.path.join(d, "bg.webp")).convert("RGBA")
    scene = json.load(open(os.path.join(d, "scene.json"), encoding="utf-8"))
    order = sorted(range(len(scene["plots"])), key=lambda l: scene["plots"][l]["depth"])
    for lane in order:
        img, m = load_layer(stage, lane, "building", forms)
        bg.alpha_composite(img, (m["x"], m["y"]))
    return bg, scene


def gradient(w, h, top, bottom):
    g = Image.new("RGBA", (w, h))
    px = g.load()
    for y in range(h):
        t = y / max(1, h - 1)
        c = tuple(int(top[i] + (bottom[i] - top[i]) * t) for i in range(3)) + (255,)
        for x in range(w):
            px[x, y] = c
    return g


def fit(img, box_w, box_h):
    k = min(box_w / img.width, box_h / img.height)
    return img.resize((max(1, int(img.width * k)), max(1, int(img.height * k))), Image.LANCZOS)


def icon_art(size, foreground_only=False):
    """Hero building (stage 2 school, grand form) + gold coin."""
    if foreground_only:
        canvas = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    else:
        canvas = gradient(size, size, (88, 196, 220), (126, 211, 99))
    bld, _ = load_layer(2, 0, "building", 3)
    safe = size * (0.60 if foreground_only else 0.82)
    b = fit(bld, safe, safe)
    canvas.alpha_composite(b, ((size - b.width) // 2, int(size * (0.58 if not foreground_only else 0.60) - b.height / 2)))
    coin_path = os.path.join(ROOT, "assets", "sprites", "ui_coin.webp")
    if os.path.exists(coin_path):
        coin = Image.open(coin_path).convert("RGBA")
        c = fit(coin, size * (0.30 if foreground_only else 0.34), size * (0.30 if foreground_only else 0.34))
        cx = int(size * (0.70 if foreground_only else 0.66))
        cy = int(size * (0.24 if foreground_only else 0.10))
        canvas.alpha_composite(c, (cx, cy))
    return canvas


def main():
    res = os.path.join(ROOT, "android", "app", "src", "main", "res")
    legacy = {"mdpi": 48, "hdpi": 72, "xhdpi": 96, "xxhdpi": 144, "xxxhdpi": 192}
    fg = {"mdpi": 108, "hdpi": 162, "xhdpi": 216, "xxhdpi": 324, "xxxhdpi": 432}
    big = icon_art(1024)
    big_fg = icon_art(1728, foreground_only=True)
    for dens, px in legacy.items():
        out = os.path.join(res, f"mipmap-{dens}")
        os.makedirs(out, exist_ok=True)
        big.resize((px, px), Image.LANCZOS).save(os.path.join(out, "ic_launcher.png"))
    for dens, px in fg.items():
        out = os.path.join(res, f"mipmap-{dens}")
        big_fg.resize((px, px), Image.LANCZOS).save(os.path.join(out, "ic_launcher_foreground.png"))
    store = os.path.join(ROOT, "docs", "store-assets")
    os.makedirs(store, exist_ok=True)
    big.resize((512, 512), Image.LANCZOS).convert("RGB").save(os.path.join(store, "icon-512.png"))

    # feature graphic: five grand buildings (rendered layers, own pads + shadows) in a row on a grass/road
    # crop of the village background (nothing is drawn by hand)
    bg = Image.open(os.path.join(ROOT, "assets", "stages", "stage1", "bg.webp")).convert("RGBA")
    w, h = 1440, int(1440 * 500 / 1024)
    sheet = bg.crop((0, 2480, w, 2480 + h))
    picks = [(1, 0), (1, 1), (2, 0), (3, 0), (2, 1)]  # (stage, lane): bakery, market, school, hotel, hospital
    xs = [200, 470, 740, 1010, 1260]
    for (st, lane), cx in zip(picks, xs):
        img, _ = load_layer(st, lane, "building", 3)
        k = 0.72
        img = img.resize((int(img.width * k), int(img.height * k)), Image.LANCZOS)
        sheet.alpha_composite(img, (cx - img.width // 2, h - 60 - img.height))
    sheet.resize((1024, 500), Image.LANCZOS).convert("RGB").save(os.path.join(store, "feature-graphic-1024x500.png"))
    print("icon + store graphics written")


if __name__ == "__main__":
    main()
