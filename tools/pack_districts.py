"""Cut the developed districts out of the 'dev' world render (system Python: Pillow + numpy).

    python -I tools/pack_districts.py STAGE wild.png dev.png assets/stages/stageN results.json [quality]

* bg.webp      = the wild render (core developed, districts wild), opaque.
* d_<id>.webp  = the dev render where district <id> differs from the wild one: every pixel whose ground point lies on a
                 tile of the district (2x2 supersampled -> anti-aliased tile-diamond edges), plus the CORE pixels near
                 the district that change when it is developed (shadows, road ends, roofs rising over the boundary),
                 found by differencing the two renders (dilated + feathered) and given to the nearest district.
                 Cropped to the alpha bounding box + 2 px like the plot layers; x / y = top-left in frame px.
Drawing bg + any subset of the d_ layers (in any order) shows the dev render where a bought district is and the wild
render elsewhere, because every layer is a cut of the same dev image.
"""
import json
import math
import os
import sys

import numpy as np
from PIL import Image, ImageFilter

TOOLS = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, TOOLS)
import scene_def as SD   # noqa: E402

IDS = ("core",) + SD.DISTRICTS
DIFF_T = 14            # max |dev - wild| over RGB counted as a real change (denoiser noise stays below ~6)
REACH = 700            # core pixels further than this (px) from every district never change


def region_cover(stage, w, h):
    """float32 (len(IDS), h, w) coverage of every district (2x2 samples per pixel)."""
    tiles = SD.district_tiles(stage)
    i0, i1, j0, j1 = SD.tile_range(stage)
    lut = np.full((i1 - i0 + 3, j1 - j0 + 3), 0, np.int8)
    for (i, j), d in tiles.items():
        lut[i - i0 + 1, j - j0 + 1] = IDS.index(d)
    x0, y0 = SD.origin(stage)
    cov = np.zeros((len(IDS), h, w), np.float32)
    xs = np.arange(w, dtype=np.float64)
    for r0 in range(0, h, 512):
        r1 = min(h, r0 + 512)
        ys = np.arange(r0, r1, dtype=np.float64)
        for sx in (0.25, 0.75):
            for sy in (0.25, 0.75):
                u = (xs[None, :] + sx - x0) / (SD.TW / 2)
                v = (ys[:, None] + sy - y0) / (SD.TW / 4)
                gi = np.floor((u + v) / 2).astype(np.int64) - i0 + 1
                gj = np.floor((v - u) / 2).astype(np.int64) - j0 + 1
                gi = np.clip(gi, 0, lut.shape[0] - 1)
                gj = np.clip(gj, 0, lut.shape[1] - 1)
                r = lut[gi, gj]
                for k in range(len(IDS)):
                    cov[k, r0:r1] += (r == k) * 0.25
    return cov


def nearest_district(stage, w, h):
    """int8 (h, w): for core pixels the nearest district (by tile centre, within REACH), else -1."""
    tiles = SD.district_tiles(stage)
    i0, i1, j0, j1 = SD.tile_range(stage)
    lut = np.full((i1 - i0 + 3, j1 - j0 + 3), -1, np.int8)
    dist_tiles = [(SD.project(stage, i + 0.5, j + 0.5), IDS.index(d)) for (i, j), d in tiles.items() if d != "core"]
    pts = np.array([p for p, _ in dist_tiles])
    ids = np.array([k for _, k in dist_tiles])
    for (i, j), d in tiles.items():
        if d != "core":
            continue
        cx, cy = SD.project(stage, i + 0.5, j + 0.5)
        dd = (pts[:, 0] - cx) ** 2 + ((pts[:, 1] - cy) * 1.0) ** 2
        k = int(np.argmin(dd))
        if dd[k] <= REACH ** 2:
            lut[i - i0 + 1, j - j0 + 1] = ids[k]
    x0, y0 = SD.origin(stage)
    out = np.full((h, w), -1, np.int8)
    xs = np.arange(w, dtype=np.float64) + 0.5
    for r0 in range(0, h, 512):
        r1 = min(h, r0 + 512)
        ys = np.arange(r0, r1, dtype=np.float64) + 0.5
        u = (xs[None, :] - x0) / (SD.TW / 2)
        v = (ys[:, None] - y0) / (SD.TW / 4)
        gi = np.clip(np.floor((u + v) / 2).astype(np.int64) - i0 + 1, 0, lut.shape[0] - 1)
        gj = np.clip(np.floor((v - u) / 2).astype(np.int64) - j0 + 1, 0, lut.shape[1] - 1)
        out[r0:r1] = lut[gi, gj]
    return out


