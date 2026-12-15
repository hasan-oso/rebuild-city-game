"""Mayor Campaign worlds (job group `world` of tools/render_stage.py): wild base + developed districts per stage.

    blender.exe --background --python tools/render_stage.py -- --only world [--stage 1,2,3] [--preview 0.25]

For every stage two full frames (SD.FRAME_W x SD.FRAME_H) are rendered with the same camera and light:
  * 'wild' - the core developed (income plots' roads, decor, core parcel pads) and every district WILD
    (village: forest, hills, ponds, flood ruins; town: forest, lakes, overgrown ruins; city: rubble wasteland, bay)
  * 'dev'  - the same core plus every district DEVELOPED (roads, ground, filler buildings, clean parcel pads)
The core is built first with its own random stream and the reservations of both worlds, so it is identical in the two
renders.  tools/pack_districts.py (system Python) then writes bg.webp (= wild) and d_<id>.webp (= dev, masked to the
district's tiles + the core pixels that change when the district is bought: shadows, road ends, protrusions) and
scene_def.city_json writes city.json (schema v2).
"""
import json
import math
import os
import random
import subprocess
import time

import bpy

import render_sprites as R
from render_sprites import M
import scene_def as SD
import stage_core as C
import stage_env as E
import stage_env_scenes as S
from stage_env import Ctx, Templates, ground_mat, water_mat, add_ground, add_water_body, stream, blob, gp, W

NAT = "nature-kit"
FW, FH = SD.FRAME_W, SD.FRAME_H


def log(*a):
    C.log(*a)


# --------------------------------------------------------------------------
# region helpers
# --------------------------------------------------------------------------
def region_tiles(ctx):
    return [t for t, d in ctx.tiles.items() if d == ctx.region]


def per_tile(ctx, k):
    """Object count for a density of k objects per tile of the current region (visible part)."""
    n = 0
    for (i, j) in region_tiles(ctx):
        x, y = SD.project(ctx.stage, i + 0.5, j + 0.5)
        if 0 <= x <= FW and 0 <= y <= FH:
            n += 1
    return max(1, int(n * k))


def rnd_pt(ctx, rng):
    """Uniform random point on a tile of the current region."""
    ts = ctx._rt if getattr(ctx, "_rt_for", None) == ctx.region else None
    if ts is None:
        ts = region_tiles(ctx)
        ctx._rt, ctx._rt_for = ts, ctx.region
    i, j = ts[rng.randrange(len(ts))]
    return i + rng.random(), j + rng.random()


def px_pt(ctx, x, y):
    return E.px_to_grid(ctx.stage, x, y)


def inside_region(ctx, pts, margin_tiles=0.0):
    """All grid points (and a ring of `margin_tiles` around them) on tiles of the current region."""
    for (x, y) in pts:
        for dx, dy in ((0, 0), (margin_tiles, 0), (-margin_tiles, 0), (0, margin_tiles), (0, -margin_tiles)):
            if ctx.district(x + dx, y + dy) != ctx.region:
                return False
    return True


def tpl(ctx, name, pack=NAT, **kw):
    return ctx.T.get(pack, name, **kw)


def scatter_models(ctx, n, names, scale, rmin=0.4, tall=False, h=1.6, road=1, plot=1.3, water=0.3, rot=None,
                   pack=NAT, probfn=None, z=0.0, tries=50):
    rng = ctx.rng
    placed = 0
    for _ in range(n * tries):
        gx, gy = rnd_pt(ctx, rng)
        if probfn and rng.random() > probfn(gx, gy):
            continue
        if not ctx.ok(gx, gy, road=road, plot=plot, tall=tall, water=water, r=rmin * 0.6, h=h):
            continue
        if rmin and not ctx.free_for(gx, gy, rmin):
            continue
        ctx.placed.append((gx, gy, rmin))
        S.clone_at(ctx, tpl(ctx, rng.choice(names), pack), gx, gy, rot=rot, scale=rng.uniform(*scale), z=z)
        placed += 1
        if placed >= n:
            break
    return placed


def scatter_prims(ctx, n, tpls, scale, rmin=0.4, tall=False, h=0.4, road=1, plot=1.3, water=0.3, probfn=None):
    rng = ctx.rng
    placed = 0
    for _ in range(n * 40):
        gx, gy = rnd_pt(ctx, rng)
        if probfn and rng.random() > probfn(gx, gy):
            continue
        if not ctx.ok(gx, gy, road=road, plot=plot, tall=tall, water=water, h=h) or not ctx.free_for(gx, gy, rmin):
            continue
        ctx.placed.append((gx, gy, rmin))
        S.clone_obj(rng.choice(tpls), W(gx, gy), rng.uniform(0, 360), rng.uniform(*scale))
        placed += 1
        if placed >= n:
            break
    return placed


def trees(ctx, n, names, scale=(1.0, 1.45), rmin=0.85, clear=2.5, ramp=4.0, minprob=0.0, h=1.6, fall=0.0):
    """Like stage_env_scenes.place_trees but sampled on the region's tiles."""
    rng = ctx.rng
    placed = 0
    for _ in range(n * 60):
        gx, gy = rnd_pt(ctx, rng)
        p = max(minprob, S.forest_prob(ctx, gx, gy, clear, ramp))
        if rng.random() > p:
            continue
        if not ctx.ok(gx, gy, road=1, plot=1.6, h=h, r=0.35):
            continue
        if not ctx.free_for(gx, gy, rmin):
            continue
        ctx.placed.append((gx, gy, rmin))
        nm = rng.choice(names)
        if fall and rng.random() < fall and nm in ("tree_default", "tree_oak", "tree_fat"):
            nm += "_fall"
        S.clone_at(ctx, tpl(ctx, nm), gx, gy, scale=rng.uniform(*scale))
        placed += 1
        if placed >= n:
            break
    return placed


def forest(ctx, per, names, scale=(1.0, 1.5), rmin=0.55, h=2.0, fall=0.04, edge=0.0, p=1.0):
    """Dense wild forest: `per` tree attempts on every tile of the region (jittered), skipping roads / water /
    reserved parcels; `edge` > 0 thins the trees within that many tiles of the core (a shrubby fringe)."""
    rng = ctx.rng
    ts = sorted(region_tiles(ctx))
    rng.shuffle(ts)
    n = 0
    for (i, j) in ts:
        for _ in range(per):
            gx, gy = i + rng.uniform(0.1, 0.9), j + rng.uniform(0.1, 0.9)
            if rng.random() > p or (edge and _core_dist(ctx, gx, gy) < edge and rng.random() < 0.65):
                continue
            if not ctx.ok(gx, gy, road=1, plot=1.6, h=h, r=0.35) or not ctx.free_for(gx, gy, rmin):
                continue
            ctx.placed.append((gx, gy, rmin))
            nm = rng.choice(names)
            if fall and rng.random() < fall and nm in ("tree_default", "tree_oak", "tree_fat"):
                nm += "_fall"
            S.clone_at(ctx, tpl(ctx, nm), gx, gy, scale=rng.uniform(*scale))
            n += 1
    return n


