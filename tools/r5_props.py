"""Rework R5 world props (Blender python, bpy): ships, boats, cranes, lighthouse, sheds, container stacks, piers, turbines.

World units (1 unit = 1 tile = 181 px on the ground).  Every builder returns an Empty (`group`) whose origin is the
centre of the footprint at the BOTTOM of the prop; the bow / front / boom points along local +X.  Place with
`place(g, gx, gy, z, rot_deg, scale)` (grid coordinates; Blender X = gy, Y = gx).  Primitives only, original designs.
Used by tools/r5_worlds.py (backdrops), tools/r5_lanes.py (plot layers) and the ambient sprite jobs of render_r5.py.
"""
import math
import random

import bpy

import render_sprites as R
from render_sprites import M, box, cyl, cone, sphere, group

CONT = ["#e8892f", "#2f8fe0", "#4aa84a", "#d9402f", "#f2b41f", "#9b4fd0", "#35a7a0", "#f4f1e8"]


def place(g, gx, gy, z=0.0, rot=0.0, scale=1.0):
    g.location = (gy, gx, z)
    g.rotation_euler[2] = math.radians(rot)
    g.scale = (scale, scale, scale)
    return g


# --------------------------------------------------------------------------
# ships and boats (bow = +X)
# --------------------------------------------------------------------------
def ship_cargo(hull="#c8342f", length=3.0, seed=1, loaded=True):
    rng = random.Random(seed)
    g = group("ship_cargo")
    hm, white, dark = M(hull, 0.6), M("#f4f1e8", 0.5), M("#2b3342", 0.6)
    w = 0.95
    body = length - 0.7
    box((body, w, 0.36), (-0.35, 0, 0.0), hm, parent=g)
    box((body + 0.02, w + 0.02, 0.07), (-0.35, 0, 0.36), dark, parent=g)
    R.pyramid(0.8, w, 0.36, (length / 2 - 0.35 - 0.0 + 0.0, 0, 0.0), hm, top=(0.28, 0), parent=g)
    box((0.8, w - 0.1, 0.07), (length / 2 - 0.35, 0, 0.36), dark, parent=g)
    box((0.7, 0.86, 0.55), (-length / 2 + 0.55, 0, 0.43), white, parent=g)
    box((0.5, 0.78, 0.28), (-length / 2 + 0.55, 0, 0.98), white, parent=g)
    box((0.52, 0.8, 0.05), (-length / 2 + 0.55, 0, 1.26), dark, parent=g)
    cyl(0.09, 0.4, (-length / 2 + 0.4, 0, 0.98), M("#f2b41f", 0.6), seg=10, parent=g)
    if loaded:
        n = int((length - 1.7) / 0.5)
        for iy in range(n):
            for ix in (-1, 0, 1):
                for lv in range(rng.choice([1, 2, 2, 3])):
                    box((0.46, 0.27, 0.27), (-length / 2 + 1.25 + iy * 0.5, ix * 0.29, 0.43 + lv * 0.27),
                        M(rng.choice(CONT), 0.6), parent=g)
    return g


def boat_fishing(hull="#2f8fe0", cab="#f4f1e8", s=1.0):
    g = group("boat_fish", scale=s)
    box((0.9, 0.34, 0.12), (0, 0, 0.0), M(hull, 0.6), parent=g)
    box((0.92, 0.36, 0.03), (0, 0, 0.12), M("#f4f1e8", 0.6), parent=g)
    R.pyramid(0.3, 0.34, 0.12, (0.58, 0, 0.0), M(hull, 0.6), top=(0.1, 0), parent=g)
    box((0.3, 0.26, 0.2), (-0.15, 0, 0.15), M(cab, 0.5), parent=g)
    box((0.32, 0.28, 0.03), (-0.15, 0, 0.35), M("#d9402f", 0.5), parent=g)
    cyl(0.012, 0.5, (0.18, 0, 0.12), M("#59616e", 0.5), seg=6, parent=g)
    box((0.3, 0.012, 0.012), (0.18, 0, 0.5), M("#59616e", 0.5), rot=(0, 0, 20), parent=g)
    box((0.1, 0.1, 0.08), (-0.38, 0.0, 0.15), M("#e8892f", 0.6), parent=g)
    return g


