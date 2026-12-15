"""Placement context + primitives of the stage worlds (ground, roads, water, trees, houses ...) for tools/stage_world.py.

Everything is placed in GRID coordinates (gx -> screen down-right, gy -> down-left; Blender X = gy, Y = gx)
and projected with tools/scene_def.py, so the background lines up with the plot layers.  Decor never
covers a plot: roads, the 2x2 pads and the silhouette zone in front of every building stay clear.
"""
import math
import random
import os
import time

import bpy
import bmesh
from mathutils import Vector, Matrix, Euler

import render_sprites as R
from render_sprites import M, hexcol, hierarchy, import_model, group
import scene_def as SD
import stage_core as C

FW, FH = SD.FRAME_W, SD.FRAME_H


def log(*a):
    C.log(*a)


# --------------------------------------------------------------------------
# coordinates
# --------------------------------------------------------------------------
def px_to_grid(stage, x, y):
    x0, y0 = SD.origin(stage)
    u, v = (x - x0) / (SD.TW / 2), (y - y0) / (SD.TW / 4)
    return ((u + v) / 2, (v - u) / 2)


def gp(stage, gx, gy, z=0.0):
    """grid -> frame px"""
    return SD.project(stage, gx, gy, z)


def W(gx, gy, z=0.0):
    """grid -> Blender world"""
    return (gy, gx, z)


# --------------------------------------------------------------------------
# mesh batches (many boxes / quads in one object per material)
# --------------------------------------------------------------------------
class Batch:
    def __init__(self, name, mat):
        self.name, self.mat = name, mat
        self.bm = bmesh.new()

    def _v(self, gx, gy, z):
        return self.bm.verts.new(W(gx, gy, z))

    def quad(self, gx0, gy0, gx1, gy1, z):
        """horizontal rectangle (grid aligned) facing up"""
        a, b, c, d = (self._v(gx0, gy0, z), self._v(gx1, gy0, z), self._v(gx1, gy1, z), self._v(gx0, gy1, z))
        # world X = gy, Y = gx: (gx0,gy0)->(gx1,gy0) runs along +Y, then +X ... orientation fixed by recalc below
        self.bm.faces.new((a, b, c, d))

    def slab(self, gx0, gy0, gx1, gy1, z0, z1):
        bm = self.bm
        v = [self._v(gx0, gy0, z0), self._v(gx1, gy0, z0), self._v(gx1, gy1, z0), self._v(gx0, gy1, z0),
             self._v(gx0, gy0, z1), self._v(gx1, gy0, z1), self._v(gx1, gy1, z1), self._v(gx0, gy1, z1)]
        for f in ((0, 1, 2, 3), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)):
            bm.faces.new([v[i] for i in f])

    def poly(self, pts, z):
        """star shaped polygon [(gx, gy)...] as a triangle fan, facing up"""
        cx = sum(p[0] for p in pts) / len(pts)
        cy = sum(p[1] for p in pts) / len(pts)
        c = self._v(cx, cy, z)
        vs = [self._v(p[0], p[1], z) for p in pts]
        for i in range(len(vs)):
            self.bm.faces.new((c, vs[i], vs[(i + 1) % len(vs)]))

    def build(self):
        bm = self.bm
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        # make horizontal faces face up
        for f in bm.faces:
            if abs(f.normal.z) > 0.9 and f.normal.z < 0:
                f.normal_flip()
        me = bpy.data.meshes.new(self.name)
        bm.to_mesh(me)
        bm.free()
        for p in me.polygons:
            p.use_smooth = False
        ob = bpy.data.objects.new(self.name, me)
        ob.data.materials.append(self.mat)
        bpy.context.scene.collection.objects.link(ob)
        return ob


class Batches:
    def __init__(self):
        self.d = {}

    def get(self, key, mat):
        if key not in self.d:
            self.d[key] = Batch("b_" + key, mat)
        return self.d[key]

    def build(self):
        for b in self.d.values():
            b.build()


