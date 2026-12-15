"""Validate assets/stages/stage{1,2,3}/city.json (schema v2: districts + parcels) against the stage geometry.

    python -I tools/check_city.py [--masks]

Checks (docs/mayor-contract.md section 1):
* schema: version 2, frame = scene.json frame, districts core + north / west / east / south (in that order) with layer,
  anchor, rect, signAnchor; parcels i = 0..n-1 with size S / L, district, anchor, rect; layers d_<id> for every district.
* counts: village 16-20 (no L), town 22-26 (1 L), city 28-34 (3 L); 3-5 parcels per expansion district; core share.
* files exist with the declared size; every rect / layer inside the frame; parcels equal tools/scene_def.py.
* every parcel pad lies on tiles of its own district and off the walk / road tiles; signAnchor stands in its district.
* tap rects >= 40 frame px apart and >= 40 px from every plot's money bubble / upgrade badge / price pill, from the
  gold-coin spots (worst case 360 dp phone = 4 frame px per dp at the old 1440 px core width) and never overlapping a
  plot (pad + tallest form); district signs (192 px board) >= 40 px from the core parcels, other districts' parcels
  and the plot UI.
--masks also measures with the WebP alpha
* how much of every parcel (tallest sprite of its size) / plot (form 3) is hidden by parcels / plots drawn in front
  (draw order = anchor y), fails above 3 %;
* that every d_<id> layer is opaque on the centres of its district's tiles inside the frame.
"""
import json
import math
import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, "tools"))
import scene_def as SD   # noqa: E402

STAGES = os.path.join(ROOT, "assets", "stages")
SPRITES = os.path.join(ROOT, "assets", "sprites")
WANT = {1: (16, 20, 0), 2: (22, 26, 1), 3: (28, 34, 3)}
DP = 4.0              # frame px per dp on a 360 dp wide phone showing the 1440 px core width
GAP = 40
IDS = ["core"] + list(SD.DISTRICTS)


def gap(a, b):
    """Distance between two [x0, y0, x1, y1] rects (0 when they touch / overlap)."""
    dx = max(0.0, max(a[0] - b[2], b[0] - a[2]))
    dy = max(0.0, max(a[1] - b[3], b[1] - a[3]))
    return (dx * dx + dy * dy) ** 0.5


def overlaps(a, b):
    return a[0] < b[2] and b[0] < a[2] and a[1] < b[3] and b[1] < a[3]


def xyxy(r):
    return [r[0], r[1], r[0] + r[2], r[1] + r[3]]


def ui_zones(scene):
    """Money bubble (hit 116 x 56 dp), upgrade badge (40 dp), price pill (112 x 38 dp) of every plot and the gold-coin
    bubbles (72 dp, 34 dp above the spot), frame px."""
    out = []
    for p in scene["plots"]:
        ax, ay = p["anchor"]
        out.append(("bubble%d" % p["lane"], [ax - 58 * DP, ay - 368 - 32 * DP - 28 * DP, ax + 58 * DP, ay - 368 - 32 * DP + 28 * DP]))
        out.append(("badge%d" % p["lane"], [ax + 320 - 20 * DP, ay + 24 - 20 * DP, ax + 320 + 20 * DP, ay + 24 + 20 * DP]))
        out.append(("price%d" % p["lane"], [ax - 56 * DP, ay + 80 - 19 * DP, ax + 56 * DP, ay + 80 + 19 * DP]))
    for k, (x, y) in enumerate(scene["goldSpots"]):
        out.append(("gold%d" % k, [x - 36 * DP, y - 34 * DP - 36 * DP, x + 36 * DP, y - 34 * DP + 36 * DP]))
    return out


def plot_rects(layers):
    by = {}
    for l in layers["layers"]:
        r = [l["x"], l["y"], l["x"] + l["w"], l["y"] + l["h"]]
        o = by.get(l["lane"])
        by[l["lane"]] = r if o is None else [min(o[0], r[0]), min(o[1], r[1]), max(o[2], r[2]), max(o[3], r[3])]
    return by


def sign_zone(a):
    return [a[0] - 80, a[1] - 200, a[0] + 80, a[1] + 10]


def pad_tiles(p, margin=0.0):
    h = p["tiles"] / 2 + margin
    for i in range(math.floor(p["gx"] - h), math.floor(p["gx"] + h) + 1):
        for j in range(math.floor(p["gy"] - h), math.floor(p["gy"] + h) + 1):
            if i < p["gx"] + h and i + 1 > p["gx"] - h and j < p["gy"] + h and j + 1 > p["gy"] - h:
                yield (i, j)


