"""Mayor Campaign parcel sprites (Blender python, bpy): service buildings in 3 levels + construction sites.

Called by tools/stage_buildings.py after stage_core.new_stage_scene (stage camera, world (0, 0, 0) = ground centre of the
parcel pad).  Conventions of render_sprites / models_new / city_models: +X = front (screen down-left), +Y = right side
(screen down-right).  Every model brings its own pad (side 1.5 = S or 3.0 = L, top at LZ) that exactly covers the clean
pad baked into the world, so a sprite drawn at the parcel anchor replaces the empty lot.

    BUILDERS[type](level, L)     house / school / clinic / waste / park (S, levels 1..3), university (L, levels 1..2)
    site(L)                      scaffolding, crane, dirt (construction / upgrade in progress)

Kenney CC0: City Kit Suburban (houses), City Kit Commercial (apartment block), City Kit Industrial (tank, solar panels),
City Kit Roads (cones, barriers), Nature Kit (trees, flowers); everything else from primitives.
"""
import math
import random

import bpy

import render_sprites as R
from render_sprites import M, box, cyl, cone, sphere, group, import_model
import models_new as MN
from models_new import Batch, Wins, plate, column_row, steps_x, tri_prism
import city_models as CM

LZ = CM.LZ          # 0.07 = scene_def.LZ
NAT = "nature-kit"


# --------------------------------------------------------------------------
# pads
# --------------------------------------------------------------------------
def pad(L, top, rim, tiles=None, n=5, seed=3):
    """L x L pad, rim + top (optionally a tile pattern)."""
    box((L, L, LZ - 0.012), (0, 0, 0), M(rim, 0.9), name="ppad")
    if not tiles:
        box((L - 0.07, L - 0.07, 0.012), (0, 0, LZ - 0.012), M(top, 0.92), name="ppad_top")
        return
    b = Batch("ppad_tiles")
    mats = [M(c, 0.9) for c in tiles]
    rng = random.Random(seed)
    cell = (L - 0.08) / n
    for a in range(n):
        for c in range(n):
            b.box((cell - 0.02, cell - 0.02, 0.012), (-L / 2 + 0.04 + cell * (a + 0.5), -L / 2 + 0.04 + cell * (c + 0.5),
                                                      LZ - 0.012), mats[rng.randrange(len(mats))])
    b.flush()


def lawn_pad(L, path=True, path_col="#e6dcc4"):
    pad(L, "#76c452", "#9a8f7c")
    if path:
        box((L / 2 - 0.04, 0.24, 0.008), (L / 4 + 0.02, 0, LZ), M(path_col, 0.85), name="path")


def hedge_row(x0, y0, x1, y1, h=0.11, w=0.09, col="#3f9a44"):
    dx, dy = x1 - x0, y1 - y0
    L = math.hypot(dx, dy)
    b = Batch("hedge", bev=0.02)
    b.box((L if abs(dx) > abs(dy) else w, w if abs(dx) > abs(dy) else L, h), ((x0 + x1) / 2, (y0 + y1) / 2, LZ),
          M(col, 0.9))
    b.flush()


def flowers(x, y, n=6, r=0.12, seed=1, cols=("#ff7aa8", "#ffd23a", "#ffffff", "#ff5a4a")):
    rng = random.Random(seed)
    for k in range(n):
        a = rng.uniform(0, 6.28)
        d = rng.uniform(0, r)
        sphere(0.03, (x + math.cos(a) * d, y + math.sin(a) * d, LZ + 0.04), M(rng.choice(cols), 0.6), sub=1)
        sphere(0.035, (x + math.cos(a) * d, y + math.sin(a) * d, LZ + 0.015), M("#4f9d4a", 0.9), sub=1,
               scale=(1, 1, 0.6))


def tree(x, y, name="tree_default", s=0.8, rot=0.0):
    return import_model(NAT, name, pos=(x, y, LZ - 0.01), rot_z=rot, scale=s)


def roof_flat(S, x0, x1, y0, y1, z, rim="#d8d6cf", deck="#9aa0a8"):
    MN.roof_deck(S, S, (x0 + x1) / 2, (y0 + y1) / 2, x1 - x0 + 0.04, y1 - y0 + 0.04, z, rim_mat=M(rim, 0.8),
                 deck_mat=M(deck, 0.8))


# --------------------------------------------------------------------------
# HOUSE: cottage -> family house -> apartment block (Kenney suburban / commercial)
# --------------------------------------------------------------------------
def b_house(level, L=1.5):
    if level == 3:
        pad(L, "#cfccc4", "#9a8f7c", tiles=("#d8d4ca", "#cfcbc0", "#e0dcd2"), n=4)
        CM.place_model("city-kit-commercial", "building-f", L * 0.8, 1.55,
                       [R.roof_rule("#c8453a"), R.wall_rule("#f0c9a0")], "pm_h3", x=-0.14, y=-0.06)
        for (bx, by) in ((L / 2 - 0.14, -L / 2 + 0.17), (L / 2 - 0.14, L / 2 - 0.17)):
            box((0.16, 0.16, 0.08), (bx, by, LZ), M("#9a9890", 0.8))
            sphere(0.09, (bx, by, LZ + 0.12), M("#4fa04a", 0.9), sub=2, scale=(1, 1, 0.85))
        CM.bench(L / 2 - 0.15, 0.25, 0.0, 0.9)
        MN.lamp_post(L / 2 - 0.12, -0.3, LZ, 0.42)
        MN.car(L / 2 - 0.2, 0.6, LZ, "#2f7fd0", 90.0, 0.8)
        return
    lawn_pad(L)
    if level == 1:
        CM.place_model("city-kit-suburban", "building-type-h", L * 0.62, 0.8,
                       [R.roof_rule("#c8453a"), R.wall_rule("#f6e7b5")], "pm_h1", x=-0.1, y=-0.05)
        box((0.03, 0.03, 0.2), (L / 2 - 0.12, 0.2, LZ), M("#5a3a20", 0.8))
        box((0.10, 0.07, 0.07), (L / 2 - 0.12, 0.2, LZ + 0.2), M("#d9402f", 0.5))
        R.bush((-L / 2 + 0.16, L / 2 - 0.16, LZ), 0.09, flowers="#ff7aa8", seed=1)
        flowers(L / 2 - 0.2, -L / 2 + 0.22, 7, 0.1, seed=2)
    else:
        CM.place_model("city-kit-suburban", "building-type-t", L * 0.74, 1.12,
                       [R.roof_rule("#3d70c8"), R.wall_rule("#fdf3e0")], "pm_h2", x=-0.1, y=-0.04)
        MN.car(L / 2 - 0.18, -L / 2 + 0.24, LZ, "#e0832f", 90.0, 0.8)
        R.bush((L / 2 - 0.14, L / 2 - 0.16, LZ), 0.09, flowers="#ffd23a", seed=3)
        R.bush((-L / 2 + 0.16, L / 2 - 0.16, LZ), 0.09, flowers="#ff7aa8", seed=4)
        flowers(L / 2 - 0.22, 0.32, 6, 0.08, seed=5)


