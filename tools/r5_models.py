"""Rework R5 parcel sprites (Blender python, bpy) for the two new cities.

City 4 (harbour):  dock, warehouse, cannery, lighthouse (S pad, 3 levels), terminal (L pad, 2 levels)
City 5 (green valley): solar, wind, battery, recycling (S pad, 3 levels), solarpark (L pad, 2 levels)

Same conventions as tools/trade_models.py / utility_models.py: registered into parcel_models.BUILDERS by tools/render_r5.py,
so the jobs b_<type>_<level> use the same camera, canvas (S 560 x 600 anchor 280/460, L 1000 x 860 anchor 500/640), sun, pad
(S 1.5, L 3.0, top at LZ) and shadow catcher as b_school_*.  +X = front (screen down-left), +Y = right (screen down-right).
Primitives only (no Kenney model is imported), original designs, no text, no emblems of real organisations.
"""
import math

import render_sprites as R
from render_sprites import M, box, cyl, cone, sphere, group
import models_new as MN
from models_new import Batch, Wins, plate, steps_x
import parcel_models as PM
import city_models as CM

LZ = CM.LZ
PAD = PM.pad
WATER = "#2f9fe8"


# --------------------------------------------------------------------------
# shared bits
# --------------------------------------------------------------------------
def water_strip(x0, x1, y0, y1, z=LZ):
    b = Batch("wat", bev=0.0)
    b.box((x1 - x0, y1 - y0, 0.02), ((x0 + x1) / 2, (y0 + y1) / 2, z), M(WATER, 0.18, emit=0.25))
    b.box((x1 - x0 + 0.04, 0.03, 0.05), ((x0 + x1) / 2, y1 + 0.015, z), M("#8f8a80", 0.85))
    b.flush()


def container(b, x, y, z, col, rot_z=0.0, ln=0.34, wd=0.14, ht=0.13):
    b.box((ln, wd, ht), (x, y, z), M(col, 0.55), rot_z=rot_z)
    b.box((ln + 0.01, 0.012, 0.012), (x, y, z + ht * 0.7), M("#ffffff", 0.6), rot_z=rot_z)


def crate_pile(x, y, z=LZ, n=3, s=0.12):
    b = Batch("cr", bev=0.004)
    for k in range(n):
        b.box((s, s, s * 0.9), (x, y + k * (s + 0.015), z), M("#c98c4a", 0.7))
    if n > 1:
        b.box((s, s, s * 0.9), (x, y + (s + 0.015) * 0.5, z + s * 0.9), M("#b87a3a", 0.7))
    b.flush()


def boat(x, y, rot_z=0.0, s=1.0, hull="#d9402f", cab="#f4f1e8", cargo=False):
    g = group("boat", pos=(x, y, LZ + 0.015), rot=(0, 0, rot_z), scale=s)
    box((0.5, 0.18, 0.07), (0, 0, 0), M(hull, 0.6), parent=g)
    box((0.51, 0.19, 0.02), (0, 0, 0.07), M("#f4f1e8", 0.6), parent=g)
    R.pyramid(0.18, 0.18, 0.07, (0.3, 0, 0), M(hull, 0.6), top=(0.09, 0), parent=g)
    box((0.14, 0.12, 0.1), (-0.1, 0, 0.09), M(cab, 0.5), parent=g)
    box((0.15, 0.13, 0.02), (-0.1, 0, 0.19), M("#3b6fd0", 0.5), parent=g)
    if cargo:
        for k in range(2):
            box((0.12, 0.13, 0.07), (0.08 + k * 0.14, 0, 0.09), M(["#e8892f", "#2f8fe0"][k], 0.55), parent=g)
    return g


def bollard(x, y):
    b = Batch("boll")
    b.cyl(0.03, 0.07, (x, y, LZ), M("#2f3540", 0.5), seg=10)
    b.cyl(0.04, 0.02, (x, y, LZ + 0.07), M("#2f3540", 0.5), seg=10)
    b.flush()


def crane(x, y, h=0.55, reach=0.45, col="#f2b41f", rot_z=0.0, s=1.0):
    g = group("crane", pos=(x, y, LZ), rot=(0, 0, rot_z), scale=s)
    b = Batch("crn", parent=g, bev=0.0)
    m, dark = M(col, 0.5), M("#3a3f47", 0.55)
    for sx in (-0.07, 0.07):
        for sy in (-0.07, 0.07):
            b.box((0.025, 0.025, h), (sx, sy, 0.0), m)
    b.box((0.22, 0.22, 0.03), (0, 0, h), dark)
    b.box((reach + 0.2, 0.06, 0.05), (reach / 2 - 0.1, 0, h + 0.03), m)
    b.box((0.04, 0.03, 0.16), (reach - 0.05, 0, h - 0.13), dark)
    b.box((0.12, 0.1, 0.09), (-0.1, 0, h + 0.03), M("#d9402f", 0.5))
    b.flush()
    return g


