"""Rework R1 trade sprites (Blender python, bpy): shop / workshop, 3 levels each, S pad.

Registered into parcel_models.BUILDERS by tools/stage_buildings.py, so the jobs `b_shop_1..3`, `b_workshop_1..3`
use the same camera, canvas, sun, pad (1.5, top at LZ) and shadow catcher as `b_school_*`.
+X = front (screen down-left), +Y = right side (screen down-right).

    shop      striped-awning corner shop -> two-storey store with sign -> small mall (glass front, sign tower, car)
    workshop  shed with chimney -> hall with saw-tooth roof and stack -> factory (two stacks, silos, truck)

Only primitives plus Kenney CC0 City Kit Industrial (chimney / tank pieces are boxes and cylinders here, no model import).
"""
import render_sprites as R
from render_sprites import M, box, cyl, group
import models_new as MN
from models_new import Batch, Wins, plate, steps_x
import parcel_models as PM
import city_models as CM

LZ = CM.LZ
PAD = PM.pad


def block(x0, x1, y0, y1, floors, fh, wall, trim, glass="#9fd4ff", windows=True, name="tb"):
    mw, mt = M(wall, 0.6), M(trim, 0.55)
    S = Batch(name + "_body", bev=0.012)
    h = floors * fh
    cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
    S.box((x1 - x0 + 0.06, y1 - y0 + 0.06, 0.05), (cx, cy, LZ), mt)
    S.box((x1 - x0, y1 - y0, h), (cx, cy, LZ + 0.05), mw)
    for f in range(1, floors):
        S.box((x1 - x0 + 0.02, y1 - y0 + 0.02, 0.025), (cx, cy, LZ + 0.05 + f * fh - 0.012), mt)
    S.box((x1 - x0 + 0.05, y1 - y0 + 0.05, 0.035), (cx, cy, LZ + 0.05 + h), mt)
    S.flush()
    if windows:
        W = Wins(glass=glass, frame="#ffffff", sill="#dcdcd8", name=name + "_w")
        for f in range(floors):
            z = LZ + 0.05 + f * fh + fh * 0.34
            n = max(2, int((x1 - x0) / 0.26))
            for k in range(n):
                W.one("+Y", y1, x0 + (k + 0.5) * (x1 - x0) / n, z, 0.11, fh * 0.4, cross=False)
            if f > 0:
                m = max(1, int((y1 - y0) / 0.3))
                for k in range(m):
                    W.one("+X", x1, y0 + (k + 0.5) * (y1 - y0) / m, z, 0.11, fh * 0.4, cross=False)
        W.done()
    return LZ + 0.05 + h + 0.035


def awning(x1, y0, y1, z, depth=0.14, stripes=6):
    S = Batch("awn", bev=0.004)
    w = (y1 - y0) / stripes
    for k in range(stripes):
        col = "#d9402f" if k % 2 == 0 else "#fbfbf4"
        S.box((depth, w, 0.03), (x1 + depth / 2, y0 + (k + 0.5) * w, z), M(col, 0.55))
    S.flush()


def shop_door(x1, yc, w=0.26, h=0.26):
    S = Batch("sdoor", bev=0.01)
    plate(S, "+X", x1, yc, LZ + 0.05, w, h, 0.03, M("#a8dcff", 0.15, emit=0.2))
    plate(S, "+X", x1, yc, LZ + 0.05, 0.012, h, 0.04, M("#dcdcd8", 0.7))
    steps_x(S, x1, yc, w + 0.08, 1, 0.025, 0.06, LZ, M("#d8d6cf", 0.85))
    S.flush()


def sign_board(x, y, z, w, col="#f5b81c", face="+X"):
    S = Batch("sbd", bev=0.008)
    plate(S, face, x, y, z, w, 0.09, 0.03, M(col, 0.5, emit=0.12))
    S.flush()


def b_shop(level, L=1.5):
    PAD(L, "#e9e4d6", "#a8a38f", tiles=("#e9e4d6", "#dfd9c8", "#efeadc"), n=4)
    if level == 1:
        zt = block(-0.5, 0.2, -0.4, 0.4, 1, 0.42, "#f2d9a6", "#d9c08a")
        shop_door(0.2, -0.05, 0.22, 0.26)
        awning(0.2, -0.38, 0.38, LZ + 0.36)
        sign_board(0.2, 0.0, LZ + 0.42, 0.34, "#3aa84a")
        MN.potted_tree(0.55, 0.55, LZ, 0.4, 0.12)
        CM.bench(0.55, -0.5, 0.0, 0.85)
        return
    if level == 2:
        zt = block(-0.6, 0.18, -0.55, 0.45, 2, 0.3, "#f4c7a1", "#d89c6c")
        shop_door(0.18, -0.05, 0.28, 0.26)
        awning(0.18, -0.5, 0.4, LZ + 0.33, stripes=8)
        sign_board(0.18, 0.0, LZ + 0.5, 0.5, "#f5b81c")
        sign_board(-0.2, 0.45, zt - 0.1, 0.4, "#2f8fe0", face="+Y")
        MN.potted_tree(0.58, 0.6, LZ, 0.4, 0.12)
        CM.bench(0.58, -0.55, 0.0, 0.85)
        return
    # level 3: small mall - 3 floors, glass front hall, sign tower, car
    zt = block(-0.66, 0.12, -0.62, 0.42, 3, 0.28, "#f0e6d2", "#c9b891")
    hall = Batch("mall", bev=0.01)
    hall.box((0.3, 0.66, 0.3), (0.27, -0.1, LZ), M("#bfe6ff", 0.1, emit=0.15, spec=0.9))
    hall.box((0.34, 0.7, 0.04), (0.27, -0.1, LZ + 0.3), M("#d9402f", 0.5))
    hall.flush()
    sign_board(0.12, 0.2, LZ + 0.6, 0.6, "#f5b81c")
    tower = Batch("stow", bev=0.01)
    tower.box((0.1, 0.1, 0.7), (-0.6, 0.55, LZ), M("#2f8fe0", 0.5))
    tower.box((0.14, 0.34, 0.12), (-0.6, 0.55, LZ + 0.7), M("#f5b81c", 0.45, emit=0.2))
    tower.flush()
    MN.potted_tree(0.62, -0.62, LZ, 0.4, 0.13)
    CM.bench(0.62, 0.0, 0.0, 0.85)


