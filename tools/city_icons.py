"""City Life sprites (Blender, Cycles): 3D icons in the style of the ui_* extras (chunky, glossy, soft shadow).

Jobs are appended to tools/stage_extras.py JOBS (render_stage.py --only extras [--extras ic_,pb_,pj_]):
  ic_{education,health,clean,happy,people,house,rent,alert}            256x256 indicator / HUD icons
  pb_{housing,garbage,outbreak,dropout,blackout}                        192x192 problem markers
  pj_{water,clinic,school,compost,park,recycling,vaccine,night,university,metro}   256x256 civic project icons
Primitives only (render_sprites / models_new / stage_extras helpers) + the park tree of Kenney Nature Kit (CC0).
"""
import math
import random

import bpy

import render_sprites as R
from render_sprites import M, box, cyl, cone, sphere, group, torus
import stage_core as C
import stage_extras as X
from stage_extras import G, rbox, lathe, poly_prism, star_fat, sparkle_mesh, glow, icon_lights, render_png

GOLD, GOLD_D, GOLD_L = X.GOLD, X.GOLD_D, X.GOLD_L


# --------------------------------------------------------------------------
# helpers
# --------------------------------------------------------------------------
def scene(res, samples, catcher=2.6, sky=0.9):
    sc = X.new_scene((res, res), samples, 2.0, sun=(25.0, 62.0, 3.3), sky=sky, angle=14.0)
    if catcher:
        R.shadow_catcher(catcher)
    return sc


def finish(sc, name, tmp, res, az=30, el=22, margin=0.08, target=(0, 0, 0.45), bevel=0.012, lights=(0, 0, 0.5)):
    icon_lights(lights)
    X.cam_icon(sc, az, el, (res, res), margin, target=target)
    return [(name, render_png(sc, name, tmp, bevel), res, res)]


def smooth_bevel(ob, w=0.05, seg=4, angle=40):
    for p in ob.data.polygons:
        p.use_smooth = True
    b = ob.modifiers.new("bev", "BEVEL")
    b.width = w
    b.segments = seg
    b.limit_method = "ANGLE"
    b.angle_limit = math.radians(angle)
    es = ob.modifiers.new("es", "EDGE_SPLIT")
    es.split_angle = math.radians(angle)
    return ob


def puffy(points, t, mat, pos=(0, 0, 0), rot=(90, 0, 90), bev=0.06, name="puffy"):
    """Flat polygon extruded t and bevelled round (heart, triangle, crescent ...); default faces +X (camera side)."""
    return smooth_bevel(poly_prism(points, t, mat, pos, rot, name=name), bev, 5)


def smooth(ob):
    for p in ob.data.polygons:
        p.use_smooth = True
    return ob


def ball(r, pos, mat, scale=(1, 1, 1), sub=3, name="ball"):
    return smooth(sphere(r, pos, mat, sub=sub, scale=scale, name=name))


def heart_pts(s=0.5, n=40):
    pts = []
    for k in range(n):
        t = 2 * math.pi * k / n
        x = 16 * math.sin(t) ** 3
        y = 13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t)
        pts.append((x / 17.0 * s, y / 17.0 * s))
    return pts


def mini_house(x, y, s, wall="#fdf3e0", roof="#e0453a", door="#8a5a33", z=0.0):
    """Chunky little house (front +X): body, gable roof, door, window, chimney."""
    g = group("mhouse", pos=(x, y, z), scale=s)
    rbox((0.62, 0.72, 0.46), (0, 0, 0.23), G(wall, 0.5, coat=0.2), bev=0.04, parent=g)
    rf = R.gable(0.84, 0.78, 0.34, (0, 0, 0.44), G(roof, 0.4, coat=0.3), rot=(0, 0, 90), parent=g, overhang=0.02)
    smooth_bevel(rf, 0.025, 2)
    rbox((0.03, 0.16, 0.26), (0.315, -0.12, 0.13), G(door, 0.5), bev=0.012, parent=g)
    sphere(0.016, (0.335, -0.07, 0.13), G(GOLD, 0.3, 0.9), sub=1, parent=g)
    rbox((0.03, 0.16, 0.14), (0.315, 0.17, 0.26), G("#8fd3f7", 0.1, emit=0.25), bev=0.01, parent=g)
    rbox((0.035, 0.18, 0.025), (0.318, 0.17, 0.26), G("#ffffff", 0.5), bev=0.006, parent=g)
    rbox((0.12, 0.12, 0.26), (-0.12, 0.2, 0.66), G("#b8472c", 0.6), bev=0.02, parent=g)
    return g


def coin(pos, r=0.16, t=0.05, rot=(0, 0, 0)):
    cyl(r, t, pos, G(GOLD, 0.22, 1.0), seg=36, rot=rot, center=True, name="coin")
    cyl(r * 0.78, t * 1.2, pos, G(GOLD_D, 0.3, 1.0), seg=36, rot=rot, center=True, name="coin_in")
    cyl(r * 0.7, t * 1.3, pos, G(GOLD, 0.22, 1.0), seg=36, rot=rot, center=True, name="coin_face")


def coin_stack(x, y, n, r=0.16, t=0.055, z0=0.0, seed=3):
    rng = random.Random(seed)
    for k in range(n):
        coin((x + rng.uniform(-0.012, 0.012), y + rng.uniform(-0.012, 0.012), z0 + t / 2 + k * t), r, t)


def key(pos, s=1.0, rot=(0, 0, 0)):
    g = group("key", pos=pos, rot=rot, scale=s)
    gold = G(GOLD, 0.22, 1.0)
    t = torus(0.13, 0.045, (0, 0, 0.5), gold, rot=(0, 90, 0), major=32, minor=12, name="keyring", parent=g)
    smooth(t)
    rbox((0.07, 0.07, 0.42), (0, 0, 0.17), gold, bev=0.02, parent=g)
    rbox((0.06, 0.12, 0.05), (0, 0.07, 0.0), gold, bev=0.015, parent=g)
    rbox((0.06, 0.09, 0.05), (0, 0.06, 0.1), gold, bev=0.015, parent=g)
    return g


# ==========================================================================
# ic_* (256)
# ==========================================================================
IC = 256
PB = 192


