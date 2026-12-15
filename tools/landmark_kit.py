"""Rework R8 landmark sprites: shared kit (Blender python, bpy).

Every landmark is rendered on the L pad (3.0 x 3.0, top at LZ) with the STAGE camera / sun / pad conventions of
tools/parcel_models.py (+X = front, screen down-left; +Y = right side, screen down-right).  A landmark of N stages gets
N + 1 sprites: k = 0 (foundation + scaffold + crane) ... k = N (finished, gold rimmed plaza, gardens, flags).
Parts carry a tier t (1..N): a part is drawn once k >= t.  While k < N the top of the built part is wrapped in scaffolding
and a tower crane / props stand around it (see `Site`).

Sources: primitives (boxes, cylinders, extruded profiles) from render_sprites / models_new; Kenney Nature Kit (CC0) trees,
rocks, flowers, bushes via render_sprites.import_model.  No Kenney city-kit model is used.  No text, no real emblems.
"""
import math
import random

import bmesh
import bpy
from mathutils import Matrix, Vector

import render_sprites as R
from render_sprites import M, box, cyl, cone, sphere, group
import models_new as MN
from models_new import Batch, Wins, plate, column_row, steps_x, tri_prism
import city_models as CM

LZ = CM.LZ
GOLD = "#f2b632"
GOLD_D = "#c98f1c"
STONE = "#f1e6cb"
STONE_D = "#d6c39b"
BRICK = "#c4623f"
SLATE = "#4f5d7a"
COPPER = "#4fb6a0"
WHITE = "#fbf8ee"
GLASS = "#8fd3f7"
WATER = "#46b4f0"
WOOD = "#9a6a3e"
Z = LZ            # ground level of every landmark


class Ctx:
    """k = number of finished stages, N = stage count."""

    def __init__(self, k, N):
        self.k, self.N = k, N
        self.fin = k >= N

    def has(self, t):
        return self.k >= t


# --------------------------------------------------------------------------
# geometry helpers
# --------------------------------------------------------------------------
def beam(b, p0, p1, w, mat, w2=None):
    """Thin square rod from p0 to p1 into batch b."""
    a, c = Vector(p0), Vector(p1)
    v = c - a
    L = v.length
    if L < 1e-6:
        return
    q = v.to_track_quat("Z", "Y")
    m = Matrix.Translation((a + c) / 2) @ q.to_matrix().to_4x4() @ Matrix.Diagonal((w, w2 or w, L, 1.0))
    bmesh.ops.create_cube(b._bm(mat), size=1.0, matrix=m)


def prism(b, pts, x0, x1, mat, axis="x"):
    """Polygon in the (u, z) plane extruded along `axis` (x: u = y; y: u = x) from x0 to x1 (concave allowed, no holes)."""
    bm = b._bm(mat)
    if axis == "x":
        front = [bm.verts.new((x1, p[0], p[1])) for p in pts]
        back = [bm.verts.new((x0, p[0], p[1])) for p in pts]
    else:
        front = [bm.verts.new((p[0], x1, p[1])) for p in pts]
        back = [bm.verts.new((p[0], x0, p[1])) for p in pts]
    bm.faces.new(front)
    bm.faces.new(list(reversed(back)))
    n = len(pts)
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new((front[i], back[i], back[j], front[j]))
    bmesh.ops.recalc_face_normals(bm, faces=[f for f in bm.faces])


def arch_profile(w, h, ow, oh, seg=10, y0=0.0):
    """Inverted-U block profile (y, z): outer w x h, round-topped opening ow wide, oh tall (to the spring + radius)."""
    hs = oh - ow / 2
    pts = [(y0 - w / 2, 0), (y0 - w / 2, h), (y0 + w / 2, h), (y0 + w / 2, 0), (y0 + ow / 2, 0), (y0 + ow / 2, hs)]
    for i in range(1, seg):
        a = math.pi * i / seg
        pts.append((y0 + math.cos(a) * ow / 2, hs + math.sin(a) * ow / 2))
    pts += [(y0 - ow / 2, hs), (y0 - ow / 2, 0)]
    return pts


