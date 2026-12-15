"""Rework R8 landmark builders, part 1 (ids and stage counts follow assets/config/landmarks.json).

Each builder takes a Ctx (k finished stages of N) and draws the whole sprite: pad, the parts of tier <= k, and the construction
site while k < N.  See tools/landmark_kit.py for the conventions.  Part 2 (landmark_models2.py) holds the other landmarks.
"""
import math

import render_sprites as R
from render_sprites import M, box, cyl, cone, sphere, group
import models_new as MN
from models_new import Batch, Wins, plate, column_row, steps_x, tri_prism
import city_models as CM
from landmark_kit import *  # noqa: F401,F403
from landmark_kit import Ctx, Site, LZ, Z, GOLD, GOLD_D, STONE, STONE_D, BRICK, SLATE, COPPER, WHITE, GLASS, WATER, WOOD


# ==========================================================================
# 1  Town clock tower (3 stages)
# ==========================================================================
def town_clock_tower(c):
    pad(c, tiles=("#e8dcc0", "#ddcfae", "#f0e6cc"), seed=2)
    brick, stone, stone_d = M(BRICK, 0.8), M(STONE, 0.7), M(STONE_D, 0.75)
    roofm, copper, gold = M("#3a8fa0", 0.45, spec=0.6), M(COPPER, 0.45, spec=0.6), M(GOLD, 0.25, 0.9)
    W = Wins(glass=GLASS, frame=WHITE, sill=STONE_D, name="ct")
    top = LZ
    if c.k == 0:
        foundation(-0.6, 0.6, -0.6, 0.6)
        Site(c, (-0.6, 0.6, -0.6, 0.6), LZ + 0.5, crane_h=1.5).draw()
        return
    S = Batch("ct", bev=0.012)
    # tier 1: podium + brick shaft (lower)
    S.box((1.5, 1.5, 0.1), (0, 0, LZ), M("#b9a27a", 0.8))
    S.box((1.2, 1.2, 0.1), (0, 0, LZ + 0.1), stone_d)
    S.box((0.8, 0.8, 1.0), (0, 0, LZ + 0.2), brick)
    for z in (LZ + 0.55, LZ + 1.0):
        S.box((0.86, 0.86, 0.045), (0, 0, z), stone)
    top = LZ + 1.2
    steps_x(S, 0.6, 0, 0.6, 3, 0.033, 0.09, LZ, M("#e6d6b2", 0.85))
    plate(S, "+X", 0.4, 0, LZ + 0.2, 0.26, 0.4, 0.03, M("#6f4325", 0.7))
    if c.has(2):
        S.box((0.8, 0.8, 0.95), (0, 0, top), brick)
        S.box((0.88, 0.88, 0.07), (0, 0, top + 0.95), stone)
        S.box((0.86, 0.86, 0.05), (0, 0, top + 0.5), stone)
        top += 1.02
        # clock stage
        S.box((0.9, 0.9, 0.62), (0, 0, top), stone)
        S.box((1.0, 1.0, 0.07), (0, 0, top + 0.62), stone_d)
        top += 0.69
    S.flush()
    for z in (LZ + 0.75,):
        W.one("+X", 0.4, 0.0, z, 0.12, 0.2, arch=True)
        W.one("+Y", 0.4, 0.0, z, 0.12, 0.2, arch=True)
    if c.has(2):
        z2 = LZ + 1.2
        for f in ("+X", "+Y"):
            W.one(f, 0.4, 0.0, z2 + 0.25, 0.12, 0.28, arch=True)
        zc = top - 0.69 + 0.31
        R.clock(None, (0.45, 0, zc), "+X", 0.27)
        R.clock(None, (0, 0.45, zc), "+Y", 0.27)
    W.done()
    if c.has(3):
        # belfry arches + pyramid roof + spire
        G = Batch("ctg", bev=0.01)
        for sx, sy in ((-0.38, -0.38), (0.38, -0.38), (0.38, 0.38), (-0.38, 0.38)):
            G.box((0.1, 0.1, 0.1), (sx, sy, top), stone_d)
            G.cyl(0.025, 0.0, (sx, sy, top), gold, seg=4)
        G.flush()
        R.pyramid(1.1, 1.1, 0.95, (0, 0, top), roofm, top=(0, 0))
        for sx, sy in ((-0.5, -0.5), (0.5, -0.5), (0.5, 0.5), (-0.5, 0.5)):
            R.pyramid(0.14, 0.14, 0.26, (sx, sy, top + 0.0), copper, top=(0, 0))
        cyl(0.018, 0.5, (0, 0, top + 0.9), gold, seg=8)
        sphere(0.06, (0, 0, top + 1.42), gold, sub=2)
        R.flag(None, (0.0, 0.0, top + 1.5), 0.3, "#d9402f")
    if c.fin:
        for s in (-1, 1):
            lamp(1.1, s * 0.75)
            bench(1.2, s * 0.35, 0)
        corner_trees(c)
        flagpole(1.3, 0.0, 0.9, "#2f6fd0")
    Site(c, (-0.45, 0.45, -0.45, 0.45), top, crane_h=max(1.5, top + 0.5)).draw()