def _core_dist(ctx, gx, gy, rmax=3):
    i, j = math.floor(gx), math.floor(gy)
    best = rmax + 1
    for di in range(-rmax, rmax + 1):
        for dj in range(-rmax, rmax + 1):
            if ctx.tiles.get((i + di, j + dj)) == "core":
                best = min(best, max(abs(di), abs(dj)))
    return best


def tufts(ctx, n, col="#5fb04c", scale=(1.4, 2.4)):
    rng = ctx.rng
    key = "_tuft" + col
    if not hasattr(ctx, key):
        setattr(ctx, key, S.tuft_template(col))
    t = getattr(ctx, key)
    for _ in range(n):
        gx, gy = rnd_pt(ctx, rng)
        if ctx.ok(gx, gy, road=1, plot=1.1, tall=False, water=0.2):
            S.clone_obj(t, W(gx, gy), rng.uniform(0, 360), rng.uniform(*scale))


def bushes(ctx, cols=("#58b84a", "#4aa84a", "#6cc455", "#8ccf4a"), flower=None):
    key = "_bushes%s%s" % (cols, flower)
    if not hasattr(ctx, key):
        setattr(ctx, key, [S.bush_template(c, flower=flower, name="bush_%d_%d" % (len(ctx.__dict__), k))
                           for k, c in enumerate(cols)])
    return getattr(ctx, key)


def region_fences(ctx, fence, n_max=12, plot=2.6, p=0.25):
    """Short fence runs on the grass side of the region's road tiles (per tile random: identical in both worlds)."""
    n = 0
    for (i, j), k in sorted(ctx.roads.items()):
        if n >= n_max:
            break
        if ctx.district(i + 0.5, j + 0.5) != ctx.region:
            continue
        tr = random.Random(i * 92821 + j * 68917 + 3)
        if ctx.plot_dist(i + 0.5, j + 0.5) < 3.2 or tr.random() > p:
            continue
        for di, dj, rot, ex, ey in ((0, 1, 90.0, 0.5, 1.12), (0, -1, 90.0, 0.5, -0.12), (1, 0, 0.0, 1.12, 0.5),
                                    (-1, 0, 0.0, -0.12, 0.5)):
            if (i + di, j + dj) in ctx.roads:
                continue
            gx, gy = i + ex, j + ey
            if not ctx.ok(gx, gy, road=1, plot=plot, tall=True, h=0.4):
                continue
            S.clone_obj(fence, W(gx, gy), rot, 1.0)
            n += 1
            break


def region_cars(ctx, n):
    if S._car is None:
        return
    rng = ctx.rng
    res = S.reserved_path_tiles(ctx)
    tiles = sorted((t, k) for t, k in ctx.roads.items() if k in (1, 2) and t not in res
                   and ctx.district(t[0] + 0.5, t[1] + 0.5) == ctx.region)
    rng.shuffle(tiles)
    placed = 0
    for (i, j), k in tiles:
        if placed >= n:
            break
        lane = rng.choice((0.30, 0.70))
        t = rng.uniform(0.3, 0.7)
        if k == 1:
            gx, gy, rot = i + t, j + lane, (90.0 if lane > 0.5 else -90.0)
        else:
            gx, gy, rot = i + lane, j + t, (0.0 if lane < 0.5 else 180.0)
        if not ctx.visible(gx, gy, 100, 100) or ctx.silhouette(gx, gy, 0.3) or ctx.plot_dist(gx, gy) < 1.3:
            continue
        if ctx.lot_hit(gx, gy, 0.25, 0.35) or not ctx.contained(gx, gy, 0.3, 0.3):
            continue
        S._car(gy, gx, 0.005, rng.choice(S.CAR_COLS), rot, 1.55)
        placed += 1


# --------------------------------------------------------------------------
# parcel pads (clean, no sign: signs / sites / buildings are sprites drawn by the game)
# --------------------------------------------------------------------------
PAD_STYLE = {1: ("#9a7b52", ["#c9a06a", "#bf9660", "#d1aa74"]),
             2: ("#a08868", ["#c8a476", "#be9a6c", "#cfae80"]),
             3: ("#8f8c84", ["#cbbfa8", "#c2b69e", "#d2c7b2"])}


def parcel_pads(ctx):
    rim, tops = PAD_STYLE[ctx.stage]
    top = ground_mat("pad%d" % ctx.stage, tops, scale=2.0, fine=4, contrast=0.8)
    for p in SD.parcels(ctx.stage):
        if p["district"] != ctx.region:
            continue
        L = p["tiles"]
        x, y, _ = W(p["gx"], p["gy"])
        R.box((L, L, SD.LZ - 0.012), (x, y, 0.0), M(rim, 0.9), name="ground_padrim")
        R.box((L - 0.07, L - 0.07, 0.012), (x, y, SD.LZ - 0.012), top, name="ground_padtop")


# --------------------------------------------------------------------------
# wild pieces
# --------------------------------------------------------------------------
def pond(ctx, gx, gy, rx, ry, seed, rot=0.0, reeds=True, shore="#ead9a4"):
    poly = blob(gx, gy, rx, ry, seed, rot=rot)
    if not inside_region(ctx, poly, 0.45):
        return False
    add_water_body(ctx, poly, shore=shore, rim=0.28)
    if reeds:
        rng = random.Random(seed)
        names = ["grass_large", "grass_leafsLarge", "plant_flatTall", "grass"]
        for k in range(14):
            a = rng.uniform(0, 6.283)
            x, y = gx + math.cos(a) * rx * 1.05, gy + math.sin(a) * ry * 1.05
            if ctx.district(x, y) == ctx.region and not ctx.lot_hit(x, y, 0.2, 0.3):
                S.clone_at(ctx, tpl(ctx, rng.choice(names)), x, y, scale=rng.uniform(1.3, 1.9))
        for k in range(4):
            a = rng.uniform(0, 6.283)
            S.clone_at(ctx, tpl(ctx, rng.choice(["lily_large", "lily_small"])), gx + math.cos(a) * rx * 0.5,
                       gy + math.sin(a) * ry * 0.5, z=0.035, scale=1.4)
    return True


def try_pond(ctx, n, rx=(1.4, 2.4), ry=(1.0, 1.7), reeds=True, tries=60):
    rng = ctx.rng
    made = 0
    for _ in range(tries):
        gx, gy = rnd_pt(ctx, rng)
        a, b = rng.uniform(*rx), rng.uniform(*ry)
        if ctx.plot_dist(gx, gy) < a + 2 or ctx.road_dist(gx, gy, 3) < 3:
            continue
        if any(ctx.lot_hit(gx + dx, gy + dy, 0.4, 0.1) for dx in (-a, 0, a) for dy in (-b, 0, b)):
            continue
        if pond(ctx, gx, gy, a, b, rng.randrange(1000), rng.uniform(0, 3), reeds):
            ctx.placed.append((gx, gy, max(a, b)))
            made += 1
            if made >= n:
                break
    return made


