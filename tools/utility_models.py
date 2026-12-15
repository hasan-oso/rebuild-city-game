"""Classic P2 utility sprites (Blender python, bpy): power / water / police / firestation, 3 levels each, S pad.

Registered into parcel_models.BUILDERS by tools/stage_buildings.py, so the jobs `b_power_1..3`, `b_water_1..3`,
`b_police_1..3`, `b_firestation_1..3` use the same camera, canvas (S: 560 x 600, anchor 280/460), sun, pad (1.5, top at LZ)
and shadow catcher as `b_school_*`.  +X = front (screen down-left), +Y = right side (screen down-right).

    power        solar field + small wind turbine(s) (Kenney City Kit Industrial solar panels / windmill) + switch cabinet
    water        water tower / pumping station (Kenney City Kit Industrial water tower; primitive tank, reservoir, pipes)
    police       blue-white station, light bar, plain blue sign band (no emblems), cars
    firestation  red-white station, roller garage doors, hose tower, fire truck (no people)

Kenney CC0: City Kit Industrial (solar-panel-*, windmill-low, windmill, water-tower); everything else from primitives.
"""
import math

import render_sprites as R
from render_sprites import M, box, cyl, sphere, group, import_model
import models_new as MN
from models_new import Batch, Wins, plate, steps_x
import parcel_models as PM
import city_models as CM

LZ = CM.LZ
IND = "city-kit-industrial"
PAD = PM.pad


# --------------------------------------------------------------------------
# shared bits
# --------------------------------------------------------------------------
def bolt(x, y, z, s=1.0, face="+X"):
    """Neutral power sign: yellow board with a dark lightning bolt (three tilted bars)."""
    g = group("bolt", pos=(x, y, z), rot=(0, 0, 0 if face == "+X" else -90))
    b = Batch("bolt_b", parent=g)
    b.box((0.03, 0.30 * s, 0.26 * s), (0, 0, 0), M("#f5c518", 0.5))
    b.box((0.034, 0.02 * s, 0.30 * s), (0, -0.13 * s, -0.02 * s), M("#3b3f48", 0.5))
    b.box((0.034, 0.02 * s, 0.30 * s), (0, 0.13 * s, -0.02 * s), M("#3b3f48", 0.5))
    b.flush()
    # bolt: two slanted bars + a short cross bar
    z0 = 0.13 * s
    for (dy, dz, rot) in ((0.045 * s, 0.085 * s, 26), (-0.045 * s, 0.01 * s, 26)):
        box((0.04, 0.035 * s, 0.13 * s), (0.0, dy, z0 + dz - 0.07 * s), M("#25272c", 0.5), rot=(rot, 0, 0), parent=g)
    box((0.04, 0.10 * s, 0.026 * s), (0.0, 0.0, z0 - 0.0), M("#25272c", 0.5), parent=g)
    return g


def sign_post(x, y, z=LZ, h=0.14):
    b = Batch("spost")
    b.box((0.025, 0.025, h), (x, y, z), M("#59616e", 0.5, 0.4))
    b.flush()


def fence_back(L, col="#9aa3ad"):
    """Low mesh fence along the back (-X, -Y) edges only, so the front stays open."""
    b = Batch("fence_back")
    m = M(col, 0.5, 0.4)
    for k in range(9):
        t = -L / 2 + 0.06 + k * (L - 0.12) / 8
        b.box((0.02, 0.02, 0.15), (-L / 2 + 0.05, t, LZ), m)
        b.box((0.02, 0.02, 0.15), (t, -L / 2 + 0.05, LZ), m)
    b.box((0.012, L - 0.1, 0.012), (-L / 2 + 0.05, 0, LZ + 0.13), m)
    b.box((L - 0.1, 0.012, 0.012), (0, -L / 2 + 0.05, LZ + 0.13), m)
    b.flush()


def panel(pack_model, x, y, rot_z=0.0, s=0.4):
    return import_model(IND, pack_model, pos=(x, y, LZ), rot_z=rot_z, scale=s, front="+X")


def solar_row(x, y0, n, pw=0.34, pd=0.26, tilt=24.0, h=0.12):
    """Row of n tilted solar panels along +Y centred on y0 (front edge = +X lower): white frame, blue cells, two stands."""
    b = Batch("solar", bev=0.0)
    frame, cell, line = M("#e6e9ee", 0.5, 0.3), M("#1f4fb8", 0.12, 0.2, spec=0.9), M("#8fb4ee", 0.3)
    leg = M("#59616e", 0.5, 0.5)
    for k in range(n):
        yc = y0 + (k - (n - 1) / 2) * (pw + 0.035)
        zc = LZ + h
        b.box((pd + 0.02, pw + 0.02, 0.025), (x, yc, zc), frame, center=True, rot=(0, tilt, 0))
        b.box((pd - 0.02, pw - 0.02, 0.045), (x, yc, zc), cell, center=True, rot=(0, tilt, 0))
        # cell grid lines (thin, slightly above the cells)
        b.box((0.014, pw - 0.03, 0.05), (x, yc, zc), line, center=True, rot=(0, tilt, 0))
        b.box((pd - 0.03, 0.014, 0.05), (x, yc, zc), line, center=True, rot=(0, tilt, 0))
        for sy in (-0.1, 0.1):
            b.box((0.02, 0.02, h), (x - 0.0, yc + sy, LZ), leg)
    b.flush()