def job_ic_education(samples, tmp):
    sc = scene(IC, samples)
    navy, navy_d = G("#2b3f8f", 0.35, coat=0.4), G("#1e2c66", 0.45, coat=0.2)
    cyl(0.33, 0.30, (0, 0, 0.0), navy_d, seg=40, radius_top=0.37, name="skull")
    b = rbox((1.05, 1.05, 0.07), (0, 0, 0.33), navy, bev=0.025, rot=(0, 0, 45))
    sphere(0.06, (0, 0, 0.385), G(GOLD, 0.25, 0.9), sub=2)
    gold = G(GOLD, 0.3, 0.8)
    # cord from the button to the front corner, tassel hanging down
    rbox((0.66, 0.035, 0.025), (0.33 * 0.707 * 1.0, 0.0, 0.375), gold, bev=0.008, rot=(0, 0, 0))
    cyl(0.025, 0.24, (0.70, 0.0, 0.17), gold, seg=10)
    lathe([(0.0, -0.06), (0.05, -0.05), (0.075, 0.06), (0.04, 0.15), (0.0, 0.16)], 18, gold, pos=(0.70, 0, 0.0))
    return finish(sc, "ic_education", tmp, IC, az=30, el=24, target=(0, 0, 0.25))


def job_ic_health(samples, tmp):
    sc = scene(IC, samples, catcher=2.4)
    red = G("#ec2f3b", 0.25, coat=0.6)
    puffy(heart_pts(0.62), 0.30, red, pos=(0, 0, 0.62), bev=0.1)
    white = G("#ffffff", 0.35, coat=0.4)
    rbox((0.06, 0.40, 0.13), (0.2, 0, 0.66), white, bev=0.04)
    rbox((0.06, 0.13, 0.40), (0.2, 0, 0.66), white, bev=0.04)
    return finish(sc, "ic_health", tmp, IC, az=24, el=12, target=(0, 0, 0.6))


def job_ic_clean(samples, tmp):
    sc = scene(IC, samples)
    g = group("broom", pos=(0.0, 0.05, 0.0), rot=(-24, 0, 0))
    cyl(0.06, 1.05, (0, 0, 0.42), G("#c9843f", 0.4, coat=0.4), seg=16, parent=g)
    ball(0.075, (0, 0, 1.48), G("#d9402f", 0.3, coat=0.4)).parent = g
    rbox((0.22, 0.5, 0.12), (0, 0, 0.40), G("#d9402f", 0.3, coat=0.5), bev=0.04, parent=g)
    br = puffy([(-0.27, 0.0), (0.27, 0.0), (0.19, 0.36), (-0.19, 0.36)], 0.18, G("#f2c544", 0.55, coat=0.2),
               pos=(0, 0, 0.0), bev=0.03, name="bristles")
    br.parent = g
    for k in range(7):
        yy = -0.18 + k * 0.06
        box((0.19, 0.012, 0.28), (0.0, yy, 0.03), G("#d9a02a", 0.6), parent=g)
    for (p, sz, tw) in (((0.3, 0.36, 0.32), 0.2, 0), ((0.25, -0.36, 0.85), 0.15, 20), ((0.3, 0.4, 0.95), 0.11, 0)):
        sparkle_mesh(sz, sz * 0.2, 0.012, G("#7fd8ff", 0.4, emit=4.0), p, twist=tw)
    glow((0.3, 0.36, 0.32), 0.6, (0.6, 0.9, 1.0), 0.8, 2.0)
    return finish(sc, "ic_clean", tmp, IC, az=30, el=18, target=(0, 0, 0.55))


def job_ic_happy(samples, tmp):
    sc = scene(IC, samples, catcher=2.2)
    ball(0.5, (0, 0, 0.5), G("#ffcc1f", 0.25, coat=0.6), scale=(0.92, 1, 1))
    dark = G("#3a2a1a", 0.4, coat=0.3)
    for s in (-1, 1):
        ball(0.06, (0.45, s * 0.16, 0.62), dark, scale=(0.6, 0.9, 1.4), sub=2)
        ball(0.075, (0.40, s * 0.30, 0.42), G("#ff8fa0", 0.6), scale=(0.4, 1, 0.7), sub=2)
    n = 15
    for k in range(n):
        t = math.pi * (0.15 + 0.7 * k / (n - 1))
        y, z = -math.cos(t) * 0.22, 0.38 - math.sin(t) * 0.12
        x = math.sqrt(max(0.0, 0.5 ** 2 - y * y - (z - 0.5) ** 2)) * 0.92 + 0.005
        sphere(0.032, (x, y, z), dark, sub=2)
    return finish(sc, "ic_happy", tmp, IC, az=24, el=10, target=(0, 0, 0.5))


def person(x, y, h, col, s=1.0):
    m = G(col, 0.3, coat=0.5)
    lathe([(0.0, 0.0), (0.27, 0.0), (0.3, 0.05), (0.27, 0.28), (0.18, 0.46), (0.0, 0.5)], 36, m, pos=(x, y, 0.0))
    ball(0.17, (x, y, 0.66), G("#ffd2a8", 0.45, coat=0.2))
    hair = ball(0.175, (x - 0.02, y, 0.71), G(col if col != "#ff8a2a" else "#6a3a1f", 0.5), scale=(1, 1, 0.75))
    return hair


def job_ic_people(samples, tmp):
    sc = scene(IC, samples)
    g1 = group("p1", pos=(-0.15, -0.26, 0.0), scale=1.12)
    g2 = group("p2", pos=(0.12, 0.24, 0.0), scale=0.95)
    for (gg, col, hair) in ((g1, "#2f7fd0", "#3a2a1a"), (g2, "#ff8a2a", "#6a3a1f")):
        m = G(col, 0.3, coat=0.5)
        b = lathe([(0.0, 0.0), (0.27, 0.0), (0.3, 0.05), (0.27, 0.28), (0.18, 0.46), (0.0, 0.5)], 36, m)
        b.parent = gg
        h = ball(0.17, (0, 0, 0.66), G("#ffd2a8", 0.45, coat=0.2))
        h.parent = gg
        hh = ball(0.175, (-0.02, 0, 0.71), G(hair, 0.5), scale=(1, 1, 0.72))
        hh.parent = gg
        for s in (-1, 1):
            e = ball(0.02, (0.16, s * 0.06, 0.67), G("#2a1a10", 0.4), sub=1)
            e.parent = gg
    return finish(sc, "ic_people", tmp, IC, az=30, el=14, target=(0, 0, 0.45))


def job_ic_house(samples, tmp):
    sc = scene(IC, samples)
    mini_house(-0.12, -0.05, 1.05)
    key((0.42, 0.42, 0.02), 0.95, rot=(0, -18, 0))
    return finish(sc, "ic_house", tmp, IC, az=32, el=20, target=(0, 0, 0.42))


def job_ic_rent(samples, tmp):
    sc = scene(IC, samples)
    mini_house(-0.22, -0.18, 0.95, wall="#e8f1ff", roof="#2f7fd0")
    coin_stack(0.36, 0.30, 5, 0.17, 0.06, seed=4)
    coin((0.42, 0.0, 0.17), 0.17, 0.06, rot=(0, 90, -15))
    return finish(sc, "ic_rent", tmp, IC, az=32, el=20, target=(0, 0, 0.4))


