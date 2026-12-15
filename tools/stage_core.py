"""Shared helpers of the stage renderer (device, scene, camera, light, safe render, packer).

Entry point: render_stage.py.  Omranha stage renderer (Blender, background mode).

Renders, for stage 1..3, everything described in docs/visual-contract.md:
  assets/stages/stageN/bg.webp, p{lane}_r.webp, p{lane}_f{1,2,3}.webp, scene.json, layers.json
  assets/sprites/cust_*.webp + customers.json, ui_coin.webp, ui_cash.webp

    blender.exe --background --python tools/render_stage.py -- ^
        --models C:/Users/.../art-src --assets C:/.../game/assets --tmp C:/.../scratch ^
        [--stage 1,2,3] [--only bg,layers,people,ui] [--samples 48] [--lane 0] [--pyexe python.exe]

All numbers (frame, tile, camera shift ...) come from tools/scene_def.py.  Cycles runs on the GPU (OptiX, then
CUDA) and falls back to the CPU when a render fails (e.g. out of memory on the 4 GB card).  Blender writes
PNGs to --tmp; tools/pack_webp.py (Pillow, system python) crops/encodes them to WebP.
"""
import os
import sys
import json
import math
import time
import random
import argparse
import subprocess

TOOLS = os.path.dirname(os.path.abspath(__file__))
if TOOLS not in sys.path:
    sys.path.insert(0, TOOLS)

import bpy
from mathutils import Vector

import render_sprites as R
from render_sprites import *          # noqa: F401,F403  (M, box, cyl, import_model, SPRITES ...)
import scene_def as SD

try:
    import numpy as np
except Exception:  # pragma: no cover
    np = None

FW, FH = SD.FRAME_W, SD.FRAME_H
STATE = {"device": "CPU", "gpu_fail": 0, "timings": []}
ARGS = None      # set by render_stage.py (argparse namespace)


def log(*a):
    print("[stage]", *a, flush=True)


# --------------------------------------------------------------------------
# Device, scene, camera, light
# --------------------------------------------------------------------------
def setup_device(scene):
    """OptiX first, then CUDA, else CPU.  Returns the compute type in use."""
    prefs = bpy.context.preferences.addons["cycles"].preferences
    chosen = "CPU"
    if STATE["gpu_fail"] < 2 and not ARGS.cpu:
        for t in ("OPTIX", "CUDA"):
            try:
                prefs.compute_device_type = t
                devs = prefs.get_devices_for_type(t)
                gpus = [d for d in devs if d.type == t]
                if gpus:
                    for d in devs:
                        d.use = d.type == t
                    chosen = t
                    break
            except Exception as e:  # pragma: no cover
                log("device", t, "unavailable:", e)
    scene.cycles.device = "GPU" if chosen != "CPU" else "CPU"
    cy = scene.cycles
    try:
        # the OptiX denoiser needs ~15 us/px on this card; OpenImageDenoise on the GPU is 5x faster
        cy.denoiser = "OPENIMAGEDENOISE"
        cy.denoising_use_gpu = chosen != "CPU"
        cy.denoising_quality = STATE.get("denoise_quality", "BALANCED")
    except Exception:
        pass
    STATE["device"] = chosen
    return chosen


def set_cpu(scene):
    scene.cycles.device = "CPU"
    try:
        scene.cycles.denoiser = "OPENIMAGEDENOISE"
        scene.cycles.denoising_use_gpu = False
    except Exception:
        pass
    STATE["device"] = "CPU"


def make_camera(scene, ortho_scale, shift=(0.0, 0.0)):
    cd = bpy.data.cameras.new("cam")
    cd.type = "ORTHO"
    cd.sensor_fit = "HORIZONTAL"
    cd.ortho_scale = ortho_scale
    cd.shift_x, cd.shift_y = shift
    cd.clip_start = 1.0
    cd.clip_end = 600.0
    cam = bpy.data.objects.new("cam", cd)
    scene.collection.objects.link(cam)
    az, el, dist = math.radians(R.AZIMUTH), math.radians(R.ELEVATION), 150.0
    cam.location = (dist * math.cos(el) * math.cos(az), dist * math.cos(el) * math.sin(az), dist * math.sin(el))
    cam.rotation_euler = (math.radians(90.0 - R.ELEVATION), 0.0, math.radians(90.0 + R.AZIMUTH))
    scene.camera = cam
    return cam


