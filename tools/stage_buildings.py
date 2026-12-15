"""Mayor Campaign sprites (job groups `buildings` and `markers` of tools/render_stage.py).

    blender.exe --background --python tools/render_stage.py -- --only buildings,markers [--sprites b_house,site_]

buildings: b_<type>_<level> (house / school / clinic / waste / park / power / water / police / firestation 1..3 on the S pad, university 1..2 on the L pad),
           site_S, site_L - rendered with the STAGE camera (azimuth 45, elevation 30, 181.02 px per unit) and the stage
           sun / sky, transparent with the soft contact shadow of a shadow catcher; anchor = ground centre of the pad.
markers:   parcel_sign (128 px canvas) and land_sign (192 px canvas), same iso camera, anchor = foot of the post;
           ic_face_0..4, ic_needs, ic_advisor, ic_budget (256 px icons in the ic_* style of tools/city_icons.py,
           anchor = centre).
All are packed by tools/pack_webp.py into assets/sprites/ and merged into customers.json -> sprites (other entries kept).
"""
import json
import math
import os
import time

import bpy

import render_sprites as R
from render_sprites import M, box, cyl, cone, sphere, group
import scene_def as SD
import stage_core as C
import models_new as MN
import parcel_models as PM
import utility_models as UM
import trade_models as TM

# Classic P2: power / water / police / firestation (3 levels, S pad) join the parcel buildings
PM.BUILDERS.update(UM.BUILDERS)
PM.LEVELS.update({t: 3 for t in UM.BUILDERS})
# Rework R1: shop / workshop (income buildings, 3 levels, S pad)
PM.BUILDERS.update(TM.BUILDERS)
PM.LEVELS.update({t: 3 for t in TM.BUILDERS})


def log(*a):
    C.log(*a)


def iso_scene(cw, ch, ax, ay, samples, catcher):
    """Stage camera on a cw x ch canvas with world (0, 0, 0) at canvas pixel (ax, ay)."""
    shift = ((cw / 2.0 - ax) / cw, (ay - ch / 2.0) / cw)
    sc = C.new_stage_scene(shift, (cw, ch), samples, True, ortho=cw / SD.PX_PER_UNIT)
    if catcher:
        R.shadow_catcher(catcher)
    return sc


# canvas (w, h) and anchor pixel per footprint
CANVAS = {"S": (560, 600, 280, 460, 4.4), "L": (1000, 860, 500, 640, 7.5)}


def building_jobs():
    out = []
    for t, f in PM.BUILDERS.items():
        size = PM.SIZE.get(t, "S")
        for lv in range(1, PM.LEVELS[t] + 1):
            out.append(("b_%s_%d" % (t, lv), size, (lambda f=f, lv=lv, size=size: f(lv, SD.PARCEL_TILES[size]))))
    for size in ("S", "L"):
        out.append(("site_" + size, size, (lambda size=size: PM.site(SD.PARCEL_TILES[size]))))
    return out


def render_buildings(args, sel, tmp, assets, jobs, names):
    for name, size, fn in building_jobs():
        if sel and not any(s in name for s in sel):
            continue
        cw, ch, ax, ay, cat = CANVAS[size]
        iso_scene(cw, ch, ax, ay, args.samples, cat)
        fn()
        out = os.path.join(tmp, name + ".png")
        dt = C.render_safe(out)
        log("sprite %-16s %.1fs" % (name, dt))
        C.jobs_add(jobs, name, out, os.path.join(assets, "sprites", name + ".webp"), mode="crop", anchor=[ax, ay],
                   quality=92, edge=3)
        names.append(name)


# --------------------------------------------------------------------------
# signs (iso)
# --------------------------------------------------------------------------
def pictogram_house(g, x, y, z, s, col="#3aa84a"):
    """Flat house pictogram on a board whose face is +X in group space."""
    m = M(col, 0.5)
    box((0.02, 0.14 * s, 0.1 * s), (x, y, z), m, parent=g)
    MN.tri_prism(0.02, 0.2 * s, 0.09 * s, (x, y, z + 0.1 * s), m).parent = g


def coin_on(g, x, y, z, r):
    cyl(r, 0.02, (x, y, z), M("#ffbf24", 0.25, 0.9), seg=24, rot=(0, 90, 0), center=True, parent=g)
    cyl(r * 0.7, 0.026, (x, y, z), M("#e0950f", 0.3, 0.9), seg=24, rot=(0, 90, 0), center=True, parent=g)
    cyl(r * 0.6, 0.03, (x, y, z), M("#ffd75a", 0.25, 0.9), seg=24, rot=(0, 90, 0), center=True, parent=g)


def parcel_sign():
    """Small 'for sale' sign: wooden post, cream board with a red frame, green house + gold coin (no text)."""
    g = group("psign", pos=(0, 0, 0), rot=(0, 0, 38), scale=1.22)
    wood, wood_d = M("#9a6a3e", 0.85), M("#7a4f2c", 0.85)
    box((0.05, 0.05, 0.62), (0, 0, 0), wood_d, parent=g)
    box((0.035, 0.46, 0.32), (0.03, 0, 0.28), M("#d9402f", 0.55), parent=g)
    box((0.042, 0.40, 0.26), (0.033, 0, 0.31), M("#fff6e0", 0.6), parent=g)
    pictogram_house(g, 0.055, -0.09, 0.355, 1.0)
    coin_on(g, 0.06, 0.1, 0.44, 0.07)
    box((0.07, 0.07, 0.03), (0, 0, 0.62), wood, parent=g)
    # small dirt mound + grass at the foot
    sphere(0.09, (0, 0, -0.03), M("#a27445", 0.95), sub=2, scale=(1.2, 1.2, 0.45))
    R.tuft(0.08, -0.06, 0.0, 0.035)