# ==========================================================================
# 2  Grand fountain (3 stages)
# ==========================================================================
def grand_fountain(c):
    pad(c, tiles=("#e6e0cf", "#d8d2bf", "#efe9d8"), seed=6)
    stone, stone_d = M(STONE, 0.7), M(STONE_D, 0.75)
    water = M(WATER, 0.12, emit=0.35, spec=0.9)
    if c.k == 0:
        # a round dry pit with a ring of kerb stones, pipes sticking out
        b = Batch("pit")
        ring_wall(b, 1.15, 1.0, LZ, 0.08, M("#bdb7a8", 0.85))
        b.cyl(0.98, 0.03, (0, 0, LZ), M("#a27445", 0.95), seg=28)
        b.cyl(0.05, 0.3, (0, 0, LZ), M("#7e8794", 0.4, 0.6), seg=10)
        b.flush()
        Site(c, (-1.0, 1.0, -1.0, 1.0), LZ + 0.5, crane_h=1.3).draw()
        return
    B = Batch("fnt", bev=0.01)
    # basin 1
    ring_wall(B, 1.25, 1.1, LZ, 0.28, stone)
    ring_wall(B, 1.32, 1.25, LZ + 0.28, 0.04, stone_d)
    B.cyl(1.12, 0.2, (0, 0, LZ), stone_d, seg=32)
    B.flush()
    B2 = Batch("fw", bev=0.0)
    B2.cyl(1.1, 0.0, (0, 0, LZ + 0.22), water, seg=32)
    B2.cyl(1.1, 0.02, (0, 0, LZ + 0.2), water, seg=32)
    B2.flush()
    top = LZ + 0.22
    if c.has(2):
        P = Batch("fp", bev=0.01)
        P.cyl(0.2, 0.45, (0, 0, top), stone, seg=16, r2=0.14)
        P.cyl(0.62, 0.08, (0, 0, top + 0.4), stone_d, seg=24)
        ring_wall(P, 0.62, 0.54, top + 0.48, 0.13, stone)
        P.flush()
        W2 = Batch("fw2")
        W2.cyl(0.55, 0.03, (0, 0, top + 0.5), water, seg=24)
        W2.flush()
        top += 0.55
    if c.has(3):
        P = Batch("fp3", bev=0.01)
        P.cyl(0.12, 0.55, (0, 0, top), stone, seg=14, r2=0.09)
        P.cyl(0.32, 0.06, (0, 0, top + 0.5), stone_d, seg=20)
        ring_wall(P, 0.32, 0.26, top + 0.55, 0.1, stone)
        P.flush()
        gold = M(GOLD, 0.25, 0.9)
        sphere(0.09, (0, 0, top + 0.85), gold, sub=2)
        cone(0.05, 0.22, (0, 0, top + 0.9), gold, seg=8)
        # water jets: arching drops
        jet = M("#bfe8ff", 0.1, emit=0.8)
        for i in range(8):
            a = math.radians(45 * i)
            for t in (0.0, 0.35, 0.7, 1.0):
                r = 0.1 + t * 0.4
                zz = top + 0.55 + 0.5 * math.sin(math.pi * t * 0.9) - 0.0
                sphere(0.028, (math.cos(a) * r, math.sin(a) * r, zz), jet, sub=1)
        for i in range(8):
            a = math.radians(45 * i + 22)
            for t in (0.3, 0.7):
                r = 0.65 + t * 0.35
                zz = LZ + 0.78 - 0.15 * t + 0.25 * math.sin(math.pi * t)
                sphere(0.03, (math.cos(a) * r * 0.9, math.sin(a) * r * 0.9, zz - 0.2), jet, sub=1)
        top += 1.0
    if c.fin:
        for sx, sy in ((1.3, 1.3), (-1.3, 1.3), (1.3, -1.3), (-1.3, -1.3)):
            tree(sx, sy, "tree_oak", 0.8, rot=sx * 20)
        for a in (0, 90, 180, 270):
            r = math.radians(a + 45)
            lamp(math.cos(r) * 1.45, math.sin(r) * 1.45, 0.5)
        for s in (-1, 1):
            bench(1.4 * 1.0, s * 0.5, 0)
            bench(-1.4, s * 0.5, 180)
        CM.flower_bed(-0.6, 1.4, 0.7, 0.22, "#ff7aa8", seed=3)
        CM.flower_bed(0.6, -1.4, 0.7, 0.22, "#ffd23a", seed=5)
    Site(c, (-0.5, 0.5, -0.5, 0.5), top, crane_h=1.4, scaf=c.k >= 2).draw()


