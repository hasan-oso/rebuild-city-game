"""Render jobs of the stage pipeline: plot layers (rubble + building forms), people, UI icons, json files.
The world (bg + district layers + city.json) is tools/stage_world.py, parcel buildings / markers tools/stage_buildings.py."""
import os
import json
import math
import random
import time

import bpy
from mathutils import Vector

import render_sprites as R
from render_sprites import *          # noqa: F401,F403
import scene_def as SD
import stage_core as C

try:                                   # buildings written by another agent (library, bank, hotel, mall, ...)
    from models_new import NEW_BUILDERS
except Exception as _e:                # ImportError or an error inside the module: skip those buildings
    NEW_BUILDERS = {}
    if not isinstance(_e, ImportError):
        print("[stage] models_new import failed:", _e)

MINE = ("bakery", "market", "well", "school", "hospital")
FORMS = (1, 2, 3)


def log(*a):
    C.log(*a)


# --------------------------------------------------------------------------
# building / rubble content
# --------------------------------------------------------------------------
def call_new_builder(bid, form):
    """models_new.NEW_BUILDERS[bid] may be fn(form) / fn() / a sequence or dict of per-form builders."""
    b = NEW_BUILDERS[bid]
    if isinstance(b, dict):
        b = b.get(form) or b.get(form - 1)
        return b()
    if isinstance(b, (list, tuple)):
        return b[form - 1]()
    try:
        return b(form)
    except TypeError:
        return b()


def wall_remnant(x, y, rot, length, h, col, seed):
    """A broken stretch of wall: low base + jagged chunks on top."""
    rng = random.Random(seed)
    m = M(col, 0.85)
    dk = M("#6f6a64", 0.9)
    box((length, 0.11, h), (x, y, PAD_Z), m, rot=(0, 0, rot), name="wall")
    ca, sa = math.cos(math.radians(rot)), math.sin(math.radians(rot))
    for k in (-1, 0, 1):
        hh = rng.uniform(0.06, 0.2)
        dx = k * length * 0.3
        box((length * 0.26, 0.11, hh), (x + dx * ca, y + dx * sa, PAD_Z + h - 0.01), m if k else dk,
            rot=(rng.uniform(-8, 8), rng.uniform(-8, 8), rot + rng.uniform(-6, 6)), name="wall")


def weed(x, y, rng, col="#5fae4e"):
    for k in range(5):
        a = rng.uniform(0, 6.28)
        box((0.02, 0.012, rng.uniform(0.08, 0.17)), (x + math.cos(a) * 0.02, y + math.sin(a) * 0.02, PAD_Z),
            M(col, 0.9), rot=(rng.uniform(-25, 25), rng.uniform(-25, 25), math.degrees(a)), name="weed")


def rubble_extras(bid, seed=5):
    """Common finishing touches of every ruined lot: broken wall corners in the building's colour, weeds."""
    cols = RUBBLE_HINT.get(bid, {}).get("cols") or RUBBLE_WALL.get(bid, ["#c9b98a"])
    rng = random.Random(seed + sum(map(ord, bid)))
    wc = RUBBLE_WALL.get(bid, cols[0])
    x0, y0 = rng.choice([(-0.62, -0.55), (-0.55, 0.62), (-0.7, 0.0)])
    wall_remnant(x0, y0, rng.choice([0, 90]), rng.uniform(0.5, 0.75), rng.uniform(0.22, 0.4), wc, seed)
    wall_remnant(x0 + 0.1, y0 + (0.7 if y0 < 0 else -0.7) * rng.uniform(0.4, 0.8), rng.choice([0, 90]),
                 rng.uniform(0.35, 0.5), rng.uniform(0.15, 0.28), wc, seed + 1)
    for _ in range(5):
        weed(rng.uniform(-0.85, 0.85), rng.uniform(-0.85, 0.85), rng)


RUBBLE_WALL = {"bakery": "#b8472c", "market": "#c9a066", "well": "#a9a9b3", "school": "#f2dc8c", "hospital": "#f2f2f0",
               "library": "#9a6a44", "bank": "#d9c27a", "hotel": "#c04a6a", "mall": "#6aaed8", "factory": "#b0583a",
               "stadium": "#4aa84a", "tower": "#7a9ad0"}