def tri_pts(r):
    return [(r * math.cos(math.radians(a)), r * math.sin(math.radians(a))) for a in (90, 210, 330)]


def job_ic_alert(samples, tmp):
    sc = scene(IC, samples, catcher=2.2)
    puffy(tri_pts(0.62), 0.16, G("#ff6a2a", 0.3, coat=0.5), pos=(0, 0, 0.45), bev=0.09, name="tri_out")
    puffy(tri_pts(0.44), 0.2, G("#ffcf1c", 0.25, coat=0.5), pos=(0.02, 0, 0.42), bev=0.06, name="tri_in")
    dark = G("#2a2a30", 0.4)
    rbox((0.05, 0.08, 0.24), (0.13, 0, 0.48), dark, bev=0.03)
    ball(0.045, (0.13, 0, 0.30), dark, sub=2)
    return finish(sc, "ic_alert", tmp, IC, az=22, el=10, target=(0, 0, 0.42))


# ==========================================================================
# pb_* problem markers (192)
# ==========================================================================
def job_pb_housing(samples, tmp):
    sc = scene(PB, samples)
    fabric, fabric_d = G("#ff9f2a", 0.55, coat=0.2), G("#e07a12", 0.6)
    t = R.gable(1.0, 0.9, 0.62, (-0.15, 0, 0), fabric, rot=(0, 0, 0))
    smooth_bevel(t, 0.02, 2)
    R.gable(0.06, 0.42, 0.34, (0.36, 0, 0.0), G("#5a3a20", 0.8))       # dark door opening
    cyl(0.02, 0.75, (0.38, 0, 0.0), G("#8a5a33", 0.7), seg=8)
    cyl(0.02, 0.75, (-0.66, 0, 0.0), G("#8a5a33", 0.7), seg=8)
    # suitcase standing in front
    rbox((0.22, 0.42, 0.34), (0.45, 0.42, 0.17), G("#8a4a24", 0.4, coat=0.4), bev=0.04)
    for s in (-1, 1):
        rbox((0.235, 0.04, 0.35), (0.45, 0.42 + s * 0.12, 0.17), G("#f2b41f", 0.35, 0.6), bev=0.01)
    t2 = torus(0.07, 0.02, (0.45, 0.42, 0.36), G("#3a2a1a", 0.4), rot=(90, 0, 90), major=20, minor=8)
    smooth(t2)
    return finish(sc, "pb_housing", tmp, PB, az=30, el=20, target=(0, 0, 0.3))


def job_pb_garbage(samples, tmp):
    sc = scene(PB, samples)
    bag, bag2 = G("#3a4a5e", 0.3, coat=0.5), G("#2f6a3e", 0.3, coat=0.5)
    for (p, r, m) in (((-0.15, -0.2, 0.26), 0.3, bag), ((0.12, 0.22, 0.24), 0.27, bag2), ((0.05, -0.05, 0.52), 0.24, bag),
                      ((0.3, -0.32, 0.18), 0.19, bag2)):
        ball(r, p, m, scale=(1, 1, 0.9))
        ball(0.06, (p[0], p[1], p[2] + r * 0.88), m, sub=2)
        for s_ in (-1, 1):
            ball(0.05, (p[0], p[1] + s_ * 0.05, p[2] + r * 0.88 + 0.07), m, scale=(0.6, 1, 1.3), sub=2)
    cyl(0.1, 0.24, (0.45, 0.25, 0.1), G("#b8bcc4", 0.3, 0.7), seg=20, rot=(90, 0, 30), center=True)
    rbox((0.16, 0.2, 0.03), (0.5, -0.05, 0.015), G("#f4f1e8", 0.5), bev=0.01, rot=(0, 0, 30))
    for s_ in (-1, 1):                                       # banana peel
        rbox((0.06, 0.2, 0.03), (0.55, 0.0 + s_ * 0.07, 0.02), G("#ffd23a", 0.4), bev=0.012, rot=(0, 0, 30 + s_ * 35))
    for (x, y, z) in ((0.2, -0.3, 1.0), (-0.2, 0.15, 1.08), (0.35, 0.3, 0.86)):
        ball(0.05, (x, y, z), G("#1a1a1f", 0.4), sub=2)
        for s in (-1, 1):
            w = ball(0.05, (x - 0.02, y + s * 0.05, z + 0.04), G("#eaf4ff", 0.2, alpha=1.0), scale=(0.6, 1, 0.3), sub=1)
    return finish(sc, "pb_garbage", tmp, PB, az=30, el=20, target=(0, 0, 0.45))


def job_pb_outbreak(samples, tmp):
    sc = scene(PB, samples)
    g = group("thermo", pos=(-0.1, -0.22, 0.0), rot=(0, 18, 0))
    glass = G("#eef6ff", 0.15, coat=0.6)
    cyl(0.085, 0.95, (0, 0, 0.16), glass, seg=24, parent=g)
    ball(0.085, (0, 0, 1.11), glass).parent = g
    ball(0.15, (0, 0, 0.12), G("#e8202a", 0.2, coat=0.6)).parent = g
    cyl(0.04, 0.72, (0.03, 0, 0.2), G("#e8202a", 0.2, coat=0.5), seg=12, parent=g)
    for k in range(5):
        box((0.02, 0.06, 0.012), (0.08, 0, 0.4 + k * 0.13), G("#3a3a44", 0.5), center=True, parent=g)
    # germ: green ball with stubby spikes and angry eyes
    gx, gy, gz = 0.25, 0.32, 0.42
    gm = G("#5fcf3a", 0.3, coat=0.5)
    ball(0.27, (gx, gy, gz), gm)
    for k in range(14):
        a, b = 2 * math.pi * (k * 0.618 % 1.0), math.acos(1 - 2 * (k + 0.5) / 14)
        d = (math.sin(b) * math.cos(a), math.sin(b) * math.sin(a), math.cos(b))
        ball(0.06, (gx + d[0] * 0.33, gy + d[1] * 0.33, gz + d[2] * 0.33), G("#3fa82a", 0.35, coat=0.4), sub=2)
    for s in (-1, 1):
        ball(0.05, (gx + 0.23, gy + s * 0.09, gz + 0.06), G("#ffffff", 0.3), sub=2, scale=(0.5, 1, 1))
        ball(0.025, (gx + 0.26, gy + s * 0.08, gz + 0.05), G("#1a1a1f", 0.3), sub=1)
    return finish(sc, "pb_outbreak", tmp, PB, az=30, el=16, target=(0, 0, 0.55))