# --------------------------------------------------------------------------
# SCHOOL: one-room schoolhouse -> school -> campus
# --------------------------------------------------------------------------
BRICK, BRICK_D, TRIM, SLATE = "#c8453a", "#a8352c", "#fbf8ee", "#4f5566"


def schoolhouse_body(x0, x1, y0, y1, h, roof_h=0.32, belfry=True, door_y=0.0):
    red, trim = M(BRICK, 0.75), M(TRIM, 0.6)
    W = Wins(glass="#8fd3f7", frame=TRIM, sill=TRIM, name="sh")
    S = Batch("sh_body", bev=0.012)
    S.box((x1 - x0 + 0.06, y1 - y0 + 0.06, 0.05), ((x0 + x1) / 2, (y0 + y1) / 2, LZ), M("#8f8a80", 0.85))
    S.box((x1 - x0, y1 - y0, h), ((x0 + x1) / 2, (y0 + y1) / 2, LZ + 0.05), red)
    for (cx, cy) in ((x1, y1), (x1, y0), (x0, y1)):
        S.box((0.045, 0.045, h), (cx, cy, LZ + 0.05), trim)
    zr = LZ + 0.05 + h
    S.box((x1 - x0 + 0.04, y1 - y0 + 0.04, 0.03), ((x0 + x1) / 2, (y0 + y1) / 2, zr - 0.03), trim)
    tri_prism(x1 - x0 + 0.14, y1 - y0 + 0.14, roof_h, ((x0 + x1) / 2, (y0 + y1) / 2, zr), M(SLATE, 0.6, spec=0.4), bev=0.01)
    tri_prism(0.03, y1 - y0 - 0.02, roof_h * 0.82, (x1 + 0.07, (y0 + y1) / 2, zr + 0.005), M(BRICK_D, 0.8))
    plate(S, "+X", x1, door_y, LZ + 0.05, 0.22, 0.3, 0.025, trim)
    plate(S, "+X", x1, door_y, LZ + 0.05, 0.16, 0.26, 0.035, M("#6f4325", 0.7))
    steps_x(S, x1, door_y, 0.32, 2, 0.025, 0.06, LZ, M("#bfb8aa", 0.85))
    n = max(2, int((x1 - x0) / 0.3))
    for k in range(n):
        xx = x0 + (k + 0.5) * (x1 - x0) / n
        W.one("+Y", y1, xx, LZ + 0.05 + h * 0.3, 0.11, min(0.2, h * 0.45), cross=True)
    S.flush()
    W.done()
    if belfry:
        bx = x1 - 0.14
        zb = zr + roof_h * 0.75
        g = group("belfry", pos=(bx, (y0 + y1) / 2, zb))
        wb = M(TRIM, 0.6)
        box((0.2, 0.2, 0.1), (0, 0, -0.02), wb, parent=g)
        for (px, py) in ((-0.08, -0.08), (0.08, -0.08), (0.08, 0.08), (-0.08, 0.08)):
            box((0.03, 0.03, 0.16), (px, py, 0.08), wb, parent=g)
        cyl(0.06, 0.08, (0, 0, 0.1), M("#f5b81c", 0.25, 0.9), seg=16, radius_top=0.03, parent=g)
        box((0.24, 0.24, 0.025), (0, 0, 0.24), wb, parent=g)
        R.pyramid(0.26, 0.26, 0.16, (0, 0, 0.265), M(SLATE, 0.6), parent=g)
    return zr