def build_content(bid, form):
    """Build the building (form 1..3) or the rubble lot (form 0) of [bid] around the world origin."""
    if form == 0:
        spec = R.SPRITES.get("rubble_" + bid)
        if spec:
            spec["fn"]()
        else:
            rubble_generic(bid)
        rubble_extras(bid)
        return True
    if bid in MINE:
        R.SPRITES["b_%s_%d" % (bid, form)]["fn"]()
        return True
    if bid in NEW_BUILDERS:
        call_new_builder(bid, form)
        return True
    return False


# hint colours / props of the future buildings that have no hand made rubble lot
RUBBLE_HINT = {
    "library": dict(cols=["#8a5a3a", "#c9a066", "#7a4a2a", "#e8d9b0", "#8a8a92"], seed=61),
    "bank": dict(cols=["#d9c27a", "#b8a25a", "#8a8a92", "#e8e0c8", "#5f7f5a"], seed=62),
    "hotel": dict(cols=["#c04a6a", "#e8c9a0", "#8a3050", "#f4efe6", "#8a8a92"], seed=63),
    "mall": dict(cols=["#4aa0d0", "#e8f4fa", "#2f78a8", "#f2b41f", "#8a8a92"], seed=64),
    "factory": dict(cols=["#8a8a95", "#c8683a", "#5a5a66", "#d9a03a", "#a9a9b3"], seed=65),
    "stadium": dict(cols=["#4aa84a", "#f4f4f2", "#2f7f3a", "#d9402f", "#9aa3ad"], seed=66),
    "tower": dict(cols=["#5a8ad0", "#c8d8ee", "#3a5a9a", "#9aa3ad", "#e8f0fa"], seed=67),
}


def rubble_generic(bid):
    h = RUBBLE_HINT.get(bid, dict(cols=["#9a9aa3", "#c9b98a", "#8a5a33"], seed=70))
    cols, seed = h["cols"], h["seed"]
    build_pad()
    dirt_overlay(seed)
    rng = random.Random(seed)
    heap(-0.1, 0.0, 0.62, 34, cols, seed)
    plank((0.30, 0.45, PAD_Z + 0.10), 0.62, (0, 12, 30))
    plank((-0.35, 0.50, PAD_Z + 0.07), 0.55, (8, -10, -25), col=WOOD_D)
    broken_crate((0.55, -0.45, PAD_Z), rot_z=rng.uniform(0, 60))
    tyre((0.62, 0.20, PAD_Z + 0.045))
    cone_model((0.72, 0.62, PAD_Z), 15)
    barrier_model((-0.8, -0.2, PAD_Z), 0)
    dead_grass(rng, 6)
    # building specific litter
    if bid == "library":
        for k in range(7):
            box((0.13, 0.09, 0.03), (0.35 + 0.05 * (k % 3), -0.7 + 0.08 * k, PAD_Z + 0.015 + 0.03 * (k % 2)),
                M(rng.choice(["#d9402f", "#2f6fd0", "#4aa84a", "#f2b41f"]), 0.7), rot=(0, 0, rng.uniform(0, 90)))
    elif bid == "bank":
        for k in range(5):
            cyl(0.04, 0.012, (0.3 + 0.06 * k, 0.75 - 0.05 * k, PAD_Z + 0.006), M("#f5c542", 0.25, 0.9), seg=10)
        box((0.3, 0.3, 0.3), (-0.55, 0.45, PAD_Z), M("#5a5a66", 0.5, 0.6), rot=(0, 8, 25))
    elif bid == "factory":
        for k in range(3):
            barrel(None, (-0.55 + 0.14 * k, -0.62 + 0.04 * k, PAD_Z), col="#c8683a")
        cyl(0.05, 0.7, (0.1, -0.75, PAD_Z + 0.06), M("#8a8a95", 0.5, 0.6), seg=8, rot=(0, 90, 20), center=True)
    elif bid == "stadium":
        sphere(0.07, (0.4, -0.75, PAD_Z + 0.07), M("#fbfbf4", 0.5), sub=2)
        box((0.06, 0.5, 0.05), (-0.55, 0.0, PAD_Z + 0.06), M("#f4f4f2", 0.5), rot=(0, 20, 5), center=True)
    elif bid == "tower":
        box((0.05, 0.05, 0.8), (-0.5, -0.5, PAD_Z + 0.06), M("#c8d8ee", 0.4, 0.7), rot=(80, 10, 30), center=True)
        box((0.05, 0.05, 0.6), (0.2, -0.78, PAD_Z + 0.06), M("#c8d8ee", 0.4, 0.7), rot=(82, -10, 70), center=True)
    elif bid == "hotel":
        box((0.5, 0.2, 0.02), (0.35, -0.6, PAD_Z + 0.015), M("#c0283a", 0.8), rot=(0, 0, 20), center=True)
    elif bid == "mall":
        for k in range(4):
            box((0.16, 0.12, 0.008), (-0.5 + 0.09 * k, -0.7, PAD_Z + 0.02 + 0.005 * k),
                M("#cfe9f7", 0.1, 0.0, alpha=0.6), rot=(rng.uniform(-10, 10), 0, rng.uniform(0, 90)), center=True)