def star_pts(r, ri, n=5, rot=90.0):
    out = []
    for i in range(2 * n):
        a = math.radians(rot) + math.pi * i / n
        rr = r if i % 2 == 0 else ri
        out.append((math.cos(a) * rr, math.sin(a) * rr))
    return out


def flat_poly(b, pts, z, h, mat, cx=0.0, cy=0.0):
    """Polygon in the XY plane extruded upwards (star inlays, plazas)."""
    bm = b._bm(mat)
    lo = [bm.verts.new((cx + p[0], cy + p[1], z)) for p in pts]
    hi = [bm.verts.new((cx + p[0], cy + p[1], z + h)) for p in pts]
    bm.faces.new(hi)
    bm.faces.new(list(reversed(lo)))
    n = len(pts)
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new((lo[i], lo[j], hi[j], hi[i]))
    bmesh.ops.recalc_face_normals(bm, faces=[f for f in bm.faces])


def ring_wall(b, r_out, r_in, z, h, mat, seg=28):
    """Hollow cylinder (basin rim)."""
    bm = b._bm(mat)
    for i in range(seg):
        a0, a1 = 2 * math.pi * i / seg, 2 * math.pi * (i + 1) / seg
        c0, s0, c1, s1 = math.cos(a0), math.sin(a0), math.cos(a1), math.sin(a1)
        o0 = bm.verts.new((c0 * r_out, s0 * r_out, z))
        o1 = bm.verts.new((c1 * r_out, s1 * r_out, z))
        o2 = bm.verts.new((c1 * r_out, s1 * r_out, z + h))
        o3 = bm.verts.new((c0 * r_out, s0 * r_out, z + h))
        i0 = bm.verts.new((c0 * r_in, s0 * r_in, z))
        i1 = bm.verts.new((c1 * r_in, s1 * r_in, z))
        i2 = bm.verts.new((c1 * r_in, s1 * r_in, z + h))
        i3 = bm.verts.new((c0 * r_in, s0 * r_in, z + h))
        bm.faces.new((o0, o1, o2, o3))
        bm.faces.new((i1, i0, i3, i2))
        bm.faces.new((o3, o2, i2, i3))
    bmesh.ops.recalc_face_normals(bm, faces=[f for f in bm.faces])


def tree(x, y, kind="tree_default", s=0.9, rot=0.0):
    return CM.nat_tree(x, y, kind, s, rot)


def nat(name, x, y, s=1.0, rot=0.0, z=None):
    return R.import_model("nature-kit", name, pos=(x, y, (LZ - 0.01) if z is None else z), rot_z=rot, scale=s)


def lamp(x, y, h=0.5):
    MN.lamp_post(x, y, LZ, h)


def flagpole(x, y, h=0.9, col="#d9402f"):
    R.flag(None, (x, y, LZ), h, col)


def bench(x, y, rot=0.0):
    CM.bench(x, y, rot, 1.0)


def pad(c, tiles=("#e9e1cb", "#ded4b9", "#f1ebd8"), n=9, seed=4, rim_site="#9a8f7c"):
    """Landmark plaza: a gold rim once finished."""
    CM.civic_pad(3.0, top=tiles[0], rim=GOLD_D if c.fin else rim_site, tiles=tiles, n=n, seed=seed)
    if c.fin:
        b = Batch("goldline", bev=0.0)
        L = 2.94
        t = 0.045
        g = M(GOLD, 0.3, 0.7)
        for sx in (-1, 1):
            b.box((L - 0.06, t, 0.014), (0, sx * (L / 2 - 0.05), LZ - 0.006), g)
            b.box((t, L - 0.06, 0.014), (sx * (L / 2 - 0.05), 0, LZ - 0.006), g)
        b.flush()


def corner_trees(c, tier=None, kinds=("tree_default", "tree_oak", "tree_default", "tree_oak"), spots=None, s=0.85):
    if tier is not None and not c.has(tier):
        return
    spots = spots or [(1.2, -1.2), (-1.2, 1.2), (1.2, 1.2), (-1.2, -1.2)]
    for i, (x, y) in enumerate(spots):
        tree(x, y, kinds[i % len(kinds)], s, rot=37 * i)


