"""Rework R8 landmark builders, part 2 (landmarks 5..16 of assets/config/landmarks.json).  See landmark_models.py."""
import math

import render_sprites as R
from render_sprites import M, box, cyl, cone, sphere, group
import models_new as MN
from models_new import Batch, Wins, plate, column_row, steps_x, tri_prism
import city_models as CM
from landmark_kit import *  # noqa: F401,F403
from landmark_kit import Ctx, Site, LZ, Z, GOLD, GOLD_D, STONE, STONE_D, BRICK, SLATE, COPPER, WHITE, GLASS, WATER, WOOD
from landmark_kit import beam, prism, arch_profile, star_pts, flat_poly, ring_wall


def glass_m(col="#8fd3f7"):
    return M(col, 0.1, emit=0.3, spec=0.8)


def dome_ribs(b, cx, cy, z0, r, n, mat, sz=1.0, seg=6, w=0.018):
    for i in range(n):
        a = 2 * math.pi * i / n
        pts = []
        for j in range(seg + 1):
            t = (math.pi / 2) * j / seg
            pts.append((cx + math.cos(a) * math.cos(t) * r, cy + math.sin(a) * math.cos(t) * r, z0 + math.sin(t) * r * sz))
        for j in range(seg):
            beam(b, pts[j], pts[j + 1], w, mat)


def lawn(w, d, x=0.0, y=0.0, col="#76c452", z=LZ - 0.004):
    box((w, d, 0.014), (x, y, z), M(col, 0.92), name="lawn")


# ==========================================================================
# 5  Botanical garden (4 stages): glass hall, dome, wings, gardens
# ==========================================================================
def botanical_garden(c):
    pad(c, tiles=("#e5e2cb", "#d8d5bb", "#eeebd6"), seed=5)
    white, gl = M(WHITE, 0.55), glass_m("#a5e6e0")
    if c.k == 0:
        foundation(-0.7, 0.3, -0.95, 0.95)
        Site(c, (-0.7, 0.3, -0.95, 0.95), LZ + 0.5, crane_h=1.4).draw()
        return
    x0, x1, y0, y1 = -0.7, 0.3, -0.95, 0.95
    cx = (x0 + x1) / 2
    B = Batch("bgb", bev=0.01)
    B.box((x1 - x0 + 0.1, y1 - y0 + 0.1, 0.12), (cx, 0, LZ), M("#b9a27a", 0.8))
    B.box((x1 - x0, y1 - y0, 0.55), (cx, 0, LZ + 0.12), gl)
    B.flush()
    F = Batch("bgf", bev=0.0)
    n = int((y1 - y0) / 0.2)
    for i in range(n + 1):
        y = y0 + (y1 - y0) * i / n
        for xx in (x0, x1):
            F.box((0.03, 0.03, 0.55), (xx, y, LZ + 0.12), white)
    for xx in (x0, x1):
        F.box((0.04, y1 - y0, 0.04), (xx, 0, LZ + 0.64), white)
        F.box((0.04, y1 - y0, 0.03), (xx, 0, LZ + 0.12), white)
    for yy in (y0, y1):
        F.box(((x1 - x0), 0.04, 0.04), (cx, yy, LZ + 0.64), white)
    # roof ribs along the slope
    for i in range(0, n + 1, 1):
        y = y0 + (y1 - y0) * i / n
        beam(F, (x0, y, LZ + 0.67), (cx, y, LZ + 1.02), 0.025, white)
        beam(F, (x1, y, LZ + 0.67), (cx, y, LZ + 1.02), 0.025, white)
    F.box((0.05, y1 - y0 + 0.05, 0.05), (cx, 0, LZ + 1.0), white)
    F.flush()
    R.gable(y1 - y0 + 0.02, x1 - x0 + 0.02, 0.37, (cx, 0, LZ + 0.64), gl, rot=(0, 0, 90))
    zt = LZ + 1.04
    if c.has(2):
        # central dome (glass drum + cap with white ribs)
        D = Batch("bgd", bev=0.0)
        D.cyl(0.52, 0.2, (cx, 0, LZ + 0.8), gl, seg=16)
        for i in range(16):
            a = 2 * math.pi * i / 16
            D.box((0.03, 0.03, 0.2), (cx + math.cos(a) * 0.52, math.sin(a) * 0.52, LZ + 0.8), white)
        D.cyl(0.54, 0.04, (cx, 0, LZ + 1.0), white, seg=16)
        D.flush()
        sphere(0.52, (cx, 0, LZ + 1.02), gl, sub=3, scale=(1, 1, 0.85))
        R_ = Batch("bgr", bev=0.0)
        dome_ribs(R_, cx, 0, LZ + 1.02, 0.535, 8, white, 0.85)
        R_.flush()
        sphere(0.05, (cx, 0, LZ + 1.5), M(GOLD, 0.25, 0.9), sub=2)
        zt = LZ + 1.5
    if c.has(3):
        for s in (-1, 1):
            W = Batch("bgw", bev=0.0)
            wx0, wx1, wy0, wy1 = x1, x1 + 0.55, s * 0.28 - 0.3, s * 0.28 + 0.3
            wy0, wy1 = (0.25, 0.95) if s > 0 else (-0.95, -0.25)
            W.box((wx1 - wx0, wy1 - wy0, 0.4), ((wx0 + wx1) / 2, (wy0 + wy1) / 2, LZ + 0.12), gl)
            for i in range(5):
                y = wy0 + (wy1 - wy0) * i / 4
                beam(W, (wx0, y, LZ + 0.52), (wx1, y, LZ + 0.52), 0.02, white)
                W.box((0.025, 0.025, 0.4), (wx1, y, LZ + 0.12), white)
            W.box((0.04, wy1 - wy0, 0.04), (wx1, (wy0 + wy1) / 2, LZ + 0.5), white)
            W.flush()
            R.gable(wy1 - wy0, wx1 - wx0, 0.2, ((wx0 + wx1) / 2, (wy0 + wy1) / 2, LZ + 0.52), gl, rot=(0, 0, 90))
    if c.fin:
        # pond, flower beds, trees, pergola
        lawn(0.9, 2.6, 0.98, 0.0)
        lawn(1.6, 0.8, -0.5, -1.15)
        wb = Batch("pond", bev=0.0)
        wb.cyl(0.35, 0.03, (1.15, 0.0, LZ), M(WATER, 0.12, emit=0.3), seg=18)
        wb.flush()
        R_ = Batch("pondr", bev=0.0)
        ring_wall(R_, 0.4, 0.35, LZ, 0.05, M("#a8a398", 0.85), seg=18)
        R_.flush()
        for ob in [o for o in __import__("bpy").context.scene.objects if o.name.startswith("pondr")]:
            ob.location = (1.15, 0.0, 0.0)
        CM.flower_bed(1.15, 0.8, 0.5, 0.2, "#ff7aa8", seed=2)
        CM.flower_bed(1.15, -0.8, 0.5, 0.2, "#ffd23a", seed=4)
        for i, (x, y, nme) in enumerate(((-1.2, 1.2, "tree_default"), (-1.2, -1.2, "tree_oak"), (0.95, 1.3, "tree_oak"), (0.95, -1.3, "tree_default"))):
            tree(x, y, nme, 0.85, rot=33 * i)
        for i, (x, y, nme) in enumerate(((1.3, 0.45, "flower_redA"), (1.3, -0.45, "flower_yellowB"), (0.9, 0.3, "flower_purpleA"), (0.9, -0.3, "flower_redC"))):
            nat(nme, x, y, 1.0, rot=20 * i)
        nat("plant_bushLarge", -1.3, 0.0, 1.3)
        bench(1.45, 0.0, 0)
        lamp(1.4, 1.0, 0.5)
        lamp(1.4, -1.0, 0.5)
    Site(c, (x0, x1 + (0.5 if c.has(3) else 0), y0, y1), zt, crane_h=max(1.5, zt + 0.5)).draw()