def save_layer(rgb, alpha, path, quality):
    a = (np.clip(alpha, 0, 1) * 255 + 0.5).astype(np.uint8)
    ys, xs = np.nonzero(a > 0)
    if len(xs) == 0:
        return None
    x0, x1 = max(0, xs.min() - 2), min(a.shape[1], xs.max() + 3)
    y0, y1 = max(0, ys.min() - 2), min(a.shape[0], ys.max() + 3)
    im = Image.fromarray(np.dstack([rgb[y0:y1, x0:x1], a[y0:y1, x0:x1]]).astype(np.uint8), "RGBA")
    im.save(path, "WEBP", quality=quality, alpha_quality=100, method=5, exact=False)
    return {"file": os.path.basename(path), "x": int(x0), "y": int(y0), "w": int(x1 - x0), "h": int(y1 - y0),
            "bytes": os.path.getsize(path)}


def main():
    stage, wild_p, dev_p, sdir, out_p = int(sys.argv[1]), sys.argv[2], sys.argv[3], sys.argv[4], sys.argv[5]
    q = int(sys.argv[6]) if len(sys.argv) > 6 else 90
    wild = np.asarray(Image.open(wild_p).convert("RGB"))
    dev = np.asarray(Image.open(dev_p).convert("RGB"))
    h, w = wild.shape[:2]
    assert (w, h) == (SD.FRAME_W, SD.FRAME_H), (w, h)
    res = {}
    Image.fromarray(wild).save(os.path.join(sdir, "bg.webp"), "WEBP", quality=92, method=5)
    res["bg"] = {"file": "bg.webp", "x": 0, "y": 0, "w": w, "h": h, "bytes": os.path.getsize(os.path.join(sdir, "bg.webp"))}
    cov = region_cover(stage, w, h)
    diff = np.abs(dev.astype(np.int16) - wild.astype(np.int16)).max(axis=2)
    m = Image.fromarray(((diff > DIFF_T) * 255).astype(np.uint8))
    m = m.filter(ImageFilter.MedianFilter(3)).filter(ImageFilter.MaxFilter(7)).filter(ImageFilter.GaussianBlur(2.0))
    md = np.asarray(m, dtype=np.float32) / 255.0
    near = nearest_district(stage, w, h)
    core = cov[0]
    for k, d in enumerate(IDS):
        if d == "core":
            continue
        alpha = cov[k] + np.minimum(md * 1.6, 1.0) * core * (near == k)
        r = save_layer(dev, alpha, os.path.join(sdir, "d_%s.webp" % d), q)
        if r:
            res["d_" + d] = r
    # report how much of the core changes at all (sanity: the core must be identical in both worlds)
    far = (core > 0.99) & (near < 0)
    res["_core_far_changed"] = float(((diff > DIFF_T) & far).sum()) / max(1.0, float(far.sum()))
    json.dump(res, open(out_p, "w", encoding="utf-8"), indent=1)
    kb = sum(v["bytes"] for k, v in res.items() if not k.startswith("_")) // 1024
    print("stage %d: bg + %d district layers, %d KB, far core changed %.4f %%" %
          (stage, len([k for k in res if k.startswith("d_")]), kb, res["_core_far_changed"] * 100))


if __name__ == "__main__":
    main()
