"""Rework R5 plot layers (Blender python): the ten lane buildings of cities 4 and 5, three forms each plus a rubble lot.

City 4 (harbour): fishery, tradehouse, shipyard, ferry, harbour (harbour master).
City 5 (green valley): greenhouse, ecomarket, solarfarm, techlab, ecotower.

Same conventions as tools/models_new.py: content is built around the world origin on the shared 2x2 pad (render_sprites.build_pad,
top at PAD_Z), the front faces +X (screen down-left), the layer job rotates the content for lanes whose road is on the other side.
Registered into stage_jobs.NEW_BUILDERS by tools/render_r5.py.  Primitives only, original designs, no text or emblems.
"""
import math
import random

import render_sprites as RS
from render_sprites import M, box, cyl, cone, sphere, group
import models_new as MN
from models_new import Batch
import parcel_models as PM
import city_models as CM
import r5_models as RM
import r5_props as PR

Z = RS.PAD_Z
for _m in (RM, PM, CM):          # the helpers of the parcel sprites stand on the thinner S pad (0.07): lift them to the lane pad
    _m.LZ = Z


def at(g, x, y, z=None, rot=0.0, s=1.0):
    g.location = (x, y, Z if z is None else z)
    g.rotation_euler[2] = math.radians(rot)
    g.scale = (s, s, s)
    return g


def bx(b, cx, cy, sx, sy, h, col, z=None, rough=0.65, **kw):
    b.box((sx, sy, h), (cx, cy, Z if z is None else z), M(col, rough), **kw)


def win_x(b, xw, ycs, zs, ww=0.09, wh=0.11, col="#8fd0ff"):
    m = M(col, 0.12, emit=0.2, spec=0.8)
    for yc in ycs:
        for z in zs:
            b.box((0.02, ww, wh), (xw + 0.008, yc, z), m)


def win_y(b, yw, xcs, zs, ww=0.09, wh=0.11, col="#8fd0ff", sign=1):
    m = M(col, 0.12, emit=0.2, spec=0.8)
    for xc in xcs:
        for z in zs:
            b.box((ww, 0.02, wh), (xc, yw + 0.008 * sign, z), m)


def awning_x(b, x, yc, w, z, depth=0.2, n=6, cols=("#d9402f", "#fff4e0")):
    seg = w / n
    for k in range(n):
        b.box((depth, seg, 0.025), (x + depth / 2, yc - w / 2 + seg * (k + 0.5), z), M(cols[k % 2], 0.6), rot=(0, 14, 0), center=True)


def gable(x0, x1, y0, y1, z, h, col, over=0.05):
    RS.gable(x1 - x0, y1 - y0, h, ((x0 + x1) / 2, (y0 + y1) / 2, z), M(col, 0.6), overhang=over)


def water(x0, x1, y0, y1, edge="#8f8a80"):
    b = Batch("wat", bev=0.0)
    b.box((x1 - x0, y1 - y0, 0.02), ((x0 + x1) / 2, (y0 + y1) / 2, Z), M("#2f9fe8", 0.18, emit=0.25))
    b.box((x1 - x0 + 0.04, 0.03, 0.05), ((x0 + x1) / 2, y1 + 0.015, Z), M(edge, 0.85))
    b.flush()


def bollards(xs, y):
    for x in xs:
        at(PR.bollard_world(), x, y)


def crates(x, y, n=3, s=0.13):
    b = Batch("cr", bev=0.004)
    for k in range(n):
        b.box((s, s, s * 0.9), (x, y + k * (s + 0.015), Z), M("#c98c4a", 0.7))
    if n > 1:
        b.box((s, s, s * 0.9), (x, y + (s + 0.015) * 0.5, Z + s * 0.9), M("#b87a3a", 0.7))
    b.flush()


def flag(x, y, z, h=0.5, col="#d9402f"):
    b = Batch("flag")
    b.cyl(0.012, h, (x, y, z), M("#cfd5db", 0.5, 0.3), seg=6)
    b.box((0.012, 0.16, 0.1), (x, y + 0.09, z + h - 0.1), M(col, 0.6))
    b.flush()


def tree(x, y, h=0.4, r=0.13):
    MN.potted_tree(x, y, Z, h, r)


def lamp(x, y, h=0.45):
    at(PR.lamp_world(h), x, y)


# ==========================================================================
# CITY 4
# ==========================================================================
def fish_hang(x, y):
    b = Batch("rack", bev=0.0)
    for sy in (-0.18, 0.18):
        b.cyl(0.012, 0.3, (x, y + sy, Z), M("#8a6538", 0.9), seg=6)
    b.box((0.02, 0.42, 0.02), (x, y, Z + 0.3), M("#8a6538", 0.9))
    for k in range(4):
        b.box((0.012, 0.025, 0.09), (x, y - 0.15 + k * 0.1, Z + 0.21), M("#9fc4d8", 0.4, 0.2))
    b.flush()


