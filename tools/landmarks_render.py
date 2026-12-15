"""Rework R8: renders the landmark sprites lm_<id>_<k> (k = 0 foundation ... N finished) and writes assets/sprites/landmarks.json.

    blender.exe --background --python tools/landmarks_render.py -- --models %USERPROFILE%/art-src ^
        --assets <repo>/assets --tmp <scratch> [--sprites lm_town_clock_tower,lm_lighthouse_2] [--samples 56]

Same stage camera (azimuth 45, elevation 30, 181.02 px per unit), sun, sky, L pad and shadow catcher as the parcel sprites
(tools/stage_buildings.py); only the canvas is taller (1000 x 1200, anchor 500 / 940) because landmarks are tall.  Sprites are
cropped and packed by tools/pack_webp.py; a separate manifest (landmarks.json) keeps the main sprite atlas lean.  The count of
stages per landmark is read from assets/config/landmarks.json, so the config stays the one source of truth.
"""
import json
import os
import sys
import time

TOOLS = os.path.dirname(os.path.abspath(__file__))
if TOOLS not in sys.path:
    sys.path.insert(0, TOOLS)

import stage_core as C  # noqa: E402
import render_sprites as R  # noqa: E402
import render_stage  # noqa: E402
import stage_buildings as SB  # noqa: E402
import landmark_models as LM  # noqa: E402

CANVAS = (1000, 1200, 500, 940, 7.5)


def main():
    args = render_stage.parse()
    C.ARGS = args
    R.CFG.update(models=args.models)
    os.makedirs(args.tmp, exist_ok=True)
    cfg = json.load(open(os.path.join(args.assets, "config", "landmarks.json"), encoding="utf-8"))
    sel = [s for s in (args.sprites or "").split(",") if s]
    jobs, names = [], []
    t0 = time.time()
    cw, ch, ax, ay, cat = CANVAS
    for d in cfg["landmarks"]:
        n = len(d["stages"])
        for k in range(n + 1):
            name = "lm_%s_%d" % (d["id"], k)
            if sel and not any(s in name for s in sel):
                continue
            build = LM.BUILDERS[d["id"]]
            SB.iso_scene(cw, ch, ax, ay, args.samples, cat)
            build(LM.Ctx(k, n))
            out = os.path.join(args.tmp, name + ".png")
            dt = C.render_safe(out)
            C.log("landmark %-34s %.1fs" % (name, dt))
            C.jobs_add(jobs, name, out, os.path.join(args.assets, "sprites", name + ".webp"), mode="crop", anchor=[ax, ay],
                       quality=90, edge=3)
            names.append(name)
    if not jobs:
        C.log("landmarks: nothing selected")
        return
    res = C.run_packer(jobs, "landmarks")
    mf = os.path.join(args.assets, "sprites", "landmarks.json")
    data = json.load(open(mf, encoding="utf-8")) if os.path.exists(mf) else {"sprites": {}}
    for nme in names:
        data["sprites"][nme] = {"file": res[nme]["file"], "w": res[nme]["w"], "h": res[nme]["h"], "anchor": res[nme]["anchor"]}
    data["sprites"] = dict(sorted(data["sprites"].items()))
    with open(mf, "w", encoding="utf-8") as f:
        json.dump(data, f, indent=1)
    C.log("landmarks: %d sprites, %d KB in %.1fs" % (len(names), sum(res[n]["bytes"] for n in names) // 1024, time.time() - t0))


if __name__ == "__main__":
    main()
