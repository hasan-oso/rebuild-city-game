"""Rework R5 backdrops of the two new cities (Blender python): stage 4 = harbour, stage 5 = green valley.

Installed by tools/render_r5.py (replaces the old "stage-3 / stage-2 twin" recipes).  Same frame, camera, districts, parcels and
renders (wild world -> bg.webp, developed world -> d_<id>.webp) as tools/stage_world.py; only the recipes differ.

Stage 4 (port): warm sand ground, a sea along the north edge with a bay, a lighthouse spit, a container mole with cranes and a
ship, wooden piers with boats, palms, warehouses, containers and cranes inland; the west / east / south districts are sandy
scrub (wild) or paved port yards (developed).
Stage 5 (valley): see the second half of the file.

Everything that must be identical in both worlds (sea, coast, spit, mole, piers, lighthouse, ships, river) is hand placed in
frame pixels with fixed coordinates (never through ctx.ok, whose lots differ between the wild and the developed render).
"""
import math
import random

import bpy

import render_sprites as R
from render_sprites import M
import scene_def as SD
import stage_env as E
import stage_env_scenes as S
import stage_world as SW
import r5_props as PR
from stage_env import ground_mat, water_mat, add_ground, W, blob, smooth_path

NAT = "nature-kit"
IND = "city-kit-industrial"
COM = "city-kit-commercial"
FW, FH = SD.FRAME_W, SD.FRAME_H

SW.RUIN_COLS[4] = ["#c9b48a", "#b8a27a", "#b8472c", "#8f8a80"]
SW.RUIN_COLS[5] = ["#f2e3c4", "#cfe3f5", "#7fb069", "#b9b5aa"]
SW.PAD_STYLE[4] = ("#8f8c84", ["#d8c8a8", "#cfbe9c", "#e0d1b2"])
SW.PAD_STYLE[5] = ("#a08868", ["#d6c8a0", "#ccbe94", "#ded1ac"])


# --------------------------------------------------------------------------
# frame px <-> grid helpers, polygon drawing
# --------------------------------------------------------------------------
def G(st, x, y):
    return E.px_to_grid(st, x, y)


def quad_px(batch, st, pts, z):
    vs = [batch._v(*G(st, x, y), z) for (x, y) in pts]
    batch.bm.faces.new(vs)


def strip_between(batch, st, top, bot, z):
    for k in range(len(top) - 1):
        quad_px(batch, st, [top[k], top[k + 1], bot[k + 1], bot[k]], z)


def interp(pts, x):
    if x <= pts[0][0]:
        return pts[0][1]
    for (x0, y0), (x1, y1) in zip(pts[:-1], pts[1:]):
        if x0 <= x <= x1:
            return y0 + (y1 - y0) * (x - x0) / max(1e-9, x1 - x0)
    return pts[-1][1]


def smooth_px(ctrl, sub=6):
    return [(float(x), float(y)) for x, y in smooth_path(ctrl, sub)]


def rect_poly(gx0, gy0, gx1, gy1, m=0.0):
    return [(gx0 - m, gy0 - m), (gx1 + m, gy0 - m), (gx1 + m, gy1 + m), (gx0 - m, gy1 + m)]


def slab_rect(batch, gx0, gy0, gx1, gy1, z0, z1):
    batch.slab(min(gx0, gx1), min(gy0, gy1), max(gx0, gx1), max(gy0, gy1), z0, z1)


def foam_line(ctx, st, pts, width_px=8.0, z=0.037):
    B = ctx.B.get("foam", M("#f3fbff", 0.5, emit=0.25))
    for k in range(len(pts) - 1):
        if k % 3 == 2:
            continue
        (x0, y0), (x1, y1) = pts[k], pts[k + 1]
        quad_px(B, st, [(x0, y0 - width_px / 2), (x1, y1 - width_px / 2), (x1, y1 + width_px / 2), (x0, y0 + width_px / 2)], z)


def per_tile(ctx, k):
    return SW.per_tile(ctx, k)


def rnd_pt(ctx, rng):
    return SW.rnd_pt(ctx, rng)


def bldg(ctx, n, pack, names, scale=(1.0, 1.2), rmin=1.0, dmin=1, dmax=4, h=1.8, plot=2.2, tints=None, recolor=None):
    """Kenney buildings next to the roads of the region (like SW.houses), front towards the nearest road."""
    rng = ctx.rng
    placed = 0
    why = {"road": 0, "ok": 0, "free": 0, "lot": 0}
    for _ in range(n * 90):
        gx, gy = rnd_pt(ctx, rng)
        if dmax < 99:
            rd = ctx.road_dist(gx, gy, dmax + 1)
            if rd < dmin or rd > dmax:
                why["road"] += 1
                continue
        sc = rng.uniform(*scale)
        if not ctx.ok(gx, gy, road=1, plot=plot, tall=True, water=1.2, r=rmin * 0.8, h=h * sc):
            why["ok"] += 1
            r_ = rmin * 0.8
            for nm, v in (("vis", ctx.visible(gx, gy)), ("own", ctx.own(gx, gy)), ("cont", ctx.contained(gx, gy, r_, h * sc)),
                          ("road", ctx.road_dist(gx, gy, 1) >= 1), ("plot", ctx.plot_dist(gx, gy) >= plot + r_),
                          ("sil", not ctx.silhouette(gx, gy, h * sc)), ("water", not ctx.in_water(gx, gy, 1.2)),
                          ("lot", not ctx.lot_hit(gx, gy, max(r_, 0.3), h * sc))):
                if not v:
                    why[nm] = why.get(nm, 0) + 1
            continue
        if not ctx.free_for(gx, gy, rmin * sc):
            why["free"] += 1
            continue
        if ctx.lot_hit(gx, gy, rmin * sc, h * sc):
            why["lot"] += 1
            continue
        ctx.placed.append((gx, gy, rmin * sc))
        front = S.nearest_road_dir(ctx, gx, gy) if ctx.road_dist(gx, gy, 6) <= 6 else rng.choice(list(S.FRONT_ROT))
        tint = rng.choice(tints) if tints else None
        rules = [R.wall_rule(tint)] if tint else None
        key = "b%s" % tint
        if recolor:
            rules, key = recolor(rng)
        t = ctx.T.get(pack, rng.choice(names), recolor=rules, key=key)
        E.Templates.clone(t, W(gx, gy), S.FRONT_ROT[front], sc)
        placed += 1
        if placed >= n:
            break
    SW.log("   bldg %s %d/%d rejects %s" % (ctx.region, placed, n, why))
    return placed


