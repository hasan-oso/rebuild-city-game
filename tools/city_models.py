"""City Life lot models (Blender python, bpy): housing lots (empty + 3 levels) and civic landmarks.

Used by tools/parcel_models.py (and formerly the City Life lot job) after stage_core.new_stage_scene (camera shifted so that world (0, 0, 0) is the lot's
anchor).  Conventions are those of render_sprites / models_new: origin = centre of the lot pad, world +X = front
(screen down-left), +Y = right side (screen down-right); lots that face +Y are rotated afterwards by the caller.
Kenney CC0 models: City Kit Suburban (houses), City Kit Commercial (apartment blocks), Nature Kit (park trees);
everything else is built from primitives (render_sprites / models_new helpers).

    build_house(stage, i, level, L)      level 0 = empty lot with a "for rent" sign, 1 house, 2 bigger house, 3 apartments
    build_civic(stage, cid, size)        clinic, schoolhouse, park, recycling, university
"""
import math
import random

import bpy

import render_sprites as R
from render_sprites import M, box, cyl, cone, sphere, group, import_model, bbox, hierarchy
import models_new as MN
from models_new import Batch, Wins, plate, column_row, steps_x, tri_prism

LZ = 0.07          # top of every lot pad (houses and landmarks stand here)
NAT = "nature-kit"

# per stage: pad rim / garden / path colours, roof and wall tints (lot i takes entry i % n)
STYLE = {
    1: dict(rim="#9a7b52", garden="#79c457", path="#d2aa6c", dirt="#b98a55", dirt_d="#a27445",
            roofs=["#c8453a", "#e0832f", "#8e3b2c", "#d9a62f"], walls=["#f6e7b5", "#fdf3e0", "#f3d3d0", "#ead9b0"]),
    2: dict(rim="#b9b5aa", garden="#7ccd58", path="#e1ddd2", dirt="#b98a55", dirt_d="#a27445",
            roofs=["#3d70c8", "#c8453a", "#2fa59a", "#e0832f", "#8a5ac8", "#d9a62f"],
            walls=["#fdf3e0", "#cfe3f5", "#f6e7b5", "#f3d3d0", "#d3efd8", "#ead9b0"]),
    3: dict(rim="#8f8c84", garden="#cfccc4", path="#e8e4da", dirt="#b0865a", dirt_d="#97704a",
            roofs=["#3d70c8", "#c8453a", "#2fa59a", "#e0832f", "#8a5ac8", "#d9a62f", "#4aa84a", "#d9402f"],
            walls=["#ecd9b0", "#bcd4ee", "#f0c3b4", "#d3efd8", "#fdf3e0", "#e0d4f0", "#f6e7b5", "#cfe3f5"]),
}
L1 = ["building-type-h", "building-type-a", "building-type-i", "building-type-p", "building-type-q", "building-type-g",
      "building-type-h", "building-type-a"]
L2 = ["building-type-f", "building-type-t", "building-type-c", "building-type-o", "building-type-s", "building-type-u",
      "building-type-e", "building-type-j"]
L3 = ["building-a", "building-b", "building-c", "building-g", "building-h", "building-d", "building-f", "building-b"]


# --------------------------------------------------------------------------
# shared pieces
# --------------------------------------------------------------------------
def slab(L, col, rim, h=LZ, name="lotpad"):
    """Square lot pad (side L) with a darker rim; top at h."""
    box((L, L, h - 0.012), (0, 0, 0), M(rim, 0.9), name=name)
    box((L - 0.07, L - 0.07, 0.012), (0, 0, h - 0.012), M(col, 0.92), name=name + "_top")


def place_model(pack, name, max_fp, max_h, rules=None, key=None, x=0.0, y=0.0, z=LZ, front="+X"):
    """Import a Kenney model and scale it to fit a max_fp x max_fp footprint and max_h height, centred at (x, y)."""
    h = import_model(pack, name, pos=(0, 0, 0), front=front, recolor=rules, recolor_key=key)
    mn, mx = bbox(h)
    s = min(max_fp / max(mx.x - mn.x, mx.y - mn.y, 1e-3), max_h / max(mx.z - mn.z, 1e-3))
    h.scale = (s, s, s)
    bpy.context.view_layer.update()
    mn, mx = bbox(h)
    h.location.x += x - (mn.x + mx.x) / 2
    h.location.y += y - (mn.y + mx.y) / 2
    h.location.z += z - mn.z
    bpy.context.view_layer.update()
    return h


def rules_for(stage, i, wall=True, roof=True):
    st = STYLE[stage]
    out = []
    if roof:
        out.append(R.roof_rule(st["roofs"][i % len(st["roofs"])]))
    if wall:
        w = st["walls"][i % len(st["walls"])]
        if w:
            out.append(R.wall_rule(w))
    return out or None