def truck(x, y, rot_z=0.0, col="#2f7fd0", s=1.0):
    g = group("truck", pos=(x, y, LZ), rot=(0, 0, rot_z), scale=s)
    b = Batch("trk", parent=g, bev=0.006)
    b.box((0.30, 0.15, 0.13), (-0.07, 0, 0.03), M("#f4f1e8", 0.55))
    b.box((0.12, 0.15, 0.11), (0.14, 0, 0.03), M(col, 0.5))
    b.box((0.02, 0.12, 0.05), (0.2, 0, 0.1), M("#bfe6ff", 0.15))
    for wx in (-0.14, 0.0, 0.14):
        for wy in (-0.08, 0.08):
            b.cyl(0.03, 0.025, (wx, wy, 0.03), M("#22252b", 0.8), seg=10, axis="y", center=True)
    b.flush()
    return g


def stack(x, y, h, r=0.06, col="#b4573a"):
    b = Batch("stk")
    b.cyl(r, h, (x, y, LZ + 0.05), M(col, 0.7), seg=14)
    b.cyl(r + 0.012, 0.03, (x, y, LZ + 0.05 + h), M("#3a3f47", 0.6), seg=14)
    b.flush()


def hall(x0, x1, y0, y1, h, wall, roof, roof_h=0.14, trim="#e7e2d5"):
    S = Batch("hall", bev=0.01)
    cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
    S.box((x1 - x0 + 0.04, y1 - y0 + 0.04, 0.04), (cx, cy, LZ), M(trim, 0.7))
    S.box((x1 - x0, y1 - y0, h), (cx, cy, LZ + 0.04), M(wall, 0.65))
    S.flush()
    if roof_h > 0:
        R.gable(x1 - x0 + 0.08, y1 - y0 + 0.08, roof_h, (cx, cy, LZ + 0.04 + h), M(roof, 0.6), overhang=0.0)
    return LZ + 0.04 + h


def roll_door(x1, yc, w=0.24, h=0.22, col="#6c7783", z=LZ + 0.04):
    b = Batch("rd", bev=0.008)
    plate(b, "+X", x1, yc, z, w, h, 0.03, M(col, 0.5))
    for k in range(4):
        plate(b, "+X", x1 + 0.016, yc, z + 0.04 + k * h / 4.4, w - 0.02, 0.012, 0.012, M("#59616e", 0.5))
    b.flush()


def sign(x, y, z, w, col, face="+X", h=0.09):
    b = Batch("sgn", bev=0.008)
    plate(b, face, x, y, z, w, h, 0.03, M(col, 0.5, emit=0.12))
    b.flush()


def lantern_lamp(x, y, z, r=0.07):
    sphere(r, (x, y, z), M("#fff2b0", 0.2, emit=3.0), sub=2)


# --------------------------------------------------------------------------
# DOCK : wooden pier + boats + crane
# --------------------------------------------------------------------------
def b_dock(level, L=1.5):
    PAD(L, "#c9a56e", "#7a5a33", tiles=("#c9a56e", "#bf9a62", "#d3b07a"), n=6)
    water_strip(-0.74, 0.74, -0.74, -0.36)
    if level == 1:
        boat(0.1, -0.56, 0, 1.0, "#2f8fe0")
        for x in (-0.5, 0.0, 0.5):
            bollard(x, -0.3)
        crate_pile(0.45, 0.3, n=2)
        crate_pile(-0.3, 0.45, n=3)
        MN.lamp_post(-0.62, -0.2, LZ, 0.42)
        return
    if level == 2:
        boat(-0.3, -0.56, 0, 1.1, "#d9402f", cargo=True)
        crane(0.35, -0.2, 0.5, 0.4, rot_z=-40, s=0.95)
        for x in (-0.55, -0.1, 0.5):
            bollard(x, -0.3)
        b = Batch("cts", bev=0.004)
        container(b, 0.0, 0.4, LZ, "#e8892f")
        container(b, 0.0, 0.4, LZ + 0.13, "#2f8fe0")
        container(b, -0.4, 0.4, LZ, "#4aa84a")
        b.flush()
        crate_pile(0.5, 0.45, n=2)
        MN.lamp_post(-0.65, 0.0, LZ, 0.42)
        return
    boat(-0.1, -0.58, 0, 1.35, "#2f3a8f", cargo=True)
    crane(0.1, -0.2, 0.62, 0.55, rot_z=-40, s=1.0)
    crane(0.55, -0.2, 0.5, 0.4, rot_z=-40, s=0.85)
    for x in (-0.6, -0.3, 0.3, 0.7):
        bollard(x, -0.3)
    b = Batch("cts3", bev=0.004)
    cols3 = ("#e8892f", "#2f8fe0", "#4aa84a", "#d9402f")
    for ix, col in enumerate(cols3):
        container(b, -0.5, 0.12 + ix * 0.17, LZ, col, ln=0.3)         # length along X, no overlap (was rot 90: z-fighting)
        container(b, -0.14, 0.12 + ix * 0.17, LZ, cols3[(ix + 2) % 4], ln=0.3)
    container(b, -0.5, 0.29, LZ + 0.13, "#9b4fd0", ln=0.3)
    container(b, -0.14, 0.46, LZ + 0.13, "#f2b41f", ln=0.3)
    b.flush()
    truck(0.5, 0.45, rot_z=90, s=0.9)
    MN.lamp_post(-0.68, -0.15, LZ, 0.5)
    MN.lamp_post(0.7, 0.7, LZ, 0.5)