def prop_group(ctx, n, make, rmin=0.8, plot=2.0, tall=True, h=0.8, r=0.5, road=1, dmin=0, dmax=99, rot=None):
    """Place primitive prop groups (r5_props) on free ground of the region."""
    rng = ctx.rng
    placed = 0
    for _ in range(n * 60):
        gx, gy = rnd_pt(ctx, rng)
        if dmax < 99:
            rd = ctx.road_dist(gx, gy, dmax + 1)
            if rd < dmin or rd > dmax:
                continue
        if not ctx.ok(gx, gy, road=road, plot=plot, tall=tall, water=0.8, r=r, h=h):
            continue
        if not ctx.free_for(gx, gy, rmin) or ctx.lot_hit(gx, gy, r, h):
            continue
        ctx.placed.append((gx, gy, rmin))
        g = make(rng)
        front = S.nearest_road_dir(ctx, gx, gy)
        PR.place(g, gx, gy, 0.0, rot=S.FRONT_ROT[front] - 90 if rot is None else rot)
        placed += 1
        if placed >= n:
            break
    return placed


def paved_squares(ctx, n, size=(2, 3), cols=("#d9cdb0", "#cfc2a2", "#e0d5ba"), key="yard"):
    """Rectangular paved yards (container yards / forecourts) on free tiles; returns [(ox, oy, nx, ny)]."""
    rng = ctx.rng
    pave = ctx.B.get(key, ground_mat(key, list(cols), scale=2.5, fine=5, contrast=0.6))
    seam = ctx.B.get(key + "_seam", M("#b8ab8e", 0.9))
    out = []
    for _ in range(n * 150):
        gx, gy = rnd_pt(ctx, rng)
        nx, ny = rng.choice(size), rng.choice(size)
        ox, oy = math.floor(gx), math.floor(gy)
        cells = [(ox + a + 0.5, oy + b + 0.5) for a in range(nx) for b in range(ny)]
        if not SW.inside_region(ctx, cells):
            continue
        if any((math.floor(x), math.floor(y)) in ctx.roads or ctx.plot_dist(x, y) < 1.7 or ctx.in_water(x, y, 0.6)
               for x, y in cells):
            continue
        if any(abs(x - l[0]) < l[2] + 0.6 and abs(y - l[1]) < l[2] + 0.6 for x, y in cells for l in ctx.lots):
            continue
        if not all(ctx.free_for(x, y, 0.45) for x, y in cells):
            continue
        if not ctx.contained(ox + nx / 2, oy + ny / 2, 1.0, 0.3):
            continue
        for x, y in cells:
            ctx.placed.append((x, y, 0.5))
        pave.quad(ox + 0.04, oy + 0.04, ox + nx - 0.04, oy + ny - 0.04, 0.005)
        for k in range(1, nx * 2):
            t = ox + k / 2.0
            seam.quad(t - 0.006, oy + 0.04, t + 0.006, oy + ny - 0.04, 0.0056)
        for k in range(1, ny * 2):
            t = oy + k / 2.0
            seam.quad(ox + 0.04, t - 0.006, ox + nx - 0.04, t + 0.006, 0.0056)
        out.append((ox, oy, nx, ny))
        if len(out) >= n:
            break
    return out


def stack_on(ctx, ox, oy, nx, ny, rng, lv=2):
    g = PR.container_stack(max(1, nx), max(1, ny - 1), lv, rng.randrange(999))
    PR.place(g, ox + nx / 2.0, oy + ny / 2.0, 0.006, rot=0 if nx >= ny else 90)
    return g


# ==========================================================================
# STAGE 4 : HARBOUR
# ==========================================================================
HB_COAST = [(-400, 330), (0, 320), (260, 350), (450, 420), (560, 520), (700, 555), (840, 520), (960, 450), (1100, 430),
            (1250, 425), (1400, 430), (1520, 465), (1700, 520), (1860, 490), (2000, 420), (2120, 352), (2300, 330),
            (2800, 322)]
HB_COAST_S = smooth_px(HB_COAST, 8)


def coast_y(x):
    return interp(HB_COAST_S, x)