# --------------------------------------------------------------------------
# materials
# --------------------------------------------------------------------------
def ground_mat(name, cols, scale=0.5, fine=3.0, rough=0.95, contrast=1.0):
    """Procedural mottled ground (names start with 'ground' so no bevel node is added)."""
    key = ("g", name)
    if key in R._MAT_CACHE:
        return R._MAT_CACHE[key]
    m = bpy.data.materials.new("ground_" + name)
    m.use_nodes = True
    nt = m.node_tree
    b = nt.nodes["Principled BSDF"]
    b.inputs["Roughness"].default_value = rough
    if "Specular IOR Level" in b.inputs:
        b.inputs["Specular IOR Level"].default_value = 0.2
    tc = nt.nodes.new("ShaderNodeTexCoord")
    n1 = nt.nodes.new("ShaderNodeTexNoise")
    n1.inputs["Scale"].default_value = scale
    n1.inputs["Detail"].default_value = 3.0
    n1.inputs["Roughness"].default_value = 0.6
    ramp = nt.nodes.new("ShaderNodeValToRGB")
    els = ramp.color_ramp.elements
    els[0].position, els[0].color = 0.30, hexcol(cols[0])
    els[1].position, els[1].color = 0.70, hexcol(cols[-1])
    if len(cols) > 2:
        e = els.new(0.5)
        e.color = hexcol(cols[1])
    n2 = nt.nodes.new("ShaderNodeTexNoise")
    n2.inputs["Scale"].default_value = fine * 6
    n2.inputs["Detail"].default_value = 2.0
    mul = nt.nodes.new("ShaderNodeMix")
    mul.data_type = "RGBA"
    mul.blend_type = "MULTIPLY"
    mul.inputs["Factor"].default_value = 0.18 * contrast
    nt.links.new(tc.outputs["Object"], n1.inputs["Vector"])
    nt.links.new(tc.outputs["Object"], n2.inputs["Vector"])
    nt.links.new(n1.outputs["Fac"], ramp.inputs["Fac"])
    nt.links.new(ramp.outputs["Color"], mul.inputs["A"])
    nt.links.new(n2.outputs["Color"], mul.inputs["B"])
    nt.links.new(mul.outputs["Result"], b.inputs["Base Color"])
    R._MAT_CACHE[key] = m
    return m


def water_mat(hexstr="#35a7f2", rough=0.22, emit=0.25):
    key = ("w", hexstr)
    if key in R._MAT_CACHE:
        return R._MAT_CACHE[key]
    m = bpy.data.materials.new("water_" + hexstr)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = hexcol(hexstr)
    b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = 0.0
    if "Specular IOR Level" in b.inputs:
        b.inputs["Specular IOR Level"].default_value = 0.9
    b.inputs["Emission Color"].default_value = hexcol(hexstr)
    b.inputs["Emission Strength"].default_value = emit
    R._MAT_CACHE[key] = m
    return m


# --------------------------------------------------------------------------
# templates / instancing
# --------------------------------------------------------------------------
class Templates:
    def __init__(self):
        self.t = {}

    def get(self, pack, name, recolor=None, key=None, **kw):
        k = (pack, name, key)
        if k not in self.t:
            h = import_model(pack, name, pos=(0, 0, -50), recolor=recolor, recolor_key=key, record=False, **kw)
            for o in hierarchy(h):
                o.hide_render = True
                o.hide_viewport = True
            self.t[k] = h
        return self.t[k]

    @staticmethod
    def clone(tpl, pos, rot_z=0.0, scale=1.0):
        mp = {}
        coll = bpy.context.scene.collection
        for o in hierarchy(tpl):
            n = o.copy()          # shares mesh data + materials
            n.hide_render = False
            n.hide_viewport = False
            coll.objects.link(n)
            mp[o] = n
        for o, n in mp.items():
            if o.parent in mp:
                n.parent = mp[o.parent]
                n.matrix_parent_inverse = o.matrix_parent_inverse.copy()
        root = mp[tpl]
        root.location = pos
        root.rotation_euler = (0, 0, math.radians(rot_z))
        root.scale = (scale, scale, scale)
        return root


# --------------------------------------------------------------------------
# placement context
# --------------------------------------------------------------------------
SUN_SHADOW = (-0.267, -0.734)    # ground offset (gx, gy) of the shadow tip per world unit of height (sun az 20, el 52)