def bench(x, y, rot_z=0.0, s=1.0):
    g = group("bench", pos=(x, y, LZ), rot=(0, 0, rot_z), scale=s)
    wood, metal = M("#b27a46", 0.7), M("#3b3f48", 0.5, 0.4)
    for sy in (-0.11, 0.11):
        box((0.10, 0.025, 0.07), (0, sy, 0), metal, parent=g)
    box((0.11, 0.30, 0.025), (0, 0, 0.07), wood, parent=g)
    box((0.02, 0.30, 0.09), (-0.055, 0, 0.10), wood, parent=g)
    return g


def nat_tree(x, y, name="tree_default", s=1.0, rot=0.0):
    return import_model(NAT, name, pos=(x, y, LZ - 0.01), rot_z=rot, scale=s)


def flower_bed(x, y, w, d, col="#ff7aa8", seed=1):
    rng = random.Random(seed)
    box((w, d, 0.05), (x, y, LZ - 0.02), M("#7a5232", 0.95), name="bed")
    for k in range(int(w * d * 60) + 2):
        bx, by = x + rng.uniform(-w / 2 + 0.03, w / 2 - 0.03), y + rng.uniform(-d / 2 + 0.03, d / 2 - 0.03)
        sphere(0.035, (bx, by, LZ + 0.05), M(rng.choice([col, "#ffd23a", "#ffffff", "#ff5a4a"]), 0.6), sub=1)
        sphere(0.04, (bx, by, LZ + 0.02), M("#4f9d4a", 0.9), sub=1, scale=(1, 1, 0.6))


def recycle_emblem(pos, r=0.16, face="+X", disc="#2fae4e", arrow="#ffffff", depth=0.02):
    """Round plate with three chasing arrows (the recycling sign) standing on a wall facing `face` (+X or +Y)."""
    x, y, z = pos
    rot = (0, 90, 0) if face == "+X" else (90, 0, 0)
    cyl(r, depth, (x, y, z), M(disc, 0.45), seg=28, rot=rot, center=True, name="emblem")
    am = M(arrow, 0.5)
    rr = r * 0.6

    def at(a, off):
        u, v = math.cos(a) * rr, math.sin(a) * rr
        return (x + off, y + u, z + v) if face == "+X" else (x - u, y + off, z + v)

    for k in range(3):
        a0 = math.radians(100 + 120 * k)
        for t in range(6):
            sphere(r * 0.085, at(a0 + math.radians(14 * t), depth * 0.8), am, sub=1)
        a = a0 + math.radians(92)
        # cone tip along the counter-clockwise tangent of the circle in the wall plane
        rot_c = (math.degrees(a), 0, 0) if face == "+X" else (0, math.degrees(a), 0)
        cone(r * 0.2, r * 0.3, at(a, depth * 0.8), am, seg=3, rot=rot_c, name="arrowhead")


# --------------------------------------------------------------------------
# housing lots
# --------------------------------------------------------------------------
def rent_sign(x, y, s=1.0, rot_z=20.0):
    """'For rent' sign: post + white board with a red frame and a red house pictogram + gold key (no text)."""
    g = group("rentsign", pos=(x, y, LZ), rot=(0, 0, rot_z), scale=s)
    wood = M("#8a5a33", 0.85)
    box((0.045, 0.045, 0.50), (0, 0, 0), wood, parent=g)
    box((0.03, 0.40, 0.28), (0.01, 0, 0.30), M("#d9402f", 0.6), parent=g)
    box((0.036, 0.34, 0.22), (0.012, 0, 0.33), M("#fbfaf4", 0.6), parent=g)
    red = M("#d9402f", 0.5)
    box((0.04, 0.12, 0.08), (0.016, -0.05, 0.36), red, parent=g)                       # house body
    tri_prism(0.04, 0.16, 0.07, (0.016, -0.05, 0.44), red).parent = g                  # roof
    gold = M("#f5b81c", 0.3, 0.8)
    cyl(0.03, 0.04, (0.016, 0.08, 0.43), gold, seg=12, rot=(0, 90, 0), center=True, parent=g)   # key bow
    box((0.04, 0.018, 0.10), (0.016, 0.08, 0.35), gold, parent=g)                     # key shaft
    box((0.04, 0.035, 0.016), (0.016, 0.095, 0.36), gold, parent=g)                   # key bit
    return g