# ==========================================================================
# 6  Observatory (4 stages)
# ==========================================================================
def observatory(c):
    pad(c, tiles=("#dcdcd2", "#cfcfc4", "#e6e6dc"), seed=8)
    cream, cream_d = M("#f3ead2", 0.7), M("#d8caa5", 0.75)
    white = M("#f6f6f2", 0.55)
    navy = M("#3a4f8a", 0.5, spec=0.6)
    gold = M(GOLD, 0.25, 0.9)
    if c.k == 0:
        b = Batch("fnd")
        b.cyl(0.9, 0.06, (0, 0, LZ), M("#b8b3a6", 0.85), seg=24)
        b.cyl(0.8, 0.05, (0, 0, LZ + 0.06), M("#cdc8bc", 0.85), seg=24)
        rb = M("#b0643a", 0.5, 0.6)
        for i in range(14):
            a = 2 * math.pi * i / 14
            b.cyl(0.011, 0.2, (math.cos(a) * 0.76, math.sin(a) * 0.76, LZ + 0.1), rb, seg=5)
        b.flush()
        Site(c, (-0.8, 0.8, -0.8, 0.8), LZ + 0.5, crane_h=1.4).draw()
        return
    G = Batch("ob", bev=0.01)
    G.cyl(0.95, 0.1, (0, 0, LZ), M("#b9a27a", 0.8), seg=28)
    G.cyl(0.85, 0.55, (0, 0, LZ + 0.1), cream, seg=28)
    G.cyl(0.9, 0.06, (0, 0, LZ + 0.65), cream_d, seg=28)
    top = LZ + 0.71
    if c.has(2):
        G.cyl(0.66, 0.6, (0, 0, top), white, seg=24)
        G.cyl(0.72, 0.05, (0, 0, top + 0.6), cream_d, seg=24)
        top += 0.65
    G.flush()
    steps_b = Batch("obs", bev=0.006)
    steps_x(steps_b, 0.8, 0, 0.5, 3, 0.03, 0.09, LZ, M("#e6d6b2", 0.85))
    plate(steps_b, "+X", 0.83, 0, LZ + 0.1, 0.24, 0.36, 0.03, M("#6f4325", 0.7))
    steps_b.flush()
    W = Wins(glass=GLASS, frame=WHITE, sill=STONE_D, name="obw")
    for a in (-50, -25, 25, 50):
        r = math.radians(a)
        x, y = math.cos(r) * 0.86, math.sin(r) * 0.86
        wb = Batch("obwin", bev=0.0)
        wb.box((0.03, 0.12, 0.26), (x, y, LZ + 0.25), M(GLASS, 0.1, emit=0.25), rot_z=a)
        wb.flush()
    if c.has(2):
        for i in range(10):
            a = math.radians(36 * i + 12)
            wb = Batch("obwin2", bev=0.0)
            wb.box((0.03, 0.1, 0.2), (math.cos(a) * 0.67, math.sin(a) * 0.67, LZ + 0.71 + 0.2), M(GLASS, 0.1, emit=0.25), rot_z=math.degrees(a))
            wb.flush()
    if c.has(3):
        sphere(0.68, (0, 0, top), white, sub=3, scale=(1, 1, 0.92))
        band = Batch("obband", bev=0.0)
        band.cyl(0.69, 0.05, (0, 0, top), gold, seg=24)
        band.cyl(0.66, 0.04, (0, 0, top + 0.2), navy, seg=24)
        band.flush()
        # shutter slit towards the front: a dark strip + frame
        sl = Batch("obsl", bev=0.0)
        pts = []
        for j in range(9):
            t = math.radians(8 + 9 * j)
            pts.append((math.sin(t) * 0.685, math.cos(t) * 0.63 * 1.0))
        for j in range(8):
            (xa, za), (xb, zb) = pts[j], pts[j + 1]
            sl.box((abs(xb - xa) + 0.02, 0.16, 0.02), ((xa + xb) / 2, 0, top + (za + zb) / 2), M("#26335a", 0.5), rot=(0, -math.degrees(math.atan2(zb - za, xb - xa)), 0), center=True)
        sl.flush()
        top += 0.64
    if c.has(4):
        # telescope tube out of the slit + side annex dome + radio dish
        tb = Batch("tel", bev=0.0)
        beam(tb, (0.0, 0, top - 0.2), (0.85, 0, top + 0.35), 0.16, white)
        beam(tb, (0.78, 0, top + 0.3), (0.9, 0, top + 0.39), 0.2, M("#2a3350", 0.4))
        tb.flush()
        A = Batch("ann", bev=0.01)
        A.box((0.7, 0.7, 0.4), (-0.2, 1.15, LZ), cream)
        A.box((0.76, 0.76, 0.05), (-0.2, 1.15, LZ + 0.4), cream_d)
        A.flush()
        sphere(0.3, (-0.2, 1.15, LZ + 0.44), navy, sub=3, scale=(1, 1, 0.9))
        # radio dish on a mast
        ms = Batch("dish", bev=0.0)
        ms.cyl(0.03, 0.4, (-0.2, -1.15, LZ), M("#cfd3d8", 0.4, 0.6), seg=6)
        ms.flush()
        sphere(0.22, (-0.2, -1.15, LZ + 0.55), white, sub=2, scale=(0.45, 1, 1))
        for x, y in ((1.2, 0.9), (1.2, -0.9)):
            lamp(x, y, 0.5)
        top += 0.5
    if c.fin:
        corner_trees(c, spots=[(1.3, 1.3), (1.3, -1.3), (-1.3, -1.3), (-1.3, 0.0)])
        bench(1.3, 0.5, 0)
        flagpole(1.0, -1.1, 0.8, "#3a4f8a")
    Site(c, (-0.85, 0.85, -0.85, 0.85), top, crane_h=max(1.5, top + 0.5)).draw()