def check_stage(s, masks=False):
    d = os.path.join(STAGES, "stage%d" % s)
    errs, info = [], []
    city = json.load(open(os.path.join(d, "city.json"), encoding="utf-8"))
    scene = json.load(open(os.path.join(d, "scene.json"), encoding="utf-8"))
    layers = json.load(open(os.path.join(d, "layers.json"), encoding="utf-8"))
    FW, FH = scene["frame"]["w"], scene["frame"]["h"]
    # ---- schema
    if sorted(city.keys()) != ["districts", "frame", "layers", "parcels", "version"]:
        errs.append("keys %s" % sorted(city.keys()))
    if city.get("version") != 2:
        errs.append("version %s" % city.get("version"))
    if city.get("frame") != [FW, FH]:
        errs.append("frame %s != scene %s" % (city.get("frame"), [FW, FH]))
    ds = city["districts"]
    if [x["id"] for x in ds] != IDS:
        errs.append("districts %s" % [x["id"] for x in ds])
    for x in ds:
        if sorted(x.keys()) != ["anchor", "id", "layer", "rect", "signAnchor"]:
            errs.append("district %s keys %s" % (x["id"], sorted(x.keys())))
        if x["layer"] != (None if x["id"] == "core" else "d_" + x["id"]):
            errs.append("district %s layer %s" % (x["id"], x["layer"]))
        r = xyxy(x["rect"])
        if r[0] < 0 or r[1] < 0 or r[2] > FW + 0.5 or r[3] > FH + 0.5:
            errs.append("district %s rect outside the frame" % x["id"])
        if x["id"] != "core" and SD.district_at(s, *x["signAnchor"]) != x["id"]:
            errs.append("sign of %s stands in %s" % (x["id"], SD.district_at(s, *x["signAnchor"])))
    ps = city["parcels"]
    if [p["i"] for p in ps] != list(range(len(ps))):
        errs.append("parcel indices")
    lo, hi, nl = WANT[s]
    if not lo <= len(ps) <= hi:
        errs.append("%d parcels (want %d-%d)" % (len(ps), lo, hi))
    if sum(1 for p in ps if p["size"] == "L") != nl:
        errs.append("%d L parcels (want %d)" % (sum(1 for p in ps if p["size"] == "L"), nl))
    cnt = {k: sum(1 for p in ps if p["district"] == k) for k in IDS}
    for k in SD.DISTRICTS:
        if not 3 <= cnt[k] <= 5:
            errs.append("%s has %d parcels (want 3-5)" % (k, cnt[k]))
    info.append("parcels %d (core %d = %.0f %%, %s), L %d" % (len(ps), cnt["core"], 100.0 * cnt["core"] / max(1, len(ps)),
                ", ".join("%s %d" % (k, cnt[k]) for k in SD.DISTRICTS), nl))
    defs = SD.parcels(s)
    if len(defs) != len(ps):
        errs.append("city.json has %d parcels, scene_def %d" % (len(ps), len(defs)))
    roads = SD.world_roads(s, "dev")
    walk = SD.walk_tiles(s)
    for p, q in zip(ps, defs):
        if p["size"] != q["size"] or p["district"] != q["district"] or \
                abs(p["anchor"][0] - q["anchor"][0]) > 0.6 or abs(p["anchor"][1] - q["anchor"][1]) > 0.6:
            errs.append("P%d differs from scene_def" % p["i"])
        for t in pad_tiles(q):
            if SD.district_of(s, *t) != q["district"]:
                errs.append("P%d pad on a %s tile %s" % (q["i"], SD.district_of(s, *t), t))
        for t in pad_tiles(q, 0.12):
            if t in walk or t in roads:
                errs.append("P%d pad on / next to road tile %s" % (q["i"], t))
    # ---- files
    lay = {l["name"]: l for l in city["layers"]}
    try:
        from PIL import Image
    except ImportError:        # pragma: no cover
        Image = None
    total = 0
    for k in SD.DISTRICTS:
        l = lay.get("d_" + k)
        if l is None:
            errs.append("layer d_%s missing" % k)
            continue
        f = os.path.join(d, l["file"])
        if not os.path.exists(f):
            errs.append("file %s missing" % l["file"])
            continue
        total += os.path.getsize(f)
        if Image is not None and Image.open(f).size != (l["w"], l["h"]):
            errs.append("%s size %s != json %dx%d" % (l["name"], Image.open(f).size, l["w"], l["h"]))
        if l["x"] < 0 or l["y"] < 0 or l["x"] + l["w"] > FW or l["y"] + l["h"] > FH:
            errs.append("%s outside the frame" % l["name"])
    bg = os.path.join(d, scene["bg"])
    if Image is not None and Image.open(bg).size != (FW, FH):
        errs.append("bg size %s != frame" % (Image.open(bg).size,))
    total += os.path.getsize(bg)
    # ---- geometry
    plots = plot_rects(layers)
    zones = ui_zones(scene)
    items = [("P%d" % p["i"], xyxy(p["rect"]), p) for p in ps]
    for name, r, p in items:
        if r[0] < 0 or r[1] < 0 or r[2] > FW or r[3] > FH:
            errs.append("%s rect outside the frame %s" % (name, r))
        for lane, pr in plots.items():
            if overlaps(r, pr):
                errs.append("%s rect overlaps plot %d" % (name, lane))
        for zn, zr in zones:
            if gap(r, zr) < GAP:
                errs.append("%s rect %.0f px from %s" % (name, gap(r, zr), zn))
    for a in range(len(items)):
        for b in range(a + 1, len(items)):
            g = gap(items[a][1], items[b][1])
            if g < GAP:
                errs.append("%s - %s rects only %.0f px apart" % (items[a][0], items[b][0], g))
    for x in ds:
        if x["id"] == "core":
            continue
        z = sign_zone(x["signAnchor"])
        for zn, zr in zones:
            if gap(z, zr) < GAP:
                errs.append("sign %s %.0f px from %s" % (x["id"], gap(z, zr), zn))
        for lane, pr in plots.items():
            if overlaps(z, pr):
                errs.append("sign %s overlaps plot %d" % (x["id"], lane))
        for name, r, p in items:
            if p["district"] != x["id"] and gap(z, r) < GAP:
                errs.append("sign %s %.0f px from %s (%s)" % (x["id"], gap(z, r), name, p["district"]))
    if masks and Image is not None:
        errs += hidden_check(s, d, city, layers, scene, Image)
        errs += coverage_check(s, d, city, Image)
    return errs, info, total