def mound(ctx, gx, gy, r, h, col=("#62b446", "#58a83f", "#70c052"), seed=1):
    """A low grassy hill (flattened, smooth) with rocks on its shoulders."""
    import bmesh
    from mathutils import Matrix
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=3, radius=1.0)
    rng = random.Random(seed)
    for v in bm.verts:
        w = 1 + 0.12 * math.sin(3 * math.atan2(v.co.y, v.co.x) + rng.uniform(0, 3))
        v.co.x *= r * w
        v.co.y *= r * w * 0.85
        v.co.z = max(v.co.z, 0.0) * h
    me = bpy.data.meshes.new("ground_mound")
    bm.to_mesh(me)
    bm.free()
    for p in me.polygons:
        p.use_smooth = True
    ob = bpy.data.objects.new("ground_mound", me)
    ob.data.materials.append(ground_mat("mound%s" % col[0], list(col), scale=0.8, fine=3, contrast=1.2))
    bpy.context.scene.collection.objects.link(ob)
    ob.location = W(gx, gy, -0.02)
    ob.rotation_euler = (0, 0, rng.uniform(0, 3.14))
    return ob


def try_hills(ctx, n, r=(1.2, 2.0), h=(0.35, 0.6), rocks=True):
    rng = ctx.rng
    made = 0
    for _ in range(n * 40):
        gx, gy = rnd_pt(ctx, rng)
        rr, hh = rng.uniform(*r), rng.uniform(*h)
        pts = [(gx + rr * math.cos(a), gy + rr * math.sin(a)) for a in (0, 1.57, 3.14, 4.71)]
        if not inside_region(ctx, pts, 0.3) or not ctx.contained(gx, gy, rr, hh + 0.8):
            continue
        if ctx.road_dist(gx, gy, 3) < rr + 1 or ctx.plot_dist(gx, gy) < rr + 2 or ctx.in_water(gx, gy, rr):
            continue
        if any(ctx.lot_hit(px, py, 0.3, hh) for px, py in pts + [(gx, gy)]):
            continue
        if not ctx.free_for(gx, gy, rr + 0.3):
            continue
        ctx.placed.append((gx, gy, rr + 0.2))
        mound(ctx, gx, gy, rr, hh, seed=rng.randrange(999))
        if rocks:
            for k in range(rng.randint(2, 4)):
                a = rng.uniform(0, 6.283)
                d = rr * rng.uniform(0.2, 0.7)
                x, y = gx + math.cos(a) * d, gy + math.sin(a) * d
                z = hh * max(0.0, 1 - (d / rr) ** 2) ** 0.5 - 0.05
                S.clone_at(ctx, tpl(ctx, rng.choice(["rock_largeA", "rock_largeC", "rock_tallA", "rock_tallC",
                                                      "stone_tallB", "rock_largeE"])), x, y, z=z,
                           scale=rng.uniform(0.9, 1.5))
            for k in range(rng.randint(1, 3)):
                a = rng.uniform(0, 6.283)
                d = rr * rng.uniform(0.1, 0.5)
                x, y = gx + math.cos(a) * d, gy + math.sin(a) * d
                z = hh * max(0.0, 1 - (d / rr) ** 2) ** 0.5 - 0.04
                if ctx.contained(x, y, 0.4, 1.4 + z):
                    S.clone_at(ctx, tpl(ctx, rng.choice(S.PINES[:4])), x, y, z=z, scale=rng.uniform(0.9, 1.2))
        made += 1
        if made >= n:
            break
    return made


RUIN_COLS = {1: ["#d9c9a0", "#c9b48a", "#b8472c", "#a9a9a0"], 2: ["#f2e3c4", "#cfe3f5", "#c8453a", "#b9b5aa"],
             3: ["#a39d92", "#8d8880", "#b8a48a", "#6f6a64"]}


def ruin(ctx, gx, gy, seed, big=False):
    """Collapsed building: two broken wall corners, a rubble heap, planks, weeds (one merged batch per colour)."""
    rng = random.Random(seed)
    cols = RUIN_COLS[ctx.stage]
    wall = rng.choice(cols[:2])
    B = ctx.B
    wm = B.get("ruin_wall" + wall, M(wall, 0.85))
    dm = B.get("ruin_dark", M("#6f6a64", 0.9))
    s = 1.35 if big else 1.0
    L = rng.uniform(0.9, 1.3) * s
    hgt = rng.uniform(0.35, 0.6) * s
    # L-shaped broken corner (back two walls, so the heap in front stays visible)
    for k in range(5):
        t0, t1 = k / 5 * L, (k + 1) / 5 * L
        hh = hgt * rng.uniform(0.35, 1.0) * (1.0 - 0.6 * (k / 5))
        wm.slab(gx - L / 2 + t0, gy - L / 2, gx - L / 2 + t1, gy - L / 2 + 0.1, 0.0, hh)
        hh2 = hgt * rng.uniform(0.3, 1.0) * (1.0 - 0.6 * (k / 5))
        wm.slab(gx - L / 2, gy - L / 2 + t0, gx - L / 2 + 0.1, gy - L / 2 + t1, 0.0, hh2)
    # rubble
    for k in range(int(26 * s)):
        d = (rng.random() ** 0.7) * L * 0.5
        a = rng.uniform(0, 6.283)
        x, y = gx + math.cos(a) * d, gy + math.sin(a) * d
        sz = rng.uniform(0.06, 0.16) * s
        hh = 0.22 * s * max(0.0, 1 - d / (L * 0.5))
        mb = B.get("ruin_chunk%d" % (k % 4), M(cols[k % 4], 0.9))
        mb.slab(x - sz / 2, y - sz / 2, x + sz / 2, y + sz / 2, max(0.0, hh - sz * 0.5), hh + sz * 0.4)
    pm = B.get("ruin_plank", M("#8a5a33", 0.85))
    for k in range(3):
        x, y = gx + rng.uniform(-L / 3, L / 3), gy + rng.uniform(-L / 3, L / 3)
        if rng.random() < 0.5:
            pm.slab(x - 0.25, y - 0.03, x + 0.25, y + 0.03, 0.02, 0.05)
        else:
            pm.slab(x - 0.03, y - 0.25, x + 0.03, y + 0.25, 0.02, 0.05)
    dm.slab(gx - L / 2 - 0.02, gy - L / 2 - 0.02, gx + L / 2, gy + L / 2, 0.0, 0.006)