def empty_lot(stage, i, L, face="+X"):
    st = STYLE[stage]
    rng = random.Random(40 + 7 * i + stage)
    slab(L, st["dirt"], st["rim"])
    dd = M(st["dirt_d"], 0.95)
    for _ in range(9):
        w = rng.uniform(0.12, 0.3)
        box((w, w * rng.uniform(0.5, 1.0), 0.006), (rng.uniform(-L / 2 + 0.2, L / 2 - 0.2), rng.uniform(-L / 2 + 0.2, L / 2 - 0.2), LZ),
            dd, rot=(0, 0, rng.uniform(0, 90)), name="dirtpatch")
    for _ in range(7):
        R.tuft(rng.uniform(-L / 2 + 0.12, L / 2 - 0.12), rng.uniform(-L / 2 + 0.12, L / 2 - 0.12), LZ, 0.06)
    # corner stakes with a string (a surveyed lot)
    stake, string = M("#c28a4f", 0.8), M("#f4f1e8", 0.6)
    q = L / 2 - 0.09
    corners = [(-q, -q), (q, -q), (q, q), (-q, q)]
    for (cx, cy) in corners:
        box((0.035, 0.035, 0.16), (cx, cy, LZ), stake, name="stake")
    for k in range(4):
        (x0, y0), (x1, y1) = corners[k], corners[(k + 1) % 4]
        box((abs(x1 - x0) + 0.01, abs(y1 - y0) + 0.01, 0.008), ((x0 + x1) / 2, (y0 + y1) / 2, LZ + 0.13), string,
            name="string")
    # board turned towards the camera (azimuth 45 deg) also after the caller's +90 deg turn of '+Y' lots
    rent_sign(L / 2 - 0.26, -L / 2 + 0.30, 1.1 if L >= 1.4 else 1.0, 20.0 if face == "+X" else -20.0)
    MN.pallet_stack(-L / 2 + 0.3, L / 2 - 0.32, LZ, 2)


def garden_pad(stage, i, L, level):
    st = STYLE[stage]
    slab(L, st["garden"], st["rim"])
    # front path from the door to the pad edge (+X)
    box((L / 2 - 0.05, 0.22, 0.008), (L / 4 + 0.02, 0, LZ), M(st["path"], 0.85), name="path")
    rng = random.Random(90 + i * 3 + level)
    if stage == 3:      # paved city lot with planters
        for (bx, by) in ((L / 2 - 0.13, -L / 2 + 0.16), (L / 2 - 0.13, L / 2 - 0.16)):
            box((0.16, 0.16, 0.08), (bx, by, LZ), M("#9a9890", 0.8))
            sphere(0.09, (bx, by, LZ + 0.12), M("#4fa04a", 0.9), sub=2, scale=(1, 1, 0.85))
    else:
        for (bx, by) in ((L / 2 - 0.14, -L / 2 + 0.16), (L / 2 - 0.14, L / 2 - 0.16), (-L / 2 + 0.16, L / 2 - 0.16)):
            R.bush((bx, by, LZ), 0.09, flowers=rng.choice(["#ff7aa8", "#ffd23a", None]), seed=i + level)


def build_house(stage, i, level, L, face="+X"):
    """Housing lot i of [stage] at level 0..3, inside an L x L pad, front +X (the caller turns '+Y' lots by 90 deg)."""
    if level == 0:
        empty_lot(stage, i, L, face)
        return
    garden_pad(stage, i, L, level)
    fp = L * 0.74
    if level == 1:
        place_model("city-kit-suburban", L1[i % len(L1)], fp * 0.92, 0.85, rules_for(stage, i), "l1_%d_%d" % (stage, i),
                    x=-0.06)
        # mailbox
        box((0.03, 0.03, 0.2), (L / 2 - 0.12, 0.2, LZ), M("#5a3a20", 0.8))
        box((0.10, 0.07, 0.07), (L / 2 - 0.12, 0.2, LZ + 0.2), M("#d9402f", 0.5))
    elif level == 2:
        place_model("city-kit-suburban", L2[i % len(L2)], fp, 1.15, rules_for(stage, i), "l2_%d_%d" % (stage, i), x=-0.08)
        if stage >= 2:
            MN.car(L / 2 - 0.18, -L / 2 + 0.24 if L > 1.3 else -L / 2 + 0.2, LZ, STYLE[stage]["roofs"][(i + 2) % 4],
                   90.0, 0.9)
    else:
        place_model("city-kit-commercial", L3[i % len(L3)], fp * 0.95, 1.45, rules_for(stage, i),
                    "l3_%d_%d" % (stage, i), x=-0.06)
        bench(L / 2 - 0.13, 0.32, 0.0, 0.9)
        MN.lamp_post(L / 2 - 0.12, -0.3, LZ, 0.42)


