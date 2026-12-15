"""Scene pieces of the stage worlds (roads, trees, fields, houses, towers, parks ...) used by tools/stage_world.py
(the recipes of the wild / developed worlds of village, town and city).  See stage_env.py."""
import math
import random

import bpy
import bmesh
from mathutils import Vector, Matrix

import render_sprites as R
from render_sprites import M, hexcol, hierarchy, import_model, group
import scene_def as SD
import stage_core as C
from stage_env import (Ctx, Batch, Templates, ground_mat, water_mat, add_ground, add_water_body, stream, scatter,
                       whole_view, clone_at, blob, inflate, px_to_grid, gp, W, point_in_poly, log)

NAT = "nature-kit"
try:                                    # tiny low-poly car from the other agent's building kit (optional)
    from models_new import car as _car
except Exception:
    _car = None
FW, FH = SD.FRAME_W, SD.FRAME_H


# --------------------------------------------------------------------------
# small instance templates built from primitives
# --------------------------------------------------------------------------
def mesh_template(name, build, mat_list):
    """Create one hidden object from bmesh builder `build(bm, mat_index_setter)`; clone with clone_obj."""
    bm = bmesh.new()
    build(bm)
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    for p in me.polygons:
        p.use_smooth = False
    for m in mat_list:
        me.materials.append(m)
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    ob.hide_render = True
    ob.location = (0, 0, -60)
    return ob


def clone_obj(tpl, pos, rot_z=0.0, scale=1.0):
    n = tpl.copy()
    n.hide_render = False
    bpy.context.scene.collection.objects.link(n)
    n.location = pos
    n.rotation_euler = (0, 0, math.radians(rot_z))
    n.scale = (scale, scale, scale)
    return n


def _box(bm, cx, cy, z0, sx, sy, sz, mi=0, rot=0.0):
    c, s = math.cos(rot), math.sin(rot)
    pts = []
    for dz in (0, 1):
        for (ux, uy) in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
            x, y = ux * sx / 2, uy * sy / 2
            pts.append(bm.verts.new((cx + x * c - y * s, cy + x * s + y * c, z0 + dz * sz)))
    for f in ((0, 3, 2, 1), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)):
        face = bm.faces.new([pts[i] for i in f])
        face.material_index = mi


def fence_template():
    def build(bm):
        for x in (-0.46, 0.0, 0.46):
            _box(bm, x, 0, 0, 0.06, 0.06, 0.34, 0)
        for z in (0.10, 0.22):
            _box(bm, 0, 0, z, 0.96, 0.03, 0.045, 1)
    return mesh_template("fence_tpl", build, [M("#9a6a3e", 0.85), M("#c28a4f", 0.85)])


def haystack_template():
    def build(bm):
        n = 12
        for k in range(n):
            pass
        bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=n, radius1=0.30, radius2=0.30, depth=0.34,
                              matrix=Matrix.Translation((0, 0, 0.17)))
        bmesh.ops.create_icosphere(bm, subdivisions=2, radius=0.30,
                                   matrix=Matrix.Translation((0, 0, 0.34)) @ Matrix.Diagonal((1, 1, 0.8, 1)))
    return mesh_template("hay_tpl", build, [M("#eab640", 0.9)])


def bush_template(col="#58b84a", flower=None, name="bush_tpl"):
    def build(bm):
        for (x, y, z, r) in ((0, 0, 0.12, 0.17), (0.15, 0.05, 0.09, 0.12), (-0.12, 0.09, 0.09, 0.12),
                             (0.02, -0.14, 0.09, 0.11)):
            bmesh.ops.create_icosphere(bm, subdivisions=2, radius=r,
                                       matrix=Matrix.Translation((x, y, z)) @ Matrix.Diagonal((1, 1, 0.82, 1)))
        if flower:
            for (x, y, z) in ((0.12, 0.13, 0.22), (-0.1, 0.16, 0.2), (0.05, -0.2, 0.18), (-0.16, -0.06, 0.2),
                              (0.2, -0.05, 0.17)):
                bmesh.ops.create_icosphere(bm, subdivisions=1, radius=0.03, matrix=Matrix.Translation((x, y, z)))
    mats = [M(col, 0.9)]
    return mesh_template(name, build, mats)