def b_school(level, L=1.5):
    pad(L, "#d8b880", "#9a7b52", tiles=("#d8b880", "#d0ad73", "#dcc08c"), n=4)
    if level == 1:
        schoolhouse_body(-0.55, 0.25, -0.34, 0.34, 0.40, 0.30)
        R.flag(None, (0.55, -0.55, LZ), 0.85, "#2f6fd0")
        R.school_sign((0.5, 0.5, LZ), 0)
        CM.bench(0.55, 0.05, 0.0, 0.85)
        R.bush((-0.6, 0.6, LZ), 0.08, flowers="#ffd23a", seed=2)
        return
    if level == 2:
        # two storeys, long front, clock gable, flag, bike rack, playground lines
        schoolhouse_body(-0.62, 0.22, -0.58, 0.40, 0.62, 0.34, belfry=False, door_y=-0.1)
        R.clock(None, (0.31, -0.09, LZ + 0.05 + 0.62 + 0.13), "+X", 0.075)
        R.flag(None, (0.6, 0.6, LZ), 0.95, "#2f6fd0")
        # court lines on the yard
        lm = M("#fbfbf4", 0.6)
        for (x, y, w, d) in ((0.5, -0.2, 0.012, 0.7), (0.62, -0.2, 0.26, 0.012), (0.38, -0.2, 0.26, 0.012)):
            box((w if w > 0.02 else 0.26, d if d > 0.02 else 0.012, 0.004), (x, y, LZ), lm)
        cyl(0.012, 0.36, (0.66, -0.58, LZ), M("#3b3f48", 0.5, 0.4), seg=6)
        box((0.02, 0.12, 0.09), (0.66, -0.58, LZ + 0.34), M("#fbfbf4", 0.5))
        MN.potted_tree(-0.62, 0.62, LZ, 0.4, 0.13)
        R.bush((0.12, 0.58, LZ), 0.08, flowers="#ff7aa8", seed=5)
        return
    # level 3: campus - main block + wing + tower with clock and bell, sports court, school bus
    zr = schoolhouse_body(-0.66, 0.05, -0.62, 0.30, 0.66, 0.32, belfry=False, door_y=-0.16)
    S = Batch("wing", bev=0.012)
    S.box((0.42, 0.34, 0.42), (-0.45, 0.50, LZ), M(BRICK, 0.75))
    S.box((0.46, 0.38, 0.04), (-0.45, 0.50, LZ + 0.42), M(TRIM, 0.6))
    S.flush()
    W = Wins(glass="#8fd3f7", frame=TRIM, name="wg")
    for xx in (-0.55, -0.35):
        W.one("+Y", 0.67, xx, LZ + 0.14, 0.1, 0.16)
    W.one("+X", -0.24, 0.5, LZ + 0.14, 0.1, 0.16)
    W.done()
    # tower
    T = Batch("tower", bev=0.012)
    T.box((0.24, 0.24, 0.78), (-0.1, -0.42, LZ + 0.05), M(BRICK, 0.75))
    T.box((0.28, 0.28, 0.04), (-0.1, -0.42, LZ + 0.83), M(TRIM, 0.6))
    for (px, py) in ((-0.19, -0.51), (-0.01, -0.51), (-0.01, -0.33), (-0.19, -0.33)):
        T.box((0.035, 0.035, 0.16), (px, py, LZ + 0.87), M(TRIM, 0.6))
    T.box((0.30, 0.30, 0.03), (-0.1, -0.42, LZ + 1.03), M(TRIM, 0.6))
    T.flush()
    cyl(0.055, 0.07, (-0.1, -0.42, LZ + 0.9), M("#f5b81c", 0.25, 0.9), seg=16, radius_top=0.028)
    R.pyramid(0.32, 0.32, 0.2, (-0.1, -0.42, LZ + 1.06), M(SLATE, 0.6))
    R.clock(None, (0.025, -0.42, LZ + 0.68), "+X", 0.07)
    R.clock(None, (-0.1, -0.295, LZ + 0.68), "+Y", 0.07)
    R.flag(None, (0.62, 0.62, LZ), 0.9, "#2f6fd0")
    # sports court
    box((0.42, 0.62, 0.006), (0.46, -0.28, LZ), M("#d9573a", 0.8))
    lm = M("#fbfbf4", 0.6)
    box((0.42, 0.012, 0.007), (0.46, -0.28, LZ), lm)
    box((0.012, 0.62, 0.007), (0.67, -0.28, LZ), lm)
    box((0.012, 0.62, 0.007), (0.25, -0.28, LZ), lm)
    # school bus
    bus = group("bus", pos=(0.56, 0.45, LZ), rot=(0, 0, 90), scale=0.72)
    Bb = Batch("bus", parent=bus)
    Bb.box((0.42, 0.17, 0.14), (0, 0, 0.03), M("#f5b81c", 0.4, spec=0.6))
    Bb.box((0.38, 0.175, 0.05), (0.0, 0, 0.11), M("#a9dcf7", 0.1, emit=0.15))
    Bb.box((0.44, 0.18, 0.012), (0, 0, 0.17), M("#f5b81c", 0.4))
    for sx in (-0.13, 0.13):
        for sy in (-1, 1):
            Bb.cyl(0.035, 0.03, (sx, sy * 0.085, 0.035), M("#25272c", 0.8), seg=8, axis="y", center=True)
    Bb.flush()


# --------------------------------------------------------------------------
# CLINIC: small clinic -> health centre -> hospital wing
# --------------------------------------------------------------------------
def clinic_block(x0, x1, y0, y1, floors, fh=0.3, roof="flat", glass="#9fd4ff"):
    white, white_d = M("#f8f8f6", 0.6), M("#dcdcd8", 0.7)
    teal = M("#4fb6c4", 0.45)
    W = Wins(glass="#8fd3f7", frame="#ffffff", sill="#dcdcd8", name="cl")
    S = Batch("cl_body", bev=0.012)
    h = floors * fh
    S.box((x1 - x0 + 0.06, y1 - y0 + 0.06, 0.05), ((x0 + x1) / 2, (y0 + y1) / 2, LZ), white_d)
    S.box((x1 - x0, y1 - y0, h), ((x0 + x1) / 2, (y0 + y1) / 2, LZ + 0.05), white)
    for f in range(1, floors):
        S.box((x1 - x0 + 0.02, y1 - y0 + 0.02, 0.025), ((x0 + x1) / 2, (y0 + y1) / 2, LZ + 0.05 + f * fh - 0.012), teal)
    zt = LZ + 0.05 + h
    for f in range(floors):
        z = LZ + 0.05 + f * fh + fh * 0.32
        n = max(2, int((x1 - x0) / 0.25))
        for k in range(n):
            W.one("+Y", y1, x0 + (k + 0.5) * (x1 - x0) / n, z, 0.12, fh * 0.42, cross=False)
        if f > 0:
            m = max(1, int((y1 - y0) / 0.28))
            for k in range(m):
                W.one("+X", x1, y0 + (k + 0.5) * (y1 - y0) / m, z, 0.12, fh * 0.42, cross=False)
    S.flush()
    W.done()
    if roof == "flat":
        R2 = Batch("cl_roof")
        roof_flat(R2, x0, x1, y0, y1, zt)
        R2.flush()
    else:
        S2 = Batch("cl_top", bev=0.01)
        S2.box((x1 - x0 + 0.04, y1 - y0 + 0.04, 0.035), ((x0 + x1) / 2, (y0 + y1) / 2, zt), white_d)
        S2.flush()
        tri_prism(y1 - y0 + 0.12, x1 - x0 + 0.14, 0.26, ((x0 + x1) / 2, (y0 + y1) / 2, zt + 0.035),
                  M("#d9402f", 0.55, spec=0.45), rot=(0, 0, 90), bev=0.01)
    return zt