# --------------------------------------------------------------------------
# civic landmarks (2x2 pads; the university 3x3)
# --------------------------------------------------------------------------
def civic_pad(size, top="#e3d9bf", rim="#9a8f7c", tiles=("#e3d9bf", "#d8cdb0", "#e9e0c8"), n=6, seed=3):
    L = size - 0.06
    box((L, L, LZ - 0.012), (0, 0, 0), M(rim, 0.9), name="cpad")
    b = Batch("cpad_tiles")
    mats = [M(c, 0.9) for c in tiles]
    rng = random.Random(seed)
    cell = (L - 0.08) / n
    for a in range(n):
        for c in range(n):
            b.box((cell - 0.02, cell - 0.02, 0.012), (-L / 2 + 0.04 + cell * (a + 0.5), -L / 2 + 0.04 + cell * (c + 0.5),
                                                      LZ - 0.012), mats[rng.randrange(len(mats))])
    b.flush()
    return L


def clinic():
    L = civic_pad(2.0, tiles=("#eceae4", "#e2e0d8", "#f2f0ea"))
    white, white_d = M("#f8f8f6", 0.6), M("#dcdcd8", 0.7)
    roof = M("#d9402f", 0.55, spec=0.45)
    W = Wins(glass="#8fd3f7", frame="#ffffff", sill="#dcdcd8", name="cl")
    S = Batch("cl_body", bev=0.012)
    x0, x1, y0, y1 = -0.80, 0.18, -0.66, 0.62
    S.box((x1 - x0 + 0.08, y1 - y0 + 0.08, 0.06), ((x0 + x1) / 2, (y0 + y1) / 2, LZ), white_d)
    S.box((x1 - x0, y1 - y0, 0.56), ((x0 + x1) / 2, (y0 + y1) / 2, LZ + 0.06), white)
    S.box((x1 - x0 + 0.04, y1 - y0 + 0.04, 0.04), ((x0 + x1) / 2, (y0 + y1) / 2, LZ + 0.6), white_d)
    zr = LZ + 0.64
    tri_prism(y1 - y0 + 0.14, x1 - x0 + 0.16, 0.34, ((x0 + x1) / 2, (y0 + y1) / 2, zr), roof, rot=(0, 0, 90), bev=0.01)
    # entrance: canopy, door, red cross above
    plate(S, "+X", x1, -0.12, LZ + 0.06, 0.30, 0.38, 0.03, M("#9fd4ff", 0.15, emit=0.2))
    plate(S, "+X", x1, -0.12, LZ + 0.06, 0.012, 0.38, 0.04, white_d)
    S.box((0.26, 0.48, 0.035), (x1 + 0.12, -0.12, LZ + 0.46), M("#f4f4f2", 0.5))
    for yy in (-0.33, 0.09):
        S.box((0.03, 0.03, 0.40), (x1 + 0.23, yy, LZ + 0.06), white_d)
    steps_x(S, x1, -0.12, 0.44, 2, 0.03, 0.07, LZ, M("#d8d6cf", 0.85))
    for xx in (-0.62, -0.30):
        W.one("+Y", y1, xx, LZ + 0.24, 0.18, 0.20)
    S.flush()
    W.done()
    R.red_cross(None, (x1 + 0.012, 0.33, LZ + 0.34), 0.24, "+X")              # big cross on the front wall
    R.red_cross(None, (-0.31, y1 + 0.085, zr + 0.12), 0.18, "+Y")             # on the right gable triangle
    # sign post with a red cross, ambulance, bench, bushes
    g = group("clsign", pos=(x1 + 0.62, 0.62, LZ))
    box((0.04, 0.04, 0.46), (0, 0, 0), M("#b8bcc4", 0.4, 0.5), parent=g)
    cyl(0.15, 0.03, (0.0, 0, 0.56), M("#fbfbfb", 0.5), seg=24, rot=(0, 90, 0), center=True, parent=g)
    R.red_cross(g, (0.02, 0, 0.56), 0.16, "+X", plate=False)
    R.ambulance(None, (x1 + 0.52, -0.62, LZ), 90.0, 1.5)
    bench(x1 + 0.42, 0.25, 0.0, 1.0)
    for (bx, by) in ((x1 + 0.08, 0.55), (x1 + 0.08, -0.55), (-0.85, 0.82), (0.75, 0.86)):
        R.bush((bx, by, LZ), 0.10, flowers="#ff7aa8", seed=int(bx * 10))
    MN.lamp_post(0.86, -0.15, LZ, 0.45)