def stack(x, y, h, r=0.06, col="#b4573a"):
    S = Batch("stk", bev=0.0)
    S.cyl(r, h, (x, y, LZ + 0.05), M(col, 0.7), seg=14)
    S.cyl(r + 0.012, 0.03, (x, y, LZ + 0.05 + h), M("#3a3f47", 0.6), seg=14)
    S.flush()


def silo(x, y, h=0.5, r=0.1):
    S = Batch("silo", bev=0.0)
    S.cyl(r, h, (x, y, LZ + 0.05), M("#cfd5db", 0.45, 0.3), seg=16)
    S.cyl(r * 0.8, 0.07, (x, y, LZ + 0.05 + h), M("#9aa3ad", 0.5), seg=16)
    S.flush()


def crates(x, y, n=3):
    S = Batch("crt", bev=0.006)
    for k in range(n):
        S.box((0.12, 0.12, 0.1), (x, y + k * 0.14, LZ), M("#c98c4a", 0.7))
    S.flush()


def b_workshop(level, L=1.5):
    PAD(L, "#c9c5b8", "#8f8b7c", tiles=("#cdc9bc", "#c2beb0", "#d3cfc2"), n=4)
    if level == 1:
        zt = block(-0.55, 0.2, -0.4, 0.4, 1, 0.4, "#b9c3cf", "#8895a4", glass="#d7e3ee", windows=False)
        plate_door = Batch("rd", bev=0.01)
        plate(plate_door, "+X", 0.2, 0.0, LZ + 0.05, 0.34, 0.3, 0.03, M("#6c7783", 0.5))
        plate_door.flush()
        stack(-0.4, -0.3, 0.45)
        crates(0.5, 0.35)
        sign_board(0.2, 0.0, LZ + 0.4, 0.3, "#d9402f")
        return
    if level == 2:
        zt = block(-0.64, 0.2, -0.56, 0.46, 1, 0.5, "#a9b6c4", "#7a8796", glass="#d7e3ee", windows=False)
        saw = Batch("saw", bev=0.0)
        for k in range(4):
            saw.box((0.18, 0.96, 0.1), (-0.5 + k * 0.2, -0.05, zt + 0.03 + 0.05 * (k % 2)), M("#6c7783", 0.5))
        saw.flush()
        door = Batch("rd2", bev=0.01)
        plate(door, "+X", 0.2, -0.1, LZ + 0.05, 0.4, 0.34, 0.03, M("#5c6672", 0.5))
        door.flush()
        stack(-0.5, 0.35, 0.7)
        silo(0.5, 0.5, 0.45, 0.09)
        crates(0.5, -0.5)
        sign_board(0.2, 0.2, LZ + 0.46, 0.34, "#d9402f")
        return
    # level 3: factory with two stacks, silos and a delivery truck
    zt = block(-0.68, 0.2, -0.62, 0.46, 2, 0.34, "#9fadbd", "#6c7a89", glass="#d7e3ee", windows=False)
    wins = Wins(glass="#bfe6ff", frame="#ffffff", sill="#dcdcd8", name="fw")
    for k in range(4):
        wins.one("+Y", 0.46, -0.58 + k * 0.24, LZ + 0.35, 0.14, 0.14, cross=False)
    wins.done()
    stack(-0.5, 0.3, 0.95, 0.065)
    stack(-0.3, 0.3, 0.8, 0.055)
    silo(0.5, 0.52, 0.55, 0.1)
    silo(0.5, 0.3, 0.45, 0.085)
    door = Batch("rd3", bev=0.01)
    plate(door, "+X", 0.2, -0.15, LZ + 0.05, 0.46, 0.38, 0.03, M("#4f5963", 0.5))
    door.flush()
    t = Batch("truck", bev=0.01)
    t.box((0.34, 0.16, 0.14), (0.5, -0.5, LZ), M("#f5b81c", 0.5))
    t.box((0.12, 0.16, 0.12), (0.68, -0.5, LZ), M("#d9402f", 0.5))
    t.flush()
    sign_board(0.2, 0.2, LZ + 0.62, 0.4, "#d9402f")


BUILDERS = {"shop": b_shop, "workshop": b_workshop}
