"""Edge colours of the baked wild frame (run with the system Python, needs Pillow).

    python -I tools/edge_colors.py [assets_dir]          # default: assets (stage1..3)

For every assets/stages/stageN/bg.webp the mean colour of the outer BAND px along each of the four edges is stored in
scene.json as  "extend": {"top": [r, g, b], "bottom": [..], "left": [..], "right": [..]}.
The game draws mirrored copies of the frame edges outside the frame (lib/stage/world_extend.dart) and fades them to
these flat colours, so the map camera can go past the 2400 x 4500 frame without a void or a world edge.

The Blender baker (tools/stage_jobs.py) rewrites scene.json without this key: run this script again after a re-render.
"""
import json
import os
import sys

from PIL import Image

BAND = 128  # frame px of each edge that are averaged


def mean_rgb(im):
    """Mean colour of an RGB image (downsampled to 1x1 with a box filter = the exact mean up to rounding)."""
    return [int(round(v)) for v in im.resize((1, 1), Image.BOX).getpixel((0, 0))]


def edge_colors(bg_path, band=BAND):
    im = Image.open(bg_path).convert("RGB")
    w, h = im.size
    return {
        "top": mean_rgb(im.crop((0, 0, w, band))),
        "bottom": mean_rgb(im.crop((0, h - band, w, h))),
        "left": mean_rgb(im.crop((0, 0, band, h))),
        "right": mean_rgb(im.crop((w - band, 0, w, h))),
    }


def main(argv):
    assets = argv[1] if len(argv) > 1 else "assets"
    for stage in (1, 2, 3):
        d = os.path.join(assets, "stages", "stage%d" % stage)
        scene_path = os.path.join(d, "scene.json")
        with open(scene_path, encoding="utf-8") as f:
            scene = json.load(f)
        scene["extend"] = edge_colors(os.path.join(d, scene.get("bg", "bg.webp")))
        with open(scene_path, "w", encoding="utf-8") as f:
            json.dump(scene, f, indent=1)
        print("stage %d: %s" % (stage, json.dumps(scene["extend"])))


if __name__ == "__main__":
    main(sys.argv)