def job_pb_dropout(samples, tmp):
    sc = scene(PB, samples)
    wood, metal = G("#d9a066", 0.4, coat=0.4), G("#4a5060", 0.35, 0.6)
    rbox((0.6, 0.8, 0.05), (0.05, 0, 0.55), wood, bev=0.02)
    for (x, y) in ((-0.2, -0.33), (0.3, -0.33), (-0.2, 0.33), (0.3, 0.33)):
        cyl(0.025, 0.53, (x, y, 0.0), metal, seg=10)
    rbox((0.5, 0.7, 0.12), (0.05, 0, 0.46), G("#c28a4f", 0.5), bev=0.015)        # drawer box
    # empty chair pushed back
    rbox((0.34, 0.34, 0.04), (-0.55, 0.0, 0.32), wood, bev=0.015)
    rbox((0.04, 0.34, 0.3), (-0.72, 0.0, 0.52), wood, bev=0.015)
    for (x, y) in ((-0.68, -0.14), (-0.42, -0.14), (-0.68, 0.14), (-0.42, 0.14)):
        cyl(0.02, 0.31, (x, y, 0.0), metal, seg=8)
    # closed book on the desk
    rbox((0.30, 0.40, 0.08), (0.08, -0.05, 0.62), G("#2f6fd0", 0.35, coat=0.4), bev=0.02, rot=(0, 0, 12))
    rbox((0.27, 0.36, 0.06), (0.095, -0.05, 0.62), G("#fdf6e0", 0.7), bev=0.01, rot=(0, 0, 12))
    star_fat(0.06, 0.028, 0.01, 0.02, G(GOLD, 0.3, 0.9), pos=(0.08, -0.05, 0.705), rot=(0, 0, 12))
    return finish(sc, "pb_dropout", tmp, PB, az=30, el=24, target=(0, 0, 0.4))


def bulb(pos, glass, s=1.0):
    g = group("bulb", pos=pos, scale=s)
    b = lathe([(0.0, 0.32), (0.10, 0.33), (0.12, 0.42), (0.26, 0.58), (0.31, 0.75), (0.28, 0.92), (0.16, 1.03), (0.0, 1.06)],
              36, glass)
    b.parent = g
    metal = G("#c9ced6", 0.25, 0.9)
    for k in range(4):
        cyl(0.115 - k * 0.004, 0.05, (0, 0, 0.12 + k * 0.055), metal, seg=24, parent=g)
    cyl(0.07, 0.08, (0, 0, 0.05), G("#3a3a44", 0.5), seg=16, parent=g)
    for s_ in (-1, 1):
        cyl(0.012, 0.3, (0, s_ * 0.05, 0.36), G("#5a5a66", 0.5), seg=6, parent=g)
    t = torus(0.05, 0.012, (0, 0, 0.66), G("#5a5a66", 0.5), rot=(90, 0, 0), major=16, minor=6, parent=g)
    return g


def job_pb_blackout(samples, tmp):
    sc = scene(PB, samples)
    bulb((-0.12, -0.1, 0.0), G("#8e96a6", 0.2, coat=0.6), 0.95)
    # unplugged plug + cable
    rbox((0.24, 0.16, 0.14), (0.45, 0.35, 0.07), G("#2a2d34", 0.35, coat=0.3), bev=0.03)
    for s in (-1, 1):
        rbox((0.12, 0.02, 0.03), (0.6, 0.35 + s * 0.04, 0.09), G("#e6c24a", 0.3, 0.9), bev=0.006)
    for k in range(8):
        cyl(0.025, 0.12, (0.32 - k * 0.07, 0.35 - math.sin(k * 0.9) * 0.08, 0.025), G("#2a2d34", 0.4), seg=8,
            rot=(0, 90, -30 + 20 * math.cos(k)), center=True)
    sparkle_mesh(0.12, 0.03, 0.01, G("#ffcf1c", 0.4, emit=2.0), (0.62, 0.15, 0.32), twist=10)
    return finish(sc, "pb_blackout", tmp, PB, az=30, el=18, target=(0, 0, 0.5))


# ==========================================================================
# pj_* project icons (256)
# ==========================================================================
def drop_profile(h=0.9, r=0.34, n=16):
    """Teardrop (round bottom, pointed top) as a lathe profile."""
    pts = [(0.0, 0.0)]
    for k in range(1, n + 1):                       # lower hemisphere
        a = math.pi / 2 * k / n
        pts.append((r * math.sin(a), r - r * math.cos(a)))
    for k in range(1, n + 1):                       # taper to the tip
        t = k / n
        pts.append((r * math.cos(t * math.pi / 2) ** 1.25, r + (h - r) * t))
    pts[-1] = (0.0, h)
    return pts


def job_pj_water(samples, tmp):
    sc = scene(IC, samples)
    water = G("#2f9cf0", 0.12, coat=0.7, spec=0.8)
    lathe(drop_profile(0.95, 0.34), 40, water, pos=(0.18, 0.12, 0.0))
    metal = G("#c9ced6", 0.2, 0.9)
    # tap: wall pipe + spout + red handle wheel
    cyl(0.07, 0.6, (-0.55, -0.35, 0.9), metal, seg=20, rot=(0, 90, 0), center=True)
    cyl(0.07, 0.25, (-0.25, -0.35, 0.78), metal, seg=20)
    cyl(0.08, 0.06, (-0.25, -0.35, 0.74), metal, seg=20)
    cyl(0.05, 0.18, (-0.42, -0.35, 1.0), metal, seg=12)
    t = torus(0.12, 0.03, (-0.42, -0.35, 1.18), G("#e8202a", 0.3, coat=0.5), major=24, minor=8)
    smooth(t)
    ball(0.06, (-0.25, -0.35, 0.6), water, sub=2, scale=(1, 1, 1.3))
    return finish(sc, "pj_water", tmp, IC, az=30, el=16, target=(0, 0, 0.5))


def job_pj_clinic(samples, tmp):
    sc = scene(IC, samples)
    rbox((0.9, 1.1, 0.7), (0, 0, 0.35), G("#f8f8f6", 0.4, coat=0.3), bev=0.04)
    rbox((1.0, 1.2, 0.08), (0, 0, 0.74), G("#4fb6c4", 0.35, coat=0.4), bev=0.03)
    rbox((0.04, 0.3, 0.36), (0.45, -0.3, 0.18), G("#8fd3f7", 0.1, emit=0.2), bev=0.01)
    red = G("#ec2f3b", 0.3, coat=0.5)
    rbox((0.06, 0.42, 0.14), (0.47, 0.18, 0.45), red, bev=0.03)
    rbox((0.06, 0.14, 0.42), (0.47, 0.18, 0.45), red, bev=0.03)
    rbox((0.3, 0.1, 0.03), (0.0, 0.0, 0.79), red, bev=0.01)
    rbox((0.1, 0.3, 0.03), (0.0, 0.0, 0.79), red, bev=0.01)
    for x in (-0.25, 0.1):
        rbox((0.16, 0.04, 0.16), (x, 0.55, 0.42), G("#8fd3f7", 0.1, emit=0.2), bev=0.01)
    return finish(sc, "pj_clinic", tmp, IC, az=32, el=22, target=(0, 0, 0.4))