def sea_px(ctx, st=4):
    """Sea, beach and foam along the north edge (identical in both worlds)."""
    B = ctx.B
    top = [(x, -500.0) for x, _ in HB_COAST_S]
    beach = [(x, y + 62 + 10 * math.sin(x / 140.0)) for x, y in HB_COAST_S]
    wet = [(x, y + 18) for x, y in HB_COAST_S]
    strip_between(B.get("beach", ground_mat("beach", ["#f3e6bc", "#ecdca8", "#f8eecb"], scale=1.1, fine=4, contrast=0.5)), st,
                  HB_COAST_S, beach, 0.006)
    strip_between(B.get("wetsand", M("#c9b384", 0.95)), st, HB_COAST_S, wet, 0.008)
    shallow = [(x, y - 3) for x, y in HB_COAST_S]
    strip_between(B.get("sea_shallow", water_mat("#62d3e6", emit=0.22)), st, top, shallow, 0.03)
    mid = [(x, y - 70 - 16 * math.sin(x / 110.0)) for x, y in HB_COAST_S]
    strip_between(B.get("sea_mid", water_mat("#30b1e8", emit=0.2)), st, top, mid, 0.032)
    deep = [(x, y - 190 - 26 * math.sin(x / 170.0 + 1)) for x, y in HB_COAST_S]
    strip_between(B.get("sea_deep", water_mat("#2189dc", emit=0.12)), st, top, deep, 0.034)
    foam_line(ctx, st, [(x, y + 2) for x, y in HB_COAST_S], 7.0, z=0.036)
    rng = random.Random(41)
    rip = B.get("ripple", M("#e9f9ff", 0.4, emit=0.18))
    for _ in range(90):
        x = rng.uniform(0, FW)
        y = rng.uniform(10, max(30, coast_y(x) - 40))
        L = rng.uniform(30, 80)
        quad_px(rip, st, [(x, y), (x + L, y), (x + L, y + 4), (x, y + 4)], 0.037)

    def in_sea(gx, gy, m):
        x, y = SD.project(st, gx, gy)
        return y < coast_y(x) + 20 + m * 90
    ctx.water_fn.append(in_sea)


def mole(ctx, gx0, gx1, gy0, gy1, z=0.13, col="#cfc7b6", edge="#8f8a80"):
    B = ctx.B
    c = B.get("mole_top", ground_mat("mole", [col, "#c4bcab", "#d8d0bf"], scale=2.0, fine=4, contrast=0.5))
    k = B.get("mole_edge", M(edge, 0.85))
    wall = B.get("mole_wall", M("#aaa395", 0.9))
    slab_rect(wall, gx0, gy0, gx1, gy1, 0.0, z - 0.03)
    slab_rect(c, gx0 + 0.03, gy0 + 0.03, gx1 - 0.03, gy1 - 0.03, z - 0.03, z)
    t = 0.07
    slab_rect(k, gx0, gy0, gx1, gy0 + t, z - 0.03, z + 0.02)
    slab_rect(k, gx0, gy1 - t, gx1, gy1, z - 0.03, z + 0.02)
    slab_rect(k, gx0, gy0, gx0 + t, gy1, z - 0.03, z + 0.02)
    slab_rect(k, gx1 - t, gy0, gx1, gy1, z - 0.03, z + 0.02)
    yl = B.get("mole_line", M("#f2c230", 0.6))
    slab_rect(yl, gx0 + 0.18, gy0 + 0.15, gx0 + 0.21, gy1 - 0.15, z, z + 0.004)
    ctx.water.append(rect_poly(gx0, gy0, gx1, gy1, 0.2))


HB = {}          # shared coordinates of the fixed structures (filled by hb_front)


def hb_front(ctx, st=4):
    """Hand placed north structures (both worlds): container mole + cranes + ship, wooden piers + boats, lighthouse spit, sea boats."""
    B = ctx.B
    ax, ay = G(st, 1650.0, 590.0)
    MX0, MX1 = ax - 2.0, ax + 0.4
    MY1, MY0 = ay + 0.8, ay - 4.6
    mole(ctx, MX0, MX1, MY0, MY1)
    HB["mole"] = (MX0, MX1, MY0, MY1)
    for k in range(7):
        gy = MY0 + 0.4 + k * 0.62
        for gxx in (MX0 + 0.2, MX1 - 0.2):
            PR.place(PR.bollard_world(), gxx, gy, 0.13)
    for gy in (MY0 + 0.5, MY0 + 2.4):
        PR.place(PR.lamp_world(0.6), MX1 - 0.3, gy, 0.13)
    PR.place(PR.crane_gantry(1.45, 1.7, "#f2b41f", 0.95), MX0 + 0.55, MY0 + 2.7, 0.13, rot=-90)
    PR.place(PR.crane_gantry(1.25, 1.6, "#e8892f", 0.85), MX0 + 0.55, MY0 + 1.1, 0.13, rot=-90)
    PR.place(PR.ship_cargo("#c8342f", 3.4, 7), MX0 - 0.62, MY0 + 2.0, 0.03, rot=180)
    # wooden piers + small boats (west centre)
    bx, by = G(st, 430.0, 500.0)
    for dy, L in ((0.0, 2.4), (-1.35, 3.0), (-2.7, 2.0)):
        PR.place(PR.pier_wood(L, 0.42), bx + 0.2, by + dy, 0.0, rot=-90)
        ctx.water.append(rect_poly(bx + 0.2 - L, by + dy - 0.25, bx + 0.2, by + dy + 0.25))
    for g, gx, gy, rot in ((PR.boat_fishing("#2f8fe0"), bx - 1.2, by - 0.7, 90),
                           (PR.boat_fishing("#d9402f", "#ffe9a8"), bx - 1.7, by - 2.0, 90),
                           (PR.boat_row("#e8892f"), bx - 0.6, by - 2.05, 60), (PR.boat_sail(), bx - 1.0, by - 3.2, 20)):
        PR.place(g, gx, gy, 0.03, rot=rot)
    # lighthouse spit
    sx, sy = G(st, 640.0, 560.0)
    L = 3.0
    sand = B.get("spit", ground_mat("spit", ["#e8d7a6", "#dfcb94", "#efe1b6"], scale=1.2, fine=4, contrast=0.6))
    body = blob(sx, sy - L / 2 + 0.2, 0.8, L / 2 + 0.55, 5, n=24, wobble=0.1)
    sand.poly(body, 0.07)
    head = (sx, sy - L + 0.05)
    sand.poly(blob(head[0], head[1], 1.0, 1.0, 3, n=20, wobble=0.12), 0.075)
    for k in range(7):
        a = k * 0.9
        S.clone_at(ctx, SW.tpl(ctx, ["rock_largeA", "rock_largeC", "rock_smallA", "stone_largeB"][k % 4]),
                   head[0] + math.cos(a) * 1.1, head[1] + math.sin(a) * 1.1, z=0.0, scale=0.9 + 0.1 * (k % 3))
    PR.place(PR.lighthouse_world(1.5, 0.27, 0.17, 5), head[0], head[1], 0.075)
    ctx.water.append(body)
    ctx.water.append(blob(head[0], head[1], 1.1, 1.1, 3, n=20, wobble=0.12))
    HB["head"] = head
    # boats on the open sea
    for g, px, py, rot in ((PR.boat_sail("#f4f1e8"), 880.0, 330.0, 70), (PR.boat_fishing("#e8892f"), 1180.0, 330.0, 100),
                           (PR.ferry("#2f6fd0", 1.0), 1330.0, 300.0, 200), (PR.boat_sail("#ffd95a"), 2120.0, 270.0, 40),
                           (PR.boat_tug("#d9402f"), 2000.0, 330.0, 160), (PR.boat_fishing("#4aa84a"), 330.0, 300.0, 30),
                           (PR.boat_sail("#f4f1e8", "#ffffff", 1.1), 700.0, 300.0, 120)):
        gx, gy = G(st, px, py)
        PR.place(g, gx, gy, 0.03, rot=rot)