def fishery(form):
    RS.build_pad()
    water(-1.0, 1.0, -1.0, -0.66)
    bollards((-0.7, -0.2, 0.4, 0.8), -0.6)
    if form == 1:
        b = Batch("fh", bev=0.012)
        bx(b, -0.35, 0.15, 0.62, 0.7, 0.32, "#c9a46a")
        b.flush()
        gable(-0.66, -0.04, -0.2, 0.5, Z + 0.32, 0.18, "#2f7fd0")
        b = Batch("fd", bev=0.006)
        bx(b, -0.03, 0.1, 0.03, 0.18, 0.2, "#6b4a2a")
        win_x(b, -0.04, (0.32,), (Z + 0.14,), 0.11, 0.1)
        b.flush()
        fish_hang(0.5, 0.55)
        at(PR.boat_fishing("#2f8fe0"), 0.1, -0.82, Z + 0.015, 0)
        crates(0.45, -0.25, 2)
        lamp(-0.8, -0.35)
        return
    if form == 2:
        b = Batch("fh", bev=0.012)
        bx(b, -0.4, 0.2, 0.7, 1.1, 0.38, "#f1ece0")
        bx(b, -0.4, 0.2, 0.72, 1.12, 0.05, "#2f7fd0", z=Z + 0.38)
        b.flush()
        gable(-0.76, -0.04, -0.36, 0.76, Z + 0.43, 0.2, "#2f7fd0")
        b = Batch("fa", bev=0.004)
        awning_x(b, -0.04, 0.2, 0.9, Z + 0.3, 0.24, 8, ("#2f8fe0", "#fff4e0"))
        win_x(b, -0.04, (-0.2, 0.6), (Z + 0.1,), 0.14, 0.12)
        b.flush()
        RM.fish_sign(-0.02, 0.2, Z + 0.58, 1.1)
        at(PR.boat_fishing("#d9402f", "#ffe9a8"), -0.2, -0.82, Z + 0.015, 0)
        at(PR.boat_fishing("#2f8fe0"), 0.6, -0.84, Z + 0.015, 10)
        RM.truck(0.55, 0.55, rot_z=90, col="#2f7fd0", s=0.9)
        crates(0.5, -0.3, 3)
        fish_hang(0.35, 0.95)
        lamp(0.85, 0.2)
        return
    b = Batch("fh", bev=0.012)
    bx(b, -0.4, 0.15, 0.8, 1.3, 0.45, "#f1ece0")
    bx(b, -0.4, 0.15, 0.82, 1.32, 0.05, "#c8453a", z=Z + 0.45)
    bx(b, -0.55, 0.15, 0.4, 0.8, 0.16, "#c8453a", z=Z + 0.5)
    b.flush()
    gable(-0.8, 0.0, -0.5, 0.8, Z + 0.5, 0.0, "#c8453a") if False else None
    saw = Batch("saw", bev=0.0)
    for k in range(4):
        saw.box((0.1, 1.3, 0.12), (-0.7 + k * 0.2, 0.15, Z + 0.5), M("#6f7a86", 0.55))
        saw.box((0.02, 1.3, 0.1), (-0.64 + k * 0.2, 0.15, Z + 0.5), M("#bfe6ff", 0.2, emit=0.2))
    saw.flush()
    b = Batch("fw", bev=0.006)
    awning_x(b, 0.0, 0.15, 1.0, Z + 0.32, 0.22, 8, ("#2f8fe0", "#fff4e0"))
    win_x(b, 0.0, (-0.3, 0.6), (Z + 0.12,), 0.16, 0.14)
    b.flush()
    RM.stack(-0.7, -0.35, 0.8, 0.07)
    RM.stack(-0.45, -0.35, 0.65, 0.06)
    RM.fish_sign(0.02, 0.15, Z + 0.68, 1.4)
    t = Batch("tank", bev=0.0)
    for k in range(3):
        t.cyl(0.1, 0.4 + 0.04 * k, (-0.7 + k * 0.28, 0.98, Z), M("#cfd5db", 0.45, 0.3), seg=16)
    t.flush()
    at(PR.boat_fishing("#2f8fe0", s=1.1), -0.5, -0.82, Z + 0.015, 0)
    at(PR.boat_fishing("#d9402f", "#ffe9a8", 1.1), 0.1, -0.84, Z + 0.015, 0)
    at(PR.boat_tug("#2f3a8f", 0.9), 0.62, -0.82, Z + 0.015, 0)
    RM.truck(0.6, 0.55, rot_z=90, col="#3aa8e0", s=0.95)
    crates(0.55, -0.3, 3)
    fish_hang(0.3, 0.95)
    lamp(0.85, 0.25)


def tradehouse(form):
    RS.build_pad()
    if form == 1:
        b = Batch("th", bev=0.012)
        bx(b, -0.3, 0.0, 0.75, 0.95, 0.42, "#b8472c")
        bx(b, -0.3, 0.0, 0.8, 1.0, 0.04, "#e7e2d5")
        b.flush()
        gable(-0.7, 0.1, -0.52, 0.52, Z + 0.42, 0.22, "#4f6f8f")
        b = Batch("thd", bev=0.006)
        win_x(b, 0.075, (-0.3, 0.3), (Z + 0.14, Z + 0.28), 0.12, 0.1)
        bx(b, 0.08, 0.0, 0.03, 0.2, 0.26, "#f5f1e6")
        b.flush()
        flag(0.55, -0.55, Z, 0.7, "#2f6fd0")
        crates(0.5, 0.35, 3)
        crates(0.3, -0.7, 2)
        RM.truck(0.6, 0.0, rot_z=0, s=0.7) if False else None
        tree(-0.8, 0.75)
        return
    if form == 2:
        b = Batch("th", bev=0.012)
        bx(b, -0.25, 0.0, 0.85, 1.4, 0.55, "#e8dcc0")
        bx(b, -0.25, 0.0, 0.9, 1.45, 0.05, "#e7e2d5")
        for k in range(5):
            b.cyl(0.04, 0.5, (0.2, -0.54 + k * 0.27, Z), M("#f5f1e6", 0.5), seg=10)
        bx(b, 0.2, 0.0, 0.24, 1.3, 0.05, "#e7e2d5", z=Z + 0.5)
        win_x(b, 0.175, (-0.5, -0.25, 0.25, 0.5), (Z + 0.2,), 0.1, 0.18)
        b.flush()
        gable(0.05, 0.38, -0.65, 0.65, Z + 0.55, 0.16, "#b8472c", 0.02)
        b = Batch("tw", bev=0.01)
        bx(b, -0.45, 0.0, 0.3, 0.3, 0.4, "#e8dcc0", z=Z + 0.6)
        b.flush()
        RS.pyramid(0.36, 0.36, 0.2, (-0.45, 0, Z + 1.0), M("#4f6f8f", 0.55), top=(0, 0))
        cyl(0.05, 0.02, (-0.3, 0.0, Z + 0.78), M("#fff4e0", 0.4), seg=16, rot=(0, 90, 0), center=True)
        flag(-0.45, 0.0, Z + 1.2, 0.3, "#d9402f")
        crates(0.6, 0.5, 3)
        crates(0.65, -0.8, 2)
        tree(-0.8, 0.8)
        tree(-0.8, -0.8)
        return
    b = Batch("th", bev=0.012)
    bx(b, -0.25, 0.0, 0.9, 1.6, 0.5, "#efe3c8")
    bx(b, -0.25, 0.0, 0.94, 1.64, 0.05, "#e7e2d5")
    bx(b, -0.35, 0.0, 0.6, 0.9, 0.4, "#efe3c8", z=Z + 0.5)
    for k in range(6):
        b.cyl(0.04, 0.5, (0.25, -0.65 + k * 0.26, Z), M("#f5f1e6", 0.5), seg=10)
    bx(b, 0.25, 0.0, 0.22, 1.5, 0.05, "#e7e2d5", z=Z + 0.5)
    win_x(b, 0.2, (-0.55, -0.3, 0.3, 0.55), (Z + 0.2,), 0.1, 0.18)
    win_x(b, -0.04, (-0.25, 0.0, 0.25), (Z + 0.65,), 0.1, 0.16)
    b.flush()
    gable(0.08, 0.4, -0.78, 0.78, Z + 0.55, 0.14, "#b8472c", 0.02)
    sphere(0.3, (-0.35, 0.0, Z + 0.9), M("#d9b24a", 0.35, 0.6), sub=3, scale=(1, 1, 0.85))
    cyl(0.07, 0.12, (-0.35, 0.0, Z + 1.14), M("#f5f1e6", 0.5), seg=12)
    cone(0.06, 0.12, (-0.35, 0.0, Z + 1.26), M("#d9b24a", 0.35, 0.6), seg=12)
    b = Batch("fn", bev=0.0)
    b.cyl(0.14, 0.06, (0.6, -0.55, Z), M("#cfd5db", 0.6), seg=16)
    b.cyl(0.04, 0.12, (0.6, -0.55, Z + 0.06), M("#cfd5db", 0.6), seg=12)
    b.cyl(0.1, 0.02, (0.6, -0.55, Z + 0.18), M("#6fd0f0", 0.2, emit=0.2), seg=16)
    b.flush()
    flag(0.65, 0.7, Z, 0.85, "#2f6fd0")
    flag(0.65, -0.85, Z, 0.85, "#d9402f")
    crates(0.55, 0.45, 3)
    tree(-0.85, 0.85)
    tree(-0.85, -0.85)