def cabinet(x, y, z=LZ, w=0.2, d=0.14, h=0.2, col="#d9dde3", accent="#f5c518"):
    b = Batch("cab", bev=0.008)
    b.box((w, d, h), (x, y, z), M(col, 0.5, 0.2))
    b.box((w + 0.02, d + 0.02, 0.025), (x, y, z + h), M("#8a929e", 0.5, 0.3))
    plate(b, "+X", x + d / 2, y, z + 0.03, w * 0.6, h * 0.7, 0.012, M("#59616e", 0.5, 0.4))
    b.box((0.012, w * 0.9, 0.035), (x + d / 2 + 0.006, y, z + h * 0.82), M(accent, 0.5))
    b.flush()


# --------------------------------------------------------------------------
# POWER
# --------------------------------------------------------------------------
def b_power(level, L=1.5):
    PAD(L, "#d8d2bc", "#9a937c", tiles=("#ddd7c2", "#d2ccb6", "#e2dcc8"), n=4)
    if level == 1:
        # 2 x 2 panels, a low turbine at the back, switch cabinet
        solar_row(0.18, 0.0, 2)
        solar_row(-0.2, 0.0, 2)
        import_model(IND, "windmill-low", pos=(-0.5, 0.5, LZ), scale=0.36, front="+X")
        cabinet(-0.55, -0.5)
        bolt(0.66, 0.48, LZ, 0.8)
        sign_post(0.66, 0.48, LZ, 0.08)
        return
    if level == 2:
        # 3 x 2 panels, a tall turbine, two cabinets, back fence
        solar_row(0.22, 0.0, 3)
        solar_row(-0.14, 0.0, 3)
        import_model(IND, "windmill", pos=(-0.55, 0.55, LZ), scale=0.42, front="+X")
        cabinet(-0.6, -0.62, w=0.16)
        cabinet(-0.35, -0.62, w=0.16)
        bolt(0.67, 0.5, LZ, 0.85)
        sign_post(0.67, 0.5, LZ, 0.08)
        return
    # level 3: 3 x 3 panels, two big turbines, substation with transformer + pylon, back fence
    for x in (0.34, 0.02, -0.3):
        solar_row(x, -0.1, 3)
    import_model(IND, "windmill", pos=(-0.55, 0.62, LZ), scale=0.52, front="+X")
    import_model(IND, "windmill", pos=(-0.1, 0.62, LZ), scale=0.42, front="+X", rot_z=20)
    cabinet(0.58, 0.5, w=0.22, d=0.16, h=0.24)
    MN.bx((0.2, 0.2, 0.2), (0.3, 0.62, LZ), M("#6a7280", 0.5, 0.4), bev=0.01)
    b = Batch("sub", bev=0.0)
    for dx in (-0.05, 0.05):
        b.cyl(0.018, 0.1, (0.3 + dx, 0.62, LZ + 0.2), M("#e8e4da", 0.4), seg=8)
    b.flush()
    bolt(0.67, -0.6, LZ, 0.85)
    sign_post(0.67, -0.6, LZ, 0.08)


# --------------------------------------------------------------------------
# WATER
# --------------------------------------------------------------------------
BLUE = "#2f8fe0"
BLUE_L = "#7cc4f5"


def pipe(x0, y0, x1, y1, z=LZ + 0.03, r=0.025, col="#6a7a8c"):
    b = Batch("pipe")
    if abs(x1 - x0) > abs(y1 - y0):
        b.cyl(r, abs(x1 - x0), (min(x0, x1), y0, z), M(col, 0.4, 0.5), seg=8, axis="x")
    else:
        b.cyl(r, abs(y1 - y0), (x0, min(y0, y1), z), M(col, 0.4, 0.5), seg=8, axis="y")
    b.flush()


def pump_house(x, y, w=0.4, d=0.3, h=0.26, roof=BLUE):
    b = Batch("pump", bev=0.01)
    b.box((w, d, h), (x, y, LZ), M("#eef0f2", 0.6))
    b.box((w + 0.07, d + 0.07, 0.04), (x, y, LZ + h), M(roof, 0.45, spec=0.5))
    plate(b, "+X", x + w / 2, y, LZ, 0.14, 0.18, 0.02, M("#59616e", 0.55))
    b.box((0.012, d * 0.9, 0.035), (x + w / 2 + 0.006, y, LZ + h * 0.8), M(BLUE, 0.5))
    b.flush()
    W = Wins(glass="#9bd7f7", frame="#ffffff", name="pw")
    W.one("+Y", y + d / 2, x - 0.07, LZ + 0.1, 0.12, 0.1, cross=False, sill=False)
    W.done()


