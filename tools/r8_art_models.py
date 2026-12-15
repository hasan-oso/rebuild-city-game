"""R8 art gap fill (Blender python): the gas power plant of city 5 (type `gasplant`, before R8 it used the solar+wind `power` art).

Same conventions as tools/r5_models.py (S pad 1.5, top at LZ, +X = front).  Primitives only, original design.
Distinct silhouette: spherical gas tanks + striped chimneys + pipe rack (grey / red-white), a flare stack from level 2.
"""
import math

import render_sprites as R
from render_sprites import M, box, cyl, cone, sphere
from models_new import Batch, plate
import parcel_models as PM
import city_models as CM
import r5_models as R5

LZ = CM.LZ
PAD = PM.pad


def striped_stack(x, y, h, r=0.075):
    b = Batch("sstk", bev=0.0)
    n = 4
    for k in range(n):
        col = "#d9402f" if k % 2 == 0 else "#f1eee6"
        b.cyl(r - 0.008 * k, h / n, (x, y, LZ + 0.04 + k * h / n), M(col, 0.6), seg=16)
    b.cyl(r - 0.03, 0.03, (x, y, LZ + 0.04 + h), M("#3a3f47", 0.6), seg=16)
    b.flush()


def gas_sphere(x, y, r=0.17, col="#e9ecef"):
    b = Batch("gsp", bev=0.0)
    for sx, sy in ((-1, -1), (-1, 1), (1, -1), (1, 1)):   # legs
        b.cyl(0.015, r * 1.05, (x + sx * r * 0.6, y + sy * r * 0.6, LZ), M("#59616e", 0.5, 0.4), seg=8)
    b.flush()
    sphere(r, (x, y, LZ + r * 1.05 + r * 0.7), M(col, 0.35, 0.3), sub=3)
    belt = Batch("gbelt", bev=0.0)
    belt.cyl(r * 1.005, 0.02, (x, y, LZ + r * 1.05 + r * 0.7 - 0.01), M("#f2b41f", 0.5), seg=20)
    belt.flush()


def pipe_rack(x, y0, y1, h=0.16, col="#f2b41f"):
    b = Batch("pipes", bev=0.0)
    for k, off in enumerate((-0.03, 0.03)):
        b.box((0.02, y1 - y0, 0.025), (x + off, (y0 + y1) / 2, LZ + h + 0.025 * k), M(col if k == 0 else "#8d96a3", 0.45, 0.3))
    for y in (y0, (y0 + y1) / 2, y1):
        b.box((0.02, 0.02, h), (x, y, LZ), M("#59616e", 0.5, 0.4))
    b.flush()


def flare(x, y, h):
    b = Batch("flare", bev=0.0)
    b.cyl(0.018, h, (x, y, LZ), M("#8d96a3", 0.5, 0.4), seg=8)
    b.flush()
    sphere(0.045, (x, y, LZ + h + 0.04), M("#ff9a2e", 0.3, emit=4.0), sub=2)
    cone(0.04, 0.12, (x, y, LZ + h + 0.04), M("#ffd34a", 0.3, emit=3.0), seg=10)


def turbine_hall(x0, x1, y0, y1, h, col="#aeb6c2"):
    b = Batch("th", bev=0.012)
    cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
    b.box((x1 - x0, y1 - y0, h), (cx, cy, LZ), M(col, 0.55, 0.15))
    b.box((x1 - x0 + 0.04, y1 - y0 + 0.04, 0.035), (cx, cy, LZ + h), M("#59616e", 0.5, 0.3))
    b.flush()
    # glow window strip on the front
    w = Batch("thw", bev=0.006)
    plate(w, "+X", x1, cy, LZ + h * 0.55, (y1 - y0) * 0.7, 0.07, 0.02, M("#ffd98a", 0.2, emit=1.2))
    w.flush()


def b_gasplant(level, L=1.5):
    PAD(L, "#b9bcc2", "#7d818a", tiles=("#bfc2c8", "#b3b6bc", "#c6c9cf"), n=4)
    if level == 1:
        turbine_hall(-0.55, 0.05, -0.4, 0.2, 0.3)
        striped_stack(-0.4, 0.38, 0.62)
        gas_sphere(0.35, -0.3, 0.17)
        pipe_rack(0.15, -0.3, 0.3, 0.14)
        R5.UM_cab(0.5, 0.45)
        return
    if level == 2:
        turbine_hall(-0.6, 0.05, -0.5, 0.15, 0.36)
        turbine_hall(-0.45, 0.0, 0.2, 0.55, 0.24, "#9fa8b5")
        striped_stack(-0.48, 0.62, 0.74)
        striped_stack(-0.28, 0.62, 0.62, 0.065)
        gas_sphere(0.4, -0.4, 0.2)
        gas_sphere(0.4, 0.05, 0.17)
        pipe_rack(0.15, -0.4, 0.4, 0.16)
        flare(0.62, 0.6, 0.45)
        R5.UM_cab(0.2, 0.62)
        return
    turbine_hall(-0.66, 0.0, -0.62, 0.0, 0.42)
    turbine_hall(-0.66, -0.05, 0.1, 0.55, 0.3, "#9fa8b5")
    for k, x in enumerate((-0.58, -0.38, -0.18)):
        striped_stack(x, 0.68, 0.86 - 0.08 * k, 0.07)
    gas_sphere(0.45, -0.45, 0.22)
    gas_sphere(0.45, -0.02, 0.2)
    gas_sphere(0.45, 0.4, 0.17)
    pipe_rack(0.12, -0.5, 0.5, 0.18)
    pipe_rack(0.2, -0.5, 0.5, 0.12, "#d9402f")
    flare(0.12, 0.72, 0.62)
    R5.UM_cab(0.66, 0.68)
    R5.UM_cab(0.66, -0.7)


BUILDERS = {"gasplant": b_gasplant}
LEVELS = {"gasplant": 3}
SIZE = {}