def boat_sail(hull="#f4f1e8", sail="#ffffff", s=1.0):
    g = group("boat_sail", scale=s)
    box((0.95, 0.3, 0.1), (0, 0, 0.0), M(hull, 0.55), parent=g)
    box((0.97, 0.32, 0.025), (0, 0, 0.1), M("#2f6fd0", 0.55), parent=g)
    R.pyramid(0.3, 0.3, 0.1, (0.6, 0, 0.0), M(hull, 0.55), top=(0.1, 0), parent=g)
    cyl(0.014, 1.05, (0.05, 0, 0.1), M("#8a8f94", 0.5), seg=6, parent=g)
    # triangular sails as flattened pyramids
    R.pyramid(0.012, 0.55, 0.95, (0.0, 0, 0.14), M(sail, 0.7), top=(0.0, 0.0), parent=g)
    R.pyramid(0.012, 0.36, 0.7, (0.3, 0, 0.14), M("#ffd95a", 0.7), top=(0.0, 0.0), parent=g)
    return g


def boat_tug(hull="#d9402f", s=1.0):
    g = group("boat_tug", scale=s)
    box((0.8, 0.4, 0.14), (0, 0, 0.0), M(hull, 0.6), parent=g)
    box((0.82, 0.42, 0.03), (0, 0, 0.14), M("#2b3342", 0.6), parent=g)
    R.pyramid(0.25, 0.4, 0.14, (0.5, 0, 0.0), M(hull, 0.6), top=(0.08, 0), parent=g)
    box((0.34, 0.3, 0.22), (-0.08, 0, 0.17), M("#f4f1e8", 0.5), parent=g)
    box((0.3, 0.26, 0.14), (-0.08, 0, 0.39), M("#f4f1e8", 0.5), parent=g)
    box((0.32, 0.28, 0.03), (-0.08, 0, 0.53), M("#2b3342", 0.5), parent=g)
    cyl(0.05, 0.2, (-0.16, 0, 0.53), M("#f2b41f", 0.5), seg=10, parent=g)
    for yy in (-0.2, 0.2):
        sphere(0.04, (0.42, yy, 0.14), M("#22252b", 0.8), sub=1, parent=g)
    return g


def ferry(hull="#2f6fd0", s=1.0):
    g = group("ferry", scale=s)
    box((1.5, 0.5, 0.16), (0, 0, 0.0), M(hull, 0.6), parent=g)
    R.pyramid(0.4, 0.5, 0.16, (0.9, 0, 0.0), M(hull, 0.6), top=(0.12, 0), parent=g)
    box((1.4, 0.44, 0.18), (-0.02, 0, 0.16), M("#f4f1e8", 0.5), parent=g)
    box((1.42, 0.46, 0.02), (-0.02, 0, 0.34), M("#2b3342", 0.5), parent=g)
    box((1.0, 0.4, 0.16), (-0.1, 0, 0.36), M("#f4f1e8", 0.5), parent=g)
    box((0.7, 0.36, 0.12), (-0.12, 0, 0.52), M("#f4f1e8", 0.5), parent=g)
    box((0.72, 0.38, 0.025), (-0.12, 0, 0.64), M("#d9402f", 0.5), parent=g)
    for k in range(7):                   # window bands
        box((0.1, 0.46, 0.06), (-0.55 + k * 0.17, 0, 0.21), M("#8fd0ff", 0.15, emit=0.2), parent=g)
    cyl(0.05, 0.16, (-0.35, 0, 0.64), M("#d9402f", 0.5), seg=10, parent=g)
    return g