class Ctx:
    """Placement context of one world render.  mode 'wild' = bg.webp (core developed, districts wild), 'dev' = every
    district developed (cut into the d_<id> layers).  The CORE is built first with its own random stream and the
    'dev' reservations in both modes, so it is pixel-identical in both renders; each district then gets its own stream.
    set_region(r) restricts every placement to the tiles of district r, and (for districts) keeps the screen
    silhouette and the shadow tip of a tall object inside r or the core (see tools/pack_districts.py)."""

    def __init__(self, stage, seed=1, mode="wild"):
        self.stage = stage
        self.mode = mode
        self.seed = seed
        self.rng = random.Random(seed)
        self.roads = SD.world_roads(stage, mode)          # drawn roads
        self.roads_all = SD.world_roads(stage, "dev")     # clearance (core decor avoids every road of both worlds)
        self.tiles = SD.district_tiles(stage)
        self.walk = SD.walk_tiles(stage)
        self.plots = SD.cells(stage)
        self.plot_px = [SD.project(stage, gx, gy) for gx, gy in self.plots]
        self.water = []          # list of polygons [(gx, gy)...]
        self.water_fn = []       # predicates fn(gx, gy, margin) -> bool for big water areas
        self.placed = []         # (gx, gy, r) of tall objects, for min distance
        # parcels: (gx, gy, half side, depth, sprite rect in frame px, district)
        self.parcels_all = []
        for p in SD.parcels(stage):
            ax, ay = p["anchor"]
            hw, hh = p["tiles"] * SD.TW / 2, p["tiles"] * SD.TW / 4
            self.parcels_all.append((p["gx"], p["gy"], p["tiles"] / 2, p["gx"] + p["gy"],
                                     (ax - hw - 12, ay - p["top"] - 12, ax + hw + 12, ay + hh + 12), p["district"]))
        # district for-sale boards (land_sign sprite, ~190 px tall): kept clear like a small parcel while they show
        self.signs = []
        for did, (sgx, sgy) in SD.SIGNS.get(stage, {}).items():
            x, y = SD.project(stage, sgx, sgy)
            self.signs.append((sgx, sgy, 0.3, sgx + sgy, (x - 100, y - 210, x + 100, y + 20), did))
        self.T = Templates()
        self.B = Batches()
        pts = [px_to_grid(stage, x, y) for x in (-200, FW + 200) for y in (-200, FH + 300)]
        self.vmin = (min(p[0] for p in pts), min(p[1] for p in pts))
        self.vmax = (max(p[0] for p in pts), max(p[1] for p in pts))
        self.set_region(None)

    # ---- regions
    def set_region(self, region, seed=None):
        """None = no restriction (ground, roads); 'core' or a district id."""
        self.region = region
        if seed is not None:
            self.rng = random.Random(seed)
        if region is None:
            self.gmin, self.gmax = self.vmin, self.vmax
        else:
            ts = [t for t, d in self.tiles.items() if d == region]
            self.gmin = (min(t[0] for t in ts), min(t[1] for t in ts))
            self.gmax = (max(t[0] for t in ts) + 1, max(t[1] for t in ts) + 1)
        core_like = region in (None, "core")
        # the core reserves every parcel (both worlds); a wild district only the core parcels
        if core_like:
            self.lots = self.parcels_all + self.signs
        elif self.mode == "dev":
            self.lots = self.parcels_all
        else:
            self.lots = [l for l in self.parcels_all if l[5] == "core"] + self.signs
        self.clear_roads = self.roads_all if core_like else self.roads

    def district(self, gx, gy):
        return self.tiles.get((math.floor(gx), math.floor(gy)), "out")

    def own(self, gx, gy):
        return self.region is None or self.district(gx, gy) == self.region

    def inside_px(self, x, y):
        d = SD.district_at(self.stage, x, y)
        return d == self.region or d == "core" or not (0 <= x < FW and 0 <= y < FH)

    def contained(self, gx, gy, r=0.3, h=1.0):
        """District objects: screen silhouette (+ shadow tip) inside the own district or the core."""
        if self.region in (None, "core"):
            return True
        px, py = gp(self.stage, gx, gy)
        w = max(30.0, r * 150)
        top = py - h * SD.KZ - 8
        for (x, y) in ((px - w, py), (px + w, py), (px, top), (px - w, top), (px + w, top), (px, (py + top) / 2)):
            if not self.inside_px(x, y):
                return False
        sx, sy = gx + SUN_SHADOW[0] * h, gy + SUN_SHADOW[1] * h
        d = self.district(sx, sy)
        return d in (self.region, "core", "out")

    # ---- queries
    def road_dist(self, gx, gy, rmax=4):
        """Chebyshev tile distance to the nearest road tile (capped at rmax)."""
        i, j = math.floor(gx), math.floor(gy)
        best = rmax + 1
        roads = self.clear_roads
        for di in range(-rmax, rmax + 1):
            for dj in range(-rmax, rmax + 1):
                if (i + di, j + dj) in roads:
                    best = min(best, max(abs(di), abs(dj)))
        return best

    def road_gap(self, gx, gy, rmax=3):
        """Euclidean distance (tiles) from the point to the nearest road tile rectangle (0 on a road)."""
        i, j = math.floor(gx), math.floor(gy)
        best = rmax + 1.0
        roads = self.clear_roads
        for di in range(-rmax, rmax + 1):
            for dj in range(-rmax, rmax + 1):
                if (i + di, j + dj) in roads:
                    ti, tj = i + di, j + dj
                    dx = max(ti - gx, 0.0, gx - (ti + 1))
                    dy = max(tj - gy, 0.0, gy - (tj + 1))
                    best = min(best, math.hypot(dx, dy))
        return best

    def plot_dist(self, gx, gy):
        return min(max(abs(gx - px), abs(gy - py)) for px, py in self.plots)

    def in_water(self, gx, gy, margin=0.0):
        for fn in self.water_fn:
            if fn(gx, gy, margin):
                return True
        for poly in self.water:
            if point_in_poly(gx, gy, poly, margin):
                return True
        return False

    def silhouette(self, gx, gy, h=1.6):
        """True when an object of height h (world units) standing at (gx, gy) could overlap the screen area of a
        plot building that is drawn on top of the background (anything in front of / beside a plot must stay low)."""
        px, py = gp(self.stage, gx, gy)
        hpx = h * SD.KZ
        for (ax, ay), (pgx, pgy) in zip(self.plot_px, self.plots):
            if gx + gy > pgx + pgy - 1.2 and abs(px - ax) < 350 and py > ay - 470 and py - hpx < ay + 140:
                return True
        return False

    def lot_hit(self, gx, gy, r=0.3, h=1.6):
        """True when an object of radius r / height h (world units) at (gx, gy) would stand on a parcel pad or in front of
        / beside one where the parcel sprites (drawn over the baked world) would wrongly cover it."""
        px, py = gp(self.stage, gx, gy)
        hw = 40 + r * 150
        for (lx, ly, half, depth, (x0, y0, x1, y1), _d) in self.lots:
            m = half + r + 0.12
            if abs(gx - lx) < m and abs(gy - ly) < m:
                return True
            if gx + gy > depth - half and px + hw > x0 and px - hw < x1 and py + 20 > y0 and py - h * SD.KZ - 10 < y1:
                return True
        return False

    def visible(self, gx, gy, mx=260, my=420):
        px, py = gp(self.stage, gx, gy)
        return -mx <= px <= FW + mx and -my <= py <= FH + my

    def ok(self, gx, gy, road=1, plot=1.45, tall=True, water=0.4, r=0.0, h=1.6, gap=0.0):
        """Can an object of radius r stand here?  road = minimum tile distance to a road tile (1 = just not on it)."""
        if not self.visible(gx, gy):
            return False
        if not self.own(gx, gy):
            return False
        if self.region not in (None, "core") and not self.contained(gx, gy, r, h if tall else 0.35):
            return False
        if road and self.road_dist(gx, gy, road) < road:
            return False
        if gap and self.road_gap(gx, gy) < gap:
            return False
        if self.plot_dist(gx, gy) < plot + r:
            return False
        if tall and self.silhouette(gx, gy, h):
            return False
        if self.in_water(gx, gy, water):
            return False
        if self.lot_hit(gx, gy, max(r, 0.3 if tall else 0.12), h if tall else 0.3):
            return False
        return True

    def free_for(self, gx, gy, r):
        for (x, y, rr) in self.placed:
            if (x - gx) ** 2 + (y - gy) ** 2 < (r + rr) ** 2:
                return False
        return True