# ==========================================================================
# 3  Lighthouse (4 stages)
# ==========================================================================
def lighthouse(c):
    pad(c, tiles=("#d9d3c0", "#cbc5b1", "#e3ddca"), seed=9)
    white, red = M("#f7f3ea", 0.6), M("#d9402f", 0.55)
    rock = M("#8e8a82", 0.9)
    # sea patch at the back (-X) and a quay
    wb = Batch("sea")
    wb.box((1.0, 2.9, 0.03), (-1.0, 0, LZ), M(WATER, 0.15, emit=0.25))
    wb.box((0.06, 2.9, 0.06), (-0.5, 0, LZ), M("#8f8a80", 0.85))
    wb.flush()
    if c.k == 0:
        foundation(-0.45, 0.45, -0.45, 0.45)
        Site(c, (-0.45, 0.45, -0.45, 0.45), LZ + 0.5, crane_h=1.4).draw()
        return
    # rocks (tier 1) around the base
    for i, (x, y, n, s) in enumerate(((0.0, 0.0, "rock_largeA", 1.6), (0.5, 0.45, "rock_largeC", 1.0), (-0.45, 0.4, "rock_largeB", 1.1),
                                       (0.45, -0.5, "rock_largeD", 0.9), (-0.5, -0.45, "rock_largeF", 1.0))):
        nat(n, x, y, s, rot=40 * i)
    G = Batch("lh", bev=0.01)
    G.cyl(0.62, 0.22, (0, 0, LZ + 0.12), M("#b9b4a8", 0.85), seg=18)
    top = LZ + 0.34
    G.cyl(0.46, 0.8, (0, 0, top), white, seg=20, r2=0.40)
    top += 0.8
    if c.has(2):
        G.cyl(0.40, 0.55, (0, 0, top), red, seg=20, r2=0.35)
        top += 0.55
        G.cyl(0.35, 0.55, (0, 0, top), white, seg=20, r2=0.31)
        top += 0.55
    if c.has(3):
        G.cyl(0.31, 0.5, (0, 0, top), red, seg=20, r2=0.28)
        top += 0.5
        G.cyl(0.28, 0.4, (0, 0, top), white, seg=20, r2=0.26)
        top += 0.4
        G.cyl(0.42, 0.06, (0, 0, top), M("#3a3f47", 0.5, 0.4), seg=20)
        top += 0.06
    G.flush()
    # keeper house (tier 1) in front
    H = Batch("lhh", bev=0.01)
    H.box((0.6, 0.5, 0.32), (0.95, 0.35, LZ), white)
    H.box((0.62, 0.52, 0.04), (0.95, 0.35, LZ + 0.32), M("#e7e2d5", 0.7))
    H.flush()
    R.gable(0.7, 0.62, 0.2, (0.95, 0.35, LZ + 0.36), M("#c8453a", 0.6), rot=(0, 0, 90))
    W = Wins(glass=GLASS, frame=WHITE, name="lhw")
    W.one("+X", 1.25, 0.35, LZ + 0.12, 0.1, 0.12)
    W.one("+Y", 0.6, 0.95, LZ + 0.12, 0.1, 0.12)
    W.done()
    # tower windows
    if c.has(3):
        W = Wins(glass=GLASS, frame=WHITE, name="lhw2")
        W.one("+X", 0.37, 0.0, LZ + 0.7, 0.07, 0.12, cross=False)
        W.done()
    if c.has(4):
        # gallery + lantern + roof + rail
        G = Batch("lhl", bev=0.008)
        G.cyl(0.40, 0.05, (0, 0, top), M("#3a3f47", 0.5, 0.4), seg=20)
        for i in range(12):
            a = math.radians(30 * i)
            G.cyl(0.01, 0.12, (math.cos(a) * 0.38, math.sin(a) * 0.38, top + 0.05), M("#3a3f47", 0.5, 0.4), seg=4)
        G.cyl(0.39, 0.012, (0, 0, top + 0.16), M("#3a3f47", 0.5, 0.4), seg=20)
        G.cyl(0.24, 0.34, (0, 0, top + 0.05), M("#ffe27a", 0.2, emit=2.4), seg=14)
        for i in range(8):
            a = math.radians(45 * i)
            G.box((0.02, 0.02, 0.34), (math.cos(a) * 0.245, math.sin(a) * 0.245, top + 0.05), M("#3a3f47", 0.5, 0.4))
        G.cyl(0.3, 0.05, (0, 0, top + 0.39), red, seg=16)
        G.cyl(0.28, 0.2, (0, 0, top + 0.44), red, seg=16, r2=0.04)
        G.flush()
        sphere(0.045, (0, 0, top + 0.66), M(GOLD, 0.25, 0.9), sub=2)
        # light beams (soft emissive cones are not used: they would be hard edged), a glint instead
        R.flag(None, (0.5, -0.85, LZ), 0.6, "#d9402f")
        top += 0.7
    if c.fin:
        # pier with a boat on the sea side
        P = Batch("pier", bev=0.0)
        P.box((0.9, 0.18, 0.05), (-0.6, -0.9, LZ + 0.02), M("#a97a48", 0.9))
        P.flush()
        R.cyl(0.03, 0.2, (-1.0, -0.9, LZ), M("#2f3540", 0.5), seg=8)
        g = group("boat", pos=(-1.0, -0.45, LZ + 0.02), rot=(0, 0, 90), scale=1.5)
        box((0.5, 0.18, 0.07), (0, 0, 0), M("#d9402f", 0.6), parent=g)
        box((0.14, 0.12, 0.1), (-0.1, 0, 0.09), M("#f4f1e8", 0.5), parent=g)
        for x, y in ((1.2, 1.2), (-1.2, 1.3)):
            tree(x, y, "tree_oak", 0.8)
        lamp(1.3, -0.3, 0.5)
    Site(c, (-0.5, 0.5, -0.5, 0.5), top, crane_h=max(1.5, top + 0.3)).draw()