def ship_hull(x, y, L=1.5, W=0.42, col="#2f3a8f", up=0.16, rot=0.0, ribs=True):
    """Hull under construction: keel + ribs + a few plates."""
    g = group("hull", pos=(x, y, Z), rot=(0, 0, rot))
    box((L, W, 0.12), (0, 0, 0.04), M(col, 0.6), parent=g)
    RS.pyramid(0.45, W, 0.12, (L / 2 + 0.15, 0, 0.04), M(col, 0.6), top=(0.12, 0), parent=g)
    if ribs:
        for k in range(8):
            xx = -L / 2 + 0.1 + k * (L - 0.2) / 7
            for sy in (-W / 2, W / 2):
                box((0.025, 0.03, 0.16 + up), (xx, sy, 0.1), M("#c9a46a" if k > 3 else col, 0.7), parent=g)
        box((L - 0.1, 0.03, 0.03), (0, W / 2, 0.1 + up + 0.12), M("#c9a46a", 0.7), parent=g)
        box((L - 0.1, 0.03, 0.03), (0, -W / 2, 0.1 + up + 0.12), M("#c9a46a", 0.7), parent=g)
    return g


def shipyard(form):
    RS.build_pad()
    water(-1.0, 1.0, -1.0, -0.6)
    if form == 1:
        b = Batch("ramp", bev=0.006)
        b.box((1.0, 0.5, 0.05), (0.1, -0.35, Z), M("#9a9890", 0.85))
        b.box((0.9, 0.5, 0.04), (0.0, -0.35, Z + 0.05), M("#b98a55", 0.85), rot=(0, 0, 0))
        b.flush()
        at(ship_hull(0.0, -0.35, 1.1, 0.34, "#d9402f", 0.1), 0, 0, Z + 0.08)
        b = Batch("shed", bev=0.012)
        bx(b, -0.4, 0.5, 0.8, 0.6, 0.34, "#c9a46a")
        b.flush()
        gable(-0.8, 0.0, 0.2, 0.8, Z + 0.34, 0.18, "#5f7a96")
        RM.roll_door(0.0, 0.5, 0.3, 0.24, "#d9402f")
        crates(0.5, 0.6, 3)
        at(PR.crane_mobile("#f2b41f", 0.6), 0.6, 0.0, Z, 0)
        at(PR.boat_fishing("#4aa84a"), 0.7, -0.82, Z + 0.015, 0)
        return
    if form == 2:
        b = Batch("dock", bev=0.006)
        b.box((1.7, 0.62, 0.02), (0.0, -0.4, Z), M("#2f9fe8", 0.18, emit=0.25))
        b.box((1.8, 0.05, 0.08), (0.0, -0.74, Z), M("#9a9890", 0.85))
        b.box((1.8, 0.05, 0.08), (0.0, -0.06, Z), M("#9a9890", 0.85))
        b.flush()
        at(ship_hull(0.0, -0.4, 1.35, 0.4, "#2f3a8f", 0.22), 0, 0, Z + 0.02)
        c = PR.crane_gantry(0.8, 0.9, "#f2b41f", 0.7)
        at(c, -0.1, -0.06, Z + 0.06, -90)
        b = Batch("shed", bev=0.012)
        bx(b, -0.4, 0.6, 0.85, 0.65, 0.38, "#b9c3cf")
        b.flush()
        gable(-0.82, 0.02, 0.27, 0.93, Z + 0.38, 0.2, "#d9402f")
        RM.roll_door(0.02, 0.6, 0.32, 0.26, "#2f7fd0")
        crates(0.55, 0.55, 3)
        crates(0.55, 0.85, 2)
        RM.truck(0.62, 0.15, rot_z=90, col="#f2b41f", s=0.8)
        lamp(0.85, 0.85)
        return
    b = Batch("dock", bev=0.006)
    b.box((1.8, 0.7, 0.02), (0.0, -0.4, Z), M("#2f9fe8", 0.18, emit=0.25))
    b.box((1.9, 0.05, 0.1), (0.0, -0.78, Z), M("#9a9890", 0.85))
    b.box((1.9, 0.05, 0.1), (0.0, -0.02, Z), M("#9a9890", 0.85))
    b.flush()
    at(ship_hull(-0.1, -0.4, 1.5, 0.46, "#2f3a8f", 0.3), 0, 0, Z + 0.02)
    sh = PR.ship_cargo("#c8342f", 1.5, 2, loaded=False)
    at(sh, 0.0, -0.4, Z + 0.02, 0, 0.0) if False else None
    c1 = PR.crane_gantry(1.05, 1.0, "#f2b41f", 0.75)
    at(c1, -0.5, -0.02, Z + 0.1, -90)
    c2 = PR.crane_gantry(0.9, 0.9, "#e8892f", 0.65)
    at(c2, 0.35, -0.02, Z + 0.1, -90)
    b = Batch("hall", bev=0.012)
    bx(b, -0.45, 0.58, 0.95, 0.7, 0.42, "#b9c3cf")
    bx(b, -0.45, 0.58, 0.97, 0.72, 0.04, "#d9402f", z=Z + 0.42)
    b.flush()
    gable(-0.93, 0.03, 0.22, 0.94, Z + 0.46, 0.22, "#3f5f86")
    for yc in (0.36, 0.58, 0.8):
        RM.roll_door(0.03, yc, 0.18, 0.28, "#2f7fd0")
    RM.stack(-0.85, 0.2, 0.75, 0.06)
    crates(0.6, 0.6, 3)
    crates(0.6, 0.9, 3)
    RM.truck(0.62, 0.22, rot_z=90, col="#f2b41f", s=0.85)
    lamp(0.88, 0.85)
    lamp(0.88, 0.1)