def hb_ground():
    return ground_mat("harbour", ["#dccb9f", "#d3bf8f", "#e4d5ab"], scale=0.6, fine=3, contrast=0.9)


PALMS = ["tree_palm", "tree_palmTall", "tree_palmShort", "tree_palmBend", "tree_palmDetailedShort"]


def palms(ctx, n, scale=(0.9, 1.3), rmin=0.7, clear=0.0):
    rng = ctx.rng
    placed = 0
    for _ in range(n * 40):
        gx, gy = rnd_pt(ctx, rng)
        if not ctx.ok(gx, gy, road=1, plot=1.7, h=1.9, r=0.3) or not ctx.free_for(gx, gy, rmin):
            continue
        ctx.placed.append((gx, gy, rmin))
        S.clone_at(ctx, SW.tpl(ctx, rng.choice(PALMS)), gx, gy, scale=rng.uniform(*scale))
        placed += 1
        if placed >= n:
            break
    return placed


def scrub_cols():
    return ("#9ab85a", "#8aa84a", "#b4c46a")


WAREHOUSES = ["building-a", "building-b", "building-d", "building-g", "building-k", "building-p", "building-t", "building-r",
              "building-m", "building-s"]
TALLER = ["building-e", "building-f", "building-l", "building-n", "building-c"]
SHOPS = ["building-a", "building-b", "building-c", "building-d", "building-f", "building-h"]
WTINTS = [None, None, "#e9c9a0", "#c9dff0", "#f0c3b4", "#d7e8c0"]


def hb_core(ctx):
    n = bldg(ctx, per_tile(ctx, 0.12), IND, WAREHOUSES, scale=(1.0, 1.25), rmin=0.95, dmin=1, dmax=6, h=1.8, plot=1.9, tints=WTINTS)
    n += bldg(ctx, per_tile(ctx, 0.04), IND, TALLER, scale=(0.95, 1.1), rmin=1.0, dmin=1, dmax=6, h=2.2, plot=1.9)
    n += bldg(ctx, per_tile(ctx, 0.06), COM, SHOPS, scale=(1.3, 1.6), rmin=0.7, dmin=1, dmax=6, h=2.4, plot=1.9, tints=SW.S.TINTS)
    SW.log("   harbour core buildings %d" % n)
    for (ox, oy, nx, ny) in paved_squares(ctx, per_tile(ctx, 0.016), size=(2, 3)):
        stack_on(ctx, ox, oy, nx, ny, ctx.rng)
    prop_group(ctx, per_tile(ctx, 0.012), lambda r: PR.crane_mobile(r.choice(["#f2b41f", "#e8892f"]), 1.0), rmin=0.9, h=1.5, dmin=1,
               dmax=4)
    prop_group(ctx, per_tile(ctx, 0.02), lambda r: PR.shed(1.1, 0.75, 0.42, r.choice(["#c9a46a", "#d9a05a", "#b9c3cf", "#cfd8d0"]),
               r.choice(["#5f7a96", "#c8453a", "#4f6f8f"]), 2, r.choice(["#d9402f", "#2f7fd0", "#4aa84a"])), rmin=0.8, h=0.9, dmin=1, dmax=3)
    palms(ctx, per_tile(ctx, 0.05))
    SW.trees(ctx, per_tile(ctx, 0.03), ["tree_default", "tree_oak", "tree_detailed"], scale=(0.9, 1.2), rmin=1.0, clear=1.3, ramp=2.0)
    SW.scatter_prims(ctx, per_tile(ctx, 0.07), SW.bushes(ctx, ("#58b84a", "#6cc455", "#8ccf4a")), (1.3, 1.9), rmin=0.45, plot=1.6)
    SW.scatter_models(ctx, per_tile(ctx, 0.05), ["flower_redA", "flower_yellowA", "flower_purpleA", "flower_redB"], (1.0, 1.4),
                      rmin=0.18, plot=1.25)
    S.place_lamps(ctx, "light-curved", 2.1, every=2)
    SW.region_cars(ctx, per_tile(ctx, 0.05))
    SW.scatter_models(ctx, per_tile(ctx, 0.02), ["construction-barrier", "construction-cone", "dumpster"], (1.4, 1.9), rmin=0.4,
                      pack="city-kit-roads")