def entrance(x1, yc, w=0.3, h=0.3):
    S = Batch("ent", bev=0.01)
    plate(S, "+X", x1, yc, LZ + 0.05, w, h, 0.03, M("#9fd4ff", 0.15, emit=0.2))
    plate(S, "+X", x1, yc, LZ + 0.05, 0.012, h, 0.04, M("#dcdcd8", 0.7))
    S.box((0.2, w + 0.12, 0.03), (x1 + 0.09, yc, LZ + 0.05 + h + 0.04), M("#f4f4f2", 0.5))
    for yy in (yc - w / 2 - 0.03, yc + w / 2 + 0.03):
        S.box((0.025, 0.025, h + 0.04), (x1 + 0.17, yy, LZ + 0.05), M("#dcdcd8", 0.7))
    steps_x(S, x1, yc, w + 0.08, 2, 0.025, 0.06, LZ, M("#d8d6cf", 0.85))
    S.flush()


def b_clinic(level, L=1.5):
    pad(L, "#eceae4", "#a9a9a0", tiles=("#eceae4", "#e2e0d8", "#f2f0ea"), n=4)
    if level == 1:
        zt = clinic_block(-0.55, 0.22, -0.42, 0.40, 1, 0.42, roof="gable")
        entrance(0.22, -0.12, 0.24, 0.28)
        R.red_cross(None, (0.232, 0.22, LZ + 0.3), 0.2, "+X")
        R.red_cross(None, (-0.17, 0.468, zt + 0.1), 0.15, "+Y")
        g = group("clsign", pos=(0.6, 0.55, LZ))
        box((0.035, 0.035, 0.36), (0, 0, 0), M("#b8bcc4", 0.4, 0.5), parent=g)
        cyl(0.12, 0.03, (0.0, 0, 0.44), M("#fbfbfb", 0.5), seg=24, rot=(0, 90, 0), center=True, parent=g)
        R.red_cross(g, (0.02, 0, 0.44), 0.13, "+X", plate=False)
        R.bush((0.55, -0.6, LZ), 0.08, flowers="#ff7aa8", seed=3)
        CM.bench(0.55, 0.05, 0.0, 0.85)
        return
    if level == 2:
        zt = clinic_block(-0.62, 0.20, -0.60, 0.42, 2, 0.30)
        entrance(0.20, -0.2, 0.3, 0.28)
        R.red_cross(None, (0.212, 0.2, LZ + 0.5), 0.22, "+X")
        R.red_cross(None, (-0.21, -0.09, zt + 0.032), 0.3, "+Z")
        R.ambulance(None, (0.55, 0.45, LZ), 90.0, 0.85)
        CM.bench(0.55, -0.62, 0.0, 0.85)
        R.bush((0.55, -0.25, LZ), 0.08, flowers="#ff7aa8", seed=4)
        MN.potted_tree(-0.62, 0.62, LZ, 0.4, 0.13)
        return
    # level 3: hospital wing - 3 storeys, glass entrance hall, rooftop helipad, two ambulances
    zt = clinic_block(-0.66, 0.16, -0.64, 0.30, 3, 0.29)
    hall = Batch("hall", bev=0.01)
    hall.box((0.30, 0.34, 0.30), (0.31, -0.32, LZ), M("#bfe6ff", 0.1, emit=0.15, spec=0.9))
    hall.box((0.34, 0.38, 0.04), (0.31, -0.32, LZ + 0.30), M("#f4f4f2", 0.5))
    hall.flush()
    R.red_cross(None, (0.172, 0.12, LZ + 0.72), 0.24, "+X")
    R.red_cross(None, (-0.25, 0.312, LZ + 0.72), 0.2, "+Y")
    # helipad: grey disc + white ring + H
    cyl(0.28, 0.02, (-0.25, -0.17, zt + 0.03), M("#6a7280", 0.6), seg=32)
    cyl(0.25, 0.022, (-0.25, -0.17, zt + 0.03), M("#fbfbf4", 0.5), seg=32)
    cyl(0.22, 0.024, (-0.25, -0.17, zt + 0.03), M("#6a7280", 0.6), seg=32)
    hm = M("#f5b81c", 0.5)
    for dy in (-0.07, 0.07):
        box((0.2, 0.035, 0.006), (-0.25, -0.17 + dy, zt + 0.054), hm)
    box((0.035, 0.12, 0.006), (-0.25, -0.17, zt + 0.054), hm)
    R.ambulance(None, (0.58, 0.45, LZ), 90.0, 0.85)
    MN.potted_tree(-0.64, 0.62, LZ, 0.4, 0.13)
    R.bush((0.12, 0.62, LZ), 0.08, flowers="#ff7aa8", seed=6)


# --------------------------------------------------------------------------
# WASTE: collection depot -> recycling centre -> recycling plant (clean: green roof, solar, no smoke)
# --------------------------------------------------------------------------
BIN_COLS = ("#2f7fd0", "#f2b41f", "#3aa84a")


def bins(x, y0, n=3, s=1.0, rot_z=0.0):
    for k in range(n):
        col = BIN_COLS[k % 3]
        g = group("bin", pos=(x, y0 + k * 0.2 * s, LZ), rot=(0, 0, rot_z), scale=s)
        MN.bx((0.16, 0.18, 0.2), (0, 0, 0), M(col, 0.45), bev=0.015, parent=g)
        MN.bx((0.18, 0.2, 0.03), (0.0, 0, 0.2), M(col, 0.4), bev=0.01, parent=g)
        box((0.01, 0.09, 0.02), (0.085, 0, 0.13), M("#ffffff", 0.5), parent=g)