def ferry_b(form):
    RS.build_pad()
    water(-1.0, 1.0, -1.0, -0.55)
    bollards((-0.8, -0.3, 0.2, 0.7), -0.52)
    if form == 1:
        b = Batch("kiosk", bev=0.012)
        bx(b, -0.4, 0.1, 0.55, 0.65, 0.3, "#f4f1e8")
        bx(b, -0.4, 0.1, 0.6, 0.7, 0.04, "#2f6fd0", z=Z + 0.3)
        b.flush()
        gable(-0.7, -0.1, -0.28, 0.48, Z + 0.34, 0.14, "#2f6fd0")
        b = Batch("kw", bev=0.006)
        win_x(b, -0.12, (-0.05, 0.25), (Z + 0.1,), 0.14, 0.12)
        awning_x(b, -0.12, 0.1, 0.6, Z + 0.26, 0.18, 6, ("#2f6fd0", "#fff4e0"))
        b.box((0.5, 0.2, 0.025), (0.2, -0.28, Z + 0.1), M("#b98a55", 0.8), rot=(0, 8, 0))
        b.flush()
        at(PR.ferry("#2f6fd0", 0.85), 0.1, -0.8, Z + 0.015, 0)
        RM.crate_pile(0.5, 0.55, n=2) if False else None
        lamp(0.8, 0.25)
        tree(0.6, 0.75)
        return
    if form == 2:
        b = Batch("term", bev=0.012)
        bx(b, -0.4, 0.15, 0.75, 1.2, 0.34, "#f4f1e8")
        bx(b, -0.4, 0.15, 0.8, 1.25, 0.04, "#2f6fd0", z=Z + 0.34)
        b.flush()
        gm = M("#bfe6ff", 0.08, 0.0, emit=0.15, alpha=0.6, spec=0.9)
        box((0.7, 1.15, 0.2), (-0.4, 0.15, Z + 0.38), gm)
        R = Batch("tr", bev=0.0)
        R.box((0.78, 1.25, 0.03), (-0.4, 0.15, Z + 0.58), M("#2f6fd0", 0.5))
        for k in range(4):
            R.box((0.02, 1.2, 0.2), (-0.62 + k * 0.15, 0.15, Z + 0.38), M("#f4f1e8", 0.6))
        win_x(R, -0.025, (-0.25, 0.05, 0.35, 0.65), (Z + 0.1,), 0.16, 0.16)
        R.flush()
        at(PR.ferry("#2f6fd0", 1.1), 0.0, -0.8, Z + 0.015, 0)
        b = Batch("gp", bev=0.006)
        b.box((0.5, 0.18, 0.03), (0.15, -0.32, Z + 0.1), M("#9a9890", 0.8), rot=(0, 10, 0))
        b.flush()
        RM.truck(0.55, 0.6, rot_z=90, col="#f2b41f", s=0.8)
        lamp(0.85, -0.1)
        lamp(0.85, 0.9)
        tree(-0.85, 0.85)
        return
    b = Batch("term", bev=0.012)
    bx(b, -0.4, 0.2, 0.85, 1.4, 0.4, "#f4f1e8")
    bx(b, -0.45, 0.2, 0.65, 1.0, 0.3, "#e9eef2", z=Z + 0.4)
    bx(b, -0.45, 0.2, 0.7, 1.05, 0.04, "#2f6fd0", z=Z + 0.7)
    bx(b, -0.7, 0.2, 0.25, 0.25, 0.5, "#e9eef2", z=Z + 0.74)
    bx(b, -0.7, 0.2, 0.3, 0.3, 0.04, "#2f6fd0", z=Z + 1.24)
    b.flush()
    win_x_ = Batch("tw", bev=0.0)
    win_x(win_x_, 0.025, (-0.35, -0.05, 0.25, 0.55, 0.85), (Z + 0.1,), 0.16, 0.2)
    win_x(win_x_, -0.125, (-0.1, 0.2, 0.5), (Z + 0.5,), 0.14, 0.14)
    win_x(win_x_, -0.575, (0.2,), (Z + 0.9, Z + 1.05), 0.14, 0.12)
    win_x_.flush()
    b = Batch("fc", bev=0.0)
    b.box((0.6, 0.06, 0.04), (0.0, 0.2, Z + 0.46), M("#2f6fd0", 0.5))
    b.flush()
    cone(0.12, 0.14, (-0.7, 0.2, Z + 1.3), M("#d9402f", 0.5), seg=12)
    at(PR.ferry("#2f6fd0", 1.4), -0.1, -0.82, Z + 0.015, 0)
    at(PR.ferry("#d9402f", 0.8), 0.7, -0.84, Z + 0.015, 0)
    b = Batch("gp", bev=0.006)
    b.box((0.5, 0.2, 0.03), (0.15, -0.3, Z + 0.1), M("#9a9890", 0.8), rot=(0, 10, 0))
    b.flush()
    RM.truck(0.6, 0.65, rot_z=90, col="#2f7fd0", s=0.9)
    RM.truck(0.6, 0.95, rot_z=90, col="#f2b41f", s=0.9)
    lamp(0.88, -0.1)
    lamp(0.88, 0.9)
    tree(-0.88, 0.9)