# ==========================================================================
# 7  Central station (4 stages)
# ==========================================================================
def central_station(c):
    pad(c, tiles=("#d9d5c8", "#cbc7b8", "#e2dece"), seed=13)
    brick, stone, stone_d = M("#b9684a", 0.8), M(STONE, 0.7), M(STONE_D, 0.75)
    roofm = M("#3f6aa6", 0.6)
    iron = M("#3a3f47", 0.5, 0.4)
    if c.k == 0:
        foundation(0.1, 0.9, -1.1, 1.1)
        T = Batch("trk")
        for tx in (-0.95, -0.6):
            T.box((0.04, 2.8, 0.03), (tx - 0.07, 0, LZ), M("#8a8f96", 0.4, 0.7))
            T.box((0.04, 2.8, 0.03), (tx + 0.07, 0, LZ), M("#8a8f96", 0.4, 0.7))
        T.flush()
        Site(c, (0.1, 0.9, -1.1, 1.1), LZ + 0.5, crane_at=(-1.25, 1.25), crane_h=1.4).draw()
        return
    # tier 1: platforms + two tracks (along Y)
    P = Batch("plat", bev=0.008)
    P.box((0.6, 2.8, 0.12), (-0.2, 0, LZ), M("#cfcabc", 0.85))
    P.box((0.6, 2.8, 0.015), (-0.2, 0, LZ + 0.12), M("#e3dfd0", 0.85))
    P.box((0.03, 2.8, 0.015), (0.08, 0, LZ + 0.12), M("#f2c230", 0.6))
    P.flush()
    T = Batch("trk")
    for tx in (-1.2, -0.85):
        for sy in (-1.35 + 0.08 * i for i in range(35)):
            T.box((0.26, 0.03, 0.02), (tx, sy, LZ), M("#6a5238", 0.9))
        T.box((0.035, 2.85, 0.03), (tx - 0.08, 0, LZ + 0.02), M("#8a8f96", 0.4, 0.7))
        T.box((0.035, 2.85, 0.03), (tx + 0.08, 0, LZ + 0.02), M("#8a8f96", 0.4, 0.7))
    T.flush()
    top = LZ + 0.12
    W = Wins(glass=GLASS, frame=WHITE, sill=STONE_D, name="sw")
    if c.has(2):
        S = Batch("sth", bev=0.012)
        S.box((0.9, 2.2, 0.1), (0.5, 0, LZ), M("#b9a27a", 0.8))
        S.box((0.8, 2.1, 0.78), (0.5, 0, LZ + 0.1), brick)
        S.box((0.88, 2.18, 0.07), (0.5, 0, LZ + 0.88), stone)
        S.box((0.5, 0.8, 0.5), (0.45, 0, LZ + 0.95), brick)
        S.box((0.56, 0.86, 0.05), (0.45, 0, LZ + 1.45), stone)
        S.box((0.08, 0.5, 0.36), (0.94, 0, LZ + 0.1), M("#5a3a20", 0.7))
        S.flush()
        for y in (-0.9, -0.65, -0.4, 0.4, 0.65, 0.9):
            W.one("+X", 0.9, y, LZ + 0.35, 0.12, 0.34, arch=True)
        for y in (-0.2, 0.0, 0.2):
            W.one("+X", 0.7, y, LZ + 1.12, 0.1, 0.18, arch=True)
        top = LZ + 1.0
    if c.has(3):
        # barrel vault over the tracks (glass + iron ribs) and a clock tower on the hall
        rr = 0.62
        pts = []
        for i in range(0, 13):
            a = math.pi * i / 12
            pts.append((-0.95 - math.cos(a) * rr * -1 * 0 + math.cos(a) * rr * 1.0 * -1 + 0.0, 0.0))
        outer = [(-1.025 + math.cos(math.pi * i / 12) * 0.78, 0.5 + math.sin(math.pi * i / 12) * 0.62) for i in range(13)]
        inner = [(-1.025 + math.cos(math.pi * i / 12) * 0.74, 0.5 + math.sin(math.pi * i / 12) * 0.58) for i in range(13)]
        V = Batch("vault", bev=0.0)
        vm = glass_m("#b5e6f0")
        for i in range(6):
            ya = -1.3 + 0.45 * i
            prism(V, outer + list(reversed(inner)), ya, ya + 0.27, vm, axis="y")
        for yy in [-1.3 + 0.45 * i for i in range(7)]:
            for i in range(12):
                a0, a1 = math.pi * i / 12, math.pi * (i + 1) / 12
                beam(V, (-1.025 + math.cos(a0) * 0.78, yy, 0.5 + math.sin(a0) * 0.62), (-1.025 + math.cos(a1) * 0.78, yy, 0.5 + math.sin(a1) * 0.62), 0.03, iron)
        V.flush()
        # clock tower
        K = Batch("stw", bev=0.01)
        K.box((0.42, 0.42, 0.55), (0.45, 0, LZ + 1.45), stone)
        K.box((0.5, 0.5, 0.05), (0.45, 0, LZ + 2.0), stone_d)
        K.flush()
        R.clock(None, (0.67, 0, LZ + 1.74), "+X", 0.16)
        R.clock(None, (0.45, 0.22, LZ + 1.74), "+Y", 0.16)
        R.pyramid(0.56, 0.56, 0.55, (0.45, 0, LZ + 2.05), roofm, top=(0, 0))
        sphere(0.04, (0.45, 0, LZ + 2.62), M(GOLD, 0.25, 0.9), sub=2)
        top = LZ + 2.1
    else:
        if c.has(2):
            R.gable(2.3, 1.0, 0.3, (0.5, 0, LZ + 0.95), roofm, rot=(0, 0, 90))
    if c.has(3):
        R.gable(2.3, 1.0, 0.3, (0.5, 0, LZ + 0.95), roofm, rot=(0, 0, 90))
    W.done()
    if c.has(4):
        # train on the near track
        tr = Batch("train", bev=0.01)
        px = -0.85
        cols = ("#d9402f", "#2f6fd0", "#2f6fd0")
        y = 0.35
        for i, col in enumerate(cols):
            ln = 0.95 if i == 0 else 0.85
            tr.box((0.3, ln, 0.28), (px, y - ln / 2 + (0.0), LZ + 0.05), M(col, 0.5))
            tr.box((0.32, ln - 0.04, 0.03), (px, y - ln / 2, LZ + 0.33), M("#f4f1e8", 0.55))
            tr.box((0.305, ln - 0.15, 0.1), (px, y - ln / 2, LZ + 0.17), M("#bfe8ff", 0.15, emit=0.3))
            y -= ln + 0.05
        tr.box((0.2, 0.3, 0.14), (px, 0.35 - 0.25, LZ + 0.33), M("#2b2d33", 0.5))
        tr.cyl(0.07, 0.3, (px, 0.2, LZ + 0.33), M("#2b2d33", 0.5), seg=10, axis="y")
        tr.box((0.28, 0.02, 0.2), (px, 0.34, LZ + 0.1), M("#f2c230", 0.5))
        tr.flush()
        for yy in (-1.0, 0.0, 1.0):
            lamp(0.12, yy, 0.55)
        flagpole(1.3, 1.15, 0.9, "#d9402f")
    if c.fin:
        tree(1.3, -1.25, "tree_oak", 0.85)
        tree(1.35, 0.1, "tree_default", 0.8)
        bench(1.3, -0.5, 0)
        bench(1.3, 0.6, 0)
    Site(c, (0.05, 0.95, -1.1, 1.1), top, crane_at=(-1.35, 1.3), crane_h=max(1.6, top + 0.5)).draw()


# ==========================================================================
# 8  Science museum (4 stages)
# ==========================================================================
def science_museum(c):
    pad(c, tiles=("#e0e4ea", "#d2d7df", "#eaedf2"), seed=15)
    white, navy = M("#f4f6fa", 0.5), M("#2f4a8a", 0.5, spec=0.7)
    gl = glass_m("#9ad0f2")
    if c.k == 0:
        foundation(-1.0, 0.4, -0.8, 0.8)
        Site(c, (-1.0, 0.4, -0.8, 0.8), LZ + 0.5, crane_h=1.4).draw()
        return
    P = Batch("smp", bev=0.012)
    P.box((2.3, 2.1, 0.12), (-0.1, 0, LZ), M("#c8ccd4", 0.8))
    P.box((1.5, 1.2, 0.04), (0.6, 0, LZ + 0.12), M("#dfe3ea", 0.8))
    P.flush()
    top = LZ + 0.12
    if c.has(2):
        # main glass block with white frame
        G = Batch("smb", bev=0.0)
        bx0, bx1, by0, by1 = -0.95, 0.05, -0.8, 0.8
        G.box((bx1 - bx0, by1 - by0, 0.8), ((bx0 + bx1) / 2, 0, LZ + 0.12), M("#4a76b8", 0.2, spec=0.8, emit=0.15))
        G.flush()
        F = Batch("smf", bev=0.0)
        for i in range(7):
            y = by0 + (by1 - by0) * i / 6
            F.box((0.03, 0.03, 0.8), (bx1 + 0.012, y, LZ + 0.12), white)
        for j in range(4):
            F.box((0.03, by1 - by0, 0.03), (bx1 + 0.012, 0, LZ + 0.12 + 0.265 * j), white)
        for i in range(5):
            x = bx0 + (bx1 - bx0) * i / 4
            F.box((0.03, 0.03, 0.8), (x, by1 + 0.012, LZ + 0.12), white)
        for j in range(4):
            F.box((bx1 - bx0, 0.03, 0.03), ((bx0 + bx1) / 2, by1 + 0.012, LZ + 0.12 + 0.265 * j), white)
        F.box((bx1 - bx0 + 0.1, by1 - by0 + 0.1, 0.06), ((bx0 + bx1) / 2, 0, LZ + 0.92), white)
        F.flush()
        top = LZ + 0.98
    if c.has(3):
        # geodesic dome on the block, ribs + ring
        sphere(0.62, (-0.45, 0, top), gl, sub=3, scale=(1, 1, 0.9))
        Rb = Batch("smr", bev=0.0)
        dome_ribs(Rb, -0.45, 0, top, 0.635, 10, white, 0.9, seg=6, w=0.02)
        for k in (0.25, 0.5, 0.75):
            rr = 0.635 * math.cos(math.asin(k * 0.9))
            for i in range(20):
                a0, a1 = 2 * math.pi * i / 20, 2 * math.pi * (i + 1) / 20
                beam(Rb, (-0.45 + math.cos(a0) * rr, math.sin(a0) * rr, top + 0.635 * 0.9 * k), (-0.45 + math.cos(a1) * rr, math.sin(a1) * rr, top + 0.635 * 0.9 * k), 0.016, white)
        Rb.flush()
        top += 0.6
    if c.has(4):
        # rocket sculpture and atom on the plaza
        rk = Batch("rkt", bev=0.0)
        rk.cyl(0.14, 0.9, (0.85, -0.85, LZ + 0.2), white, seg=14)
        rk.cyl(0.145, 0.06, (0.85, -0.85, LZ + 0.55), M("#d9402f", 0.5), seg=14)
        rk.cyl(0.14, 0.14, (0.85, -0.85, LZ + 1.1), M("#d9402f", 0.5), seg=14, r2=0.0)
        rk.cyl(0.18, 0.06, (0.85, -0.85, LZ + 0.12), M("#3a3f47", 0.5, 0.4), seg=10)
        for a in (0, 90, 180, 270):
            r = math.radians(a)
            beam(rk, (0.85 + math.cos(r) * 0.14, -0.85 + math.sin(r) * 0.14, LZ + 0.5), (0.85 + math.cos(r) * 0.3, -0.85 + math.sin(r) * 0.3, LZ + 0.28), 0.04, M("#d9402f", 0.5))
        rk.cyl(0.05, 0.1, (0.85, -0.85, LZ + 0.1), M("#ffb43a", 0.3, emit=2.0), seg=8, r2=0.0)
        rk.flush()
        Y = M("#ffb43a", 0.3, emit=1.5)
        sphere(0.07, (0.8, 0.95, LZ + 1.05), Y, sub=2)
        for i, rot in enumerate(((75, 0, 0), (75, 0, 60), (75, 0, 120))):
            R.torus(0.3, 0.014, (0.8, 0.95, LZ + 1.05), M("#2f4a8a", 0.4, 0.4), rot=rot, major=24, minor=5)
        cyl(0.025, 0.95, (0.8, 0.95, LZ + 0.12), M("#cfd3d8", 0.4, 0.6), seg=8)
        top += 0.0
    if c.fin:
        corner_trees(c, spots=[(-1.3, 1.3), (-1.3, -1.3)])
        lamp(1.3, 0.2, 0.5)
        lamp(1.3, -0.45, 0.5)
        bench(1.15, 0.4, 0)
    Site(c, (-0.95, 0.05, -0.8, 0.8), top, crane_h=max(1.5, top + 0.5)).draw()