def try_ruins(ctx, n, big=False):
    rng = ctx.rng
    made = 0
    for _ in range(n * 40):
        gx, gy = rnd_pt(ctx, rng)
        r = 0.9 if not big else 1.2
        if not ctx.ok(gx, gy, road=1, plot=2.0, tall=True, h=0.7, r=r) or not ctx.free_for(gx, gy, r + 0.3):
            continue
        if not inside_region(ctx, [(gx - r, gy - r), (gx + r, gy + r), (gx - r, gy + r), (gx + r, gy - r)]):
            continue
        ctx.placed.append((gx, gy, r + 0.2))
        ruin(ctx, gx, gy, rng.randrange(9999), big)
        made += 1
        if made >= n:
            break
    return made


def ground_patches(ctx, n, cols, r=(0.6, 1.6), key="patch"):
    """Flat irregular patches (moss, dirt, gravel) on the region's ground, inside the region."""
    rng = ctx.rng
    for k in range(n):
        gx, gy = rnd_pt(ctx, rng)
        a, b = rng.uniform(*r), rng.uniform(*r) * 0.8
        poly = blob(gx, gy, a, b, rng.randrange(999), wobble=0.25, rot=rng.uniform(0, 3))
        if not inside_region(ctx, poly) or ctx.in_water(gx, gy, max(a, b)):
            continue
        if any((math.floor(x), math.floor(y)) in ctx.roads for x, y in poly):
            continue
        c = cols[k % len(cols)]
        ctx.B.get(key + c, ground_mat(key + c, [c, c, c], scale=1.2, fine=3, contrast=1.0)).poly(poly, 0.002 + 0.0004 * (k % 3))


def logs(ctx, n):
    scatter_models(ctx, n, ["log", "log_large", "stump_old", "stump_round", "stump_roundDetailed"], (1.2, 1.7),
                   rmin=0.5, plot=1.8)


# --------------------------------------------------------------------------
# developed pieces
# --------------------------------------------------------------------------
def fields(ctx, n, sizes=((4, 3), (3, 3), (3, 2)), fence=None, hay=None):
    """Fenced crop fields on free grass of the region."""
    rng = ctx.rng
    made = 0
    for _ in range(n * 60):
        gx, gy = rnd_pt(ctx, rng)
        nx, ny = rng.choice(sizes)
        fgx, fgy = int(gx), int(gy)
        cells_ = [(fgx + a + 0.5, fgy + b + 0.5) for a in range(nx) for b in range(ny)]
        if not inside_region(ctx, cells_ + [(fgx - 0.2, fgy - 0.2), (fgx + nx + 0.2, fgy + ny + 0.2)]):
            continue
        if any(ctx.road_dist(x, y, 1) < 1 or ctx.plot_dist(x, y) < 1.6 or ctx.in_water(x, y, 0.5)
               or ctx.lot_hit(x, y, 0.5, 0.3) for x, y in cells_):
            continue
        if not all(ctx.free_for(x, y, 0.4) for x, y in cells_[::2]):
            continue
        for x, y in cells_:
            ctx.placed.append((x, y, 0.45))
        S.build_field(ctx, fgx, fgy, nx, ny, fence, hay, rng)
        made += 1
        if made >= n:
            break
    return made


def orchard(ctx, n, names=("tree_default", "tree_oak", "tree_fat"), rows=(3, 4), cols=(3, 4)):
    """Rows of small fruit trees on a grass square (with a low fence)."""
    rng = ctx.rng
    made = 0
    for _ in range(n * 60):
        gx, gy = rnd_pt(ctx, rng)
        nr, nc = rng.choice(rows), rng.choice(cols)
        pts = [(gx + a * 0.9, gy + b * 0.9) for a in range(nr) for b in range(nc)]
        if not inside_region(ctx, pts, 0.4):
            continue
        if any(not ctx.ok(x, y, road=1, plot=1.8, h=1.1, r=0.3) or not ctx.free_for(x, y, 0.4) for x, y in pts):
            continue
        nm = rng.choice(names)
        for x, y in pts:
            ctx.placed.append((x, y, 0.42))
            S.clone_at(ctx, tpl(ctx, nm), x, y, scale=rng.uniform(0.62, 0.75))
            if rng.random() < 0.6:
                fr = ctx.B.get("fruit", M(rng.choice(["#e8402f", "#f2a02a"]), 0.5))
                for k in range(3):
                    a = rng.uniform(0, 6.28)
                    fr.slab(x + math.cos(a) * 0.3, y + math.sin(a) * 0.3, x + math.cos(a) * 0.3 + 0.05,
                            y + math.sin(a) * 0.3 + 0.05, 0.0, 0.05)
        made += 1
        if made >= n:
            break
    return made


def houses(ctx, n, models, scale=(1.25, 1.45), rmin=0.95, dmin=1, dmax=3, plot=2.2, h=1.6):
    """stage_env_scenes.place_houses on the region's tiles (silhouettes kept inside the region)."""
    rng = ctx.rng
    placed = 0
    for _ in range(n * 80):
        gx, gy = rnd_pt(ctx, rng)
        rd = ctx.road_dist(gx, gy, dmax + 1)
        if rd < dmin or rd > dmax:
            continue
        if not ctx.ok(gx, gy, road=1, plot=plot, tall=True, water=1.2, r=rmin * 0.8, h=h):
            continue
        if not ctx.free_for(gx, gy, rmin) or ctx.lot_hit(gx, gy, rmin, h):
            continue
        ctx.placed.append((gx, gy, rmin))
        front = S.nearest_road_dir(ctx, gx, gy)
        k = rng.randrange(len(S.ROOFS))
        t = S.house_template(ctx, rng.choice(models), S.ROOFS[k], S.WALLS[k])
        Templates.clone(t, W(gx, gy), S.FRONT_ROT[front], rng.uniform(*scale))
        placed += 1
        if placed >= n:
            break
    return placed


def windmills(ctx, n):
    rng = ctx.rng
    made = 0
    for _ in range(n * 80):
        gx, gy = rnd_pt(ctx, rng)
        if not ctx.ok(gx, gy, road=2, plot=3.0, tall=True, h=3.1, r=0.6) or not ctx.free_for(gx, gy, 1.0):
            continue
        ctx.placed.append((gx, gy, 1.0))
        S.clone_at(ctx, tpl(ctx, "windmill", "city-kit-industrial"), gx, gy, rot=rng.choice([0, 90, 180, 270]) + 30,
                   scale=1.3)
        made += 1
        if made >= n:
            break
    return made