# --------------------------------------------------------------------------
# WAREHOUSE : shed -> hall with ramp and truck -> big hall with vents
# --------------------------------------------------------------------------
def b_warehouse(level, L=1.5):
    PAD(L, "#c9c5b8", "#8f8b7c", tiles=("#cdc9bc", "#c2beb0", "#d3cfc2"), n=4)
    if level == 1:
        hall(-0.55, 0.15, -0.35, 0.35, 0.34, "#c9a46a", "#5f7a96")
        roll_door(0.15, 0.0, 0.3, 0.26)
        crate_pile(0.5, -0.4, n=3)
        crate_pile(0.5, 0.25, n=2)
        MN.potted_tree(0.62, 0.62, LZ, 0.38, 0.12)
        return
    if level == 2:
        hall(-0.62, 0.12, -0.5, 0.5, 0.4, "#b9c3cf", "#4f6f8f")
        for yc in (-0.28, 0.0, 0.28):
            roll_door(0.12, yc, 0.22, 0.26, "#d9402f")
        b = Batch("rmp", bev=0.006)
        b.box((0.16, 0.9, 0.05), (0.2, 0.0, LZ), M("#9a9890", 0.8))
        b.flush()
        truck(0.5, -0.3, rot_z=0, s=0.9)
        crate_pile(0.55, 0.42, n=3)
        sign(0.12, 0.0, LZ + 0.5, 0.5, "#f5b81c")
        return
    top = hall(-0.66, 0.1, -0.62, 0.58, 0.48, "#a9b6c4", "#3f5f86", roof_h=0.18)
    for yc in (-0.4, -0.13, 0.14, 0.4):
        roll_door(0.1, yc, 0.2, 0.28, "#2f7fd0")
    b = Batch("vents", bev=0.01)
    for x in (-0.45, -0.2, 0.0):
        b.cyl(0.04, 0.1, (x, 0.0, LZ + 0.5 + 0.14), M("#cfd5db", 0.45, 0.3), seg=10)
    b.box((0.18, 1.0, 0.05), (0.19, 0.0, LZ), M("#9a9890", 0.8))
    b.flush()
    truck(0.52, -0.35, s=0.9)
    truck(0.52, 0.2, col="#d9402f", s=0.9)
    b2 = Batch("cts", bev=0.004)
    container(b2, -0.5, 0.7, LZ, "#e8892f", ln=0.3)
    container(b2, -0.15, 0.7, LZ, "#4aa84a", ln=0.3)
    b2.flush()
    sign(0.1, 0.0, LZ + 0.56, 0.7, "#f5b81c")


# --------------------------------------------------------------------------
# CANNERY : fish factory with stacks, tanks, a big fish sign
# --------------------------------------------------------------------------
def fish_sign(x, y, z, s=1.0, col="#3aa8e0"):
    g = group("fish", pos=(x, y, z), scale=s)
    sphere(0.1, (0, 0, 0.0), M(col, 0.4, emit=0.15), sub=2, scale=(0.3, 1.0, 0.6), parent=g)
    box((0.03, 0.09, 0.09), (0, 0.13, -0.02), M(col, 0.4), rot=(0, 0, 0), parent=g)
    sphere(0.012, (0.04, -0.06, 0.02), M("#ffffff", 0.3), sub=1, parent=g)
    return g


def b_cannery(level, L=1.5):
    PAD(L, "#c9c5b8", "#8f8b7c", tiles=("#cdc9bc", "#c2beb0", "#d3cfc2"), n=4)
    if level == 1:
        hall(-0.55, 0.15, -0.38, 0.38, 0.34, "#c8453a", "#59616e", roof_h=0.12)
        roll_door(0.15, 0.0, 0.24, 0.24, "#e8e4da")
        stack(-0.4, -0.25, 0.42)
        crate_pile(0.5, 0.3, n=3)
        fish_sign(0.16, 0.0, LZ + 0.42, 0.9)
        return
    if level == 2:
        hall(-0.6, 0.12, -0.5, 0.45, 0.4, "#c8453a", "#59616e", roof_h=0.14)
        roll_door(0.12, -0.2, 0.22, 0.26, "#e8e4da")
        roll_door(0.12, 0.2, 0.22, 0.26, "#e8e4da")
        stack(-0.42, -0.3, 0.5)
        stack(-0.25, -0.3, 0.42)
        b = Batch("tank", bev=0.0)
        b.cyl(0.1, 0.36, (0.5, 0.6, LZ), M("#cfd5db", 0.45, 0.3), seg=16)
        b.cyl(0.08, 0.05, (0.5, 0.6, LZ + 0.36), M("#9aa3ad", 0.5), seg=16)
        b.flush()
        crate_pile(0.5, -0.3, n=3)
        fish_sign(0.13, 0.0, LZ + 0.5, 1.1)
        return
    zt = hall(-0.66, 0.12, -0.6, 0.55, 0.42, "#b83c32", "#59616e", roof_h=0.0)
    saw = Batch("saw", bev=0.0)
    for k in range(4):
        saw.box((0.12, 1.12, 0.1), (-0.58 + k * 0.17, -0.02, LZ + 0.46), M("#6f7a86", 0.55))
        saw.box((0.02, 1.12, 0.1), (-0.52 + k * 0.17, -0.02, LZ + 0.46), M("#bfe6ff", 0.2, emit=0.2))
    saw.flush()
    for yc in (-0.35, 0.0, 0.35):
        roll_door(0.12, yc, 0.22, 0.28, "#e8e4da")
    stack(-0.5, -0.45, 0.62)
    stack(-0.3, -0.45, 0.52)
    b = Batch("tanks", bev=0.0)
    for k, (x, y) in enumerate(((0.55, 0.62), (0.55, 0.38), (0.3, 0.7))):
        b.cyl(0.09, 0.34 + 0.04 * k, (x, y, LZ), M("#cfd5db", 0.45, 0.3), seg=16)
    b.flush()
    truck(0.55, -0.3, col="#3aa8e0", s=0.9)
    fish_sign(0.13, 0.0, LZ + 0.56, 1.3)