def drop(x, y, z, s=1.0):
    """Blue water drop (sphere + cone) on a small post."""
    sphere(0.055 * s, (x, y, z + 0.055 * s), M(BLUE, 0.2, spec=0.8), sub=2)
    R.cone(0.048 * s, 0.1 * s, (x, y, z + 0.075 * s), M(BLUE, 0.2, spec=0.8), seg=12)


def reservoir(x, y, r, h=0.07):
    b = Batch("res", bev=0.0)
    b.cyl(r, h, (x, y, LZ), M("#bfc6ce", 0.7), seg=24)
    b.cyl(r - 0.045, 0.012, (x, y, LZ + h - 0.006), M(BLUE, 0.1, spec=0.9, emit=0.15), seg=24)
    b.flush()


def b_water(level, L=1.5):
    PAD(L, "#c4d4e2", "#8896a6", tiles=("#c8d8e6", "#bdceDD", "#cfdeea"), n=4)
    if level == 1:
        import_model(IND, "water-tower", pos=(-0.3, -0.35, LZ), scale=0.36, front="+X")
        pump_house(0.3, 0.3)
        pipe(-0.3, -0.2, -0.3, 0.3)
        pipe(-0.3, 0.3, 0.1, 0.3)
        drop(0.62, -0.5, LZ, 1.0)
        MN.storage_tank(0.5, -0.42, LZ, 0.1, 0.18, col="#d6e6f5", band=BLUE)
        return
    if level == 2:
        import_model(IND, "water-tower", pos=(-0.35, -0.38, LZ), scale=0.48, front="+X")
        MN.storage_tank(0.35, -0.5, LZ, 0.14, 0.3, col="#d6e6f5", band=BLUE)
        pump_house(0.25, 0.35, w=0.5, d=0.34, h=0.3)
        pipe(-0.35, -0.2, -0.35, 0.35)
        pipe(-0.35, 0.35, 0.0, 0.35)
        pipe(0.35, -0.36, 0.35, 0.18)
        reservoir(-0.4, 0.45, 0.2)
        drop(0.68, 0.0, LZ, 1.1)
        return
    # level 3: two towers + big ground reservoir + two tanks + larger pump station
    import_model(IND, "water-tower", pos=(-0.42, -0.42, LZ), scale=0.54, front="+X")
    import_model(IND, "water-tower", pos=(0.05, -0.5, LZ), scale=0.42, front="+X")
    MN.storage_tank(0.5, -0.5, LZ, 0.14, 0.34, col="#d6e6f5", band=BLUE)
    MN.storage_tank(0.5, -0.12, LZ, 0.14, 0.34, col="#d6e6f5", band=BLUE)
    reservoir(-0.34, 0.38, 0.3, 0.09)
    pump_house(0.3, 0.5, w=0.5, d=0.34, h=0.3)
    pipe(-0.42, -0.2, -0.42, 0.1)
    pipe(0.5, -0.36, 0.5, 0.0)
    pipe(0.05, -0.36, 0.05, 0.3)
    drop(0.68, 0.14, LZ, 1.2)


# --------------------------------------------------------------------------
# POLICE
# --------------------------------------------------------------------------
P_WALL = "#f2f5f8"
P_BLUE = "#2563c9"
P_BLUE_D = "#1a4a9a"


def light_bar(x, y, z, w=0.16):
    """Roof light bar: blue and red caps on a dark base."""
    b = Batch("lbar")
    b.box((0.05, w, 0.025), (x, y, z), M("#25272c", 0.6))
    b.box((0.045, w * 0.46, 0.04), (x, y - w * 0.25, z + 0.025), M("#3a7bff", 0.3, emit=2.2))
    b.box((0.045, w * 0.46, 0.04), (x, y + w * 0.25, z + 0.025), M("#ff3b30", 0.3, emit=2.2))
    b.flush()