def harbour_b(form):
    RS.build_pad()
    water(-1.0, 1.0, -1.0, -0.7)
    bollards((-0.6, 0.0, 0.6), -0.66)
    if form == 1:
        b = Batch("ht", bev=0.012)
        bx(b, -0.2, 0.15, 0.7, 0.8, 0.3, "#f4f1e8")
        b.flush()
        gable(-0.55, 0.15, -0.25, 0.55, Z + 0.3, 0.16, "#d9402f")
        b = Batch("tw", bev=0.01)
        b.cyl(0.14, 0.55, (-0.45, 0.45, Z), M("#f4f1e8", 0.55), seg=8)
        b.cyl(0.17, 0.04, (-0.45, 0.45, Z + 0.55), M("#3a3f47", 0.55), seg=8)
        b.cyl(0.13, 0.12, (-0.45, 0.45, Z + 0.59), M("#bfe6ff", 0.1, emit=0.5), seg=8)
        b.flush()
        cone(0.17, 0.1, (-0.45, 0.45, Z + 0.71), M("#d9402f", 0.55), seg=8)
        b = Batch("hw", bev=0.005)
        win_x(b, 0.15, (0.0, 0.3), (Z + 0.1,), 0.12, 0.11)
        b.flush()
        at(PR.boat_fishing("#2f8fe0"), 0.3, -0.85, Z + 0.015, 0)
        flag(0.5, 0.7, Z, 0.6, "#2f6fd0")
        crates(0.55, 0.15, 2)
        return
    if form == 2:
        b = Batch("ht", bev=0.012)
        bx(b, -0.25, 0.0, 0.9, 1.1, 0.34, "#f4f1e8")
        bx(b, -0.25, 0.0, 0.94, 1.14, 0.04, "#d9402f", z=Z + 0.34)
        b.flush()
        win_x_ = Batch("w", bev=0.005)
        win_x(win_x_, 0.2, (-0.35, -0.1, 0.15, 0.4), (Z + 0.14,), 0.12, 0.13)
        win_x_.flush()
        b = Batch("tw", bev=0.01)
        b.cyl(0.17, 0.9, (-0.55, 0.5, Z), M("#f4f1e8", 0.55), seg=8, r2=0.14)
        b.cyl(0.22, 0.05, (-0.55, 0.5, Z + 0.9), M("#3a3f47", 0.55), seg=8)
        b.cyl(0.17, 0.2, (-0.55, 0.5, Z + 0.95), M("#bfe6ff", 0.1, emit=0.5), seg=8)
        b.cyl(0.22, 0.04, (-0.55, 0.5, Z + 1.15), M("#3a3f47", 0.55), seg=8)
        b.cyl(0.012, 0.3, (-0.55, 0.5, Z + 1.19), M("#59616e", 0.5), seg=6)
        b.box((0.25, 0.02, 0.03), (-0.55, 0.5, Z + 1.45), M("#d9402f", 0.5))
        b.flush()
        cone(0.22, 0.12, (-0.55, 0.5, Z + 1.19), M("#d9402f", 0.55), seg=8) if False else None
        at(PR.boat_tug("#d9402f", 1.0), 0.0, -0.82, Z + 0.015, 0)
        flag(0.6, -0.4, Z, 0.7, "#2f6fd0")
        crates(0.55, 0.5, 3)
        RM.truck(0.6, 0.0, rot_z=90, col="#2f7fd0", s=0.8)
        lamp(0.88, 0.8)
        return
    b = Batch("ht", bev=0.012)
    bx(b, 0.1, 0.0, 0.8, 1.5, 0.34, "#f4f1e8")
    bx(b, 0.1, 0.0, 0.84, 1.54, 0.04, "#d9402f", z=Z + 0.34)
    b.flush()
    win_ = Batch("w", bev=0.005)
    win_x(win_, 0.5, (-0.55, -0.3, -0.05, 0.2, 0.45, 0.65), (Z + 0.14,), 0.12, 0.13)
    win_.flush()
    b = Batch("tw", bev=0.01)
    b.cyl(0.22, 1.3, (-0.5, 0.3, Z), M("#f4f1e8", 0.55), seg=8, r2=0.17)
    for k in range(3):
        b.cyl(0.222 - 0.02 * k, 0.1, (-0.5, 0.3, Z + 0.25 + k * 0.38), M("#d9402f", 0.55), seg=8)
    b.cyl(0.3, 0.06, (-0.5, 0.3, Z + 1.3), M("#3a3f47", 0.55), seg=8)
    b.cyl(0.24, 0.3, (-0.5, 0.3, Z + 1.36), M("#bfe6ff", 0.1, emit=0.5), seg=8)
    b.cyl(0.3, 0.05, (-0.5, 0.3, Z + 1.66), M("#3a3f47", 0.55), seg=8)
    b.cyl(0.012, 0.35, (-0.5, 0.3, Z + 1.71), M("#59616e", 0.5), seg=6)
    b.box((0.3, 0.025, 0.04), (-0.5, 0.3, Z + 2.0), M("#d9402f", 0.5))
    b.flush()
    at(PR.boat_tug("#d9402f", 1.1), -0.4, -0.84, Z + 0.015, 0)
    at(PR.boat_fishing("#2f8fe0"), 0.5, -0.84, Z + 0.015, 10)
    flag(0.75, -0.45, Z, 0.9, "#2f6fd0")
    flag(0.75, 0.75, Z, 0.9, "#d9402f")
    crates(0.65, 0.4, 3)
    RM.truck(0.65, 0.0, rot_z=90, col="#2f7fd0", s=0.85)
    lamp(0.88, 0.9)
    tree(-0.85, 0.85)


# ==========================================================================
# CITY 5
# ==========================================================================
def bed_rows(x, y, nx, ny, col="#4aa84a", fruit="#e8402f", ln=0.5):
    b = Batch("beds", bev=0.0)
    for i in range(nx):
        for j in range(ny):
            b.box((ln, 0.1, 0.07), (x + i * (ln + 0.08), y + j * 0.17, Z), M("#7a5232", 0.95))
            b.box((ln - 0.04, 0.08, 0.04), (x + i * (ln + 0.08), y + j * 0.17, Z + 0.07), M(col, 0.9))
            for k in range(3):
                b.box((0.03, 0.03, 0.03), (x + i * (ln + 0.08) - ln / 3 + k * ln / 3, y + j * 0.17, Z + 0.1), M(fruit, 0.5))
    b.flush()


def greenhouse_b(form):
    RS.build_pad()
    if form == 1:
        at(PR.greenhouse(1.1, 0.7, 1.0), -0.35, 0.0, Z, 0)
        bed_rows(0.35, -0.5, 1, 4)
        b = Batch("barrel", bev=0.0)
        b.cyl(0.07, 0.14, (0.75, 0.6, Z), M("#2f8fe0", 0.5), seg=12)
        b.cyl(0.07, 0.14, (0.75, 0.78, Z), M("#d9402f", 0.5), seg=12)
        b.flush()
        tree(-0.8, 0.8)
        crates(0.5, 0.7, 2)
        PM.flowers(0.4, -0.75, 6, 0.12, seed=2)
        return
    if form == 2:
        at(PR.greenhouse(1.3, 0.62, 1.0), -0.3, -0.45, Z, 0)
        at(PR.greenhouse(1.3, 0.62, 1.0), -0.3, 0.45, Z, 0)
        bed_rows(0.5, -0.6, 1, 4)
        # small wind pump
        b = Batch("wp", bev=0.0)
        b.cyl(0.015, 0.55, (0.75, 0.7, Z), M("#59616e", 0.5, 0.4), seg=6)
        b.cyl(0.1, 0.12, (0.75, 0.7, Z + 0.55), M("#8fd0ff", 0.2), seg=12)
        b.flush()
        h = group("wp", pos=(0.78, 0.7, Z + 0.58))
        for k in range(6):
            box((0.03, 0.1, 0.14), (0, 0, 0.0), M("#f4f1e8", 0.5), rot=(k * 60, 0, 0), parent=h)
        crates(0.55, 0.15, 3)
        tree(-0.85, 0.0, 0.3, 0.1)
        return
    for k, yy in enumerate((-0.62, 0.0, 0.62)):
        at(PR.greenhouse(1.4, 0.5, 1.0), -0.4, yy, Z, 0)
    gm = M("#bfe9e0", 0.08, 0.0, emit=0.12, alpha=0.55, spec=0.9)
    sphere(0.36, (0.45, 0.0, Z + 0.2), gm, sub=3, scale=(1, 1, 0.9))
    b = Batch("dm", bev=0.0)
    b.cyl(0.38, 0.04, (0.45, 0.0, Z), M("#d9d5c6", 0.8), seg=24)
    for k in range(6):
        a = math.radians(k * 30)
        b.box((0.015, 0.74, 0.015), (0.45, 0.0, Z + 0.2), M("#f4f1e8", 0.6), center=True, rot=(0, 0, k * 30))
    b.cyl(0.1, 0.22, (0.45, 0.0, Z + 0.04), M("#4aa84a", 0.9), seg=12)
    b.flush()
    t = Batch("tank", bev=0.0)
    t.cyl(0.14, 0.4, (0.8, 0.75, Z), M("#cfd5db", 0.45, 0.3), seg=16)
    t.cyl(0.14, 0.4, (0.8, -0.75, Z), M("#cfd5db", 0.45, 0.3), seg=16)
    t.flush()
    for k in range(3):
        at(PR.solar_row(3, 0.2, 0.16, 20.0), -0.85 + k * 0.0, 0.0, Z + 0.62 + 0.0, 0) if False else None
    crates(0.65, 0.3, 3)
    tree(-0.9, 0.9, 0.3, 0.1)