def job_pj_school(samples, tmp):
    sc = scene(IC, samples)
    red = G("#d0463a", 0.4, coat=0.3)
    rbox((1.0, 0.8, 0.52), (0, 0, 0.26), red, bev=0.035)
    rf = R.gable(1.14, 0.94, 0.38, (0, 0, 0.5), G("#4f5566", 0.4, coat=0.3))
    smooth_bevel(rf, 0.02, 2)
    R.gable(0.03, 0.74, 0.31, (0.555, 0, 0.51), red)
    white = G("#ffffff", 0.4)
    rbox((0.04, 0.24, 0.34), (0.505, 0, 0.17), white, bev=0.01)
    rbox((0.05, 0.18, 0.30), (0.51, 0, 0.15), G("#6f4325", 0.5), bev=0.01)
    cyl(0.07, 0.03, (0.575, 0, 0.62), white, seg=20, rot=(0, 90, 0), center=True)
    # belfry with a gold bell
    g = group("belfry", pos=(0.22, 0, 0.78))
    rbox((0.24, 0.24, 0.12), (0, 0, 0.06), white, bev=0.02, parent=g)
    for (px, py) in ((-0.09, -0.09), (0.09, -0.09), (0.09, 0.09), (-0.09, 0.09)):
        rbox((0.035, 0.035, 0.2), (px, py, 0.22), white, bev=0.008, parent=g)
    b = lathe([(0.0, 0.0), (0.09, 0.0), (0.075, 0.03), (0.05, 0.12), (0.0, 0.14)], 20, G(GOLD, 0.2, 1.0),
              pos=(0, 0, 0.13))
    b.parent = g
    R.pyramid(0.32, 0.32, 0.18, (0, 0, 0.32), G("#4f5566", 0.4, coat=0.3), parent=g)
    for x in (-0.3, 0.05):
        rbox((0.18, 0.04, 0.2), (x, 0.4, 0.28), white, bev=0.01)
        rbox((0.14, 0.045, 0.16), (x, 0.4, 0.28), G("#8fd3f7", 0.1, emit=0.2), bev=0.01)
    return finish(sc, "pj_school", tmp, IC, az=32, el=20, target=(0, 0, 0.5))


def job_pj_compost(samples, tmp):
    sc = scene(IC, samples)
    wood, wood_d = G("#b97a3f", 0.5, coat=0.2), G("#8a5a33", 0.6)
    for k in range(4):
        z = 0.06 + k * 0.15
        rbox((0.86, 0.1, 0.12), (0, 0.4, z), wood, bev=0.02)
        rbox((0.86, 0.1, 0.12), (0, -0.4, z), wood, bev=0.02)
        rbox((0.1, 0.9, 0.12), (0.4, 0, z), wood if k % 2 else wood_d, bev=0.02)
        rbox((0.1, 0.9, 0.12), (-0.4, 0, z), wood, bev=0.02)
    for (x, y) in ((0.4, 0.4), (0.4, -0.4), (-0.4, 0.4), (-0.4, -0.4)):
        rbox((0.12, 0.12, 0.66), (x, y, 0.33), wood_d, bev=0.02)
    ball(0.42, (0, 0, 0.42), G("#5a3a22", 0.9), scale=(1, 1, 0.55))
    # sprout
    cyl(0.025, 0.32, (0.0, 0.0, 0.6), G("#4aa83a", 0.5), seg=8)
    leaf = G("#5fd03a", 0.35, coat=0.4)
    for s in (-1, 1):
        lf = ball(0.14, (0.0, s * 0.13, 0.92), leaf, scale=(0.35, 1, 0.5), sub=2)
        lf.rotation_euler = (math.radians(-s * 25), 0, 0)
    for (x, y, c) in ((0.15, 0.2, "#e8892f"), (-0.18, -0.12, "#d9402f"), (0.2, -0.22, "#f2b41f")):
        ball(0.07, (x, y, 0.62), G(c, 0.5), sub=2, scale=(1, 1, 0.6))
    return finish(sc, "pj_compost", tmp, IC, az=32, el=22, target=(0, 0, 0.45))


def job_pj_park(samples, tmp):
    sc = scene(IC, samples)
    cyl(0.62, 0.06, (0, 0, 0.0), G("#6cc04a", 0.7), seg=48)
    cyl(0.08, 0.5, (-0.18, -0.12, 0.06), G("#8a5a33", 0.7), seg=12)
    ball(0.36, (-0.18, -0.12, 0.78), G("#4fbf4a", 0.4, coat=0.3), scale=(1, 1, 0.95))
    ball(0.24, (-0.02, -0.3, 0.66), G("#5fcf4a", 0.4, coat=0.3))
    ball(0.22, (-0.32, 0.08, 0.66), G("#43a83e", 0.4, coat=0.3))
    # bench
    g = group("bench", pos=(0.3, 0.22, 0.06), rot=(0, 0, 0))
    wood, metal = G("#d9402f", 0.4, coat=0.4), G("#3b3f48", 0.35, 0.5)
    for y in (-0.2, 0.2):
        rbox((0.16, 0.04, 0.14), (0, y, 0.07), metal, bev=0.01, parent=g)
    rbox((0.2, 0.5, 0.04), (0, 0, 0.16), wood, bev=0.012, parent=g)
    rbox((0.04, 0.5, 0.14), (-0.09, 0, 0.27), wood, bev=0.012, parent=g)
    for (x, y, c) in ((0.38, -0.3, "#ff7aa8"), (0.45, -0.18, "#ffd23a"), (0.3, -0.42, "#ffffff")):
        ball(0.05, (x, y, 0.1), G(c, 0.5), sub=2)
    return finish(sc, "pj_park", tmp, IC, az=32, el=24, target=(0, 0, 0.45))


def job_pj_recycling(samples, tmp):
    import city_models as CM
    sc = scene(IC, samples)
    green, green_d = G("#2fae4e", 0.35, coat=0.4), G("#23883d", 0.4, coat=0.3)
    rbox((0.7, 0.72, 0.82), (0, 0, 0.41), green, bev=0.05)
    rbox((0.8, 0.82, 0.1), (0, 0, 0.86), green_d, bev=0.04)
    rbox((0.1, 0.4, 0.06), (0.0, 0, 0.94), green_d, bev=0.02)
    for y in (-0.28, 0.28):
        cyl(0.08, 0.06, (0.25, y, 0.0), G("#2a2d34", 0.5), seg=16, rot=(90, 0, 0), center=True)
    CM.recycle_emblem((0.355, 0.0, 0.44), 0.26, "+X", disc="#ffffff", arrow="#2fae4e", depth=0.02)
    return finish(sc, "pj_recycling", tmp, IC, az=28, el=16, target=(0, 0, 0.48))