SKY = (0.62, 0.78, 1.0)
SUN_COL = (1.0, 0.92, 0.78)


def stage_world(scene, strength=0.85):
    w = bpy.data.worlds.new("w")
    w.use_nodes = True
    bg = w.node_tree.nodes["Background"]
    bg.inputs["Color"].default_value = (*SKY, 1.0)
    bg.inputs["Strength"].default_value = strength
    scene.world = w


def add_bevels(scene, radius=0.012, skip_prefix=("ground", "gnd")):
    """Render-time bevel on every Principled material (soft highlights on all edges)."""
    for m in bpy.data.materials:
        if not m.use_nodes or m.name.startswith(skip_prefix):
            continue
        nt = m.node_tree
        b = next((n for n in nt.nodes if n.type == "BSDF_PRINCIPLED"), None)
        if b is None or b.inputs["Normal"].is_linked:
            continue
        bev = nt.nodes.new("ShaderNodeBevel")
        bev.inputs["Radius"].default_value = radius
        bev.samples = 4
        nt.links.new(bev.outputs["Normal"], b.inputs["Normal"])


def clear_content(scene):
    """Remove every object except the camera and the main sun, then purge orphaned data (keeps the
    Cycles device / kernels alive between renders - re-reading the factory settings costs seconds)."""
    for o in list(scene.objects):
        if o.type == "CAMERA" or o.name == "sun":
            continue
        bpy.data.objects.remove(o, do_unlink=True)
    for coll in (bpy.data.meshes, bpy.data.materials, bpy.data.images, bpy.data.curves, bpy.data.lights,
                 bpy.data.node_groups, bpy.data.actions):
        for d in list(coll):
            if d.users == 0 or (coll is bpy.data.lights and d.name != "sun" and not d.name.startswith("sun")):
                try:
                    coll.remove(d)
                except Exception:
                    pass
    R._MAT_CACHE.clear()
    R._IMG_CACHE.clear()
    del R.SOURCES[:]


def new_stage_scene(shift, res, samples, transparent, border=None, sun_energy=4.6, sky=0.85, ortho=None):
    """Scene with the shared stage camera (ortho 181 px/unit, optional `shift`) and light rig.
    The scene itself is created once and re-used (content cleared) for speed."""
    if not STATE.get("init"):
        scene = R.reset_scene()
        R.setup_render(scene, 512, samples)
        stage_world(scene, sky)
        make_camera(scene, SD.ORTHO_SCALE, shift)
        R.setup_sun(scene, energy=sun_energy)
        STATE["init"] = True
    else:
        scene = bpy.context.scene
        clear_content(scene)
    r = scene.render
    r.resolution_x, r.resolution_y = res
    r.resolution_percentage = 100
    r.film_transparent = transparent
    r.filter_size = 1.2
    c = scene.cycles
    c.samples = samples
    c.use_adaptive_sampling = True
    c.adaptive_threshold = 0.01
    c.sample_clamp_indirect = 4.0
    scene.world.node_tree.nodes["Background"].inputs["Strength"].default_value = sky
    sun = bpy.data.objects["sun"]
    sun.data.energy = sun_energy
    cam = scene.camera
    cam.data.sensor_fit = "HORIZONTAL"
    cam.data.ortho_scale = ortho or (SD.ORTHO_SCALE if res[0] == FW else res[0] / SD.PX_PER_UNIT)
    cam.data.shift_x, cam.data.shift_y = shift
    aim_camera(cam, R.AZIMUTH, R.ELEVATION)
    if border:
        x0, y0, x1, y1 = border     # frame px, top-left origin
        r.use_border = True
        r.use_crop_to_border = True
        r.border_min_x, r.border_max_x = x0 / res[0], x1 / res[0]
        r.border_min_y, r.border_max_y = 1 - y1 / res[1], 1 - y0 / res[1]
    else:
        r.use_border = False
        r.use_crop_to_border = False
    setup_device(scene)
    return scene