def schoolhouse():
    L = civic_pad(2.0, rim="#9a7b52", tiles=("#d8b880", "#d0ad73", "#dcc08c"))
    red, red_d = M("#c8453a", 0.75), M("#a8352c", 0.8)
    trim = M("#fbf8ee", 0.6)
    roofm = M("#4f5566", 0.6, spec=0.4)
    W = Wins(glass="#8fd3f7", frame="#fbf8ee", sill="#fbf8ee", name="sh")
    S = Batch("sh_body", bev=0.012)
    # little red schoolhouse: ridge along X so the front gable (with door and belfry) faces the camera (+X)
    x0, x1, y0, y1 = -0.72, 0.42, -0.42, 0.42
    S.box((x1 - x0 + 0.08, y1 - y0 + 0.08, 0.06), ((x0 + x1) / 2, 0, LZ), M("#8f8a80", 0.85))
    S.box((x1 - x0, y1 - y0, 0.50), ((x0 + x1) / 2, 0, LZ + 0.06), red)
    for (cx, cy) in ((x1, y1), (x1, y0), (x0, y1)):
        S.box((0.05, 0.05, 0.50), (cx, cy, LZ + 0.06), trim)
    zr = LZ + 0.56
    S.box((x1 - x0 + 0.04, y1 - y0 + 0.04, 0.035), ((x0 + x1) / 2, 0, zr - 0.035), trim)
    tri_prism(x1 - x0 + 0.16, y1 - y0 + 0.16, 0.40, ((x0 + x1) / 2, 0, zr), roofm, bev=0.01)
    tri_prism(0.03, y1 - y0 - 0.02, 0.33, (x1 + 0.085, 0, zr + 0.005), red_d)      # front gable wall
    S.cyl(0.08, 0.03, (x1 + 0.10, 0, zr + 0.12), trim, seg=18, axis="x")         # round window
    S.cyl(0.055, 0.035, (x1 + 0.105, 0, zr + 0.12), M("#8fd3f7", 0.15, emit=0.2), seg=18, axis="x")
    # door + steps
    plate(S, "+X", x1, 0, LZ + 0.06, 0.26, 0.36, 0.025, trim)
    plate(S, "+X", x1, 0, LZ + 0.06, 0.20, 0.32, 0.035, M("#6f4325", 0.7))
    steps_x(S, x1, 0, 0.40, 2, 0.03, 0.07, LZ, M("#bfb8aa", 0.85))
    for xx in (-0.5, -0.18, 0.14):
        W.one("+Y", y1, xx, LZ + 0.20, 0.13, 0.22, cross=True)
    S.flush()
    W.done()
    # belfry on the ridge near the front
    bx = x1 - 0.18
    zb = zr + 0.30
    g = group("belfry", pos=(bx, 0, zb))
    wb = M("#fbf8ee", 0.6)
    box((0.26, 0.26, 0.12), (0, 0, -0.02), wb, parent=g)
    for (px, py) in ((-0.1, -0.1), (0.1, -0.1), (0.1, 0.1), (-0.1, 0.1)):
        box((0.035, 0.035, 0.20), (px, py, 0.10), wb, parent=g)
    gold = M("#f5b81c", 0.25, 0.9)
    cyl(0.075, 0.10, (0, 0, 0.13), gold, seg=16, radius_top=0.035, parent=g)
    sphere(0.025, (0, 0, 0.12), M("#8a6a2a", 0.4, 0.6), sub=1, parent=g)
    box((0.30, 0.30, 0.03), (0, 0, 0.30), wb, parent=g)
    R.pyramid(0.32, 0.32, 0.20, (0, 0, 0.33), roofm, parent=g)
    cyl(0.01, 0.12, (0, 0, 0.53), M("#cfd3d8", 0.4, 0.6), seg=6, parent=g)
    # yard: flag, school sign, A-frame swing, tree, bench
    R.flag(None, (x1 + 0.55, -0.80, LZ), 1.05, "#d9402f")
    R.school_sign((x1 + 0.40, 0.70, LZ), 0)
    sw = group("swing", pos=(-0.45, 0.80, LZ), rot=(0, 0, 0))
    wood = M("#8a5a33", 0.8)
    for sx in (-0.28, 0.28):
        for a in (-12, 12):
            box((0.03, 0.03, 0.46), (sx, 0, 0), wood, rot=(a, 0, 0), parent=sw)
    box((0.62, 0.035, 0.035), (0, 0, 0.44), wood, parent=sw)
    for sx in (-0.08, 0.08):
        box((0.008, 0.008, 0.28), (sx, 0, 0.16), M("#3b3f48", 0.6), parent=sw)
    box((0.22, 0.08, 0.02), (0, 0, 0.15), M("#d9402f", 0.6), parent=sw)
    MN.potted_tree(-0.85, -0.78, LZ, 0.55, 0.2)
    bench(x1 + 0.55, 0.15, 0.0, 1.0)
    R.bush((x1 + 0.1, 0.55, LZ), 0.09, flowers="#ffd23a", seed=4)
    R.bush((x1 + 0.1, -0.55, LZ), 0.09, flowers="#ff7aa8", seed=5)