def tuft_template(col="#5fb04c"):
    def build(bm):
        for k in range(4):
            a = k * 1.7
            h = 0.10 + 0.04 * (k % 2)
            _box(bm, math.cos(a) * 0.03, math.sin(a) * 0.03, 0, 0.018, 0.018, h, 0, rot=a)
    return mesh_template("tuft_tpl", build, [M(col, 0.9)])


# --------------------------------------------------------------------------
# roads
# --------------------------------------------------------------------------
def road_edges(ctx, i, j, k):
    """neighbouring tile membership helper"""
    r = ctx.roads
    return {"gx-": (i - 1, j) in r, "gx+": (i + 1, j) in r, "gy-": (i, j - 1) in r, "gy+": (i, j + 1) in r}


def build_roads_dirt(ctx, rng):
    B = ctx.B
    dirt = B.get("road_dirt", ground_mat("dirt", ["#cfa062", "#c4955a", "#d8ad70"], scale=1.4, fine=3, contrast=1.3))
    rut = B.get("road_rut", M("#b07f45", 0.95))
    edge = B.get("road_edge", M("#b88a52", 0.95))
    peb = B.get("road_pebble", M("#a9a095", 0.9))
    for (i, j), k in ctx.roads.items():
        dirt.quad(i, j, i + 1, j + 1, 0.004)
        if k & 1:
            rut.quad(i + 0.0, j + 0.28, i + 1.0, j + 0.36, 0.006)
            rut.quad(i + 0.0, j + 0.64, i + 1.0, j + 0.72, 0.006)
        if k & 2:
            rut.quad(i + 0.28, j + 0.0, i + 0.36, j + 1.0, 0.006)
            rut.quad(i + 0.64, j + 0.0, i + 0.72, j + 1.0, 0.006)
        e = road_edges(ctx, i, j, k)
        w = 0.07
        if not e["gx-"]:
            edge.quad(i, j, i + w, j + 1, 0.006)
        if not e["gx+"]:
            edge.quad(i + 1 - w, j, i + 1, j + 1, 0.006)
        if not e["gy-"]:
            edge.quad(i, j, i + 1, j + w, 0.006)
        if not e["gy+"]:
            edge.quad(i, j + 1 - w, i + 1, j + 1, 0.006)
        tr = random.Random(i * 7919 + j * 104729 + 17)     # per tile: identical in the wild and developed worlds
        for _ in range(3):
            x, y = i + tr.uniform(0.1, 0.9), j + tr.uniform(0.1, 0.9)
            s = tr.uniform(0.012, 0.03)
            peb.slab(x, y, x + s, y + s * tr.uniform(0.7, 1.3), 0.004, 0.004 + s)