# --------------------------------------------------------------------------
# construction site
# --------------------------------------------------------------------------
def foundation(x0, x1, y0, y1):
    """Concrete slab with rebar stubs and survey stakes: the k = 0 state of every landmark."""
    conc, conc_d = M("#cdc8bc", 0.85), M("#aaa59a", 0.9)
    b = Batch("found", bev=0.008)
    cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
    b.box((x1 - x0 + 0.08, y1 - y0 + 0.08, 0.05), (cx, cy, LZ), conc_d)
    b.box((x1 - x0, y1 - y0, 0.04), (cx, cy, LZ + 0.05), conc)
    rb = M("#b0643a", 0.5, 0.6)
    nx = max(2, int((x1 - x0) / 0.3))
    ny = max(2, int((y1 - y0) / 0.3))
    for i in range(nx + 1):
        for j in range(ny + 1):
            if i in (0, nx) or j in (0, ny):
                b.cyl(0.011, 0.2, (x0 + (x1 - x0) * i / nx, y0 + (y1 - y0) * j / ny, LZ + 0.09), rb, seg=5)
    b.flush()
    # a few formwork boards leaning on the slab
    wd = M("#b88a52", 0.9)
    f = Batch("form", bev=0.0)
    f.box((x1 - x0, 0.03, 0.14), (cx, y0 - 0.06, LZ), wd)
    f.box((0.03, y1 - y0, 0.14), (x0 - 0.06, cy, LZ), wd)
    f.flush()


def scaffold(x0, x1, y0, y1, ztop, fh=0.34, net=False):
    """Yellow scaffolding on the two visible faces (+X, +Y) of a footprint up to ztop."""
    pipe, plank = M("#e0a52f", 0.5, 0.3), M("#b88a52", 0.85)
    ox, oy = x1 + 0.1, y1 + 0.1
    b = Batch("scaf")
    ny = max(2, int((y1 - y0) / 0.4))
    nx = max(2, int((x1 - x0) / 0.4))
    for k in range(ny + 1):
        b.cyl(0.011, ztop - LZ, (ox, y0 + (y1 - y0) * k / ny, LZ), pipe, seg=6)
    for k in range(nx + 1):
        b.cyl(0.011, ztop - LZ, (x0 + (x1 - x0) * k / nx, oy, LZ), pipe, seg=6)
    z = LZ + 0.12
    while z < ztop - 0.02:
        b.box((0.012, y1 - y0 + 0.02, 0.012), (ox, (y0 + y1) / 2, z + fh * 0.5), pipe)
        b.box((x1 - x0 + 0.02, 0.012, 0.012), ((x0 + x1) / 2, oy, z + fh * 0.5), pipe)
        b.box((0.1, y1 - y0, 0.014), (ox - 0.05, (y0 + y1) / 2, z), plank)
        b.box((x1 - x0, 0.1, 0.014), ((x0 + x1) / 2, oy - 0.05, z), plank)
        z += fh
    for k in range(ny):
        ya, yb = y0 + (y1 - y0) * k / ny, y0 + (y1 - y0) * (k + 1) / ny
        beam(b, (ox, ya, LZ + 0.1), (ox, yb, min(ztop, LZ + 0.1 + fh * 2)), 0.011, pipe)
    for k in range(nx):
        xa, xb = x0 + (x1 - x0) * k / nx, x0 + (x1 - x0) * (k + 1) / nx
        beam(b, (xa, oy, LZ + 0.1), (xb, oy, min(ztop, LZ + 0.1 + fh * 2)), 0.011, pipe)
    if net:
        netm = M("#4fa86b", 0.9)
        b.box((0.008, y1 - y0, min(0.5, ztop - LZ - 0.2)), (ox + 0.006, (y0 + y1) / 2, ztop - 0.5), netm)
    b.flush()