def hb_wild(ctx, d):
    SW.ground_patches(ctx, per_tile(ctx, 0.10), ["#d2bc88", "#c9b27c", "#e0d0a2", "#b9c28a", "#9db46a"], r=(0.6, 1.8), key="dune")
    if d == "north":
        SW.try_ruins(ctx, 2)
    elif d in ("west", "east"):
        SW.try_pond(ctx, 1, rx=(1.6, 2.3), ry=(1.1, 1.5), reeds=True)
        SW.try_ruins(ctx, 2)
    else:
        SW.try_pond(ctx, 1, rx=(1.8, 2.6), ry=(1.1, 1.6), reeds=True)
        SW.try_ruins(ctx, 2)
    SW.try_ruins(ctx, per_tile(ctx, 0.03), big=True)
    palms(ctx, per_tile(ctx, 0.10), scale=(0.9, 1.35), rmin=0.8)
    SW.forest(ctx, 1, ["tree_small", "tree_simple", "tree_default", "tree_detailed", "tree_oak"], scale=(0.8, 1.2), rmin=0.7, h=1.3,
              p=0.35, edge=1.0)
    SW.scatter_prims(ctx, per_tile(ctx, 0.35), SW.bushes(ctx, scrub_cols()), (1.1, 1.9), rmin=0.3)
    SW.scatter_models(ctx, per_tile(ctx, 0.08), ["grass_large", "grass_leafsLarge", "plant_flatTall", "plant_bush"], (1.2, 1.8), rmin=0.2)
    SW.scatter_models(ctx, per_tile(ctx, 0.04), ["rock_largeA", "rock_smallA", "stone_largeB", "rock_largeC"], (0.7, 1.3), rmin=0.35)
    SW.scatter_models(ctx, per_tile(ctx, 0.03), ["log", "log_large", "stump_old"], (1.2, 1.7), rmin=0.5, plot=1.8)
    SW.scatter_models(ctx, per_tile(ctx, 0.03), ["shipping-container-a", "shipping-container-b", "shipping-container-c"], (1.3, 1.6),
                      rmin=0.8, pack=IND, tall=True, h=0.6)
    SW.scatter_models(ctx, per_tile(ctx, 0.04), ["construction-barrier", "construction-cone", "dumpster"], (1.4, 1.9), rmin=0.4,
                      pack="city-kit-roads")
    SW.tufts(ctx, per_tile(ctx, 0.9), "#aeb560", (1.2, 2.0))


def paving(ctx, cols=("#cdbf9e", "#c3b492", "#d6c9aa")):
    """Developed ground: warm paving on every free tile of the region (2 shades, per tile random)."""
    st = ctx.stage
    a = ctx.B.get("pave_a", ground_mat("pave_a", list(cols), scale=2.5, fine=5, contrast=0.5))
    b = ctx.B.get("pave_b", ground_mat("pave_b", ["#c4b694", "#bba98a", "#cfc1a0"], scale=2.5, fine=5, contrast=0.5))
    for (i, j), d in ctx.tiles.items():
        if d != ctx.region or (i, j) in ctx.roads:
            continue
        if ctx.in_water(i + 0.5, j + 0.5, 0.0):
            continue
        r = random.Random(i * 7919 + j * 104729).random()
        (a if r < 0.6 else b).quad(i + 0.01, j + 0.01, i + 0.99, j + 0.99, 0.003)


def hb_dev(ctx, d):
    paving(ctx)
    SW.parcel_pads(ctx)
    n = bldg(ctx, per_tile(ctx, 0.12), IND, WAREHOUSES, scale=(1.0, 1.25), rmin=1.0, dmax=99, h=1.8, tints=WTINTS)
    n += bldg(ctx, per_tile(ctx, 0.04), IND, TALLER, scale=(0.95, 1.1), rmin=1.1, dmax=99, h=2.2)
    n += bldg(ctx, per_tile(ctx, 0.07), COM, SHOPS, scale=(1.3, 1.6), rmin=0.75, dmax=99, h=2.4, tints=SW.S.TINTS)
    SW.log("   harbour %s buildings %d" % (d, n))
    for (ox, oy, nx, ny) in paved_squares(ctx, per_tile(ctx, 0.02), size=(2, 3)):
        stack_on(ctx, ox, oy, nx, ny, ctx.rng)
    prop_group(ctx, per_tile(ctx, 0.012), lambda r: PR.crane_mobile(r.choice(["#f2b41f", "#e8892f"]), 1.0), rmin=0.9, h=1.5, dmin=1,
               dmax=4)
    prop_group(ctx, per_tile(ctx, 0.02), lambda r: PR.shed(1.1, 0.75, 0.42, r.choice(["#c9a46a", "#d9a05a", "#b9c3cf", "#cfd8d0"]),
               r.choice(["#5f7a96", "#c8453a", "#4f6f8f"]), 2, r.choice(["#d9402f", "#2f7fd0", "#4aa84a"])), rmin=0.8, h=0.9, dmin=1, dmax=3)
    palms(ctx, per_tile(ctx, 0.07))
    SW.trees(ctx, per_tile(ctx, 0.03), ["tree_default", "tree_oak"], scale=(0.9, 1.2), rmin=1.0, clear=1.3, ramp=2.0)
    SW.scatter_prims(ctx, per_tile(ctx, 0.06), SW.bushes(ctx, ("#58b84a", "#6cc455", "#8ccf4a")), (1.3, 1.9), rmin=0.45, plot=1.6)
    S.place_lamps(ctx, "light-curved", 2.1, every=2)
    SW.region_cars(ctx, per_tile(ctx, 0.05))