def job_pj_vaccine(samples, tmp):
    sc = scene(IC, samples)
    g = group("syringe", pos=(0.0, -0.05, 0.12), rot=(0, 0, 0))
    g.rotation_euler = (math.radians(-35), 0, 0)
    glass = G("#e8f4ff", 0.1, coat=0.7)
    cyl(0.12, 0.7, (0, 0, 0.2), glass, seg=28, parent=g)
    cyl(0.1, 0.5, (0, 0, 0.22), G("#2fb8e8", 0.2, coat=0.5), seg=24, parent=g)
    cyl(0.13, 0.03, (0, 0, 0.9), G("#ffffff", 0.4), seg=28, parent=g)
    rbox((0.42, 0.08, 0.04), (0, 0, 0.92), G("#ffffff", 0.4), bev=0.015, parent=g)
    cyl(0.03, 0.3, (0, 0, 0.94), G("#ffffff", 0.4), seg=12, parent=g)
    cyl(0.09, 0.04, (0, 0, 1.24), G("#2f7fd0", 0.3, coat=0.4), seg=24, parent=g)
    cyl(0.05, 0.08, (0, 0, 0.12), G("#c9ced6", 0.3, 0.8), seg=16, parent=g)
    cyl(0.012, 0.26, (0, 0, -0.14), G("#dfe4ea", 0.2, 0.9), seg=8, parent=g)
    for k in range(4):
        box((0.004, 0.06, 0.012), (0.12, 0, 0.32 + k * 0.1), G("#3a5a8a", 0.5), center=True, parent=g)
    # vial
    cyl(0.12, 0.3, (0.38, 0.38, 0.0), glass, seg=24)
    cyl(0.1, 0.22, (0.38, 0.38, 0.02), G("#7a5ae8", 0.2, coat=0.5), seg=24)
    cyl(0.1, 0.08, (0.38, 0.38, 0.3), G("#e8202a", 0.3, coat=0.5), seg=24)
    return finish(sc, "pj_vaccine", tmp, IC, az=30, el=18, target=(0, 0, 0.5))


def crescent_pts(r=0.5, n=22):
    """Crescent opening to the right: outer arc 50..310 deg, inner arc of a circle shifted right through both horns."""
    c = 0.35 * r
    hx, hy = r * math.cos(math.radians(50)), r * math.sin(math.radians(50))
    r2 = math.hypot(hx - c, hy)
    t1 = math.degrees(math.atan2(hy, hx - c))
    pts = [(r * math.cos(math.radians(a)), r * math.sin(math.radians(a))) for a in [50 + 260 * i / n for i in range(n + 1)]]
    for i in range(1, n):
        a = math.radians(360 - t1 - (360 - 2 * t1) * i / n)
        pts.append((c + r2 * math.cos(a), r2 * math.sin(a)))
    return pts


def job_pj_night(samples, tmp):
    sc = scene(IC, samples, catcher=2.6, sky=0.8)
    moon = G("#ffd23a", 0.25, coat=0.5, emit=0.25)
    m = puffy(crescent_pts(0.42), 0.14, moon, pos=(-0.1, 0.12, 0.92), bev=0.05, name="moon")
    m.rotation_euler = (math.radians(90), 0, math.radians(90 + 0))
    for (p, s) in (((0.0, -0.4, 1.12), 0.1), ((0.0, 0.5, 1.2), 0.07), ((0.0, -0.15, 1.35), 0.06)):
        star_fat(s, s * 0.45, 0.012, 0.035, G("#fff1a0", 0.3, emit=1.5), pos=p, rot=(90, 0, 90))
    # open book on a desk-lamp-free base
    cover = G("#6c3bc4", 0.35, coat=0.45)
    for s in (-1, 1):
        rbox((0.62, 0.46, 0.04), (0.08, s * 0.24, 0.12), cover, bev=0.015, rot=(s * 10, 0, 0))
        rbox((0.56, 0.42, 0.07), (0.08, s * 0.22, 0.17), G("#fdf6e0", 0.7), bev=0.012, rot=(s * 10, 0, 0))
    for k in range(3):
        for s in (-1, 1):
            box((0.4, 0.012, 0.006), (0.1 - 0.0, s * (0.12 + k * 0.08), 0.21 + (0.12 + k * 0.08) * 0.17), G("#b9b0a0", 0.7),
                rot=(s * 10, 0, 90), center=True)
    glow((-0.1, 0.12, 0.92), 0.9, (1.0, 0.85, 0.35), 0.7, 2.0)
    return finish(sc, "pj_night", tmp, IC, az=28, el=16, target=(0, 0, 0.62))


def job_pj_university(samples, tmp):
    sc = scene(IC, samples)
    stone, stone_d = G("#f3e6c4", 0.45, coat=0.2), G("#d9c49a", 0.5)
    blue = G("#2f5fd0", 0.35, coat=0.4)
    rbox((0.8, 1.2, 0.08), (0, 0, 0.04), stone_d, bev=0.02)
    rbox((0.72, 1.12, 0.06), (0.02, 0, 0.11), stone, bev=0.02)
    rbox((0.5, 1.0, 0.6), (-0.12, 0, 0.44), stone, bev=0.02)
    for y in (-0.39, -0.13, 0.13, 0.39):
        cyl(0.055, 0.56, (0.24, y, 0.14), stone, seg=18)
        cyl(0.075, 0.04, (0.24, y, 0.68), stone_d, seg=18)
    rbox((0.62, 1.12, 0.1), (0.02, 0, 0.75), stone_d, bev=0.02)
    rf = R.gable(0.66, 1.18, 0.28, (0.02, 0, 0.8), blue)
    smooth_bevel(rf, 0.015, 2)
    R.gable(0.03, 0.98, 0.22, (0.35, 0, 0.81), stone)
    # mortarboard floating over the pediment
    g = group("cap", pos=(0.0, 0, 1.22), rot=(0, -8, 0))
    navy = G("#2b3f8f", 0.35, coat=0.4)
    cyl(0.16, 0.12, (0, 0, -0.1), G("#1e2c66", 0.45), seg=24, radius_top=0.18, parent=g)
    rbox((0.5, 0.5, 0.04), (0, 0, 0.04), navy, bev=0.015, rot=(0, 0, 45), parent=g)
    sphere(0.03, (0, 0, 0.065), G(GOLD, 0.3, 0.9), sub=1, parent=g)
    cyl(0.015, 0.16, (0.33, 0.0, -0.1), G(GOLD, 0.3, 0.8), seg=8, parent=g)
    return finish(sc, "pj_university", tmp, IC, az=30, el=18, target=(0, 0, 0.6))