# ==========================================================================
# 9  Sky bridge (4 stages): two towers and a bridge between them
# ==========================================================================
def sky_bridge(c):
    pad(c, tiles=("#dfe2e6", "#d1d5db", "#e8ebef"), seed=17)
    white, gl = M("#f4f6fa", 0.5), glass_m("#8fc8f0")
    steel = M("#9aa3ae", 0.4, 0.6)
    if c.k == 0:
        foundation(-0.35, 0.35, -1.2, -0.6)
        foundation(-0.35, 0.35, 0.6, 1.2)
        Site(c, (-0.4, 0.4, 0.55, 1.25), LZ + 0.4, crane_h=1.4, crane_at=(-1.2, -0.2)).draw()
        return
    ytw = (-0.95, 0.95)
    top = LZ
    h1 = 0.8 if c.k < 2 else (1.9 if c.k < 4 else 2.4)
    for yc in ytw:
        T = Batch("twr", bev=0.012)
        T.box((0.95, 0.95, 0.1), (0, yc, LZ), M("#b9b3a4", 0.8))
        T.box((0.55, 0.55, h1), (0, yc, LZ + 0.1), M("#6d8fc0", 0.2, spec=0.8, emit=0.12))
        n = int(h1 / 0.3)
        for i in range(n + 1):
            T.box((0.6, 0.6, 0.035), (0, yc, LZ + 0.1 + i * 0.3), white)
        for sx in (-1, 1):
            for sy in (-1, 1):
                T.box((0.05, 0.05, h1), (sx * 0.29, yc + sy * 0.29, LZ + 0.1), white)
        if c.has(4):
            T.box((0.5, 0.5, 0.08), (0, yc, LZ + 0.1 + h1), white)
            T.cyl(0.03, 0.55, (0, yc, LZ + 0.18 + h1), steel, seg=8, r2=0.012)
            T.box((0.34, 0.34, 0.1), (0, yc, LZ + 0.18 + h1), M("#e0b13a", 0.4, 0.5))
        T.flush()
    top = LZ + 0.1 + h1 + (0.3 if c.has(4) else 0.0)
    if c.has(3):
        zb = LZ + 1.5
        D = Batch("brd", bev=0.01)
        D.box((0.34, 1.95 - 0.55 + 0.1, 0.12), (0, 0, zb), white)
        D.box((0.3, 1.4, 0.2), (0, 0, zb + 0.12), gl)
        D.box((0.36, 1.45, 0.04), (0, 0, zb + 0.32), white)
        for i in range(8):
            y = -0.7 + 1.4 * i / 7
            D.box((0.32, 0.025, 0.2), (0, y, zb + 0.12), white)
        # glass tube side rails
        D.box((0.02, 1.4, 0.06), (0.18, 0, zb + 0.12), steel)
        D.box((0.02, 1.4, 0.06), (-0.18, 0, zb + 0.12), steel)
        D.flush()
        if c.has(4):
            cab = Batch("cab", bev=0.0)
            for tw in ytw:
                tz = LZ + 0.1 + h1 + 0.55
                for yy in (-0.62, -0.38, -0.14, 0.14, 0.38, 0.62):
                    beam(cab, (0, tw, tz - (0.0)), (0, yy, zb + 0.32), 0.012, steel)
            cab.flush()
            for yy in (-0.35, 0.35):
                pod = Batch("pod", bev=0.0)
                pod.box((0.12, 0.2, 0.1), (0.0, yy, zb - 0.1), M("#d9402f", 0.5))
                pod.flush()
    if c.fin:
        for x, y in ((1.2, -1.2), (1.2, 1.2), (-1.3, 0.0)):
            tree(x, y, "tree_oak", 0.85)
        lamp(1.0, 0.0, 0.5)
        bench(1.2, 0.5, 0)
        bench(1.2, -0.5, 0)
        flagpole(1.3, 0.0, 0.9, "#2f6fd0")
    if not c.fin:
        for yc in ytw:
            from landmark_kit import scaffold
            scaffold(-0.3, 0.3, yc - 0.3, yc + 0.3, LZ + 0.1 + h1 + 0.15)
        from landmark_kit import tower_crane, site_props
        tower_crane(-1.3, 0.0, max(1.7, top + 0.2), jib=2.0, dirn=0.0)
        site_props()


# ==========================================================================
# 10  Solar tower (5 stages): a central tower and rings of heliostats
# ==========================================================================
def _heliostat(b, x, y, mat_f, mat_g, tilt=28.0):
    a = math.degrees(math.atan2(y, x))
    b.box((0.03, 0.03, 0.1), (x, y, LZ), M("#5a626d", 0.5, 0.5))
    b.box((0.22, 0.3, 0.02), (x, y, LZ + 0.1), mat_f, rot_z=a, rot=(0, -tilt, 0))
    b.box((0.19, 0.27, 0.02), (x, y, LZ + 0.112), mat_g, rot_z=a, rot=(0, -tilt, 0))