# --------------------------------------------------------------------------
# plot layers
# --------------------------------------------------------------------------
def lane_front_deg(stage, lane):
    """Buildings face +X (screen down-left).  Lanes whose road runs in front of the +Y side are turned 90 deg."""
    return 0.0 if SD.lane_path(stage, lane)["alongGx"] else 90.0


def render_layers(stage, lanes, samples, tmp, jobs, meta):
    names = SD.STAGES[stage]["buildings"]
    cells = SD.cells(stage)
    for lane in lanes:
        bid = names[lane]
        gx, gy = cells[lane]
        ax, ay = SD.project(stage, gx, gy)
        border = C.pad_border((ax, ay))
        shift = C.shift_for(ax, ay)
        for form in (0,) + FORMS:
            t_a = time.time()
            sc = C.new_stage_scene(shift, (SD.FRAME_W, SD.FRAME_H), samples, True, border=border)
            R.shadow_catcher(4.2)
            t_b = time.time()
            ok = build_content(bid, form)
            t_c = time.time()
            if not ok:
                log("skip %s form %d (no builder yet)" % (bid, form))
                continue
            deg = lane_front_deg(stage, lane)
            if deg:
                C.rotate_content(deg)
            tag = "p%d_r" % lane if form == 0 else "p%d_f%d" % (lane, form)
            out = os.path.join(tmp, "s%d_%s.png" % (stage, tag))
            dt = C.render_safe(out)
            log("stage %d lane %d %-9s form %d  render %.1fs (scene %.1fs, build %.1fs)" % (stage, lane, bid, form, dt, t_b - t_a, t_c - t_b))
            C.jobs_add(jobs, "%d/%s" % (stage, tag), out, os.path.join(meta["dir"], tag + ".webp"),
                       mode="crop", origin=[border[0], border[1]], quality=92)
            meta["layers"].append({"lane": lane, "kind": "rubble" if form == 0 else "building",
                                   "form": form, "key": "%d/%s" % (stage, tag), "file": tag + ".webp"})


# --------------------------------------------------------------------------
# people
# --------------------------------------------------------------------------
CHAR_CANVAS = 320


def render_people(samples, tmp, assets):
    R.CHAR_H = 0.6
    jobs, names = [], []
    t0 = time.time()
    for base, model in R.TOWNSFOLK.items():
        for d in range(4):
            for f in range(2):
                nm = "%s_d%d" % (base, d) + ("" if f == 0 else "_w1")
                C.new_stage_scene((0.0, 0.0), (CHAR_CANVAS, CHAR_CANVAS), samples, True)
                R.build_char(model, d, f, base == "cust_vip")
                out = os.path.join(tmp, nm + ".png")
                C.render_safe(out)
                C.jobs_add(jobs, nm, out, os.path.join(assets, "sprites", nm + ".webp"), mode="crop",
                           anchor=[CHAR_CANVAS / 2, CHAR_CANVAS / 2], quality=92)
                names.append(nm)
    res = C.run_packer(jobs, "people")
    data = {"tile": {"w": 256}, "pxPerUnit": round(SD.PX_PER_UNIT, 4), "charHeightUnits": R.CHAR_H,
            "dirs": {"d0": "+gx (screen down-right)", "d1": "-gx (up-left)", "d2": "+gy (down-left)",
                     "d3": "-gy (up-right)"},
            "sprites": {n: {"file": res[n]["file"], "w": res[n]["w"], "h": res[n]["h"], "anchor": res[n]["anchor"]}
                        for n in names}}
    cj = os.path.join(assets, "sprites", "customers.json")
    if os.path.exists(cj):          # keep the entries of the extras job (portraits, icons, ambient sprites)
        for k, v in json.load(open(cj, encoding="utf-8")).get("sprites", {}).items():
            if k not in data["sprites"] and not k.startswith("cust_"):
                data["sprites"][k] = v
    with open(cj, "w", encoding="utf-8") as f:
        json.dump(data, f, indent=1)
    log("people: %d sprites in %.1fs" % (len(names), time.time() - t0))