def hb_dev_north(ctx):
    """Port extras of the developed north (on the mole and behind the quay) - fixed positions."""
    MX0, MX1, MY0, MY1 = HB["mole"]
    rng = random.Random(77)
    for k in range(3):
        g = PR.container_stack(3, 2, 3, 20 + k)
        PR.place(g, MX0 + 1.3, MY0 + 0.9 + k * 1.15 + (0.7 if k > 1 else 0), 0.13, rot=90)
    PR.place(PR.crane_mobile("#f2b41f", 1.0), MX1 - 0.7, MY1 - 0.8, 0.13, rot=-90)
    PR.place(PR.shed(1.2, 0.8, 0.45, "#c9a46a", "#5f7a96", 2, "#d9402f"), MX1 - 0.65, MY0 + 3.0, 0.13, rot=90)


def hb_build(ctx):
    st = 4
    ctx.set_region(None)
    add_ground(ctx, hb_ground())
    S.build_roads_paved(ctx, ctx.rng, asphalt="#4a505d", zebra=True, walk="#efe4c8")
    ctx.fence = S.fence_template()
    ctx.hay = S.haystack_template()
    ctx.set_region("north", seed=4999)
    sea_px(ctx)
    hb_front(ctx)
    ctx.set_region("core", seed=4001)
    SW.parcel_pads(ctx)
    hb_core(ctx)
    for k, d in enumerate(SD.DISTRICTS):
        ctx.set_region(d, seed=4000 + 10 * (k + 1) + (0 if ctx.mode == "wild" else 5))
        if ctx.mode == "wild":
            hb_wild(ctx, d)
        else:
            hb_dev(ctx, d)
            if d == "north":
                hb_dev_north(ctx)
    ctx.set_region(None)


# ==========================================================================
# entry
# ==========================================================================
_orig_build = SW.build_world


def build_world_r5(ctx):
    if ctx.stage == 4:
        return hb_build(ctx)
    if ctx.stage == 5 and "valley_build" in globals():
        return globals()["valley_build"](ctx)
    return _orig_build(ctx)


def install():
    SW.build_world = build_world_r5


# ==========================================================================
# STAGE 5 : GREEN VALLEY
# ==========================================================================
VAL_RIVER = [(-300, 345), (80, 385), (420, 345), (760, 330), (1080, 395), (1400, 370), (1700, 330), (2020, 385), (2350, 345),
             (2700, 365)]
VAL_RIVER_S = smooth_px(VAL_RIVER, 8)
VAL_LAKE = (1250.0, 3830.0, 330.0, 150.0)       # px centre, half axes
ROOF5 = ["#4aa84a", "#2fa59a", "#7fb069", "#d9a62f", "#3d70c8", "#c8453a"]
WALL5 = [None, "#f6f0dc", "#e8f3e0", "#fbe9d0", "#f6f0dc", None]


def house_recolor(rng):
    k = rng.randrange(len(ROOF5))
    rules = [R.roof_rule(ROOF5[k])]
    if WALL5[k]:
        rules.append(R.wall_rule(WALL5[k]))
    return rules, "h%s%s" % (ROOF5[k], WALL5[k])


def v_ground():
    return ground_mat("meadow", ["#8ad45c", "#79c94d", "#9fe06b"], scale=0.45, fine=3.5, contrast=1.1)


def river_px(ctx, st=5):
    """Wide meandering river along the north band with sandy / grassy banks, reeds, lilies (both worlds)."""
    B = ctx.B
    half = 82.0           # px half width
    top = [(x, y - half) for x, y in VAL_RIVER_S]
    bot = [(x, y + half) for x, y in VAL_RIVER_S]
    bank_t = [(x, y - half - 34) for x, y in VAL_RIVER_S]
    bank_b = [(x, y + half + 34) for x, y in VAL_RIVER_S]
    sand = B.get("riv_bank", ground_mat("riv_bank", ["#e9dca8", "#e0d199", "#f1e6b9"], scale=1.1, fine=4, contrast=0.5))
    strip_between(sand, st, bank_t, bank_b, 0.007)
    strip_between(B.get("riv_shallow", water_mat("#6fd2ee", emit=0.22)), st, top, bot, 0.03)
    t2 = [(x, y - half * 0.62) for x, y in VAL_RIVER_S]
    b2 = [(x, y + half * 0.62) for x, y in VAL_RIVER_S]
    strip_between(B.get("riv_mid", water_mat("#3db5ee", emit=0.2)), st, t2, b2, 0.032)
    t3 = [(x, y - half * 0.28) for x, y in VAL_RIVER_S]
    b3 = [(x, y + half * 0.28) for x, y in VAL_RIVER_S]
    strip_between(B.get("riv_deep", water_mat("#2a98e0", emit=0.12)), st, t3, b3, 0.034)
    foam_line(ctx, st, [(x, y - half + 2) for x, y in VAL_RIVER_S], 6.0, z=0.036)
    foam_line(ctx, st, [(x, y + half - 2) for x, y in VAL_RIVER_S], 6.0, z=0.036)

    def in_river(gx, gy, m):
        x, y = SD.project(st, gx, gy)
        return abs(y - interp(VAL_RIVER_S, x)) < half + 18 + m * 70
    ctx.water_fn.append(in_river)
    rng = ctx.rng
    # reeds, rocks and lilies along the river (fixed rng stream, identical in both worlds)
    for k in range(0, len(VAL_RIVER_S), 2):
        x, y = VAL_RIVER_S[k]
        for side in (-1, 1):
            gx, gy = G(st, x + rng.uniform(-30, 30), y + side * (half + rng.uniform(8, 40)))
            S.clone_at(ctx, SW.tpl(ctx, rng.choice(["grass_large", "plant_flatTall", "grass_leafsLarge", "rock_smallA", "plant_bushSmall"])),
                       gx, gy, scale=rng.uniform(1.2, 1.9))
        if k % 6 == 0:
            gx, gy = G(st, x, y + rng.uniform(-40, 40))
            S.clone_at(ctx, SW.tpl(ctx, rng.choice(["lily_large", "lily_small"])), gx, gy, z=0.036, scale=1.5)
    # small wooden footbridge and a watermill-ish windmill on the north bank
    return rng