def station_block(x0, x1, y0, y1, floors, fh=0.3, windows=True, band=True):
    wall, blue = M(P_WALL, 0.6), M(P_BLUE, 0.45, spec=0.5)
    W = Wins(glass="#9bd7f7", frame="#ffffff", sill="#cfd6de", name="po")
    S = Batch("po_body", bev=0.012)
    h = floors * fh
    S.box((x1 - x0 + 0.06, y1 - y0 + 0.06, 0.05), ((x0 + x1) / 2, (y0 + y1) / 2, LZ), M("#cfd6de", 0.7))
    S.box((x1 - x0, y1 - y0, h), ((x0 + x1) / 2, (y0 + y1) / 2, LZ + 0.05), wall)
    # blue band under the roof and a blue base stripe
    if band:
        S.box((x1 - x0 + 0.02, y1 - y0 + 0.02, 0.07), ((x0 + x1) / 2, (y0 + y1) / 2, LZ + 0.05 + h - 0.1), blue)
    S.box((x1 - x0 + 0.02, y1 - y0 + 0.02, 0.05), ((x0 + x1) / 2, (y0 + y1) / 2, LZ + 0.05), blue)
    zt = LZ + 0.05 + h
    S.box((x1 - x0 + 0.08, y1 - y0 + 0.08, 0.03), ((x0 + x1) / 2, (y0 + y1) / 2, zt), M(P_BLUE_D, 0.5))
    MN.roof_deck(S, S, (x0 + x1) / 2, (y0 + y1) / 2, x1 - x0 + 0.08, y1 - y0 + 0.08, zt + 0.03, rim_h=0.05, rim_w=0.04,
                 rim_mat=M("#f2f5f8", 0.6), deck_mat=M("#9aa4b0", 0.8))
    if windows:
        for f in range(floors):
            z = LZ + 0.05 + 0.1 + f * fh
            n = max(2, int((x1 - x0) / 0.26))
            for k in range(n):
                W.one("+Y", y1, x0 + (k + 0.5) * (x1 - x0) / n, z, 0.12, 0.13, cross=False)
            m = max(1, int((y1 - y0) / 0.3))
            for k in range(m):
                if f > 0 or abs(y0 + (k + 0.5) * (y1 - y0) / m) > 0.14:
                    W.one("+X", x1, y0 + (k + 0.5) * (y1 - y0) / m, z, 0.12, 0.13, cross=False)
    S.flush()
    W.done()
    return zt + 0.06


def police_door(x1, yc, w=0.3):
    S = Batch("po_door", bev=0.01)
    plate(S, "+X", x1, yc, LZ + 0.05, w, 0.26, 0.025, M("#9bd7f7", 0.15, emit=0.25))
    plate(S, "+X", x1, yc, LZ + 0.05, 0.012, 0.26, 0.035, M("#ffffff", 0.6))
    S.box((0.2, w + 0.14, 0.035), (x1 + 0.1, yc, LZ + 0.05 + 0.28), M(P_BLUE, 0.45))
    for yy in (yc - w / 2 - 0.05, yc + w / 2 + 0.05):
        S.box((0.025, 0.025, 0.28), (x1 + 0.18, yy, LZ + 0.05), M("#ffffff", 0.6))
    steps_x(S, x1, yc, w + 0.1, 2, 0.025, 0.06, LZ, M("#d8d6cf", 0.85))
    S.flush()


def sign_band(x, y, w, z, face="+X"):
    """Plain blue sign board with a white stripe (neutral, no emblem)."""
    b = Batch("posign")
    b.box((0.03, w, 0.1), (x, y, z), M(P_BLUE_D, 0.5))
    b.box((0.034, w * 0.8, 0.03), (x, y, z + 0.035), M("#ffffff", 0.5))
    b.flush()


def b_police(level, L=1.5):
    PAD(L, "#9fa8b4", "#6e7783", tiles=("#a5aebb", "#9aa3af", "#adb6c2"), n=4)
    if level == 1:
        zt = station_block(-0.5, 0.2, -0.3, 0.3, 1, fh=0.36)
        police_door(0.2, 0.0)
        light_bar(-0.1, 0.0, zt)
        MN.car(0.5, -0.3, LZ, "#f2f5f8", 90, 1.0)
        light_bar(0.5, -0.3, LZ + 0.15, 0.12)
        MN.lamp_post(0.55, 0.5, LZ, 0.4)
        R.bush((-0.6, 0.55, LZ), 0.08, seed=4)
        return
    if level == 2:
        zt = station_block(-0.6, 0.15, -0.5, 0.45, 2, fh=0.3)
        police_door(0.15, -0.02)
        light_bar(-0.2, -0.02, zt)
        # antenna
        b = Batch("ant")
        b.cyl(0.01, 0.35, (-0.45, -0.3, zt), M("#59616e", 0.5, 0.5), seg=6)
        b.flush()
        for (y, col) in ((-0.15, "#f2f5f8"), (0.15, "#f2f5f8")):
            MN.car(0.55, y, LZ, col, 90, 1.0)
            light_bar(0.55, y, LZ + 0.15, 0.12)
        MN.lamp_post(0.62, 0.55, LZ, 0.42)
        R.bush((-0.65, 0.58, LZ), 0.08, seed=3)
        return
    # level 3: headquarters - tall main block, side wing, radio mast, three cars
    zt = station_block(-0.66, 0.08, -0.6, 0.12, 3, fh=0.3)
    police_door(0.08, -0.24)
    light_bar(-0.28, -0.24, zt)
    zw = station_block(-0.55, -0.05, 0.12, 0.62, 2, fh=0.3)
    light_bar(-0.3, 0.37, zw)
    b = Batch("mast")
    b.cyl(0.014, 0.4, (-0.5, -0.45, zt), M("#59616e", 0.5, 0.5), seg=6)
    b.box((0.01, 0.1, 0.012), (-0.5, -0.45, zt + 0.22), M("#59616e", 0.5, 0.5))
    b.box((0.01, 0.07, 0.012), (-0.5, -0.45, zt + 0.34), M("#59616e", 0.5, 0.5))
    b.flush()
    for k, y in enumerate((-0.45, -0.18, 0.1)):
        MN.car(0.55, y, LZ, "#f2f5f8", 90, 1.0)
        light_bar(0.55, y, LZ + 0.15, 0.12)
    MN.lamp_post(0.65, 0.5, LZ, 0.42)
    R.bush((0.2, 0.62, LZ), 0.08, seed=6)