# --------------------------------------------------------------------------
# LIGHTHOUSE : striped tower on a rock, lamp, keeper's house
# --------------------------------------------------------------------------
def rocks(x, y, n=4, r=0.12, seed=1):
    import random
    rng = random.Random(seed)
    for k in range(n):
        sphere(r * rng.uniform(0.6, 1.1), (x + rng.uniform(-r, r) * 2, y + rng.uniform(-r, r) * 2, LZ), M("#8a8f94", 0.9), sub=1,
               scale=(1, 1, 0.6))


def b_lighthouse(level, L=1.5):
    PAD(L, "#76c452", "#9a8f7c")
    water_strip(-0.74, 0.74, -0.74, -0.5)
    rocks(0.3, -0.55, 4, 0.1, 3)
    h = [0.62, 0.8, 0.98][level - 1]
    r0, r1 = [0.13, 0.15, 0.17][level - 1], [0.085, 0.095, 0.105][level - 1]
    seg = 4 + 2 * level
    stripes = 3 + level
    for k in range(stripes):
        a, b_ = k / stripes, (k + 1) / stripes
        cyl(r0 + (r1 - r0) * a, h / stripes, (-0.1, 0.1, LZ + 0.03 + h * a), M("#d9402f" if k % 2 == 0 else "#f6f3ea", 0.6), seg=16,
            radius_top=r0 + (r1 - r0) * b_)
    top = LZ + 0.03 + h
    cyl(r1 + 0.04, 0.03, (-0.1, 0.1, top), M("#3a3f47", 0.6), seg=16)
    cyl(r1 + 0.05, 0.02, (-0.1, 0.1, top + 0.1), M("#3a3f47", 0.6), seg=16)
    cyl(r1 - 0.01, 0.1, (-0.1, 0.1, top + 0.03), M("#bfe6ff", 0.1, emit=0.5), seg=12)
    lantern_lamp(-0.1, 0.1, top + 0.08, 0.045)
    cone(r1 + 0.05, 0.11, (-0.1, 0.1, top + 0.12), M("#d9402f", 0.55), seg=16)
    cyl(r0 + 0.04, 0.04, (-0.1, 0.1, LZ), M("#9a9890", 0.85), seg=16)
    if level >= 2:
        b = Batch("keep", bev=0.01)
        b.box((0.3, 0.26, 0.2), (0.25, 0.35, LZ), M("#f6f3ea", 0.6))
        b.flush()
        R.gable(0.34, 0.3, 0.12, (0.25, 0.35, LZ + 0.2), M("#d9402f", 0.6))
        b2 = Batch("kd", bev=0.004)
        plate(b2, "+X", 0.4, 0.35, LZ, 0.08, 0.13, 0.02, M("#6b4a2a", 0.7))
        b2.flush()
    if level >= 3:
        hedge = Batch("wall", bev=0.0)
        hedge.box((0.9, 0.04, 0.07), (0.0, 0.7, LZ), M("#cfc9b6", 0.8))
        hedge.box((0.04, 0.4, 0.07), (-0.62, 0.5, LZ), M("#cfc9b6", 0.8))
        hedge.flush()
        MN.potted_tree(-0.58, -0.2, LZ, 0.36, 0.11)
    PM.flowers(0.55, 0.1, 6, 0.1, seed=2)


# --------------------------------------------------------------------------
# TERMINAL (L pad 3.0): quay, moored liner, gantry cranes, container stacks, terminal building
# --------------------------------------------------------------------------
def liner(x, y, rot_z=0.0, s=1.0):
    g = group("liner", pos=(x, y, LZ + 0.02), rot=(0, 0, rot_z), scale=s)
    box((2.0, 0.55, 0.22), (0, 0, 0), M("#2f3a8f", 0.6), parent=g)
    box((2.02, 0.56, 0.04), (0, 0, 0.22), M("#f4f1e8", 0.6), parent=g)
    R.pyramid(0.55, 0.55, 0.22, (1.18, 0, 0), M("#2f3a8f", 0.6), top=(0.28, 0), parent=g)
    for k in range(5):
        for ix in (-1, 0, 1):
            box((0.26, 0.15, 0.12), (-0.6 + k * 0.3, ix * 0.16, 0.26), M(["#e8892f", "#2f8fe0", "#4aa84a", "#d9402f", "#f2b41f"][(k + ix) % 5], 0.55), parent=g)
    box((0.4, 0.4, 0.3), (-0.85, 0, 0.26), M("#f4f1e8", 0.55), parent=g)
    box((0.42, 0.42, 0.04), (-0.85, 0, 0.56), M("#3b6fd0", 0.5), parent=g)
    cyl(0.06, 0.2, (-0.8, 0, 0.58), M("#f2b41f", 0.55), seg=10, parent=g)
    return g