def tower_crane(x, y, h, jib=1.7, dirn=-35.0):
    yel, dark, conc = M("#f5b81c", 0.45, 0.2), M("#3b3f48", 0.5, 0.3), M("#a9a59b", 0.85)
    Cr = Batch("crane", bev=0.006)
    Cr.box((0.3, 0.3, 0.08), (x, y, LZ), M("#8a929e", 0.6))
    for (dx, dy) in ((-0.07, -0.07), (0.07, -0.07), (0.07, 0.07), (-0.07, 0.07)):
        Cr.box((0.025, 0.025, h), (x + dx, y + dy, LZ + 0.08), yel)
    n = int(h / 0.2)
    for k in range(n):
        z = LZ + 0.08 + k * h / n
        Cr.box((0.16, 0.012, 0.012), (x, y - 0.07, z), yel, rot=(0, 30 if k % 2 else -30, 0))
        Cr.box((0.012, 0.16, 0.012), (x + 0.07, y, z), yel, rot=(30 if k % 2 else -30, 0, 0))
    zt = LZ + 0.08 + h
    Cr.box((0.22, 0.22, 0.14), (x, y, zt), yel)
    Cr.box((0.16, 0.18, 0.08), (x + 0.06, y, zt + 0.02), M("#a9dcf7", 0.1, emit=0.2))
    a = math.radians(dirn)
    ca, sa = math.cos(a), math.sin(a)
    Cr.box((jib, 0.08, 0.08), (x + ca * jib / 2, y + sa * jib / 2, zt + 0.16), yel, rot_z=dirn)
    Cr.box((0.5, 0.08, 0.06), (x - ca * 0.3, y - sa * 0.3, zt + 0.16), yel, rot_z=dirn)
    Cr.box((0.22, 0.2, 0.16), (x - ca * 0.5, y - sa * 0.5, zt + 0.06), conc)
    Cr.flush()
    hx, hy = x + ca * jib * 0.8, y + sa * jib * 0.8
    cyl(0.006, h * 0.35, (hx, hy, zt + 0.1 - h * 0.35), dark, seg=4)
    box((0.14, 0.14, 0.07), (hx, hy, zt + 0.06 - h * 0.35), M("#c8603f", 0.85))


def site_props(seed=1, skip=()):
    """Cones, pallets, sand and a mixer on the pad rim (never in the middle)."""
    for k, (x, y) in enumerate(((1.35, -1.35), (1.35, -1.08), (1.08, -1.35), (-1.35, 1.35), (-1.35, 1.08))):
        if (x, y) not in skip:
            R.cone_model((x, y, LZ), 15 * k, 1.6)
    MN.pallet_stack(1.3, 0.2, LZ, 3)
    MN.pallet_stack(-1.3, -1.25, LZ, 2)
    sand = M("#d9b77a", 0.95)
    sphere(0.22, (1.25, 1.25, LZ - 0.07), sand, sub=2, scale=(1.2, 1.0, 0.55))
    MN.truck(1.2, -0.6, LZ, 90.0, col="#f5b81c", cab="#e0832f", s=0.9)


class Site:
    """Everything that says "under construction": scaffold around (x0..x1, y0..y1) up to ztop, tower crane, props."""

    def __init__(self, c, rect, ztop, crane_at=(-1.25, 1.2), crane_h=None, crane_dir=-35.0, scaf=True):
        self.c, self.rect, self.ztop, self.scaf = c, rect, ztop, scaf
        self.crane_at, self.crane_h, self.crane_dir = crane_at, crane_h, crane_dir

    def draw(self):
        if self.c.fin:
            return
        x0, x1, y0, y1 = self.rect
        if self.scaf:
            scaffold(x0, x1, y0, y1, self.ztop + 0.15)
        h = self.crane_h or max(1.4, self.ztop + 0.7)
        tower_crane(self.crane_at[0], self.crane_at[1], h, jib=1.9, dirn=self.crane_dir)
        site_props()


def wins_row_x(W, face, wall, lats, z, w=0.11, h=0.18, **kw):
    for l in lats:
        W.one(face, wall, l, z, w, h, **kw)


def clock_face(x, y, z, face="+X", r=0.14):
    R.clock(None, (x, y, z), face, r)