def point_in_poly(x, y, poly, margin=0.0):
    inside = False
    n = len(poly)
    j = n - 1
    for i in range(n):
        xi, yi = poly[i]
        xj, yj = poly[j]
        if (yi > y) != (yj > y) and x < (xj - xi) * (y - yi) / (yj - yi + 1e-12) + xi:
            inside = not inside
        j = i
    if inside or margin <= 0:
        return inside
    # distance to the polygon boundary
    for i in range(n):
        x1, y1 = poly[i]
        x2, y2 = poly[(i + 1) % n]
        dx, dy = x2 - x1, y2 - y1
        t = max(0.0, min(1.0, ((x - x1) * dx + (y - y1) * dy) / (dx * dx + dy * dy + 1e-12)))
        if math.hypot(x - (x1 + t * dx), y - (y1 + t * dy)) < margin:
            return True
    return False


def blob(cx, cy, rx, ry, seed, n=30, wobble=0.16, rot=0.0):
    rng = random.Random(seed)
    ph = [rng.uniform(0, 6.28) for _ in range(3)]
    pts = []
    for k in range(n):
        a = 2 * math.pi * k / n
        w = 1 + wobble * (math.sin(2 * a + ph[0]) * 0.6 + math.sin(3 * a + ph[1]) * 0.4 + math.sin(5 * a + ph[2]) * 0.2)
        x, y = math.cos(a) * rx * w, math.sin(a) * ry * w
        c, s = math.cos(rot), math.sin(rot)
        pts.append((cx + x * c - y * s, cy + x * s + y * c))
    return pts