def solar_tower(c):
    pad(c, tiles=("#e8dfc2", "#dcd1b0", "#f0e8cf"), seed=19)
    if c.k == 0:
        b = Batch("fnd")
        b.cyl(0.55, 0.06, (0, 0, LZ), M("#b8b3a6", 0.85), seg=20)
        b.cyl(0.45, 0.05, (0, 0, LZ + 0.06), M("#cdc8bc", 0.85), seg=20)
        rb = M("#b0643a", 0.5, 0.6)
        for i in range(10):
            a = 2 * math.pi * i / 10
            b.cyl(0.011, 0.2, (math.cos(a) * 0.4, math.sin(a) * 0.4, LZ + 0.1), rb, seg=5)
        b.flush()
        Site(c, (-0.5, 0.5, -0.5, 0.5), LZ + 0.5, crane_h=1.4).draw()
        return
    white, steel = M("#eef0f2", 0.5), M("#9aa3ae", 0.4, 0.6)
    frame, glassm = M("#cfd5dc", 0.4, 0.5), M("#1f3f8a", 0.15, spec=0.9, emit=0.12)
    G = Batch("stw", bev=0.01)
    G.cyl(0.55, 0.14, (0, 0, LZ), M("#b9b3a4", 0.8), seg=24)
    hs = {1: 0.55, 2: 1.2, 3: 1.85, 4: 2.3, 5: 2.3}[c.k]
    G.cyl(0.26, hs, (0, 0, LZ + 0.14), M("#cfd8e4", 0.5, 0.2), seg=18, r2=0.15)
    G.flush()
    top = LZ + 0.14 + hs
    # horizontal bands
    bd = Batch("stb", bev=0.0)
    z = LZ + 0.4
    while z < top - 0.05:
        r = 0.26 - (0.11 * (z - LZ - 0.14) / hs)
        bd.cyl(r + 0.01, 0.05, (0, 0, z), M("#2f4a8a", 0.4, 0.4), seg=18)
        z += 0.45
    bd.flush()
    rings = {1: [(0.95, 8)], 2: [(0.95, 8), (1.2, 12)], 3: [(0.95, 8), (1.2, 12), (1.4, 14)],
             4: [(0.95, 8), (1.2, 12), (1.4, 14)], 5: [(0.95, 8), (1.2, 12), (1.4, 14)]}[c.k]
    H = Batch("hel", bev=0.004)
    for r, n in rings:
        for i in range(n):
            a = 2 * math.pi * (i + (0.5 if r > 1.0 else 0)) / n
            x, y = math.cos(a) * r, math.sin(a) * r
            if max(abs(x), abs(y)) > 1.32:
                continue
            _heliostat(H, x, y, frame, glassm)
    H.flush()
    if c.has(4):
        sp = LZ + 0.14 + hs
        rc = Batch("rcv", bev=0.0)
        rc.cyl(0.2, 0.08, (0, 0, sp), M("#3a3f47", 0.5, 0.4), seg=18, r2=0.14)
        rc.flush()
        sphere(0.3, (0, 0, sp + 0.34), M("#ff8a1a", 0.3, emit=1.3), sub=3)
        R.torus(0.36, 0.022, (0, 0, sp + 0.34), M(GOLD, 0.25, 0.9), rot=(70, 0, 20), major=24, minor=6)
        top = sp + 0.7
    if c.has(5):
        gl = M("#ffd66a", 0.2, emit=3.0)
        Bm = Batch("beams", bev=0.0)
        for a in (20, 110, 200, 290):
            r = math.radians(a)
            beam(Bm, (math.cos(r) * 0.95, math.sin(r) * 0.95, LZ + 0.14), (math.cos(r) * 0.2, math.sin(r) * 0.2, LZ + 0.14 + hs + 0.3), 0.014, gl)
        Bm.flush()
        # solar canopy + trees + lamps
        cp = Batch("cnp", bev=0.006)
        for sx, sy in ((-1.25, 1.3), (-0.7, 1.3)):
            cp.box((0.04, 0.04, 0.3), (sx - 0.18, sy, LZ), steel)
            cp.box((0.04, 0.04, 0.2), (sx + 0.18, sy, LZ), steel)
            cp.box((0.5, 0.3, 0.03), (sx, sy, LZ + 0.24), glassm, rot=(0, 12, 0))
        cp.flush()
        for x, y, nme in ((1.3, 1.3, "tree_oak"), (1.3, -1.3, "tree_default"), (-1.3, -1.3, "tree_oak")):
            tree(x, y, nme, 0.85)
        lamp(1.3, 0.0, 0.5)
        flagpole(0.0, -1.3, 0.9, "#f2b632")
    Site(c, (-0.5, 0.5, -0.5, 0.5), top, crane_h=max(1.6, top + 0.5), crane_at=(-1.3, 1.3)).draw()


# ==========================================================================
# 11  Harbor monument (4 stages)
# ==========================================================================
def harbor_monument(c):
    pad(c, tiles=("#d6d9d3", "#c8ccc4", "#e0e3dc"), seed=21)
    stone, stone_d = M("#e9e4d6", 0.7), M("#cbc4b0", 0.75)
    teal, gold = M("#3a8a9a", 0.45, 0.3), M(GOLD, 0.25, 0.9)
    water = M(WATER, 0.12, emit=0.3)
    if c.k == 0:
        foundation(-0.7, 0.7, -0.7, 0.7)
        Site(c, (-0.7, 0.7, -0.7, 0.7), LZ + 0.5, crane_h=1.4).draw()
        return
    P = Batch("hmp", bev=0.01)
    # pool ring + stepped plinth
    ring_wall(P, 1.35, 1.2, LZ, 0.1, stone_d)
    P.cyl(1.2, 0.03, (0, 0, LZ), water, seg=32)
    P.box((1.5, 1.5, 0.1), (0, 0, LZ), stone_d)
    P.box((1.2, 1.2, 0.1), (0, 0, LZ + 0.1), stone)
    P.box((0.9, 0.9, 0.12), (0, 0, LZ + 0.2), stone_d)
    P.flush()
    top = LZ + 0.32
    if c.has(2):
        # stone column with gold bands
        K = Batch("hmk", bev=0.01)
        K.cyl(0.3, 1.3, (0, 0, top), stone, seg=4, r2=0.2)
        K.flush()
        bands = Batch("hmb", bev=0.0)
        for zz, rr in ((top + 0.25, 0.27), (top + 0.7, 0.24), (top + 1.15, 0.21)):
            bands.cyl(rr * 1.45, 0.05, (0, 0, zz), gold, seg=4)
        bands.flush()
        top += 1.3
    if c.has(3):
        # ship prow with sail on top, reliefs at the plinth
        Pr = Batch("hmpr", bev=0.0)
        Pr.box((0.5, 0.2, 0.06), (0.0, 0, top), teal)
        prism(Pr, [(-0.1, 0.0), (0.1, 0.0), (0.0, 0.3)], -0.25, 0.25, teal)
        Pr.flush()
        pts = [(-0.25, 0), (0.25, 0), (0.0, 0.55)]
        sail = Batch("hms", bev=0.0)
        prism(sail, [(-0.22, 0.08), (0.24, 0.08), (0.0, 0.42)], -0.015, 0.015, M("#fff6e0", 0.6))
        sail.flush()
        for ob in __import__("bpy").context.scene.objects:
            if ob.name.startswith("hms") and ob.location.z == 0.0:
                ob.location = (0.0, 0.0, top)
        cyl(0.016, 0.5, (0, 0, top + 0.06), M("#5a3a20", 0.8), seg=6)
        for sy in (-1, 1):
            rb = Batch("hmr", bev=0.006)
            rb.box((0.5, 0.06, 0.3), (0.0, sy * 0.6, LZ + 0.32), stone)
            rb.box((0.46, 0.065, 0.2), (0.0, sy * 0.6, LZ + 0.37), teal)
            rb.flush()
        top += 0.6
    if c.has(4):
        # golden anchor in front of the column
        A = Batch("anc", bev=0.0)
        ax, ay = 0.95, 0.0
        A.box((0.06, 0.06, 1.0), (ax, ay, LZ + 0.1), gold)
        A.box((0.06, 0.5, 0.06), (ax, ay, LZ + 0.95), gold)
        for sy in (-1, 1):
            pts = [(ax, ay + sy * 0.4 * math.sin(t), LZ + 0.1 + 0.28 * (1 - math.cos(t)) ) for t in [math.pi / 2 * i / 6 for i in range(7)]]
            for j in range(6):
                beam(A, pts[j], pts[j + 1], 0.06, gold)
            beam(A, pts[6], (ax, ay + sy * 0.46, LZ + 0.5), 0.05, gold)
        A.flush()
        R_ = Batch("ancr", bev=0.0)
        R_.cyl(0.001, 0.001, (0, 0, 0), gold)
        R_.flush()
        R.torus(0.1, 0.02, (ax, ay, LZ + 1.15), gold, rot=(90, 0, 0), major=16, minor=6)
        for sx, sy in ((1.15, 1.15), (1.15, -1.15), (-1.15, 1.15), (-1.15, -1.15)):
            lamp(sx, sy, 0.45)
        flagpole(-1.3, 0.0, 1.0, "#2f6fd0")
        bt = group("boat", pos=(-0.9, -0.55, LZ + 0.03), rot=(0, 0, 70), scale=1.2)
        box((0.4, 0.15, 0.06), (0, 0, 0), M("#d9402f", 0.6), parent=bt)
        box((0.1, 0.1, 0.1), (-0.05, 0, 0.06), M("#f4f1e8", 0.5), parent=bt)
        top += 0.0
    if c.fin:
        for x, y in ((1.3, 1.3), (-1.3, 1.3), (1.3, -1.3)):
            tree(x, y, "tree_oak", 0.8)
        bench(1.45, 0.7, 0)
    Site(c, (-0.55, 0.55, -0.55, 0.55), top, crane_h=max(1.6, top + 0.5)).draw()


