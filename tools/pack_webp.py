"""PNG -> WebP packer for the Blender renders (needs Pillow, run with the system Python).

    python -I tools/pack_webp.py jobs.json results.json

jobs.json: {"jobs": [{"key": str, "src": png, "dst": webp, "mode": "crop" | "full",
                      "origin": [x, y]        # frame px of the PNG's top-left corner (crop mode, optional)
                      "anchor": [x, y]        # a point in PNG px that must be reported relative to the crop (optional)
                      "quality": 92, "pad": 2, "clean": 22, "edge": 0}]}   (full mode: "clean" is optional, no default;
                      "edge": clear that many border pixels first - crop mode)
results.json: {key: {"file": name, "x": .., "y": .., "w": .., "h": .., "anchor": [..], "bytes": n}}
crop mode: faint alpha (<= clean/255) is removed (soft threshold), the image is trimmed to its alpha bounding box + pad px.
"""
import json
import os
import sys

from PIL import Image, ImageFilter


def pack(job):
    im = Image.open(job["src"]).convert("RGBA")
    q = int(job.get("quality", 92))
    res = {"file": os.path.basename(job["dst"])}
    if job.get("mode", "crop") == "crop":
        clean = int(job.get("clean", 22))
        # soft threshold: kills the faint noise of the shadow catcher without leaving a visible edge
        a = im.getchannel("A").point(lambda v: 0 if v <= clean else int((v - clean) * 255 / (255 - clean)))
        edge = int(job.get("edge", 0))
        if edge:                # drop the faint shadow-catcher / denoiser fringe on the render-border pixels
            from PIL import ImageDraw
            ImageDraw.Draw(a).rectangle((0, 0, a.width - 1, a.height - 1), outline=0, width=edge)
        im.putalpha(a)
        # transparent pixels get a neutral colour so lossy compression does not bleed garbage in
        # bounding box of the visible content; a 3x3 median removes isolated noise pixels first
        bb = a.filter(ImageFilter.MedianFilter(3)).point(lambda v: 255 if v > 0 else 0).getbbox()
        if bb is None:
            bb = (0, 0, 1, 1)
        pad = int(job.get("pad", 2))
        x0, y0 = max(0, bb[0] - pad), max(0, bb[1] - pad)
        x1, y1 = min(im.width, bb[2] + pad), min(im.height, bb[3] + pad)
        im = im.crop((x0, y0, x1, y1))
    else:
        x0 = y0 = 0
        if "clean" in job:      # optional (full mode): drop the faint alpha haze of a shadow catcher
            clean = int(job["clean"])
            im.putalpha(im.getchannel("A").point(lambda v: 0 if v <= clean else int((v - clean) * 255 / (255 - clean))))
    ox, oy = job.get("origin", [0, 0])
    res.update(x=ox + x0, y=oy + y0, w=im.width, h=im.height)
    if "anchor" in job:
        res["anchor"] = [round(job["anchor"][0] - x0, 2), round(job["anchor"][1] - y0, 2)]
    os.makedirs(os.path.dirname(job["dst"]), exist_ok=True)
    if job.get("mode") == "full" and im.getchannel("A").getextrema()[0] == 255:
        im.convert("RGB").save(job["dst"], "WEBP", quality=q, method=4)
    else:
        im.save(job["dst"], "WEBP", quality=q, alpha_quality=100, method=4, exact=False)
    res["bytes"] = os.path.getsize(job["dst"])
    return res


def main():
    jobs = json.load(open(sys.argv[1], encoding="utf-8"))["jobs"]
    out = {}
    for j in jobs:
        out[j["key"]] = pack(j)
    json.dump(out, open(sys.argv[2], "w", encoding="utf-8"), indent=1)
    print("packed", len(out), "files,", sum(r["bytes"] for r in out.values()) // 1024, "KB")


if __name__ == "__main__":
    main()