# --------------------------------------------------------------------------
# FIRESTATION
# --------------------------------------------------------------------------
F_RED = "#d9372b"
F_RED_D = "#a82219"
F_WALL = "#f4efe6"


def garage_doors(x1, centres, w=0.3, h=0.3):
    S = Batch("fs_doors", bev=0.008)
    for yc in centres:
        plate(S, "+X", x1, yc, LZ + 0.05, w + 0.07, h + 0.05, 0.02, M(F_WALL, 0.6))
        plate(S, "+X", x1, yc, LZ + 0.05, w, h, 0.03, M("#b9c0c9", 0.45, 0.4))
        for k in range(1, 6):
            plate(S, "+X", x1, yc, LZ + 0.05 + k * h / 6, w, 0.008, 0.038, M("#7d8590", 0.5, 0.4))
    S.flush()


def fs_block(x0, x1, y0, y1, h, n_bays, bay_y=None, window_row=True):
    red, wall = M(F_RED, 0.5, spec=0.5), M(F_WALL, 0.6)
    W = Wins(glass="#9bd7f7", frame="#ffffff", name="fw")
    S = Batch("fs_body", bev=0.012)
    S.box((x1 - x0 + 0.06, y1 - y0 + 0.06, 0.05), ((x0 + x1) / 2, (y0 + y1) / 2, LZ), M("#cfd0d4", 0.7))
    S.box((x1 - x0, y1 - y0, h), ((x0 + x1) / 2, (y0 + y1) / 2, LZ + 0.05), red)
    # white band + red roof edge
    S.box((x1 - x0 + 0.02, y1 - y0 + 0.02, 0.05), ((x0 + x1) / 2, (y0 + y1) / 2, LZ + 0.05 + h - 0.12), wall)
    zt = LZ + 0.05 + h
    S.box((x1 - x0 + 0.08, y1 - y0 + 0.08, 0.03), ((x0 + x1) / 2, (y0 + y1) / 2, zt), M(F_RED_D, 0.5))
    MN.roof_deck(S, S, (x0 + x1) / 2, (y0 + y1) / 2, x1 - x0 + 0.08, y1 - y0 + 0.08, zt + 0.03, rim_h=0.05, rim_w=0.04,
                 rim_mat=M("#f4efe6", 0.6), deck_mat=M("#7d8590", 0.8))
    S.flush()
    if window_row:
        n = max(2, int((x1 - x0) / 0.3))
        for k in range(n):
            W.one("+Y", y1, x0 + (k + 0.5) * (x1 - x0) / n, LZ + 0.05 + h * 0.6, 0.12, 0.1, cross=False)
    W.done()
    return zt + 0.06


def hose_tower(x, y, w, h, z0=LZ):
    red, wall = M(F_RED, 0.5, spec=0.5), M(F_WALL, 0.6)
    S = Batch("fs_tower", bev=0.012)
    S.box((w, w, h), (x, y, z0 + 0.05), red)
    S.box((w + 0.02, w + 0.02, 0.05), (x, y, z0 + 0.05 + h * 0.58), wall)
    S.box((w + 0.06, w + 0.06, 0.04), (x, y, z0 + 0.05 + h), M(F_RED_D, 0.5))
    S.flush()
    W = Wins(glass="#9bd7f7", frame="#ffffff", name="ft")
    W.one("+X", x + w / 2, y, z0 + 0.05 + h * 0.7, w * 0.4, h * 0.14, cross=False, sill=False)
    W.one("+Y", y + w / 2, x, z0 + 0.05 + h * 0.7, w * 0.4, h * 0.14, cross=False, sill=False)
    W.done()
    R.pyramid(w + 0.06, w + 0.06, 0.12, (x, y, z0 + 0.09 + h), M("#4a4f58", 0.6))
    return z0 + 0.09 + h + 0.12