def build_roads_paved(ctx, rng, asphalt="#5b6577", walk="#e1ddd2", line="#f6f1e2", yellow="#f5c63c", zebra=False,
                      walk_w=0.15):
    B = ctx.B
    asp = B.get("road_asphalt", ground_mat("asphalt", [asphalt, asphalt, asphalt], scale=2.0, fine=4, contrast=0.9, rough=0.9))
    sw = B.get("sidewalk", M(walk, 0.85))
    kerb = B.get("kerb", M("#b9b5aa", 0.85))
    ln = B.get("road_line", M(line, 0.7))
    yl = B.get("road_yellow", M(yellow, 0.7))
    zb = B.get("zebra", M("#fbfaf4", 0.7))
    w = walk_w
    h = 0.05
    for (i, j), k in ctx.roads.items():
        asp.quad(i, j, i + 1, j + 1, 0.004)
        if k == 1:           # along gx: sidewalks at the gy edges
            sw.slab(i, j, i + 1, j + w, 0.0, h)
            sw.slab(i, j + 1 - w, i + 1, j + 1, 0.0, h)
            kerb.slab(i, j + w, i + 1, j + w + 0.018, 0.0, h * 0.8)
            kerb.slab(i, j + 1 - w - 0.018, i + 1, j + 1 - w, 0.0, h * 0.8)
            yl.quad(i + 0.28, j + 0.485, i + 0.72, j + 0.515, 0.0065)
        elif k == 2:         # along gy
            sw.slab(i, j, i + w, j + 1, 0.0, h)
            sw.slab(i + 1 - w, j, i + 1, j + 1, 0.0, h)
            kerb.slab(i + w, j, i + w + 0.018, j + 1, 0.0, h * 0.8)
            kerb.slab(i + 1 - w - 0.018, j, i + 1 - w, j + 1, 0.0, h * 0.8)
            yl.quad(i + 0.485, j + 0.28, i + 0.515, j + 0.72, 0.0065)
        else:                # crossing
            for (a, b) in ((i, j), (i + 1 - w, j), (i, j + 1 - w), (i + 1 - w, j + 1 - w)):
                sw.slab(a, b, a + w, b + w, 0.0, h)
        if zebra and k == 3:
            for di, dj, axis in ((1, 0, "gx"), (-1, 0, "gx"), (0, 1, "gy"), (0, -1, "gy")):
                n = ctx.roads.get((i + di, j + dj), 0)
                if (axis == "gx" and n == 1) or (axis == "gy" and n == 2):
                    ni, nj = i + di, j + dj
                    near = 0.08 if (di > 0 or dj > 0) is False else 0.0
                    for s in range(6):
                        t = w + 0.05 + s * (1 - 2 * w - 0.10) / 6
                        t2 = t + (1 - 2 * w - 0.10) / 12
                        if axis == "gx":
                            lo = ni + (0.06 if di < 0 else 0.62)
                            zb.quad(lo, nj + t, lo + 0.32, nj + t2, 0.0068)
                        else:
                            lo = nj + (0.06 if dj < 0 else 0.62)
                            zb.quad(ni + t, lo, ni + t2, lo + 0.32, 0.0068)


# --------------------------------------------------------------------------
# tree helpers
# --------------------------------------------------------------------------
ROUND = ["tree_default", "tree_oak", "tree_fat", "tree_detailed", "tree_small", "tree_simple"]
PINES = ["tree_pineRoundA", "tree_pineRoundB", "tree_pineRoundC", "tree_pineTallA", "tree_pineSmallA", "tree_cone"]


def forest_prob(ctx, gx, gy, clear=2.5, ramp=4.0):
    d = min(ctx.road_dist(gx, gy, 6), ctx.plot_dist(gx, gy) - 1.0)
    return max(0.0, min(1.0, (d - clear) / ramp))


def place_trees(ctx, n, names, scale=(1.0, 1.45), rmin=0.85, clear=2.5, ramp=4.0, fall=0.05, minprob=0.0):
    T = ctx.T

    def region(rng):
        return (rng.uniform(ctx.gmin[0], ctx.gmax[0]), rng.uniform(ctx.gmin[1], ctx.gmax[1]))

    def make(gx, gy, rng):
        nm = rng.choice(names)
        if rng.random() < fall and nm in ("tree_default", "tree_oak", "tree_fat"):
            nm += "_fall"
        tpl = T.get(NAT, nm)
        clone_at(ctx, tpl, gx, gy, scale=rng.uniform(*scale))

    rng = ctx.rng
    placed = 0
    for _ in range(n * 60):
        gx, gy = region(rng)
        p = max(minprob, forest_prob(ctx, gx, gy, clear, ramp))
        if rng.random() > p:
            continue
        if not ctx.ok(gx, gy, road=1, plot=1.6):
            continue
        if not ctx.free_for(gx, gy, rmin):
            continue
        ctx.placed.append((gx, gy, rmin))
        make(gx, gy, rng)
        placed += 1
        if placed >= n:
            break
    return placed


def place_misc(ctx, n, names, scale, road=1, plot=1.3, rmin=0.3, tall=False, near=None, probfn=None, rot=None):
    T = ctx.T

    def region(rng):
        return (rng.uniform(ctx.gmin[0], ctx.gmax[0]), rng.uniform(ctx.gmin[1], ctx.gmax[1]))

    rng = ctx.rng
    placed = 0
    for _ in range(n * 40):
        gx, gy = region(rng)
        if probfn and rng.random() > probfn(gx, gy):
            continue
        if not ctx.ok(gx, gy, road=road, plot=plot, tall=tall, water=0.3):
            continue
        if rmin and not ctx.free_for(gx, gy, rmin):
            continue
        ctx.placed.append((gx, gy, rmin))
        tpl = T.get(NAT, rng.choice(names))
        clone_at(ctx, tpl, gx, gy, rot=rot, scale=rng.uniform(*scale))
        placed += 1
        if placed >= n:
            break
    return placed