# ==========================================================================
# 12  Wind garden (4 stages)
# ==========================================================================
def turbine(x, y, h, ang=0.0, blade=0.5, col="#f6f6f2"):
    white = M(col, 0.45)
    b = Batch("wt", bev=0.0)
    b.cyl(0.07 * blade * 2.0, h, (x, y, LZ), white, seg=10, r2=0.035)
    b.box((0.18, 0.1, 0.1), (x, y, LZ + h - 0.03), white)
    b.cyl(0.05, 0.08, (x + 0.1, y, LZ + h + 0.02), M("#d9402f", 0.5), seg=8, axis="x")
    for k in range(3):
        a = math.radians(ang + 120 * k)
        beam(b, (x + 0.12, y, LZ + h + 0.02), (x + 0.12, y + math.cos(a) * blade, LZ + h + 0.02 + math.sin(a) * blade), 0.03, white, w2=0.012)
    b.flush()


def wind_garden(c):
    pad(c, tiles=("#e1e7cf", "#d4dcbd", "#eaf0da"), seed=23)
    if c.k == 0:
        foundation(-0.4, 0.4, -0.4, 0.4)
        Site(c, (-0.4, 0.4, -0.4, 0.4), LZ + 0.5, crane_h=1.4).draw()
        return
    lawn(2.7, 2.7, 0, 0, "#7ccd58")
    # winding path (stone discs)
    for i in range(14):
        a = 0.45 * i
        r = 0.2 + 0.075 * i
        cyl(0.07, 0.02, (math.cos(a) * r, math.sin(a) * r, LZ - 0.004), M("#e6dcc4", 0.9), seg=10)
    top = LZ + 1.2
    turbine(-0.7, -0.7, 1.2, 10, 0.5)
    if c.has(2):
        turbine(-0.8, 0.8, 1.0, 50, 0.45)
        turbine(0.3, -1.05, 0.9, 80, 0.4)
    if c.has(3):
        turbine(0.0, 0.0, 1.9, 30, 0.72)
        top = LZ + 2.7
        for i in range(10):
            a = 2 * math.pi * i / 10
            nat("plant_bush", math.cos(a) * 0.55, math.sin(a) * 0.55, 1.1, rot=30 * i)
    if c.has(4):
        turbine(0.9, 0.8, 0.8, 100, 0.34)
        turbine(0.95, -0.2, 0.7, 20, 0.3)
        for i, (x, y, nme) in enumerate(((1.2, 1.2, "flower_yellowA"), (1.3, 1.0, "flower_yellowB"), (1.1, 1.3, "flower_yellowC"),
                                         (-1.2, 0.3, "flower_redA"), (-1.3, 0.1, "flower_redB"), (-1.2, -0.3, "flower_purpleA"),
                                         (0.5, 1.2, "flower_purpleB"), (0.3, 1.3, "flower_redC"))):
            nat(nme, x, y, 1.2, rot=17 * i)
        pb = Batch("pond", bev=0.0)
        pb.cyl(0.3, 0.03, (-0.2, 1.1, LZ - 0.002), M(WATER, 0.12, emit=0.3), seg=16)
        pb.flush()
    if c.fin:
        tree(1.3, -1.3, "tree_oak", 0.8)
        tree(-1.3, -1.3, "tree_default", 0.8)
        tree(-1.3, 1.3, "tree_oak", 0.8)
        bench(1.3, -0.7, 0)
        lamp(1.3, 0.4, 0.45)
        flagpole(0.9, -1.25, 0.8, "#4aa84a")
    Site(c, (-0.9, 0.9, -0.9, 0.9), top - 1.0, crane_h=max(1.6, top), scaf=False).draw()


# ==========================================================================
# 13  Grand market hall (4 stages)
# ==========================================================================
def grand_market_hall(c):
    pad(c, tiles=("#e2d8bd", "#d6caa9", "#ece3ca"), seed=25)
    brick, stone, stone_d = M("#c0623f", 0.8), M(STONE, 0.7), M(STONE_D, 0.75)
    roofm = M("#4f6f8f", 0.6, spec=0.4)
    W = Wins(glass=GLASS, frame=WHITE, sill=STONE_D, name="mw")
    if c.k == 0:
        foundation(-0.95, 0.35, -1.15, 1.15)
        Site(c, (-0.95, 0.35, -1.15, 1.15), LZ + 0.5, crane_h=1.4).draw()
        return
    x0, x1, y0, y1 = -0.95, 0.35, -1.15, 1.15
    cx = (x0 + x1) / 2
    S = Batch("mh", bev=0.012)
    S.box((x1 - x0 + 0.1, y1 - y0 + 0.1, 0.1), (cx, 0, LZ), M("#b9a27a", 0.8))
    S.box((x1 - x0, y1 - y0, 0.7), (cx, 0, LZ + 0.1), brick)
    S.box((x1 - x0 + 0.06, y1 - y0 + 0.06, 0.06), (cx, 0, LZ + 0.8), stone)
    for i in range(7):
        y = y0 + 0.08 + (y1 - y0 - 0.16) * i / 6
        S.box((0.06, 0.07, 0.7), (x1 + 0.01, y, LZ + 0.1), stone)
    S.flush()
    for y in (-0.8, -0.4, 0.0, 0.4, 0.8):
        W.one("+X", x1, y, LZ + 0.18, 0.2, 0.42, arch=True)
    for x in (-0.7, -0.35, 0.0):
        W.one("+Y", y1, x, LZ + 0.3, 0.14, 0.3, arch=True)
    top = LZ + 0.86
    if c.has(2):
        R.gable(y1 - y0 + 0.12, x1 - x0 + 0.12, 0.5, (cx, 0, top), roofm, rot=(0, 0, 90))
        cl = Batch("clr", bev=0.0)
        cl.box((0.12, y1 - y0 - 0.4, 0.14), (cx, 0, top + 0.38), M(GLASS, 0.1, emit=0.3))
        cl.flush()
        for i in range(5):
            y = -0.8 + 0.4 * i
        top += 0.55
    W.done()
    if c.has(3):
        K = Batch("mht", bev=0.01)
        K.box((0.42, 0.42, 1.0), (0.45, y1 - 0.35, LZ + 0.1), brick)
        K.box((0.5, 0.5, 0.06), (0.45, y1 - 0.35, LZ + 1.1), stone)
        K.box((0.44, 0.44, 0.34), (0.45, y1 - 0.35, LZ + 1.16), stone)
        K.flush()
        R.clock(None, (0.67, y1 - 0.35, LZ + 1.33), "+X", 0.15)
        R.clock(None, (0.45, y1 - 0.13, LZ + 1.33), "+Y", 0.15)
        R.pyramid(0.56, 0.56, 0.5, (0.45, y1 - 0.35, LZ + 1.5), M("#3a8fa0", 0.45), top=(0, 0))
        sphere(0.04, (0.45, y1 - 0.35, LZ + 2.04), M(GOLD, 0.25, 0.9), sub=2)
        # lean-to counters at the front
        L = Batch("mhl", bev=0.006)
        L.box((0.35, 1.5, 0.12), (0.55, -0.35, LZ), M("#9c7a52", 0.85))
        L.flush()
    if c.has(4):
        cols = (("#d9402f", "#fff4e0"), ("#2f8fe0", "#fff4e0"), ("#4aa84a", "#fff4e0"), ("#e8892f", "#fff4e0"))
        goods = (("#e03a3a", "#f0a23a"), ("#4aa84a", "#f0d23a"), ("#f0a23a", "#d9402f"), ("#9b4fd0", "#e03a3a"))
        for i, y in enumerate((-0.95, -0.55, -0.15, 0.25)):
            R.stall(None, (0.62, y, LZ + 0.12), 0.0, cols=cols[i], goods=goods[i], width=0.34, depth=0.4, scale=0.85)
        # bunting
        bn = Batch("bun", bev=0.0)
        for i, y in enumerate([-1.0 + 0.2 * j for j in range(11)]):
            bn.box((0.01, 0.1, 0.1), (0.9, y, LZ + 0.55 - 0.04 * math.sin(math.pi * (i % 2))), M(("#d9402f", "#f2b632", "#2f8fe0", "#4aa84a")[i % 4], 0.7), rot=(45, 0, 0), center=True)
        bn.flush()
    if c.fin:
        tree(1.3, -1.3, "tree_oak", 0.8)
        tree(-1.3, -1.3, "tree_default", 0.8)
        crate = Batch("crt", bev=0.004)
        for i, (x, y) in enumerate(((1.1, 0.5), (1.1, 0.7), (1.1, 0.9))):
            crate.box((0.14, 0.14, 0.12), (x, y, LZ), M("#c98c4a", 0.7))
        crate.flush()
        lamp(1.35, 0.0, 0.5)
        flagpole(1.35, -0.9, 0.9, "#d9402f")
    Site(c, (x0, x1 + 0.3, y0, y1), top, crane_h=max(1.6, top + 0.8)).draw()