def towers(ctx, n, lo=0.38, hi=0.86, scale_sky=(1.0, 1.25), maxh=6.0):
    """stage_env_scenes.place_towers restricted to the region (silhouette and shadow inside it)."""
    rng = ctx.rng
    T = ctx.T
    placed = 0
    for _ in range(n * 120):
        gx, gy = rnd_pt(ctx, rng)
        u = rng.random()
        if u < lo:
            name, sc = rng.choice(S.SKY_MODELS), rng.uniform(*scale_sky)
        elif u < hi:
            name, sc = rng.choice(S.MID_MODELS), rng.uniform(1.45, 1.8)
        else:
            name, sc = rng.choice(S.LOW_MODELS), rng.uniform(1.6, 2.3)
        hh = S.TOWER_H.get(name, 2.0) * sc
        if hh > maxh:
            continue
        hw = (S.TOWER_HW[name] if name in S.TOWER_HW else 0.27) * sc
        if not ctx.ok(gx, gy, road=1, plot=2.0 + hw * 0.5, tall=True, water=hw + 0.9, h=hh, gap=hw + 0.12, r=hw):
            continue
        if not ctx.free_for(gx, gy, hw * 1.05) or ctx.lot_hit(gx, gy, hw, hh):
            continue
        ctx.placed.append((gx, gy, hw * 1.05))
        front = S.nearest_road_dir(ctx, gx, gy)
        tint = rng.choice(S.TINTS)
        rules = [R.wall_rule(tint)] if tint else None
        t = T.get("city-kit-commercial", name, recolor=rules, key="t%s" % tint)
        Templates.clone(t, W(gx, gy), S.FRONT_ROT[front], sc)
        placed += 1
        if placed >= n:
            break
    return placed


def parks(ctx, n, size=3, trees_n=5, benches=True):
    """Grass squares with trees, bushes and benches (city / town filler)."""
    rng = ctx.rng
    grass = ctx.B.get("park", ground_mat("park", ["#6cc04a", "#5fb344", "#80d054"], scale=0.6, fine=3, contrast=1.0))
    made = 0
    for _ in range(n * 200):
        gx, gy = rnd_pt(ctx, rng)
        ox, oy = math.floor(gx), math.floor(gy)
        cells_ = [(ox + a + 0.5, oy + b + 0.5) for a in range(size) for b in range(size)]
        if not inside_region(ctx, cells_):
            continue
        if any((math.floor(x), math.floor(y)) in ctx.roads or ctx.plot_dist(x, y) < 1.6 or ctx.in_water(x, y, 0.6)
               or ctx.lot_hit(x, y, 0.5, 1.4) for x, y in cells_):
            continue
        if not all(ctx.free_for(x, y, 0.5) for x, y in cells_) or not ctx.contained(ox + size / 2, oy + size / 2, 1.0, 1.4):
            continue
        for x, y in cells_:
            ctx.placed.append((x, y, 0.5))
        grass.quad(ox + 0.06, oy + 0.06, ox + size - 0.06, oy + size - 0.06, 0.004)
        for _k in range(trees_n):
            tx, ty = ox + rng.uniform(0.35, size - 0.35), oy + rng.uniform(0.35, size - 0.35)
            S.clone_at(ctx, tpl(ctx, rng.choice(S.ROUND + ["tree_pineRoundA"])), tx, ty, scale=rng.uniform(0.85, 1.15))
        bs = bushes(ctx)
        for _k in range(4):
            bx, by = ox + rng.uniform(0.2, size - 0.2), oy + rng.uniform(0.2, size - 0.2)
            S.clone_obj(rng.choice(bs), W(bx, by), rng.uniform(0, 360), rng.uniform(1.2, 1.7))
        if benches:
            wood = ctx.B.get("bench", M("#b27a46", 0.7))
            for k in range(2):
                bx, by = ox + size * (0.3 + 0.4 * k), oy + 0.25
                wood.slab(bx - 0.15, by - 0.04, bx + 0.15, by + 0.04, 0.06, 0.09)
        made += 1
        if made >= n:
            break
    return made


def plazas(ctx, n, size=2):
    """Paved squares with planters, small trees and benches (developed city blocks)."""
    rng = ctx.rng
    pave = ctx.B.get("plaza", ground_mat("plaza", ["#e3dccd", "#d6cfbf", "#ebe5d8"], scale=3.0, fine=6, contrast=0.6))
    seam = ctx.B.get("plaza_seam", M("#bdb5a3", 0.9))
    made = 0
    for _ in range(n * 120):
        gx, gy = rnd_pt(ctx, rng)
        ox, oy = math.floor(gx), math.floor(gy)
        cells_ = [(ox + a + 0.5, oy + b + 0.5) for a in range(size) for b in range(size)]
        if not inside_region(ctx, cells_):
            continue
        if any((math.floor(x), math.floor(y)) in ctx.roads or ctx.plot_dist(x, y) < 1.6
               or ctx.in_water(x, y, 0.4) for x, y in cells_):
            continue
        if any(abs(x - l[0]) < l[2] + 0.55 and abs(y - l[1]) < l[2] + 0.55 for x, y in cells_ for l in ctx.lots):
            continue
        if not all(ctx.free_for(x, y, 0.45) for x, y in cells_):
            continue
        for x, y in cells_:
            ctx.placed.append((x, y, 0.45))
        pave.quad(ox + 0.04, oy + 0.04, ox + size - 0.04, oy + size - 0.04, 0.005)
        for k in range(1, size * 3):
            t = ox + k / 3.0
            seam.quad(t - 0.006, oy + 0.04, t + 0.006, oy + size - 0.04, 0.0056)
            t = oy + k / 3.0
            seam.quad(ox + 0.04, t - 0.006, ox + size - 0.04, t + 0.006, 0.0056)
        pl = ctx.B.get("planter", M("#9a9890", 0.8))
        bs = S.parks_bushes(ctx)
        for (px_, py_) in ((ox + 0.35, oy + 0.35), (ox + size - 0.35, oy + size - 0.35)):
            pl.slab(px_ - 0.16, py_ - 0.16, px_ + 0.16, py_ + 0.16, 0.0, 0.1)
            if not ctx.lot_hit(px_, py_, 0.3, 1.0):
                S.clone_at(ctx, tpl(ctx, rng.choice(["tree_small", "tree_default", "tree_simple"])), px_, py_, z=0.1,
                           scale=rng.uniform(0.7, 0.85))
            else:
                S.clone_obj(rng.choice(bs), W(px_, py_, 0.1), rng.uniform(0, 360), 1.3)
        wood = ctx.B.get("bench", M("#b27a46", 0.7))
        bx, by = ox + size / 2, oy + 0.3
        wood.slab(bx - 0.18, by - 0.04, bx + 0.18, by + 0.04, 0.06, 0.09)
        made += 1
        if made >= n:
            break
    return made