def job_pj_metro(samples, tmp):
    sc = scene(IC, samples)
    # rails + sleepers
    for k in range(6):
        rbox((0.12, 0.9, 0.04), (-0.75 + k * 0.32, 0, 0.02), G("#8a5a33", 0.7), bev=0.01)
    for y in (-0.28, 0.28):
        rbox((1.8, 0.05, 0.05), (0.0, y, 0.065), G("#b8bcc4", 0.25, 0.8), bev=0.01)
    body = G("#2f7fd0", 0.25, coat=0.6)
    g = group("train", pos=(-0.1, 0, 0.1))
    rbox((1.3, 0.72, 0.72), (0, 0, 0.42), body, bev=0.12, parent=g)
    rbox((1.32, 0.74, 0.1), (0, 0, 0.2), G("#ffffff", 0.3, coat=0.4), bev=0.03, parent=g)
    rbox((0.06, 0.56, 0.3), (0.64, 0, 0.56), G("#1f2a3a", 0.1, coat=0.8), bev=0.05, parent=g)
    for s in (-1, 1):
        ball(0.06, (0.65, s * 0.24, 0.26), G("#fff3b0", 0.2, emit=3.0), sub=2, scale=(0.5, 1, 1)).parent = g
        for x in (-0.4, -0.05, 0.3):
            rbox((0.22, 0.04, 0.22), (x, s * 0.36, 0.56), G("#a9dcf7", 0.1, emit=0.25), bev=0.03, parent=g)
    rbox((0.04, 0.3, 0.12), (0.66, 0, 0.8), G("#f5b81c", 0.3, coat=0.4), bev=0.03, parent=g)
    return finish(sc, "pj_metro", tmp, IC, az=36, el=20, target=(0, 0, 0.45))


# ==========================================================================
# Mayor Campaign markers (tools/stage_buildings.py, --only markers): mood faces, needs, advisor, budget
# ==========================================================================
FACE = [  # (face colour, brows, mouth, eyes)  0 furious .. 4 delighted
    ("#f24a34", "angry", "frown", "squint"),
    ("#ffa62e", "worried", "frown", "dot"),
    ("#ffcc1f", None, "flat", "dot"),
    ("#ffd21f", None, "smile", "dot"),
    ("#ffd21f", None, "grin", "happy"),
]


def face_point(y, z, r=0.5, sx=0.92, lift=0.006):
    """Point on the face sphere (centre (0, 0, 0.5), radius r, x scaled by sx) at lateral y / height z."""
    x = math.sqrt(max(0.0, r * r - y * y - (z - 0.5) ** 2)) * sx + lift
    return (x, y, z)


def arc_dots(y0, y1, zmid, sag, n, rad, mat):
    """Chain of spheres along a parabola from (y0, zmid) to (y1, zmid) sagging by `sag` in the middle (sag > 0 = smile)."""
    for k in range(n):
        t = k / (n - 1)
        y = y0 + (y1 - y0) * t
        z = zmid - sag * (1 - (2 * t - 1) ** 2)
        sphere(rad, face_point(y, z), mat, sub=2)


def job_ic_face(i):
    def fn(samples, tmp):
        sc = scene(IC, samples, catcher=2.2)
        col, brows, mouth, eyes = FACE[i]
        ball(0.5, (0, 0, 0.5), G(col, 0.25, coat=0.6), scale=(0.92, 1, 1))
        dark = G("#3a2a1a", 0.4, coat=0.3)
        # eyes
        for s in (-1, 1):
            if eyes == "dot":
                ball(0.06, face_point(s * 0.16, 0.6, lift=-0.01), dark, scale=(0.6, 0.9, 1.4), sub=2)
            elif eyes == "squint":
                ball(0.065, face_point(s * 0.16, 0.58, lift=-0.01), dark, scale=(0.6, 1.1, 0.8), sub=2)
            else:   # happy closed eyes: small upward arcs
                arc_dots(s * 0.16 - 0.07, s * 0.16 + 0.07, 0.6, -0.045, 7, 0.022, dark)
        # brows
        for s in (-1, 1):
            if brows == "angry":
                b = rbox((0.06, 0.2, 0.06), face_point(s * 0.15, 0.72, lift=0.0), dark, bev=0.025)
                b.rotation_euler = (math.radians(s * 30), 0, 0)
            elif brows == "worried":
                b = rbox((0.05, 0.16, 0.045), face_point(s * 0.17, 0.75, lift=0.0), dark, bev=0.018)
                b.rotation_euler = (math.radians(-s * 24), 0, 0)
        # mouth
        if mouth == "frown":
            arc_dots(-0.17, 0.17, 0.29, -0.09, 15, 0.034, dark)
        elif mouth == "flat":
            arc_dots(-0.15, 0.15, 0.33, 0.0, 13, 0.03, dark)
        elif mouth == "smile":
            arc_dots(-0.2, 0.2, 0.38, 0.11, 15, 0.032, dark)
        else:   # grin: open mouth (dark half disc) with a tongue and a row of teeth
            half = [(0.22 * math.cos(math.radians(a)), -0.17 * math.sin(math.radians(a))) for a in range(0, 181, 12)]
            puffy(half, 0.08, G("#5a1f1a", 0.45, coat=0.3), pos=(0.4, 0, 0.4), bev=0.025, name="mouth")
            puffy([(0.11 * math.cos(math.radians(a)), -0.06 * math.sin(math.radians(a)) - 0.08) for a in range(0, 181, 15)],
                  0.09, G("#ff6f7d", 0.5), pos=(0.41, 0, 0.4), bev=0.02, name="tongue")
            rbox((0.05, 0.34, 0.045), (0.445, 0, 0.385), G("#ffffff", 0.4), bev=0.015)
        # cheeks / tear / sweat
        if i >= 3:
            for s in (-1, 1):
                ball(0.075, face_point(s * 0.3, 0.42, lift=-0.025), G("#ff8fa0", 0.6), scale=(0.4, 1, 0.7), sub=2)
        if i == 1:
            lathe(drop_profile(0.2, 0.06), 24, G("#4fb6f0", 0.1, coat=0.7), pos=face_point(0.24, 0.42, lift=0.02))
        if i == 0:
            for s in (-1, 1):   # steam puffs
                for k in range(3):
                    ball(0.05 - k * 0.008, (0.05, s * (0.42 + k * 0.06), 0.95 + k * 0.07), G("#ffffff", 0.6), sub=2)
        if i == 4:
            for (p, sz) in (((0.25, 0.48, 0.95), 0.1), ((0.25, -0.5, 0.88), 0.07)):
                sparkle_mesh(sz, sz * 0.25, 0.012, G("#ffe27a", 0.4, emit=2.5), p, twist=10)
        return finish(sc, "ic_face_%d" % i, tmp, IC, az=24, el=10, target=(0, 0, 0.5))
    return fn