def stall(x, y, cols=("#d9402f", "#fff4e0"), goods=("#e8402f", "#f2b41f")):
    b = Batch("stall", bev=0.004)
    b.box((0.4, 0.4, 0.05), (x, y, Z), M("#b98a55", 0.8))
    for sx in (-0.18, 0.18):
        for sy in (-0.18, 0.18):
            b.cyl(0.012, 0.3, (x + sx, y + sy, Z + 0.05), M("#8a6538", 0.8), seg=6)
    for k in range(6):
        b.box((0.4, 0.07, 0.015), (x, y - 0.17 + k * 0.068, Z + 0.35 + 0.01 * k * 0), M(cols[k % 2], 0.6), rot=(8, 0, 0), center=False)
    b.box((0.2, 0.3, 0.04), (x, y, Z + 0.05), M("#8a6538", 0.8))
    for k in range(4):
        b.box((0.05, 0.05, 0.04), (x - 0.06 + 0.04 * (k % 2), y - 0.1 + k * 0.07, Z + 0.09), M(goods[k % 2], 0.5))
    b.flush()


def ecomarket(form):
    RS.build_pad()
    if form == 1:
        stall(0.1, -0.5)
        stall(0.1, 0.0, ("#2f8fe0", "#fff4e0"), ("#4aa84a", "#f2b41f"))
        stall(0.1, 0.5, ("#4aa84a", "#fff4e0"), ("#e8892f", "#d9402f"))
        b = Batch("shed", bev=0.012)
        bx(b, -0.55, 0.0, 0.45, 0.8, 0.3, "#c9a46a")
        b.flush()
        gable(-0.78, -0.32, -0.42, 0.42, Z + 0.3, 0.15, "#4aa84a")
        crates(0.6, 0.7, 3)
        tree(0.7, -0.8)
        return
    if form == 2:
        b = Batch("hall", bev=0.012)
        bx(b, -0.45, 0.0, 0.7, 1.4, 0.34, "#f3e6c8")
        bx(b, -0.45, 0.0, 0.76, 1.46, 0.05, "#e9eef2", z=Z + 0.34)
        bx(b, -0.45, 0.0, 0.7, 1.4, 0.05, "#62b446", z=Z + 0.39)
        b.flush()
        for k in range(2):
            PR.solar_row  # noqa
            at(PR.solar_row(4, 0.28, 0.2, 18.0), -0.45 + (k - 0.5) * 0.3, 0.0, Z + 0.44, 90)
        win_ = Batch("w", bev=0.005)
        win_x(win_, -0.1, (-0.5, -0.2, 0.2, 0.5), (Z + 0.12,), 0.14, 0.14)
        win_.flush()
        stall(0.45, -0.45, ("#4aa84a", "#fff4e0"), ("#e8402f", "#4aa84a"))
        stall(0.45, 0.1, ("#d9402f", "#fff4e0"), ("#f2b41f", "#e8892f"))
        crates(0.8, 0.7, 3)
        tree(0.8, -0.85)
        MN.lamp_post(-0.9, 0.85, Z, 0.45)
        return
    b = Batch("hall", bev=0.012)
    bx(b, -0.4, 0.0, 0.9, 1.6, 0.4, "#f3e6c8")
    bx(b, -0.4, 0.0, 0.96, 1.66, 0.05, "#e9eef2", z=Z + 0.4)
    bx(b, -0.4, 0.0, 0.9, 1.6, 0.06, "#62b446", z=Z + 0.45)
    b.flush()
    for k, (x, y) in enumerate(((-0.65, -0.5), (-0.2, 0.4), (-0.7, 0.35), (-0.25, -0.45))):
        MN.potted_tree(x, y, Z + 0.51, 0.3, 0.12)
    for k in range(2):
        at(PR.solar_row(4, 0.28, 0.2, 18.0), -0.5 + k * 0.3, -0.3 + k * 0.5, Z + 0.52, 90)
    win_ = Batch("w", bev=0.005)
    win_x(win_, 0.05, (-0.6, -0.3, 0.0, 0.3, 0.6), (Z + 0.12,), 0.16, 0.16)
    awning_x(win_, 0.05, 0.0, 1.5, Z + 0.34, 0.2, 10, ("#4aa84a", "#fff4e0"))
    win_.flush()
    # solar canopy over the forecourt
    b = Batch("can", bev=0.004)
    for sx in (0.35, 0.85):
        for sy in (-0.7, 0.7):
            b.box((0.025, 0.025, 0.3), (sx, sy, Z), M("#59616e", 0.5))
    b.box((0.6, 1.5, 0.025), (0.6, 0.0, Z + 0.3), M("#1b3f9a", 0.12, 0.2, spec=0.9), rot=(0, 0, 0))
    b.flush()
    for k, y in enumerate((-0.4, 0.0, 0.4)):
        stall(0.6, y, ("#2f8fe0" if k == 1 else "#d9402f", "#fff4e0"), ("#4aa84a", "#f2b41f"))
    tree(-0.9, 0.9)
    tree(-0.9, -0.9)