def boat_row(col="#e8892f", s=1.0):
    g = group("boat_row", scale=s)
    box((0.5, 0.2, 0.05), (0, 0, 0.0), M(col, 0.6), parent=g)
    R.pyramid(0.16, 0.2, 0.05, (0.31, 0, 0.0), M(col, 0.6), top=(0.04, 0), parent=g)
    box((0.1, 0.18, 0.015), (0, 0, 0.05), M("#c9a46a", 0.7), parent=g)
    return g


# --------------------------------------------------------------------------
# cranes, towers
# --------------------------------------------------------------------------
def crane_gantry(h=1.55, boom=2.0, col="#f2b41f", s=1.0):
    """Ship-to-shore container crane, boom over +X (the water)."""
    g = group("crane_sts", scale=s)
    m, dark, red = M(col, 0.5), M("#3a3f47", 0.55), M("#d9402f", 0.5)
    for sx in (-0.22, 0.34):
        for sy in (-0.45, 0.45):
            box((0.05, 0.05, h), (sx, sy, 0.0), m, parent=g)
    for sx in (-0.22, 0.34):
        box((0.05, 0.95, 0.05), (sx, 0, h * 0.55), m, parent=g)
        box((0.05, 0.95, 0.05), (sx, 0, h), m, parent=g)
    box((0.62, 0.05, 0.05), (0.06, -0.45, h * 0.55), m, parent=g)
    box((0.62, 0.05, 0.05), (0.06, 0.45, h * 0.55), m, parent=g)
    box((0.62, 0.9, 0.05), (0.06, 0, h + 0.05), dark, parent=g)
    box((boom + 0.4, 0.07, 0.07), (0.06 + (boom - 0.4) / 2 + 0.2, 0, h + 0.1), m, parent=g)
    box((0.9, 0.07, 0.07), (-0.4, 0, h + 0.1), m, parent=g)
    box((0.34, 0.2, 0.18), (-0.5, 0, h + 0.1), red, parent=g)
    # tie rods from the tower top to the boom tip
    box((boom * 0.9, 0.025, 0.025), (0.06 + boom * 0.45, 0.0, h + 0.4), dark, rot=(0, 0, 0), parent=g)
    box((0.04, 0.04, 0.32), (0.06 + boom * 0.9 - 0.05, 0, h + 0.1), dark, parent=g)
    box((0.04, 0.04, 0.3), (0.06, 0, h + 0.1), dark, parent=g)
    # trolley, spreader and a hanging container
    tx = 0.06 + boom * 0.7
    box((0.16, 0.12, 0.06), (tx, 0, h + 0.17), red, parent=g)
    box((0.012, 0.012, 0.5), (tx, 0, h - 0.4), dark, parent=g)
    box((0.3, 0.14, 0.12), (tx, 0, h - 0.52), M("#2f8fe0", 0.55), parent=g)
    return g


def crane_mobile(col="#f2b41f", s=1.0):
    """Mast crane on a base with a jib toward +X."""
    g = group("crane_mob", scale=s)
    m, dark = M(col, 0.5), M("#3a3f47", 0.55)
    box((0.34, 0.26, 0.1), (0, 0, 0), dark, parent=g)
    box((0.2, 0.2, 0.16), (0, 0, 0.1), M("#d9402f", 0.5), parent=g)
    box((0.05, 0.05, 0.75), (0.0, 0, 0.26), m, parent=g)
    box((1.1, 0.05, 0.05), (0.5, 0, 0.98), m, rot=(0, 0, 0), parent=g)
    box((0.5, 0.05, 0.05), (-0.2, 0, 0.98), m, parent=g)
    box((0.12, 0.1, 0.1), (-0.4, 0, 0.92), dark, parent=g)
    box((0.012, 0.012, 0.4), (0.9, 0, 0.6), dark, parent=g)
    box((0.1, 0.08, 0.06), (0.9, 0, 0.55), M("#2f8fe0", 0.55), parent=g)
    return g