def lake_px(ctx, st=5):
    cx, cy, rx, ry = VAL_LAKE
    gx, gy = G(st, cx, cy)
    poly = []
    rng = random.Random(55)
    ph = [rng.uniform(0, 6.28) for _ in range(3)]
    for k in range(40):
        a = 2 * math.pi * k / 40
        w = 1 + 0.12 * (math.sin(2 * a + ph[0]) * 0.6 + math.sin(3 * a + ph[1]) * 0.4)
        poly.append(G(st, cx + math.cos(a) * rx * w, cy + math.sin(a) * ry * w))
    E.add_water_body(ctx, poly, shore="#efe3b0", water="#4cc0ee", deep="#2a98e0", rim=0.32)
    for k in range(16):
        a = rng.uniform(0, 6.28)
        x, y = G(st, cx + math.cos(a) * rx * 1.15, cy + math.sin(a) * ry * 1.2)
        S.clone_at(ctx, SW.tpl(ctx, rng.choice(["grass_large", "plant_flatTall", "grass_leafsLarge"])), x, y, scale=rng.uniform(1.3, 1.9))
    for k in range(5):
        a = rng.uniform(0, 6.28)
        x, y = G(st, cx + math.cos(a) * rx * 0.5, cy + math.sin(a) * ry * 0.5)
        S.clone_at(ctx, SW.tpl(ctx, rng.choice(["lily_large", "lily_small"])), x, y, z=0.04, scale=1.5)
    gx, gy = G(st, cx + 90, cy + 40)
    PR.place(PR.boat_row("#d9402f", 1.2), gx, gy, 0.04, rot=30)


def v_hill(ctx, gx, gy, r, h, turbine=None, seed=1):
    SW.mound(ctx, gx, gy, r, h, col=("#7ccd58", "#6fc24b", "#8bd864"), seed=seed)
    if turbine:
        PR.place(PR.turbine_world(turbine, turbine * 0.46, rot=seed * 33.0, s=0.9), gx, gy, h - 0.05, rot=-20)


def pads_free(ctx, gx, gy, rr, m=0.4):
    """No parcel pad (any district, both worlds) within rr tiles of the point: hills may stand behind the parcel sprites."""
    return not ctx.lot_hit(gx, gy, rr + m, 0.5)


def hill_turbines(ctx, n, hmin=0.45, hmax=0.7, turbines=True):
    rng = ctx.rng
    made = 0
    for _ in range(n * 80):
        gx, gy = rnd_pt(ctx, rng)
        rr, hh = rng.uniform(1.1, 1.6), rng.uniform(hmin, hmax)
        pts = [(gx + rr * math.cos(a), gy + rr * math.sin(a)) for a in (0, 1.57, 3.14, 4.71)]
        if not SW.inside_region(ctx, pts, 0.3) or not ctx.contained(gx, gy, rr, hh + 2.8):
            continue
        if ctx.road_dist(gx, gy, 3) < rr + 1 or ctx.plot_dist(gx, gy) < rr + 2.5 or ctx.in_water(gx, gy, rr + 0.6):
            continue
        if not pads_free(ctx, gx, gy, rr) or not ctx.free_for(gx, gy, rr + 0.4):
            continue
        ctx.placed.append((gx, gy, rr + 0.3))
        v_hill(ctx, gx, gy, rr, hh, turbine=(2.0 + rng.uniform(0, 0.5)) if turbines else None, seed=rng.randrange(99))
        made += 1
        if made >= n:
            break
    return made


def solar_fields(ctx, n):
    rng = ctx.rng
    pave = ctx.B.get("solar_pad", ground_mat("solar_pad", ["#9fb27a", "#93a870", "#aabd86"], scale=2.0, fine=4, contrast=0.5))
    made = 0
    for _ in range(n * 120):
        gx, gy = rnd_pt(ctx, rng)
        ox, oy = math.floor(gx), math.floor(gy)
        nx, ny = 3, 2
        cells = [(ox + a + 0.5, oy + b + 0.5) for a in range(nx) for b in range(ny)]
        if not SW.inside_region(ctx, cells):
            continue
        if any((math.floor(x), math.floor(y)) in ctx.roads or ctx.plot_dist(x, y) < 1.8 or ctx.in_water(x, y, 0.6)
               or ctx.lot_hit(x, y, 0.5, 0.5) for x, y in cells) or not all(ctx.free_for(x, y, 0.45) for x, y in cells):
            continue
        if not ctx.contained(ox + 1.5, oy + 1, 1.0, 0.5):
            continue
        for x, y in cells:
            ctx.placed.append((x, y, 0.5))
        pave.quad(ox + 0.05, oy + 0.05, ox + nx - 0.05, oy + ny - 0.05, 0.005)
        for k in range(3):
            g = PR.solar_row(5, 0.26, 0.28, 28.0)
            PR.place(g, ox + 0.3 + k * 0.9, oy + 1.0, 0.006, rot=90)
        made += 1
        if made >= n:
            break
    return made


def v_core(ctx):
    SW.houses(ctx, per_tile(ctx, 0.12), S.HOUSE_MODELS, dmin=1, dmax=4, rmin=0.95, plot=2.0)
    SW.houses(ctx, per_tile(ctx, 0.04), S.HOUSE_MODELS, dmin=3, dmax=8, rmin=0.95, plot=2.2)
    hill_turbines(ctx, per_tile(ctx, 0.004), 0.3, 0.45)
    solar_fields(ctx, per_tile(ctx, 0.004))
    SW.trees(ctx, per_tile(ctx, 0.08), S.ROUND + ["tree_pineRoundA", "tree_fat"], scale=(0.9, 1.3), rmin=1.0, clear=1.2, ramp=3.0)
    SW.scatter_prims(ctx, per_tile(ctx, 0.14), SW.bushes(ctx, ("#58b84a", "#4aa84a", "#6cc455"), "#ff7aa8"), (1.3, 2.0), rmin=0.5, plot=1.4)
    SW.scatter_models(ctx, per_tile(ctx, 0.16), ["flower_redA", "flower_yellowA", "flower_purpleA", "flower_redB", "flower_yellowB"],
                      (1.0, 1.5), rmin=0.18, plot=1.25)
    SW.tufts(ctx, per_tile(ctx, 0.55), "#62b44e", (1.3, 2.2))
    S.place_lamps(ctx, "light-square", 2.0, every=3)
    SW.region_cars(ctx, per_tile(ctx, 0.03))