# ==========================================================================
# VILLAGE
# ==========================================================================
def village_core(ctx):
    fence, hay = ctx.fence, ctx.hay
    fields(ctx, 1, sizes=((3, 3), (3, 2)), fence=fence, hay=hay)
    trees(ctx, per_tile(ctx, 0.20), S.ROUND + S.PINES + S.PINES[:3], scale=(1.0, 1.5), rmin=0.8, clear=2.0, ramp=3.5)
    trees(ctx, per_tile(ctx, 0.05), S.ROUND, scale=(0.9, 1.25), rmin=1.4, clear=1.0, ramp=1.0, minprob=0.35)
    scatter_prims(ctx, per_tile(ctx, 0.11), bushes(ctx), (1.3, 2.1), rmin=0.5)
    scatter_models(ctx, per_tile(ctx, 0.04), ["stone_largeA", "stone_largeB", "stone_largeC", "stone_smallA",
                                               "stone_smallD", "stone_smallH", "stone_smallG"], (0.55, 1.1), rmin=0.6, plot=1.8)
    scatter_models(ctx, per_tile(ctx, 0.02), ["stump_round", "stump_old", "log_stack", "log"], (1.3, 1.9), rmin=0.6,
                   plot=2.0)
    scatter_models(ctx, per_tile(ctx, 0.11), ["flower_redA", "flower_yellowA", "flower_purpleA", "flower_redB",
                                               "flower_yellowB", "flower_purpleB", "flower_redC", "flower_yellowC"],
                   (1.0, 1.5), rmin=0.18, plot=1.25)
    tufts(ctx, per_tile(ctx, 0.65))
    region_fences(ctx, fence, 20)


def village_wild(ctx, d):
    ground_patches(ctx, per_tile(ctx, 0.06), ["#5aa83e", "#66b548", "#4f9a3a"], key="moss")
    if d == "north":
        try_pond(ctx, 1, rx=(2.2, 2.8), ry=(1.4, 1.8))
        try_hills(ctx, 2)
    elif d == "west":
        try_hills(ctx, 3, r=(1.1, 1.8))
    elif d == "east":
        try_pond(ctx, 1, rx=(1.6, 2.2), ry=(1.1, 1.4))
        try_hills(ctx, 1, r=(1.0, 1.4))
    else:
        try_pond(ctx, 2, rx=(1.4, 2.0), ry=(0.9, 1.3))
        try_ruins(ctx, 2)
    logs(ctx, per_tile(ctx, 0.05))
    forest(ctx, 3, S.PINES + S.PINES[:3] + S.ROUND + ["tree_cone", "tree_pineTallA"], scale=(1.0, 1.55), rmin=0.58,
           fall=0.05, edge=1.0)
    scatter_prims(ctx, per_tile(ctx, 0.35), bushes(ctx, ("#4aa84a", "#3f9a44", "#58b84a")), (1.3, 2.2), rmin=0.3)
    scatter_models(ctx, per_tile(ctx, 0.06), ["rock_largeA", "rock_largeB", "rock_smallA", "rock_smallC", "stone_largeB",
                                               "stone_smallD"], (0.7, 1.3), rmin=0.35)
    scatter_models(ctx, per_tile(ctx, 0.08), ["mushroom_red", "mushroom_redGroup", "mushroom_tanGroup", "plant_bush",
                                               "plant_bushSmall", "grass_large", "plant_bushLarge"], (1.2, 1.8), rmin=0.2)
    scatter_models(ctx, per_tile(ctx, 0.06), ["flower_purpleA", "flower_yellowB", "flower_redC"], (1.0, 1.4), rmin=0.15)
    tufts(ctx, per_tile(ctx, 1.2), "#4f9d42")


def village_dev(ctx, d):
    fence, hay = ctx.fence, ctx.hay
    cottages = ["building-type-a", "building-type-h", "building-type-i", "building-type-p", "building-type-q",
                "building-type-g", "building-type-e"]
    if d == "north":
        fields(ctx, 2, fence=fence, hay=hay)
        orchard(ctx, 1)
    elif d == "west":
        orchard(ctx, 1)
        fields(ctx, 1, sizes=((3, 2), (2, 3)), fence=fence, hay=hay)
    elif d == "east":
        windmills(ctx, 1)
        fields(ctx, 1, sizes=((3, 3), (3, 2)), fence=fence, hay=hay)
    else:
        try_pond(ctx, 1, rx=(1.3, 1.7), ry=(0.9, 1.1), reeds=True)
        orchard(ctx, 1, rows=(2, 3), cols=(3,))
    houses(ctx, per_tile(ctx, 0.06), cottages, scale=(1.1, 1.3), rmin=0.85, dmin=1, dmax=2)
    houses(ctx, per_tile(ctx, 0.03), cottages, scale=(1.05, 1.2), rmin=0.85, dmin=2, dmax=4)
    trees(ctx, per_tile(ctx, 0.10), S.ROUND + S.PINES[:3], scale=(0.95, 1.3), rmin=0.9, clear=1.5, ramp=2.5)
    scatter_prims(ctx, per_tile(ctx, 0.16), bushes(ctx, flower="#ff7aa8"), (1.3, 2.0), rmin=0.4)
    scatter_models(ctx, per_tile(ctx, 0.16), ["flower_redA", "flower_yellowA", "flower_purpleA", "flower_redB",
                                               "flower_yellowC"], (1.0, 1.5), rmin=0.16, plot=1.25)
    scatter_prims(ctx, per_tile(ctx, 0.015), [hay], (1.2, 1.4), rmin=0.5)
    tufts(ctx, per_tile(ctx, 0.5))
    region_fences(ctx, fence, 16, p=0.4)


# ==========================================================================
# TOWN
# ==========================================================================
def town_core(ctx):
    n = houses(ctx, per_tile(ctx, 0.12), S.HOUSE_MODELS, dmin=1, dmax=4, rmin=0.95, plot=2.0)
    n += houses(ctx, per_tile(ctx, 0.04), S.HOUSE_MODELS, dmin=3, dmax=8, rmin=0.95, plot=2.2)
    log("   town core houses %d" % n)
    trees(ctx, per_tile(ctx, 0.05), S.ROUND + ["tree_pineRoundA", "tree_fat"], scale=(0.9, 1.3), rmin=1.0, clear=0.0,
          ramp=1.0, minprob=0.5)
    trees(ctx, per_tile(ctx, 0.17), S.ROUND + ["tree_pineRoundA", "tree_pineRoundC", "tree_fat"], scale=(0.9, 1.3),
          rmin=1.0, clear=1.2, ramp=3.0)
    scatter_prims(ctx, per_tile(ctx, 0.11), bushes(ctx, ("#58b84a", "#4aa84a", "#6cc455"), "#ff7aa8"), (1.3, 2.0),
                  rmin=0.5, plot=1.4)
    scatter_models(ctx, per_tile(ctx, 0.09), ["flower_redA", "flower_yellowA", "flower_purpleA", "flower_redB",
                                               "flower_yellowB"], (1.0, 1.4), rmin=0.18, plot=1.25)
    scatter_models(ctx, per_tile(ctx, 0.025), ["stone_largeA", "stone_largeC", "stone_smallA", "stone_smallH"],
                   (0.6, 1.0), rmin=0.6, plot=1.8)
    tufts(ctx, per_tile(ctx, 0.45), "#62b44e", (1.3, 2.2))
    S.place_lamps(ctx, "light-square", 2.0, every=3)
    region_cars(ctx, per_tile(ctx, 0.025))