# ==========================================================================
# 14  Mayor's hall (5 stages)
# ==========================================================================
def mayors_hall(c):
    pad(c, tiles=("#efe7d4", "#e2d8bf", "#f5efe0"), seed=27)
    marble, marble_d = M("#f8f3e6", 0.55), M("#dccdaa", 0.7)
    roofm, green = M("#8e3b2c", 0.6), M("#4fb6a0", 0.45, spec=0.6)
    gold = M(GOLD, 0.25, 0.9)
    W = Wins(glass=GLASS, frame=WHITE, sill=STONE_D, name="mhw")
    if c.k == 0:
        foundation(-1.0, 0.4, -0.9, 0.9)
        Site(c, (-1.0, 0.4, -0.9, 0.9), LZ + 0.5, crane_h=1.4).draw()
        return
    x0, x1, y0, y1 = -0.9, 0.2, -0.7, 0.7
    S = Batch("mhb", bev=0.012)
    S.box((2.1, 1.8, 0.12), (-0.1, 0, LZ), M("#b9b0a0", 0.8))
    S.box((x1 - x0, y1 - y0, 0.2), ((x0 + x1) / 2, 0, LZ + 0.12), marble_d)
    top = LZ + 0.32
    steps_x(S, 0.55, 0, 0.9, 5, 0.03, 0.09, LZ + 0.12, M("#e6d6b2", 0.85))
    if c.has(2):
        S.box((x1 - x0, y1 - y0, 0.8), ((x0 + x1) / 2, 0, top), marble)
        S.box((x1 - x0 + 0.06, y1 - y0 + 0.06, 0.06), ((x0 + x1) / 2, 0, top + 0.8), marble_d)
        top += 0.86
    if c.has(3):
        S.box((x1 - x0 - 0.2, y1 - y0 - 0.2, 0.45), ((x0 + x1) / 2, 0, top), marble)
        S.box((x1 - x0 - 0.14, y1 - y0 - 0.14, 0.05), ((x0 + x1) / 2, 0, top + 0.45), marble_d)
        top += 0.5
        # portico
        tx = x1 + 0.45
        S.box((tx - x1 + 0.12, 1.0, 0.12), ((x1 + tx) / 2, 0, LZ + 0.12), marble_d)
        column_row(S, "+X", tx - 0.1, [-0.4, -0.24, -0.08, 0.08, 0.24, 0.4], LZ + 0.24, 1.0, 0.04, marble)
        S.box((tx - x1 + 0.1, 1.06, 0.1), ((x1 + tx) / 2, 0, LZ + 1.24), marble_d)
    if c.has(4):
        for s in (-1, 1):
            S.box((0.9, 0.7, 0.8), (-0.35, s * 1.0, LZ + 0.12), marble)
            S.box((0.96, 0.76, 0.06), (-0.35, s * 1.0, LZ + 0.92), marble_d)
            S.box((0.04, 0.4, 0.04), (0.14, s * 1.0, LZ + 0.5), gold)
    S.flush()
    if c.has(3):
        tx = x1 + 0.45
        tri_prism(tx - x1 + 0.18, 1.12, 0.3, ((x1 + tx) / 2, 0, LZ + 1.34), marble)
        tri_prism(0.03, 0.9, 0.22, (tx + 0.06, 0, LZ + 1.36), M("#4a76b8", 0.5))
        sphere(0.06, (tx + 0.08, 0, LZ + 1.46), gold, sub=2)
        R.gable(x1 - x0 - 0.1, y1 - y0 - 0.1, 0.3, ((x0 + x1) / 2, 0, top), roofm, rot=(0, 0, 0))
    elif c.has(2):
        R.gable(x1 - x0 + 0.1, y1 - y0 + 0.1, 0.3, ((x0 + x1) / 2, 0, top), roofm, rot=(0, 0, 0))
    if c.has(4):
        for s in (-1, 1):
            R.gable(1.0, 0.8, 0.26, (-0.35, s * 1.0, LZ + 0.98), roofm, rot=(0, 0, 0))
        for s in (-1, 1):
            W.one("+X", 0.1, s * 1.0, LZ + 0.35, 0.14, 0.3, arch=True)
    for y in (-0.5, -0.25, 0.25, 0.5):
        if c.has(2):
            W.one("+X", x1, y, LZ + 0.55, 0.12, 0.3, arch=True)
    for x in (-0.7, -0.45, -0.2, 0.0):
        if c.has(2):
            W.one("+Y", y1, x, LZ + 0.55, 0.12, 0.3, arch=True)
    if c.has(3):
        for x in (-0.6, -0.3, 0.0):
            W.one("+Y", y1 - 0.1, x, LZ + 1.0 + 0.0 + 0.2, 0.12, 0.22, arch=True)
    W.done()
    if c.has(5):
        # drum + verdigris dome + gold lantern, clock face on the front
        Dm = Batch("mhd", bev=0.01)
        cx = -0.35
        zt = top + 0.3
        Dm.cyl(0.42, 0.34, (cx, 0, zt), marble, seg=16)
        for i in range(12):
            a = 2 * math.pi * i / 12
            Dm.cyl(0.025, 0.3, (cx + math.cos(a) * 0.4, math.sin(a) * 0.4, zt + 0.02), marble_d, seg=6)
        Dm.cyl(0.46, 0.05, (cx, 0, zt + 0.34), marble_d, seg=16)
        Dm.flush()
        sphere(0.44, (cx, 0, zt + 0.37), green, sub=3, scale=(1, 1, 1.0))
        cyl(0.07, 0.16, (cx, 0, zt + 0.8), gold, seg=8)
        sphere(0.07, (cx, 0, zt + 0.96), gold, sub=2)
        cyl(0.012, 0.3, (cx, 0, zt + 1.0), M("#cfd3d8", 0.4, 0.6), seg=6)
        top = zt + 1.0
        # red carpet + fountain + flagpoles
        cp = Batch("rcp", bev=0.0)
        cp.box((0.5, 0.3, 0.012), (0.95, 0, LZ - 0.003), M("#c0392b", 0.8))
        cp.box((0.04, 0.3, 0.012), (0.76, 0, LZ + 0.001), M("#c0392b", 0.8))
        cp.flush()
        for s in (-1, 1):
            flagpole(1.15, s * 0.55, 1.0, "#2f6fd0")
            lawn(0.5, 0.7, 1.1, s * 1.05)
            tree(1.15, s * 1.15, "tree_oak" if s > 0 else "tree_default", 0.8)
        lamp(1.3, 0.3, 0.5)
        lamp(1.3, -0.3, 0.5)
    Site(c, (x0, x1 + (0.45 if c.has(3) else 0.0), y0 - (0.5 if c.has(4) else 0), y1 + (0.5 if c.has(4) else 0)), top, crane_h=max(1.6, top + 0.6)).draw()