def tallest_sprites():
    sp = json.load(open(os.path.join(SPRITES, "customers.json"), encoding="utf-8"))["sprites"]
    best = {}
    for k, v in sp.items():
        size = "L" if (k.startswith("b_university") or k == "site_L") else ("S" if (k.startswith("b_") or k == "site_S") else None)
        if size and (size not in best or v["anchor"][1] > best[size][1]["anchor"][1]):
            best[size] = (k, v)
    return best


def hidden_check(s, d, city, layers, scene, Image, limit=0.03):
    """Fraction of each parcel's tallest sprite / each plot's form 3 covered by objects drawn after it (larger anchor y)."""
    import numpy as np
    objs = []
    for p in scene["plots"]:
        for l in layers["layers"]:
            if l["lane"] == p["lane"] and l.get("form") == 3:
                a = np.asarray(Image.open(os.path.join(d, l["file"])).convert("RGBA").getchannel("A")) > 128
                objs.append(("plot%d" % p["lane"], p["anchor"][1], l["x"], l["y"], a))
    best = tallest_sprites()
    cache = {}
    for p in city["parcels"]:
        name, v = best[p["size"]]
        if name not in cache:
            cache[name] = np.asarray(Image.open(os.path.join(SPRITES, v["file"])).convert("RGBA").getchannel("A")) > 128
        a = cache[name]
        x0 = int(round(p["anchor"][0] - v["anchor"][0]))
        y0 = int(round(p["anchor"][1] - v["anchor"][1]))
        objs.append(("P%d" % p["i"], p["anchor"][1], x0, y0, a))
    errs = []
    for name, ay, x, y, a in objs:
        base = a.sum()
        if not base:
            continue
        cover = np.zeros_like(a)
        for n2, ay2, x2, y2, a2 in objs:
            if n2 == name or ay2 <= ay or (name.startswith("plot") and n2.startswith("plot")):
                continue
            ox, oy = x2 - x, y2 - y
            h, w = a.shape
            h2, w2 = a2.shape
            sx0, sy0 = max(0, ox), max(0, oy)
            sx1, sy1 = min(w, ox + w2), min(h, oy + h2)
            if sx0 >= sx1 or sy0 >= sy1:
                continue
            cover[sy0:sy1, sx0:sx1] |= a2[sy0 - oy:sy1 - oy, sx0 - ox:sx1 - ox]
        frac = float((a & cover).sum()) / base
        if frac > limit:
            errs.append("%s is %.1f %% hidden by objects in front" % (name, frac * 100))
    return errs


def coverage_check(s, d, city, Image):
    """Every d_<id> layer must be opaque on the centres of its district's tiles inside the frame."""
    errs = []
    lay = {l["name"]: l for l in city["layers"]}
    tiles = SD.district_tiles(s)
    for k in SD.DISTRICTS:
        l = lay.get("d_" + k)
        if l is None:
            continue
        a = Image.open(os.path.join(d, l["file"])).convert("RGBA").getchannel("A")
        bad = n = 0
        for (i, j), dd in tiles.items():
            if dd != k:
                continue
            x, y = SD.project(s, i + 0.5, j + 0.5)
            if not (0 <= x < SD.FRAME_W and 0 <= y < SD.FRAME_H):
                continue
            n += 1
            px, py = int(x) - l["x"], int(y) - l["y"]
            if not (0 <= px < l["w"] and 0 <= py < l["h"]) or a.getpixel((px, py)) < 250:
                bad += 1
        if bad:
            errs.append("d_%s transparent on %d of %d district tile centres" % (k, bad, n))
    return errs


def main():
    masks = "--masks" in sys.argv
    bad = 0
    for s in (1, 2, 3):
        errs, info, total = check_stage(s, masks)
        print("stage %d: %s (%d KB of world layers)" % (s, "OK" if not errs else "%d problems" % len(errs), total // 1024))
        for e in errs:
            print("   ERROR", e)
        for i in info:
            print("   note ", i)
        bad += len(errs)
    sys.exit(1 if bad else 0)


if __name__ == "__main__":
    main()