def gantry(x, y, rot_z=0.0, s=1.0, col="#f2b41f"):
    g = group("gantry", pos=(x, y, LZ), rot=(0, 0, rot_z), scale=s)
    b = Batch("gry", parent=g, bev=0.0)
    m, dark = M(col, 0.5), M("#3a3f47", 0.55)
    for sx in (-0.35, 0.35):
        for sy in (-0.12, 0.12):
            b.box((0.035, 0.035, 0.9), (sx, sy, 0.0), m)
        b.box((0.035, 0.3, 0.035), (sx, 0, 0.88), m)
    b.box((0.8, 0.07, 0.06), (0.0, 0, 0.93), dark)
    b.box((1.5, 0.06, 0.05), (0.2, 0, 0.99), m)
    b.box((0.08, 0.06, 0.22), (0.7, 0, 0.78), dark)
    b.flush()
    return g


def b_terminal(level, L=3.0):
    PAD(L, "#cfcbbf", "#8f8b7c", tiles=("#d3cfc3", "#c8c4b7", "#d8d4c8"), n=8)
    water_strip(-1.48, 1.48, -1.48, -0.95)
    liner(0.0, -1.2, 0, 1.0 if level == 1 else 1.1)
    gantry(-0.2, -0.75, 90, 1.0)
    if level >= 2:
        gantry(0.65, -0.75, 90, 0.9)
    b = Batch("cts", bev=0.004)
    cols = ("#e8892f", "#2f8fe0", "#4aa84a", "#d9402f", "#f2b41f", "#9b4fd0", "#35a7a0")
    rows = 3 if level == 1 else 5
    for ix in range(rows):
        for iy in range(3):
            for hh in range(2 if (ix + iy) % 2 == 0 else 1):
                container(b, -1.0 + ix * 0.42, 0.1 + iy * 0.2, LZ + hh * 0.13, cols[(ix * 3 + iy + hh) % len(cols)])
    b.flush()
    # terminal building (front right)
    S = Batch("term", bev=0.012)
    S.box((0.9, 0.7, 0.34 if level == 1 else 0.5), (0.85, 1.0, LZ), M("#e9e4d6", 0.6))
    S.box((0.94, 0.74, 0.05), (0.85, 1.0, LZ + (0.34 if level == 1 else 0.5)), M("#2f8fe0", 0.5))
    S.box((0.02, 0.62, 0.16), (1.31, 1.0, LZ + 0.1), M("#bfe6ff", 0.15, emit=0.2))
    if level >= 2:
        S.box((0.5, 0.4, 0.2), (0.85, 1.0, LZ + 0.55), M("#f6f3ea", 0.6))
        S.box((0.54, 0.44, 0.04), (0.85, 1.0, LZ + 0.75), M("#d9402f", 0.5))
    S.flush()
    sign(1.31, 1.0, LZ + 0.24, 0.6, "#f5b81c", h=0.12)
    truck(0.2, 1.1, rot_z=90, s=1.0)
    if level >= 2:
        truck(-0.5, 1.15, rot_z=90, col="#d9402f", s=1.0)
    MN.lamp_post(-1.3, 0.8, LZ, 0.6)
    MN.lamp_post(1.3, -0.4, LZ, 0.6)
    MN.potted_tree(-1.3, 1.3, LZ, 0.5, 0.18)


# --------------------------------------------------------------------------
# SOLAR : fields of panels on a lawn (green valley)
# --------------------------------------------------------------------------
def solar_row2(x, y0, n, pw=0.32, pd=0.24, tilt=22.0, h=0.1):
    b = Batch("sol", bev=0.0)
    frame, cell, line, leg = M("#e6e9ee", 0.5, 0.3), M("#1b3f9a", 0.12, 0.2, spec=0.9), M("#8fb4ee", 0.3), M("#59616e", 0.5, 0.5)
    for k in range(n):
        yc = y0 + (k - (n - 1) / 2) * (pw + 0.03)
        zc = LZ + h
        b.box((pd + 0.02, pw + 0.02, 0.025), (x, yc, zc), frame, center=True, rot=(0, tilt, 0))
        b.box((pd - 0.02, pw - 0.02, 0.045), (x, yc, zc), cell, center=True, rot=(0, tilt, 0))
        b.box((0.012, pw - 0.03, 0.05), (x, yc, zc), line, center=True, rot=(0, tilt, 0))
        for sy in (-0.09, 0.09):
            b.box((0.02, 0.02, h), (x, yc + sy, LZ), leg)
    b.flush()