def render_safe(path, bevel=True):
    """Render with the GPU, retry once on the CPU when it fails or produces nothing."""
    scene = bpy.context.scene
    if bevel:
        add_bevels(scene)
    t0 = time.time()
    if os.path.exists(path):
        os.remove(path)
    scene.render.filepath = path
    ok = False
    try:
        res = bpy.ops.render.render(write_still=True)
        ok = "FINISHED" in res and os.path.exists(path)
    except Exception as e:
        log("render error:", str(e)[:200])
    used = STATE["device"]
    if not ok:
        STATE["gpu_fail"] += 1
        log("retrying on CPU (device was %s)" % used)
        set_cpu(scene)
        scene.cycles.samples = max(16, scene.cycles.samples // 2)
        bpy.ops.render.render(write_still=True)
        used = "CPU"
    dt = time.time() - t0
    STATE["timings"].append((os.path.basename(path), round(dt, 1), used))
    return dt


# --------------------------------------------------------------------------
# helpers shared by the layer renders
# --------------------------------------------------------------------------
def pad_border(anchor, up=720, down=210, half=380):
    ax, ay = anchor
    return (max(0, int(ax - half)), max(0, int(ay - up)), min(FW, int(ax + half)), min(FH, int(ay + down)))


def rotate_content(deg):
    """Rotate every top-level scene object (except camera/light/catcher) about the world Z axis."""
    g = group("content_rot", rot=(0, 0, deg))
    for o in list(bpy.context.scene.objects):
        if o is g or o.parent is not None or o.type in ("CAMERA", "LIGHT"):
            continue
        if o.is_shadow_catcher:
            continue
        o.parent = g
    bpy.context.view_layer.update()
    return g


def jobs_add(jobs, key, src, dst, **kw):
    d = {"key": key, "src": src, "dst": dst}
    d.update(kw)
    jobs.append(d)


def run_packer(jobs, tag):
    jf = os.path.join(ARGS.tmp, "jobs_%s.json" % tag)
    rf = os.path.join(ARGS.tmp, "results_%s.json" % tag)
    json.dump({"jobs": jobs}, open(jf, "w", encoding="utf-8"))
    cmd = [ARGS.pyexe, "-I", os.path.join(TOOLS, "pack_webp.py"), jf, rf]
    p = subprocess.run(cmd, capture_output=True, text=True)
    if p.returncode != 0:
        raise RuntimeError("pack_webp failed: " + p.stderr[-500:])
    log(p.stdout.strip())
    return json.load(open(rf, encoding="utf-8"))


def shift_for(px, py):
    """Camera shift that puts world (0,0,0) at frame pixel (px, py)  (same formula as scene_def.camera_shift)."""
    return ((SD.FRAME_W / 2 - px) / SD.FRAME_W, (py - SD.FRAME_H / 2) / SD.FRAME_W)


def aim_camera(cam, az, el, target=(0.0, 0.0, 0.0), dist=150.0):
    """Re-aim an orthographic camera (used for the non-isometric UI icons)."""
    a, e = math.radians(az), math.radians(el)
    d = Vector((math.cos(e) * math.cos(a), math.cos(e) * math.sin(a), math.sin(e)))
    cam.location = Vector(target) + d * dist
    cam.rotation_euler = (math.radians(90.0 - el), 0.0, math.radians(90.0 + az))
    bpy.context.view_layer.update()


# ==========================================================================
# verification marker
# ==========================================================================
def verify(stage):
    sc = new_stage_scene(SD.camera_shift(stage), (FW, FH), 1, True)
    box((0.12, 0.12, 0.002), (0, 0, 0), M("#ff0000", 0.5), center=False)
    out = os.path.join(ARGS.tmp, "marker_s%d.png" % stage)
    render_safe(out)
    img = bpy.data.images.load(out)
    w, h = img.size
    buf = np.empty(w * h * 4, dtype=np.float32)
    img.pixels.foreach_get(buf)
    buf = buf.reshape(h, w, 4)
    ys, xs = np.nonzero(buf[..., 3] > 0.5)
    cx, cy = xs.mean(), h - 1 - ys.mean()
    ox, oy = SD.origin(stage)
    log("marker stage %d: rendered centre (%.1f, %.1f) expected origin (%.1f, %.1f) -> error (%.1f, %.1f) px"
        % (stage, cx, cy, ox, oy, cx - ox, cy - oy))
    return cx - ox, cy - oy