def solarfarm(form):
    RS.build_pad()
    mats = []

    def rows(xs, y0, n, tilt=24.0):
        for x in xs:
            RM.solar_row2(x, y0, n, pw=0.3, pd=0.26, tilt=tilt)
    if form == 1:
        rows((0.1, -0.3), 0.0, 3)
        RM.UM_cab(-0.75, 0.7)
        RM.sun_sign(0.75, -0.75, Z + 0.34, 0.9)
        RM.sign_stem(0.75, -0.75, 0.34)
        PM.flowers(0.6, 0.7, 6, 0.1, seed=2)
        return
    if form == 2:
        rows((0.5, 0.15, -0.2, -0.55), -0.05, 4)
        b = Batch("inv", bev=0.01)
        b.box((0.3, 0.24, 0.24), (-0.8, 0.8, Z), M("#e9e4d6", 0.6))
        b.box((0.34, 0.28, 0.03), (-0.8, 0.8, Z + 0.24), M("#2f8fe0", 0.5))
        b.flush()
        RM.UM_cab(0.8, 0.7)
        RM.sun_sign(0.88, -0.85, Z + 0.4, 1.0)
        RM.sign_stem(0.88, -0.85, 0.4)
        tree(-0.8, -0.8)
        return
    rows((0.62, 0.32, 0.02, -0.28, -0.58), 0.05, 5)
    b = Batch("ctl", bev=0.012)
    b.box((0.5, 0.4, 0.3), (-0.75, 0.75, Z), M("#e9e4d6", 0.6))
    b.box((0.54, 0.44, 0.04), (-0.75, 0.75, Z + 0.3), M("#2f8fe0", 0.5))
    b.box((0.02, 0.3, 0.14), (-0.49, 0.75, Z + 0.08), M("#bfe6ff", 0.15, emit=0.2))
    for k in range(3):
        b.box((0.22, 0.16, 0.18), (0.8, 0.45 + k * 0.2, Z), M("#e9f1ea", 0.5))
        b.box((0.23, 0.165, 0.03), (0.8, 0.45 + k * 0.2, Z + 0.13), M("#35a757", 0.45))
    b.flush()
    at(PR.turbine_world(1.5, 0.55, 20.0, 0.55), -0.85, -0.8, Z, -20)
    RM.sun_sign(0.88, -0.85, Z + 0.42, 1.1)
    RM.sign_stem(0.88, -0.85, 0.42)
    RM.UM_cab(0.0, 0.85)


def lab_dish(x, y, z, s=1.0, rot=0.0):
    g = group("dish", pos=(x, y, z), scale=s, rot=(0, 0, rot))
    cyl(0.03, 0.18, (0, 0, 0), M("#cfd5db", 0.5, 0.3), seg=8, parent=g)
    d = group("d", pos=(0, 0, 0.2), rot=(0, -35, 0))
    d.parent = g
    cyl(0.17, 0.05, (0, 0, 0), M("#f4f6f8", 0.4, 0.2), seg=18, radius_top=0.02, parent=d)
    box((0.012, 0.012, 0.16), (0, 0, 0.04), M("#59616e", 0.5), parent=d)
    return g


def techlab(form):
    RS.build_pad()
    if form == 1:
        b = Batch("lab", bev=0.014)
        bx(b, -0.3, 0.0, 0.8, 0.9, 0.48, "#f4f6f8")
        bx(b, -0.3, 0.0, 0.84, 0.94, 0.04, "#2f8fe0", z=Z + 0.48)
        bx(b, 0.1, 0.0, 0.03, 0.9, 0.22, "#2f8fe0", z=Z + 0.14, rough=0.2) if False else None
        b.flush()
        w = Batch("w", bev=0.0)
        win_x(w, 0.1, (-0.3, 0.0, 0.3), (Z + 0.18,), 0.2, 0.18, "#7fd0ff")
        w.box((0.02, 0.8, 0.05), (0.105, 0.0, Z + 0.4), M("#2f8fe0", 0.4, emit=0.3))
        w.flush()
        lab_dish(-0.3, 0.2, Z + 0.52, 0.9, 0)
        RM.UM_cab(0.55, -0.6)
        tree(0.6, 0.7)
        lamp(-0.85, 0.85)
        return
    if form == 2:
        b = Batch("lab", bev=0.014)
        bx(b, -0.4, 0.0, 0.8, 1.2, 0.5, "#f4f6f8")
        bx(b, -0.4, 0.0, 0.84, 1.24, 0.04, "#2f8fe0", z=Z + 0.5)
        bx(b, -0.45, -0.2, 0.55, 0.6, 0.28, "#e9eef2", z=Z + 0.54)
        b.flush()
        w = Batch("w", bev=0.0)
        win_x(w, 0.0, (-0.45, -0.15, 0.15, 0.45), (Z + 0.2,), 0.2, 0.2, "#7fd0ff")
        w.box((0.02, 1.1, 0.05), (0.005, 0.0, Z + 0.46), M("#2f8fe0", 0.4, emit=0.3))
        w.flush()
        sphere(0.2, (-0.45, 0.35, Z + 0.58), M("#f4f6f8", 0.35), sub=3, scale=(1, 1, 0.75))
        box((0.02, 0.18, 0.08), (-0.27, 0.35, Z + 0.6), M("#2f8fe0", 0.4, emit=0.3))
        lab_dish(-0.5, -0.3, Z + 0.82, 1.0, 20)
        cyl(0.012, 0.4, (-0.7, 0.0, Z + 0.54), M("#59616e", 0.5), seg=6)
        RM.UM_cab(0.6, -0.6)
        tree(0.6, 0.75)
        lamp(0.85, 0.2)
        return
    b = Batch("lab", bev=0.014)
    bx(b, -0.4, 0.0, 0.8, 1.2, 0.6, "#f4f6f8")
    bx(b, -0.45, 0.0, 0.6, 0.9, 0.5, "#e9eef2", z=Z + 0.6)
    bx(b, -0.5, 0.0, 0.42, 0.6, 0.45, "#f4f6f8", z=Z + 1.1)
    bx(b, -0.5, 0.0, 0.46, 0.64, 0.04, "#2f8fe0", z=Z + 1.55)
    b.flush()
    w = Batch("w", bev=0.0)
    win_x(w, 0.0, (-0.45, -0.15, 0.15, 0.45), (Z + 0.2,), 0.2, 0.26, "#7fd0ff")
    win_x(w, -0.15, (-0.3, 0.0, 0.3), (Z + 0.75,), 0.16, 0.22, "#7fd0ff")
    win_x(w, -0.29, (-0.15, 0.15), (Z + 1.25,), 0.14, 0.16, "#7fd0ff")
    w.box((0.02, 1.1, 0.05), (0.005, 0.0, Z + 0.54), M("#2f8fe0", 0.4, emit=0.3))
    w.flush()
    # ring sculpture + antennas + dishes
    for k in range(3):
        g = group("ring", pos=(0.45, 0.45, Z + 0.35), rot=(k * 60, 0, 0))
        cyl(0.24, 0.02, (0, 0, 0), M("#2f8fe0", 0.3, emit=0.4), seg=24, rot=(0, 90, 0), center=True, radius_top=0.23, parent=g)
        cyl(0.195, 0.03, (0, 0, 0), M("#f4f6f8", 0.4), seg=24, rot=(0, 90, 0), center=True, parent=g) if False else None
    sphere(0.07, (0.45, 0.45, Z + 0.35), M("#ffd95a", 0.3, emit=2.0), sub=2)
    cyl(0.02, 0.2, (0.45, 0.45, Z), M("#59616e", 0.5), seg=8)
    lab_dish(-0.4, -0.35, Z + 0.62, 1.0, 20)
    lab_dish(-0.2, 0.35, Z + 0.62, 0.8, -30)
    cyl(0.012, 0.5, (-0.5, 0.0, Z + 1.59), M("#59616e", 0.5), seg=6)
    sphere(0.025, (-0.5, 0.0, Z + 2.1), M("#ff4a3a", 0.3, emit=2.0), sub=1)
    RM.UM_cab(0.7, -0.7)
    tree(0.75, 0.0, 0.3, 0.1)
    lamp(0.88, -0.35)