def v_wild(ctx, d):
    SW.ground_patches(ctx, per_tile(ctx, 0.07), ["#7fcf56", "#9fe06b", "#6cbf48", "#b8e07a"], key="mdw")
    hill_turbines(ctx, 3, turbines=True)
    if d == "west":
        SW.try_pond(ctx, 1, rx=(1.2, 1.7), ry=(0.8, 1.1))
    elif d == "east":
        SW.try_pond(ctx, 1, rx=(1.4, 1.9), ry=(0.9, 1.2))
    elif d == "south":
        SW.try_ruins(ctx, 2)
    SW.try_ruins(ctx, 2 if d in ("west", "east") else 1)
    SW.logs(ctx, per_tile(ctx, 0.04))
    SW.forest(ctx, 3, S.PINES + S.PINES[:3] + S.ROUND + ["tree_pineTallA", "tree_pineTallB"], scale=(1.0, 1.6), rmin=0.58, fall=0.03,
              edge=1.0)
    SW.scatter_prims(ctx, per_tile(ctx, 0.3), SW.bushes(ctx, ("#4aa84a", "#58b84a", "#6cc455")), (1.3, 2.2), rmin=0.3)
    SW.scatter_models(ctx, per_tile(ctx, 0.07), ["rock_largeA", "rock_smallC", "stone_largeB", "stone_smallD"], (0.7, 1.3), rmin=0.35)
    SW.scatter_models(ctx, per_tile(ctx, 0.1), ["flower_purpleA", "flower_yellowB", "flower_redC", "flower_redA", "mushroom_redGroup"],
                      (1.0, 1.5), rmin=0.15)
    SW.tufts(ctx, per_tile(ctx, 1.1), "#58a846")


def v_dev(ctx, d):
    SW.parcel_pads(ctx)
    fence, hay = ctx.fence, ctx.hay
    if d == "north":
        SW.fields(ctx, 1, sizes=((3, 2), (2, 3)), fence=fence, hay=hay)
        PR.place(PR.greenhouse(1.4, 0.8, 1.2), *G(5, 330.0, 190.0), 0.0, rot=0)
    elif d in ("west", "east"):
        SW.orchard(ctx, 1, rows=(2, 3), cols=(3,))
        SW.fields(ctx, 1, sizes=((3, 2), (2, 3)), fence=fence, hay=hay)
    else:
        SW.orchard(ctx, 1, rows=(2, 3), cols=(3,))
    prop_group(ctx, per_tile(ctx, 0.012), lambda r: PR.greenhouse(1.3, 0.8, 1.15), rmin=1.0, h=0.9, dmax=99)
    hill_turbines(ctx, 3)
    solar_fields(ctx, 1)
    n = bldg(ctx, per_tile(ctx, 0.14), "city-kit-suburban", S.HOUSE_MODELS, scale=(1.15, 1.4), rmin=0.95, dmax=99, h=1.6,
             plot=2.0, recolor=house_recolor)
    SW.log("   valley %s houses %d" % (d, n))
    SW.windmills(ctx, 1 if d in ("east", "south") else 0)
    SW.trees(ctx, per_tile(ctx, 0.12), S.ROUND + ["tree_pineRoundA", "tree_fat"], scale=(0.9, 1.3), rmin=1.0, clear=1.2, ramp=2.5)
    SW.scatter_prims(ctx, per_tile(ctx, 0.16), SW.bushes(ctx, flower="#ff7aa8"), (1.3, 2.0), rmin=0.4)
    SW.scatter_models(ctx, per_tile(ctx, 0.2), ["flower_redA", "flower_yellowA", "flower_purpleA", "flower_redB", "flower_yellowC"],
                      (1.0, 1.5), rmin=0.16, plot=1.25)
    SW.tufts(ctx, per_tile(ctx, 0.5), "#62b44e", (1.3, 2.2))
    S.place_lamps(ctx, "light-square", 2.0, every=3)
    SW.region_cars(ctx, per_tile(ctx, 0.03))


def valley_build(ctx):
    st = 5
    old = (S.ROOFS, S.WALLS)
    S.ROOFS, S.WALLS = ROOF5, WALL5
    try:
        ctx.set_region(None)
        add_ground(ctx, v_ground())
        S.build_roads_paved(ctx, ctx.rng, asphalt="#5f6b7a", walk="#f3f0e2", zebra=True)
        ctx.fence = S.fence_template()
        ctx.hay = S.haystack_template()
        ctx.set_region("north", seed=5999)
        river_px(ctx)
        ctx.set_region("south", seed=5998)
        lake_px(ctx)
        ctx.set_region("core", seed=5001)
        SW.parcel_pads(ctx)
        v_core(ctx)
        for k, d in enumerate(SD.DISTRICTS):
            ctx.set_region(d, seed=5000 + 10 * (k + 1) + (0 if ctx.mode == "wild" else 5))
            if ctx.mode == "wild":
                v_wild(ctx, d)
            else:
                v_dev(ctx, d)
        ctx.set_region(None)
    finally:
        S.ROOFS, S.WALLS = old