def sun_sign(x, y, z, s=1.0):
    g = group("sun", pos=(x, y, z), scale=s)
    cyl(0.07, 0.02, (0, 0, 0.0), M("#ffcf2a", 0.4, emit=0.6), seg=18, rot=(0, 90, 0), center=True, parent=g)
    for k in range(8):
        a = math.radians(k * 45)
        box((0.015, 0.03, 0.05), (0, math.cos(a) * 0.12, math.sin(a) * 0.12), M("#ffcf2a", 0.4, emit=0.5), rot=(math.degrees(a), 0, 0), center=True, parent=g)
    return g


def b_solar(level, L=1.5):
    PM.lawn_pad(L, path=False)
    if level == 1:
        solar_row2(0.2, 0.0, 2)
        solar_row2(-0.2, 0.0, 2)
        UM_cab(-0.55, -0.55)
        sun_sign(0.62, 0.55, LZ + 0.3, 0.8)
        sign_stem(0.62, 0.55, 0.3)
        return
    if level == 2:
        for x in (0.3, 0.0, -0.3):
            solar_row2(x, 0.0, 3)
        UM_cab(-0.6, -0.62)
        sun_sign(0.64, 0.6, LZ + 0.34, 0.9)
        sign_stem(0.64, 0.6, 0.34)
        PM.flowers(0.55, -0.55, 6, 0.1, seed=3)
        return
    for x in (0.38, 0.12, -0.14, -0.4):
        solar_row2(x, -0.1, 3)
    b = Batch("inv", bev=0.01)
    b.box((0.26, 0.2, 0.22), (-0.55, 0.62, LZ), M("#e9e4d6", 0.6))
    b.box((0.3, 0.24, 0.03), (-0.55, 0.62, LZ + 0.22), M("#2f8fe0", 0.5))
    b.flush()
    UM_cab(0.5, 0.65)
    sun_sign(0.66, -0.62, LZ + 0.36, 1.0)
    sign_stem(0.66, -0.62, 0.36)
    MN.potted_tree(-0.62, -0.62, LZ, 0.36, 0.12)


def UM_cab(x, y):
    b = Batch("cab", bev=0.008)
    b.box((0.18, 0.14, 0.18), (x, y, LZ), M("#d9dde3", 0.5, 0.2))
    b.box((0.2, 0.16, 0.025), (x, y, LZ + 0.18), M("#8a929e", 0.5, 0.3))
    b.box((0.012, 0.16, 0.03), (x + 0.07, y, LZ + 0.14), M("#f5c518", 0.5))
    b.flush()


def sign_stem(x, y, h):
    b = Batch("stem")
    b.box((0.02, 0.02, h), (x, y, LZ), M("#59616e", 0.5, 0.4))
    b.flush()


# --------------------------------------------------------------------------
# WIND : turbines on a grassy rise
# --------------------------------------------------------------------------
def turbine(x, y, h=0.8, blade=0.34, rot=0.0, s=1.0):
    g = group("turb", pos=(x, y, LZ), scale=s)
    cyl(0.06, 0.04, (0, 0, 0), M("#cfd5db", 0.5), seg=14, parent=g)
    cyl(0.045, h, (0, 0, 0.03), M("#f4f6f8", 0.45), seg=14, radius_top=0.022, parent=g)
    box((0.14, 0.08, 0.07), (-0.03, 0, h + 0.03), M("#e9edf1", 0.45), parent=g)
    cyl(0.03, 0.05, (0.06, 0, h + 0.065), M("#d9402f", 0.5), seg=10, rot=(0, 90, 0), center=True, parent=g)
    hub = group("hub", pos=(0.09, 0, h + 0.065), rot=(rot, 0, 0))
    hub.parent = g
    for k in range(3):
        a = k * 120.0
        arm = group("arm", pos=(0, 0, 0), rot=(a, 0, 0))
        arm.parent = hub
        box((0.012, 0.045, blade), (0, 0, 0.0), M("#f7f9fb", 0.4), parent=arm)
    return g


def b_wind(level, L=1.5):
    PM.lawn_pad(L, path=False)
    sphere(0.7, (0.0, 0.0, LZ - 0.38), M("#62b446", 0.9), sub=3, scale=(1.1, 1.1, 0.28))
    if level == 1:
        turbine(-0.1, 0.0, 0.85, 0.36, 10)
        PM.flowers(0.45, 0.45, 6, 0.1, seed=1)
        UM_cab(0.45, -0.45)
        return
    # rotors face +X (screen down-left): turbines must be >= 0.8 apart in screen x (= Y - X) or the rotors overlap
    if level == 2:
        turbine(0.3, -0.35, 0.9, 0.34, 20)
        turbine(-0.35, 0.3, 0.8, 0.31, 70)
        UM_cab(0.55, 0.15)
        PM.flowers(0.45, 0.5, 6, 0.1, seed=2)
        return
    turbine(0.4, -0.4, 0.95, 0.34, 30)
    turbine(-0.3, -0.3, 1.05, 0.36, 80)
    turbine(-0.4, 0.4, 0.85, 0.31, 55)
    UM_cab(0.6, 0.05)
    UM_cab(0.6, 0.25)
    PM.flowers(0.5, 0.55, 7, 0.1, seed=3)