def town_wild(ctx, d):
    ground_patches(ctx, per_tile(ctx, 0.06), ["#68b84c", "#5aa843", "#8fbf5a"], key="moss")
    if d == "north":
        try_pond(ctx, 1, rx=(2.4, 3.0), ry=(1.5, 1.9))
        try_ruins(ctx, 2)
    elif d == "west":
        try_ruins(ctx, 3)
        try_pond(ctx, 1, rx=(1.2, 1.6), ry=(0.8, 1.1))
    elif d == "east":
        try_hills(ctx, 2, r=(1.1, 1.6))
        try_ruins(ctx, 2)
    else:
        try_pond(ctx, 1, rx=(2.0, 2.6), ry=(1.2, 1.6))
        try_ruins(ctx, 2)
    logs(ctx, per_tile(ctx, 0.04))
    forest(ctx, 2, S.ROUND + S.PINES[:4] + ["tree_detailed", "tree_oak"], scale=(0.95, 1.5), rmin=0.62, fall=0.06,
           edge=1.0)
    scatter_prims(ctx, per_tile(ctx, 0.35), bushes(ctx, ("#4aa84a", "#58b84a", "#3f9a44")), (1.4, 2.3), rmin=0.3)
    scatter_models(ctx, per_tile(ctx, 0.08), ["grass_large", "grass_leafsLarge", "plant_bushLarge", "plant_bush"],
                   (1.3, 1.9), rmin=0.2)
    scatter_models(ctx, per_tile(ctx, 0.04), ["rock_largeA", "rock_smallA", "stone_largeB"], (0.7, 1.2), rmin=0.35)
    tufts(ctx, per_tile(ctx, 1.1), "#58a846")


def town_dev(ctx, d):
    parks(ctx, 2 if d in ("north", "south") else 1, size=3, trees_n=4)
    n = houses(ctx, per_tile(ctx, 0.12), S.HOUSE_MODELS, dmin=1, dmax=3, rmin=0.95, plot=2.0)
    n += houses(ctx, per_tile(ctx, 0.10), S.HOUSE_MODELS, dmin=2, dmax=8, rmin=0.95, plot=2.0)
    log("   town %s houses %d" % (d, n))
    trees(ctx, per_tile(ctx, 0.14), S.ROUND + ["tree_pineRoundA", "tree_fat"], scale=(0.9, 1.25), rmin=1.0, clear=1.2,
          ramp=2.5)
    scatter_prims(ctx, per_tile(ctx, 0.10), bushes(ctx, ("#58b84a", "#4aa84a", "#6cc455"), "#ff7aa8"), (1.3, 2.0),
                  rmin=0.5, plot=1.4)
    scatter_models(ctx, per_tile(ctx, 0.08), ["flower_redA", "flower_yellowA", "flower_purpleA", "flower_redB"],
                   (1.0, 1.4), rmin=0.18, plot=1.25)
    tufts(ctx, per_tile(ctx, 0.4), "#62b44e", (1.3, 2.2))
    S.place_lamps(ctx, "light-square", 2.0, every=3)
    region_cars(ctx, per_tile(ctx, 0.03))


# ==========================================================================
# CITY
# ==========================================================================
BAY_Y = 300          # frame px: the bay fills the frame above this line (north district, both worlds)


def bay(ctx):
    """Water strip along the top edge of the north district with a quay (identical in both worlds)."""
    pts = []
    i0, i1, j0, j1 = SD.tile_range(ctx.stage)
    wat = ctx.B.get("water_bay", ground_mat("bay", ["#2a95e6", "#35a6f0", "#46b8f6"], scale=0.35, fine=2, rough=0.12,
                                            contrast=0.8))
    quay = ctx.B.get("quay", M("#c3beb1", 0.85))
    edge = ctx.B.get("quay_edge", M("#8f8a80", 0.85))
    for (i, j), d in ctx.tiles.items():
        if d != "north":
            continue
        cx, cy = SD.project(ctx.stage, i + 0.5, j + 0.5)
        if cy < BAY_Y:
            wat.quad(i, j, i + 1, j + 1, 0.03)
            ctx.water.append([(i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1)])
        elif cy < BAY_Y + 64 + 1:
            quay.slab(i, j, i + 1, j + 1, 0.0, 0.12)
    # quay edge stones along the water side
    for (i, j), d in ctx.tiles.items():
        if d != "north":
            continue
        cx, cy = SD.project(ctx.stage, i + 0.5, j + 0.5)
        if BAY_Y <= cy < BAY_Y + 65:
            for di, dj in ((-1, 0), (0, -1)):
                n = (i + di, j + dj)
                if n in ctx.tiles and SD.project(ctx.stage, n[0] + 0.5, n[1] + 0.5)[1] < BAY_Y:
                    if di:
                        edge.slab(i, j, i + 0.06, j + 1, 0.0, 0.14)
                    else:
                        edge.slab(i, j, i + 1, j + 0.06, 0.0, 0.14)


def city_core(ctx):
    parks(ctx, per_tile(ctx, 0.012), size=3, trees_n=5)
    n = towers(ctx, per_tile(ctx, 0.40))
    n += towers(ctx, per_tile(ctx, 0.20), lo=0.0, hi=0.5)
    log("   city core towers %d" % n)
    plazas(ctx, per_tile(ctx, 0.012))
    trees(ctx, per_tile(ctx, 0.05), S.ROUND + ["tree_pineRoundA", "tree_fat"], scale=(0.9, 1.2), rmin=1.1, clear=1.3,
          ramp=2.0)
    S.place_lamps(ctx, "light-curved", 2.1, every=2)
    region_cars(ctx, per_tile(ctx, 0.05))
    scatter_prims(ctx, per_tile(ctx, 0.06), S.parks_bushes(ctx), (1.3, 1.9), rmin=0.45, plot=1.8)