def b_firestation(level, L=1.5):
    PAD(L, "#b7b8bd", "#7c7d83", tiles=("#bcbdc2", "#b0b1b6", "#c3c4c8"), n=4)
    siren = M("#ff3b30", 0.3, emit=2.2)
    if level == 1:
        zt = fs_block(-0.45, 0.2, -0.3, 0.3, 0.34, 1)
        garage_doors(0.2, [-0.02], 0.32, 0.26)
        hose_tower(-0.36, 0.42, 0.2, 0.5)
        b = Batch("beacon")
        b.cyl(0.03, 0.05, (-0.1, 0.0, zt), siren, seg=10)
        b.flush()
        MN.lamp_post(0.55, 0.5, LZ, 0.4)
        return
    if level == 2:
        zt = fs_block(-0.6, 0.15, -0.5, 0.45, 0.42, 2)
        garage_doors(0.15, [-0.28, 0.14], 0.3, 0.3)
        hose_tower(-0.5, -0.38, 0.22, 0.72)
        b = Batch("beacon")
        b.cyl(0.03, 0.05, (-0.2, 0.0, zt), siren, seg=10)
        b.flush()
        MN.truck(0.55, -0.1, LZ, 90.0, col=F_RED, cab=F_RED_D, s=1.0)
        MN.lamp_post(0.65, 0.55, LZ, 0.42)
        return
    # level 3: three bays, tall hose tower, truck + ladder truck outside
    zt = fs_block(-0.66, 0.1, -0.64, 0.5, 0.46, 3)
    garage_doors(0.1, [-0.42, -0.04, 0.34], 0.28, 0.32)
    hose_tower(-0.56, 0.4, 0.26, 0.9)
    b = Batch("beacon")
    b.cyl(0.03, 0.05, (-0.25, -0.1, zt), siren, seg=10)
    b.flush()
    MN.truck(0.55, -0.4, LZ, 90.0, col=F_RED, cab=F_RED_D, s=1.0)
    MN.truck(0.55, 0.05, LZ, 90.0, col="#f4efe6", cab=F_RED, s=0.9)
    MN.lamp_post(0.66, 0.6, LZ, 0.42)





# --------------------------------------------------------------------------
# SHELTER (Emergency Civil Defense / Relief Shelter)
# --------------------------------------------------------------------------
SH_WALL = "#dfded7"
SH_WALL_D = "#a8a79f"
SH_ROOF = "#3a404a"
SH_ROOF_DECK = "#505662"
SH_GREEN = "#2ca25f"
SH_ORANGE = "#e67e22"
SH_STEEL = "#5a626d"
SH_STEEL_D = "#363a42"
SH_WHITE = "#ffffff"


def shelter_block(x0, x1, y0, y1, h, z0=LZ, band=True, orange_trim=True, buttresses=True):
    xc = (x0 + x1) / 2
    yc = (y0 + y1) / 2
    wx = x1 - x0
    wy = y1 - y0
    S = Batch("sh_body", bev=0.012)
    S.box((wx + 0.06, wy + 0.06, 0.05), (xc, yc, z0), M(SH_WALL_D, 0.7))
    S.box((wx, wy, h), (xc, yc, z0 + 0.05), M(SH_WALL, 0.65))
    if band:
        S.box((wx + 0.02, wy + 0.02, 0.055), (xc, yc, z0 + 0.05 + h - 0.09), M(SH_GREEN, 0.45, spec=0.4))
    if orange_trim:
        S.box((wx + 0.022, wy + 0.022, 0.02), (xc, yc, z0 + 0.05 + h - 0.125), M(SH_ORANGE, 0.45))
    zt = z0 + 0.05 + h
    S.box((wx + 0.08, wy + 0.08, 0.035), (xc, yc, zt), M(SH_ROOF, 0.6))
    MN.roof_deck(S, S, xc, yc, wx + 0.08, wy + 0.08, zt + 0.035, rim_h=0.045, rim_w=0.04,
                 rim_mat=M(SH_WALL, 0.6), deck_mat=M(SH_ROOF_DECK, 0.8))
    if buttresses:
        n_butt = max(2, int(wx / 0.28))
        for k in range(n_butt):
            xb = x0 + (k + 0.5) * wx / n_butt
            S.box((0.08, 0.045, h * 0.85), (xb, y1 + 0.022, z0 + 0.05), M(SH_WALL_D, 0.7))
    S.flush()
    return zt + 0.045


def shelter_door(x1, yc, w=0.28, h=0.32, z0=LZ, double=False):
    S = Batch("sh_door", bev=0.008)
    fw = w * 1.8 if double else w
    plate(S, "+X", x1, yc, z0 + 0.05, fw + 0.08, h + 0.06, 0.035, M(SH_STEEL_D, 0.5, 0.4))
    plate(S, "+X", x1 + 0.025, yc, z0 + 0.05, fw, h, 0.025, M(SH_STEEL, 0.45, 0.5))
    for k in (0.28, 0.55, 0.82):
        plate(S, "+X", x1 + 0.04, yc, z0 + 0.05 + k * h, fw * 0.92, 0.02, 0.018, M(SH_STEEL_D, 0.5, 0.4))
    if double:
        plate(S, "+X", x1 + 0.042, yc, z0 + 0.05, 0.015, h, 0.02, M(SH_STEEL_D, 0.5))
        plate(S, "+X", x1 + 0.045, yc - fw * 0.22, z0 + 0.05 + 0.45 * h, 0.03, 0.12, 0.015, M(SH_ORANGE, 0.4, emit=0.2))
        plate(S, "+X", x1 + 0.045, yc + fw * 0.22, z0 + 0.05 + 0.45 * h, 0.03, 0.12, 0.015, M(SH_ORANGE, 0.4, emit=0.2))
    else:
        plate(S, "+X", x1 + 0.045, yc + 0.02, z0 + 0.05 + 0.45 * h, 0.03, 0.12, 0.015, M(SH_ORANGE, 0.4, emit=0.2))
        S.cyl(0.025, 0.02, (x1 + 0.048, yc - 0.06, z0 + 0.05 + 0.48 * h), M(SH_STEEL_D, 0.4, 0.6), seg=8, axis="x")
    steps_x(S, x1 + 0.035, yc, fw + 0.12, 2, 0.025, 0.06, z0, M(SH_WALL_D, 0.85))
    S.flush()