def inflate(poly, k):
    cx = sum(p[0] for p in poly) / len(poly)
    cy = sum(p[1] for p in poly) / len(poly)
    out = []
    for x, y in poly:
        d = math.hypot(x - cx, y - cy) or 1
        out.append((x + (x - cx) / d * k, y + (y - cy) / d * k))
    return out


# --------------------------------------------------------------------------
# generic scene pieces
# --------------------------------------------------------------------------
def add_ground(ctx, mat):
    pts = [px_to_grid(ctx.stage, x, y) for x in (-1600, FW + 1600) for y in (-2500, FH + 2500)]
    gx0, gx1 = min(p[0] for p in pts), max(p[0] for p in pts)
    gy0, gy1 = min(p[1] for p in pts), max(p[1] for p in pts)
    b = Batch("ground", mat)
    b.quad(gx0, gy0, gx1, gy1, 0.0)
    b.build()


def add_water_body(ctx, poly, shore="#ead9a4", water="#35a7f2", deep="#2689e2", z=0.0, rim=0.30, stone_rim=False):
    """Pond / lake: shore ring, water, deep centre.  Registers the polygon as water."""
    ctx.water.append(poly)
    B = ctx.B
    B.get("shore", M(shore, 0.95)).poly(inflate(poly, rim), z + 0.010)
    if stone_rim:
        rb = B.get("rim", M("#c9c5bb", 0.85))
        outer, inner = inflate(poly, rim * 0.62), poly
        n = len(poly)
        for k in range(n):
            a, b = inner[k], inner[(k + 1) % n]
            c, d = outer[(k + 1) % n], outer[k]
            va, vb, vc, vd = (rb._v(a[0], a[1], z + 0.07), rb._v(b[0], b[1], z + 0.07), rb._v(c[0], c[1], z + 0.07),
                              rb._v(d[0], d[1], z + 0.07))
            rb.bm.faces.new((va, vb, vc, vd))
            # outer wall
            ve0, ve1 = rb._v(d[0], d[1], z + 0.012), rb._v(c[0], c[1], z + 0.012)
            rb.bm.faces.new((vd, vc, ve1, ve0))
    B.get("water_" + water, water_mat(water)).poly(poly, z + 0.030 if not stone_rim else z + 0.040)
    cx = sum(p[0] for p in poly) / len(poly)
    cy = sum(p[1] for p in poly) / len(poly)
    inner = [(cx + (x - cx) * 0.62, cy + (y - cy) * 0.62) for x, y in poly]
    B.get("deep_" + deep, water_mat(deep, emit=0.12)).poly(inner, z + 0.034 if not stone_rim else z + 0.044)