def ecotower(form):
    RS.build_pad()
    floors = {1: 4, 2: 6, 3: 9}[form]
    fh = 0.19
    x0 = -0.15
    b = Batch("et", bev=0.012)
    bx(b, x0, 0.0, 0.8, 0.8, 0.14, "#e8f0e6")          # podium
    base = Z + 0.14
    for k in range(floors):
        wd = 0.62 if form < 3 else (0.62 - 0.05 * max(0, k - 4))
        z = base + k * fh
        bx(b, x0, 0.0, wd, wd, fh - 0.01, "#f4f1e8" if k % 2 == 0 else "#e8f0e6", z=z)
        # garden terrace ledge
        bx(b, x0 + wd / 2 + 0.06, 0.0, 0.14, wd, 0.03, "#8fc86a", z=z + fh - 0.03, rough=0.9)
        b.box((0.14, wd, 0.05), (x0 + wd / 2 + 0.06, 0.0, z + fh - 0.0), M("#4aa84a", 0.9))
    b.flush()
    w = Batch("w", bev=0.0)
    for k in range(floors):
        wd = 0.62 if form < 3 else (0.62 - 0.05 * max(0, k - 4))
        z = base + k * fh + 0.05
        win_x(w, x0 + wd / 2, (-0.2, 0.0, 0.2), (z,), 0.12, 0.09, "#7fd0ff")
        win_y(w, wd / 2, (x0 - 0.18, x0, x0 + 0.18), (z,), 0.12, 0.09, "#7fd0ff")
    w.flush()
    top = base + floors * fh
    rw = 0.62 if form < 3 else 0.62 - 0.05 * 5
    rb = Batch("rf", bev=0.01)
    bx(rb, x0, 0.0, rw + 0.04, rw + 0.04, 0.04, "#62b446", z=top)
    rb.flush()
    if form >= 2:
        at(PR.solar_row(3, 0.18, 0.16, 20.0), x0 - 0.12, 0.0, top + 0.04, 90)
    at(PR.turbine_world(0.5 + 0.1 * form, 0.22 + 0.03 * form, 30.0, 0.7), x0 + 0.1, 0.0, top + 0.04, 0)
    if form == 3:
        at(PR.turbine_world(0.5, 0.22, 70.0, 0.55), x0 - 0.12, 0.2, top + 0.04, 0)
        at(PR.turbine_world(0.5, 0.22, 10.0, 0.55), x0 - 0.12, -0.2, top + 0.04, 0)
    # ground floor planters, trees
    for k, y in enumerate((-0.5, 0.5)):
        MN.potted_tree(0.35, y, Z, 0.36, 0.13)
    tree(0.6, 0.0, 0.32, 0.11)
    tree(-0.8, 0.8, 0.3, 0.1)
    tree(-0.8, -0.8, 0.3, 0.1)
    lamp(0.85, 0.85)
    if form >= 2:
        PM.flowers(0.6, -0.6, 6, 0.1, seed=4)


NEW = {"fishery": fishery, "tradehouse": tradehouse, "shipyard": shipyard, "ferry": ferry_b, "harbour": harbour_b,
       "greenhouse": greenhouse_b, "ecomarket": ecomarket, "solarfarm": solarfarm, "techlab": techlab, "ecotower": ecotower}

# rubble lot hints (stage_jobs.rubble_generic): colours of the heap, wall remnants
RUBBLE_WALL = {"fishery": "#c9a46a", "tradehouse": "#b8472c", "shipyard": "#b9c3cf", "ferry": "#f4f1e8", "harbour": "#f4f1e8",
               "greenhouse": "#bfe9e0", "ecomarket": "#c9a46a", "solarfarm": "#9aa3ad", "techlab": "#f4f6f8", "ecotower": "#8fc86a"}
RUBBLE_HINT = {
    "fishery": dict(cols=["#c9a46a", "#2f7fd0", "#8a5a33", "#e8e4da", "#9fc4d8"], seed=71),
    "tradehouse": dict(cols=["#b8472c", "#e7e2d5", "#8a8a92", "#d9b24a", "#6f6a64"], seed=72),
    "shipyard": dict(cols=["#2f3a8f", "#c9a46a", "#8a8a92", "#f2b41f", "#d9402f"], seed=73),
    "ferry": dict(cols=["#f4f1e8", "#2f6fd0", "#8a8a92", "#bfe6ff", "#c9a46a"], seed=74),
    "harbour": dict(cols=["#f4f1e8", "#d9402f", "#8a8a92", "#bfe6ff", "#c9a46a"], seed=75),
    "greenhouse": dict(cols=["#bfe9e0", "#f4f1e8", "#4aa84a", "#8a5a33", "#9aa3ad"], seed=76),
    "ecomarket": dict(cols=["#c9a46a", "#4aa84a", "#d9402f", "#f4f1e8", "#8a5a33"], seed=77),
    "solarfarm": dict(cols=["#1b3f9a", "#9aa3ad", "#e6e9ee", "#59616e", "#4aa84a"], seed=78),
    "techlab": dict(cols=["#f4f6f8", "#2f8fe0", "#9aa3ad", "#cfd5db", "#59616e"], seed=79),
    "ecotower": dict(cols=["#8fc86a", "#e8f0e6", "#4aa84a", "#9aa3ad", "#f4f1e8"], seed=80),
}


def install():
    import stage_jobs as SJ
    SJ.NEW_BUILDERS.update(NEW)
    SJ.RUBBLE_WALL.update(RUBBLE_WALL)
    SJ.RUBBLE_HINT.update(RUBBLE_HINT)