def place_prim(ctx, n, tpls, scale, road=1, plot=1.3, rmin=0.4, tall=False, probfn=None):
    rng = ctx.rng
    placed = 0
    for _ in range(n * 40):
        gx, gy = rng.uniform(ctx.gmin[0], ctx.gmax[0]), rng.uniform(ctx.gmin[1], ctx.gmax[1])
        if probfn and rng.random() > probfn(gx, gy):
            continue
        if not ctx.ok(gx, gy, road=road, plot=plot, tall=tall, water=0.3) or not ctx.free_for(gx, gy, rmin):
            continue
        ctx.placed.append((gx, gy, rmin))
        clone_obj(rng.choice(tpls), W(gx, gy), rng.uniform(0, 360), rng.uniform(*scale))
        placed += 1
        if placed >= n:
            break
    return placed


def px_pt(ctx, x, y):
    return px_to_grid(ctx.stage, x, y)


def build_field(ctx, fgx, fgy, nx, ny, fence, hay, rng):
    """Farm field: tilled rows with crops, fenced, a few haystacks next to it."""
    T = ctx.T
    for a in range(nx):
        for b in range(ny):
            gx, gy = fgx + a + 0.5, fgy + b + 0.5
            if ctx.in_water(gx, gy, 0.5) or ctx.road_dist(gx, gy, 1) < 1 or ctx.plot_dist(gx, gy) < 1.4:
                continue
            if ctx.lot_hit(gx, gy, 0.5, 0.3):
                continue
            tpl = T.get(NAT, "crops_dirtDoubleRow")
            Templates.clone(tpl, W(gx, gy, 0.01), 0.0, 1.0)
            crop = T.get(NAT, rng.choice(["crops_wheatStageB", "crops_cornStageC", "crop_carrot", "crops_leafsStageB"]))
            for k in range(3):
                for s in (-0.17, 0.17):
                    Templates.clone(crop, W(gx + s, gy - 0.33 + k * 0.33, 0.02), rng.uniform(0, 360), 1.1)
    for a in range(nx):
        for yy in (fgy - 0.05, fgy + ny + 0.05):
            if not ctx.lot_hit(fgx + a + 0.5, yy, 0.5, 0.35):
                clone_obj(fence, W(fgx + a + 0.5, yy, 0.0), 90.0, 1.0)
    for b in range(ny):
        for xx in (fgx - 0.05, fgx + nx + 0.05):
            if not ctx.lot_hit(xx, fgy + b + 0.5, 0.5, 0.35):
                clone_obj(fence, W(xx, fgy + b + 0.5, 0.0), 0.0, 1.0)
    for k in range(3):
        gx, gy = fgx + nx + 0.9 + k * 0.5, fgy + 0.8 + rng.uniform(-0.3, 0.3)
        if ctx.ok(gx, gy, plot=1.5):
            clone_obj(hay, W(gx, gy), rng.uniform(0, 360), rng.uniform(1.3, 1.6))
            ctx.placed.append((gx, gy, 0.5))


def fence_along_roads(ctx, fence, rng):
    """Short fence runs on the grass side of road tiles that are far from every plot."""
    n = 0
    for (i, j), k in list(ctx.roads.items()):
        if n > 28:
            break
        if ctx.plot_dist(i + 0.5, j + 0.5) < 3.2 or ctx.silhouette(i + 0.5, j + 0.5) or rng.random() > 0.22:
            continue
        for di, dj, rot, ex, ey in ((0, 1, 90.0, 0.5, 1.12), (0, -1, 90.0, 0.5, -0.12), (1, 0, 0.0, 1.12, 0.5),
                                    (-1, 0, 0.0, -0.12, 0.5)):
            if (i + di, j + dj) in ctx.roads:
                continue
            gx, gy = i + ex, j + ey
            if not ctx.ok(gx, gy, road=1, plot=2.2, tall=True):
                continue
            clone_obj(fence, W(gx, gy), rot if di == 0 else rot, 1.0)
            n += 1
            break


