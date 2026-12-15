"""Rework R5 ambient sprites (Blender python): boats for the harbour (city 4), turbine frames for the green valley (city 5).

Registered into tools/stage_extras.JOBS by tools/render_r5.py, rendered with
    --only extras --extras amb_boat,amb_turbine
Same format as the other amb_* sprites: isometric game camera, transparent WebP, 1 world unit = 181 px on the ground (the scale of
the world renders), no shadow plate.  Boats head to the screen RIGHT (mirror them in code for the other direction) and the sprite
centre is the waterline centre of the hull; turbine frames are the same turbine with the rotor turned 0 / 30 / 60 / 90 degrees
(the rotor has three blades, so four frames loop the turn), anchor = tower foot (see customers_r5.json).
"""
import math

import bpy

import render_sprites as R
import stage_core as C
import stage_extras as X
import r5_props as PR

PX_UNIT = 181.0193          # px per world unit on the ground
KZ = 156.7673               # px per world unit of height
HEAD_RIGHT = 135.0          # Blender Z rotation that turns the bow (+X) to the screen right


def _shot(name, res, tmp, prop, target, samples):
    sc = X.amb_scene(res, samples, sun_energy=4.2, sky=1.0)
    prop()
    C.aim_camera(sc.camera, R.AZIMUTH, R.ELEVATION, target)
    sc.camera.data.ortho_scale = res[0] / PX_UNIT
    return (name, X.render_png(sc, name, tmp, 0.008), res[0], res[1])


def job_boats(samples, tmp):
    out = []

    def fishing():
        g = PR.boat_fishing("#2f8fe0", "#f4f1e8", 1.0)
        g.rotation_euler[2] = math.radians(HEAD_RIGHT)

    def sail():
        g = PR.boat_sail("#f4f1e8", "#ffffff", 1.0)
        g.rotation_euler[2] = math.radians(HEAD_RIGHT - 40)

    def tug():
        g = PR.boat_tug("#d9402f", 1.0)
        g.rotation_euler[2] = math.radians(HEAD_RIGHT)
    out.append(_shot("amb_boat_0", (256, 192), tmp, fishing, (0, 0, 0.22), samples))
    out.append(_shot("amb_boat_1", (256, 288), tmp, sail, (0, 0, 0.5), samples))
    out.append(_shot("amb_boat_2", (256, 192), tmp, tug, (0, 0, 0.25), samples))
    return out


def job_turbine(samples, tmp):
    out = []
    zt = 1.35
    for i, rot in enumerate((0.0, 30.0, 60.0, 90.0)):
        def prop(rot=rot):
            g = PR.turbine_world(2.4, 1.1, rot, 0.8)
            g.rotation_euler[2] = math.radians(-20)
        out.append(_shot("amb_turbine_%d" % i, (448, 576), tmp, prop, (0, 0, zt), samples))
    return out


JOBS = [("amb_boat", job_boats), ("amb_turbine", job_turbine)]
ANCHORS = {"amb_boat_0": (128, 96), "amb_boat_1": (128, 144), "amb_boat_2": (128, 96),
           
           "amb_turbine_2": (224, 288 + 1.35 * KZ), "amb_turbine_3": (224, 288 + 1.35 * KZ)}


def install():
    for j in JOBS:
        if j[0] not in dict(X.JOBS):
            X.JOBS.append(j)