def lighthouse_world(h=2.4, r0=0.3, r1=0.19, stripes=5):
    g = group("lighthouse")
    cyl(r0 + 0.35, 0.12, (0, 0, 0), M("#8a8f94", 0.9), seg=14, parent=g)
    cyl(r0 + 0.1, 0.1, (0, 0, 0.1), M("#c9c5bb", 0.85), seg=16, parent=g)
    for k in range(stripes):
        a, b = k / stripes, (k + 1) / stripes
        cyl(r0 + (r1 - r0) * a, h / stripes, (0, 0, 0.2 + h * a), M("#d9402f" if k % 2 == 0 else "#f6f3ea", 0.6), seg=16,
            radius_top=r0 + (r1 - r0) * b, parent=g)
    top = 0.2 + h
    cyl(r1 + 0.12, 0.05, (0, 0, top), M("#3a3f47", 0.6), seg=16, parent=g)
    cyl(r1 - 0.01, 0.3, (0, 0, top + 0.05), M("#bfe6ff", 0.1, emit=0.6), seg=12, parent=g)
    sphere(0.1, (0, 0, top + 0.2), M("#fff2b0", 0.2, emit=4.0), sub=2, parent=g)
    cyl(r1 + 0.12, 0.05, (0, 0, top + 0.35), M("#3a3f47", 0.6), seg=16, parent=g)
    cone(r1 + 0.13, 0.28, (0, 0, top + 0.4), M("#d9402f", 0.55), seg=16, parent=g)
    return g


def turbine_world(h=2.4, blade=1.1, rot=0.0, s=1.0, col="#f7f9fb"):
    """Wind turbine, rotor facing +X."""
    g = group("turb", scale=s)
    cyl(0.14, 0.1, (0, 0, 0), M("#cfd5db", 0.5), seg=14, parent=g)
    cyl(0.1, h, (0, 0, 0.08), M("#f4f6f8", 0.45), seg=14, radius_top=0.05, parent=g)
    box((0.34, 0.2, 0.18), (-0.06, 0, h + 0.05), M("#e9edf1", 0.45), parent=g)
    cyl(0.07, 0.12, (0.14, 0, h + 0.14), M("#d9402f", 0.5), seg=10, rot=(0, 90, 0), center=True, parent=g)
    hub = group("hub", pos=(0.2, 0, h + 0.14), rot=(rot, 0, 0))
    hub.parent = g
    for k in range(3):
        arm = group("arm", rot=(k * 120.0, 0, 0))
        arm.parent = hub
        box((0.03, 0.1, blade), (0, 0, 0.0), M(col, 0.4), parent=arm)
    return g


# --------------------------------------------------------------------------
# buildings and yard props
# --------------------------------------------------------------------------
def shed(w=1.4, d=0.9, h=0.5, wall="#c9a46a", roof="#5f7a96", doors=2, door="#d9402f", s=1.0):
    """Gabled warehouse shed, ridge along X, roll doors on the +X wall."""
    g = group("shed", scale=s)
    box((w, d, h), (0, 0, 0.0), M(wall, 0.65), parent=g)
    R.gable(w + 0.08, d + 0.08, 0.22, (0, 0, h), M(roof, 0.6), parent=g)
    for k in range(doors):
        yc = (k - (doors - 1) / 2) * (d / (doors + 0.2))
        box((0.03, d / (doors + 1.2), h * 0.62), (w / 2 + 0.01, yc, 0.0), M(door, 0.5), parent=g)
    for k in range(3):
        box((w * 0.12, 0.02, 0.07), (-w / 2 + (k + 0.7) * w / 3.3, d / 2 + 0.005, h * 0.7), M("#8fd0ff", 0.15, emit=0.2), parent=g)
    return g


def container_stack(nx=3, ny=2, lv=2, seed=1, ln=0.46, wd=0.2, ht=0.2):
    """Block of containers, long side along X; returns the group."""
    rng = random.Random(seed)
    g = group("cstack")
    for ix in range(nx):
        for iy in range(ny):
            for z in range(rng.randint(1, lv)):
                box((ln, wd, ht), (ix * (ln + 0.02) - nx * ln / 2, iy * (wd + 0.02) - ny * wd / 2, z * ht), M(rng.choice(CONT), 0.55),
                    parent=g)
    return g