# ==========================================================================
# shared: lamps, buildings facing the road
# ==========================================================================
def nearest_road_dir(ctx, gx, gy, rmax=6):
    """Direction (as 'front' key) from (gx, gy) towards the nearest road tile centre."""
    i, j = math.floor(gx), math.floor(gy)
    best, bd = None, 1e9
    roads = getattr(ctx, "clear_roads", ctx.roads)      # same answer in the wild and developed worlds for core decor
    for di in range(-rmax, rmax + 1):
        for dj in range(-rmax, rmax + 1):
            if (i + di, j + dj) in roads:
                tx, ty = i + di + 0.5, j + dj + 0.5
                d = (tx - gx) ** 2 + (ty - gy) ** 2
                if d < bd:
                    bd, best = d, (tx - gx, ty - gy)
    if best is None:
        return "+X"
    dgx, dgy = best
    # world: X = gy, Y = gx
    if abs(dgx) > abs(dgy):
        return "+Y" if dgx > 0 else "-Y"
    return "+X" if dgy > 0 else "-X"


FRONT_ROT = {"-Y": 0.0, "+X": 90.0, "+Y": 180.0, "-X": 270.0}


def reserved_path_tiles(ctx):
    """Road tiles the customers walk on (no parked cars there)."""
    out = set()
    for lane in range(len(ctx.plots)):
        for s in range(0, 31):
            x = -0.06 + 1.12 * s / 30
            gx, gy = SD.path_point(ctx.stage, lane, x)
            out.add((math.floor(gx), math.floor(gy)))
    return out


CAR_COLS = ["#d9402f", "#2f7fd0", "#f2b41f", "#4aa84a", "#f4f1e8", "#8a5ac8", "#e8892f", "#35a7a0"]


def place_cars(ctx, n):
    if _car is None:
        return
    rng = ctx.rng
    res = reserved_path_tiles(ctx)
    tiles = [(t, k) for t, k in ctx.roads.items() if k in (1, 2) and t not in res]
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
        if ctx.lot_hit(gx, gy, 0.25, 0.35):
            continue
        _car(gy, gx, 0.005, rng.choice(CAR_COLS), rot, 1.55)
        placed += 1