# ==========================================================================
# 15  Star plaza (3 stages)
# ==========================================================================
def star_plaza(c):
    pad(c, tiles=("#e4e6ef", "#d6d9e6", "#edeff7"), seed=29)
    gold, stone, stone_d = M(GOLD, 0.25, 0.9), M(STONE, 0.7), M(STONE_D, 0.75)
    navy = M("#3a4f8a", 0.5, spec=0.5)
    if c.k == 0:
        # roped off dirt circle with survey stakes
        b = Batch("pit")
        b.cyl(1.2, 0.03, (0, 0, LZ), M("#a27445", 0.95), seg=32)
        ring_wall(b, 1.25, 1.2, LZ, 0.06, M("#bdb7a8", 0.85))
        b.flush()
        Site(c, (-0.5, 0.5, -0.5, 0.5), LZ + 0.4, crane_h=1.3, scaf=False).draw()
        return
    P = Batch("spp", bev=0.0)
    P.cyl(1.3, 0.03, (0, 0, LZ), M("#f3ecda", 0.8), seg=40)
    ring_wall(P, 1.3, 1.22, LZ, 0.05, gold)
    P.flush()
    S = Batch("spst", bev=0.0)
    flat_poly(S, star_pts(1.1, 0.5, 5, 90), LZ + 0.03, 0.015, navy)
    flat_poly(S, star_pts(0.8, 0.36, 5, 90), LZ + 0.045, 0.012, M("#f2c14e", 0.4, 0.5))
    S.flush()
    top = LZ + 0.06
    if c.has(2):
        B = Batch("spb", bev=0.01)
        B.box((0.6, 0.6, 0.1), (0, 0, LZ + 0.06), stone_d)
        B.box((0.44, 0.44, 0.45), (0, 0, LZ + 0.16), stone)
        B.box((0.52, 0.52, 0.05), (0, 0, LZ + 0.61), stone_d)
        B.flush()
        for i in range(5):
            a = math.radians(90 + 72 * i)
            x, y = math.cos(a) * 1.0, math.sin(a) * 1.0
            lamp(x, y, 0.55)
            pl = Batch("pl", bev=0.006)
            pl.box((0.2, 0.2, 0.12), (math.cos(a) * 1.18, math.sin(a) * 1.18, LZ), M("#b8643c", 0.8))
            pl.flush()
            sphere(0.1, (math.cos(a) * 1.18, math.sin(a) * 1.18, LZ + 0.2), M("#3fae4a", 0.9), sub=2)
        top = LZ + 0.66
    if c.has(3):
        Cl = Batch("spc", bev=0.0)
        Cl.cyl(0.09, 1.0, (0, 0, LZ + 0.66), M("#cfd3d8", 0.4, 0.6), seg=10, r2=0.06)
        Cl.flush()
        st = Batch("bigstar", bev=0.0)
        prism(st, [(p[0], p[1] + LZ + 1.95) for p in star_pts(0.62, 0.28, 5, 90)], -0.05, 0.05, gold)
        st.flush()
        prism_c = Batch("bigstar2", bev=0.0)
        prism(prism_c, [(p[0], p[1] + LZ + 1.95) for p in star_pts(0.42, 0.19, 5, 90)], 0.05, 0.075, M("#fff0b0", 0.3, emit=0.6), axis="x")
        prism_c.flush()
        top = LZ + 2.6
        for i in range(5):
            a = math.radians(90 + 72 * i + 36)
            x, y = math.cos(a) * 1.15, math.sin(a) * 1.15
            Bn = Batch("ban", bev=0.0)
            Bn.cyl(0.012, 0.8, (x, y, LZ), M("#cfd3d8", 0.4, 0.6), seg=6)
            Bn.box((0.02, 0.16, 0.26), (x, y + 0.09, LZ + 0.5), navy)
            Bn.flush()
    if c.fin:
        for x, y, nme in ((1.3, 1.3, "tree_oak"), (-1.3, 1.3, "tree_default"), (1.3, -1.3, "tree_default"), (-1.3, -1.3, "tree_oak")):
            tree(x, y, nme, 0.8)
        bench(1.35, 0.0, 0)
        bench(-1.35, 0.0, 180)
    Site(c, (-0.4, 0.4, -0.4, 0.4), top, crane_h=max(1.6, top + 0.3), scaf=False).draw()


# ==========================================================================
# 16  Eternal arch (5 stages)
# ==========================================================================
def eternal_arch(c):
    pad(c, tiles=("#e6e0cf", "#d8d1bc", "#efe9d9"), seed=31)
    stone, stone_d = M("#efe7d2", 0.7), M("#d4c8a8", 0.75)
    gold = M(GOLD, 0.25, 0.9)
    navy = M("#2f4a8a", 0.5)
    if c.k == 0:
        foundation(-0.7, 0.7, -1.0, 1.0)
        Site(c, (-0.7, 0.7, -1.0, 1.0), LZ + 0.5, crane_h=1.4).draw()
        return
    P = Batch("eap", bev=0.012)
    P.box((2.3, 2.5, 0.1), (0, 0, LZ), M("#b9b0a0", 0.8))
    P.box((2.0, 2.2, 0.1), (0, 0, LZ + 0.1), stone_d)
    P.flush()
    base = LZ + 0.2
    top = base
    A = Batch("ea", bev=0.01)
    if c.has(2):
        # lower arch block: two pillars with a round opening
        pr = arch_profile(1.9, 1.2, 1.0, 1.05, 14)
        prism(A, [(p[0], p[1] + base) for p in pr], -0.4, 0.4, stone)
        top = base + 1.2
        # dark inside
        A.box((0.2, 0.78, 0.02), (0, 0, base), M("#cdbf9c", 0.9))
    if c.has(3):
        A.box((0.9, 1.98, 0.12), (0, 0, top), stone_d)
        A.box((0.76, 1.8, 0.5), (0, 0, top + 0.12), stone)
        A.box((0.9, 1.96, 0.07), (0, 0, top + 0.62), stone_d)
        top += 0.7
    if c.has(4):
        # reliefs: gold frieze + blue panels, front columns on the pillars
        A.box((0.03, 1.5, 0.12), (0.39, 0, top - 0.4), gold)
        A.box((0.7, 0.03, 0.12), (0, 0.91, top - 0.4), gold)
    A.flush()
    if c.has(4):
        cs = Batch("eac", bev=0.0)
        for y in (-0.8, 0.8):
            column_row(cs, "+X", 0.47, [y - 0.1, y + 0.1], LZ + 0.2, 1.0, 0.045, stone)
        cs.flush()
        rl = Batch("ear", bev=0.0)
        for i in range(5):
            y = -0.7 + 0.35 * i
            rl.box((0.035, 0.22, 0.14), (0.39, y, base + 1.3), navy)
            rl.box((0.04, 0.12, 0.08), (0.39, y, base + 1.33), M("#f2c14e", 0.4, 0.5))
        rl.flush()
    W = None
    if c.has(5):
        # chariot sculpture on top + eternal flame bowl under the arch
        sc = Batch("eas", bev=0.008)
        sc.box((0.5, 0.7, 0.08), (0, 0, top), stone_d)
        sc.box((0.3, 0.4, 0.14), (-0.05, 0, top + 0.08), gold)
        sc.box((0.04, 0.4, 0.2), (-0.2, 0, top + 0.08), gold)
        for i in range(4):
            y = -0.27 + 0.18 * i
            sc.box((0.1, 0.07, 0.12), (0.22, y, top + 0.1), gold)
            sc.box((0.05, 0.05, 0.12), (0.3, y, top + 0.2), gold, rot=(0, 25, 0), center=False)
        sc.flush()
        for i in range(4):
            y = -0.27 + 0.18 * i
            sphere(0.045, (0.34, y, top + 0.34), gold, sub=1)
        sphere(0.07, (-0.05, 0, top + 0.42), gold, sub=2)
        top += 0.45
        bw = Batch("flame", bev=0.0)
        bw.cyl(0.17, 0.12, (0, 0, base), gold, seg=12, r2=0.1)
        bw.cyl(0.1, 0.28, (0, 0, base + 0.12), M("#ff7a1a", 0.3, emit=3.0), seg=8, r2=0.0)
        bw.cyl(0.05, 0.2, (0, 0, base + 0.14), M("#ffe27a", 0.3, emit=4.0), seg=8, r2=0.0)
        bw.flush()
        for x, y in ((1.25, 1.2), (1.25, -1.2)):
            flagpole(x, y, 1.1, "#d9402f")
        for y in (-0.5, 0.5):
            lamp(1.05, y, 0.5)
        for x, y, nme in ((-1.25, 1.2, "tree_oak"), (-1.25, -1.2, "tree_default")):
            tree(x, y, nme, 0.85)
    steps = Batch("east", bev=0.006)
    steps_x(steps, 0.55, 0, 0.9, 3, 0.03, 0.09, LZ + 0.2, M("#e6d6b2", 0.85)) if c.has(2) else None
    steps.flush()
    Site(c, (-0.45, 0.45, -1.0, 1.0), top, crane_h=max(1.6, top + 0.6)).draw()


BUILDERS = {
    "botanical_garden": botanical_garden,
    "observatory": observatory,
    "central_station": central_station,
    "science_museum": science_museum,
    "sky_bridge": sky_bridge,
    "solar_tower": solar_tower,
    "harbor_monument": harbor_monument,
    "wind_garden": wind_garden,
    "grand_market_hall": grand_market_hall,
    "mayors_hall": mayors_hall,
    "star_plaza": star_plaza,
    "eternal_arch": eternal_arch,
}