def bales(x, y, n=4, seed=1):
    rng = random.Random(seed)
    cols = ("#9fd0f2", "#e9e4d2", "#b0b6c0", "#d8c37a")
    for k in range(n):
        MN.bx((0.15, 0.15, 0.13), (x + (k % 2) * 0.17, y + (k // 2 % 2) * 0.17, LZ + (k // 4) * 0.13),
              M(cols[rng.randrange(4)], 0.7), bev=0.015)


def chain_fence(x0, y0, x1, y1, h=0.22):
    post, mesh = M("#8a929e", 0.4, 0.6), M("#c9ced6", 0.5, 0.5, alpha=0.55)
    L = math.hypot(x1 - x0, y1 - y0)
    n = max(2, int(L / 0.3))
    b = Batch("cfence")
    for k in range(n + 1):
        t = k / n
        b.cyl(0.012, h, (x0 + (x1 - x0) * t, y0 + (y1 - y0) * t, LZ), post, seg=6)
    b.flush()
    alongx = abs(x1 - x0) > abs(y1 - y0)
    box((L if alongx else 0.006, 0.006 if alongx else L, h * 0.85), ((x0 + x1) / 2, (y0 + y1) / 2, LZ + 0.02), mesh)


def b_waste(level, L=1.5):
    pad(L, "#c3c0b8", "#8f8c84", tiles=("#c8c5bd", "#bfbcb4", "#cdcac2"), n=4)
    green, green_d = M("#3aa84a", 0.7), M("#2f8f3e", 0.7)
    wall = M("#e4ece6", 0.6)
    if level == 1:
        # fenced depot: small shed, a row of bins, a skip, a green truck
        S = Batch("shed", bev=0.012)
        S.box((0.42, 0.5, 0.32), (-0.42, -0.3, LZ), wall)
        S.box((0.5, 0.58, 0.04), (-0.42, -0.3, LZ + 0.32), green)
        S.flush()
        d = Batch("door")
        plate(d, "+X", -0.21, -0.3, LZ, 0.22, 0.24, 0.02, M("#6a7280", 0.55))
        d.flush()
        CM.recycle_emblem((-0.205, -0.05, LZ + 0.2), 0.08, "+X")
        bins(0.35, -0.55, 3, 1.0)
        MN.bx((0.3, 0.44, 0.16), (-0.4, 0.42, LZ), M("#2f8f3e", 0.6), bev=0.02)       # skip
        MN.truck(0.45, 0.45, LZ, 90.0, col="#f4f4f2", cab="#3aa84a", s=0.75)
        chain_fence(-0.68, -0.68, -0.68, 0.68)
        chain_fence(-0.68, 0.68, 0.0, 0.68)
        return
    if level == 2:
        x0, x1, y0, y1 = -0.66, 0.08, -0.62, 0.36
        S = Batch("rc_body", bev=0.012)
        S.box((x1 - x0, y1 - y0, 0.5), ((x0 + x1) / 2, (y0 + y1) / 2, LZ), wall)
        S.box((x1 - x0 + 0.12, y1 - y0 + 0.12, 0.05), ((x0 + x1) / 2, (y0 + y1) / 2, LZ + 0.5), green_d)
        S.box((x1 - x0 + 0.04, y1 - y0 + 0.04, 0.03), ((x0 + x1) / 2, (y0 + y1) / 2, LZ + 0.55), green)
        for yy in (-0.42, -0.06):
            plate(S, "+X", x1, yy, LZ, 0.28, 0.32, 0.02, M("#f2b41f", 0.6))
            plate(S, "+X", x1, yy, LZ, 0.22, 0.28, 0.03, M("#6a7280", 0.55, 0.3))
        S.flush()
        CM.recycle_emblem((x1 + 0.01, 0.2, LZ + 0.33), 0.12, "+X")
        rng = random.Random(3)
        for k in range(6):
            R.bush((rng.uniform(x0 + 0.1, x1 - 0.1), rng.uniform(y0 + 0.1, y1 - 0.1), LZ + 0.58), 0.05, seed=k)
        bins(0.45, -0.62, 3, 1.0)
        bales(0.3, 0.42, 4, seed=2)
        MN.truck(0.55, 0.05, LZ, 90.0, col="#f4f4f2", cab="#3aa84a", s=0.75)
        return
    # level 3: plant - big hall with sawtooth solar roof, sorting tower + conveyor, tanks, two trucks, bales
    x0, x1, y0, y1 = -0.68, 0.12, -0.66, 0.2
    S = Batch("pl_body", bev=0.012)
    S.box((x1 - x0, y1 - y0, 0.56), ((x0 + x1) / 2, (y0 + y1) / 2, LZ), wall)
    S.box((x1 - x0 + 0.04, y1 - y0 + 0.04, 0.05), ((x0 + x1) / 2, (y0 + y1) / 2, LZ + 0.56), green_d)
    for yy in (-0.46, -0.12):
        plate(S, "+X", x1, yy, LZ, 0.28, 0.34, 0.02, M("#f2b41f", 0.6))
        plate(S, "+X", x1, yy, LZ, 0.22, 0.3, 0.03, M("#6a7280", 0.55, 0.3))
    # sorting tower
    S.box((0.36, 0.34, 0.92), (-0.48, 0.45, LZ), wall)
    S.box((0.40, 0.38, 0.05), (-0.48, 0.45, LZ + 0.92), green_d)
    S.flush()
    Wn = Wins(glass="#8fd3f7", frame="#ffffff", name="plw")
    for z in (0.3, 0.6):
        Wn.one("+Y", 0.62, -0.48, LZ + z, 0.14, 0.14, cross=False)
        Wn.one("+X", -0.30, 0.45, LZ + z, 0.14, 0.14, cross=False)
    Wn.done()
    MN.sawtooth(x0 + 0.04, x1 - 0.04, y0 + 0.04, y1 - 0.04, LZ + 0.61, 3, 0.12, M("#8a929e", 0.4, 0.5),
                M("#2c4a7a", 0.15, 0.3), M("#e4ece6", 0.6), name="saw")
    MN.conveyor(-0.3, LZ + 0.75, 0.05, LZ + 0.2, 0.42)
    CM.recycle_emblem((x1 + 0.01, 0.06, LZ + 0.36), 0.12, "+X")
    CM.recycle_emblem((-0.48, 0.623, LZ + 0.78), 0.1, "+Y")
    for k, yy in enumerate((0.42, 0.62)):
        MN.storage_tank(0.12, yy, LZ, 0.1, 0.3, col="#c9d4e2", band="#3aa84a")
    bins(0.45, -0.66, 3, 1.0)
    bales(0.36, 0.25, 4, seed=5)
    MN.truck(0.6, 0.0, LZ, 90.0, col="#f4f4f2", cab="#3aa84a", s=0.75)
    MN.truck(0.6, -0.36, LZ, 90.0, col="#2f7fd0", cab="#3aa84a", s=0.7)


# --------------------------------------------------------------------------
# PARK: lawn + bench -> fountain + trees -> garden square with pavilion
# --------------------------------------------------------------------------
def b_park(level, L=1.5):
    pad(L, "#6cc04a", "#c9c5bb")
    pm = M("#e6dcc4", 0.85)
    if level == 1:
        box((L - 0.1, 0.2, 0.006), (0, 0, LZ), pm, name="path")
        tree(-0.42, -0.4, "tree_default", 0.55, 20)
        tree(-0.5, 0.05, "tree_small", 0.6, 70)
        CM.bench(0.25, 0.22, 0.0, 1.0)
        flowers(0.38, -0.38, 9, 0.14, seed=1)
        R.bush((-0.45, 0.45, LZ), 0.09, flowers="#ffd23a", seed=1)
        R.bush((0.5, 0.52, LZ), 0.08, seed=2)
        return
    if level == 2:
        box((L - 0.1, 0.22, 0.006), (0, 0, LZ), pm, name="path")
        box((0.22, L - 0.1, 0.006), (0, 0, LZ), pm, name="path")
        cyl(0.36, 0.007, (0, 0, LZ), pm, seg=32, name="plaza")
        CM.fountain(0, 0, 0.26)
        for k, (tx, ty) in enumerate(((-0.45, -0.45), (-0.45, 0.47), (0.47, -0.47))):
            tree(tx, ty, ("tree_oak", "tree_default", "tree_fat")[k], 0.58, 40 * k)
        for (bx, by, rz) in ((0.42, 0.2, 0.0), (0.2, 0.42, 90.0)):
            CM.bench(bx, by, rz, 0.95)
        flowers(0.45, -0.42, 9, 0.13, seed=3)
        MN.lamp_post(0.2, -0.2, LZ, 0.4)
        return
    # level 3: garden square - pavilion (gazebo), fountain, hedged flower beds, lamps, more trees
    box((L - 0.1, 0.2, 0.006), (0, 0, LZ), pm, name="path")
    box((0.2, L - 0.1, 0.006), (0, 0, LZ), pm, name="path")
    for (sx, sy) in ((1, 1), (1, -1), (-1, 1)):
        cx, cy = sx * 0.4, sy * 0.4
        hedge_row(cx - 0.22, cy - 0.22 * sy, cx + 0.22, cy - 0.22 * sy)
        hedge_row(cx - 0.22 * sx, cy - 0.22, cx - 0.22 * sx, cy + 0.22)
        CM.flower_bed(cx + 0.02 * sx, cy + 0.02 * sy, 0.3, 0.3, ("#ff7aa8", "#ffd23a", "#b07ae8")[(sx + sy) % 3], seed=sx + 2 * sy)
    # pavilion at the back-left quarter
    g = group("pavilion", pos=(-0.42, -0.42, LZ))
    wht, roof = M("#fbf8ee", 0.6), M("#3aa0a0", 0.5, spec=0.4)
    cyl(0.3, 0.05, (0, 0, 0), M("#d9d4c7", 0.7), seg=8, parent=g)
    for k in range(6):
        a = 2 * math.pi * k / 6
        cyl(0.02, 0.36, (math.cos(a) * 0.24, math.sin(a) * 0.24, 0.05), wht, seg=8, parent=g)
    cyl(0.3, 0.04, (0, 0, 0.41), wht, seg=8, parent=g)
    cone(0.34, 0.24, (0, 0, 0.45), roof, seg=8, parent=g)
    sphere(0.03, (0, 0, 0.7), M("#f5b81c", 0.25, 0.9), sub=1, parent=g)
    CM.fountain(0.0, 0.0, 0.2)
    tree(-0.62, 0.62, "tree_oak", 0.6, 30)
    tree(0.62, -0.62, "tree_detailed", 0.6, 10)
    MN.lamp_post(0.16, 0.16, LZ, 0.42)
    MN.lamp_post(-0.16, 0.22, LZ, 0.42)
    CM.bench(0.25, -0.62, 90.0, 0.9)


# --------------------------------------------------------------------------
# UNIVERSITY (L): hall with portico -> full university with dome and wings
# --------------------------------------------------------------------------
def b_university(level, L=3.0):
    if level >= 2:
        CM.university()
        return
    CM.civic_pad(3.0, top="#e8dfc8", rim="#9a8f7c", tiles=("#ebe3cc", "#e0d6bb", "#f0e9d6"), n=9, seed=8)
    stone, stone_d = M("#f3e6c4", 0.7), M("#d9c49a", 0.75)
    base = M("#b9a27a", 0.8)
    roofm = M("#4f5d7a", 0.6, spec=0.45)
    W = Wins(glass="#8fd3f7", frame="#fff7e0", sill="#d9c49a", name="uw")
    S = Batch("uni1", bev=0.012)
    x0, x1, y0, y1 = -1.1, -0.15, -0.9, 0.9
    S.box((x1 - x0 + 0.08, y1 - y0 + 0.08, 0.08), ((x0 + x1) / 2, 0, LZ), base)
    S.box((x1 - x0, y1 - y0, 0.68), ((x0 + x1) / 2, 0, LZ + 0.08), stone)
    S.box((x1 - x0 + 0.06, y1 - y0 + 0.06, 0.06), ((x0 + x1) / 2, 0, LZ + 0.76), stone_d)
    for xx in (-0.95, -0.7, -0.45):
        W.one("+Y", y1, xx, LZ + 0.2, 0.11, 0.18, arch=True)
        W.one("+Y", y1, xx, LZ + 0.5, 0.11, 0.14)
    for yy in (-0.7, -0.45, 0.45, 0.7):
        W.one("+X", x1, yy, LZ + 0.2, 0.11, 0.18, arch=True)
        W.one("+X", x1, yy, LZ + 0.5, 0.11, 0.14)
    tx = x1 + 0.36
    S.box((tx - x1 + 0.06, 0.9, 0.08), ((x1 + tx) / 2, 0, LZ), base)
    column_row(S, "+X", tx - 0.07, [-0.33, -0.11, 0.11, 0.33], LZ + 0.08, 0.6, 0.042, stone)
    S.box((tx - x1 + 0.04, 0.96, 0.09), ((x1 + tx) / 2, 0, LZ + 0.68), stone_d)
    tri_prism(tx - x1 + 0.1, 1.0, 0.22, ((x1 + tx) / 2, 0, LZ + 0.77), roofm, bev=0.01)
    tri_prism(0.03, 0.86, 0.18, (tx + 0.045, 0, LZ + 0.785), stone)
    steps_x(S, tx - 0.02, 0, 0.8, 3, 0.02, 0.07, LZ, M("#e6d6b2", 0.85))
    plate(S, "+X", x1, 0, LZ + 0.08, 0.26, 0.42, 0.03, M("#6f4325", 0.7))
    S.flush()
    W.done()
    tri_prism(y1 - y0 + 0.1, x1 - x0 + 0.12, 0.3, ((x0 + x1) / 2, 0, LZ + 0.82), roofm, rot=(0, 0, 90), bev=0.01)
    R.clock(None, (tx + 0.07, 0, LZ + 0.86), "+X", 0.075)
    lawn = M("#6cc04a", 0.92)
    for s in (-1, 1):
        box((0.9, 0.7, 0.02), (0.85, s * 0.85, LZ - 0.006), lawn, name="lawn")
        CM.nat_tree(0.9, s * 1.0, "tree_oak" if s < 0 else "tree_default", 0.9, rot=40 * s)
        CM.bench(1.1, s * 0.45, 0.0, 1.0)
        MN.lamp_post(0.6, s * 0.55, LZ, 0.5)
    R.flag(None, (1.3, 0.0, LZ), 0.85, "#2f6fd0")


# --------------------------------------------------------------------------
# construction site (S / L)
# --------------------------------------------------------------------------
def site(L):
    big = L > 2
    rng = random.Random(11 if big else 7)
    box((L, L, LZ - 0.012), (0, 0, 0), M("#9a7b52", 0.9), name="spad")
    box((L - 0.07, L - 0.07, 0.012), (0, 0, LZ - 0.012), M("#b98a55", 0.95), name="spad_top")
    dd = M("#a27445", 0.95)
    for _ in range(8 if not big else 16):
        w = rng.uniform(0.12, 0.3)
        box((w, w * rng.uniform(0.5, 1.0), 0.006), (rng.uniform(-L / 2 + 0.2, L / 2 - 0.2), rng.uniform(-L / 2 + 0.2, L / 2 - 0.2), LZ),
            dd, rot=(0, 0, rng.uniform(0, 90)), name="dirt")
    s = 1.0 if not big else 1.6
    # concrete base + frame of the building being raised
    conc, conc_d = M("#c9c5bb", 0.8), M("#a9a59b", 0.85)
    fx0, fx1, fy0, fy1 = -0.55 * s, 0.15 * s, -0.5 * s, 0.4 * s
    F = Batch("frame", bev=0.008)
    F.box((fx1 - fx0, fy1 - fy0, 0.05), ((fx0 + fx1) / 2, (fy0 + fy1) / 2, LZ), conc_d)
    fh = 0.3 * (1.0 if not big else 1.15)
    nf = 2
    for f in range(nf):
        z = LZ + 0.05 + f * fh
        for (cx, cy) in ((fx0, fy0), (fx1, fy0), (fx0, fy1), (fx1, fy1), ((fx0 + fx1) / 2, fy1), (fx0, (fy0 + fy1) / 2)):
            F.box((0.05, 0.05, fh), (cx, cy, z), conc)
        F.box((fx1 - fx0 + 0.06, fy1 - fy0 + 0.06, 0.04), ((fx0 + fx1) / 2, (fy0 + fy1) / 2, z + fh), conc_d)
    # partial walls on the ground floor (bricks rising)
    F.box((fx1 - fx0, 0.05, 0.16), ((fx0 + fx1) / 2, fy0, LZ + 0.05), M("#c8603f", 0.85))
    F.box((0.05, (fy1 - fy0) * 0.6, 0.12), (fx0, fy0 + (fy1 - fy0) * 0.3, LZ + 0.05), M("#c8603f", 0.85))
    F.flush()
    # scaffolding on the two visible sides (+X front, +Y right)
    pipe, plank = M("#d9a03a", 0.5, 0.3), M("#b88a52", 0.85)
    Sc = Batch("scaf")
    top = LZ + 0.05 + nf * fh + 0.1
    ox, oy = fx1 + 0.1, fy1 + 0.1
    for k in range(4):
        y = fy0 + (fy1 - fy0) * k / 3
        Sc.cyl(0.012, top - LZ, (ox, y, LZ), pipe, seg=6)
        x = fx0 + (fx1 - fx0) * k / 3
        Sc.cyl(0.012, top - LZ, (x, oy, LZ), pipe, seg=6)
    for z in [LZ + 0.05 + f * fh + 0.02 for f in range(nf + 1)]:
        Sc.box((0.012, fy1 - fy0 + 0.02, 0.012), (ox, (fy0 + fy1) / 2, z + fh * 0.5), pipe)
        Sc.box((fx1 - fx0 + 0.02, 0.012, 0.012), ((fx0 + fx1) / 2, oy, z + fh * 0.5), pipe)
        Sc.box((0.09, fy1 - fy0, 0.014), (ox - 0.045, (fy0 + fy1) / 2, z), plank)
        Sc.box((fx1 - fx0, 0.09, 0.014), ((fx0 + fx1) / 2, oy - 0.045, z), plank)
    # diagonal braces
    for k in range(3):
        y = fy0 + (fy1 - fy0) * (k + 0.5) / 3
        Sc.box((0.012, (fy1 - fy0) / 3 * 1.1, 0.012), (ox + 0.005, y, LZ + 0.05 + fh * 0.5), pipe,
               rot=(math.degrees(math.atan2(fh, (fy1 - fy0) / 3)), 0, 0))
    Sc.flush()
    # crane (tower crane for L, mobile crane for S)
    yel, dark = M("#f5b81c", 0.45, 0.2), M("#3b3f48", 0.5, 0.3)
    if big:
        cx, cy = -0.95, 0.85
        Cr = Batch("crane", bev=0.006)
        hmast = 1.75
        Cr.box((0.3, 0.3, 0.08), (cx, cy, LZ), M("#8a929e", 0.6))
        for (dx, dy) in ((-0.07, -0.07), (0.07, -0.07), (0.07, 0.07), (-0.07, 0.07)):
            Cr.box((0.025, 0.025, hmast), (cx + dx, cy + dy, LZ + 0.08), yel)
        for k in range(9):
            z = LZ + 0.08 + k * hmast / 9
            Cr.box((0.16, 0.012, 0.012), (cx, cy - 0.07, z), yel, rot=(0, 30 if k % 2 else -30, 0))
            Cr.box((0.012, 0.16, 0.012), (cx + 0.07, cy, z), yel, rot=(30 if k % 2 else -30, 0, 0))
        zt = LZ + 0.08 + hmast
        Cr.box((0.22, 0.22, 0.14), (cx, cy, zt), yel)                       # cab
        Cr.box((0.16, 0.18, 0.08), (cx + 0.06, cy, zt + 0.02), M("#a9dcf7", 0.1, emit=0.2))
        Cr.box((1.9, 0.08, 0.08), (cx + 0.75, cy - 0.35, zt + 0.16), yel, rot=(0, 0, -25))   # jib towards the site
        Cr.box((0.5, 0.08, 0.06), (cx - 0.35, cy + 0.12, zt + 0.16), yel, rot=(0, 0, -25))
        Cr.box((0.22, 0.2, 0.16), (cx - 0.52, cy + 0.2, zt + 0.06), conc_d)  # counterweight
        Cr.flush()
        hx, hy = cx + 1.35, cy - 0.62
        cyl(0.006, 0.7, (hx, hy, zt - 0.55), dark, seg=4)
        box((0.18, 0.18, 0.08), (hx, hy, zt - 0.62), M("#c8603f", 0.85))    # pallet of bricks on the hook
    else:
        g = group("mcrane", pos=(0.55, 0.5, LZ), rot=(0, 0, 90))
        Cb = Batch("mcr", parent=g, bev=0.008)
        Cb.box((0.42, 0.2, 0.1), (0, 0, 0.04), yel)
        Cb.box((0.12, 0.18, 0.1), (0.15, 0, 0.14), M("#a9dcf7", 0.1, emit=0.2))
        for sx in (-0.14, 0.0, 0.14):
            for sy in (-1, 1):
                Cb.cyl(0.035, 0.03, (sx, sy * 0.1, 0.035), M("#25272c", 0.8), seg=8, axis="y", center=True)
        Cb.box((0.08, 0.08, 0.08), (-0.08, 0, 0.14), dark)
        Cb.box((0.9, 0.05, 0.05), (-0.42, 0, 0.5), yel, rot=(0, 52, 0))
        Cb.flush()
        cyl(0.005, 0.35, (-0.55, 0.5 + 0.0, LZ + 0.6), dark, seg=4)
    # props: cones, barrier, pallets, sand pile, cement mixer drum
    for k, (x, y) in enumerate(((L / 2 - 0.12, -L / 2 + 0.12), (L / 2 - 0.12, -L / 2 + 0.45), (L / 2 - 0.45, -L / 2 + 0.1))):
        R.cone_model((x, y, LZ), 15 * k, 1.5 if not big else 1.8)
    R.barrier_model((L / 2 - 0.12, 0.1 * s, LZ), 90, 1.4 if not big else 1.7)
    MN.pallet_stack(-L / 2 + 0.25, -L / 2 + 0.28, LZ, 2)
    sand = M("#d9b77a", 0.95)
    sphere(0.18 * s, (-L / 2 + 0.3, L / 2 - 0.3, LZ - 0.06 * s), sand, sub=2, scale=(1.2, 1.0, 0.55))
    if big:
        MN.pallet_stack(0.9, -1.1, LZ, 3)
        sphere(0.25, (1.1, 0.9, LZ - 0.08), sand, sub=2, scale=(1.2, 1.0, 0.55))
        MN.truck(1.05, 0.35, LZ, 90.0, col="#f5b81c", cab="#e0832f", s=1.0)


BUILDERS = {"house": b_house, "school": b_school, "clinic": b_clinic, "waste": b_waste, "park": b_park,
            "university": b_university}
LEVELS = {"house": 3, "school": 3, "clinic": 3, "waste": 3, "park": 3, "university": 2}
SIZE = {"university": "L"}
