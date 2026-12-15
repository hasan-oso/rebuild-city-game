"""New building models for Omranha stages 2 and 3 (Blender python, bpy).

    NEW_BUILDERS = {"library": f, "bank": f, "hotel": f, "mall": f, "factory": f, "stadium": f, "tower": f}

Every builder is   f(form=1, pad=True)   with form in 1..3 (small / bigger / grand).  Call it AFTER the scene has
been set up (render_sprites.new_scene / stage_core.new_stage_scene), exactly like the b_* sprite functions of
render_sprites.py: it builds the shared 2x2 pad itself (`render_sprites.build_pad()`, skip with pad=False) and then
the building on top of it.  Conventions are those of render_sprites.py:
  * origin = centre of the pad, pad top = PAD_Z, world +X is the building front / door side (screen down-left),
    world +Y is the right-hand side (screen down-right); footprint <= 1.8 x 1.8 (small props <= 1.9), height <= 2.4
    (tower <= 3.0); every builder runs in well under 1 s.
  * all primitives / materials (M, box, cyl, gable, awning, flag, book_icon, helipad, import_model, ...) come from
    render_sprites; this file only adds composition helpers (Batch = many boxes/cylinders merged per material,
    Wins = window grids, column_row, steps_x, roof_deck, ...).  Kenney CC0 GLBs are only used for the shipping
    containers and the horizontal tank of the factory (via render_sprites.import_model, recorded in SOURCES).
"""
import sys
import os
import math
import random

import bpy
import bmesh
from mathutils import Matrix

from contextlib import contextmanager

_HERE = os.path.dirname(os.path.abspath(__file__))


def _load_rs():
    """The render_sprites module that is already running (as `render_sprites` or as `__main__`)."""
    m = sys.modules.get("render_sprites")
    if m is not None and hasattr(m, "build_pad"):
        return m
    mm = sys.modules.get("__main__")
    if mm is not None and hasattr(mm, "build_pad") and hasattr(mm, "SPRITES"):
        return mm
    if _HERE not in sys.path:
        sys.path.insert(0, _HERE)
    import render_sprites
    return render_sprites


RS = _load_rs()
M = RS.M
PAD_Z = RS.PAD_Z
Z0 = PAD_Z

# --------------------------------------------------------------------------
# Palette (bright, saturated)
# --------------------------------------------------------------------------
GLASS = "#78c8f4"
GOLD = "#f5b81c"
STEEL = "#cfd5dc"
DARK = "#2b2d33"
WHITE = "#fbfaf4"


# --------------------------------------------------------------------------
# Low level: bevel, smooth, batches
# --------------------------------------------------------------------------
@contextmanager
def shifted(dx=0.0, dy=0.0):
    """Everything created inside the block is moved by (dx, dy) afterwards (centres the model on the pad)."""
    before = set(bpy.context.scene.objects)
    yield
    for ob in bpy.context.scene.objects:
        if ob not in before and ob.parent is None:
            ob.location.x += dx
            ob.location.y += dy


def bevel(ob, w=0.012, seg=2):
    md = ob.modifiers.new("bv", "BEVEL")
    md.width = w
    md.segments = seg
    md.limit_method = "ANGLE"
    md.angle_limit = math.radians(35)
    return ob


def smooth(ob):
    for p in ob.data.polygons:
        p.use_smooth = True
    return ob


def bx(size, pos, mat, rot=(0, 0, 0), center=False, bev=0.012, parent=None, name="box"):
    """render_sprites.box + a small bevel (so edges catch the light)."""
    ob = RS.box(size, pos, mat, rot=rot, center=center, name=name, parent=parent)
    w = min(bev, min(size) * 0.3)
    if bev and w >= 0.004:
        bevel(ob, w)
    return ob


_AXIS = {"z": None,
         "x": Matrix.Rotation(math.radians(90), 4, "Y"),
         "y": Matrix.Rotation(math.radians(-90), 4, "X")}


class Batch:
    """Accumulates many axis aligned boxes / cylinders into ONE mesh object per material (fast, light)."""

    def __init__(self, name="batch", parent=None, bev=0.0):
        self.name, self.parent, self.bev = name, parent, bev
        self.d = {}

    def _bm(self, mat):
        e = self.d.get(mat.name)
        if e is None:
            e = (mat, bmesh.new())
            self.d[mat.name] = e
        return e[1]

    def box(self, size, pos, mat, center=False, rot_z=0.0, rot=None):
        z = pos[2] if center else pos[2] + size[2] / 2
        m = Matrix.Translation((pos[0], pos[1], z)) @ Matrix.Rotation(math.radians(rot_z), 4, "Z")
        if rot is not None:
            m = (m @ Matrix.Rotation(math.radians(rot[2]), 4, "Z") @ Matrix.Rotation(math.radians(rot[1]), 4, "Y")
                 @ Matrix.Rotation(math.radians(rot[0]), 4, "X"))
        m = m @ Matrix.Diagonal((size[0], size[1], size[2], 1.0))
        bmesh.ops.create_cube(self._bm(mat), size=1.0, matrix=m)

    def cyl(self, r, h, pos, mat, seg=14, r2=None, axis="z", center=False):
        """Cylinder / cone frustum along `axis`; pos = base centre (centre when center=True)."""
        off = 0.0 if center else h / 2
        v = {"z": (0, 0, off), "x": (off, 0, 0), "y": (0, off, 0)}[axis]
        m = Matrix.Translation((pos[0] + v[0], pos[1] + v[1], pos[2] + v[2]))
        if _AXIS[axis] is not None:
            m = m @ _AXIS[axis]
        bmesh.ops.create_cone(self._bm(mat), cap_ends=True, cap_tris=False, segments=seg, radius1=r,
                              radius2=r if r2 is None else r2, depth=h, matrix=m)

    def flush(self):
        out = []
        for mat, bm in self.d.values():
            ob = RS._finish(self.name, bm, mat, (0, 0, 0), (0, 0, 0), self.parent)
            if self.bev:
                bevel(ob, self.bev)
            out.append(ob)
        self.d = {}
        return out


# --------------------------------------------------------------------------
# Facade helpers (face "+X" = front, "+Y" = right side).  wall = coordinate of the wall plane,
# lat = lateral centre (y for +X, x for +Y), z = absolute bottom.
# --------------------------------------------------------------------------
def plate(b, face, wall, lat, z, w, h, d, mat):
    if face == "+X":
        b.box((d, w, h), (wall + d / 2, lat, z), mat)
    else:
        b.box((w, d, h), (lat, wall + d / 2, z), mat)


def disc_on(b, face, wall, lat, zc, r, d, mat, seg=18):
    """round plate standing on the wall."""
    if face == "+X":
        b.cyl(r, d, (wall, lat, zc), mat, seg=seg, axis="x", center=False)
    else:
        b.cyl(r, d, (lat, wall, zc), mat, seg=seg, axis="y", center=False)


class Wins:
    """Windows (frame + glass + sill + optional cross bars / arch) batched into 3-4 objects."""

    def __init__(self, glass=GLASS, frame=WHITE, sill=None, emit=0.22, name="win"):
        self.g = Batch(name + "_glass")
        self.f = Batch(name + "_frame")
        self.s = Batch(name + "_sill")
        self.gm = M(glass, 0.10, emit=emit, spec=0.8)
        self.fm = M(frame, 0.6)
        self.sm = M(sill or frame, 0.7)

    def one(self, face, wall, lat, z, w=0.14, h=0.2, arch=False, cross=True, sill=True, d=0.02, fw=0.025):
        f, g = self.f, self.g
        plate(f, face, wall, lat, z - fw, w + 2 * fw, h + 2 * fw, d, self.fm)
        plate(g, face, wall, lat, z, w, h, d + 0.008, self.gm)
        if arch:
            if face == "+X":
                f.cyl(w / 2 + fw, d, (wall, lat, z + h), self.fm, seg=14, axis="x")
                g.cyl(w / 2, d + 0.008, (wall, lat, z + h), self.gm, seg=14, axis="x")
            else:
                f.cyl(w / 2 + fw, d, (lat, wall, z + h), self.fm, seg=14, axis="y")
                g.cyl(w / 2, d + 0.008, (lat, wall, z + h), self.gm, seg=14, axis="y")
        if cross:
            plate(f, face, wall, lat, z, 0.012, h + (w / 2 if arch else 0), d + 0.016, self.fm)
            plate(f, face, wall, lat, z + h * 0.52, w, 0.012, d + 0.016, self.fm)
        if sill:
            plate(self.s, face, wall, lat, z - fw - 0.03, w + 0.08, 0.03, d + 0.035, self.sm)

    def grid(self, face, wall, c, z0, nx, nz, w, h, px, pz, **kw):
        for i in range(nx):
            for j in range(nz):
                self.one(face, wall, c + (i - (nx - 1) / 2) * px, z0 + j * pz, w, h, **kw)

    def done(self):
        for b in (self.g, self.f, self.s):
            b.flush()


def column_row(b, face, wall, lats, z0, h, r, mat, cap=None, seg=14):
    """Round columns with base + capital standing in front of `wall` (centre at wall + off)."""
    for c in lats:
        p = (wall, c) if face == "+X" else (c, wall)
        b.cyl(r * 1.28, 0.035, (p[0], p[1], z0), mat, seg=seg)
        b.cyl(r, h - 0.07, (p[0], p[1], z0 + 0.035), mat, seg=seg, r2=r * 0.9)
        b.cyl(r * 1.22, 0.035, (p[0], p[1], z0 + h - 0.035), mat, seg=seg)
        b.box((r * 2.9, r * 2.9, 0.03), (p[0], p[1], z0 + h - 0.008), cap or mat)


def steps_x(b, x_wall, y_c, width, n, rise, run, z0, mat, mat2=None):
    for i in range(n):
        d = (i + 1) * run
        b.box((d, width + 0.03 * (n - 1 - i) * 2, (n - i) * rise), (x_wall + d / 2, y_c, z0), mat2 if (mat2 and i % 2) else mat)


def roof_deck(rim, deck, xc, yc, w, d, z, rim_h=0.07, rim_w=0.05, rim_mat=None, deck_mat=None):
    """Flat roof: parapet ring (batch `rim`) of outer size w x d standing on z + a recessed coloured deck."""
    rim.box((w, rim_w, rim_h), (xc, yc + d / 2 - rim_w / 2, z), rim_mat)
    rim.box((w, rim_w, rim_h), (xc, yc - d / 2 + rim_w / 2, z), rim_mat)
    rim.box((rim_w, d - 2 * rim_w, rim_h), (xc + w / 2 - rim_w / 2, yc, z), rim_mat)
    rim.box((rim_w, d - 2 * rim_w, rim_h), (xc - w / 2 + rim_w / 2, yc, z), rim_mat)
    deck.box((w - 2 * rim_w, d - 2 * rim_w, 0.03), (xc, yc, z), deck_mat)


def hvac(b, x, y, z, w=0.14, d=0.10, h=0.07, mat=None, fan=None):
    """Rooftop air-conditioning box with a fan disc."""
    b.box((w, d, h), (x, y, z), mat)
    if fan is not None:
        b.cyl(min(w, d) * 0.32, 0.012, (x, y, z + h), fan, seg=10)


def tri_prism(w, d, h, pos, mat, rot=(0, 0, 0), over=0.0, name="gable", bev=0.0):
    """Gable prism, ridge along local X (triangle faces +X): pediment / gable roof (render_sprites.gable)."""
    ob = RS.gable(w, d, h, pos, mat, rot=rot, name=name, overhang=over)
    if bev:
        bevel(ob, bev)
    return ob


def lamp_post(x, y, z=Z0, h=0.5, col="#2d3036", glow="#ffe9a0"):
    b = Batch("lamp")
    b.cyl(0.03, 0.04, (x, y, z), M(col, 0.5, 0.4), seg=8)
    b.cyl(0.014, h, (x, y, z), M(col, 0.5, 0.4), seg=6)
    b.flush()
    RS.sphere(0.045, (x, y, z + h + 0.03), M(glow, 0.3, emit=2.0), sub=1)


def potted_tree(x, y, z=Z0, h=0.42, r=0.14, crown="#3fae4a"):
    b = Batch("pot")
    b.box((0.13, 0.13, 0.08), (x, y, z), M("#b8643c", 0.8))
    b.cyl(0.02, h * 0.5, (x, y, z + 0.08), M("#7a5232", 0.9), seg=6)
    b.flush()
    RS.sphere(r, (x, y, z + h * 0.5 + r * 0.9), M(crown, 0.9), sub=2, scale=(1, 1, 1.1))


def book_pile(x, y, z=Z0, n=5, seed=1, s=1.0):
    rng = random.Random(seed)
    b = Batch("books")
    cols = ["#d9402f", "#2f6fd0", "#f2b41f", "#3aa84a", "#9b4fd0", "#ff7aa8"]
    zz = z
    for i in range(n):
        w, d, hh = rng.uniform(0.11, 0.15) * s, rng.uniform(0.08, 0.11) * s, rng.uniform(0.022, 0.034) * s
        b.box((w, d, hh), (x + rng.uniform(-0.012, 0.012), y + rng.uniform(-0.012, 0.012), zz), M(cols[rng.randrange(len(cols))], 0.7),
              rot_z=rng.uniform(-18, 18))
        zz += hh
    b.flush()


def car(x, y, z=Z0, col="#d9402f", rot_z=0.0, s=1.0):
    """Tiny low-poly car, nose towards local +X."""
    g = RS.group("car", pos=(x, y, z), rot=(0, 0, rot_z), scale=s)
    b = Batch("car", parent=g)
    body, dark, glass = M(col, 0.35, 0.0, spec=0.7), M("#25272c", 0.8), M("#a9dcf7", 0.1, emit=0.15)
    b.box((0.30, 0.15, 0.065), (0, 0, 0.025), body)
    b.box((0.17, 0.135, 0.06), (-0.015, 0, 0.088), glass)
    b.box((0.15, 0.14, 0.012), (-0.015, 0, 0.145), body)
    for sx in (-0.095, 0.095):
        for sy in (-1, 1):
            b.cyl(0.032, 0.03, (sx, sy * 0.07, 0.032), dark, seg=8, axis="y", center=True)
    b.box((0.012, 0.11, 0.02), (0.152, 0, 0.055), M("#fff3b0", 0.3, emit=1.0))
    b.flush()
    for ob in g.children:
        bevel(ob, 0.006, 1)
    return g


def pole_flag(x, y, z=Z0, h=0.9, col="#d9402f", w=0.26, ht=0.16, facing=1, mast="#cfd3d8"):
    RS.flag(None, (x, y, z), h, col, w=w, ht=ht, facing=facing)


def smoke_puff(x, y, z, r=0.1, col="#eef1f5", n=4, seed=1):
    """Low-poly smoke cloud: a few overlapping flat-shaded icospheres."""
    rng = random.Random(seed)
    m = M(col, 0.95, spec=0.1)
    RS.sphere(r, (x, y, z), m, sub=1, scale=(1, 1, 0.85))
    for _ in range(n - 1):
        a = rng.uniform(0, 6.28)
        d = r * rng.uniform(0.7, 1.0)
        RS.sphere(r * rng.uniform(0.55, 0.8), (x + math.cos(a) * d, y + math.sin(a) * d, z + rng.uniform(-0.2, 0.35) * r), m,
                  sub=1, scale=(1, 1, 0.85))