def smooth_path(pts, sub=4):
    """Catmull-Rom smoothing of a polyline of (x, y) points."""
    if len(pts) < 3:
        return pts
    P = [pts[0]] + list(pts) + [pts[-1]]
    out = []
    for i in range(1, len(P) - 2):
        p0, p1, p2, p3 = P[i - 1], P[i], P[i + 1], P[i + 2]
        for s in range(sub):
            t = s / sub
            t2, t3 = t * t, t * t * t
            out.append(tuple(0.5 * ((2 * p1[k]) + (-p0[k] + p2[k]) * t + (2 * p0[k] - 5 * p1[k] + 4 * p2[k] - p3[k]) * t2
                                    + (-p0[k] + 3 * p1[k] - 3 * p2[k] + p3[k]) * t3) for k in (0, 1)))
    out.append(pts[-1])
    return out


def ribbon(ctx, pts, width, key, mat, z):
    """Constant-width ribbon along a polyline of grid points (mitred, shared vertices)."""
    B = ctx.B.get(key, mat)
    n = len(pts)
    left, right = [], []
    for k, (x, y) in enumerate(pts):
        if k == 0:
            dx, dy = pts[1][0] - x, pts[1][1] - y
        elif k == n - 1:
            dx, dy = x - pts[k - 1][0], y - pts[k - 1][1]
        else:
            dx, dy = pts[k + 1][0] - pts[k - 1][0], pts[k + 1][1] - pts[k - 1][1]
        L = math.hypot(dx, dy) or 1
        nx, ny = -dy / L * width / 2, dx / L * width / 2
        left.append(B._v(x + nx, y + ny, z))
        right.append(B._v(x - nx, y - ny, z))
    for k in range(n - 1):
        B.bm.faces.new((left[k], left[k + 1], right[k + 1], right[k]))


def stream(ctx, pts, width, water="#35a7f2", shore="#ead9a4"):
    """Water ribbon (+ sandy banks); the swept area is registered as water polygons for clearance."""
    sp = smooth_path(pts, 5)
    ribbon(ctx, sp, width + 0.55, "shore", M(shore, 0.95), 0.009)
    ribbon(ctx, sp, width, "water_" + water, water_mat(water), 0.031)
    ribbon(ctx, sp, width * 0.55, "deep_s", water_mat("#2689e2", emit=0.12), 0.035)
    for (x0, y0), (x1, y1) in zip(sp[:-1], sp[1:]):
        dx, dy = x1 - x0, y1 - y0
        L = math.hypot(dx, dy) or 1
        nx, ny = -dy / L * (width / 2 + 0.2), dx / L * (width / 2 + 0.2)
        ctx.water.append([(x0 + nx, y0 + ny), (x1 + nx, y1 + ny), (x1 - nx, y1 - ny), (x0 - nx, y0 - ny)])


def scatter(ctx, n, region, make, tries=40, rmin=0.8, **ok_kw):
    """Poisson-like placement of `n` objects: region(rng) -> (gx, gy) candidate; make(gx, gy, rng) builds one."""
    rng = ctx.rng
    placed = 0
    for _ in range(n * tries):
        gx, gy = region(rng)
        if not ctx.ok(gx, gy, **ok_kw):
            continue
        if not ctx.free_for(gx, gy, rmin):
            continue
        ctx.placed.append((gx, gy, rmin))
        make(gx, gy, rng)
        placed += 1
        if placed >= n:
            break
    return placed


def whole_view(ctx):
    def f(rng):
        return (rng.uniform(ctx.gmin[0], ctx.gmax[0]), rng.uniform(ctx.gmin[1], ctx.gmax[1]))
    return f


def clone_at(ctx, tpl, gx, gy, rot=None, scale=1.0, z=0.0):
    rng = ctx.rng
    return Templates.clone(tpl, W(gx, gy, z), rng.uniform(0, 360) if rot is None else rot, scale)