def emergency_symbol(x, y, zc, s=0.16, face="+X", col=SH_GREEN):
    b = Batch("sh_sym", bev=0.005)
    plate(b, face, x, y, zc - s * 0.6, s * 1.2, s * 1.2, 0.018, M(SH_WHITE, 0.5))
    t = s * 0.32
    if face == "+X":
        plate(b, "+X", x + 0.018, y, zc - s * 0.5, t, s, 0.014, M(col, 0.45))
        plate(b, "+X", x + 0.018, y, zc - t * 0.5, s, t, 0.016, M(col, 0.45))
    else:
        plate(b, "+Y", y, x, zc - s * 0.5, t, s, 0.014, M(col, 0.45))
        plate(b, "+Y", y, x, zc - t * 0.5, s, t, 0.016, M(col, 0.45))
    b.flush()


def air_scrubber(x, y, z, w=0.18, d=0.14, h=0.12):
    b = Batch("sh_scrub", bev=0.008)
    b.box((w, d, h), (x, y, z), M(SH_STEEL, 0.5, 0.3))
    b.box((w * 0.7, 0.012, h * 0.5), (x, y + d / 2 + 0.004, z + h * 0.25), M(SH_STEEL_D, 0.5))
    b.cyl(0.028, 0.06, (x, y, z + h), M(SH_STEEL_D, 0.5, 0.4), seg=10)
    b.cyl(0.05, 0.02, (x, y, z + h + 0.05), M(SH_ROOF, 0.5), seg=10)
    b.flush()


def emergency_antenna(x, y, z, h=0.42, dish=False, beacon=True):
    b = Batch("sh_ant")
    b.box((0.08, 0.08, 0.025), (x, y, z), M(SH_STEEL_D, 0.5))
    b.cyl(0.012, h, (x, y, z + 0.015), M("#68707c", 0.4, 0.5), seg=6)
    for dz, dw in ((0.52 * h, 0.16), (0.76 * h, 0.10)):
        b.box((0.008, dw, 0.008), (x, y, z + dz), M("#68707c", 0.4, 0.5))
    if beacon:
        b.cyl(0.02, 0.035, (x, y, z + h + 0.01), M("#ff3b30", 0.3, emit=2.5), seg=8)
    b.flush()
    if dish:
        cyl(0.08, 0.014, (x + 0.03, y, z + h * 0.65), M("#c8ced6", 0.4, 0.6), seg=12, rot=(0, 35, 0))


def bunker_slits(y_wall, x_coords, z, w=0.14, h=0.06):
    b = Batch("sh_slits", bev=0.004)
    for xc in x_coords:
        plate(b, "+Y", y_wall, xc, z, w + 0.04, h + 0.03, 0.025, M(SH_STEEL_D, 0.6))
        plate(b, "+Y", y_wall + 0.01, xc, z + 0.015, w, h, 0.015, M("#355268", 0.2, spec=0.8))
        plate(b, "+Y", y_wall + 0.02, xc, z + 0.015 + h / 2 - 0.005, w, 0.01, 0.012, M(SH_STEEL_D, 0.6))
    b.flush()


def aid_crates(x, y, z=LZ):
    b = Batch("aid_crates", bev=0.006)
    b.box((0.14, 0.14, 0.12), (x, y, z), M("#f0eee8", 0.6))
    b.box((0.15, 0.15, 0.02), (x, y, z + 0.11), M(SH_ORANGE, 0.5))
    plate(b, "+X", x + 0.07, y, z + 0.02, 0.026, 0.08, 0.01, M(SH_GREEN, 0.5))
    plate(b, "+X", x + 0.07, y, z + 0.047, 0.08, 0.026, 0.012, M(SH_GREEN, 0.5))
    b.flush()


def fuel_drums(x, y, z=LZ):
    b = Batch("sh_drums")
    for dx, dy, col in ((-0.05, 0.0, SH_GREEN), (0.05, 0.0, SH_ORANGE), (0.0, 0.06, "#3a4a58")):
        b.cyl(0.045, 0.13, (x + dx, y + dy, z), M(col, 0.5, 0.4), seg=10)
        b.cyl(0.047, 0.01, (x + dx, y + dy, z + 0.035), M(SH_STEEL_D, 0.5), seg=10)
        b.cyl(0.047, 0.01, (x + dx, y + dy, z + 0.095), M(SH_STEEL_D, 0.5), seg=10)
    b.flush()