def coin_sign(parent, pos, r=0.14, d=0.025, col=GOLD, face="+X"):
    """Gold coin with a "$" built from little bars (face +X)."""
    gold = M(col, 0.25, 0.7, spec=0.7)
    dark = M("#a87510", 0.4, 0.5)
    x, y, z = pos
    b = Batch("coin", parent=parent)
    if face == "+X":
        b.cyl(r, d, (x, y, z), gold, seg=20, axis="x", center=True)
        b.cyl(r * 0.80, d * 1.5, (x, y, z), dark, seg=20, axis="x", center=True)
        b.cyl(r * 0.72, d * 1.8, (x, y, z), gold, seg=20, axis="x", center=True)
        s = r * 0.13
        xx = x + d * 1.05
        for zz in (-1, 0, 1):
            b.box((d * 0.5, r * 0.62, s * 0.8), (xx, y, z + zz * r * 0.32), dark, center=True)
        b.box((d * 0.5, s * 0.8, r * 0.32), (xx, y - r * 0.27, z + r * 0.16), dark, center=True)
        b.box((d * 0.5, s * 0.8, r * 0.32), (xx, y + r * 0.27, z - r * 0.16), dark, center=True)
        b.box((d * 0.5, s * 0.6, r * 1.7), (xx, y, z), dark, center=True)
    else:
        b.cyl(r, d, (x, y, z), gold, seg=20, axis="y", center=True)
        b.cyl(r * 0.80, d * 1.5, (x, y, z), dark, seg=20, axis="y", center=True)
        b.cyl(r * 0.72, d * 1.8, (x, y, z), gold, seg=20, axis="y", center=True)
    b.flush()