def land_sign():
    """District for-sale board: two posts, a wide board with a map pictogram (green land, red flag, gold coin) and a
    pennant on top (no text)."""
    g = group("lsign", pos=(0, 0, 0), rot=(0, 0, 38), scale=1.12)
    wood, wood_d = M("#9a6a3e", 0.85), M("#7a4f2c", 0.85)
    for y in (-0.36, 0.36):
        box((0.06, 0.06, 0.95), (0, y, 0), wood_d, parent=g)
    box((0.04, 0.92, 0.5), (0.035, 0, 0.36), M("#2f6fd0", 0.5), parent=g)
    box((0.048, 0.84, 0.42), (0.04, 0, 0.40), M("#fff6e0", 0.6), parent=g)
    # map: green land blob with a river and a red flag
    box((0.02, 0.56, 0.26), (0.064, -0.08, 0.46), M("#6cc04a", 0.6), parent=g)
    box((0.022, 0.07, 0.26), (0.066, -0.02, 0.46), M("#35a7f2", 0.4), parent=g)
    cyl(0.008, 0.2, (0.08, -0.22, 0.52), M("#5a3a20", 0.6), seg=6, parent=g)
    box((0.012, 0.1, 0.06), (0.08, -0.17, 0.66), M("#d9402f", 0.5), parent=g)
    coin_on(g, 0.075, 0.28, 0.6, 0.085)
    box((0.08, 0.98, 0.04), (0.02, 0, 0.88), wood, parent=g)
    # pennant
    cyl(0.012, 0.3, (0, 0.36, 0.92), M("#cfd3d8", 0.4, 0.6), seg=6, parent=g)
    MN.tri_prism(0.01, 0.18, 0.1, (0, 0.45, 1.12), M("#d9402f", 0.6), rot=(0, 90, 0)).parent = g
    sphere(0.12, (0, 0, -0.04), M("#a27445", 0.95), sub=2, scale=(2.6, 1.3, 0.4))
    R.tuft(0.12, -0.3, 0.0, 0.04)
    R.tuft(-0.05, 0.38, 0.0, 0.04)


SIGNS = [("parcel_sign", parcel_sign, (128, 128, 64, 112, 1.6)),
         ("land_sign", land_sign, (192, 192, 96, 168, 2.4))]


def render_signs(args, sel, tmp, assets, jobs, names):
    for name, fn, (cw, ch, ax, ay, cat) in SIGNS:
        if sel and not any(s in name for s in sel):
            continue
        iso_scene(cw, ch, ax, ay, args.samples + 16, cat)
        fn()
        out = os.path.join(tmp, name + ".png")
        C.render_safe(out)
        # uncropped (fixed canvas) so the anchor stays where the contract says: the post foot
        C.jobs_add(jobs, name, out, os.path.join(assets, "sprites", name + ".webp"), mode="full", anchor=[ax, ay],
                   quality=92, clean=30)
        names.append(name)


def render_icons(args, sel, tmp, assets, jobs, names):
    import city_icons
    for key, fn in city_icons.MARKER_JOBS:
        if sel and not any(s in key or key in s for s in sel):
            continue
        for name, png, w, h in fn(args.samples + 16, tmp):
            C.jobs_add(jobs, name, png, os.path.join(assets, "sprites", name + ".webp"), mode="full",
                       anchor=[w / 2.0, h / 2.0], quality=92, clean=30)
            names.append(name)


def run(args, parts):
    t0 = time.time()
    sel = [s for s in (getattr(args, "sprites", "") or "").split(",") if s]
    tmp, assets = args.tmp, args.assets
    jobs, names = [], []
    if "buildings" in parts:
        render_buildings(args, sel, tmp, assets, jobs, names)
    if "markers" in parts:
        render_signs(args, sel, tmp, assets, jobs, names)
        render_icons(args, sel, tmp, assets, jobs, names)
    if not jobs:
        log("buildings/markers: nothing selected")
        return
    res = C.run_packer(jobs, "parcels")
    cj = os.path.join(assets, "sprites", "customers.json")
    data = json.load(open(cj, encoding="utf-8")) if os.path.exists(cj) else {"sprites": {}}
    for n in names:
        data["sprites"][n] = {"file": res[n]["file"], "w": res[n]["w"], "h": res[n]["h"], "anchor": res[n]["anchor"]}
    with open(cj, "w", encoding="utf-8") as f:
        json.dump(data, f, indent=1)
    kb = sum(res[n]["bytes"] for n in names) // 1024
    log("buildings/markers: %d sprites, %d KB in %.1fs" % (len(names), kb, time.time() - t0))
    for n in names:
        if n.startswith(("b_", "site_")):
            log("   %-16s %dx%d anchor %s" % (n, res[n]["w"], res[n]["h"], res[n]["anchor"]))