def city_wild(ctx, d):
    ground_patches(ctx, per_tile(ctx, 0.12), ["#a89a80", "#9a8c72", "#b4a88e", "#8f9a6a", "#7f8f5a"], r=(0.5, 1.5),
                   key="dirt")
    try_ruins(ctx, per_tile(ctx, 0.06), big=True)
    try_ruins(ctx, per_tile(ctx, 0.05))
    if d in ("south", "east"):
        try_pond(ctx, 1, rx=(1.2, 1.8), ry=(0.8, 1.2), reeds=True, tries=40)
    forest(ctx, 1, ["tree_small", "tree_simple", "tree_default_dark", "tree_detailed_dark", "tree_fat_darkh",
                    "tree_blocks_dark"], scale=(0.7, 1.1), rmin=0.6, h=1.3, p=0.65, edge=1.0)
    scatter_prims(ctx, per_tile(ctx, 0.25), bushes(ctx, ("#6a9a3a", "#5f8f3a", "#7aa848")), (1.0, 1.7), rmin=0.28)
    scatter_models(ctx, per_tile(ctx, 0.10), ["grass_large", "grass_leafsLarge", "plant_flatTall", "plant_bush"],
                   (1.2, 1.8), rmin=0.2)
    scatter_models(ctx, per_tile(ctx, 0.04), ["construction-barrier", "construction-cone", "construction-fence",
                                               "dumpster"], (1.4, 1.9), rmin=0.4, pack="city-kit-roads")
    scatter_models(ctx, per_tile(ctx, 0.02), ["shipping-container-a", "shipping-container-b"], (1.2, 1.5), rmin=0.8,
                   pack="city-kit-industrial", tall=True, h=0.6)
    tufts(ctx, per_tile(ctx, 0.9), "#7a9a48", (1.2, 2.0))


def city_dev(ctx, d):
    parks(ctx, 1 if d in ("west", "east") else 2, size=3, trees_n=5)
    n = towers(ctx, per_tile(ctx, 0.45))
    n += towers(ctx, per_tile(ctx, 0.25), lo=0.0, hi=0.4)
    plazas(ctx, per_tile(ctx, 0.03), size=2)
    log("   city %s towers %d" % (d, n))
    trees(ctx, per_tile(ctx, 0.04), S.ROUND + ["tree_pineRoundA"], scale=(0.9, 1.2), rmin=1.1, clear=1.3, ramp=2.0)
    S.place_lamps(ctx, "light-curved", 2.1, every=2)
    region_cars(ctx, per_tile(ctx, 0.06))
    scatter_prims(ctx, per_tile(ctx, 0.06), S.parks_bushes(ctx), (1.3, 1.9), rmin=0.45, plot=1.8)


# ==========================================================================
# world driver
# ==========================================================================
GROUND = {
    1: lambda: ground_mat("grass", ["#6cc04a", "#5fb344", "#80d054"], scale=0.45, fine=3.5, contrast=1.4),
    2: lambda: ground_mat("lawn", ["#7ccd58", "#6fc24b", "#8bd864"], scale=0.4, fine=3.5, contrast=1.1),
    3: lambda: ground_mat("concrete", ["#a9a7a0", "#9d9b95", "#b4b2aa"], scale=0.5, fine=3, contrast=0.9),
}
RECIPES = {1: (village_core, village_wild, village_dev), 2: (town_core, town_wild, town_dev),
           3: (city_core, city_wild, city_dev)}


def build_world(ctx):
    st = ctx.stage
    ctx.set_region(None)
    add_ground(ctx, GROUND[st]())
    if st == 1:
        S.build_roads_dirt(ctx, ctx.rng)
    elif st == 2:
        S.build_roads_paved(ctx, ctx.rng)
    else:
        S.build_roads_paved(ctx, ctx.rng, asphalt="#4a505d", zebra=True)
    ctx.fence = S.fence_template()
    ctx.hay = S.haystack_template()
    core, wild, dev = RECIPES[st]
    if st == 3:
        ctx.set_region("north", seed=1000 * st + 999)
        bay(ctx)                                  # same in both worlds (north tiles only)
    ctx.set_region("core", seed=1000 * st + 1)
    parcel_pads(ctx)
    core(ctx)
    for k, d in enumerate(SD.DISTRICTS):
        ctx.set_region(d, seed=1000 * st + 10 * (k + 1) + (0 if ctx.mode == "wild" else 5))
        if ctx.mode == "wild":
            wild(ctx, d)
        else:
            parcel_pads(ctx)
            dev(ctx, d)
    ctx.set_region(None)


def render_world(stage, mode, samples, tmp):
    pv = float(getattr(C.ARGS, "preview", 0) or 0)
    res = (int(FW * pv), int(FH * pv)) if pv else (FW, FH)
    C.STATE["denoise_quality"] = "FAST"
    C.new_stage_scene(SD.camera_shift(stage), res, samples, False, ortho=SD.ORTHO_SCALE)
    C.STATE["denoise_quality"] = "BALANCED"
    bpy.context.scene.cycles.tile_size = 1024
    ctx = Ctx(stage, seed=100 + stage, mode=mode)
    t0 = time.time()
    build_world(ctx)
    ctx.B.build()
    log("stage %d %s world built in %.1fs (%d objects)" % (stage, mode, time.time() - t0, len(bpy.context.scene.objects)))
    out = os.path.join(tmp, "world_s%d_%s%s.png" % (stage, mode, "_pv" if pv else ""))
    dt = C.render_safe(out, bevel=False)
    log("stage %d %s render %.1fs" % (stage, mode, dt))
    return out


def sprite_tops(assets):
    """Height (px above the anchor) of the tallest S / L building sprite in customers.json (None when missing)."""
    cj = os.path.join(assets, "sprites", "customers.json")
    if not os.path.exists(cj):
        return {}
    sp = json.load(open(cj, encoding="utf-8")).get("sprites", {})
    tops = {}
    for k, v in sp.items():
        if k.startswith("b_university") or k == "site_L":
            tops["L"] = max(tops.get("L", 0), v["anchor"][1])
        elif k.startswith("b_") or k == "site_S":
            tops["S"] = max(tops.get("S", 0), v["anchor"][1])
    return {k: round(v + 6, 1) for k, v in tops.items()}


def run(args, stages):
    for st in stages:
        sdir = os.path.join(args.assets, "stages", "stage%d" % st)
        t0 = time.time()
        wild = render_world(st, "wild", max(16, args.samples * 2 // 3), args.tmp)
        dev = render_world(st, "dev", max(16, args.samples * 2 // 3), args.tmp)
        if getattr(args, "preview", 0):
            continue
        rf = os.path.join(args.tmp, "districts_s%d.json" % st)
        cmd = [args.pyexe, "-I", os.path.join(C.TOOLS, "pack_districts.py"), str(st), wild, dev, sdir, rf]
        p = subprocess.run(cmd, capture_output=True, text=True)
        if p.returncode != 0:
            raise RuntimeError("pack_districts failed: " + p.stderr[-800:])
        log(p.stdout.strip())
        res = json.load(open(rf, encoding="utf-8"))
        layers = {k: v for k, v in res.items() if k.startswith("d_")}
        data = SD.city_json(st, layers, sprite_tops(args.assets))
        with open(os.path.join(sdir, "city.json"), "w", encoding="utf-8") as f:
            json.dump(data, f, indent=1)
        log("stage %d world done in %.1fs" % (st, time.time() - t0))