# --------------------------------------------------------------------------
# BATTERY : container banks
# --------------------------------------------------------------------------
def bat_box(b, x, y, z=LZ, rot_z=0.0, col="#e9f1ea"):
    b.box((0.42, 0.2, 0.2), (x, y, z), M(col, 0.5), rot_z=rot_z)
    b.box((0.43, 0.205, 0.03), (x, y, z + 0.13), M("#35a757", 0.45), rot_z=rot_z)
    b.box((0.40, 0.18, 0.012), (x, y, z + 0.2), M("#dfe9e1", 0.5), rot_z=rot_z)
    for k in range(3):
        b.box((0.015, 0.16, 0.11), (x + 0.1 * (k - 1) * math.cos(math.radians(rot_z)), y + 0.1 * (k - 1) * math.sin(math.radians(rot_z)), z + 0.03), M("#bfd8c4", 0.5), rot_z=rot_z)
    for k in (-1, 1):   # cooling fans on the lid and a charge light strip
        b.cyl(0.05, 0.02, (x + 0.1 * k * math.cos(math.radians(rot_z)), y + 0.1 * k * math.sin(math.radians(rot_z)), z + 0.2), M("#59616e", 0.5), seg=12)
    b.box((0.012, 0.15, 0.02), (x + 0.215, y, z + 0.1), M("#7dff9a", 0.3, emit=2.0), rot_z=rot_z)


def b_battery(level, L=1.5):
    PAD(L, "#d8d2bc", "#9a937c", tiles=("#ddd7c2", "#d2ccb6", "#e2dcc8"), n=4)
    b = Batch("bat", bev=0.006)
    if level == 1:
        bat_box(b, 0.0, -0.22)
        bat_box(b, 0.0, 0.22)
        b.flush()
        UM_cab(-0.55, 0.0)
        bolt_sign(0.62, 0.5)
        return
    if level == 2:
        for y in (-0.42, -0.14, 0.14, 0.42):
            bat_box(b, 0.1, y)
        b.flush()
        UM_cab(-0.55, -0.4)
        UM_cab(-0.55, 0.0)
        bolt_sign(0.65, 0.55)
        return
    for x in (0.3, -0.05):
        for y in (-0.42, -0.14, 0.14, 0.42):
            bat_box(b, x, y)
    b.box((0.7, 1.3, 0.03), (0.12, 0.0, LZ + 0.4), M("#e6e9ee", 0.5, 0.3))
    for sx in (-0.2, 0.44):
        for sy in (-0.6, 0.6):
            b.box((0.025, 0.025, 0.4), (sx, sy, LZ), M("#59616e", 0.5, 0.4))
    b.box((0.66, 1.26, 0.02), (0.12, 0.0, LZ + 0.43), M("#1b3f9a", 0.12, 0.2, spec=0.9))
    b.flush()
    UM_cab(-0.6, -0.55)
    bolt_sign(0.68, 0.6)


def bolt_sign(x, y):
    b = Batch("bolt", bev=0.004)
    b.box((0.02, 0.2, 0.2), (x, y, LZ + 0.12), M("#35a757", 0.5))
    b.box((0.025, 0.04, 0.12), (x, y, LZ + 0.16), M("#ffffff", 0.5), rot=(0, 0, 0))
    b.box((0.02, 0.02, 0.12), (x, y, LZ), M("#59616e", 0.5, 0.4))
    b.flush()


# --------------------------------------------------------------------------
# RECYCLING : sorting plant with coloured bins and a green roof
# --------------------------------------------------------------------------
def bins(x, y, n=3, rot_z=0.0):
    b = Batch("bins", bev=0.004)
    for k, col in enumerate(("#2f8fe0", "#f2b41f", "#35a757", "#e8892f")[:n]):
        b.box((0.1, 0.09, 0.13), (x, y + k * 0.12, LZ), M(col, 0.55), rot_z=rot_z)
        b.box((0.11, 0.1, 0.02), (x, y + k * 0.12, LZ + 0.13), M("#3a3f47", 0.5), rot_z=rot_z)
    b.flush()


def recycle_emblem(x, y, z, s=1.0, face="+X"):
    g = group("emb", pos=(x, y, z), scale=s)
    cyl(0.1, 0.02, (0, 0, 0), M("#35a757", 0.45, emit=0.2), seg=24, rot=(0, 90, 0), center=True, parent=g)
    cyl(0.065, 0.026, (0, 0, 0), M("#f6f3ea", 0.5), seg=24, rot=(0, 90, 0), center=True, parent=g)
    for k in range(3):
        a = k * 120.0
        arm = group("ar", pos=(0.014, 0, 0), rot=(a, 0, 0))
        arm.parent = g
        box((0.02, 0.025, 0.06), (0, 0, 0.02), M("#35a757", 0.45), parent=arm)
        box((0.022, 0.05, 0.02), (0, 0.0, 0.08), M("#35a757", 0.45), parent=arm)
    return g