def pier_wood(length=2.5, width=0.45, h=0.12, col="#b98a55", rail=True):
    """Wooden jetty running along +X from the origin, deck on piles; origin at the shore end centre."""
    g = group("pier")
    box((length, width, 0.04), (length / 2, 0, h - 0.04), M(col, 0.85), parent=g)
    n = int(length / 0.25)
    for k in range(n):
        box((0.02, width, 0.045), (0.12 + k * 0.25, 0, h - 0.04), M("#8a6538", 0.9), parent=g)
    for k in range(int(length / 0.5) + 1):
        for yy in (-width / 2 + 0.03, width / 2 - 0.03):
            cyl(0.03, h + 0.06, (k * 0.5 + 0.05, yy, -0.06), M("#6b4a2a", 0.9), seg=8, parent=g)
    if rail:
        for yy in (-width / 2, width / 2):
            box((length, 0.015, 0.012), (length / 2, yy, h + 0.07), M("#e8e4da", 0.7), parent=g)
    return g


def bollard_world(s=1.0):
    g = group("boll", scale=s)
    cyl(0.04, 0.09, (0, 0, 0), M("#2f3540", 0.5), seg=10, parent=g)
    cyl(0.055, 0.025, (0, 0, 0.09), M("#2f3540", 0.5), seg=10, parent=g)
    return g


def lamp_world(h=0.55, col="#2f3540"):
    g = group("lamp")
    cyl(0.015, h, (0, 0, 0), M(col, 0.5), seg=6, parent=g)
    sphere(0.05, (0, 0, h + 0.04), M("#fff2b0", 0.2, emit=2.5), sub=1, parent=g)
    return g


def solar_row(n=6, pw=0.3, pd=0.22, tilt=28.0, col="#1b3f9a"):
    g = group("solar")
    for k in range(n):
        box((pd, pw - 0.02, 0.02), (0, (k - (n - 1) / 2) * pw, 0.1), M(col, 0.12, 0.2, spec=0.9), rot=(0, -tilt, 0), parent=g)
        box((0.02, 0.02, 0.1), (-pd * 0.35, (k - (n - 1) / 2) * pw, 0.0), M("#9aa3ad", 0.5), parent=g)
    return g


def greenhouse(w=1.3, d=0.75, s=1.0, glass="#bfe9e0", frame="#f4f1e8"):
    """Glass house with ribs and green plant rows inside, ridge along X."""
    g = group("greenhouse", scale=s)
    box((w + 0.04, d + 0.04, 0.05), (0, 0, 0.0), M("#d9d5c6", 0.8), parent=g)
    gm = M(glass, 0.08, 0.0, emit=0.12, alpha=0.55, spec=0.9)
    box((w, d, 0.26), (0, 0, 0.05), gm, parent=g)
    R.gable(w, d, 0.2, (0, 0, 0.31), gm, parent=g)
    fm = M(frame, 0.6)
    for k in range(6):
        x = -w / 2 + k * w / 5
        box((0.02, d + 0.02, 0.02), (x, 0, 0.3), fm, parent=g)
        box((0.02, 0.02, 0.26), (x, d / 2, 0.05), fm, parent=g)
        box((0.02, 0.02, 0.26), (x, -d / 2, 0.05), fm, parent=g)
    box((w, 0.02, 0.02), (0, 0, 0.5), fm, parent=g)
    for yy in (-d * 0.28, 0.0, d * 0.28):
        box((w * 0.86, 0.12, 0.1), (0, yy, 0.05), M("#4aa84a", 0.9), parent=g)
        box((w * 0.7, 0.1, 0.03), (0, yy, 0.15), M("#e8402f", 0.8), parent=g)
    return g