def job_ic_needs(samples, tmp):
    sc = scene(IC, samples)
    g = group("clip", pos=(0, 0, 0.62), rot=(0, -12, 0))
    rbox((0.06, 0.8, 1.04), (0, 0, 0), G("#b9773a", 0.45, coat=0.3), bev=0.04).parent = g
    rbox((0.07, 0.68, 0.86), (0.02, 0, -0.04), G("#fdf6e6", 0.6), bev=0.015).parent = g
    metal = G("#c9ced6", 0.2, 0.9)
    rbox((0.1, 0.36, 0.14), (0.02, 0, 0.5), metal, bev=0.03).parent = g
    t = torus(0.06, 0.018, (0.03, 0, 0.6), metal, rot=(0, 90, 0), major=20, minor=8)
    smooth(t)
    t.parent = g
    green, red, ink = G("#3aae4a", 0.35, coat=0.4), G("#e8402f", 0.35, coat=0.4), G("#9aa3b0", 0.6)
    for k, ok in enumerate((True, True, False)):
        z = 0.24 - k * 0.24
        rbox((0.02, 0.36, 0.045), (0.06, 0.1, z), ink, bev=0.01).parent = g
        if ok:   # check mark
            a = rbox((0.03, 0.06, 0.13), (0.07, -0.25, z - 0.02), green, bev=0.012)
            a.rotation_euler = (math.radians(40), 0, 0)
            a.parent = g
            b = rbox((0.03, 0.06, 0.2), (0.07, -0.19, z + 0.02), green, bev=0.012)
            b.rotation_euler = (math.radians(-35), 0, 0)
            b.parent = g
        else:    # open square (still to do)
            for (yy, zz, w, h) in ((-0.22, z + 0.07, 0.15, 0.03), (-0.22, z - 0.07, 0.15, 0.03),
                                   (-0.28, z, 0.03, 0.14), (-0.16, z, 0.03, 0.14)):
                rbox((0.03, w, h), (0.07, yy, zz), red, bev=0.01).parent = g
    return finish(sc, "ic_needs", tmp, IC, az=24, el=12, target=(0, 0, 0.6))


def job_ic_advisor(samples, tmp):
    sc = scene(IC, samples)
    # speech bubble (rounded slab with a tail) facing the camera, bulb in front of it
    white = G("#ffffff", 0.35, coat=0.5)
    g = group("bubble", pos=(-0.15, -0.12, 0.72), rot=(0, 0, 0))
    bub = rbox((0.14, 1.0, 0.72), (0, 0, 0), white, bev=0.2)
    bub.parent = g
    tail = puffy([(-0.08, 0.0), (0.16, 0.0), (-0.12, -0.24)], 0.12, white, pos=(0, 0.22, -0.32), bev=0.03,
                 name="tail")
    tail.parent = g
    for k in range(3):
        sphere(0.05, (0.08, -0.22 + k * 0.22, 0.0), G("#9aa3b0", 0.5), sub=2).parent = g
    glass = G("#ffcf1c", 0.15, coat=0.5, emit=0.7)
    b = bulb((0.32, 0.22, 0.02), glass, 0.86)
    glow((0.32, 0.22, 0.75), 0.9, (1.0, 0.85, 0.35), 0.8, 2.0)
    for (p, sz) in (((0.35, 0.6, 1.12), 0.08), ((0.35, -0.05, 1.18), 0.06)):
        sparkle_mesh(sz, sz * 0.25, 0.012, G("#ffe27a", 0.4, emit=2.0), p, twist=10)
    return finish(sc, "ic_advisor", tmp, IC, az=26, el=14, target=(0, 0, 0.62))


def job_ic_budget(samples, tmp):
    sc = scene(IC, samples)
    leather, leather_d = G("#d39a4e", 0.6, coat=0.15), G("#a8743a", 0.6)
    # pouch: lathe body + tied neck + frill
    lathe([(0.0, 0.0), (0.26, 0.02), (0.4, 0.14), (0.44, 0.32), (0.38, 0.52), (0.2, 0.66), (0.13, 0.7), (0.0, 0.7)],
          40, leather, pos=(-0.08, 0.0, 0.0))
    cyl(0.15, 0.08, (-0.08, 0.0, 0.66), leather_d, seg=24)
    t = torus(0.15, 0.03, (-0.08, 0.0, 0.7), G("#f5c542", 0.3, 0.8), major=24, minor=8)
    smooth(t)
    lathe([(0.0, 0.0), (0.13, 0.0), (0.22, 0.1), (0.2, 0.18), (0.0, 0.16)], 24, leather, pos=(-0.08, 0.0, 0.72))
    # big coin emblem on the front of the pouch
    coin((0.33, 0.0, 0.32), 0.16, 0.05, rot=(0, 90, 0))
    star_fat(0.08, 0.035, 0.012, 0.02, G(GOLD_L, 0.25, 0.9), pos=(0.365, 0.0, 0.32), rot=(0, 90, 0))
    # coins spilling out
    coin_stack(0.32, 0.42, 3, 0.13, 0.05, seed=2)
    coin((0.4, -0.38, 0.05), 0.13, 0.045, rot=(0, 0, 0))
    coin((0.46, 0.15, 0.1), 0.12, 0.045, rot=(40, 80, 0))
    return finish(sc, "ic_budget", tmp, IC, az=28, el=16, target=(0, 0, 0.42))


MARKER_JOBS = [("ic_face_%d" % i, job_ic_face(i)) for i in range(5)] + [
    ("ic_needs", job_ic_needs), ("ic_advisor", job_ic_advisor), ("ic_budget", job_ic_budget)]


JOBS = [
    ("ic_education", job_ic_education), ("ic_health", job_ic_health), ("ic_clean", job_ic_clean),
    ("ic_happy", job_ic_happy), ("ic_people", job_ic_people), ("ic_house", job_ic_house), ("ic_rent", job_ic_rent),
    ("ic_alert", job_ic_alert),
    ("pb_housing", job_pb_housing), ("pb_garbage", job_pb_garbage), ("pb_outbreak", job_pb_outbreak),
    ("pb_dropout", job_pb_dropout), ("pb_blackout", job_pb_blackout),
    ("pj_water", job_pj_water), ("pj_clinic", job_pj_clinic), ("pj_school", job_pj_school),
    ("pj_compost", job_pj_compost), ("pj_park", job_pj_park), ("pj_recycling", job_pj_recycling),
    ("pj_vaccine", job_pj_vaccine), ("pj_night", job_pj_night), ("pj_university", job_pj_university),
    ("pj_metro", job_pj_metro),
]