def b_shelter(level, L=1.5):
    PAD(L, "#b4b8be", "#7c8088", tiles=("#bcbfc6", "#acb0b7", "#c2c6cd"), n=4)
    if level == 1:
        zt = shelter_block(-0.48, 0.16, -0.32, 0.32, 0.38)
        shelter_door(0.16, -0.06, w=0.26, h=0.26)
        emergency_symbol(0.16 + 0.025, 0.14, LZ + 0.05 + 0.20, s=0.14)
        bunker_slits(0.32, [-0.16], LZ + 0.05 + 0.16)
        air_scrubber(-0.25, 0.14, zt)
        emergency_antenna(-0.35, -0.16, zt, h=0.36)
        MN.pallet_stack(0.48, -0.35, LZ, n=2)
        aid_crates(0.48, -0.10, LZ)
        cabinet(-0.48, 0.48, LZ, w=0.18, d=0.12, h=0.18, col="#5a626d", accent=SH_ORANGE)
        MN.lamp_post(0.55, 0.5, LZ, 0.4)
        R.bush((-0.58, -0.55, LZ), 0.08, seed=5)
        return
    if level == 2:
        zt = shelter_block(-0.60, 0.12, -0.48, 0.44, 0.52)
        za = shelter_block(0.12, 0.28, -0.22, 0.16, 0.32, buttresses=False, orange_trim=False)
        shelter_door(0.28, -0.03, w=0.28, h=0.28, double=True)
        emergency_symbol(0.12 + 0.025, -0.03, LZ + 0.05 + 0.43, s=0.15)
        bunker_slits(0.44, [-0.36, -0.12], LZ + 0.05 + 0.28)
        air_scrubber(-0.20, 0.22, zt)
        air_scrubber(-0.42, 0.22, zt)
        emergency_antenna(-0.42, -0.28, zt, h=0.48)
        b = Batch("sh_beacon")
        b.cyl(0.028, 0.06, (0.20, -0.03, za), M(SH_ORANGE, 0.3, emit=2.2), seg=10)
        b.flush()
        MN.storage_tank(0.52, -0.42, LZ, 0.12, 0.28, col="#c2c7cc", band=SH_GREEN)
        MN.pallet_stack(0.52, 0.22, LZ, n=3)
        aid_crates(0.32, 0.48, LZ)
        fuel_drums(-0.48, -0.58, LZ)
        MN.lamp_post(0.62, 0.55, LZ, 0.42)
        R.bush((-0.62, 0.58, LZ), 0.08, seed=3)
        return
    # level 3: Hardened central disaster command complex & logistics apron
    zt = shelter_block(-0.66, 0.06, -0.62, 0.14, 0.68)
    zw = shelter_block(-0.52, -0.02, 0.14, 0.60, 0.40)
    za = shelter_block(0.06, 0.22, -0.32, -0.02, 0.34, buttresses=False, orange_trim=False)
    shelter_door(0.22, -0.17, w=0.28, h=0.30, double=True)
    emergency_symbol(0.06 + 0.025, -0.17, LZ + 0.05 + 0.54, s=0.16)
    bunker_slits(0.60, [-0.38, -0.16], LZ + 0.05 + 0.20)
    b = Batch("sh_heli")
    b.cyl(0.16, 0.006, (-0.27, 0.37, zw), M(SH_WHITE, 0.6), seg=20)
    b.cyl(0.135, 0.008, (-0.27, 0.37, zw), M(SH_ROOF_DECK, 0.8), seg=20)
    b.box((0.20, 0.05, 0.01), (-0.27, 0.37, zw + 0.004), M(SH_GREEN, 0.5))
    b.box((0.05, 0.20, 0.012), (-0.27, 0.37, zw + 0.004), M(SH_GREEN, 0.5))
    b.flush()
    air_scrubber(-0.16, -0.14, zt, w=0.22, d=0.16, h=0.14)
    emergency_antenna(-0.48, -0.42, zt, h=0.55, dish=True, beacon=True)
    b = Batch("sh_beacon3")
    b.cyl(0.03, 0.06, (-0.18, 0.02, zt), M("#ff3b30", 0.3, emit=2.2), seg=10)
    b.flush()
    MN.truck(0.55, -0.32, LZ, 90.0, col=SH_WALL, cab=SH_GREEN, s=0.95)
    MN.storage_tank(0.44, 0.46, LZ, 0.14, 0.32, col="#c2c7cc", band=SH_GREEN)
    MN.pallet_stack(0.18, 0.50, LZ, n=3)
    aid_crates(0.20, 0.30, LZ)
    fuel_drums(-0.58, -0.58, LZ)
    MN.lamp_post(0.66, 0.60, LZ, 0.42)



BUILDERS = {"power": b_power, "water": b_water, "police": b_police, "firestation": b_firestation, "shelter": b_shelter}