# --------------------------------------------------------------------------
# UI icons
# --------------------------------------------------------------------------
def star_prism(r_out, r_in, depth, pos, mat, rot=(0, 0, 0), points=5, name="star"):
    import bmesh
    bm = bmesh.new()
    top, bot = [], []
    for i in range(points * 2):
        a = math.pi / 2 + math.pi * i / points
        r = r_out if i % 2 == 0 else r_in
        top.append(bm.verts.new((r * math.cos(a), r * math.sin(a), depth)))
        bot.append(bm.verts.new((r * math.cos(a), r * math.sin(a), 0)))
    bm.faces.new(top)
    bm.faces.new(list(reversed(bot)))
    n = len(top)
    for i in range(n):
        bm.faces.new((bot[i], bot[(i + 1) % n], top[(i + 1) % n], top[i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return R._finish(name, bm, mat, pos, rot)


def ui_light(scene):
    """Extra soft box lights so metals have something to reflect."""
    for loc, en, size in (((6, -3, 5), 260, 5), ((-4, 5, 4), 90, 4)):
        ld = bpy.data.lights.new("box", "AREA")
        ld.energy = en
        ld.size = size
        ld.color = (1.0, 0.97, 0.9)
        lo = bpy.data.objects.new("box", ld)
        scene.collection.objects.link(lo)
        lo.location = loc
        d = (Vector((0, 0, 0.5)) - Vector(loc)).normalized()
        lo.rotation_euler = d.to_track_quat("-Z", "Y").to_euler()


def render_ui(samples, tmp, assets):
    jobs = []
    # --- coin: upright, facing the camera a little from the side
    sc = C.new_stage_scene((0.0, 0.0), (256, 256), samples, True, sky=1.2)
    sc.render.resolution_x = sc.render.resolution_y = 256
    sc.camera.data.ortho_scale = 1.34
    C.aim_camera(sc.camera, az=30, el=14, target=(0, 0, 0.5))
    ui_light(sc)
    gold = M("#ffbf24", 0.22, 1.0)
    gold_d = M("#e0950f", 0.32, 1.0)
    gold_l = M("#fff0a0", 0.18, 1.0)
    g = group("coin", pos=(0, 0, 0.5), rot=(0, 0, 0))
    # coin axis along +X: rotate a Z-cylinder by 90 deg about Y
    cyl(0.5, 0.09, (0, 0, 0), gold, seg=48, rot=(0, 90, 0), center=True, parent=g)
    cyl(0.5, 0.115, (0, 0, 0), gold_l, seg=48, rot=(0, 90, 0), center=True, parent=g, radius_top=0.5)
    cyl(0.425, 0.125, (0, 0, 0), gold_d, seg=48, rot=(0, 90, 0), center=True, parent=g)
    cyl(0.40, 0.131, (0, 0, 0), gold, seg=48, rot=(0, 90, 0), center=True, parent=g)
    s = star_prism(0.27, 0.115, 0.03, (0.066, 0, 0.0), gold_l, rot=(90, 0, 90), name="star")
    s.parent = g
    for k in range(24):
        a = 2 * math.pi * k / 24
        box((0.02, 0.016, 0.05), (0.066, math.cos(a) * 0.45, math.sin(a) * 0.45), gold_d,
            rot=(math.degrees(a) - 90, 0, 0), center=True, parent=g)
    R.shadow_catcher(2.0)
    out = os.path.join(tmp, "ui_coin.png")
    C.render_safe(out)
    C.jobs_add(jobs, "ui_coin", out, os.path.join(assets, "sprites", "ui_coin.webp"), mode="crop", quality=94)
    # --- cash stack
    sc = C.new_stage_scene((0.0, 0.0), (256, 256), samples, True)
    sc.camera.data.ortho_scale = 1.55
    C.aim_camera(sc.camera, az=35, el=32)
    paper = M("#8fd37f", 0.55)
    dark = M("#4f9a52", 0.55)
    light = M("#d8f2c4", 0.5)
    rng = random.Random(4)
    z = 0.0
    for k in range(11):
        box((0.86, 0.42, 0.014), (rng.uniform(-0.012, 0.012), rng.uniform(-0.012, 0.012), z), paper,
            rot=(0, 0, rng.uniform(-3, 3)), name="bill")
        z += 0.0135
    top = z
    box((0.78, 0.34, 0.003), (0, 0, top + 0.001), dark, name="bill_border")
    box((0.72, 0.28, 0.0035), (0, 0, top + 0.0015), paper, name="bill_inner")
    cyl(0.09, 0.004, (0, 0, top + 0.002), light, seg=20, name="bill_seal")
    cyl(0.055, 0.0045, (0, 0, top + 0.002), dark, seg=20, name="bill_seal2")
    for sx in (-1, 1):
        for sy in (-1, 1):
            cyl(0.03, 0.004, (sx * 0.31, sy * 0.11, top + 0.002), light, seg=10)
    # paper band
    box((0.14, 0.45, z + 0.012), (0.0, 0, -0.005), M("#f2e3b3", 0.7), name="band")
    box((0.145, 0.455, 0.004), (0.0, 0, top + 0.005), M("#d9402f", 0.6), name="band_red")
    # a second, smaller stack and a loose bill
    z2 = 0.0
    for k in range(6):
        box((0.80, 0.40, 0.014), (0.18 + rng.uniform(-0.01, 0.01), 0.48 + rng.uniform(-0.01, 0.01), z2), paper,
            rot=(0, 0, rng.uniform(-5, 5) + 8), name="bill")
        z2 += 0.0135
    box((0.13, 0.43, z2 + 0.01), (0.18, 0.48, -0.004), M("#f2e3b3", 0.7), rot=(0, 0, 8), name="band")
    box((0.80, 0.40, 0.014), (-0.1, -0.5, 0.0), paper, rot=(0, 0, -14), name="bill")
    R.shadow_catcher(2.4)
    out = os.path.join(tmp, "ui_cash.png")
    C.render_safe(out)
    C.jobs_add(jobs, "ui_cash", out, os.path.join(assets, "sprites", "ui_cash.webp"), mode="crop", quality=94)
    C.run_packer(jobs, "ui")


# --------------------------------------------------------------------------
# driver
# --------------------------------------------------------------------------
def write_json(path, data):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w", encoding="utf-8") as f:
        json.dump(data, f, indent=1)


def run(args, stages, parts):
    assets = args.assets
    tmp = args.tmp
    lanes_sel = [int(x) for x in args.lane.split(",") if x != ""]
    for st in stages:
        sdir = os.path.join(assets, "stages", "stage%d" % st)
        os.makedirs(sdir, exist_ok=True)
        write_json(os.path.join(sdir, "scene.json"), SD.scene_json(st))
        if "layers" in parts:
            jobs, meta = [], {"dir": sdir, "layers": []}
            lanes = lanes_sel or list(range(len(SD.cells(st))))
            t0 = time.time()
            render_layers(st, lanes, args.samples, tmp, jobs, meta)
            res = C.run_packer(jobs, "layers_s%d" % st) if jobs else {}
            lp = os.path.join(sdir, "layers.json")
            old = json.load(open(lp, encoding="utf-8"))["layers"] if (lanes_sel and os.path.exists(lp)) else []
            keep = [l for l in old if l["lane"] not in lanes]
            new = []
            for l in meta["layers"]:
                r = res[l["key"]]
                e = {"lane": l["lane"], "kind": l["kind"]}
                if l["kind"] == "building":
                    e["form"] = l["form"]
                e.update(file=l["file"], x=r["x"], y=r["y"], w=r["w"], h=r["h"])
                new.append(e)
            allv = sorted(keep + new, key=lambda e: (e["lane"], e["kind"] != "rubble", e.get("form", 0)))
            write_json(lp, {"stage": st, "layers": allv})
            log("stage %d layers done in %.1fs" % (st, time.time() - t0))
    if parts & {"world", "bg"}:                 # wild base + developed districts + city.json v2 (tools/stage_world.py)
        import stage_world
        stage_world.run(args, stages)
    if "people" in parts:
        render_people(max(16, args.samples * 2 // 3), tmp, assets)
    if "ui" in parts:
        render_ui(args.samples + 16, tmp, assets)