def place_lamps(ctx, model, scale, every=3, rng=None, pack="city-kit-roads"):
    rng = rng or ctx.rng
    tpl = ctx.T.get(pack, model, front="-Y")
    for (i, j), k in sorted(ctx.roads.items()):
        if k == 3 or (i + j) % every != 0:
            continue
        if k == 1:      # along gx: sidewalks at the gy edges, arm points to the road (world X)
            gy, rot = ((j + 0.075, -90.0) if (i // every) % 2 == 0 else (j + 0.925, 90.0))
            gx = i + 0.5
        else:
            gx, rot = ((i + 0.075, 0.0) if (j // every) % 2 == 0 else (i + 0.925, 180.0))
            gy = j + 0.5
        if ctx.ok(gx, gy, road=0, plot=1.3, tall=True, water=0.0):
            Templates.clone(tpl, W(gx, gy), rot, scale)


HOUSE_MODELS = ["building-type-a", "building-type-c", "building-type-e", "building-type-f", "building-type-k",
                "building-type-o", "building-type-s", "building-type-b", "building-type-t", "building-type-u"]
ROOFS = ["#c8453a", "#3d70c8", "#e0832f", "#2fa59a", "#8a5ac8", "#d9a62f"]
WALLS = [None, "#f6e7b5", "#cfe3f5", "#f3d3d0", "#d3efd8", None]


def house_template(ctx, model, roof, wall):
    rules = [R.roof_rule(roof)]
    if wall:
        rules.append(R.wall_rule(wall))
    return ctx.T.get("city-kit-suburban", model, recolor=rules, key="h%s%s" % (roof, wall))


def place_houses(ctx, n, models, rmin=0.95, dmin=1, dmax=3, scale=(1.25, 1.45), plot=2.2, pred=None):
    rng = ctx.rng
    placed = 0
    for _ in range(n * 80):
        gx = rng.uniform(ctx.gmin[0], ctx.gmax[0])
        gy = rng.uniform(ctx.gmin[1], ctx.gmax[1])
        if pred and not pred(gx, gy):
            continue
        rd = ctx.road_dist(gx, gy, dmax + 1)
        if rd < dmin or rd > dmax:
            continue
        if not ctx.ok(gx, gy, road=1, plot=plot, tall=True, water=1.2):
            continue
        if not ctx.free_for(gx, gy, rmin) or ctx.lot_hit(gx, gy, rmin, 1.6):
            continue
        ctx.placed.append((gx, gy, rmin))
        front = nearest_road_dir(ctx, gx, gy)
        k = rng.randrange(len(ROOFS))
        tpl = house_template(ctx, rng.choice(models), ROOFS[k], WALLS[k])
        Templates.clone(tpl, W(gx, gy), FRONT_ROT[front], rng.uniform(*scale))
        placed += 1
        if placed >= n:
            break
    return placed


# ==========================================================================
# CITY
# ==========================================================================
SKY_MODELS = ["building-skyscraper-a", "building-skyscraper-b", "building-skyscraper-c", "building-skyscraper-d",
              "building-skyscraper-e", "building-l", "building-m", "building-n", "building-i", "building-j"]
LOW_MODELS = ["low-detail-building-%s" % c for c in "abcdefghijklm"]
MID_MODELS = ["building-a", "building-b", "building-c", "building-d", "building-f", "building-g", "building-h", "building-a",
              "building-b", "building-f"]
TINTS = [None, None, None, "#ecd9b0", "#bcd4ee", "#f0c3b4"]


TOWER_H = {"building-skyscraper-a": 2.9, "building-skyscraper-b": 4.5, "building-skyscraper-c": 4.1,
           "building-skyscraper-d": 5.5, "building-skyscraper-e": 4.1, "building-l": 2.3, "building-m": 3.2,
           "building-n": 2.5, "building-i": 1.7, "building-j": 1.7, "building-a": 1.29, "building-b": 1.29,
           "building-c": 0.89, "building-d": 1.29, "building-f": 1.69, "building-g": 1.69, "building-h": 1.29}


def place_parks(ctx, n):
    """Grass lots with trees between the blocks."""
    rng = ctx.rng
    grass = ctx.B.get("park", ground_mat("park", ["#6cc04a", "#5fb344", "#80d054"], scale=0.6, fine=3, contrast=1.0))
    T = ctx.T
    placed = 0
    for _ in range(3000):
        gx, gy = rng.uniform(ctx.gmin[0], ctx.gmax[0]), rng.uniform(ctx.gmin[1], ctx.gmax[1])
        if not ctx.ok(gx, gy, road=2, plot=2.6, tall=True, water=2.0, h=1.6) or not ctx.free_for(gx, gy, 1.9):
            continue
        if ctx.lot_hit(gx, gy, 1.6, 1.6):
            continue
        px, py = gp(ctx.stage, gx, gy)
        if not (0 < px < FW and 0 < py < FH):
            continue
        ctx.placed.append((gx, gy, 1.9))
        ox, oy = math.floor(gx) - 1, math.floor(gy) - 1
        grass.quad(ox, oy, ox + 3, oy + 3, 0.004)
        for _k in range(6):
            tx, ty = ox + rng.uniform(0.3, 2.7), oy + rng.uniform(0.3, 2.7)
            tpl = T.get(NAT, rng.choice(ROUND + ["tree_pineRoundA"]))
            clone_at(ctx, tpl, tx, ty, scale=rng.uniform(0.9, 1.25))
        for _k in range(4):
            bx, by = ox + rng.uniform(0.2, 2.8), oy + rng.uniform(0.2, 2.8)
            clone_obj(rng.choice(parks_bushes(ctx)), W(bx, by), rng.uniform(0, 360), rng.uniform(1.2, 1.8))
        placed += 1
        if placed >= n:
            break


def parks_bushes(ctx):
    if not hasattr(ctx, "_pb"):
        ctx._pb = [bush_template(c, name="pb%d" % k) for k, c in enumerate(("#58b84a", "#4aa84a", "#6cc455"))]
    return ctx._pb


TOWER_HW = {"building-skyscraper-a": 0.68, "building-skyscraper-b": 0.68, "building-skyscraper-c": 0.68,
            "building-skyscraper-d": 0.68, "building-skyscraper-e": 0.66, "building-l": 0.70, "building-m": 0.62,
            "building-n": 1.16, "building-i": 0.65, "building-j": 1.04, "building-a": 0.47, "building-b": 0.48,
            "building-c": 0.55, "building-d": 0.45, "building-f": 0.52, "building-g": 0.48, "building-h": 0.5}


def place_towers(ctx, n):
    rng = ctx.rng
    T = ctx.T
    placed = 0
    for _ in range(n * 120):
        gx = rng.uniform(ctx.gmin[0], ctx.gmax[0])
        gy = rng.uniform(ctx.gmin[1], ctx.gmax[1])
        px, py = gp(ctx.stage, gx, gy)
        edge = min(px, FW - px)
        u = rng.random()
        if u < 0.38:
            name, sc = rng.choice(SKY_MODELS), rng.uniform(1.0, 1.25)
        elif u < 0.86:
            name, sc = rng.choice(MID_MODELS), rng.uniform(1.45, 1.8)
        else:
            name, sc = rng.choice(LOW_MODELS), rng.uniform(1.6, 2.3)
        hh = TOWER_H.get(name, 2.0) * sc
        hw = (TOWER_HW[name] if name in TOWER_HW else 0.27) * sc
        if not ctx.ok(gx, gy, road=1, plot=2.0 + hw * 0.5, tall=True, water=hw + 0.9, h=hh, gap=hw + 0.12):
            continue
        if not ctx.free_for(gx, gy, hw * 1.05) or ctx.lot_hit(gx, gy, hw, hh):
            continue
        ctx.placed.append((gx, gy, hw * 1.05))
        front = nearest_road_dir(ctx, gx, gy)
        tint = rng.choice(TINTS)
        rules = [R.wall_rule(tint)] if tint else None
        tpl = T.get("city-kit-commercial", name, recolor=rules, key="t%s" % tint)
        Templates.clone(tpl, W(gx, gy), FRONT_ROT[front], sc)
        placed += 1
        if placed >= n:
            break
    return placed


def cargo_ship(ctx, gx, gy, rot, rng):
    """Chunky cargo ship from primitives, centred at grid (gx, gy); rot 0 = bow towards +gy, 90 = towards -gx."""
    if not ctx.visible(gx, gy, 500, 600):
        return
    g = group("ship", pos=W(gx, gy, 0.02), rot=(0, 0, rot))
    hull, white, dark = M("#c8342f", 0.6), M("#f4f1e8", 0.5), M("#2b3342", 0.6)
    R.box((1.0, 3.4, 0.35), (0, 0, 0.0), hull, parent=g)
    R.box((1.02, 3.42, 0.08), (0, 0, 0.35), dark, parent=g)
    R.pyramid(1.0, 0.8, 0.35, (0, 2.1, 0.0), hull, top=(0, 0.2), parent=g)
    R.box((0.84, 0.9, 0.55), (0, -1.15, 0.43), white, parent=g)
    R.box((0.7, 0.5, 0.3), (0, -1.15, 0.98), white, parent=g)
    R.box((0.72, 0.52, 0.06), (0, -1.15, 1.28), dark, parent=g)
    R.cyl(0.09, 0.4, (0.2, -1.4, 0.98), M("#f2b41f", 0.6), seg=10, parent=g)
    cols = ["#2f6fd0", "#e8892f", "#4aa84a", "#d9402f", "#f2b41f", "#9b4fd0", "#35a7a0"]
    for iy in range(5):
        for ix in (-1, 0, 1):
            for lv in range(rng.choice([1, 2, 2, 3])):
                R.box((0.28, 0.5, 0.27), (ix * 0.3, -0.3 + iy * 0.55 + 0.35, 0.43 + lv * 0.27),
                      M(rng.choice(cols), 0.6), parent=g)