def fountain(x, y, r=0.32):
    stone, stone_d = M("#d9d4c7", 0.7), M("#b9b3a5", 0.8)
    water = M("#4aa8e8", 0.15, emit=0.25, spec=0.9)
    jet = M("#bfe8ff", 0.1, emit=0.8, alpha=1.0)
    cyl(r, 0.11, (x, y, LZ), stone, seg=32)
    cyl(r - 0.05, 0.111, (x, y, LZ + 0.003), water, seg=32)
    cyl(0.06, 0.24, (x, y, LZ), stone_d, seg=12)
    cyl(0.14, 0.04, (x, y, LZ + 0.24), stone, seg=20, radius_top=0.16)
    cyl(0.12, 0.041, (x, y, LZ + 0.245), water, seg=20)
    cyl(0.025, 0.16, (x, y, LZ + 0.28), jet, seg=8, radius_top=0.012)
    sphere(0.035, (x, y, LZ + 0.45), jet, sub=1)
    for k in range(8):
        a = 2 * math.pi * k / 8
        sphere(0.022, (x + math.cos(a) * 0.2, y + math.sin(a) * 0.2, LZ + 0.16), jet, sub=1)


def park(size=2.0, seed=1):
    L = size - 0.06
    box((L, L, LZ - 0.012), (0, 0, 0), M("#c9c5bb", 0.85), name="ppad")
    box((L - 0.08, L - 0.08, 0.012), (0, 0, LZ - 0.012), M("#6cc04a", 0.92), name="pgrass")
    pm = M("#e6dcc4", 0.85)
    box((L - 0.08, 0.26, 0.006), (0, 0, LZ), pm, name="path")
    box((0.26, L - 0.08, 0.006), (0, 0, LZ), pm, name="path")
    cyl(0.44, 0.007, (0, 0, LZ), pm, seg=32, name="plaza")
    fountain(0, 0, 0.32)
    q = L / 2 * 0.56
    trees = ["tree_oak", "tree_default", "tree_fat", "tree_detailed"]
    for k, (tx, ty) in enumerate(((-q - 0.08, -q - 0.06), (-q - 0.06, q + 0.06), (q + 0.1, q + 0.08))):
        nat_tree(tx, ty, trees[(k + seed) % 4], 1.05, rot=37 * k)
    flower_bed(q + 0.08, -q - 0.04, 0.42, 0.34, "#ff7aa8", seed)
    for (bx, by, rz) in ((0.5, 0.2, 0.0), (0.5, -0.2, 0.0), (0.2, 0.52, 90.0), (-0.2, 0.52, 90.0)):
        bench(bx, by, rz, 1.0)
    MN.lamp_post(0.21, 0.21, LZ, 0.42)
    MN.lamp_post(-0.21, -0.21, LZ, 0.42)
    for (bx, by) in ((L / 2 - 0.1, L / 2 - 0.1), (-L / 2 + 0.1, L / 2 - 0.35), (L / 2 - 0.1, -L / 2 + 0.38)):
        R.bush((bx, by, LZ), 0.08, flowers="#ffd23a", seed=int(bx * 7 + by * 3))


