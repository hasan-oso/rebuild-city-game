"""Omranha stage renderer (Blender, background mode) - entry point.

Renders, for stage 1..3, everything described in docs/visual-contract.md:
  --only world (tools/stage_world.py; alias bg): stageN/bg.webp (wild base, core developed), d_{north,west,east,south}.webp
             (developed districts), scene.json, city.json (schema v2: districts + parcels)
  --only layers: stageN/p{lane}_r.webp, p{lane}_f{1,2,3}.webp, layers.json
  --only buildings (tools/stage_buildings.py): sprites b_<type>_<level>, site_S, site_L -> customers.json
  --only markers (tools/stage_buildings.py + tools/city_icons.py): parcel_sign, land_sign, ic_face_0..4, ic_needs,
             ic_advisor, ic_budget -> customers.json
  --only people / ui: assets/sprites/cust_*.webp + customers.json, ui_coin.webp, ui_cash.webp
  --only extras (tools/stage_extras.py): portraits, 3D UI icons and ambient sprites, appended to customers.json
             (+ City Life icons ic_*, problem markers pb_*, project icons pj_* from tools/city_icons.py)

    blender.exe --background --python tools/render_stage.py -- ^
        --models C:/Users/.../art-src --assets C:/.../game/assets --tmp C:/.../scratch ^
        [--stage 1,2,3] [--only world,layers,buildings,markers,people,ui,extras] [--samples 48] [--lane 0,1]
        [--sprites b_house,site_] [--extras ui_,amb_,ic_,pb_,pj_] [--preview 0.25] [--cpu] [--verify]

Numbers (frame, tile, camera shift ...) come from tools/scene_def.py.  Cycles runs on the GPU (OptiX, then
CUDA) and falls back to the CPU when a render fails (e.g. out of memory on the 4 GB card).  Blender writes
PNGs to --tmp; tools/pack_webp.py (Pillow, system python) crops/encodes them to WebP.
Modules: stage_core (device/camera/light/render), stage_env + stage_env_scenes + stage_world (worlds),
stage_jobs (layers, people, ui), stage_buildings (parcel sprites, markers), stage_extras + city_icons (icons).
"""
import os
import sys
import time
import argparse

TOOLS = os.path.dirname(os.path.abspath(__file__))
if TOOLS not in sys.path:
    sys.path.insert(0, TOOLS)

import stage_core as C
import render_sprites as R


def parse():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    ap = argparse.ArgumentParser()
    ap.add_argument("--models", default=R.CFG["models"])
    ap.add_argument("--assets", default=os.path.join(os.path.dirname(TOOLS), "assets"))
    ap.add_argument("--tmp", default=os.path.join(os.environ.get("TEMP", "."), "omranha_render"))
    ap.add_argument("--stage", default="1,2,3")
    ap.add_argument("--only", default="world,layers,buildings,markers,people,ui,extras")
    ap.add_argument("--extras", default="", help="comma separated name parts of the extras jobs (default all)")
    ap.add_argument("--lane", default="", help="comma separated lanes (default all)")
    ap.add_argument("--sprites", default="", help="comma separated name parts of the buildings / markers jobs")
    ap.add_argument("--samples", type=int, default=48)
    ap.add_argument("--pyexe", default=r"%USERPROFILE%\AppData\Local\Programs\Python\Python311\python.exe")
    ap.add_argument("--preview", type=float, default=0.0, help="render the backgrounds at this scale (e.g. 0.25), PNG only")
    ap.add_argument("--cpu", action="store_true")
    ap.add_argument("--verify", action="store_true")
    return ap.parse_args(argv)


def main():
    args = parse()
    C.ARGS = args
    R.CFG.update(models=args.models)
    os.makedirs(args.tmp, exist_ok=True)
    stages = [int(s) for s in args.stage.split(",") if s]
    parts = set(args.only.split(","))
    t0 = time.time()
    if args.verify:
        for s in stages:
            C.verify(s)
        return
    import stage_jobs
    rest = parts - {"extras", "buildings", "markers"}
    if rest:
        stage_jobs.run(args, stages, rest)
    if parts & {"buildings", "markers"}:
        import stage_buildings
        stage_buildings.run(args, parts)
    if "extras" in parts:
        import stage_extras
        stage_extras.run(args, parts)
    C.log("TOTAL %.1f s" % (time.time() - t0))
    for t in C.STATE["timings"]:
        C.log("  %-28s %6.1fs %s" % t)


if __name__ == "__main__":
    main()