def star_shape(pos, r=0.07, th=0.02, mat=None, n=5, rot_z=0.0):
    """Flat 5-point star plate in the (y, z) plane facing +X (rot_z=90 to face +Y)."""
    bm = bmesh.new()
    pts = []
    for i in range(2 * n):
        a = math.pi / 2 + math.pi * i / n
        rr = r if i % 2 == 0 else r * 0.45
        pts.append((math.cos(a) * rr, math.sin(a) * rr))
    front = [bm.verts.new((th, p[0], p[1])) for p in pts]
    back = [bm.verts.new((0, p[0], p[1])) for p in pts]
    cf, cb = bm.verts.new((th, 0, 0)), bm.verts.new((0, 0, 0))
    for i in range(2 * n):
        j = (i + 1) % (2 * n)
        bm.faces.new((cf, front[i], front[j]))
        bm.faces.new((cb, back[j], back[i]))
        bm.faces.new((front[i], back[i], back[j], front[j]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return RS._finish("star", bm, mat, pos, (0, 0, rot_z))


# ==========================================================================
# LIBRARY  (cream / brown stone, columns, blue roof, book sign)
# ==========================================================================
L_STONE = "#f6e6bb"
L_STONE_D = "#d9b98a"
L_BASE = "#b07a45"
L_TRIM = "#8f5f34"
L_ROOF = "#2f78d6"
L_ROOF_D = "#245fb0"


def _lib_book_emblem(x, z, y=0.0, s=1.6, face="+X"):
    """round blue plate with the open book (reuses render_sprites.book_icon), standing on a wall."""
    b = Batch("emblem")
    b.cyl(0.19 * s / 1.6 * 1.0, 0.02, (x, y, z), M(GOLD, 0.3, 0.6), seg=24, axis="x", center=True)
    b.cyl(0.165 * s / 1.6, 0.03, (x, y, z), M("#2457a8", 0.5), seg=24, axis="x", center=True)
    b.flush()
    RS.book_icon(None, (x + 0.02, y, z), 0.9 * s / 1.6)


def b_library(form=1, pad=True):
    if pad:
        RS.build_pad()
    with shifted(*{1: (-0.08, 0), 2: (-0.12, 0), 3: (-0.16, 0)}[form]):
        _library(form)


def _library(form):
    stone, stone_d, base = M(L_STONE, 0.75), M(L_STONE_D, 0.75), M(L_BASE, 0.8)
    trim = M(L_TRIM, 0.8)
    roof = M(L_ROOF, 0.55, spec=0.5)
    door = M("#6f4325", 0.7)
    W = Wins(frame="#fff7e0", sill="#caa070", name="lib")
    S = Batch("lib_stone", bev=0.012)
    T = Batch("lib_trim", bev=0.008)

    if form == 1:
        # ---- small stone hall with a front gable and a 2-column porch
        x0, x1, y0, y1 = -0.62, 0.30, -0.62, 0.62
        S.box((x1 - x0 + 0.10, y1 - y0 + 0.10, 0.075), (0.5 * (x0 + x1), 0, Z0), base)
        S.box((x1 - x0, y1 - y0, 0.72), (0.5 * (x0 + x1), 0, Z0 + 0.075), stone)
        T.box((x1 - x0 + 0.06, y1 - y0 + 0.06, 0.05), (0.5 * (x0 + x1), 0, Z0 + 0.795), stone_d)
        T.box((x1 - x0 + 0.02, y1 - y0 + 0.02, 0.05), (0.5 * (x0 + x1), 0, Z0 + 0.13), stone_d)        # string course
        zr = Z0 + 0.84
        tri_prism(x1 - x0 + 0.12, y1 - y0 + 0.14, 0.42, (0.5 * (x0 + x1), 0, zr), roof, over=0.0, bev=0.01)
        # cream gable end with the book emblem
        tri_prism(0.03, y1 - y0 - 0.04, 0.34, (x1 + 0.055, 0, zr + 0.005), stone)
        # porch
        px0, px1 = x1, x1 + 0.34
        S.box((px1 - px0 + 0.02, 0.86, 0.075), (0.5 * (px0 + px1), 0, Z0), base)
        column_row(S, "+X", px1 - 0.06, [-0.30, 0.30], Z0 + 0.075, 0.62, 0.045, stone)
        S.box((px1 - px0 + 0.06, 0.92, 0.06), (0.5 * (px0 + px1), 0, Z0 + 0.695), stone_d)
        T.box((px1 - px0 + 0.10, 0.98, 0.035), (0.5 * (px0 + px1), 0, Z0 + 0.755), M(L_ROOF_D, 0.55))
        steps_x(S, px1 - 0.02, 0, 0.62, 3, 0.027, 0.08, Z0, M("#e6d6b2", 0.85))
        # door + windows
        plate(T, "+X", x1, 0, Z0 + 0.075, 0.30, 0.46, 0.02, trim)
        T.cyl(0.15, 0.02, (x1, 0, Z0 + 0.535), trim, seg=14, axis="x")
        plate(S, "+X", x1, 0, Z0 + 0.075, 0.25, 0.43, 0.03, door)
        S.cyl(0.125, 0.03, (x1, 0, Z0 + 0.505), door, seg=14, axis="x")
        plate(T, "+X", x1, 0, Z0 + 0.075, 0.012, 0.58, 0.04, trim)
        for y in (-0.46, 0.46):
            W.one("+X", x1, y, Z0 + 0.25, 0.15, 0.30, arch=True)
        for x in (-0.46, -0.16, 0.14):
            W.one("+Y", y1, x, Z0 + 0.26, 0.15, 0.30, arch=True)
        S.flush(); T.flush(); W.done()
        _lib_book_emblem(x1 + 0.075, zr + 0.17, 0, 1.45)
        # props
        for yy in (-0.78, 0.78):
            RS.bush((px1 + 0.12, yy, Z0), 0.11, flowers="#ff7aa8", seed=2)
        lamp_post(px1 + 0.26, -0.66)
        cart = Batch("cart")
        cart.box((0.20, 0.30, 0.10), (px1 + 0.26, 0.62, Z0 + 0.05), M("#b27a46", 0.85))
        cart.cyl(0.04, 0.02, (px1 + 0.26, 0.62 - 0.17, Z0 + 0.04), M(DARK), seg=8, axis="y", center=True)
        cart.cyl(0.04, 0.02, (px1 + 0.26, 0.62 + 0.17, Z0 + 0.04), M(DARK), seg=8, axis="y", center=True)
        cart.flush()
        book_pile(px1 + 0.26, 0.55, Z0 + 0.15, 4, 3, 1.1)
        book_pile(px1 + 0.26, 0.69, Z0 + 0.15, 3, 4, 1.1)
        RS.tuft(-0.75, 0.80)
        RS.tuft(-0.78, -0.80)

    elif form == 2:
        # ---- bigger hall: roof ridge along Y, 4-column temple front, 2 storeys of windows
        x0, x1, y0, y1 = -0.68, 0.34, -0.74, 0.74
        S.box((x1 - x0 + 0.10, y1 - y0 + 0.10, 0.08), (0.5 * (x0 + x1), 0, Z0), base)
        S.box((x1 - x0, y1 - y0, 0.92), (0.5 * (x0 + x1), 0, Z0 + 0.08), stone)
        T.box((x1 - x0 + 0.06, y1 - y0 + 0.06, 0.05), (0.5 * (x0 + x1), 0, Z0 + 1.0), stone_d)
        T.box((x1 - x0 + 0.02, y1 - y0 + 0.02, 0.04), (0.5 * (x0 + x1), 0, Z0 + 0.50), stone_d)
        zr = Z0 + 1.05
        tri_prism(y1 - y0 + 0.12, x1 - x0 + 0.12, 0.40, (0.5 * (x0 + x1), 0, zr), roof, rot=(0, 0, 90), bev=0.01)
        # ridge cap
        T.box((0.05, y1 - y0 + 0.14, 0.04), (0.5 * (x0 + x1), 0, zr + 0.385), M(L_ROOF_D, 0.55))
        # side wings (lower, blue roof along X)
        # temple front
        tx = x1 + 0.38
        S.box((tx - x1 + 0.06, 1.18, 0.08), (0.5 * (x1 + tx), 0, Z0), base)
        ylist = [-0.45, -0.15, 0.15, 0.45]
        column_row(S, "+X", tx - 0.07, ylist, Z0 + 0.08, 0.84, 0.052, stone)
        S.box((tx - x1 + 0.04, 1.28, 0.10), (0.5 * (x1 + tx), 0, Z0 + 0.92), stone_d)
        tri_prism(tx - x1 + 0.10, 1.34, 0.26, (0.5 * (x1 + tx), 0, Z0 + 1.02), roof, bev=0.01)
        tri_prism(0.03, 1.18, 0.21, (tx + 0.045, 0, Z0 + 1.035), stone)
        steps_x(S, tx - 0.02, 0, 1.0, 4, 0.02, 0.07, Z0, M("#e6d6b2", 0.85))
        # door
        plate(T, "+X", x1, 0, Z0 + 0.08, 0.34, 0.54, 0.02, trim)
        T.cyl(0.17, 0.02, (x1, 0, Z0 + 0.62), trim, seg=14, axis="x")
        plate(S, "+X", x1, 0, Z0 + 0.08, 0.28, 0.5, 0.03, door)
        S.cyl(0.14, 0.03, (x1, 0, Z0 + 0.58), door, seg=14, axis="x")
        plate(T, "+X", x1, 0, Z0 + 0.08, 0.012, 0.66, 0.04, trim)
        # windows: front (two columns each side of the porch, 2 rows) and right side wall
        for y in (-0.62, 0.62):
            W.one("+X", x1, y, Z0 + 0.22, 0.14, 0.30, arch=True)
            W.one("+X", x1, y, Z0 + 0.62, 0.14, 0.24, arch=True)
        for x in (-0.50, -0.17, 0.16):
            W.one("+Y", y1, x, Z0 + 0.22, 0.15, 0.30, arch=True)
            W.one("+Y", y1, x, Z0 + 0.62, 0.15, 0.24, arch=True)
        S.flush(); T.flush(); W.done()
        _lib_book_emblem(tx + 0.07, Z0 + 1.075, 0, 1.0)
        pole_flag(tx + 0.20, 0.92, Z0, 1.15, "#d9402f", facing=-1)
        pole_flag(tx + 0.20, -0.92, Z0, 1.15, "#2f6fd0")
        for yy in (-0.65, 0.65):
            RS.bush((tx + 0.16, yy, Z0), 0.11, flowers="#ff7aa8", seed=3)
        lamp_post(tx + 0.22, 0.74)
        cart = Batch("cart")
        cart.box((0.20, 0.30, 0.10), (tx + 0.22, -0.58, Z0 + 0.05), M("#b27a46", 0.85))
        cart.flush()
        book_pile(tx + 0.22, -0.64, Z0 + 0.10, 4, 5, 1.1)
        book_pile(tx + 0.22, -0.52, Z0 + 0.10, 3, 6, 1.1)
        RS.tuft(-0.68, 0.84)
        RS.tuft(-0.68, -0.84)

    else:
        # ---- grand library: stone block + wings + big blue dome on a drum
        x0, x1, y0, y1 = -0.70, 0.36, -0.88, 0.88
        S.box((x1 - x0 + 0.10, y1 - y0 + 0.10, 0.09), (0.5 * (x0 + x1), 0, Z0), base)
        # centre block (taller) + two wings
        cx0, cx1, cy = -0.60, x1, 0.42
        S.box((cx1 - cx0, 2 * cy, 1.02), (0.5 * (cx0 + cx1), 0, Z0 + 0.09), stone)
        T.box((cx1 - cx0 + 0.07, 2 * cy + 0.07, 0.06), (0.5 * (cx0 + cx1), 0, Z0 + 1.07), stone_d)
        T.box((cx1 - cx0 + 0.07, 2 * cy + 0.07, 0.05), (0.5 * (cx0 + cx1), 0, Z0 + 1.13), stone)   # parapet base
        for sy in (-1, 1):
            wx0, wx1 = -0.62, 0.28
            wy0, wy1 = (cy, y1) if sy > 0 else (y0, -cy)
            S.box((wx1 - wx0, wy1 - wy0, 0.70), (0.5 * (wx0 + wx1), 0.5 * (wy0 + wy1), Z0 + 0.09), stone)
            T.box((wx1 - wx0 + 0.06, wy1 - wy0 + 0.06, 0.05), (0.5 * (wx0 + wx1), 0.5 * (wy0 + wy1), Z0 + 0.79), stone_d)
            tri_prism(wx1 - wx0 + 0.08, wy1 - wy0 + 0.08, 0.30, (0.5 * (wx0 + wx1), 0.5 * (wy0 + wy1), Z0 + 0.84), roof,
                      bev=0.01)
        # temple front on the centre block
        tx = cx1 + 0.40
        S.box((tx - cx1 + 0.06, 0.96, 0.09), (0.5 * (cx1 + tx), 0, Z0), base)
        ylist = [-0.36, -0.12, 0.12, 0.36]
        column_row(S, "+X", tx - 0.07, ylist, Z0 + 0.09, 0.92, 0.054, stone)
        S.box((tx - cx1 + 0.04, 1.04, 0.11), (0.5 * (cx1 + tx), 0, Z0 + 1.01), stone_d)
        tri_prism(tx - cx1 + 0.10, 1.10, 0.28, (0.5 * (cx1 + tx), 0, Z0 + 1.12), roof, bev=0.01)
        tri_prism(0.03, 0.96, 0.22, (tx + 0.045, 0, Z0 + 1.135), stone)
        steps_x(S, tx - 0.02, 0, 0.84, 4, 0.0225, 0.07, Z0, M("#e6d6b2", 0.85))
        # drum + dome
        dz = Z0 + 1.18
        S.cyl(0.40, 0.06, (-0.15, 0, dz), stone_d, seg=20)
        S.cyl(0.34, 0.30, (-0.15, 0, dz + 0.06), stone, seg=20)
        for k in range(10):
            a = 2 * math.pi * k / 10
            S.cyl(0.022, 0.30, (-0.15 + math.cos(a) * 0.345, math.sin(a) * 0.345, dz + 0.06), stone_d, seg=6)
        S.cyl(0.37, 0.04, (-0.15, 0, dz + 0.36), stone_d, seg=20)
        # windows on the drum (front/right quarter)
        door_z = Z0 + 0.09
        plate(T, "+X", cx1, 0, door_z, 0.34, 0.60, 0.02, trim)
        T.cyl(0.17, 0.02, (cx1, 0, door_z + 0.60), trim, seg=14, axis="x")
        plate(S, "+X", cx1, 0, door_z, 0.28, 0.56, 0.03, door)
        S.cyl(0.14, 0.03, (cx1, 0, door_z + 0.56), door, seg=14, axis="x")
        plate(T, "+X", cx1, 0, door_z, 0.012, 0.72, 0.04, trim)
        for sy in (-1, 1):
            W.one("+X", 0.28, sy * 0.62, Z0 + 0.22, 0.15, 0.30, arch=True)
        # centre block windows
        for x in (-0.45, -0.15, 0.15):
            W.one("+Y", cy, x, Z0 + 0.32, 0.16, 0.50, arch=True)
        for x in (-0.45, -0.20, 0.05):
            W.one("+Y", y1, x, Z0 + 0.22, 0.14, 0.30, arch=True)
        S.flush(); T.flush(); W.done()
        # dome
        dome = RS.sphere(0.36, (-0.15, 0, dz + 0.40), M(L_ROOF, 0.45, spec=0.6), sub=3, scale=(1, 1, 0.95))
        smooth(dome)
        lant = Batch("lantern")
        lant.cyl(0.075, 0.13, (-0.15, 0, dz + 0.72), M(L_STONE, 0.7), seg=10)
        lant.cyl(0.095, 0.03, (-0.15, 0, dz + 0.85), M(GOLD, 0.3, 0.7), seg=10)
        lant.cyl(0.075, 0.03, (-0.15, 0, dz + 0.70), M(GOLD, 0.3, 0.7), seg=10)
        lant.flush()
        RS.cone(0.06, 0.16, (-0.15, 0, dz + 0.88), M(L_ROOF, 0.45), seg=10)
        RS.sphere(0.03, (-0.15, 0, dz + 1.06), M(GOLD, 0.3, 0.8), sub=1)
        _lib_book_emblem(tx + 0.07, Z0 + 1.255, 0, 1.0)
        pole_flag(tx + 0.24, 0.92, Z0, 1.25, "#d9402f", facing=-1)
        pole_flag(tx + 0.24, -0.92, Z0, 1.25, "#2f6fd0")
        for yy in (-0.62, 0.62):
            RS.bush((tx + 0.18, yy, Z0), 0.12, flowers="#ff7aa8", seed=4)
        lamp_post(tx + 0.26, 0.72)
        lamp_post(tx + 0.26, -0.72)
        book_pile(tx + 0.22, 0.45, Z0, 4, 7, 1.2)
        RS.tuft(-0.66, 0.86)
        RS.tuft(-0.66, -0.86)


# ==========================================================================
# BANK  (grey / white neoclassical, gold sign, vault door, flag)
# ==========================================================================
B_WALL = "#d6dce6"
B_WHITE = "#f9f9f5"
B_BASE = "#7d8ba2"
B_ROOF = "#3f9f8e"
B_DARK = "#4d586b"


def vault_door(b, face, wall, lat, zc, r=0.2):
    """Round steel vault door with bolts, wheel and handle, standing on a wall."""
    steel, dark, brass = M("#c4ccd6", 0.3, 0.8), M(B_DARK, 0.5, 0.5), M(GOLD, 0.3, 0.8)
    plate(b, face, wall, lat, zc - r * 1.3, r * 2.6, r * 2.6, 0.02, dark)
    disc_on(b, face, wall, lat, zc, r * 1.12, 0.045, M("#8d97a6", 0.4, 0.7), seg=24)
    disc_on(b, face, wall, lat, zc, r * 0.98, 0.06, steel, seg=24)
    disc_on(b, face, wall, lat, zc, r * 0.60, 0.075, M("#aab4c0", 0.35, 0.8), seg=20)
    for k in range(10):
        a = 2 * math.pi * k / 10
        u, v = math.cos(a) * r * 0.82, math.sin(a) * r * 0.82
        if face == "+X":
            b.cyl(0.018, 0.075, (wall, lat + u, zc + v), brass, seg=6, axis="x")
        else:
            b.cyl(0.018, 0.075, (lat + u, wall, zc + v), brass, seg=6, axis="y")
    for ang in (0, 60, 120):       # wheel spokes
        if face == "+X":
            b.box((0.03, r * 1.15, 0.026), (wall + 0.105, lat, zc), brass, center=True, rot=(ang, 0, 0))
        else:
            b.box((r * 1.15, 0.03, 0.026), (lat, wall + 0.105, zc), brass, center=True, rot=(0, ang, 0))
    disc_on(b, face, wall + 0.075, lat, zc, r * 0.14, 0.05, brass, seg=10)


def barred_window(W, S, face, wall, lat, z, w, h, bars=3):
    W.one(face, wall, lat, z, w, h, cross=False)
    dark = M(B_DARK, 0.5, 0.4)
    for k in range(bars):
        c = lat + (k - (bars - 1) / 2) * w / bars * 0.9
        plate(S, face, wall, c, z, 0.014, h, 0.045, dark)


def coin_stack(x, y, z, n=5, r=0.05):
    b = Batch("coins")
    g = M(GOLD, 0.25, 0.8)
    for i in range(n):
        b.cyl(r, 0.026, (x, y, z + i * 0.03), g, seg=14)
    b.cyl(r * 0.8, 0.02, (x + 0.09, y + 0.05, z), g, seg=12)
    b.flush()


def atm_kiosk(x, y, z=Z0, rot_z=0.0):
    g = RS.group("atm", pos=(x, y, z), rot=(0, 0, rot_z))
    b = Batch("atm", parent=g, bev=0.008)
    b.box((0.16, 0.22, 0.30), (0, 0, 0), M("#5a6b85", 0.4, 0.3))
    b.box((0.17, 0.23, 0.04), (0, 0, 0.30), M(GOLD, 0.3, 0.7))
    b.box((0.012, 0.15, 0.10), (0.085, 0, 0.17), M("#9ff0c8", 0.2, emit=1.2))
    b.box((0.03, 0.15, 0.03), (0.095, 0, 0.12), M("#cfd5dc", 0.4, 0.5))
    b.flush()
    return g


def _bank_door(S, G, x, w, h, z, white, dark, gold):
    plate(S, "+X", x, 0, z, w + 0.08, h + 0.04, 0.02, white)
    plate(S, "+X", x, 0, z, w, h, 0.03, dark)
    plate(G, "+X", x, 0, z, 0.014, h, 0.05, gold)
    G.cyl(0.02, 0.05, (x, -0.045, z + h * 0.62), gold, seg=6, axis="x")
    G.cyl(0.02, 0.05, (x, 0.045, z + h * 0.62), gold, seg=6, axis="x")


def _bank(form):
    wall, white, base = M(B_WALL, 0.8), M(B_WHITE, 0.7), M(B_BASE, 0.85)
    roof = M(B_ROOF, 0.6, spec=0.5)
    gold = M(GOLD, 0.25, 0.8, spec=0.7)
    dark = M(B_DARK, 0.5, 0.4)
    S = Batch("bank_stone", bev=0.012)
    T = Batch("bank_trim", bev=0.008)
    G = Batch("bank_gold", bev=0.006)
    D = Batch("bank_deck")
    cornice = M("#e4e8ee", 0.7)
    W = Wins(glass="#8fd3f5", frame=B_WHITE, sill="#b9c3d1", name="bank")
    step_m = M("#c9d0da", 0.85)

    if form == 1:
        x0, x1, hw = -0.66, 0.22, 0.64
        xc = 0.5 * (x0 + x1)
        S.box((x1 - x0 + 0.10, 2 * hw + 0.10, 0.08), (xc, 0, Z0), base)
        S.box((x1 - x0, 2 * hw, 0.82), (xc, 0, Z0 + 0.08), wall)
        S.box((x1 - x0 + 0.01, 2 * hw + 0.01, 0.06), (xc, 0, Z0 + 0.08), white)           # plinth course
        T.box((x1 - x0 + 0.12, 2 * hw + 0.12, 0.07), (xc, 0, Z0 + 0.90), cornice)         # cornice
        G.box((x1 - x0 + 0.04, 2 * hw + 0.04, 0.025), (xc, 0, Z0 + 0.865), gold)
        roof_deck(T, D, xc, 0, x1 - x0 + 0.04, 2 * hw + 0.04, Z0 + 0.97, 0.07, 0.05, wall, roof)
        px = x1 + 0.30
        S.box((px - x1 + 0.04, 1.14, 0.08), (0.5 * (x1 + px), 0, Z0), base)
        column_row(S, "+X", px - 0.07, [-0.45, -0.15, 0.15, 0.45], Z0 + 0.08, 0.62, 0.044, white)
        T.box((px - x1 + 0.03, 1.22, 0.06), (0.5 * (x1 + px), 0, Z0 + 0.70), white)       # architrave
        G.box((0.02, 1.02, 0.12), (px + 0.01, 0, Z0 + 0.75), gold)                        # gold frieze
        T.box((px - x1 + 0.08, 1.28, 0.04), (0.5 * (x1 + px), 0, Z0 + 0.86), white)       # porch cornice
        steps_x(S, px - 0.02, 0, 0.98, 3, 0.027, 0.08, Z0, step_m)
        _bank_door(S, G, x1, 0.26, 0.50, Z0 + 0.08, white, dark, gold)
        for yy in (-0.50, 0.50):
            barred_window(W, S, "+X", x1, yy, Z0 + 0.28, 0.12, 0.30)
        vault_door(G, "+Y", hw, -0.20, Z0 + 0.46, 0.20)
        barred_window(W, S, "+Y", hw, 0.10, Z0 + 0.30, 0.12, 0.30)
        barred_window(W, S, "+Y", hw, -0.54, Z0 + 0.30, 0.12, 0.30)
        S.flush(); T.flush(); G.flush(); D.flush(); W.done()
        coin_sign(None, (px + 0.025, 0.0, Z0 + 0.81), 0.085)
        pole_flag(px + 0.16, 0.74, Z0, 1.2, "#d9402f", w=0.30, ht=0.18, facing=-1)
        atm_kiosk(px + 0.12, -0.74, Z0)
        coin_stack(px + 0.22, 0.46, Z0, 5)
        for yy in (-0.58, 0.60):
            RS.bush((px + 0.10, yy, Z0), 0.10, flowers="#ffd34a")
        lamp_post(px + 0.22, -0.40, h=0.45)

    elif form == 2:
        x0, x1, hw = -0.72, 0.18, 0.76
        xc = 0.5 * (x0 + x1)
        S.box((x1 - x0 + 0.10, 2 * hw + 0.10, 0.08), (xc, 0, Z0), base)
        S.box((x1 - x0, 2 * hw, 1.22), (xc, 0, Z0 + 0.08), wall)
        S.box((x1 - x0 + 0.01, 2 * hw + 0.01, 0.07), (xc, 0, Z0 + 0.08), white)
        T.box((x1 - x0 + 0.03, 2 * hw + 0.03, 0.045), (xc, 0, Z0 + 0.66), white)           # floor band
        T.box((x1 - x0 + 0.12, 2 * hw + 0.12, 0.08), (xc, 0, Z0 + 1.30), cornice)
        G.box((x1 - x0 + 0.04, 2 * hw + 0.04, 0.025), (xc, 0, Z0 + 1.265), gold)
        roof_deck(T, D, xc, 0, x1 - x0 + 0.04, 2 * hw + 0.04, Z0 + 1.38, 0.09, 0.05, wall, roof)
        hvac(D, -0.45, -0.3, Z0 + 1.40, 0.2, 0.14, 0.09, M("#aab4c2", 0.5, 0.3), M("#4d586b"))
        hvac(D, -0.45, 0.3, Z0 + 1.40, 0.2, 0.14, 0.09, M("#aab4c2", 0.5, 0.3), M("#4d586b"))
        px = x1 + 0.34
        S.box((px - x1 + 0.04, 1.26, 0.08), (0.5 * (x1 + px), 0, Z0), base)
        column_row(S, "+X", px - 0.075, [-0.50, -0.17, 0.17, 0.50], Z0 + 0.08, 1.04, 0.052, white)
        T.box((px - x1 + 0.03, 1.34, 0.07), (0.5 * (x1 + px), 0, Z0 + 1.12), white)
        G.box((0.02, 1.14, 0.12), (px + 0.01, 0, Z0 + 1.19), gold)
        T.box((px - x1 + 0.09, 1.42, 0.05), (0.5 * (x1 + px), 0, Z0 + 1.31), white)
        steps_x(S, px - 0.02, 0, 1.1, 4, 0.02, 0.07, Z0, step_m)
        _bank_door(S, G, x1, 0.30, 0.58, Z0 + 0.08, white, dark, gold)
        for yy in (-0.62, 0.62):
            barred_window(W, S, "+X", x1, yy, Z0 + 0.28, 0.13, 0.32)
            W.one("+X", x1, yy, Z0 + 0.82, 0.13, 0.30)
        for xx in (-0.60, -0.30, 0.0):
            W.one("+Y", hw, xx, Z0 + 0.82, 0.13, 0.30)
        vault_door(G, "+Y", hw, -0.42, Z0 + 0.46, 0.22)
        barred_window(W, S, "+Y", hw, 0.04, Z0 + 0.28, 0.13, 0.32)
        S.flush(); T.flush(); G.flush(); D.flush(); W.done()
        coin_sign(None, (px + 0.025, 0.0, Z0 + 1.25), 0.085)
        pole_flag(px + 0.16, 0.80, Z0, 1.5, "#d9402f", w=0.34, ht=0.2, facing=-1)
        pole_flag(px + 0.16, -0.80, Z0, 1.5, "#2f6fd0", w=0.34, ht=0.2)
        atm_kiosk(px + 0.14, 0.60, Z0)
        coin_stack(px + 0.20, -0.62, Z0, 6)
        for yy in (-0.28, 0.28):
            RS.bush((px + 0.12, yy, Z0), 0.10, flowers="#ffd34a")
        lamp_post(px + 0.24, 0.40, h=0.45)

    else:
        # grand: wide base, tall centre block + 2 wings, 6 columns, big pediment, guard booth
        x0, x1, hw, cy = -0.76, 0.14, 0.84, 0.50
        xc = 0.5 * (x0 + x1)
        S.box((x1 - x0 + 0.10, 2 * hw + 0.10, 0.09), (xc, 0, Z0), base)
        S.box((x1 - x0, 2 * cy, 1.30), (xc, 0, Z0 + 0.09), wall)
        T.box((x1 - x0 + 0.10, 2 * cy + 0.10, 0.07), (xc, 0, Z0 + 1.39), cornice)
        G.box((x1 - x0 + 0.04, 2 * cy + 0.04, 0.025), (xc, 0, Z0 + 1.355), gold)
        T.box((x1 - x0 - 0.10, 2 * cy - 0.10, 0.18), (xc - 0.05, 0, Z0 + 1.46), wall)      # attic
        roof_deck(T, D, xc - 0.05, 0, x1 - x0 - 0.06, 2 * cy - 0.06, Z0 + 1.64, 0.06, 0.04, wall, roof)
        wxc = 0.5 * (x0 + x1 - 0.10)
        for sy in (-1, 1):
            wy0, wy1 = (cy, hw) if sy > 0 else (-hw, -cy)
            wyc = 0.5 * (wy0 + wy1)
            S.box((x1 - x0 - 0.10, wy1 - wy0, 0.84), (wxc, wyc, Z0 + 0.09), wall)
            T.box((x1 - x0 - 0.04, wy1 - wy0 + 0.06, 0.07), (wxc, wyc, Z0 + 0.93), cornice)
            roof_deck(T, D, wxc, wyc, x1 - x0 - 0.08, wy1 - wy0 + 0.02, Z0 + 1.0, 0.07, 0.045, wall, roof)
        px = x1 + 0.40
        S.box((px - x1 + 0.04, 1.14, 0.09), (0.5 * (x1 + px), 0, Z0), base)
        column_row(S, "+X", px - 0.08, [-0.45, -0.27, -0.09, 0.09, 0.27, 0.45], Z0 + 0.09, 1.18, 0.052, white)
        T.box((px - x1 + 0.03, 1.22, 0.08), (0.5 * (x1 + px), 0, Z0 + 1.27), white)
        G.box((0.02, 1.0, 0.13), (px + 0.01, 0, Z0 + 1.35), gold)
        T.box((px - x1 + 0.09, 1.30, 0.045), (0.5 * (x1 + px), 0, Z0 + 1.48), white)
        tri_prism(px - x1 + 0.09, 1.30, 0.30, (0.5 * (x1 + px), 0, Z0 + 1.525), roof, bev=0.01)
        tri_prism(0.03, 1.12, 0.24, (px + 0.045, 0, Z0 + 1.54), white)
        steps_x(S, px - 0.02, 0, 1.02, 5, 0.018, 0.06, Z0, step_m)
        _bank_door(S, G, x1, 0.34, 0.66, Z0 + 0.09, white, dark, gold)
        for yy in (-0.74, 0.74):
            barred_window(W, S, "+X", x1 - 0.10, yy, Z0 + 0.30, 0.15, 0.38)
        for xx in (-0.60, -0.38, -0.16):
            W.one("+Y", cy, xx, Z0 + 0.62, 0.12, 0.36)
            W.one("+Y", cy, xx, Z0 + 1.08, 0.12, 0.26)
        for xx in (-0.58, -0.30):
            barred_window(W, S, "+Y", hw, xx, Z0 + 0.30, 0.13, 0.38)
        vault_door(G, "+Y", hw, 0.12, Z0 + 0.50, 0.24)
        S.flush(); T.flush(); G.flush(); D.flush(); W.done()
        coin_sign(None, (px + 0.055, 0.0, Z0 + 1.66), 0.10)
        pole_flag(px + 0.18, 0.84, Z0, 1.6, "#d9402f", w=0.36, ht=0.22, facing=-1)
        pole_flag(px + 0.18, -0.84, Z0, 1.6, "#2f6fd0", w=0.36, ht=0.22)
        gb = Batch("booth", bev=0.008)
        bxp, byp = px + 0.14, 0.62
        gb.box((0.24, 0.24, 0.06), (bxp, byp, Z0), M(B_BASE, 0.85))
        gb.box((0.22, 0.22, 0.30), (bxp, byp, Z0 + 0.06), M("#e8edf4", 0.6))
        gb.box((0.225, 0.14, 0.16), (bxp + 0.002, byp, Z0 + 0.14), M("#8fd3f5", 0.1, emit=0.3))
        gb.box((0.30, 0.30, 0.03), (bxp, byp, Z0 + 0.36), M("#d9402f", 0.5))
        for k in range(6):                 # striped barrier arm
            gb.box((0.05, 0.06, 0.03), (bxp, byp - 0.2 - k * 0.05, Z0 + 0.14), M("#d9402f" if k % 2 == 0 else "#fbfbf4", 0.5))
        gb.flush()
        atm_kiosk(px + 0.16, -0.62, Z0)
        coin_stack(px + 0.24, -0.38, Z0, 7)
        for yy in (-0.30, 0.30):
            RS.bush((px + 0.12, yy, Z0), 0.10, flowers="#ffd34a")
        lamp_post(px + 0.26, 0.20, h=0.5)
        lamp_post(px + 0.26, -0.20, h=0.5)


def b_bank(form=1, pad=True):
    if pad:
        RS.build_pad()
    with shifted(*{1: (-0.10, 0), 2: (-0.12, 0), 3: (-0.14, 0)}[form]):
        _bank(form)


# ==========================================================================
# HOTEL  (coral / cream, striped awning, balconies, rooftop star sign; f3 skyscraper with crown light)
# ==========================================================================
H_BODY = "#f2694d"
H_CREAM = "#fff1d6"
H_DEEP = "#cc4630"
H_SAND = "#ffdca0"
H_NAVY = "#1f3f8f"


def balcony(b, face, wall, lat, width, z, depth, slab, rail):
    """Balcony slab + low solid railing on the outer edge and both ends."""
    plate(b, face, wall, lat, z, width, 0.025, depth, slab)
    if face == "+X":
        b.box((0.012, width, 0.085), (wall + depth - 0.006, lat, z + 0.025), rail)
        for sy in (-1, 1):
            b.box((depth, 0.012, 0.085), (wall + depth / 2, lat + sy * (width / 2 - 0.006), z + 0.025), rail)
    else:
        b.box((width, 0.012, 0.085), (lat, wall + depth - 0.006, z + 0.025), rail)
        for sx in (-1, 1):
            b.box((0.012, depth, 0.085), (lat + sx * (width / 2 - 0.006), wall + depth / 2, z + 0.025), rail)


def hotel_tower(S, T, W, x0, x1, hw, zb, n, fh, body, cream, balc=True, side_balc=(1,), win_w=0.16):
    """Slender storeys on [x0,x1] x [-hw,hw] starting at z=zb; returns the top z."""
    xc = 0.5 * (x0 + x1)
    S.box((x1 - x0, 2 * hw, n * fh), (xc, 0, zb), body)
    for k in range(n):
        z = zb + k * fh
        T.box((x1 - x0 + 0.03, 2 * hw + 0.03, 0.03), (xc, 0, z), cream)                  # floor band
        zw = z + fh * 0.30
        wh = fh * 0.50
        nf = max(2, int(round((2 * hw - 0.1) / 0.27)))
        ns = max(2, int(round((x1 - x0 - 0.1) / 0.27)))
        for i in range(nf):
            W.one("+X", x1, (i - (nf - 1) / 2) * (2 * hw - 0.2) / max(nf - 1, 1), zw, win_w, wh, sill=False, cross=True)
        for i in range(ns):
            W.one("+Y", hw, xc + (i - (ns - 1) / 2) * (x1 - x0 - 0.2) / max(ns - 1, 1), zw, win_w, wh, sill=False, cross=True)
        if balc and k >= 1:
            balcony(T, "+X", x1, 0, 2 * hw - 0.14, z - 0.005, 0.10, cream, M("#ffffff", 0.6))
            if k in side_balc or (k % 2 == 1 and len(side_balc) > 1):
                balcony(T, "+Y", hw, xc, x1 - x0 - 0.14, z - 0.005, 0.09, cream, M("#ffffff", 0.6))
    # corner pilasters
    for (cx, cy) in ((x1, -hw), (x1, hw), (x0, hw)):
        T.box((0.06, 0.06, n * fh + 0.03), (cx - (0.01 if cx == x1 else -0.01), cy + (0.01 if cy < 0 else -0.01), zb), cream)
    return zb + n * fh


def star_row(x, y0, z, n, r=0.06, gap=0.17, emit=1.6):
    m = M("#ffd23a", 0.3, emit=emit)
    for i in range(n):
        star_shape((x, y0 + (i - (n - 1) / 2) * gap, z), r, 0.015, m)


def rooftop_sign(x, zroof, hw, navy, n_stars=3, width=0.72, h=0.28, lift=0.16):
    b = Batch("sign_frame", bev=0.006)
    for sy in (-1, 1):
        b.box((0.04, 0.04, lift), (x, sy * (width / 2 - 0.05), zroof), M("#5b4b44", 0.6))
    b.box((0.05, width + 0.06, h + 0.06), (x, 0, zroof + lift - 0.03), M(GOLD, 0.3, 0.7))
    b.box((0.055, width, h), (x, 0, zroof + lift), navy)
    b.flush()
    star_row(x + 0.03, 0, zroof + lift + h / 2, n_stars, r=min(0.075, h * 0.3), gap=min(0.2, width / (n_stars + 0.2)))


def _hotel(form):
    body, cream = M(H_BODY, 0.7), M(H_CREAM, 0.7)
    sand, navy = M(H_SAND, 0.75), M(H_NAVY, 0.5, spec=0.5)
    S = Batch("hotel_walls", bev=0.01)
    T = Batch("hotel_trim", bev=0.008)
    G = Batch("hotel_gold", bev=0.006)
    D = Batch("hotel_deck")
    W = Wins(glass="#7fd0f6", frame=H_CREAM, sill=H_CREAM, emit=0.28, name="hotel")
    Wl = Wins(glass="#9fe0ff", frame="#7a4b2a", sill=H_CREAM, emit=0.35, name="lobby")
    deck = M("#6b7690", 0.8)
    step_m = M("#f4e4c4", 0.85)
    carpet = M("#d4202c", 0.9)

    cfg = {1: dict(lob=(-0.60, 0.46, 0.62, 0.34), tw=(-0.52, 0.28, 0.44, 3, 0.23), sign=(3, 0.72)),
           2: dict(lob=(-0.64, 0.48, 0.70, 0.40), tw=(-0.56, 0.30, 0.50, 5, 0.23), sign=(4, 0.86)),
           3: dict(lob=(-0.70, 0.46, 0.80, 0.40), tw=(-0.58, 0.34, 0.54, 5, 0.19), sign=(5, 0.68))}[form]
    lx0, lx1, lhw, lh = cfg["lob"]
    tx0, tx1, thw, tn, tfh = cfg["tw"]
    lc = 0.5 * (lx0 + lx1)
    # ---- podium / lobby
    S.box((lx1 - lx0 + 0.08, 2 * lhw + 0.08, 0.04), (lc, 0, Z0), M("#c9a77a", 0.8))
    S.box((lx1 - lx0, 2 * lhw, lh), (lc, 0, Z0 + 0.04), sand)
    zl = Z0 + 0.04 + lh
    T.box((lx1 - lx0 + 0.07, 2 * lhw + 0.07, 0.04), (lc, 0, zl - 0.04), body)                 # coral cornice
    roof_deck(T, D, lc, 0, lx1 - lx0 + 0.05, 2 * lhw + 0.05, zl, 0.07, 0.04, cream, deck)
    # glass front
    gw = 0.24 if form == 1 else 0.28
    for yy in ((-0.44, 0.44) if form == 1 else (-0.5, -0.24, 0.24, 0.5) if form == 2 else (-0.58, -0.32, 0.32, 0.58)):
        Wl.one("+X", lx1, yy, Z0 + 0.09, gw * 0.85 if form > 1 else gw, lh - 0.17, sill=False, cross=True)
    Wl.one("+X", lx1, 0, Z0 + 0.06, 0.24, lh - 0.13, sill=False, cross=True)                   # door
    for xx in (-0.30, 0.0, 0.26) if form == 1 else (-0.40, -0.12, 0.16, 0.40):
        Wl.one("+Y", lhw, xx, Z0 + 0.09, 0.20, lh - 0.17, sill=False, cross=True)
    # ---- tower
    tcx = 0.5 * (tx0 + tx1)
    ztop = hotel_tower(S, T, W, tx0, tx1, thw, zl, tn, tfh, body, cream)
    T.box((tx1 - tx0 + 0.07, 2 * thw + 0.07, 0.04), (tcx, 0, ztop - 0.01), cream)
    roof_deck(T, D, tcx, 0, tx1 - tx0 + 0.05, 2 * thw + 0.05, ztop + 0.03, 0.06, 0.04, body, deck)
    zr = ztop + 0.03
    # entrance: striped awning (f1, f2) / grand canopy (f3), steps, red carpet
    if form < 3:
        RS.awning(None, lx1, 0.0, Z0 + lh - 0.02, 0.62 if form == 1 else 0.82, depth=0.30, drop=0.13,
                  stripes=8 if form == 1 else 10, cols=("#e63a30", "#fff4e0"))
        steps_x(S, lx1, 0, 0.60, 2, 0.02, 0.06, Z0, step_m)
        G.box((0.34, 0.20, 0.006), (lx1 + 0.12, 0, Z0 + 0.04), carpet)
    else:
        cd, cw, cz = 0.36, 0.92, Z0 + 0.04 + 0.30
        T.box((cd, cw, 0.045), (lx1 + cd / 2, 0, cz), cream)
        gold = M(GOLD, 0.3, 0.7)
        G.box((cd + 0.02, cw + 0.02, 0.02), (lx1 + cd / 2, 0, cz - 0.015), gold)
        G.box((0.02, cw + 0.02, 0.07), (lx1 + cd + 0.005, 0, cz + 0.02), gold)
        column_row(T, "+X", lx1 + cd - 0.05, [-0.38, 0.38], Z0 + 0.04, 0.30, 0.035, cream)
        S.box((cd + 0.06, 0.8, 0.02), (lx1 + cd / 2 + 0.02, 0, Z0 + 0.04), step_m)
        G.box((cd + 0.04, 0.22, 0.006), (lx1 + cd / 2 + 0.03, 0, Z0 + 0.06), carpet)
        for yy in (-0.58, 0.58):
            RS.awning(None, lx1, yy, Z0 + lh - 0.04, 0.26, depth=0.18, drop=0.08, stripes=4, cols=("#1f6fd0", "#fff4e0"))
        # upper tier + crown
        ux0, ux1, uhw, un, ufh = -0.46, 0.02, 0.38, 3, 0.165
        ucx = 0.5 * (ux0 + ux1)
        zu = hotel_tower(S, T, W, ux0, ux1, uhw, zr, un, ufh, body, cream, balc=False)
        T.box((ux1 - ux0 + 0.08, 2 * uhw + 0.08, 0.05), (ucx, 0, zu - 0.01), cream)
        gold = M(GOLD, 0.3, 0.8)
        roof_deck(G, D, ucx, 0, ux1 - ux0 + 0.07, 2 * uhw + 0.07, zu + 0.04, 0.05, 0.035, gold, deck)
        zr = zu + 0.065
        glow = M("#ffe27a", 0.3, emit=3.0)
        for k in range(8):
            a = 2 * math.pi * k / 8
            RS.cone(0.03, 0.09, (ucx + math.cos(a) * 0.14, math.sin(a) * 0.14, zr), gold, seg=5)
            RS.sphere(0.02, (ucx + math.cos(a) * 0.14, math.sin(a) * 0.14, zr + 0.10), glow, sub=1)
        T.cyl(0.16, 0.025, (ucx, 0, zr), gold, seg=16)
        T.cyl(0.02, 0.13, (ucx, 0, zr), M("#cfd3d8", 0.4, 0.6), seg=6)
        RS.sphere(0.06, (ucx, 0, zr + 0.17), glow, sub=2)
        zr = ztop + 0.03
    S.flush(); T.flush(); G.flush(); D.flush(); W.done(); Wl.done()
    # rooftop sign (+ water tank + hvac) on the main roof
    sx = tcx + 0.02 if form < 3 else 0.17
    rooftop_sign(sx, zr, thw, navy, cfg["sign"][0], cfg["sign"][1], h=0.28 if form < 3 else 0.24)
    if form < 3:
        tank = Batch("tank")
        tank.cyl(0.07, 0.12, (tx0 + 0.16, -0.18, zr), M("#8a6a55", 0.8), seg=10)
        tank.cyl(0.075, 0.012, (tx0 + 0.16, -0.18, zr + 0.12), M("#5b4b44", 0.6), seg=10, r2=0.0)
        hvac(tank, tx0 + 0.18, 0.2, zr, 0.16, 0.12, 0.07, M("#c8d0da", 0.5, 0.3), M("#4d586b"))
        tank.flush()
    # entrance dressing
    if form == 1:
        for yy in (-0.62, 0.55):
            potted_tree(lx1 + 0.12, yy, Z0, 0.40, 0.13)
        lamp_post(lx1 + 0.28, -0.74, h=0.42)
        car(lx1 + 0.30, 0.56, Z0, "#ffd02a")
    elif form == 2:
        for yy in (-0.62, 0.62):
            potted_tree(lx1 + 0.12, yy, Z0, 0.40, 0.13)
        lamp_post(lx1 + 0.28, -0.80, h=0.42)
        car(lx1 + 0.30, 0.74, Z0, "#ffd02a")
        RS.awning(None, tx1, 0.0, zl + tfh * 0.88, 0.5, depth=0.2, drop=0.08, stripes=6, cols=("#1f6fd0", "#fff4e0"))
        pole_flag(lx1 + 0.18, -0.86, Z0, 0.9, "#1f6fd0")
    else:
        for yy in (-0.74, 0.74):
            potted_tree(lx1 + 0.12, yy, Z0, 0.42, 0.13)
        lamp_post(lx1 + 0.20, -0.52, h=0.42)
        lamp_post(lx1 + 0.20, 0.52, h=0.42)
        car(lx1 + 0.42, 0.78 - 0.0, Z0 + 0.0, "#ffd02a", 90)
        pole_flag(lx1 + 0.12, -0.90, Z0, 1.0, "#1f6fd0")


def b_hotel(form=1, pad=True):
    if pad:
        RS.build_pad()
    with shifted(*{1: (-0.10, 0), 2: (-0.12, 0), 3: (-0.14, 0)}[form]):
        _hotel(form)



# ==========================================================================
# MALL  (wide low shopping centre: glass front, colourful canopies, big bag sign, parking)
# ==========================================================================
ML_WALL = "#fff4e2"
ML_PURPLE = "#9a4fd6"
ML_PURPLE_D = "#7336ab"
ML_CANOPY = [("#e63a30", "#fff4e0"), ("#f5b81c", "#fff4e0"), ("#2fae4e", "#fff4e0"), ("#2f7fd0", "#fff4e0"),
             ("#ff7aa8", "#fff4e0"), ("#ff8a2a", "#fff4e0")]


def bag_icon(pos, s=1.0, col="#e63a30", handle="#ffd23a"):
    """Shopping bag facing +X, centred at pos."""
    x, y, z = pos
    b = Batch("bag", bev=0.004)
    b.box((0.035 * s, 0.17 * s, 0.17 * s), (x, y, z - 0.085 * s), M(col, 0.45, spec=0.6))
    b.box((0.04 * s, 0.17 * s, 0.035 * s), (x + 0.002 * s, y, z + 0.05 * s), M("#b82a22", 0.5))
    b.flush()
    RS.torus(0.05 * s, 0.011 * s, (x + 0.006 * s, y, z + 0.085 * s), M(handle, 0.35, 0.5), rot=(0, 90, 0), major=14, minor=5,
             name="handle")


def asphalt_lot(b, x0, x1, y0, y1, z, bays_y, bay_len, mat_a, mat_l, rows_x):
    b.box((x1 - x0, y1 - y0, 0.01), (0.5 * (x0 + x1), 0.5 * (y0 + y1), z), mat_a)
    for rx in rows_x:
        for yy in bays_y:
            b.box((bay_len, 0.012, 0.004), (rx, yy, z + 0.01), mat_l)


def _mall(form):
    wall, purple, purple_d = M(ML_WALL, 0.75), M(ML_PURPLE, 0.55, spec=0.5), M(ML_PURPLE_D, 0.6)
    S = Batch("mall_walls", bev=0.01)
    T = Batch("mall_trim", bev=0.008)
    P = Batch("mall_purple", bev=0.008)
    D = Batch("mall_deck")
    L = Batch("mall_lot")
    Wd = Wins(glass="#8fdcff", frame=ML_PURPLE_D, sill=ML_PURPLE_D, emit=0.4, name="shop")
    W2 = Wins(glass="#8fdcff", frame="#ffffff", sill="#e8dcc8", emit=0.3, name="up")
    deck = M("#8791a3", 0.8)
    glass = M("#9fe3ff", 0.1, emit=0.45, spec=0.8)
    white = M("#ffffff", 0.6)
    gold = M(GOLD, 0.3, 0.7)

    cfg = {1: dict(hw=0.80, nf=1, fh=0.52), 2: dict(hw=0.84, nf=2, fh=0.46), 3: dict(hw=0.88, nf=2, fh=0.50)}[form]
    x0, x1 = -0.80, 0.0
    hw, nf, fh = cfg["hw"], cfg["nf"], cfg["fh"]
    xc = 0.5 * (x0 + x1)
    zb = Z0 + 0.05
    H = nf * fh
    # ---- plaza + parking lot in front
    L.box((0.34, 2 * hw + 0.10, 0.02), (x1 + 0.15, 0, Z0), M("#e9dcc2", 0.9))
    asphalt_lot(L, x1 + 0.34, 0.92, -hw - 0.04, hw + 0.04, Z0, [-0.72 + 0.2 * i for i in range(8)], 0.24, M("#575c68", 0.95),
                M("#fbfbf4", 0.8), [0.60])
    # ---- body
    S.box((x1 - x0 + 0.08, 2 * hw + 0.08, 0.05), (xc, 0, Z0), M("#c7b8cf", 0.8))
    S.box((x1 - x0, 2 * hw, H), (xc, 0, zb), wall)
    zt = zb + H
    P.box((x1 - x0 + 0.06, 2 * hw + 0.06, 0.09), (xc, 0, zt - 0.075), purple)                       # purple fascia
    roof_deck(T, D, xc, 0, x1 - x0 + 0.04, 2 * hw + 0.04, zt + 0.015, 0.06, 0.04, white, deck)
    zr = zt + 0.045
    # ---- shop fronts (ground floor): window + coloured canopy each, a door in the middle
    ys = [-0.60, -0.30, 0.30, 0.60] if form == 1 else [-0.72, -0.48, 0.48, 0.72]
    pitch = 0.30 if form == 1 else 0.24
    for i, yc in enumerate(ys):
        Wd.one("+X", x1, yc, zb + 0.07, pitch * 0.74, fh * 0.52, sill=False, cross=True, fw=0.03)
        RS.awning(None, x1, yc, zb + fh * 0.80, pitch * 0.9, depth=0.24, drop=0.10, stripes=4, cols=ML_CANOPY[(i + form) % 6])
    if form == 1:
        Wd.one("+X", x1, 0.0, zb + 0.04, 0.20, fh * 0.60, sill=False, cross=True, fw=0.035)
        RS.awning(None, x1, 0.0, zb + fh * 0.86, 0.30, depth=0.30, drop=0.11, stripes=6, cols=("#9a4fd6", "#fff4e0"))
    for i in range(4):
        xx = x0 + 0.14 + (x1 - x0 - 0.28) * i / 3
        Wd.one("+Y", hw, xx, zb + 0.07, 0.16, fh * 0.5, sill=False, cross=True, fw=0.03)
    if nf == 2:                                           # upper floor ribbon windows
        T.box((x1 - x0 + 0.03, 2 * hw + 0.03, 0.03), (xc, 0, zb + fh - 0.015), purple_d)
        for i in range(7):
            yc = -hw + 0.12 + (2 * hw - 0.24) * i / 6
            W2.one("+X", x1, yc, zb + fh + 0.11, 0.17, fh * 0.46, sill=True, cross=True)
        for i in range(4):
            xx = x0 + 0.14 + (x1 - x0 - 0.28) * i / 3
            W2.one("+Y", hw, xx, zb + fh + 0.11, 0.16, fh * 0.46)
    S.flush(); T.flush(); P.flush(); D.flush(); L.flush(); Wd.done(); W2.done()
    # ---- roof gear
    gear = Batch("gear", bev=0.006)
    fanm, unit = M("#4d586b"), M("#c8d0da", 0.5, 0.3)
    hvac(gear, -0.58, -0.45, zr, 0.20, 0.14, 0.09, unit, fanm)
    hvac(gear, -0.58, 0.42, zr, 0.20, 0.14, 0.09, unit, fanm)
    hvac(gear, -0.30, 0.60, zr, 0.16, 0.12, 0.07, unit, fanm)
    gear.flush()
    if form < 3:
        for yy in (-0.22, 0.22):
            RS.pyramid(0.30, 0.20, 0.09, (-0.40, yy, zr), glass)
    # ---- big roof sign with a shopping bag
    sx = x1 - 0.20
    sw_ = (0.70, 0.86, 1.0)[form - 1]
    sh_ = (0.26, 0.32, 0.36)[form - 1]
    sg = Batch("sign", bev=0.006)
    for yy in (-sw_ / 2 + 0.08, sw_ / 2 - 0.08):
        sg.box((0.04, 0.04, 0.14), (sx, yy, zr), M("#5b5368", 0.6))
    sg.box((0.05, sw_ + 0.05, sh_ + 0.05), (sx, 0, zr + 0.14 - 0.025), gold)
    sg.box((0.055, sw_, sh_), (sx, 0, zr + 0.14), purple_d)
    for i, c in enumerate(("#e63a30", "#f5b81c", "#2fae4e", "#2f7fd0")):
        sg.box((0.062, 0.07, 0.05), (sx, -sw_ / 2 + 0.07 + i * 0.09, zr + 0.14 + 0.02), M(c, 0.5, emit=0.3))
    sg.flush()
    bag_icon((sx + 0.04, sw_ * 0.18, zr + 0.14 + sh_ * 0.55), 1.0 + sh_)
    # ---- pylon sign in the parking lot
    ph = 0.62 if form < 3 else 0.74
    pyl = Batch("pylon", bev=0.006)
    px_, py_ = 0.80, -hw + 0.20
    pyl.box((0.07, 0.07, ph), (px_, py_, Z0 + 0.01), M("#5b5368", 0.6))
    pyl.box((0.06, 0.37, 0.33), (px_ - 0.005, py_, Z0 + 0.01 + ph - 0.065), gold)
    pyl.box((0.07, 0.34, 0.30), (px_, py_, Z0 + 0.01 + ph - 0.05), purple_d)
    pyl.flush()
    bag_icon((px_ + 0.05, py_, Z0 + 0.01 + ph + 0.08), 1.7)
    # ---- cars + props
    ccols = ["#e63a30", "#2f7fd0", "#ffd23a", "#35b24e", "#ffffff", "#ff7aa8"]
    spots = [(0.62, -0.40), (0.62, 0.00), (0.62, 0.40)] if form == 1 else [(0.62, -0.60), (0.62, -0.20), (0.62, 0.20), (0.62, 0.60)]
    for k, (cx, cy) in enumerate(spots):
        car(cx, cy + 0.0, Z0 + 0.01, ccols[(k * 2 + form) % len(ccols)], 0)
    for yy in (-hw + 0.02, hw - 0.04):
        potted_tree(x1 + 0.12, yy, Z0, 0.38, 0.12)
    lamp_post(x1 + 0.28, -0.46, h=0.42)
    lamp_post(x1 + 0.28, 0.46, h=0.42)
    if form >= 2:
        # entrance foyer: glass box projecting in front of the centre
        fb = Batch("foyer", bev=0.008)
        fd, fw_ = 0.22, 0.54
        fb.box((fd, fw_, H - 0.04), (x1 + fd / 2, 0, zb), glass)
        fb.box((fd + 0.05, fw_ + 0.06, 0.05), (x1 + fd / 2, 0, zb + H - 0.04), purple)
        for yy in (-fw_ / 2 + 0.01, -0.09, 0.09, fw_ / 2 - 0.01):
            fb.box((0.016, 0.016, H - 0.04), (x1 + fd + 0.002, yy, zb), white)
        for zz in (0.17, H - 0.20):
            fb.box((0.016, fw_, 0.016), (x1 + fd + 0.002, 0, zb + zz), white)
        fb.flush()
    if form == 3:
        # atrium: glass barrel vault over the centre of the roof
        ab = Batch("atrium")
        ar = 0.30
        ab.cyl(ar, 0.74, (xc, -0.37, zr - 0.03), glass, seg=18, axis="y")
        for k in range(6):
            ab.cyl(ar + 0.012, 0.025, (xc, -0.35 + k * 0.14, zr - 0.03), white, seg=18, axis="y")
        ab.box((0.025, 0.76, 0.025), (xc, 0, zr - 0.03 + ar + 0.005), white)
        ab.flush()
        pole_flag(x1 - 0.06, -hw + 0.06, zr, 0.55, "#e63a30", facing=1)
        pole_flag(x1 - 0.06, hw - 0.06, zr, 0.55, "#2f7fd0", facing=-1)
        pole_flag(x0 + 0.08, hw - 0.06, zr, 0.55, "#f5b81c", facing=-1)
        pole_flag(0.82, 0.82, Z0, 1.0, "#9a4fd6", facing=-1)


def b_mall(form=1, pad=True):
    if pad:
        RS.build_pad()
    with shifted(-0.04, 0):
        _mall(form)


# ==========================================================================
# FACTORY  (red-brick sawtooth hall, striped chimneys + smoke puffs, tanks, containers; f3 conveyor + crane)
# ==========================================================================
F_BRICK = "#d2593e"
F_BRICK_D = "#a53f2b"
F_BRICK_L = "#e9876a"
F_METAL = "#8fa6c4"
F_STEEL = "#3b4150"


def sawtooth(x0, x1, y0, y1, z, n, h, metal, glass, end, name="saw"):
    """Row of north-light teeth: roof slopes falling towards +X (visible), glazed vertical faces at the back,
    plus a skylight strip on every slope."""
    bm = bmesh.new()
    w = (x1 - x0) / n
    for i in range(n):
        xa, xb = x0 + i * w, x0 + (i + 1) * w
        a0, a1 = bm.verts.new((xa, y0, z)), bm.verts.new((xa, y1, z))
        t0, t1 = bm.verts.new((xa, y0, z + h)), bm.verts.new((xa, y1, z + h))
        b0, b1 = bm.verts.new((xb, y0, z)), bm.verts.new((xb, y1, z))
        for verts, mi in (((t0, t1, b1, b0), 0), ((a0, a1, t1, t0), 1), ((a0, b0, b1, a1), 2), ((a0, b0, t0), 2), ((a1, t1, b1), 2)):
            bm.faces.new(verts).material_index = mi
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    ob = RS._finish(name, bm, None, (0, 0, 0), (0, 0, 0))
    for m in (metal, glass, end):
        ob.data.materials.append(m)
    ang = math.degrees(math.atan2(h, w))
    sk = M("#7cc4f0", 0.12, emit=0.25, spec=0.8)
    L = math.hypot(w, h)
    nx_, nz_ = math.sin(math.radians(ang)), math.cos(math.radians(ang))
    for i in range(n):
        t = 0.55
        cx_, cz_ = x0 + (i + t) * w, z + h * (1 - t)
        RS.box((L * 0.34, y1 - y0 - 0.16, 0.014), (cx_ + nx_ * 0.008, 0.5 * (y0 + y1), cz_ + nz_ * 0.008), sk, rot=(0, ang, 0),
               center=True, name="skylight")
    return ob


def brick_chimney(x, y, z, h, r=0.075, bands=2, r_top=None):
    r_top = r_top or r * 0.72
    b = Batch("chimney")
    brick, band = M(F_BRICK, 0.9), M("#fff4e0", 0.7)
    b.box((r * 2.9, r * 2.9, 0.07), (x, y, z), M(F_BRICK_D, 0.9))
    b.cyl(r, h, (x, y, z + 0.07), brick, seg=12, r2=r_top)
    for k in range(bands):
        zz = z + 0.07 + h * (0.78 - k * 0.12)
        rr = r + (r_top - r) * (0.78 - k * 0.12) / 1.0 + 0.008
        b.cyl(rr, 0.045, (x, y, zz), band if k % 2 == 0 else M("#f5b81c", 0.6), seg=12)
    b.cyl(r_top * 1.15, 0.04, (x, y, z + 0.07 + h), M("#3b4150", 0.8), seg=12)
    b.flush()
    return z + 0.07 + h + 0.04


def smoke_column(x, y, z, n=3, r0=0.08, drift=(-0.07, 0.05), rise=0.15, seed=1):
    for k in range(n):
        smoke_puff(x + drift[0] * k, y + drift[1] * k, z + 0.07 + rise * k, r0 * (1 + 0.28 * k), col="#dde3ec" if k < n - 1 else "#c9d1de",
                   n=4, seed=seed + k)


def storage_tank(x, y, z, r=0.15, h=0.32, col="#c9d4e2", band="#f08a1c"):
    b = Batch("tank", bev=0.0)
    b.cyl(r, h, (x, y, z), M(col, 0.5, 0.3), seg=16)
    b.cyl(r * 1.02, 0.045, (x, y, z + h * 0.35), M(band, 0.5), seg=16)
    b.cyl(r * 1.02, 0.045, (x, y, z + h * 0.78), M(band, 0.5), seg=16)
    b.cyl(r, 0.04, (x, y, z + h), M("#aeb8c6", 0.4, 0.5), seg=16, r2=r * 0.55)
    b.cyl(0.025, 0.05, (x, y, z + h + 0.04), M("#5b6575", 0.5), seg=8)
    ld = M("#7a8696", 0.5, 0.5)
    b.box((0.02, 0.025, h), (x + r + 0.012, y, z), ld)
    b.flush()


def truck(x, y, z=Z0, rot_z=0.0, col="#f5f5f2", cab="#2f7fd0", s=1.0):
    g = RS.group("truck", pos=(x, y, z), rot=(0, 0, rot_z), scale=s)
    b = Batch("truck", parent=g, bev=0.005)
    dark = M("#25272c", 0.8)
    b.box((0.34, 0.19, 0.19), (-0.07, 0, 0.045), M(col, 0.5))
    b.box((0.35, 0.195, 0.03), (-0.07, 0, 0.11), M(cab, 0.5))
    b.box((0.13, 0.18, 0.14), (0.20, 0, 0.045), M(cab, 0.4, spec=0.6))
    b.box((0.012, 0.15, 0.07), (0.268, 0, 0.12), M("#a9dcf7", 0.1, emit=0.2))
    for wx in (-0.17, 0.0, 0.21):
        for sy in (-1, 1):
            b.cyl(0.04, 0.035, (wx, sy * 0.095, 0.04), dark, seg=8, axis="y", center=True)
    b.flush()
    return g


def container(name, x, y, z, rot_z=0.0, scale=0.7):
    return RS.import_model("city-kit-industrial", name, pos=(x, y, z), scale=scale, front="+X", rot_z=rot_z)


def pallet_stack(x, y, z=Z0, n=3):
    b = Batch("pallet")
    wood = M("#b98450", 0.85)
    for i in range(n):
        b.box((0.16, 0.16, 0.025), (x, y, z + i * 0.085), wood)
        b.box((0.14, 0.14, 0.05), (x, y, z + 0.025 + i * 0.085), M(["#e8c26a", "#d9402f", "#8fbf5a"][i % 3], 0.8))
    b.flush()


def conveyor(x_lo, z_lo, x_hi, z_hi, y, width=0.09):
    """Inclined belt rising towards -X (x_lo is the low end at larger x)."""
    dx, dz = x_lo - x_hi, z_hi - z_lo
    L = math.hypot(dx, dz)
    ang = math.degrees(math.atan2(dz, dx))
    cx, cz = 0.5 * (x_lo + x_hi), 0.5 * (z_lo + z_hi)
    RS.box((L, width, 0.04), (cx, y, cz), M("#3b4150", 0.8), rot=(0, ang, 0), center=True, name="belt")
    for sy in (-1, 1):
        RS.box((L, 0.012, 0.05), (cx, y + sy * (width / 2), cz + 0.02), M("#f5b81c", 0.5), rot=(0, ang, 0), center=True,
               name="rail")
    b = Batch("conv_legs")
    for k in range(4):
        t = (k + 0.5) / 4
        px_, pz = x_lo + (x_hi - x_lo) * t, z_lo + (z_hi - z_lo) * t
        for sy in (-1, 1):
            b.box((0.025, 0.025, pz - Z0 - 0.02), (px_, y + sy * (width / 2 + 0.01), Z0), M("#f5b81c", 0.5))
    b.flush()
    for k in range(5):
        t = 0.12 + k * 0.17
        RS.sphere(0.04, (x_lo + (x_hi - x_lo) * t, y, z_lo + (z_hi - z_lo) * t + 0.055), M("#2a2c33", 0.9), sub=1,
                  scale=(1, 1, 0.8))


def gantry_crane(x0, x1, y0, y1, z, h, hook_x, hook_y, hook_drop=0.3):
    """Yellow portal crane: 4 legs, top frame, trolley with cable and hook."""
    yel, dk = M("#f5b81c", 0.5, spec=0.5), M("#3b4150", 0.6)
    b = Batch("crane", bev=0.005)
    for x in (x0, x1):
        for y in (y0, y1):
            b.box((0.045, 0.045, h), (x, y, z), yel)
    for y in (y0, y1):
        b.box((x1 - x0 + 0.1, 0.05, 0.05), (0.5 * (x0 + x1), y, z + h), yel)
    for x in (x0, x1):
        b.box((0.05, y1 - y0 + 0.05, 0.045), (x, 0.5 * (y0 + y1), z + h + 0.05), yel)
    b.box((0.09, y1 - y0 + 0.06, 0.04), (hook_x, 0.5 * (y0 + y1), z + h + 0.095), dk)       # runway beam
    b.box((0.10, 0.12, 0.06), (hook_x, hook_y, z + h + 0.1), dk)                           # trolley
    b.cyl(0.006, hook_drop, (hook_x, hook_y, z + h + 0.1 - hook_drop), M("#cfd3d8", 0.5, 0.6), seg=4)
    b.box((0.1, 0.05, 0.03), (hook_x, hook_y, z + h + 0.1 - hook_drop - 0.03), M("#e63a30", 0.5))
    b.flush()


def _factory(form):
    brick, brick_d, brick_l = M(F_BRICK, 0.9), M(F_BRICK_D, 0.9), M(F_BRICK_L, 0.85)
    metal, steel = M(F_METAL, 0.45, 0.4, spec=0.5), M(F_STEEL, 0.7)
    gl = M("#9fdcff", 0.1, emit=0.5, spec=0.8)
    S = Batch("fac_walls", bev=0.01)
    T = Batch("fac_trim", bev=0.008)
    D = Batch("fac_deck")
    W = Wins(glass="#9fdcff", frame=F_STEEL, sill="#cfd5dc", emit=0.35, name="fac")
    orange = M("#f5a31c", 0.5, spec=0.5)
    cfg = {1: dict(x0=-0.72, x1=0.06, y0=-0.62, y1=0.40, h=0.62, teeth=3, th=0.17),
           2: dict(x0=-0.80, x1=0.06, y0=-0.78, y1=0.30, h=0.74, teeth=4, th=0.19),
           3: dict(x0=-0.84, x1=0.04, y0=-0.86, y1=0.14, h=0.86, teeth=4, th=0.21)}[form]
    x0, x1, y0, y1, h = cfg["x0"], cfg["x1"], cfg["y0"], cfg["y1"], cfg["h"]
    xc, yc = 0.5 * (x0 + x1), 0.5 * (y0 + y1)
    hl, hwd = x1 - x0, y1 - y0
    zb = Z0 + 0.04
    # ---- hall
    S.box((hl + 0.08, hwd + 0.08, 0.04), (xc, yc, Z0), M("#b9b2a8", 0.9))
    S.box((hl, hwd, h), (xc, yc, zb), brick)
    S.box((hl + 0.02, hwd + 0.02, 0.10), (xc, yc, zb), brick_d)                                   # dark base course
    T.box((hl + 0.05, hwd + 0.05, 0.05), (xc, yc, zb + h - 0.05), brick_l)                         # top cornice
    for k in range(int(hwd / 0.27) + 1):                                                          # pilasters, front
        yy = y0 + 0.07 + k * (hwd - 0.14) / max(int(hwd / 0.27), 1)
        T.box((0.05, 0.05, h), (x1 + 0.015, yy, zb), brick_d)
    for k in range(int(hl / 0.27) + 1):                                                           # pilasters, right side
        xx = x0 + 0.07 + k * (hl - 0.14) / max(int(hl / 0.27), 1)
        T.box((0.05, 0.05, h), (xx, y1 + 0.015, zb), brick_d)
    # roller door (front, centre) + windows
    dw, dh = 0.36, 0.38
    dy = yc - 0.05
    plate(T, "+X", x1, dy, zb, dw + 0.07, dh + 0.04, 0.02, steel)
    plate(S, "+X", x1, dy, zb, dw, dh, 0.03, orange)
    for k in range(6):
        plate(T, "+X", x1, dy, zb + 0.03 + k * 0.06, dw, 0.012, 0.04, M("#c77f10", 0.6))
    wz = zb + h - 0.26
    for k in range(int(hwd / 0.27)):
        yy = y0 + 0.17 + k * 0.27
        if abs(yy - dy) > 0.22:
            W.one("+X", x1, yy, wz, 0.13, 0.15, sill=True, cross=True)
    for k in range(int(hl / 0.27)):
        W.one("+Y", y1, x0 + 0.17 + k * 0.27, wz, 0.13, 0.15, sill=True, cross=True)
    # side door
    plate(T, "+Y", y1, x0 + 0.16, zb, 0.16, 0.26, 0.02, steel)
    plate(S, "+Y", y1, x0 + 0.16, zb, 0.12, 0.24, 0.03, M("#d9d4cc", 0.6))
    # roof: parapet-less, sawtooth
    zt = zb + h
    S.flush(); T.flush(); D.flush(); W.done()
    saw = sawtooth(x0 + 0.02, x1 - 0.02, y0 + 0.02, y1 - 0.02, zt, cfg["teeth"], cfg["th"], metal, gl, brick_l)
    bevel(saw, 0.006, 1)
    # ---- chimneys + smoke
    if form == 1:
        zc = brick_chimney(x0 + 0.16, y0 + 0.12, zt - 0.02, 0.52, 0.07)
        smoke_column(x0 + 0.16, y0 + 0.12, zc, 3, 0.065, seed=1)
    elif form == 2:
        zc = brick_chimney(x0 + 0.14, y0 + 0.12, zt - 0.02, 0.62, 0.075)
        smoke_column(x0 + 0.14, y0 + 0.12, zc, 3, 0.07, seed=2)
        zc2 = brick_chimney(x0 + 0.14, y0 + 0.36, zt - 0.02, 0.46, 0.06)
        smoke_column(x0 + 0.14, y0 + 0.36, zc2, 2, 0.06, seed=7)
    else:
        zc = brick_chimney(x0 + 0.14, y0 + 0.12, zt - 0.02, 0.62, 0.085, bands=3)
        smoke_column(x0 + 0.14, y0 + 0.12, zc, 3, 0.075, drift=(-0.05, 0.05), seed=3)
        zc2 = brick_chimney(x0 + 0.14, y0 + 0.40, zt - 0.02, 0.46, 0.065)
        smoke_column(x0 + 0.14, y0 + 0.40, zc2, 2, 0.06, seed=9)
    # ---- yard dressing
    if form == 1:
        storage_tank(0.40, -0.60, Z0, 0.14, 0.30)
        container("shipping-container-a", 0.46, 0.55, Z0, 0, 0.66)
        container("shipping-container-b", 0.46, 0.10, Z0, 0, 0.66)
        RS.barrel(None, (0.33, -0.25, Z0), r=0.06, h=0.12, col="#2f7fd0")
        RS.barrel(None, (0.40, -0.30, Z0), r=0.06, h=0.12, col="#f5b81c")
        pallet_stack(0.30, 0.78 - 0.0, Z0, 2)
        RS.bush((-0.70, 0.62, Z0), 0.10)
        lamp_post(0.50, -0.30, h=0.42)
    elif form == 2:
        storage_tank(0.44, -0.72, Z0, 0.15, 0.34)
        storage_tank(0.44, -0.40, Z0, 0.12, 0.28, band="#2f7fd0")
        RS.import_model("city-kit-industrial", "detail-tank", pos=(-0.55, 0.62, Z0), scale=0.6, front="+X")
        container("shipping-container-a", 0.40, 0.62, Z0, 0, 0.66)
        container("shipping-container-c", 0.40, 0.62, Z0 + 0.23, 0, 0.66)
        container("shipping-container-b", 0.40, 0.30, Z0, 0, 0.66)
        truck(0.62, dy, Z0, 0)
        pallet_stack(0.20, 0.62, Z0, 3)
        lamp_post(0.50, 0.04, h=0.42)
    else:
        storage_tank(0.30, -0.78, Z0, 0.15, 0.34)
        storage_tank(0.60, -0.78, Z0, 0.12, 0.28, band="#2f7fd0")
        truck(0.58, dy + 0.04, Z0, 0)
        # silo + conveyor + coal pile (right side, back)
        silo = Batch("silo")
        sx, sy = -0.64, 0.50
        silo.cyl(0.16, 0.78, (sx, sy, Z0), M("#c9d4e2", 0.5, 0.3), seg=16)
        silo.cyl(0.165, 0.04, (sx, sy, Z0 + 0.2), M("#f08a1c", 0.5), seg=16)
        silo.cyl(0.165, 0.04, (sx, sy, Z0 + 0.52), M("#f08a1c", 0.5), seg=16)
        silo.cyl(0.16, 0.12, (sx, sy, Z0 + 0.78), M("#aeb8c6", 0.4, 0.5), seg=16, r2=0.04)
        silo.flush()
        conveyor(0.12, Z0 + 0.08, sx + 0.12, Z0 + 0.80, sy)
        RS.sphere(0.17, (0.17, sy, Z0 + 0.03), M("#2a2c33", 0.9), sub=2, scale=(1.2, 1, 0.5))
        # container yard + gantry crane (front right)
        container("shipping-container-a", 0.50, 0.62, Z0, 90, 0.62)
        container("shipping-container-c", 0.50, 0.62, Z0 + 0.22, 90, 0.62)
        container("shipping-container-b", 0.80, 0.60, Z0, 90, 0.62)
        gantry_crane(0.36, 0.64, 0.30, 0.93, Z0, 0.62, 0.50, 0.62, 0.20)
        lamp_post(0.84, -0.12, h=0.42)


def b_factory(form=1, pad=True):
    if pad:
        RS.build_pad()
    with shifted(*{1: (-0.02, 0), 2: (-0.02, 0), 3: (0.0, 0)}[form]):
        _factory(form)


# ==========================================================================
# STADIUM  (oval bowl with colourful seating, pitch, floodlight masts; f3 roof ring + flags)
# ==========================================================================
ST_SEATS = ["#2f7fd0", "#fbfbf4", "#e63a30", "#f5b81c"]


def hfac(lo):
    """Height factor by angle: the stands nearest to the camera (towards +X+Y) are lowered so the pitch shows."""
    return lambda a: lo + (1 - lo) * (1 - math.cos(a - math.pi / 4)) / 2


def ring_mesh(inner, outer, z0, z_in, z_out, seg, top_mats, wall_mat, aisle_mat=None, blk=6, name="ring", rot=0.0, hf=None):
    """Closed elliptical ring (inner=(rx,ry), outer=(rx,ry)) from z0 up to a sloped top (z_in at the inner edge,
    z_out at the outer edge).  Top faces cycle through `top_mats` in blocks of `blk` segments (first of a block =
    aisle).  Returns the object."""
    bm = bmesh.new()
    mats = list(top_mats) + [wall_mat] + ([aisle_mat] if aisle_mat is not None else [])
    wi = len(top_mats)
    ai = wi + 1 if aisle_mat is not None else wi
    ib, ob_, it, ot = [], [], [], []
    for i in range(seg):
        a = 2 * math.pi * i / seg + math.radians(rot)
        c, s = math.cos(a), math.sin(a)
        f = hf(a) if hf else 1.0
        ib.append(bm.verts.new((inner[0] * c, inner[1] * s, z0)))
        ob_.append(bm.verts.new((outer[0] * c, outer[1] * s, z0)))
        it.append(bm.verts.new((inner[0] * c, inner[1] * s, z0 + (z_in - z0) * f)))
        ot.append(bm.verts.new((outer[0] * c, outer[1] * s, z0 + (z_out - z0) * f)))
    for i in range(seg):
        j = (i + 1) % seg
        k = i // blk
        f = bm.faces.new((it[i], ot[i], ot[j], it[j]))
        f.material_index = ai if (aisle_mat is not None and i % blk == 0) else k % wi
        bm.faces.new((ob_[i], ob_[j], ot[j], ot[i])).material_index = wi
        bm.faces.new((ib[j], ib[i], it[i], it[j])).material_index = wi
        bm.faces.new((ib[i], ib[j], ob_[j], ob_[i])).material_index = wi
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    ob = RS._finish(name, bm, None, (0, 0, 0), (0, 0, 0))
    for m in mats:
        ob.data.materials.append(m)
    return ob


def ellipse_disc(rx, ry, z, h, mat, seg=40, name="disc"):
    ob = RS.cyl(1.0, h, (0, 0, z), mat, seg=seg, name=name)
    ob.scale = (rx, ry, 1.0)
    return ob


def ellipse_pt(rx, ry, ang_deg):
    a = math.radians(ang_deg)
    return rx * math.cos(a), ry * math.sin(a)


def floodlight(x, y, z, h, col="#cfd5dc", lamps=(3, 2), face_deg=0.0):
    """Mast with a lamp bank (emissive white) turned towards the pitch centre."""
    pole = M(col, 0.5, 0.5)
    g = RS.group("flood", pos=(x, y, z), rot=(0, 0, math.degrees(math.atan2(-y, -x))))
    b = Batch("mast", parent=g, bev=0.0)
    b.cyl(0.04, 0.05, (0, 0, 0), M("#6b7380", 0.6), seg=8)
    b.cyl(0.028, h, (0, 0, 0), pole, seg=8, r2=0.018)
    b.box((0.03, 0.34, 0.26), (0.022, 0, h - 0.06), M("#3b4150", 0.6))
    lm = M("#fffbe0", 0.2, emit=4.0)
    nx_, nz_ = lamps
    for i in range(nx_):
        for j in range(nz_):
            b.box((0.015, 0.07, 0.07), (0.038, (i - (nx_ - 1) / 2) * 0.095, h - 0.04 + 0.015 + (j - (nz_ - 1) / 2) * 0.095 + 0.06), lm)
    b.flush()
    return g


def goal(x, y, rot_z, z, w=0.13, hh=0.05):
    g = RS.group("goal", pos=(x, y, z), rot=(0, 0, rot_z))
    b = Batch("goal", parent=g)
    wm = M("#ffffff", 0.5)
    for sy in (-1, 1):
        b.box((0.008, 0.008, hh), (0, sy * w / 2, 0), wm)
    b.box((0.008, w + 0.008, 0.008), (0, 0, hh), wm)
    b.box((0.04, w, 0.004), (0.02, 0, 0), M("#dfe6ee", 0.8))
    b.flush()


def pitch(cx, cy, hx, hy, z, rx_in, ry_in):
    """Running track + striped grass pitch + white markings + goals."""
    ellipse_disc(rx_in, ry_in, z, 0.012, M("#c9553d", 0.9), seg=40, name="track")
    n = 7
    g1, g2 = M("#4fb04a", 0.9), M("#62c25a", 0.9)
    b = Batch("pitch")
    for i in range(n):
        yy = -hy + 2 * hy * (i + 0.5) / n
        b.box((2 * hx, 2 * hy / n, 0.008), (cx, cy + yy, z + 0.012), g1 if i % 2 == 0 else g2)
    wm = M("#ffffff", 0.6)
    zz = z + 0.02
    t = 0.008
    b.box((2 * hx, t, 0.004), (cx, cy - hy, zz), wm)
    b.box((2 * hx, t, 0.004), (cx, cy + hy, zz), wm)
    b.box((t, 2 * hy, 0.004), (cx - hx, cy, zz), wm)
    b.box((t, 2 * hy, 0.004), (cx + hx, cy, zz), wm)
    b.box((2 * hx, t, 0.004), (cx, cy, zz), wm)
    for sy in (-1, 1):
        b.box((hx * 1.0, t, 0.004), (cx, cy + sy * (hy - hy * 0.3), zz), wm)
        for sx in (-1, 1):
            b.box((t, hy * 0.3, 0.004), (cx + sx * hx * 0.5, cy + sy * (hy - hy * 0.15), zz), wm)
    b.cyl(hx * 0.42, 0.003, (cx, cy, zz - 0.002), wm, seg=24)
    b.cyl(hx * 0.42 - 0.008, 0.004, (cx, cy, zz - 0.001), g1, seg=24)
    b.flush()
    goal(cx, cy - hy, 0, z + 0.012, 0.13, 0.05)
    goal(cx, cy + hy, 0, z + 0.012, 0.13, 0.05)


def football(pos, r=0.07):
    RS.sphere(r, pos, M("#ffffff", 0.4), sub=2)
    dk = M("#25272c", 0.5)
    rng = random.Random(4)
    for k in range(6):
        a, e = rng.uniform(0, 6.28), rng.uniform(-0.9, 0.9)
        ca, se = math.cos(a), math.sin(a)
        ce = math.cos(e)
        RS.sphere(r * 0.28, (pos[0] + ca * ce * r * 0.9, pos[1] + se * ce * r * 0.9, pos[2] + math.sin(e) * r * 0.9), dk, sub=1,
                  scale=(1, 1, 0.6))


def crowd(b, inner, outer, z_in, z_out, n, seed=1, u_lo=0.15, u_hi=0.85, hf=None):
    rng = random.Random(seed)
    cols = ["#e63a30", "#2f7fd0", "#f5b81c", "#ffffff", "#2fae4e", "#ff7aa8", "#ffd9b3"]
    ms = [M(c, 0.8) for c in cols]
    for _ in range(n):
        a = rng.uniform(0, 360)
        u = rng.uniform(u_lo, u_hi)
        rx = inner[0] + (outer[0] - inner[0]) * u
        ry = inner[1] + (outer[1] - inner[1]) * u
        x, y = ellipse_pt(rx, ry, a)
        z = z_in + (z_out - z_in) * u
        if hf:
            z = Z0 + (z - Z0) * hf(math.radians(a))
        b.box((0.026, 0.026, 0.036), (x, y, z), ms[rng.randrange(len(ms))], rot_z=a)


def banner_posts(rx, ry, z, h, n, angs, cols):
    for k, a in enumerate(angs):
        x, y = ellipse_pt(rx, ry, a)
        RS.flag(None, (x, y, z), h, cols[k % len(cols)], w=0.20, ht=0.12, facing=-1 if y > 0 else 1)


def _stadium(form):
    blue, blue_d = M("#2f7fd0", 0.55, spec=0.5), M("#1f5fb0", 0.6)
    seats = [M(c, 0.7) for c in ST_SEATS]
    aisle = M("#e9edf4", 0.8)
    wallm = M("#e6ebf3", 0.75)
    stone = M("#aab3c2", 0.85)
    seg = 56
    hf = hfac({1: 0.62, 2: 0.50, 3: 0.58}[form])

    if form == 1:
        r_in, r_out = (0.40, 0.58), (0.60, 0.80)
        z_in, z_out = Z0 + 0.10, Z0 + 0.40
        ring_mesh(r_in, r_out, Z0, z_in, z_out, seg, seats[:3], wallm, aisle, blk=7, name="tier1", hf=hf)
        ring_mesh((r_out[0] - 0.002, r_out[1] - 0.002), (r_out[0] + 0.02, r_out[1] + 0.02), Z0, Z0 + 0.43, Z0 + 0.43, seg, [blue],
                  blue, None, name="rim", hf=hf)
        wall_h = Z0 + 0.43
        pitch(0, 0, 0.22, 0.39, Z0, r_in[0], r_in[1])
        cb = Batch("crowd")
        crowd(cb, r_in, r_out, z_in, z_out, 60, 1, hf=hf)
        cb.flush()
    else:
        r_in, r_mid_o = (0.36, 0.54), (0.52, 0.72)
        r_up_i, r_out = (0.54, 0.74), (0.70, 0.88)
        z_in, z_mid = Z0 + 0.10, Z0 + 0.36
        z_up_i, z_up = Z0 + 0.40, Z0 + 0.68
        ring_mesh(r_in, r_mid_o, Z0, z_in, z_mid, seg, seats[:3], wallm, aisle, blk=7, name="tier1", hf=hf)
        ring_mesh(r_mid_o, r_up_i, Z0, z_mid, z_up_i, seg, [stone], stone, None, name="concourse", hf=hf)
        ring_mesh(r_up_i, r_out, Z0, z_up_i, z_up, seg, [seats[0], seats[1], seats[2], seats[3]], wallm, aisle, blk=7, name="tier2",
                  rot=3.0, hf=hf)
        wall_h = z_up + 0.04
        ring_mesh((r_out[0] - 0.002, r_out[1] - 0.002), (r_out[0] + 0.02, r_out[1] + 0.02), Z0, wall_h, wall_h, seg, [blue], blue,
                  None, name="rim", hf=hf)
        pitch(0, 0, 0.21, 0.37, Z0, r_in[0], r_in[1])
        cb = Batch("crowd")
        crowd(cb, r_in, r_mid_o, z_in, z_mid, 70, 1, hf=hf)
        crowd(cb, r_up_i, r_out, z_up_i, z_up, 90, 2, hf=hf)
        cb.flush()
    ro = r_out
    # outer wall ribs
    rib = Batch("ribs", bev=0.004)
    nrib = 24 if form == 1 else 30
    for k in range(nrib):
        a = 360.0 * k / nrib + 4
        x, y = ellipse_pt(ro[0] + 0.022, ro[1] + 0.022, a)
        nang = math.degrees(math.atan2(math.sin(math.radians(a)) / ro[1], math.cos(math.radians(a)) / ro[0]))
        rib.box((0.035, 0.05, (wall_h - Z0) * hf(math.radians(a)) - 0.02), (x, y, Z0 + 0.01), M("#cfd7e4", 0.8), rot_z=nang)
    rib.flush()
    # front gate (+X side)
    gate = Batch("gate", bev=0.01)
    gx = ro[0] + 0.02
    gate.box((0.24, 0.40, 0.40 if form == 1 else 0.52), (gx - 0.06, 0, Z0), M("#f4f6fa", 0.7))
    gate.box((0.26, 0.44, 0.04), (gx - 0.05, 0, Z0 + (0.40 if form == 1 else 0.52)), M("#2f7fd0", 0.55))
    gate.box((0.012, 0.20, 0.26 if form == 1 else 0.32), (gx + 0.066, 0, Z0), M("#2a2f3a", 0.9))
    gate.cyl(0.10, 0.012, (gx + 0.066, 0, Z0 + (0.26 if form == 1 else 0.32)), M("#2a2f3a", 0.9), seg=16, axis="x")
    gate.flush()
    gate2 = Batch("gate_gold", bev=0.004)
    gate2.box((0.014, 0.23, 0.02), (gx + 0.066, 0, Z0 + (0.26 if form == 1 else 0.32) + 0.10), M(GOLD, 0.3, 0.7))
    for sy in (-1, 1):
        gate2.box((0.026, 0.012, 0.26 if form == 1 else 0.32), (gx + 0.066, sy * 0.10, Z0), M(GOLD, 0.3, 0.7))
    gate2.flush()
    football((gx - 0.04, 0, Z0 + (0.40 if form == 1 else 0.52) + 0.12), 0.075)
    # ticket booths either side of the gate
    for sy in (-1, 1):
        tb = Batch("booth", bev=0.006)
        tb.box((0.12, 0.14, 0.14), (gx - 0.04 + 0.04, sy * 0.30, Z0), M("#fff4e0", 0.7))
        tb.box((0.14, 0.17, 0.025), (gx - 0.04 + 0.05, sy * 0.30, Z0 + 0.14), M("#e63a30" if sy < 0 else "#f5b81c", 0.5))
        tb.box((0.012, 0.08, 0.06), (gx + 0.075, sy * 0.30, Z0 + 0.05), M("#8fd3f5", 0.1, emit=0.3))
        tb.flush()
    # ---- floodlights in the corners, bushes, flags
    corners = [(-0.78, -0.80), (-0.78, 0.80), (0.80, -0.80)]
    mh = 1.15 if form == 1 else 1.45
    for (cx, cy) in corners:
        floodlight(cx, cy, Z0, mh)
    if form == 1:
        RS.bush((0.80, 0.80, Z0), 0.11, flowers="#ffd34a")
    if form >= 2:
        # scoreboard on the back stand, facing the pitch
        sbd = Batch("score", bev=0.004)
        sx_ = -r_out[0] + 0.10
        sbd.box((0.03, 0.04, 0.2), (sx_, -0.14, z_up - 0.02), M("#5b6575", 0.6))
        sbd.box((0.03, 0.04, 0.2), (sx_, 0.14, z_up - 0.02), M("#5b6575", 0.6))
        sbd.box((0.05, 0.42, 0.16), (sx_, 0, z_up + 0.17), M("#25272c", 0.6))
        sbd.box((0.055, 0.15, 0.09), (sx_ + 0.003, -0.12, z_up + 0.205), M("#ffe27a", 0.3, emit=2.0))
        sbd.box((0.055, 0.15, 0.09), (sx_ + 0.003, 0.12, z_up + 0.205), M("#7aff9a", 0.3, emit=2.0))
        sbd.flush()
    if form == 2:
        banner_posts(ro[0] + 0.04, ro[1] + 0.04, Z0, 0.85, 4, [22, 68, 112, 158], ["#2f7fd0", "#e63a30", "#f5b81c", "#2fae4e"])
    if form == 3:
        # roof ring on columns + flags
        zr = z_up + 0.30
        roof_in, roof_out = (r_up_i[0] + 0.0, r_up_i[1] + 0.0), (r_out[0] + 0.03, r_out[1] + 0.03)
        col_b = Batch("roof_cols", bev=0.0)
        for k in range(14):
            a = 360.0 * k / 14 + 6
            x, y = ellipse_pt(ro[0] - 0.02, ro[1] - 0.02, a)
            zc_ = Z0 + (z_up - Z0) * hf(math.radians(a))
            col_b.cyl(0.018, zr - zc_ + 0.02, (x, y, zc_ - 0.02), M("#d6dde8", 0.6, 0.3), seg=8)
        col_b.flush()
        ring_mesh(roof_in, roof_out, zr, zr + 0.035, zr + 0.035, seg, [M("#f4f6fa", 0.65)], blue, None, name="roof")
        ring_mesh((roof_out[0] - 0.003, roof_out[1] - 0.003), (roof_out[0] + 0.012, roof_out[1] + 0.012), zr - 0.035, zr + 0.05, zr + 0.05,
                  seg, [blue_d], blue_d, None, name="roof_edge")
        # roof ribs
        rr = Batch("roof_ribs")
        for k in range(28):
            a = 360.0 * k / 28
            x, y = ellipse_pt(0.5 * (roof_in[0] + roof_out[0]), 0.5 * (roof_in[1] + roof_out[1]), a)
            nang = math.degrees(math.atan2(math.sin(math.radians(a)) / roof_out[1], math.cos(math.radians(a)) / roof_out[0]))
            rr.box(((roof_out[0] - roof_in[0]) * 0.98, 0.012, 0.012), (x, y, zr + 0.036), M("#aab6c8", 0.6), rot_z=nang)
        rr.flush()
        fl = ["#e63a30", "#2f7fd0", "#f5b81c", "#2fae4e", "#ff7aa8", "#9a4fd6"]
        for k, a in enumerate([20, 60, 100, 140, 200, 240, 280, 320]):
            x, y = ellipse_pt(ro[0] - 0.02, ro[1] - 0.02, a)
            RS.flag(None, (x, y, zr + 0.03), 0.30, fl[k % 6], w=0.17, ht=0.1, facing=-1 if y > 0 else 1)
        RS.bush((0.82, 0.82, Z0), 0.11, flowers="#ffd34a")


def b_stadium(form=1, pad=True):
    if pad:
        RS.build_pad()
    _stadium(form)


# ==========================================================================
# TOWER  (modern glass office tower: blue-teal curtain wall, stepped, antenna; f3 helipad + spire)
# ==========================================================================
T_TONES = ["#2c93d6", "#3aa6e2", "#2494c4", "#46b4e6", "#1f86c8"]
T_TEAL = "#17b5a6"
T_WHITE = "#eef6fa"


class _Tone:
    """Batch + material pair so a tone can be passed around as one object (plate(b, ..., mat))."""
    def __init__(self, name, hexc, emit=0.0):
        self.b = Batch(name)
        self.m = M(hexc, 0.08, 0.15, emit=emit, spec=0.9)


def _tower(form):
    white = M(T_WHITE, 0.55)
    teal = M(T_TEAL, 0.4, 0.3, spec=0.6)
    core = M("#16609c", 0.3, 0.2, spec=0.7)
    deck = M("#7d8aa0", 0.8)
    steel = M("#cfd5dc", 0.4, 0.6)
    tones = [_Tone("tone%d" % i, c, emit=0.06) for i, c in enumerate(T_TONES)]
    litt = _Tone("lit", "#9fe6ff", emit=1.0)

    S = Batch("tw_trim", bev=0.008)
    D = Batch("tw_deck")
    Fm, Sl, Ac = Batch("tw_mull"), Batch("tw_slab", bev=0.004), Batch("tw_accent")

    cfg = {
        1: dict(pod=(-0.60, 0.44, -0.58, 0.58, 0.26), tiers=[(-0.44, 0.12, -0.38, 0.38, 8, 0.145)]),
        2: dict(pod=(-0.64, 0.48, -0.66, 0.66, 0.28), tiers=[(-0.54, 0.16, -0.48, 0.48, 6, 0.15), (-0.42, 0.04, -0.34, 0.34, 4, 0.15)]),
        3: dict(pod=(-0.68, 0.52, -0.76, 0.76, 0.30), tiers=[(-0.58, 0.22, -0.52, 0.52, 6, 0.15), (-0.52, 0.10, -0.52, 0.04, 5, 0.15),
                                                       (-0.42, 0.00, -0.46, -0.02, 3, 0.14)]),
    }[form]
    px0, px1, py0, py1, ph = cfg["pod"]
    pcx, pcy = 0.5 * (px0 + px1), 0.5 * (py0 + py1)
    # ---- podium (glass lobby) with canopy
    S.box((px1 - px0 + 0.08, py1 - py0 + 0.08, 0.04), (pcx, pcy, Z0), M("#b9c2d0", 0.8))
    S.box((px1 - px0, py1 - py0, ph), (pcx, pcy, Z0 + 0.04), core)
    zp = Z0 + 0.04 + ph
    S.box((px1 - px0 + 0.06, py1 - py0 + 0.06, 0.04), (pcx, pcy, zp - 0.04), white)
    roof_deck(S, D, pcx, pcy, px1 - px0 + 0.04, py1 - py0 + 0.04, zp, 0.05, 0.035, white, deck)
    Wl = Wins(glass="#7fd0f6", frame=T_WHITE, sill=T_WHITE, emit=0.5, name="lobby")
    nlob = int((py1 - py0) / 0.26)
    for i in range(nlob):
        yy = py0 + 0.13 + i * (py1 - py0 - 0.26) / max(nlob - 1, 1)
        if abs(yy - pcy) > 0.2:
            Wl.one("+X", px1, yy, Z0 + 0.09, 0.2, ph - 0.12, sill=False, cross=True)
    Wl.one("+X", px1, pcy, Z0 + 0.06, 0.22, ph - 0.1, sill=False, cross=True)
    for i in range(int((px1 - px0) / 0.26)):
        Wl.one("+Y", py1, px0 + 0.13 + i * 0.26, Z0 + 0.09, 0.2, ph - 0.12, sill=False, cross=True)
    Wl.done()
    # canopy
    cd = 0.30
    S.box((cd, 0.64, 0.04), (px1 + cd / 2 - 0.02, pcy, Z0 + 0.04 + ph - 0.03), white)
    S.box((cd + 0.02, 0.66, 0.012), (px1 + cd / 2 - 0.02, pcy, Z0 + 0.04 + ph - 0.045), teal)
    S.flush(); D.flush()
    cs = Batch("canopy_cols")
    for sy in (-1, 1):
        cs.cyl(0.018, ph - 0.07, (px1 + cd - 0.06, pcy + sy * 0.28, Z0 + 0.04), steel, seg=8)
    cs.flush()
    steps_x(S, px1 - 0.01, pcy, 0.5, 2, 0.02, 0.06, Z0, M("#d7dee8", 0.85))
    S.flush()
    # ---- glass tiers
    z = zp
    tops = []
    for k, (x0, x1, y0, y1, n, fh) in enumerate(cfg["tiers"]):
        rng = random.Random(10 + k)
        xc, yc = 0.5 * (x0 + x1), 0.5 * (y0 + y1)
        C = Batch("tier_core")
        C.box((x1 - x0, y1 - y0, n * fh), (xc, yc, z), core)
        C.flush()
        for face in ("+X", "+Y"):
            W_ = (y1 - y0) if face == "+X" else (x1 - x0)
            wall = x1 if face == "+X" else y1
            c0 = yc if face == "+X" else xc
            nc = max(2, int(W_ / 0.125))
            pitch = (W_ - 0.04) / nc
            for kk in range(n):
                for i in range(nc):
                    c = c0 - W_ / 2 + 0.02 + pitch * (i + 0.5)
                    t = litt if rng.random() < 0.04 else tones[rng.randrange(len(tones))]
                    plate(t.b, face, wall, c, z + kk * fh + 0.03, pitch - 0.016, fh - 0.05, 0.012, t.m)
            for i in range(nc + 1):
                c = c0 - W_ / 2 + 0.02 + pitch * i
                plate(Fm, face, wall, c, z, 0.014, n * fh, 0.022, white)
        for kk in range(n + 1):
            Sl.box((x1 - x0 + 0.03, y1 - y0 + 0.03, 0.03), (xc, yc, z + kk * fh - 0.015), white)
        # teal accent corner
        Ac.box((0.045, 0.045, n * fh), (x1 + 0.012, y1 + 0.012, z), teal)
        for tn in tones + [litt]:
            tn.b.flush()
        ztop = z + n * fh
        roof_deck(Sl, D, xc, yc, x1 - x0 + 0.04, y1 - y0 + 0.04, ztop, 0.05, 0.035, white, deck)
        tops.append((x0, x1, y0, y1, ztop))
        z = ztop + 0.05
    Fm.flush(); Sl.flush(); Ac.flush(); D.flush()
    # ---- crowns, antennas, roof gear, helipad
    x0, x1, y0, y1, zt = tops[-1]
    xc, yc = 0.5 * (x0 + x1), 0.5 * (y0 + y1)
    gear = Batch("tw_gear", bev=0.005)
    unit = M("#c8d0da", 0.5, 0.3)
    fan = M("#4d586b")
    red = M("#ff3b30", 0.3, emit=4.0)
    if form == 1:
        hvac(gear, xc - 0.12, yc - 0.12, zt + 0.02, 0.18, 0.12, 0.08, unit, fan)
        hvac(gear, xc + 0.04, yc + 0.18, zt + 0.02, 0.14, 0.10, 0.07, unit, fan)
        gear.cyl(0.012, 0.42, (xc - 0.05, yc + 0.0, zt + 0.02), steel, seg=6, r2=0.006)
        gear.flush()
        RS.sphere(0.022, (xc - 0.05, yc, zt + 0.46), red, sub=1)
    elif form == 2:
        hvac(gear, xc - 0.08, yc - 0.10, zt + 0.02, 0.16, 0.12, 0.08, unit, fan)
        gear.cyl(0.03, 0.30, (xc - 0.04, yc + 0.1, zt + 0.02), steel, seg=8, r2=0.012)
        gear.cyl(0.012, 0.12, (xc - 0.04, yc + 0.1, zt + 0.32), steel, seg=6, r2=0.005)
        gear.flush()
        RS.sphere(0.024, (xc - 0.04, yc + 0.1, zt + 0.46), red, sub=1)
        # glowing teal crown band under the roof of the top tier
        cb = Batch("crown_band")
        cb.box((x1 - x0 + 0.045, y1 - y0 + 0.045, 0.03), (xc, yc, zt - 0.10), M("#7ff0e6", 0.3, emit=2.5))
        cb.flush()
    else:
        # helipad on the lowest roof, the open side (+Y)
        lx0, lx1, ly0, ly1, lz = tops[0]
        zh = lz + 0.02
        hp = Batch("hp_base")
        hp.cyl(0.215, 0.025, (-0.14, 0.30, zh), M("#8791a3", 0.8), seg=24)
        hp.flush()
        RS.helipad(None, (-0.14, 0.30, zh + 0.025), 0.19)
        # spire + glowing crown
        gear.cyl(0.07, 0.10, (xc, yc, zt + 0.02), white, seg=12, r2=0.045)
        gear.cyl(0.03, 0.22, (xc, yc, zt + 0.12), steel, seg=8, r2=0.008)
        gear.flush()
        cb = Batch("crown_band")
        cb.box((x1 - x0 + 0.045, y1 - y0 + 0.045, 0.035), (xc, yc, zt - 0.11), M("#7ff0e6", 0.3, emit=2.5))
        cb.box((x1 - x0 + 0.045, y1 - y0 + 0.045, 0.035), (xc, yc, zt - 0.32), M("#7ff0e6", 0.3, emit=2.5))
        cb.flush()
        RS.sphere(0.022, (xc, yc, zt + 0.35), red, sub=1)
        hvac(gear, -0.40, 0.30, tops[0][4] + 0.02, 0.16, 0.11, 0.08, unit, fan)
        gear.flush()
    # ---- plaza dressing
    if form == 1:
        for yy in (-0.62, 0.62):
            potted_tree(px1 + 0.12, yy, Z0, 0.38, 0.12)
        lamp_post(px1 + 0.30, -0.34, h=0.42)
        lamp_post(px1 + 0.30, 0.34, h=0.42)
        car(px1 + 0.34, 0.66, Z0, "#e8edf3", 0.0)
        pole_flag(px1 + 0.18, -0.80, Z0, 0.9, "#17b5a6", facing=1)
    elif form == 2:
        for yy in (-0.70, 0.70):
            potted_tree(px1 + 0.12, yy, Z0, 0.40, 0.12)
        lamp_post(px1 + 0.32, -0.40, h=0.42)
        lamp_post(px1 + 0.32, 0.40, h=0.42)
        car(px1 + 0.36, 0.74, Z0, "#2f7fd0", 0.0)
        car(px1 + 0.36, -0.74, Z0, "#e8edf3", 0.0)
        pole_flag(px1 + 0.20, 0.84, Z0, 1.0, "#17b5a6", facing=-1)
    else:
        for yy in (-0.82, 0.82):
            potted_tree(px1 + 0.10, yy, Z0, 0.42, 0.13)
        lamp_post(px1 + 0.30, -0.40, h=0.45)
        lamp_post(px1 + 0.30, 0.40, h=0.45)
        car(px1 + 0.36, 0.76, Z0, "#2f7fd0", 0.0)
        car(px1 + 0.36, -0.76, Z0, "#17b5a6", 0.0)
        pole_flag(px1 + 0.20, -0.58, Z0, 1.0, "#17b5a6", facing=1)
        pole_flag(px1 + 0.20, 0.58, Z0, 1.0, "#2f7fd0", facing=-1)


def b_tower(form=1, pad=True):
    if pad:
        RS.build_pad()
    with shifted(*{1: (-0.10, 0), 2: (-0.12, 0), 3: (-0.14, 0)}[form]):
        _tower(form)


NEW_BUILDERS = {
    "library": b_library,
    "bank": b_bank,
    "hotel": b_hotel,
    "mall": b_mall,
    "factory": b_factory,
    "stadium": b_stadium,
    "tower": b_tower,
}