# ==========================================================================
# 4  Old library (4 stages)
# ==========================================================================
def old_library(c):
    pad(c, tiles=("#e9dfc6", "#dccfb0", "#f1e8d2"), seed=11)
    stone, stone_d = M(STONE, 0.7), M(STONE_D, 0.75)
    brick, roofm = M("#b9684a", 0.8), M("#2f6aa6", 0.6, spec=0.45)
    gold = M(GOLD, 0.25, 0.9)
    W = Wins(glass=GLASS, frame=WHITE, sill=STONE_D, name="lw")
    if c.k == 0:
        foundation(-1.0, 0.5, -0.85, 0.85)
        Site(c, (-1.0, 0.5, -0.85, 0.85), LZ + 0.5, crane_h=1.4).draw()
        return
    x0, x1, y0, y1 = -1.05, 0.35, -0.8, 0.8
    S = Batch("lib", bev=0.012)
    S.box((x1 - x0 + 0.1, y1 - y0 + 0.1, 0.1), ((x0 + x1) / 2, 0, LZ), M("#b9a27a", 0.8))
    S.box((x1 - x0, y1 - y0, 0.85), ((x0 + x1) / 2, 0, LZ + 0.1), brick)
    S.box((x1 - x0 + 0.06, y1 - y0 + 0.06, 0.07), ((x0 + x1) / 2, 0, LZ + 0.95), stone)
    top = LZ + 1.02
    if c.has(2):
        tx = x1 + 0.42
        S.box((tx - x1 + 0.12, 0.98, 0.1), ((x1 + tx) / 2, 0, LZ), M("#b9a27a", 0.8))
        column_row(S, "+X", tx - 0.1, [-0.38, -0.19, 0.0, 0.19, 0.38], LZ + 0.1, 0.8, 0.045, stone)
        S.box((tx - x1 + 0.1, 1.04, 0.1), ((x1 + tx) / 2, 0, LZ + 0.9), stone_d)
        steps_x(S, tx - 0.05, 0, 0.9, 4, 0.025, 0.08, LZ, M("#e6d6b2", 0.85))
        S.box((0.04, 0.34, 0.5), (x1 + 0.03, 0, LZ + 0.1), M("#5a3a20", 0.7))
    if c.has(3):
        # reading hall floor on top + wings
        S.box((x1 - x0 - 0.5, y1 - y0 - 0.4, 0.5), ((x0 + x1) / 2 - 0.05, 0, top), stone)
        S.box((x1 - x0 - 0.44, y1 - y0 - 0.34, 0.05), ((x0 + x1) / 2 - 0.05, 0, top + 0.5), stone_d)
        for s in (-1, 1):
            S.box((0.9, 0.55, 0.62), (-0.1, s * (y1 + 0.28), LZ + 0.1), brick)
            S.box((0.96, 0.6, 0.06), (-0.1, s * (y1 + 0.28), LZ + 0.72), stone)
    S.flush()
    if c.has(3):
        for s in (-1, 1):
            R.gable(1.0, 0.7, 0.25, (-0.1, s * (y1 + 0.28), LZ + 0.78), roofm, rot=(0, 0, 0))
        R.gable(x1 - x0 - 0.4, y1 - y0 - 0.3, 0.3, ((x0 + x1) / 2 - 0.05, 0, top + 0.55), roofm, rot=(0, 0, 0))
        top += 0.85
    else:
        R.gable(x1 - x0 + 0.1, y1 - y0 + 0.1, 0.35, ((x0 + x1) / 2, 0, top), roofm, rot=(0, 0, 0))
    if c.has(2):
        tx = x1 + 0.42
        tri_prism(tx - x1 + 0.18, 1.1, 0.28, ((x1 + tx) / 2, 0, LZ + 1.0), roofm, bev=0.01)
        tri_prism(0.03, 0.9, 0.2, (tx + 0.055, 0, LZ + 1.0), stone)
    for x in (-0.85, -0.55, -0.25, 0.05):
        W.one("+Y", y1, x, LZ + 0.3, 0.12, 0.34, arch=True)
    for y in (-0.6, -0.4, 0.4, 0.6):
        W.one("+X", x1, y, LZ + 0.3, 0.12, 0.34, arch=True)
    if c.has(3):
        for x in (-0.6, -0.3, 0.0):
            W.one("+Y", y1 - 0.2, x, top - 0.68, 0.12, 0.24, arch=True)
        for x in (-0.35, 0.15):
            W.one("+Y", y1 + 0.55, x - 0.1, LZ + 0.3, 0.12, 0.26, arch=True)
    W.done()
    if c.has(4):
        # central cupola with a gold dome + a big book emblem on the pediment
        C = Batch("cup", bev=0.01)
        cx = -0.3
        C.cyl(0.3, 0.3, (cx, 0, top), stone, seg=14)
        for i in range(8):
            a = math.radians(45 * i)
            C.cyl(0.025, 0.28, (cx + math.cos(a) * 0.26, math.sin(a) * 0.26, top + 0.05), M("#fff7e0", 0.6), seg=6)
        C.cyl(0.34, 0.05, (cx, 0, top + 0.3), stone_d, seg=14)
        C.flush()
        sphere(0.33, (cx, 0, top + 0.33), gold, sub=3, scale=(1, 1, 0.9))
        cyl(0.02, 0.2, (cx, 0, top + 0.6), gold, seg=6)
        sphere(0.04, (cx, 0, top + 0.82), gold, sub=1)
        B = Batch("bk", bev=0.006)
        bx = x1 + 0.56
        B.box((0.025, 0.3, 0.2), (bx, 0, LZ + 1.04), M("#2f8f6a", 0.6))
        B.box((0.03, 0.26, 0.16), (bx + 0.005, 0, LZ + 1.06), M("#fff6e0", 0.6))
        B.box((0.033, 0.015, 0.2), (bx + 0.008, 0, LZ + 1.04), M("#8a4f20", 0.6))
        B.flush()
        top += 0.4
    if c.fin:
        corner_trees(c, spots=[(1.2, -1.2), (1.25, 1.25), (-1.3, 1.3), (-1.3, -1.3)])
        for s in (-1, 1):
            bench(1.2, s * 0.8, 0)
            lamp(1.0, s * 1.1, 0.5)
        MN.book_pile(1.05, 0.45, LZ, 4, 3)
        flagpole(1.3, 0.0, 0.95, "#2f6fd0")
    Site(c, (x0, x1 + (0.4 if c.has(2) else 0), y0, y1), top, crane_h=max(1.5, top + 0.5)).draw()


BUILDERS = {
    "town_clock_tower": town_clock_tower,
    "grand_fountain": grand_fountain,
    "lighthouse": lighthouse,
    "old_library": old_library,
}
try:
    from landmark_models2 import BUILDERS as _B2
    BUILDERS.update(_B2)
except ImportError:  # part 2 not written yet
    pass