def b_recycling(level, L=1.5):
    PAD(L, "#c9d6c0", "#7f8f78", tiles=("#cfdcc6", "#c3d1ba", "#d6e2ce"), n=4)
    if level == 1:
        hall(-0.55, 0.12, -0.4, 0.4, 0.3, "#f0ece0", "#4aa84a", roof_h=0.1)
        roll_door(0.12, 0.0, 0.26, 0.22, "#35a757")
        recycle_emblem(0.13, 0.0, LZ + 0.36, 0.8)
        bins(0.45, -0.3)
        bales(0.5, 0.4, 2)
        return
    if level == 2:
        hall(-0.62, 0.1, -0.5, 0.5, 0.36, "#f0ece0", "#35a757", roof_h=0.0)
        green_roof(-0.62, 0.1, -0.5, 0.5, LZ + 0.4)
        roll_door(0.1, -0.2, 0.22, 0.24, "#35a757")
        roll_door(0.1, 0.2, 0.22, 0.24, "#35a757")
        recycle_emblem(0.11, 0.0, LZ + 0.44, 0.9)
        bins(0.48, -0.4)
        bales(0.5, 0.35, 3)
        conveyor(0.28, 0.0)
        return
    hall(-0.66, 0.1, -0.6, 0.58, 0.4, "#e6efe2", "#35a757", roof_h=0.0)
    green_roof(-0.66, 0.1, -0.6, 0.58, LZ + 0.44)
    saw = Batch("saw", bev=0.0)
    for k in range(4):
        saw.box((0.1, 1.0, 0.12), (-0.55 + k * 0.16, 0.0, LZ + 0.46), M("#2f8a4a", 0.55))
        saw.box((0.02, 1.0, 0.11), (-0.5 + k * 0.16, 0.0, LZ + 0.46), M("#1b3f9a", 0.15, spec=0.9))
    saw.flush()
    for yc in (-0.35, 0.0, 0.35):
        roll_door(0.1, yc, 0.2, 0.26, "#35a757")
    recycle_emblem(0.11, 0.0, LZ + 0.5, 1.0)
    bins(0.5, -0.45, 4)
    bales(0.52, 0.3, 4)
    truck(0.55, -0.05, col="#35a757", s=0.85)
    conveyor(0.3, 0.45)


def green_roof(x0, x1, y0, y1, z):
    b = Batch("gr", bev=0.01)
    b.box((x1 - x0 + 0.05, y1 - y0 + 0.05, 0.04), ((x0 + x1) / 2, (y0 + y1) / 2, z - 0.04), M("#e6efe2", 0.7))
    b.box((x1 - x0 - 0.02, y1 - y0 - 0.02, 0.05), ((x0 + x1) / 2, (y0 + y1) / 2, z - 0.02), M("#62b446", 0.9))
    b.flush()


def bales(x, y, n=3):
    b = Batch("bal", bev=0.006)
    for k in range(n):
        b.box((0.13, 0.13, 0.1), (x, y + k * 0.15, LZ), M(["#9aa3ad", "#c9a46a", "#7a9bd0"][k % 3], 0.7))
    b.flush()


def conveyor(x, y):
    b = Batch("conv", bev=0.004)
    b.box((0.3, 0.07, 0.04), (x, y, LZ + 0.12), M("#3a3f47", 0.55), rot=(0, 0, 0))
    for sy in (-0.1, 0.1):
        b.box((0.02, 0.02, 0.12), (x, y + sy * 0.0 + (0.12 if sy > 0 else -0.12) * 0.0, LZ), M("#59616e", 0.5))
    b.flush()


# --------------------------------------------------------------------------
# SOLAR PARK (L pad 3.0): big field + control building
# --------------------------------------------------------------------------
def b_solarpark(level, L=3.0):
    PM.lawn_pad(L, path=False)
    rows = 4 if level == 1 else 6
    cols = 6 if level == 1 else 8
    for ix in range(rows):
        solar_row2(-0.95 + ix * 0.4, 0.15, cols, pw=0.29, pd=0.22)
    b = Batch("ctl", bev=0.012)
    b.box((0.7, 0.5, 0.3), (1.0, -1.05, LZ), M("#e9e4d6", 0.6))
    b.box((0.74, 0.54, 0.04), (1.0, -1.05, LZ + 0.3), M("#2f8fe0", 0.5))
    b.box((0.02, 0.4, 0.14), (1.36, -1.05, LZ + 0.08), M("#bfe6ff", 0.15, emit=0.2))
    b.flush()
    sun_sign(1.36, -1.05, LZ + 0.48, 1.2)
    sign_stem(1.36, -1.05, 0.3)
    if level >= 2:
        turbine(-1.1, -0.9, 1.1, 0.46, 40, 1.0)
        turbine(-0.3, -1.25, 0.95, 0.4, 90, 0.9)
        UM_cab(0.5, -1.2)
        UM_cab(0.7, -1.2)
    for x, y in ((-1.3, 1.25), (0.0, 1.3), (1.2, 1.25)):
        MN.potted_tree(x, y, LZ, 0.5, 0.18)
    PM.flowers(1.2, 0.8, 10, 0.2, seed=4)


BUILDERS = {"dock": b_dock, "warehouse": b_warehouse, "cannery": b_cannery, "lighthouse": b_lighthouse, "terminal": b_terminal,
            "solar": b_solar, "wind": b_wind, "battery": b_battery, "recycling": b_recycling, "solarpark": b_solarpark}
LEVELS = {"dock": 3, "warehouse": 3, "cannery": 3, "lighthouse": 3, "terminal": 2,
          "solar": 3, "wind": 3, "battery": 3, "recycling": 3, "solarpark": 2}
SIZE = {"terminal": "L", "solarpark": "L"}