def recycling():
    L = civic_pad(2.0, top="#c3c0b8", rim="#8f8c84", tiles=("#c8c5bd", "#bfbcb4", "#cdcac2"), n=5)
    wall, wall_d = M("#e4ece6", 0.6), M("#b9c4bd", 0.7)
    green = M("#3aa84a", 0.7)
    S = Batch("rc_body", bev=0.012)
    x0, x1, y0, y1 = -0.85, 0.12, -0.80, 0.50
    S.box((x1 - x0, y1 - y0, 0.58), ((x0 + x1) / 2, (y0 + y1) / 2, LZ), wall)
    S.box((x1 - x0 + 0.02, y1 - y0 + 0.02, 0.06), ((x0 + x1) / 2, (y0 + y1) / 2, LZ), wall_d)
    # green (living) roof with an overhang + planted tufts
    S.box((x1 - x0 + 0.14, y1 - y0 + 0.14, 0.06), ((x0 + x1) / 2, (y0 + y1) / 2, LZ + 0.58), M("#2f8f3e", 0.7))
    S.box((x1 - x0 + 0.06, y1 - y0 + 0.06, 0.03), ((x0 + x1) / 2, (y0 + y1) / 2, LZ + 0.64), green)
    # roll-up doors on the front, with yellow/black frame
    for yy in (-0.55, -0.12):
        plate(S, "+X", x1, yy, LZ + 0.06, 0.34, 0.36, 0.02, M("#f2b41f", 0.6))
        plate(S, "+X", x1, yy, LZ + 0.06, 0.28, 0.32, 0.03, M("#6a7280", 0.55, 0.3))
        for k in range(6):
            plate(S, "+X", x1, yy, LZ + 0.09 + k * 0.05, 0.28, 0.012, 0.036, M("#4d5462", 0.6))
    # side windows
    Wn = Wins(glass="#8fd3f7", frame="#ffffff", name="rcw")
    for xx in (-0.65, -0.3):
        Wn.one("+Y", y1, xx, LZ + 0.3, 0.16, 0.14, cross=False)
    S.flush()
    Wn.done()
    recycle_emblem((x1 + 0.01, 0.27, LZ + 0.38), 0.16, "+X")
    rng = random.Random(5)
    for k in range(9):
        R.bush((rng.uniform(x0 + 0.1, x1 - 0.1), rng.uniform(y0 + 0.1, y1 - 0.1), LZ + 0.67), 0.06, seed=k)
    # three coloured bins in front
    for k, col in enumerate(("#2f7fd0", "#f2b41f", "#3aa84a")):
        yy = -0.70 + k * 0.26
        g = group("bin", pos=(0.62, yy, LZ))
        MN.bx((0.22, 0.24, 0.26), (0, 0, 0), M(col, 0.45), bev=0.02, parent=g)
        MN.bx((0.25, 0.27, 0.035), (0.0, 0, 0.26), M(col, 0.4), bev=0.012, parent=g)
        box((0.012, 0.12, 0.03), (0.115, 0, 0.17), M("#ffffff", 0.5), parent=g)
    # bales of sorted material + green truck
    for k, col in enumerate(("#9fd0f2", "#e9e4d2", "#b0b6c0", "#9fd0f2")):
        MN.bx((0.17, 0.17, 0.15), (0.32 + (k % 2) * 0.19, 0.62 + (k // 2) * 0.0, LZ + (k // 2) * 0.15), M(col, 0.7),
              bev=0.015)
    MN.truck(0.68, 0.38, LZ, 90.0, col="#f4f4f2", cab="#3aa84a", s=1.2)
    # hopper + chute on the right side
    S2 = Batch("rc_chute", bev=0.01)
    S2.box((0.22, 0.20, 0.10), (-0.5, y1 + 0.16, LZ + 0.5), M("#6a7280", 0.6, 0.3))
    S2.box((0.10, 0.12, 0.42), (-0.5, y1 + 0.16, LZ + 0.08), M("#8a929e", 0.6, 0.3))
    S2.flush()
    MN.lamp_post(0.85, -0.85, LZ, 0.45)


def university():
    L = civic_pad(3.0, top="#e8dfc8", rim="#9a8f7c", tiles=("#ebe3cc", "#e0d6bb", "#f0e9d6"), n=9, seed=8)
    stone, stone_d = M("#f3e6c4", 0.7), M("#d9c49a", 0.75)
    brick = M("#c8603f", 0.8)
    base = M("#b9a27a", 0.8)
    roofm = M("#4f5d7a", 0.6, spec=0.45)
    copper = M("#4fb6a0", 0.45, spec=0.6)
    gold = M("#f5b81c", 0.25, 0.9)
    W = Wins(glass="#8fd3f7", frame="#fff7e0", sill="#d9c49a", name="uw")
    S = Batch("uni_stone", bev=0.012)
    B = Batch("uni_brick", bev=0.012)
    # main block (cream stone) + brick wings
    x0, x1, y0, y1 = -1.30, -0.12, -0.78, 0.78
    S.box((x1 - x0 + 0.08, y1 - y0 + 0.08, 0.08), ((x0 + x1) / 2, 0, LZ), base)
    S.box((x1 - x0, y1 - y0, 0.82), ((x0 + x1) / 2, 0, LZ + 0.08), stone)
    S.box((x1 - x0 + 0.06, y1 - y0 + 0.06, 0.06), ((x0 + x1) / 2, 0, LZ + 0.90), stone_d)
    S.box((x1 - x0 + 0.02, y1 - y0 + 0.02, 0.035), ((x0 + x1) / 2, 0, LZ + 0.48), stone_d)
    for s in (-1, 1):
        wy0, wy1 = (y1, 1.36) if s > 0 else (-1.36, y0)
        B.box((0.86, wy1 - wy0, 0.62), (-0.78, (wy0 + wy1) / 2, LZ + 0.08), brick)
        S.box((0.90, wy1 - wy0 + 0.04, 0.05), (-0.78, (wy0 + wy1) / 2, LZ + 0.70), stone_d)
        S.box((0.88, wy1 - wy0 + 0.02, 0.08), (-0.78, (wy0 + wy1) / 2, LZ), base)
        tri_prism(wy1 - wy0 + 0.08, 0.94, 0.22, (-0.78, (wy0 + wy1) / 2, LZ + 0.75), roofm, rot=(0, 0, 90), bev=0.01)
        for yy in (0.15, 0.4):
            yc = s * (0.78 + yy)
            W.one("+X", -0.35, yc, LZ + 0.20, 0.12, 0.18, arch=True)
            W.one("+X", -0.35, yc, LZ + 0.46, 0.12, 0.14)
    for xx in (-1.15, -0.95, -0.75, -0.55):
        W.one("+Y", 1.36, xx, LZ + 0.20, 0.11, 0.18, arch=True)
        W.one("+Y", 1.36, xx, LZ + 0.46, 0.11, 0.14)
    for yy in (-0.69, 0.69):
        W.one("+X", x1, yy, LZ + 0.22, 0.12, 0.22, arch=True)
        W.one("+X", x1, yy, LZ + 0.60, 0.12, 0.18)
    # portico: 6 columns, entablature, pediment, steps
    tx = x1 + 0.42
    S.box((tx - x1 + 0.06, 1.12, 0.08), ((x1 + tx) / 2, 0, LZ), base)
    column_row(S, "+X", tx - 0.07, [-0.45, -0.27, -0.09, 0.09, 0.27, 0.45], LZ + 0.08, 0.72, 0.045, stone)
    S.box((tx - x1 + 0.04, 1.18, 0.10), ((x1 + tx) / 2, 0, LZ + 0.80), stone_d)
    tri_prism(tx - x1 + 0.10, 1.24, 0.26, ((x1 + tx) / 2, 0, LZ + 0.90), roofm, bev=0.01)
    tri_prism(0.03, 1.10, 0.21, (tx + 0.045, 0, LZ + 0.915), stone)
    steps_x(S, tx - 0.02, 0, 0.98, 4, 0.02, 0.07, LZ, M("#e6d6b2", 0.85))
    plate(S, "+X", x1, 0, LZ + 0.08, 0.30, 0.50, 0.03, M("#6f4325", 0.7))
    S.flush()
    B.flush()
    W.done()
    R.clock(None, (tx + 0.07, 0, LZ + 1.0), "+X", 0.085)
    # drum + dome + lantern
    dx = (x0 + x1) / 2
    zt = LZ + 0.96
    cyl(0.40, 0.08, (dx, 0, zt), stone_d, seg=32)
    cyl(0.36, 0.26, (dx, 0, zt + 0.08), stone, seg=32)
    D = Batch("drumcols")
    for k in range(16):
        a = 2 * math.pi * k / 16
        D.cyl(0.022, 0.24, (dx + math.cos(a) * 0.375, math.sin(a) * 0.375, zt + 0.09), stone_d, seg=8)
    D.flush()
    cyl(0.39, 0.04, (dx, 0, zt + 0.34), stone_d, seg=32)
    dm = sphere(0.37, (dx, 0, zt + 0.37), copper, sub=3, scale=(1, 1, 0.92))
    for p in dm.data.polygons:
        p.use_smooth = True
    cyl(0.07, 0.12, (dx, 0, zt + 0.70), stone, seg=12)
    cyl(0.09, 0.025, (dx, 0, zt + 0.82), stone_d, seg=12)
    cone(0.07, 0.10, (dx, 0, zt + 0.845), copper, seg=12)
    sphere(0.035, (dx, 0, zt + 0.96), gold, sub=2)
    R.clock(None, (dx + 0.37, 0, zt + 0.21), "+X", 0.09)
    R.clock(None, (dx, 0.37, zt + 0.21), "+Y", 0.09)
    # plaza: lawns, trees, fountain, benches, lamps, flags
    lawn = M("#6cc04a", 0.92)
    for s in (-1, 1):
        box((0.70, 0.62, 0.02), (0.92, s * 0.92, LZ - 0.006), lawn, name="lawn")
        nat_tree(0.98, s * 1.05, "tree_oak" if s < 0 else "tree_default", 0.95, rot=40 * s)
        R.bush((0.68, s * 0.70, LZ), 0.09, flowers="#ff7aa8", seed=7 + s)
    fountain(1.0, 0.0, 0.26)
    for s in (-1, 1):
        bench(1.08, s * 0.42, 0.0, 1.0)
        MN.lamp_post(0.62, s * 0.55, LZ, 0.5)
        R.flag(None, (1.32, s * 0.36, LZ), 0.85, "#2f6fd0" if s < 0 else "#f5b81c", facing=-s)


CIVIC = {"clinic": clinic, "schoolhouse": schoolhouse, "park": park, "recycling": recycling, "university": university}


def build_civic(stage, cid, size):
    fn = CIVIC[cid]
    if cid == "park":
        fn(size, seed=stage)
    else:
        fn()
