"""Omranha sprite renderer (Blender, background mode).

NOTE (visual v2): the tile / prop catalogue at the bottom of this file (g_*, tree_*, ...) and `main()` are the legacy
pipeline.  The current pipeline is tools/render_stage.py, which imports the helpers, the building builders and the
character builders defined here (do not rename them).

Renders a consistent set of isometric sprites from CC0 Kenney 3D models
(see ASSETS.md) into assets/sprites/*.png (+ manifest.json).

    blender.exe --background --python tools/render_sprites.py -- \
        --models C:/Users/.../art-src --out C:/.../game/assets/sprites \
        [--only b_bakery,rubble_] [--samples 32] [--list]

Camera / light are IDENTICAL for every sprite:
  * orthographic, azimuth 45 deg, elevation 30 deg (ground square -> 2:1 diamond)
  * world +Y = game axis gx (screen DOWN-RIGHT), world +X = game axis gy (screen DOWN-LEFT)
  * 135.76 px per world unit  (1x1 ground tile = 192 x 96 px diamond)
  * the world origin (centre of the footprint on the ground) is the canvas centre
  * one warm sun + low sky light, shadow catcher on a transparent background
Building fronts / doors face +X (screen down-left).
"""
import bpy
import bmesh
import sys
import os
import json
import math
import random
import argparse
from mathutils import Vector, Euler, Matrix

try:
    import numpy as np
except Exception:  # pragma: no cover
    np = None

# --------------------------------------------------------------------------
# Constants
# --------------------------------------------------------------------------
TILE_W = 192
TILE_H = 96
PPU = TILE_W / math.sqrt(2.0)          # 135.7645 px per world unit
CANVAS = {"building": 768, "prop": 384, "ground": 192, "char": 240}
AZIMUTH = 45.0
ELEVATION = 30.0

PACKS = {
    "city-kit-suburban": ("city-kit-suburban", "Models/GLB format"),
    "city-kit-commercial": ("city-kit-commercial", "Models/GLB format"),
    "city-kit-industrial": ("city-kit-industrial", "Models/GLB format"),
    "city-kit-roads": ("city-kit-roads", "Models/GLB format"),
    "nature-kit": ("nature-kit", "Models/GLTF format"),
    "blocky-characters": ("blocky-characters", "Models/GLB format"),
}

# set from command line
CFG = {
    "models": r"%USERPROFILE%\art-src",
    "out": r"%USERPROFILE%\game\assets\sprites",
    "samples": 32,
    "only": [],
}

SOURCES = []          # models used by the sprite currently being built
_MAT_CACHE = {}
_IMG_CACHE = {}


def log(*a):
    print("[sprites]", *a, flush=True)


# --------------------------------------------------------------------------
# Colour helpers
# --------------------------------------------------------------------------
def srgb_to_lin(c):
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


def hexcol(h, a=1.0):
    h = h.lstrip("#")
    r, g, b = (int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4))
    return (srgb_to_lin(r), srgb_to_lin(g), srgb_to_lin(b), a)


def M(hexstr, rough=0.7, metal=0.0, emit=0.0, alpha=1.0, spec=0.35):
    """Cached flat-colour principled material."""
    key = (hexstr, rough, metal, emit, alpha, spec)
    if key in _MAT_CACHE:
        return _MAT_CACHE[key]
    m = bpy.data.materials.new("m_" + hexstr)
    m.use_nodes = True
    bsdf = m.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = hexcol(hexstr)
    bsdf.inputs["Roughness"].default_value = rough
    bsdf.inputs["Metallic"].default_value = metal
    if "Specular IOR Level" in bsdf.inputs:
        bsdf.inputs["Specular IOR Level"].default_value = spec
    if emit > 0:
        bsdf.inputs["Emission Color"].default_value = hexcol(hexstr)
        bsdf.inputs["Emission Strength"].default_value = emit
    if alpha < 1.0:
        bsdf.inputs["Alpha"].default_value = alpha
    _MAT_CACHE[key] = m
    return m


# --------------------------------------------------------------------------
# Scene / render setup
# --------------------------------------------------------------------------
def reset_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    _MAT_CACHE.clear()
    _IMG_CACHE.clear()
    del SOURCES[:]
    return bpy.context.scene


def setup_world(scene, strength=0.55):
    w = bpy.data.worlds.new("w")
    w.use_nodes = True
    bg = w.node_tree.nodes["Background"]
    bg.inputs["Color"].default_value = (0.70, 0.80, 1.0, 1.0)
    bg.inputs["Strength"].default_value = strength
    scene.world = w


def setup_camera(scene, canvas):
    cd = bpy.data.cameras.new("cam")
    cd.type = "ORTHO"
    cd.ortho_scale = canvas / PPU
    cd.clip_start = 1.0
    cd.clip_end = 200.0
    cam = bpy.data.objects.new("cam", cd)
    scene.collection.objects.link(cam)
    az, el, dist = math.radians(AZIMUTH), math.radians(ELEVATION), 40.0
    cam.location = (dist * math.cos(el) * math.cos(az),
                    dist * math.cos(el) * math.sin(az),
                    dist * math.sin(el))
    cam.rotation_euler = (math.radians(90.0 - ELEVATION), 0.0, math.radians(90.0 + AZIMUTH))
    scene.camera = cam
    return cam


SUN_AZ = 20.0      # degrees from world +X towards +Y (light comes from the front-left)
SUN_EL = 52.0


def setup_sun(scene, energy=4.2, az=None, el=None):
    az = math.radians(SUN_AZ if az is None else az)
    el = math.radians(SUN_EL if el is None else el)
    ld = bpy.data.lights.new("sun", "SUN")
    ld.energy = energy
    ld.color = (1.0, 0.93, 0.80)
    ld.angle = math.radians(5.0)
    lo = bpy.data.objects.new("sun", ld)
    scene.collection.objects.link(lo)
    d = Vector((math.cos(el) * math.cos(az), math.cos(el) * math.sin(az), math.sin(el)))
    lo.rotation_euler = d.to_track_quat("Z", "Y").to_euler()
    lo.location = d * 30
    return lo


def setup_render(scene, canvas, samples):
    r = scene.render
    r.engine = "CYCLES"
    r.resolution_x = r.resolution_y = canvas
    r.resolution_percentage = 100
    r.film_transparent = True
    r.image_settings.file_format = "PNG"
    r.image_settings.color_mode = "RGBA"
    r.image_settings.color_depth = "8"
    r.image_settings.compression = 100
    r.filter_size = 1.0
    c = scene.cycles
    c.device = "CPU"
    c.samples = samples
    c.use_denoising = True
    try:
        c.denoiser = "OPENIMAGEDENOISE"
    except Exception:
        pass
    c.max_bounces = 4
    c.diffuse_bounces = 3
    c.glossy_bounces = 2
    c.transmission_bounces = 2
    c.sample_clamp_indirect = 3.0
    c.use_adaptive_sampling = True
    scene.view_settings.view_transform = "Standard"
    scene.view_settings.look = "None"
    scene.view_settings.exposure = 0.0
    scene.display_settings.display_device = "sRGB"


def shadow_catcher(size=3.0):
    me = bpy.data.meshes.new("catcher")
    h = size / 2
    me.from_pydata([(-h, -h, 0), (h, -h, 0), (h, h, 0), (-h, h, 0)], [], [(0, 1, 2, 3)])
    ob = bpy.data.objects.new("catcher", me)
    bpy.context.scene.collection.objects.link(ob)
    ob.is_shadow_catcher = True
    return ob


def new_scene(canvas, samples=None, sun=True, world=0.55):
    scene = reset_scene()
    setup_render(scene, canvas, samples or CFG["samples"])
    setup_world(scene, world)
    setup_camera(scene, canvas)
    if sun:
        setup_sun(scene)
    return scene


def render_to(path):
    scene = bpy.context.scene
    scene.render.filepath = path
    bpy.ops.render.render(write_still=True)


# --------------------------------------------------------------------------
# Primitive builders (flat shaded, base-anchored)
# --------------------------------------------------------------------------
def _finish(name, bm, mat, pos, rot, parent=None):
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    for p in me.polygons:
        p.use_smooth = False
    ob = bpy.data.objects.new(name, me)
    if mat is not None:
        ob.data.materials.append(mat)
    bpy.context.scene.collection.objects.link(ob)
    ob.location = pos
    ob.rotation_euler = Euler([math.radians(a) for a in rot], "XYZ")
    if parent is not None:
        ob.parent = parent
    return ob


def box(size, pos=(0, 0, 0), mat=None, rot=(0, 0, 0), center=False, name="box", parent=None):
    """size=(x,y,z). pos = bottom centre (or centre when center=True)."""
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    for v in bm.verts:
        v.co.x *= size[0]
        v.co.y *= size[1]
        v.co.z *= size[2]
        if not center:
            v.co.z += size[2] / 2
    return _finish(name, bm, mat, pos, rot, parent)


def cyl(radius, height, pos=(0, 0, 0), mat=None, seg=12, radius_top=None, rot=(0, 0, 0),
        center=False, name="cyl", parent=None):
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=seg,
                          radius1=radius, radius2=radius if radius_top is None else radius_top,
                          depth=height)
    if not center:
        for v in bm.verts:
            v.co.z += height / 2
    return _finish(name, bm, mat, pos, rot, parent)


def cone(radius, height, pos=(0, 0, 0), mat=None, seg=8, rot=(0, 0, 0), name="cone", parent=None):
    return cyl(radius, height, pos, mat, seg=seg, radius_top=0.0, rot=rot, name=name, parent=parent)


def sphere(radius, pos=(0, 0, 0), mat=None, sub=2, scale=(1, 1, 1), name="sph", parent=None):
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=sub, radius=radius)
    for v in bm.verts:
        v.co.x *= scale[0]
        v.co.y *= scale[1]
        v.co.z *= scale[2]
    return _finish(name, bm, mat, pos, (0, 0, 0), parent)


def pyramid(w, d, h, pos=(0, 0, 0), mat=None, rot=(0, 0, 0), top=(0.0, 0.0), name="pyr", parent=None):
    """Four sided roof, base-anchored, apex offset by `top` (x, y)."""
    hw, hd = w / 2, d / 2
    bm = bmesh.new()
    v = [bm.verts.new(c) for c in [(-hw, -hd, 0), (hw, -hd, 0), (hw, hd, 0), (-hw, hd, 0), (top[0], top[1], h)]]
    bm.faces.new((v[0], v[3], v[2], v[1]))
    for i in range(4):
        bm.faces.new((v[i], v[(i + 1) % 4], v[4]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return _finish(name, bm, mat, pos, rot, parent)


def gable(w, d, h, pos=(0, 0, 0), mat=None, rot=(0, 0, 0), name="gable", parent=None, overhang=0.0):
    """Gable roof prism, ridge along local X, base anchored. w along ridge."""
    hw, hd = w / 2 + overhang, d / 2 + overhang
    bm = bmesh.new()
    a = bm.verts.new((-hw, -hd, 0))
    b = bm.verts.new((hw, -hd, 0))
    c = bm.verts.new((hw, hd, 0))
    e = bm.verts.new((-hw, hd, 0))
    r1 = bm.verts.new((-hw, 0, h))
    r2 = bm.verts.new((hw, 0, h))
    bm.faces.new((a, e, c, b))
    bm.faces.new((a, b, r2, r1))
    bm.faces.new((c, e, r1, r2))
    bm.faces.new((a, r1, e))
    bm.faces.new((b, c, r2))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return _finish(name, bm, mat, pos, rot, parent)


def disc(radius, pos=(0, 0, 0), mat=None, seg=24, thick=0.01, name="disc", parent=None):
    return cyl(radius, thick, pos, mat, seg=seg, name=name, parent=parent)


def group(name="grp", pos=(0, 0, 0), rot=(0, 0, 0), scale=1.0):
    e = bpy.data.objects.new(name, None)
    bpy.context.scene.collection.objects.link(e)
    e.location = pos
    e.rotation_euler = Euler([math.radians(a) for a in rot], "XYZ")
    e.scale = (scale, scale, scale)
    return e


def hierarchy(root):
    out = [root]
    for c in root.children:
        out.extend(hierarchy(c))
    return out


# --------------------------------------------------------------------------
# GLB import + recolour
# --------------------------------------------------------------------------
def model_path(pack, name):
    folder, sub = PACKS[pack]
    base = os.path.join(CFG["models"], folder, *sub.split("/"))
    for ext in (".glb", ".gltf"):
        p = os.path.join(base, name + ext)
        if os.path.exists(p):
            return p
    raise FileNotFoundError("model not found: %s/%s" % (pack, name))


def rgb2hsv_np(rgb):
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    mx = np.max(rgb, axis=-1)
    mn = np.min(rgb, axis=-1)
    d = mx - mn
    h = np.zeros_like(mx)
    nz = d > 1e-6
    rc = np.where(nz, (mx - r) / np.where(nz, d, 1), 0)
    gc = np.where(nz, (mx - g) / np.where(nz, d, 1), 0)
    bc = np.where(nz, (mx - b) / np.where(nz, d, 1), 0)
    h = np.where(mx == r, bc - gc, np.where(mx == g, 2.0 + rc - bc, 4.0 + gc - rc))
    h = (h / 6.0) % 1.0
    h = np.where(nz, h, 0.0)
    s = np.where(mx > 1e-6, d / np.where(mx > 1e-6, mx, 1), 0.0)
    return np.stack([h, s, mx], axis=-1)


def hsv2rgb_np(hsv):
    h, s, v = hsv[..., 0], hsv[..., 1], hsv[..., 2]
    i = np.floor(h * 6.0).astype(int) % 6
    f = h * 6.0 - np.floor(h * 6.0)
    p = v * (1 - s)
    q = v * (1 - f * s)
    t = v * (1 - (1 - f) * s)
    r = np.choose(i, [v, q, p, p, t, v])
    g = np.choose(i, [t, v, v, q, p, p])
    b = np.choose(i, [p, p, t, v, v, q])
    return np.stack([r, g, b], axis=-1)


def recolor_image(img, rules):
    """rules: list of dicts.  match keys: hue=(lo,hi) cyclic, sat=(lo,hi), val=(lo,hi)
    action keys: hue (set), dh (shift), s (multiply), v (multiply), s_set, v_set, rgb (hex, set colour keeping value)
    First matching rule wins."""
    w, h = img.size
    px = np.empty(w * h * 4, dtype=np.float32)
    img.pixels.foreach_get(px)
    px = px.reshape(h, w, 4)
    rgb = px[..., :3].copy()
    # pixels are linear in the buffer for sRGB images; work in display-ish space for hue logic
    # byte images expose their (sRGB encoded) bytes / 255 directly; float images are linear
    if img.is_float:
        srgb = np.where(rgb <= 0.0031308, rgb * 12.92, 1.055 * np.power(np.clip(rgb, 1e-8, None), 1 / 2.4) - 0.055)
    else:
        srgb = rgb
    hsv = rgb2hsv_np(srgb)
    out = hsv.copy()
    done = np.zeros(hsv.shape[:2], dtype=bool)
    for rule in rules:
        m = ~done
        if "hue" in rule:
            lo, hi = rule["hue"]
            hh = hsv[..., 0]
            m &= ((hh >= lo) & (hh <= hi)) if lo <= hi else ((hh >= lo) | (hh <= hi))
        if "sat" in rule:
            m &= (hsv[..., 1] >= rule["sat"][0]) & (hsv[..., 1] <= rule["sat"][1])
        if "val" in rule:
            m &= (hsv[..., 2] >= rule["val"][0]) & (hsv[..., 2] <= rule["val"][1])
        if not m.any():
            continue
        sel = out[m]
        if "hue" in rule and False:
            pass
        if "set_hue" in rule:
            sel[:, 0] = rule["set_hue"]
        if "dh" in rule:
            sel[:, 0] = (sel[:, 0] + rule["dh"]) % 1.0
        if "s" in rule:
            sel[:, 1] = np.clip(sel[:, 1] * rule["s"], 0, 1)
        if "s_set" in rule:
            sel[:, 1] = rule["s_set"]
        if "v" in rule:
            sel[:, 2] = np.clip(sel[:, 2] * rule["v"], 0, 1)
        if "v_set" in rule:
            sel[:, 2] = rule["v_set"]
        if "rgb" in rule:
            c = [int(rule["rgb"].lstrip("#")[i:i + 2], 16) / 255.0 for i in (0, 2, 4)]
            ch = rgb2hsv_np(np.array([[c]], dtype=np.float32))[0, 0]
            sel[:, 0] = ch[0]
            sel[:, 1] = np.clip(ch[1] * rule.get("sat_k", 1.0), 0, 1)
            sel[:, 2] = np.clip(sel[:, 2] * ch[2] / max(rule.get("ref_v", 1.0), 1e-3), 0, 1)
        out[m] = sel
        done |= m
    res = hsv2rgb_np(out)
    if img.is_float:
        res = np.where(res <= 0.04045, res / 12.92, np.power((res + 0.055) / 1.055, 2.4))
    px[..., :3] = res
    img.pixels.foreach_set(px.reshape(-1))
    img.update()


def apply_recolor(objs, rules, key):
    """Give every textured material of `objs` a recoloured copy of its image."""
    for ob in objs:
        if ob.type != "MESH":
            continue
        for slot in ob.material_slots:
            mat = slot.material
            if mat is None or not mat.use_nodes:
                continue
            ck = (mat.name.split(".")[0], key)
            nm = _IMG_CACHE.get(ck)
            if nm is None:
                nmat = mat.copy()
                for n in nmat.node_tree.nodes:
                    if n.type == "TEX_IMAGE" and n.image is not None:
                        im2 = n.image.copy()
                        recolor_image(im2, rules)
                        n.image = im2
                _IMG_CACHE[ck] = nmat
                nm = nmat
            slot.material = nm


NATURE_COL = {
    "leafsGreen": "#5db04a", "leafsDark": "#3e8e45", "leafsFall": "#e8923a", "grass": "#6fbf55",
    "stone": "#a9a9b3", "stoneDark": "#8a8a96", "dirt": "#a47a50", "dirtDark": "#8a6340",
    "wood": "#c28a4f", "woodDark": "#8a5a33", "woodBark": "#8c5e38", "woodBarkDark": "#6f4a2e",
    "woodBirch": "#efe6d2", "woodInner": "#e6c99a", "water": "#4aa8e8", "_defaultMat": "#8a8a92",
    "colorRed": "#e0494f", "colorRedDark": "#c23a3d", "colorYellow": "#f2b341", "colorWhite": "#f6f6f2",
    "colorTan": "#e8b27a", "colorPurple": "#9d8aef", "corn": "#f2c25a",
}


def nature_fix(objs):
    """Nature kit ships a teal palette and metallic=1 (glTF default): re-colour to the warm game palette."""
    for ob in objs:
        if ob.type != "MESH":
            continue
        for slot in ob.material_slots:
            m = slot.material
            if m is None or not m.use_nodes:
                continue
            b = m.node_tree.nodes.get("Principled BSDF")
            name = m.name.split(".")[0]
            if b is None:
                continue
            if name in NATURE_COL:
                b.inputs["Base Color"].default_value = hexcol(NATURE_COL[name])
            b.inputs["Metallic"].default_value = 0.0
            b.inputs["Roughness"].default_value = 0.85


def make_lit(objs):
    """The blocky characters ship KHR_materials_unlit (emission only: no shading, no shadow).
    Rebuild their materials as plain Principled BSDF with the same texture so they are lit and cast shadows."""
    for ob in objs:
        if ob.type != "MESH":
            continue
        for slot in ob.material_slots:
            m = slot.material
            if m is None or not m.use_nodes:
                continue
            nt = m.node_tree
            if any(n.type == "BSDF_PRINCIPLED" for n in nt.nodes):
                continue
            tex = next((n for n in nt.nodes if n.type == "TEX_IMAGE"), None)
            out = next((n for n in nt.nodes if n.type == "OUTPUT_MATERIAL"), None)
            if out is None:
                continue
            b = nt.nodes.new("ShaderNodeBsdfPrincipled")
            b.inputs["Roughness"].default_value = 0.85
            if "Specular IOR Level" in b.inputs:
                b.inputs["Specular IOR Level"].default_value = 0.25
            if tex is not None:
                nt.links.new(tex.outputs["Color"], b.inputs["Base Color"])
            nt.links.new(b.outputs["BSDF"], out.inputs["Surface"])
            for n in list(nt.nodes):
                if n.type in ("EMISSION", "BSDF_TRANSPARENT", "MIX_SHADER", "LIGHT_PATH"):
                    nt.nodes.remove(n)


def import_model(pack, name, pos=(0, 0, 0), rot_z=0.0, scale=1.0, front="+X", recolor=None,
                 recolor_key=None, ground=True, record=True):
    """Import a GLB under an Empty.  `front` is the world direction the model's front faces
    (Kenney fronts face -Y after import).  pos is where the model's origin is put.
    Returns the holder empty."""
    path = model_path(pack, name)
    before = set(bpy.context.scene.objects)
    bpy.ops.import_scene.gltf(filepath=path)
    new = [o for o in bpy.context.scene.objects if o not in before]
    holder = group("m_" + name, pos=pos)
    for o in new:
        if o.parent is None or o.parent not in new:
            o.parent = holder
    rz = {"-Y": 0, "+X": 90, "+Y": 180, "-X": 270}[front] + rot_z
    holder.rotation_euler = (0, 0, math.radians(rz))
    holder.scale = (scale, scale, scale)
    for o in new:
        if o.type == "MESH":
            for slot in o.material_slots:
                if slot.material and slot.material.use_nodes:
                    for n in slot.material.node_tree.nodes:
                        if n.type == "TEX_IMAGE":
                            n.interpolation = "Closest"
    if pack == "nature-kit":
        nature_fix(new)
    if pack == "blocky-characters":
        make_lit(new)
    if recolor:
        apply_recolor(new, recolor, recolor_key or json.dumps(recolor, sort_keys=True))
    if record:
        SOURCES.append({"pack": pack, "model": name})
    bpy.context.view_layer.update()
    return holder


def bbox(objs, ignore_empty=True):
    """World-space bbox over mesh objects (list or holder)."""
    if isinstance(objs, bpy.types.Object):
        objs = hierarchy(objs)
    bpy.context.view_layer.update()
    mn = Vector((1e9, 1e9, 1e9))
    mx = Vector((-1e9, -1e9, -1e9))
    for o in objs:
        if o.type != "MESH":
            continue
        for c in o.bound_box:
            w = o.matrix_world @ Vector(c)
            for i in range(3):
                mn[i] = min(mn[i], w[i])
                mx[i] = max(mx[i], w[i])
    return mn, mx


# --------------------------------------------------------------------------
# Output post-processing / checks
# --------------------------------------------------------------------------
def analyse_png(path):
    """returns (w, h, bbox_of_visible_pixels, border_alpha_max)"""
    img = bpy.data.images.load(path)
    w, h = img.size
    buf = np.empty(w * h * 4, dtype=np.float32)
    img.pixels.foreach_get(buf)
    buf = buf.reshape(h, w, 4)
    a = buf[..., 3]
    ys, xs = np.nonzero(a > 0.02)
    if len(xs) == 0:
        bb = None
    else:
        # image rows are bottom-up in Blender
        bb = [int(xs.min()), int(h - 1 - ys.max()), int(xs.max()) + 1, int(h - ys.min())]
    border = float(max(a[0, :].max(), a[-1, :].max(), a[:, 0].max(), a[:, -1].max()))
    bpy.data.images.remove(img)
    return w, h, bb, border


# --------------------------------------------------------------------------
# Shared kit: pad, props, details
# --------------------------------------------------------------------------
PAD_HALF = 0.98          # the 2x2 plot pad is 1.96 x 1.96 (fits in a 2x2 square)
PAD_SLAB = 0.10          # slab height
PAD_Z = 0.108            # top of the paving: buildings stand here
PAD_COL = {
    "rim": "#8c8274",
    "gap": "#a58f68",
    "tiles": ["#d9c092", "#d0b585", "#dcc79c", "#cdb07c"],
}


def build_pad(dirt=False):
    """The shared 2x2 plot pad.  Identical geometry and colours for b_*, rubble_* and
    plot_locked sprites; `dirt` only adds cracks / dirt patches / debris on top."""
    rng = random.Random(7)
    box((PAD_HALF * 2, PAD_HALF * 2, PAD_SLAB), (0, 0, 0), M(PAD_COL["rim"], 0.9), name="pad_slab")
    box((PAD_HALF * 2 - 0.10, PAD_HALF * 2 - 0.10, 0.004), (0, 0, PAD_SLAB), M(PAD_COL["gap"], 0.95),
        name="pad_gap")
    n = 6
    cell = (PAD_HALF * 2 - 0.12) / n
    mats = [M(c, 0.9) for c in PAD_COL["tiles"]]
    for i in range(n):
        for j in range(n):
            x = -PAD_HALF + 0.06 + cell * (i + 0.5)
            y = -PAD_HALF + 0.06 + cell * (j + 0.5)
            box((cell - 0.022, cell - 0.022, 0.008), (x, y, PAD_SLAB), mats[rng.randrange(4)],
                name="pad_tile")


def pad_pt(rng, margin=0.12):
    return (rng.uniform(-PAD_HALF + margin, PAD_HALF - margin), rng.uniform(-PAD_HALF + margin, PAD_HALF - margin))


def hedge_row(x0, y0, x1, y1, n=5, mat=None, h=0.16, w=0.14):
    mat = mat or M("#4f9d4a", 0.9)
    for i in range(n):
        t = i / max(n - 1, 1)
        sphere(0.5, (x0 + (x1 - x0) * t, y0 + (y1 - y0) * t, h * 0.55), mat, sub=1, scale=(w, w, h))


def bush(pos, r=0.12, mat=None, flowers=None, seed=0):
    mat = mat or M("#58a64c", 0.9)
    sphere(r, (pos[0], pos[1], pos[2] + r * 0.75), mat, sub=1, scale=(1, 1, 0.8))
    if flowers:
        rng = random.Random(seed)
        for _ in range(4):
            a = rng.uniform(0, 6.28)
            sphere(r * 0.18, (pos[0] + math.cos(a) * r * 0.8, pos[1] + math.sin(a) * r * 0.8, pos[2] + r * (0.9 + rng.random() * 0.4)),
                   M(flowers, 0.6), sub=1)


def awning(parent, x0, y_c, z_top, width, depth=0.30, drop=0.14, stripes=6, cols=("#d9402f", "#fff4e0"),
           thick=0.025, name="awning"):
    """Shop awning in the local frame of `parent`: attached to the wall plane x=x0 and
    extending towards +X.  Striped, sloping down away from the wall."""
    mats = [M(c, 0.8) for c in cols]
    L = math.hypot(depth, drop)
    ang = math.degrees(math.atan2(drop, depth))
    w = width / stripes
    for i in range(stripes):
        y = y_c - width / 2 + w * (i + 0.5)
        m = mats[i % len(mats)]
        box((L, w, thick), (x0 + depth / 2, y, z_top - drop / 2), m, rot=(0, ang, 0), center=True,
            name=name, parent=parent)
        box((0.025, w, 0.07), (x0 + depth, y, z_top - drop - 0.035), m, center=True, name=name, parent=parent)
    # side triangles-ish brackets
    for sy in (-1, 1):
        box((depth, 0.012, 0.012), (x0 + depth / 2, y_c + sy * (width / 2 - 0.01), z_top - drop / 2 - 0.02),
            M("#5a4636", 0.8), rot=(0, ang, 0), center=True, parent=parent)


def crate(parent, pos, size=(0.16, 0.16, 0.12), mat=None, rot_z=0, contents=None, name="crate"):
    mat = mat or M("#b98450", 0.85)
    box(size, pos, mat, rot=(0, 0, rot_z), name=name, parent=parent)
    if contents:
        rng = random.Random(int(pos[0] * 100 + pos[1] * 10))
        cm = M(contents, 0.55)
        nx, ny = max(2, int(size[0] / 0.05)), max(2, int(size[1] / 0.05))
        for i in range(nx):
            for j in range(ny):
                if rng.random() < 0.15:
                    continue
                sphere(0.03, (pos[0] + (i - (nx - 1) / 2) * size[0] / nx * 0.85,
                              pos[1] + (j - (ny - 1) / 2) * size[1] / ny * 0.85, pos[2] + size[2] + 0.015),
                       cm, sub=1, parent=parent)


def flag(parent, pos, h=0.5, col="#d9402f", w=0.26, ht=0.16, facing=1):
    cyl(0.012, h, pos, M("#cfd3d8", 0.4, 0.6), seg=6, parent=parent)
    sphere(0.02, (pos[0], pos[1], pos[2] + h), M("#e0b13a", 0.4, 0.8), sub=1, parent=parent)
    box((0.008, w, ht), (pos[0], pos[1] + facing * w / 2, pos[2] + h - ht - 0.02), M(col, 0.8), parent=parent)


def red_cross(parent, centre, size=0.2, face="+X", plate=True, depth=0.02):
    """Red cross standing out of a wall (face '+X' / '+Y') or flat on a roof (face '+Z')."""
    x, y, z = centre
    t = size * 0.34
    red = M("#e0262d", 0.5)
    white = M("#fbfbfb", 0.6)
    if face == "+Z":
        if plate:
            box((size * 1.35, size * 1.35, depth), (x, y, z), white, parent=parent)
        box((size, t, depth), (x, y, z + depth), red, parent=parent)
        box((t, size, depth * 1.2), (x, y, z + depth), red, parent=parent)
        return
    if face == "+X":
        if plate:
            box((depth, size * 1.35, size * 1.35), (x, y, z), white, center=True, parent=parent)
        box((depth * 2, size, t), (x, y, z), red, center=True, parent=parent)
        box((depth * 2.4, t, size), (x, y, z), red, center=True, parent=parent)
    else:
        if plate:
            box((size * 1.35, depth, size * 1.35), (x, y, z), white, center=True, parent=parent)
        box((size, depth * 2, t), (x, y, z), red, center=True, parent=parent)
        box((t, depth * 2.4, size), (x, y, z), red, center=True, parent=parent)


def fence_run(x0, y0, x1, y1, n=6, h=0.2, col="#c28a4f", rail="#d9a066", skip=()):
    """Little picket fence between two points (posts + two rails)."""
    pm, rm = M(col, 0.85), M(rail, 0.85)
    for i in range(n + 1):
        if i in skip:
            continue
        t = i / n
        box((0.05, 0.05, h), (x0 + (x1 - x0) * t, y0 + (y1 - y0) * t, PAD_Z), pm)
    L = math.hypot(x1 - x0, y1 - y0)
    ang = math.degrees(math.atan2(y1 - y0, x1 - x0))
    for zz in (h * 0.35, h * 0.75):
        box((L, 0.025, 0.035), ((x0 + x1) / 2, (y0 + y1) / 2, PAD_Z + zz), rm, rot=(0, 0, ang), center=True)


# --------------------------------------------------------------------------
# Sprite registry
# --------------------------------------------------------------------------
SPRITES = {}   # name -> dict(canvas=..., fn=..., group=...)


def sprite(name, canvas, group, **kw):
    def deco(fn):
        SPRITES[name] = dict(canvas=canvas, fn=fn, group=group, kw=kw)
        return fn
    return deco


# --------------------------------------------------------------------------
# More kit: stalls, tents, vehicles, icons
# --------------------------------------------------------------------------
WOOD = "#b27a46"
WOOD_D = "#8a5a33"
STONE = "#9a9aa3"
STONE_D = "#76767f"


def striped_cone(parent, pos, r, h, seg, cols, z0=0.0, rot=(0, 0, 0), name="tent"):
    """Circus-tent style roof: `seg` triangular faces alternately coloured."""
    bm = bmesh.new()
    apex = bm.verts.new((0, 0, h))
    ring = [bm.verts.new((r * math.cos(2 * math.pi * i / seg), r * math.sin(2 * math.pi * i / seg), 0))
            for i in range(seg)]
    for i in range(seg):
        f = bm.faces.new((ring[i], ring[(i + 1) % seg], apex))
        f.material_index = i % len(cols)
    ctr = bm.verts.new((0, 0, 0))
    for i in range(seg):
        f = bm.faces.new((ring[(i + 1) % seg], ring[i], ctr))
        f.material_index = 0
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    for p in me.polygons:
        p.use_smooth = False
    for c in cols:
        me.materials.append(M(c, 0.8))
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    ob.location = (pos[0], pos[1], (pos[2] if len(pos) > 2 else 0.0) + z0)
    ob.rotation_euler = Euler([math.radians(a) for a in rot], "XYZ")
    if parent is not None:
        ob.parent = parent
    return ob


def barrel(parent, pos, r=0.07, h=0.13, col="#a8683a"):
    cyl(r, h, pos, M(col, 0.85), seg=10, radius_top=r * 0.9, parent=parent)
    for zz in (0.25, 0.75):
        cyl(r * 1.04, 0.012, (pos[0], pos[1], pos[2] + h * zz), M("#4a4a52", 0.5, 0.5), seg=10, parent=parent)


def sack(parent, pos, col="#e6d3a3", s=0.09):
    sphere(s, (pos[0], pos[1], pos[2] + s * 0.7), M(col, 0.95), sub=1, scale=(1, 0.85, 0.85), parent=parent)
    sphere(s * 0.35, (pos[0], pos[1], pos[2] + s * 1.5), M(col, 0.95), sub=1, parent=parent)


def stall(parent, pos, rot_z=0.0, cols=("#d9402f", "#fff4e0"), goods=("#e03a3a", "#f0a23a"),
          width=0.9, depth=0.6, scale=1.0, name="stall"):
    """Market stall, front towards local +X."""
    g = group(name, pos=pos, rot=(0, 0, rot_z), scale=scale)
    if parent is not None:
        g.parent = parent
    wood, wood_d = M(WOOD, 0.85), M(WOOD_D, 0.85)
    d2 = depth / 2
    box((0.30, width, 0.30), (d2 * 0.45, 0, 0), wood, parent=g)               # counter
    box((0.32, width + 0.02, 0.025), (d2 * 0.45, 0, 0.30), wood_d, parent=g)    # counter top
    box((0.03, width, 0.62), (-d2 + 0.02, 0, 0), M("#c9a273", 0.9), parent=g)    # back board
    for sy in (-1, 1):
        box((0.035, 0.035, 0.52), (d2 * 0.9, sy * (width / 2 - 0.02), 0), wood_d, parent=g)
        box((0.035, 0.035, 0.74), (-d2 + 0.03, sy * (width / 2 - 0.02), 0), wood_d, parent=g)
    awning(g, -d2 + 0.0, 0, 0.76, width + 0.08, depth=depth + 0.10, drop=0.2, stripes=6, cols=cols)
    # goods
    n = len(goods)
    for k, gc in enumerate(goods):
        yy = (k - (n - 1) / 2) * (width / n) * 0.95
        box((0.14, 0.2, 0.06), (d2 * 0.45, yy, 0.325), M("#c99860", 0.85), parent=g)
        for a in range(2):
            for b in range(3):
                sphere(0.034, (d2 * 0.45 - 0.035 + a * 0.07, yy - 0.06 + b * 0.06, 0.4), M(gc, 0.5), sub=1, parent=g)
    return g


def ambulance(parent, pos, rot_z=0.0, scale=1.0):
    g = group("ambulance", pos=pos, rot=(0, 0, rot_z), scale=scale)
    if parent is not None:
        g.parent = parent
    white, red = M("#f6f6f4", 0.45), M("#e0262d", 0.5)
    dark = M("#2b2d33", 0.8)
    box((0.50, 0.24, 0.20), (-0.04, 0, 0.05), white, parent=g)
    box((0.17, 0.24, 0.13), (0.30, 0, 0.05), white, parent=g)
    box((0.02, 0.20, 0.07), (0.385, 0, 0.12), M("#9fd4ff", 0.2), parent=g)   # windscreen
    box((0.50, 0.245, 0.035), (-0.04, 0, 0.12), red, parent=g)             # stripe
    for sy in (-1, 1):
        box((0.08, 0.004, 0.08), (-0.10, sy * 0.123, 0.15), red, center=True, parent=g)
        box((0.026, 0.006, 0.08), (-0.10, sy * 0.123, 0.15), white, center=True, parent=g)
        box((0.08, 0.006, 0.026), (-0.10, sy * 0.123, 0.15), white, center=True, parent=g)
        for wx in (-0.2, 0.28):
            cyl(0.055, 0.045, (wx, sy * 0.115, 0.055), dark, seg=10, rot=(90, 0, 0), center=True, parent=g)
    box((0.06, 0.16, 0.03), (0.0, 0, 0.25), M("#3b82f6", 0.3, emit=2.0), parent=g)
    box((0.02, 0.03, 0.03), (0.0, 0.05, 0.28), red, parent=g)
    return g


def sign_board(parent, pos, w=0.42, h=0.26, col="#f3e2bb", rot=(0, 0, 0), frame="#7a4b2a"):
    box((0.03, w + 0.04, h + 0.04), pos, M(frame, 0.85), rot=rot, center=True, parent=parent)
    box((0.04, w, h), pos, M(col, 0.8), rot=rot, center=True, parent=parent)


def loaf(parent, pos, s=0.07, col="#d79a45"):
    sphere(s, pos, M(col, 0.6), sub=2, scale=(1.0, 1.7, 0.7), parent=parent)
    for k in (-1, 0, 1):
        box((0.02, 0.012, 0.012), (pos[0] + s * 0.4, pos[1] + k * s * 0.55, pos[2] + s * 0.35), M("#a76a2a", 0.7), center=True,
            parent=parent)


def helipad(parent, pos, r=0.42, col="#4a5666"):
    disc(r, pos, M(col, 0.8), seg=24, thick=0.02, parent=parent)
    ring_m = M("#f4f1e8", 0.7)
    cyl(r * 0.92, 0.024, (pos[0], pos[1], pos[2]), ring_m, seg=24, parent=parent)
    cyl(r * 0.84, 0.03, (pos[0], pos[1], pos[2]), M(col, 0.8), seg=24, parent=parent)
    hm = M("#f4f1e8", 0.6)
    z = pos[2] + 0.035
    # H letter: two bars along local X and a crossbar along Y
    for sy in (-1, 1):
        box((0.28, 0.06, 0.012), (pos[0], pos[1] + sy * 0.12, z), hm, parent=parent)
    box((0.06, 0.24, 0.012), (pos[0], pos[1], z), hm, parent=parent)



# --------------------------------------------------------------------------
# Recolour rule sets for the Kenney palette textures
# --------------------------------------------------------------------------
def roof_rule(hexc, ref_v=0.75):
    return dict(hue=(0.25, 0.55), sat=(0.25, 1), rgb=hexc, ref_v=ref_v)


def wall_rule(hexc):
    return dict(sat=(0, 0.14), val=(0.75, 1.0), rgb=hexc, ref_v=1.0)


def house(pack, model, scale=1.0, roof=None, wall=None, x=0.0, y=0.0, rot_z=0.0, extra=None, key=None):
    rules = []
    if roof:
        rules.append(roof_rule(roof))
    if wall:
        rules.append(wall_rule(wall))
    rules.extend(extra or [])
    h = import_model(pack, model, pos=(x, y, PAD_Z), scale=scale, front="+X", rot_z=rot_z,
                     recolor=rules or None, recolor_key=key or (model + str(roof) + str(wall)))
    return h


def top_z(x, y, default=PAD_Z):
    """Height of the highest surface at world (x, y) (ray cast straight down)."""
    bpy.context.view_layer.update()
    dg = bpy.context.evaluated_depsgraph_get()
    ok, loc, nrm, idx, ob, mat = bpy.context.scene.ray_cast(dg, Vector((x, y, 6.0)), Vector((0, 0, -1)))
    return loc.z if ok else default


def chimney(x, y, h=0.4, w=0.13, col="#a8472f", cap="#4a3a35", sink=0.12):
    """Brick chimney standing on whatever is below (x, y): finds the roof by ray cast."""
    z0 = top_z(x, y) - sink
    box((w, w, h + sink), (x, y, z0), M(col, 0.9))
    box((w + 0.04, w + 0.04, 0.04), (x, y, z0 + h + sink), M(cap, 0.9))
    return z0 + h + sink


# ==========================================================================
# BAKERY
# ==========================================================================
BRICK_WALL = "#e08a54"
BRICK_ROOF = "#8e3b2c"


@sprite("b_bakery_1", CANVAS["building"], "building")
def b_bakery_1():
    build_pad()
    h = house("city-kit-suburban", "building-type-a", 1.25, roof=BRICK_ROOF, wall=BRICK_WALL)
    mn, mx = bbox(h)
    chimney(-0.25, -0.40, 0.45)
    awning(None, mx.x - 0.01, 0.06, PAD_Z + 0.63, 0.52, depth=0.30, drop=0.12)
    sign_board(None, (mx.x + 0.02, -0.38, PAD_Z + 0.45), 0.24, 0.22, "#6b3b24")
    loaf(None, (mx.x + 0.06, -0.38, PAD_Z + 0.45), 0.055)
    crate(None, (mx.x + 0.14, 0.52, PAD_Z), (0.16, 0.2, 0.12), contents="#e8b65a")
    crate(None, (mx.x + 0.14, 0.70, PAD_Z), (0.14, 0.14, 0.10), rot_z=15)
    bush((mx.x + 0.1, -0.70, PAD_Z), 0.10, flowers="#ffd34a")


@sprite("b_bakery_2", CANVAS["building"], "building")
def b_bakery_2():
    build_pad()
    h = house("city-kit-suburban", "building-type-b", 0.95, roof=BRICK_ROOF, wall=BRICK_WALL)
    mn, mx = bbox(h)
    chimney(-0.1, -0.30, 0.45)
    chimney(0.05, 0.38, 0.35, col="#b0553a")
    awning(None, mx.x - 0.01, 0.0, PAD_Z + 0.6, 0.9, depth=0.32, drop=0.12)
    sign_board(None, (mx.x + 0.02, -0.55, PAD_Z + 0.5), 0.26, 0.22, "#6b3b24")
    loaf(None, (mx.x + 0.06, -0.55, PAD_Z + 0.5), 0.06)
    crate(None, (mx.x + 0.16, 0.62, PAD_Z), (0.16, 0.2, 0.12), contents="#e8b65a")
    crate(None, (mx.x + 0.16, -0.7, PAD_Z), (0.16, 0.2, 0.12), contents="#d9402f")
    barrel(None, (mx.x + 0.12, 0.85, PAD_Z))
    bush((mx.x + 0.12, 0.2, PAD_Z), 0.1, flowers="#ffd34a")


@sprite("b_bakery_3", CANVAS["building"], "building")
def b_bakery_3():
    build_pad()
    h = house("city-kit-industrial", "building-m", 0.92, x=-0.12, roof=None, wall=None,
              extra=[dict(sat=(0, 0.3), val=(0.0, 0.42), rgb="#b8472c", ref_v=0.4),       # dark slate walls -> brick
                     dict(sat=(0, 0.3), val=(0.42, 0.85), rgb="#7d3326", ref_v=0.6),      # grey roof -> chocolate
                     dict(hue=(0.05, 0.14), sat=(0.5, 1), rgb="#fff0c8", ref_v=1.0)],     # orange bands -> cream
              key="bak3")
    mn, mx = bbox(h)
    awning(None, mx.x - 0.01, 0.0, PAD_Z + 0.46, 0.8, depth=0.26, drop=0.11)
    sign_board(None, (mx.x + 0.02, -0.55, PAD_Z + 0.5), 0.26, 0.22, "#6b3b24")
    loaf(None, (mx.x + 0.06, -0.55, PAD_Z + 0.5), 0.06)
    crate(None, (mx.x + 0.16, 0.62, PAD_Z), (0.18, 0.22, 0.12), contents="#e8b65a")
    crate(None, (mx.x + 0.16, -0.78, PAD_Z), (0.16, 0.2, 0.12), contents="#d9402f")
    barrel(None, (mx.x + 0.12, 0.88, PAD_Z))
    flag(None, (mx.x - 0.1, 0.78, PAD_Z), 0.9, "#e0b13a", facing=-1)
    bush((mx.x + 0.14, 0.02, PAD_Z), 0.1, flowers="#ffd34a")


# ==========================================================================
# MARKET
# ==========================================================================
@sprite("b_market_1", CANVAS["building"], "building")
def b_market_1():
    build_pad()
    stall(None, (-0.30, 0.0, PAD_Z), 0, cols=("#d9402f", "#fff4e0"), goods=("#e03a3a", "#f0a23a", "#6bbf4a"),
          width=0.95, depth=0.62, scale=1.2)
    crate(None, (0.40, 0.60, PAD_Z), (0.18, 0.22, 0.13), contents="#f0a23a")
    crate(None, (0.42, 0.82, PAD_Z), (0.16, 0.16, 0.11), rot_z=12, contents="#6bbf4a")
    crate(None, (0.42, -0.68, PAD_Z), (0.18, 0.22, 0.13), contents="#e03a3a")
    sack(None, (0.46, -0.88, PAD_Z))
    sack(None, (0.62, -0.78, PAD_Z), col="#d9c58b")
    barrel(None, (-0.62, -0.78, PAD_Z))
    import_model("city-kit-commercial", "detail-parasol-a", pos=(0.50, 0.0, PAD_Z), scale=1.5,
                 recolor=[roof_rule("#2f7fd0")], recolor_key="parasolblue")


@sprite("b_market_2", CANVAS["building"], "building")
def b_market_2():
    build_pad()
    stall(None, (-0.55, 0.52, PAD_Z), 0, cols=("#d9402f", "#fff4e0"), goods=("#e03a3a", "#f0a23a"), scale=1.0,
          width=0.85)
    stall(None, (-0.55, -0.42, PAD_Z), 0, cols=("#2f7fd0", "#fff4e0"), goods=("#6bbf4a", "#f5d33a"), scale=1.0,
          width=0.85)
    stall(None, (0.28, -0.66, PAD_Z), 90, cols=("#f2b41f", "#4aa84a"), goods=("#f0a23a", "#e03a3a", "#f5d33a"),
          scale=1.0, width=0.8)
    import_model("city-kit-commercial", "detail-parasol-b", pos=(0.40, 0.30, PAD_Z), scale=1.6,
                 recolor=[roof_rule("#9b4fd0")], recolor_key="parasolpurple")
    crate(None, (0.70, 0.62, PAD_Z), (0.18, 0.2, 0.12), contents="#f0a23a")
    crate(None, (0.76, 0.36, PAD_Z), (0.16, 0.16, 0.10), rot_z=20, contents="#e03a3a")
    sack(None, (0.05, 0.0, PAD_Z))
    barrel(None, (-0.12, 0.2, PAD_Z))
    flag(None, (-0.85, -0.85, PAD_Z), 1.05, "#e0b13a")


@sprite("b_market_3", CANVAS["building"], "building")
def b_market_3():
    build_pad()
    base = group("pav", pos=(-0.28, -0.12, PAD_Z))
    box((0.8, 0.8, 0.05), (0, 0, 0), M("#b8a283", 0.9), parent=base)
    for sx in (-1, 1):
        for sy in (-1, 1):
            box((0.05, 0.05, 0.75), (sx * 0.33, sy * 0.33, 0.05), M(WOOD_D, 0.85), parent=base)
    striped_cone(base, (0, 0), 0.66, 0.5, 8, ["#d9402f", "#fff4e0"], z0=0.80, rot=(0, 0, 22.5))
    sphere(0.045, (0, 0, 1.31), M("#e0b13a", 0.4, 0.8), parent=base)
    flag(base, (0, 0, 1.28), 0.26, "#2f7fd0", w=0.2, ht=0.12)
    crate(base, (0.0, 0.0, 0.05), (0.3, 0.3, 0.14), contents="#f0a23a")
    sack(base, (-0.22, 0.22, 0.05))
    stall(None, (0.60, -0.52, PAD_Z), 0, cols=("#2f7fd0", "#fff4e0"), goods=("#6bbf4a", "#f5d33a"), scale=0.85,
          width=0.7)
    stall(None, (0.60, 0.30, PAD_Z), 0, cols=("#f2b41f", "#4aa84a"), goods=("#f0a23a", "#e03a3a"), scale=0.85,
          width=0.7)
    stall(None, (-0.05, 0.55, PAD_Z), 90, cols=("#9b4fd0", "#fff4e0"), goods=("#c05a9a", "#6bbf4a"), scale=0.85,
          width=0.7)
    crate(None, (0.55, 0.78, PAD_Z), (0.16, 0.18, 0.12), contents="#e03a3a")
    barrel(None, (0.30, -0.80, PAD_Z))
    flag(None, (0.82, 0.78, PAD_Z), 1.0, "#d9402f", facing=-1)
    flag(None, (-0.88, 0.7, PAD_Z), 1.0, "#2f6fd0", facing=-1)
    flag(None, (-0.88, -0.85, PAD_Z), 1.0, "#e0b13a")


# ==========================================================================
# WELL
# ==========================================================================
def tuft(x, y, z=PAD_Z, r=0.07, col="#5fae4e"):
    for k in range(3):
        a = k * 2.1
        sphere(r, (x + math.cos(a) * r * 0.7, y + math.sin(a) * r * 0.7, z + r * 0.6), M(col, 0.9), sub=1,
               scale=(1, 1, 0.8))


def pebbles(cx, cy, n, spread, z=PAD_Z, seed=3, cols=("#a9a9b3", "#8f8f9b", "#b8b8c0")):
    rng = random.Random(seed)
    for _ in range(n):
        r = rng.uniform(0.035, 0.07)
        px_ = max(-0.9, min(0.9, cx + rng.uniform(-spread, spread)))
        py_ = max(-0.9, min(0.9, cy + rng.uniform(-spread, spread)))
        sphere(r, (px_, py_, z + r * 0.45),
               M(cols[rng.randrange(len(cols))], 0.9), sub=1, scale=(1, 1, 0.6))


def well_unit(pos=(0, 0, PAD_Z), s=1.0, roof="#b5483a", water="#3aa6ee"):
    g = group("well", pos=pos, scale=s)
    stone, stone_d = M("#a9a9b3", 0.9), M("#8a8a96", 0.9)
    cyl(0.44, 0.34, (0, 0, 0), stone, seg=8, parent=g, rot=(0, 0, 22.5))
    cyl(0.49, 0.06, (0, 0, 0.34), stone_d, seg=8, parent=g, rot=(0, 0, 22.5))
    cyl(0.36, 0.01, (0, 0, 0.36), M(water, 0.12, emit=0.35), seg=16, parent=g)
    wd = M(WOOD_D, 0.85)
    for sy in (-1, 1):
        box((0.06, 0.06, 0.70), (0, sy * 0.44, 0.38), wd, parent=g)
    cyl(0.025, 0.95, (0, 0, 0.78), M("#6b4326", 0.85), seg=6, rot=(90, 0, 0), center=True, parent=g)
    gable(0.95, 0.80, 0.28, (0, 0, 1.08), M(roof, 0.8), rot=(0, 0, 90), parent=g, overhang=0.03)
    box((0.012, 0.012, 0.36), (0, 0.0, 0.52), M("#cbb98a", 0.9), parent=g)
    cyl(0.055, 0.09, (0, 0.0, 0.43), M(WOOD, 0.85), seg=8, radius_top=0.065, parent=g)
    box((0.02, 0.2, 0.02), (0.0, 0.38, 0.78), wd, parent=g)
    return g


@sprite("b_well_1", CANVAS["building"], "building")
def b_well_1():
    build_pad()
    well_unit(pos=(-0.05, 0.0, PAD_Z), s=1.25)
    pebbles(0.0, 0.0, 10, 0.78, seed=4)
    tuft(0.55, -0.62)
    tuft(-0.65, 0.55)
    tuft(0.65, 0.70)
    bush((-0.7, -0.62, PAD_Z), 0.12, flowers="#ffd34a")
    barrel(None, (0.55, 0.32, PAD_Z), col="#9c6a3b")
    box((0.22, 0.12, 0.10), (0.55, -0.20, PAD_Z), M(WOOD, 0.85))


def pump(pos, rot_z=0.0):
    g = group("pump", pos=pos, rot=(0, 0, rot_z))
    cyl(0.09, 0.08, (0, 0, 0), M("#a9a9b3", 0.9), seg=8, parent=g)
    cyl(0.045, 0.45, (0, 0, 0.06), M("#2f8f6a", 0.5, 0.3), seg=8, parent=g)
    box((0.14, 0.09, 0.09), (0.0, 0, 0.46), M("#2f8f6a", 0.5, 0.3), parent=g)
    box((0.15, 0.04, 0.04), (0.12, 0, 0.38), M("#2f8f6a", 0.5, 0.3), rot=(0, 25, 0), center=True, parent=g)
    box((0.04, 0.34, 0.025), (-0.05, 0, 0.60), M("#2b2d33", 0.6), rot=(18, 0, 0), center=True, parent=g)
    return g


def trough(pos, rot_z=0.0, w=0.55):
    g = group("trough", pos=pos, rot=(0, 0, rot_z))
    box((0.22, w, 0.14), (0, 0, 0), M(WOOD, 0.85), parent=g)
    box((0.17, w - 0.05, 0.01), (0, 0, 0.135), M("#3aa6ee", 0.12, emit=0.35), parent=g)
    return g


@sprite("b_well_2", CANVAS["building"], "building")
def b_well_2():
    build_pad()
    h = house("city-kit-suburban", "building-type-i", 1.15, x=-0.30, y=0.0, roof="#2f78c9", wall="#cfd8e3")
    mn, mx = bbox(h)
    pump((mx.x + 0.28, 0.40, PAD_Z))
    trough((mx.x + 0.32, 0.05, PAD_Z), w=0.5)
    well_unit(pos=(mx.x + 0.30, -0.55, PAD_Z), s=0.6)
    barrel(None, (mx.x + 0.15, 0.78, PAD_Z), col="#8c5f38")
    pebbles(mx.x + 0.3, 0.0, 8, 0.7, seed=9)
    tuft(-0.75, -0.70)
    bush((-0.78, 0.75, PAD_Z), 0.12)


@sprite("b_well_3", CANVAS["building"], "building")
def b_well_3():
    build_pad()
    blue = [dict(hue=(0.05, 0.14), sat=(0.5, 1), rgb="#4aa9ee", ref_v=1.0)]
    import_model("city-kit-industrial", "water-tower", pos=(-0.52, -0.45, PAD_Z), scale=0.9, recolor=blue,
                 recolor_key="towerblue")
    import_model("city-kit-industrial", "detail-tank-large", pos=(-0.50, 0.50, PAD_Z), scale=0.55, recolor=blue,
                 recolor_key="towerblue")
    f = group("fountain", pos=(0.38, 0.05, PAD_Z))
    stone, stone_d = M("#bdbdc6", 0.85), M("#9a9aa6", 0.85)
    wat = M("#3aa6ee", 0.1, emit=0.45)
    cyl(0.50, 0.14, (0, 0, 0), stone, seg=16, parent=f)
    cyl(0.54, 0.04, (0, 0, 0.14), stone_d, seg=16, parent=f)
    cyl(0.43, 0.01, (0, 0, 0.12), wat, seg=16, parent=f)
    cyl(0.09, 0.30, (0, 0, 0.1), stone, seg=10, parent=f)
    cyl(0.12, 0.08, (0, 0, 0.36), stone, seg=12, radius_top=0.26, parent=f)
    cyl(0.22, 0.01, (0, 0, 0.44), wat, seg=12, parent=f)
    cyl(0.04, 0.2, (0, 0, 0.42), M("#cfeaff", 0.2, emit=0.6), seg=8, radius_top=0.02, parent=f)
    sphere(0.045, (0, 0, 0.64), M("#e6f5ff", 0.2, emit=0.8), sub=1, parent=f)
    for k in range(6):
        a = k * math.pi / 3
        sphere(0.025, (math.cos(a) * 0.3, math.sin(a) * 0.3, 0.38), M("#cfeaff", 0.2, emit=0.8), sub=1, parent=f)
    pebbles(0.38, 0.05, 6, 0.8, seed=11)
    tuft(0.0, 0.85)
    tuft(0.85, -0.8)


# ==========================================================================
# SCHOOL
# ==========================================================================
SCHOOL_WALL = "#f7e3a0"
SCHOOL_ROOF = "#2f6fd0"


def tree_prim(pos, h=0.55, r=0.2, crown="#4fa04a", seed=0):
    cyl(0.04, h * 0.5, pos, M("#7a5232", 0.9), seg=6)
    sphere(r, (pos[0], pos[1], pos[2] + h * 0.5 + r * 0.6), M(crown, 0.9), sub=2, scale=(1, 1, 1.1))
    sphere(r * 0.7, (pos[0] + r * 0.4, pos[1] - r * 0.3, pos[2] + h * 0.5 + r * 1.4), M(crown, 0.9), sub=1)


def book_icon(parent, pos, s=1.0):
    """Open book on a +X facing board (pos = centre of the icon)."""
    pg = M("#fbfbf4", 0.7)
    x, y, z = pos
    box((0.010 * s, 0.27 * s, 0.17 * s), (x, y, z), M("#d9402f", 0.6), center=True, parent=parent)
    for sy in (-1, 1):
        box((0.014 * s, 0.11 * s, 0.14 * s), (x + 0.008 * s, y + sy * 0.058 * s, z), pg, rot=(0, 0, -sy * 8),
            center=True, parent=parent)
    box((0.016 * s, 0.012 * s, 0.14 * s), (x + 0.010 * s, y, z), M("#a82a22", 0.6), center=True, parent=parent)


def school_sign(pos, rot_z=0.0):
    g = group("ssign", pos=pos, rot=(0, 0, rot_z))
    box((0.04, 0.04, 0.42), (0, -0.2, 0), M(WOOD_D, 0.85), parent=g)
    box((0.04, 0.04, 0.42), (0, 0.2, 0), M(WOOD_D, 0.85), parent=g)
    box((0.04, 0.5, 0.26), (0, 0, 0.30), M("#2f6fd0", 0.7), parent=g)
    book_icon(g, (0.02, 0, 0.43), 1.0)
    return g


def clock(parent, pos, face="+X", r=0.13):
    hm = M("#2b2d33", 0.6)
    if face == "+X":
        cyl(r, 0.02, pos, M("#fbf8ee", 0.5), seg=16, rot=(0, 90, 0), center=True, parent=parent)
        box((0.012, 0.015, r * 0.8), (pos[0] + 0.012, pos[1], pos[2] + r * 0.35), hm, center=True, parent=parent)
        box((0.012, r * 0.65, 0.015), (pos[0] + 0.012, pos[1] + r * 0.28, pos[2]), hm, center=True, parent=parent)
    else:
        cyl(r, 0.02, pos, M("#fbf8ee", 0.5), seg=16, rot=(90, 0, 0), center=True, parent=parent)
        box((0.015, 0.012, r * 0.8), (pos[0], pos[1] + 0.012, pos[2] + r * 0.35), hm, center=True, parent=parent)
        box((r * 0.65, 0.012, 0.015), (pos[0] - r * 0.28, pos[1] + 0.012, pos[2]), hm, center=True, parent=parent)


@sprite("b_school_1", CANVAS["building"], "building")
def b_school_1():
    build_pad()
    h = house("city-kit-suburban", "building-type-e", 1.2, x=-0.1, roof=SCHOOL_ROOF, wall=SCHOOL_WALL)
    mn, mx = bbox(h)
    flag(None, (mx.x + 0.2, -0.72, PAD_Z), 1.0, "#d9402f")
    school_sign((mx.x + 0.42, 0.62, PAD_Z), 0)
    bush((mx.x + 0.12, -0.3, PAD_Z), 0.1, flowers="#ff7aa8")
    tuft(-0.7, 0.7)
    tree_prim((-0.75, -0.7, PAD_Z), 0.5, 0.2, seed=1)


@sprite("b_school_2", CANVAS["building"], "building")
def b_school_2():
    build_pad()
    h = house("city-kit-suburban", "building-type-n", 0.95, x=-0.15, roof=SCHOOL_ROOF, wall=SCHOOL_WALL)
    mn, mx = bbox(h)
    cx, cy = -0.35, 0.05
    z0 = top_z(cx, cy) - 0.05
    box((0.26, 0.26, 0.26), (cx, cy, z0), M(SCHOOL_WALL, 0.8))
    pyramid(0.36, 0.36, 0.22, (cx, cy, z0 + 0.26), M(SCHOOL_ROOF, 0.8))
    sphere(0.045, (cx + 0.14, cy, z0 + 0.15), M("#e0b13a", 0.4, 0.8), sub=1)
    flag(None, (mx.x + 0.2, -0.78, PAD_Z), 1.0, "#d9402f")
    school_sign((mx.x + 0.40, 0.62, PAD_Z), 0)
    tree_prim((-0.80, 0.78, PAD_Z), 0.5, 0.2, seed=2)
    bush((mx.x + 0.12, -0.35, PAD_Z), 0.1, flowers="#ff7aa8")
    box((0.1, 0.34, 0.07), (mx.x + 0.22, 0.2, PAD_Z + 0.07), M(WOOD, 0.85))


@sprite("b_school_3", CANVAS["building"], "building")
def b_school_3():
    build_pad()
    h = house("city-kit-suburban", "building-type-d", 1.0, x=-0.15, roof=SCHOOL_ROOF, wall=SCHOOL_WALL)
    mn, mx = bbox(h)
    cx, cy = -0.1, 0.05
    z0 = top_z(cx, cy) - 0.08
    t = group("tower", pos=(cx, cy, z0))
    box((0.44, 0.44, 0.58), (0, 0, 0), M(SCHOOL_WALL, 0.8), parent=t)
    box((0.50, 0.50, 0.05), (0, 0, 0.58), M("#d8c37a", 0.8), parent=t)
    clock(t, (0.225, 0, 0.36), "+X", 0.14)
    clock(t, (0, 0.225, 0.36), "+Y", 0.14)
    pyramid(0.56, 0.56, 0.30, (0, 0, 0.63), M(SCHOOL_ROOF, 0.8), parent=t)
    cyl(0.012, 0.22, (0, 0, 0.93), M("#cfd3d8", 0.4, 0.6), seg=6, parent=t)
    box((0.008, 0.16, 0.09), (0, 0.08, 1.06), M("#d9402f", 0.8), parent=t)
    flag(None, (mx.x + 0.18, -0.8, PAD_Z), 0.95, "#d9402f")
    flag(None, (mx.x + 0.18, 0.80, PAD_Z), 0.95, "#2f6fd0", facing=-1)
    school_sign((mx.x + 0.40, 0.62, PAD_Z), 0)
    tree_prim((-0.80, 0.8, PAD_Z), 0.5, 0.2, seed=3)
    tree_prim((-0.80, -0.82, PAD_Z), 0.5, 0.2, seed=4)
    bush((mx.x + 0.12, -0.35, PAD_Z), 0.1, flowers="#ff7aa8")


# ==========================================================================
# HOSPITAL
# ==========================================================================
@sprite("b_hospital_1", CANVAS["building"], "building")
def b_hospital_1():
    build_pad()
    h = house("city-kit-suburban", "building-type-g", 1.15, x=-0.12, roof="#4fb6c4", wall="#f8f8f6")
    mn, mx = bbox(h)
    red_cross(None, (mx.x + 0.012, -0.30, PAD_Z + 0.40), 0.22, "+X")
    z = top_z(0.0, 0.2)
    red_cross(None, (0.0, 0.25, z), 0.22, "+Z")
    box((0.04, 0.04, 0.40), (mx.x + 0.25, 0.65, PAD_Z), M("#cfd3d8", 0.5, 0.5))
    red_cross(None, (mx.x + 0.27, 0.65, PAD_Z + 0.50), 0.14, "+X")
    hedge_row(mx.x + 0.10, 0.2, mx.x + 0.10, 0.7, 4, M("#4f9d4a", 0.9))
    bush((mx.x + 0.12, -0.75, PAD_Z), 0.1, flowers="#ff7aa8")
    tuft(-0.78, 0.78)


@sprite("b_hospital_2", CANVAS["building"], "building")
def b_hospital_2():
    build_pad()
    h = house("city-kit-commercial", "building-c", 1.3, x=-0.20, y=0.0)
    mn, mx = bbox(h)
    box((0.28, 0.6, 0.04), (mx.x + 0.10, 0.0, PAD_Z + 0.45), M("#f8f8f6", 0.6))
    for sy in (-1, 1):
        box((0.03, 0.03, 0.45), (mx.x + 0.22, sy * 0.26, PAD_Z), M("#cfd3d8", 0.5, 0.4))
    red_cross(None, (mx.x + 0.012, 0.0, PAD_Z + 0.95), 0.26, "+X")
    red_cross(None, (0.0, 0.0, top_z(0.0, 0.0)), 0.30, "+Z")
    ambulance(None, (mx.x + 0.30, 0.55, PAD_Z), 90, 1.0)
    bush((mx.x + 0.12, -0.7, PAD_Z), 0.1, flowers="#ff7aa8")


@sprite("b_hospital_3", CANVAS["building"], "building")
def b_hospital_3():
    build_pad()
    h = house("city-kit-commercial", "building-j", 0.85, x=-0.22, y=0.0)
    mn, mx = bbox(h)
    zt = top_z(-0.2, 0.0)
    cyl(0.5, 0.05, (-0.2, 0.0, zt - 0.02), M("#9aa3ad", 0.8), seg=24)
    helipad(None, (-0.2, 0.0, zt + 0.03), 0.42)
    red_cross(None, (mx.x + 0.012, 0.0, PAD_Z + 1.05), 0.34, "+X")
    box((0.30, 0.8, 0.04), (mx.x + 0.12, 0.0, PAD_Z + 0.40), M("#f8f8f6", 0.6))
    for sy in (-1, 1):
        box((0.03, 0.03, 0.40), (mx.x + 0.25, sy * 0.36, PAD_Z), M("#cfd3d8", 0.5, 0.4))
    ambulance(None, (mx.x + 0.32, 0.55, PAD_Z), 90, 1.0)
    bush((mx.x + 0.12, -0.78, PAD_Z), 0.1, flowers="#ff7aa8")
    flag(None, (mx.x + 0.12, -0.55, PAD_Z), 0.9, "#f8f8f6")


# ==========================================================================
# RUBBLE  (same pad as the buildings, cracked dirt + debris)  and LOCKED PLOT
# ==========================================================================
def torus(R, r, pos, mat, rot=(0, 0, 0), major=14, minor=6, name="tyre", parent=None):
    bm = bmesh.new()
    rows = []
    for i in range(major):
        a = 2 * math.pi * i / major
        ring = []
        for j in range(minor):
            b = 2 * math.pi * j / minor
            rr = R + r * math.cos(b)
            ring.append(bm.verts.new((rr * math.cos(a), rr * math.sin(a), r * math.sin(b))))
        rows.append(ring)
    for i in range(major):
        for j in range(minor):
            a0, a1 = rows[i], rows[(i + 1) % major]
            bm.faces.new((a0[j], a1[j], a1[(j + 1) % minor], a0[(j + 1) % minor]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return _finish(name, bm, mat, pos, rot, parent)


def tyre(pos, rot=(0, 0, 0), R=0.10, r=0.045):
    return torus(R, r, pos, M("#2a2b30", 0.9), rot)


def plank(pos, length=0.5, rot=(0, 0, 0), w=0.07, t=0.022, col=WOOD):
    return box((length, w, t), pos, M(col, 0.9), rot=rot, center=True, name="plank")


def cone_model(pos, rot_z=0.0, s=2.6):
    return import_model("city-kit-roads", "construction-cone", pos=pos, scale=s, rot_z=rot_z, front="-Y")


def barrier_model(pos, rot_z=0.0, s=2.4):
    return import_model("city-kit-roads", "construction-barrier", pos=pos, scale=s, rot_z=rot_z, front="-Y")


def dirt_overlay(seed=1, patches=15):
    """Brown dirt patches + cracks over the shared pad (pad rim / tiles stay untouched)."""
    rng = random.Random(seed)
    cols = ["#9b7a52", "#8a6a45", "#a8855a", "#7d5f3c"]
    for i in range(patches):
        r = rng.uniform(0.14, 0.30)
        x, y = pad_pt(rng, r + 0.04)
        cyl(r, 0.004 + 0.0006 * i, (x, y, PAD_Z - 0.001), M(cols[rng.randrange(4)], 0.95),
            seg=rng.choice([7, 8, 9]), rot=(0, 0, rng.uniform(0, 360)), name="dirt")
    crack = M("#4a3623", 0.95)
    zc = 0.0
    for _ in range(11):
        x, y = pad_pt(rng, 0.25)
        a = rng.uniform(0, 360)
        for k in range(rng.randint(2, 4)):
            L = rng.uniform(0.12, 0.26)
            zc += 0.0004
            box((L, 0.024, 0.004), (x, y, PAD_Z + 0.014 + zc), crack, rot=(0, 0, a), center=False, name="crack")
            a += rng.uniform(-40, 40)
            x += math.cos(math.radians(a)) * L * 0.9
            y += math.sin(math.radians(a)) * L * 0.9
            x = max(-0.92, min(0.92, x))
            y = max(-0.92, min(0.92, y))


def heap(cx, cy, radius, n, cols, seed=1, hmax=0.30, smin=0.06, smax=0.17):
    rng = random.Random(seed)
    for _ in range(n):
        d = (rng.random() ** 0.7) * radius
        a = rng.uniform(0, 6.283)
        x, y = cx + math.cos(a) * d, cy + math.sin(a) * d
        hh = hmax * max(0.0, 1.0 - d / radius) ** 1.1
        s = rng.uniform(smin, smax)
        box((s, s * rng.uniform(0.6, 1.3), s * rng.uniform(0.5, 1.0)), (x, y, PAD_Z + hh - s * 0.25),
            M(cols[rng.randrange(len(cols))], 0.9), rot=(rng.uniform(-28, 28), rng.uniform(-28, 28), rng.uniform(0, 360)),
            name="chunk")


def broken_crate(pos, col="#b98450", rot_z=0.0, fill=None):
    g = group("bcrate", pos=pos, rot=(0, 0, rot_z))
    m = M(col, 0.9)
    box((0.20, 0.20, 0.03), (0, 0, 0), m, parent=g)
    box((0.20, 0.03, 0.14), (0, -0.085, 0), m, parent=g)
    box((0.03, 0.20, 0.10), (-0.085, 0, 0), m, rot=(0, 0, 0), parent=g)
    box((0.20, 0.03, 0.06), (0, 0.085, 0), m, rot=(0, 18, 0), parent=g)
    if fill:
        for k in range(4):
            sphere(0.035, (0.03 * (k % 2) - 0.015, 0.04 * (k // 2) - 0.02, 0.06), M(fill, 0.6), sub=1, parent=g)
    return g


def dead_grass(rng, n=7, cols=("#a8a45a", "#8f8f4c")):
    for _ in range(n):
        x, y = pad_pt(rng, 0.1)
        r = rng.uniform(0.04, 0.07)
        sphere(r, (x, y, PAD_Z + r * 0.4), M(cols[rng.randrange(2)], 0.95), sub=1, scale=(1, 1, 0.6))


@sprite("rubble_bakery", CANVAS["building"], "rubble")
def rubble_bakery():
    build_pad()
    dirt_overlay(11)
    heap(-0.15, -0.05, 0.62, 34, ["#b8472c", "#a03a24", "#d9704a", "#8e3b2c", "#c9a66b", "#8a8a92"], 3)
    plank((0.30, 0.45, PAD_Z + 0.10), 0.62, (0, 12, 30))
    plank((-0.35, 0.50, PAD_Z + 0.07), 0.55, (8, -10, -25), col=WOOD_D)
    broken_crate((0.55, -0.45, PAD_Z), rot_z=20, fill="#e8b65a")
    sack(None, (0.35, -0.75, PAD_Z), col="#efe3c4")
    tyre((0.62, 0.20, PAD_Z + 0.045), (0, 0, 0))
    tyre((0.62, 0.20, PAD_Z + 0.135), (0, 0, 40))
    cone_model((0.72, 0.62, PAD_Z), 15)
    dead_grass(random.Random(5), 6)
    # a single intact chimney brick stack as a hint
    box((0.12, 0.12, 0.34), (-0.52, -0.45, PAD_Z), M("#a8472f", 0.9), rot=(0, 10, 25))
    loaf(None, (0.1, -0.62, PAD_Z + 0.04), 0.05, col="#c98a3a")


@sprite("rubble_market", CANVAS["building"], "rubble")
def rubble_market():
    build_pad()
    dirt_overlay(22)
    heap(-0.20, 0.05, 0.55, 22, ["#b98450", "#8a5a33", "#9b9ba3", "#c9b98a", "#8a8a92"], 5, hmax=0.24)
    # torn striped canvas
    cloth = [M("#d9402f", 0.9), M("#fff4e0", 0.9)]
    for i in range(6):
        box((0.10, 0.34, 0.012), (-0.05 + i * 0.10, 0.45, PAD_Z + 0.02 + i * 0.004), cloth[i % 2],
            rot=(0, 0, 14), center=True)
    for i in range(4):
        box((0.10, 0.28, 0.012), (-0.52 + i * 0.10, -0.5, PAD_Z + 0.03), cloth[(i + 1) % 2], rot=(6, 4, -30), center=True)
    for k in range(5):
        plank((0.3 + k * 0.03, -0.38, PAD_Z + 0.02 + k * 0.03), 0.55, (0, 5, 70 + k * 8), col=WOOD_D if k % 2 else WOOD)
    broken_crate((0.55, 0.30, PAD_Z), rot_z=-15, fill="#e03a3a")
    broken_crate((0.30, 0.68, PAD_Z), col="#a8703f", rot_z=30, fill="#6bbf4a")
    box((0.22, 0.14, 0.10), (-0.72, -0.1, PAD_Z), M("#b98450", 0.9), rot=(0, 0, 40))
    cyl(0.07, 0.15, (0.52, -0.62, PAD_Z + 0.07), M("#a8683a", 0.85), seg=10, rot=(90, 0, 25), center=True)
    cone_model((0.75, 0.0, PAD_Z), -10)
    barrier_model((0.62, -0.92, PAD_Z), 90)
    dead_grass(random.Random(8), 6)


@sprite("rubble_well", CANVAS["building"], "rubble")
def rubble_well():
    build_pad()
    dirt_overlay(33)
    stone, stone_d = M("#a9a9b3", 0.9), M("#8a8a96", 0.9)
    # broken stone ring: 5 of 8 wall blocks, uneven heights
    rng = random.Random(4)
    for k in range(8):
        a = math.radians(22.5 + 45 * k)
        if k in (1, 2, 6):
            continue
        hh = rng.uniform(0.10, 0.32)
        box((0.26, 0.2, hh), (-0.05 + math.cos(a) * 0.40, math.sin(a) * 0.40, PAD_Z), stone if k % 2 else stone_d,
            rot=(0, 0, math.degrees(a) + 90 + rng.uniform(-8, 8)))
    cyl(0.30, 0.015, (-0.05, 0.0, PAD_Z), M("#3d7fb0", 0.2), seg=12)           # dried-up puddle
    heap(-0.05, 0.0, 0.85, 20, ["#a9a9b3", "#8a8a96", "#b8b8c0", "#7d7d88"], 6, hmax=0.12, smin=0.05, smax=0.13)
    # fallen posts and roof boards
    plank((0.30, 0.55, PAD_Z + 0.05), 0.7, (0, 8, 20), w=0.06, t=0.06, col=WOOD_D)
    plank((-0.45, -0.60, PAD_Z + 0.05), 0.65, (0, -6, -15), w=0.06, t=0.06, col=WOOD_D)
    box((0.4, 0.3, 0.02), (0.55, -0.1, PAD_Z + 0.07), M("#b5483a", 0.8), rot=(14, -10, 20), center=True)
    box((0.3, 0.25, 0.02), (0.15, -0.65, PAD_Z + 0.05), M("#b5483a", 0.8), rot=(-8, 8, -30), center=True)
    cyl(0.06, 0.09, (0.45, 0.25, PAD_Z + 0.04), M(WOOD, 0.85), seg=8, rot=(80, 0, 0), center=True)   # bucket
    import_model("nature-kit", "stone_largeB", pos=(-0.72, 0.50, PAD_Z), scale=0.8, rot_z=40)
    import_model("nature-kit", "stone_smallC", pos=(0.72, -0.60, PAD_Z), scale=1.6, rot_z=10)
    import_model("nature-kit", "stone_smallH", pos=(-0.72, -0.15, PAD_Z), scale=1.4, rot_z=70)
    tyre((0.70, 0.62, PAD_Z + 0.045))
    cone_model((0.80, -0.35, PAD_Z), 25)
    dead_grass(random.Random(9), 6)


@sprite("rubble_school", CANVAS["building"], "rubble")
def rubble_school():
    build_pad()
    dirt_overlay(44)
    heap(-0.15, 0.0, 0.58, 30, ["#f7e3a0", "#d8c37a", "#2f6fd0", "#2457a8", "#8a8a92", "#c9b98a"], 7, hmax=0.28)
    # fallen blackboard
    box((0.55, 0.36, 0.035), (0.30, 0.45, PAD_Z + 0.07), M("#7a5232", 0.85), rot=(10, -8, 25), center=True)
    box((0.48, 0.30, 0.04), (0.30, 0.45, PAD_Z + 0.075), M("#2f5d4a", 0.9), rot=(10, -8, 25), center=True)
    for k, c in enumerate(["#d9402f", "#2f6fd0", "#f2b41f", "#4aa84a", "#9b4fd0"]):
        box((0.12, 0.09, 0.025), (0.45 + 0.04 * (k % 3), -0.45 + 0.10 * k * 0.5, PAD_Z + 0.012 + 0.025 * (k % 2)),
            M(c, 0.7), rot=(0, 0, 20 * k), center=False)
    # tipped desk
    box((0.34, 0.22, 0.03), (-0.55, -0.55, PAD_Z + 0.15), M(WOOD, 0.85), rot=(0, 25, 15), center=True)
    for dx in (-0.12, 0.12):
        box((0.03, 0.03, 0.2), (-0.55 + dx, -0.55 + dx * 0.4, PAD_Z + 0.02), M("#8a8a96", 0.5, 0.5), rot=(20, 40, 0))
    box((0.3, 0.2, 0.02), (0.62, 0.05, PAD_Z + 0.03), M("#2f6fd0", 0.8), rot=(8, 6, -15), center=True)
    plank((-0.3, 0.62, PAD_Z + 0.04), 0.6, (0, 5, 8))
    cone_model((0.78, 0.65, PAD_Z), 0)
    dead_grass(random.Random(12), 6)
    cyl(0.012, 0.5, (-0.72, 0.3, PAD_Z + 0.05), M("#cfd3d8", 0.4, 0.6), seg=6, rot=(80, 0, 30), center=True)
    box((0.008, 0.2, 0.12), (-0.7, 0.3, PAD_Z + 0.02), M("#d9402f", 0.8), rot=(0, 0, 30))


@sprite("rubble_hospital", CANVAS["building"], "rubble")
def rubble_hospital():
    build_pad()
    dirt_overlay(55)
    heap(-0.12, 0.0, 0.60, 32, ["#f4f4f2", "#dcdce0", "#9aa3ad", "#c8ccd2", "#6bb8e6", "#8a8a92"], 9, hmax=0.30)
    # broken red cross plate
    box((0.34, 0.34, 0.03), (0.45, 0.38, PAD_Z + 0.09), M("#f8f8f6", 0.6), rot=(14, -10, 25), center=True)
    box((0.30, 0.09, 0.034), (0.45, 0.38, PAD_Z + 0.095), M("#e0262d", 0.5), rot=(14, -10, 25), center=True)
    box((0.09, 0.30, 0.04), (0.45, 0.38, PAD_Z + 0.095), M("#e0262d", 0.5), rot=(14, -10, 25), center=True)
    # collapsed canopy
    box((0.5, 0.3, 0.025), (0.3, -0.5, PAD_Z + 0.08), M("#f8f8f6", 0.6), rot=(0, -18, 12), center=True)
    cyl(0.015, 0.4, (0.58, -0.5, PAD_Z + 0.12), M("#cfd3d8", 0.5, 0.4), seg=6, rot=(0, 70, 0), center=True)
    # stretcher / pallet
    plank((-0.55, -0.50, PAD_Z + 0.04), 0.6, (0, 4, 35), w=0.2, t=0.03, col="#cfd3d8")
    plank((-0.55, 0.60, PAD_Z + 0.03), 0.5, (0, 4, -20))
    tyre((0.70, -0.05, PAD_Z + 0.045))
    cone_model((0.78, 0.75, PAD_Z), 10)
    cone_model((0.62, -0.80, PAD_Z), -20)
    barrier_model((-0.8, 0.1, PAD_Z), 0)
    dead_grass(random.Random(14), 6)


@sprite("plot_locked", CANVAS["building"], "locked")
def plot_locked():
    build_pad()
    rng = random.Random(21)
    col, rail = "#a08560", "#bba074"
    m = 0.86
    # a few low fence pieces on the pad edge (centre left free for the game's padlock)
    fence_run(m, -0.80, m, -0.25, 3, 0.20, col, rail)
    fence_run(m, 0.25, m, 0.80, 3, 0.20, col, rail)
    fence_run(-0.80, m, -0.25, m, 3, 0.20, col, rail)
    fence_run(0.25, m, 0.80, m, 3, 0.20, col, rail)
    fence_run(-m, -0.80, -m, 0.80, 7, 0.20, col, rail)
    fence_run(-0.80, -m, 0.80, -m, 7, 0.20, col, rail, skip=(3,))
    for sx, sy in ((m, m), (m, -m), (-m, m), (-m, -m)):
        box((0.07, 0.07, 0.26), (sx, sy, PAD_Z), M("#8a6a45", 0.85))


# ==========================================================================
# GROUND TILES  (1x1 unit, 192x192 canvas, diamond 192x96; plane is 1.5 % oversize so
# neighbouring tiles overlap by ~1 px and never show a seam)
# ==========================================================================
GH = 0.512   # half size of the (oversized) tile


def flat_plane(half, mat, z=0.0, name="plane"):
    bm = bmesh.new()
    v = [bm.verts.new(c) for c in [(-half, -half, 0), (half, -half, 0), (half, half, 0), (-half, half, 0)]]
    bm.faces.new(v)
    return _finish(name, bm, mat, (0, 0, z), (0, 0, 0))


def ground_base(col, rough=0.95):
    flat_plane(GH, M(col, rough), name="gbase")


def grass_tile(seed, tufts, flowers, tone):
    rng = random.Random(seed)
    ground_base(tone[0])
    patch_cols = tone[1:]
    for i in range(7):
        r = rng.uniform(0.10, 0.20)
        x, y = rng.uniform(-0.34, 0.34), rng.uniform(-0.34, 0.34)
        cyl(r, 0.002 + 0.0004 * i, (x, y, 0.0), M(patch_cols[i % len(patch_cols)], 0.95), seg=8,
            rot=(0, 0, rng.uniform(0, 360)), name="gpatch")
    for _ in range(tufts):
        x, y = rng.uniform(-0.40, 0.40), rng.uniform(-0.40, 0.40)
        r = rng.uniform(0.035, 0.06)
        for k in range(3):
            a = k * 2.1 + rng.uniform(0, 1)
            sphere(r, (x + math.cos(a) * r * 0.6, y + math.sin(a) * r * 0.6, r * 0.45),
                   M(rng.choice(["#4f9e42", "#5fb04c", "#6fbf55"]), 0.9), sub=1, scale=(1, 1, 0.9))
    for _ in range(flowers):
        x, y = rng.uniform(-0.38, 0.38), rng.uniform(-0.38, 0.38)
        cyl(0.004, 0.05, (x, y, 0), M("#4f9e42", 0.9), seg=4)
        sphere(0.016, (x, y, 0.06), M(rng.choice(["#ffd34a", "#ffffff", "#ff7aa8", "#ff6a4a"]), 0.6), sub=1)


GRASS_TONES = [
    ("#6fb552", "#78bf5a", "#66ab4b", "#7cc45f"),
    ("#6cb04f", "#75ba57", "#63a748", "#7fc762"),
    ("#72b955", "#7ec25f", "#68ae4d", "#6ab04e"),
]


@sprite("g_grass_0", CANVAS["ground"], "ground")
def g_grass_0():
    grass_tile(1, 5, 1, GRASS_TONES[0])


@sprite("g_grass_1", CANVAS["ground"], "ground")
def g_grass_1():
    grass_tile(2, 7, 2, GRASS_TONES[1])


@sprite("g_grass_2", CANVAS["ground"], "ground")
def g_grass_2():
    grass_tile(3, 3, 3, GRASS_TONES[2])


@sprite("g_dirt", CANVAS["ground"], "ground")
def g_dirt():
    rng = random.Random(5)
    ground_base("#b58a5a")
    for i in range(8):
        r = rng.uniform(0.08, 0.18)
        cyl(r, 0.002 + 0.0004 * i, (rng.uniform(-0.36, 0.36), rng.uniform(-0.36, 0.36), 0),
            M(["#a67b4d", "#bf9565", "#9c7246"][i % 3], 0.95), seg=8, rot=(0, 0, rng.uniform(0, 360)))
    for _ in range(9):
        r = rng.uniform(0.015, 0.032)
        sphere(r, (rng.uniform(-0.40, 0.40), rng.uniform(-0.40, 0.40), r * 0.3),
               M(rng.choice(["#8d8d96", "#a9a9b3", "#7d6a55"]), 0.9), sub=1, scale=(1, 1, 0.6))


@sprite("g_pave", CANVAS["ground"], "ground")
def g_pave():
    rng = random.Random(9)
    ground_base("#a39d8c")
    cols = ["#c9c1af", "#c2baa7", "#cfc8b7", "#bdb5a2"]
    n = 4
    cell = 1.0 / n
    for i in range(n):
        for j in range(n):
            x = -0.5 + cell * (i + 0.5)
            y = -0.5 + cell * (j + 0.5)
            box((cell - 0.024, cell - 0.024, 0.006), (x, y, 0.0), M(cols[rng.randrange(4)], 0.9))


ASPHALT = "#4b5059"
KERB = "#cfcfd6"
KERB_EDGE = "#9d9da8"
LINE = "#f2d04a"


def asphalt_base():
    flat_plane(GH, M(ASPHALT, 0.95), name="asphalt")


def kerb_x(side):
    """sidewalk strip along world X on side=+-1 (y = side * 0.5)."""
    w = 0.15
    cy = side * (0.5 - w / 2 + 0.012)
    box((GH * 2, w + 0.024, 0.035), (0, cy, 0), M(KERB, 0.9), name="kerb")
    box((GH * 2, 0.02, 0.012), (0, side * (0.5 - w - 0.002), 0.0), M(KERB_EDGE, 0.9), name="kerbedge")


def kerb_y(side):
    w = 0.15
    cx = side * (0.5 - w / 2 + 0.012)
    box((w + 0.024, GH * 2, 0.035), (cx, 0, 0), M(KERB, 0.9), name="kerb")
    box((0.02, GH * 2, 0.012), (side * (0.5 - w - 0.002), 0, 0.0), M(KERB_EDGE, 0.9), name="kerbedge")


@sprite("g_road_x", CANVAS["ground"], "ground")
def g_road_x():
    asphalt_base()
    kerb_x(1)
    kerb_x(-1)
    box((0.40, 0.035, 0.004), (0, 0, 0.0), M(LINE, 0.8), name="dash")


@sprite("g_road_y", CANVAS["ground"], "ground")
def g_road_y():
    asphalt_base()
    kerb_y(1)
    kerb_y(-1)
    box((0.035, 0.40, 0.004), (0, 0, 0.0), M(LINE, 0.8), name="dash")


@sprite("g_road_cross", CANVAS["ground"], "ground")
def g_road_cross():
    asphalt_base()
    w = 0.15
    for sx in (-1, 1):
        for sy in (-1, 1):
            box((w + 0.024, w + 0.024, 0.035), (sx * (0.5 - w / 2 + 0.012), sy * (0.5 - w / 2 + 0.012), 0),
                M(KERB, 0.9), name="kerbcorner")
    # short dashes entering the junction from each arm
    for sx in (-1, 1):
        box((0.12, 0.035, 0.004), (sx * 0.40, 0, 0.0), M(LINE, 0.8), name="dash")
    for sy in (-1, 1):
        box((0.035, 0.12, 0.004), (0, sy * 0.40, 0.0), M(LINE, 0.8), name="dash")


# ==========================================================================
# NATURE / PROPS  (384x384, origin = base of the object on the ground)
# ==========================================================================
def fit_height(holder, target):
    """Uniformly rescale an imported model so its height equals `target` world units."""
    mn, mx = bbox(holder)
    s = target / max(mx.z - mn.z, 1e-6)
    holder.scale = (holder.scale[0] * s,) * 3
    bpy.context.view_layer.update()
    return s


def recentre(holder):
    """Move an imported model so the centre of its footprint is at the world origin, base at z=0."""
    mn, mx = bbox(holder)
    holder.location.x -= (mn.x + mx.x) / 2
    holder.location.y -= (mn.y + mx.y) / 2
    holder.location.z -= mn.z
    bpy.context.view_layer.update()


def prop_scene():
    shadow_catcher(2.6)


@sprite("tree_a", CANVAS["prop"], "prop")
def tree_a():
    prop_scene()
    h = import_model("nature-kit", "tree_default", pos=(0, 0, 0), rot_z=20)
    fit_height(h, 1.45)
    recentre(h)


@sprite("tree_b", CANVAS["prop"], "prop")
def tree_b():
    prop_scene()
    h = import_model("nature-kit", "tree_pineRoundA", pos=(0, 0, 0), rot_z=10)
    fit_height(h, 1.45)
    recentre(h)


@sprite("tree_c", CANVAS["prop"], "prop")
def tree_c():
    prop_scene()
    h = import_model("nature-kit", "tree_fat", pos=(0, 0, 0), rot_z=35)
    fit_height(h, 1.25)
    recentre(h)
    # a few blossoms in the crown for variety
    rng = random.Random(3)
    mn, mx = bbox(h)
    for _ in range(7):
        a = rng.uniform(0, 6.28)
        r = 0.30
        sphere(0.03, (math.cos(a) * r, math.sin(a) * r, mn.z + (mx.z - mn.z) * rng.uniform(0.55, 0.85)),
               M("#ff8fb0", 0.6), sub=1)


@sprite("bush", CANVAS["prop"], "prop")
def bush_sprite():
    prop_scene()
    h = import_model("nature-kit", "plant_bushDetailed", pos=(0, 0, 0), rot_z=15)
    fit_height(h, 0.55)
    recentre(h)
    for nm, p in (("flower_redA", (0.28, 0.20)), ("flower_yellowA", (-0.22, 0.26)), ("flower_redB", (0.05, -0.30))):
        import_model("nature-kit", nm, pos=(p[0], p[1], 0.0), scale=1.0)


@sprite("rocks", CANVAS["prop"], "prop")
def rocks_sprite():
    prop_scene()
    a = import_model("nature-kit", "stone_largeB", pos=(0.0, 0.0, 0.05), scale=0.8, rot_z=30)
    recentre(a)
    import_model("nature-kit", "stone_smallH", pos=(0.45, 0.30, 0.0), scale=1.5, rot_z=70)
    import_model("nature-kit", "stone_smallA", pos=(-0.40, 0.42, 0.0), scale=1.8, rot_z=10)
    import_model("nature-kit", "stone_smallE", pos=(0.35, -0.42, 0.0), scale=1.7, rot_z=40)
    tuft(-0.45, -0.30, 0.0, 0.07)
    tuft(0.55, -0.05, 0.0, 0.06)


@sprite("lamp", CANVAS["prop"], "prop")
def lamp_sprite():
    prop_scene()
    h = import_model("city-kit-roads", "light-curved", pos=(0, 0, 0), scale=1.9, front="-Y")
    # arm points towards world +Y (game gx): flip the sprite horizontally for +X
    base_m = M("#5a5d68", 0.6, 0.4)
    cyl(0.07, 0.05, (0, 0, 0), base_m, seg=8)


@sprite("fence_piece", CANVAS["prop"], "prop")
def fence_piece():
    prop_scene()
    h = import_model("nature-kit", "fence_simple", pos=(0, 0, 0.0), scale=1.0)
    recentre(h)    # runs along world X (gy); flip horizontally for the gx direction


# ==========================================================================
# PEOPLE  (240x240, origin = feet; ~0.9 unit tall)
# walking direction d0:+gx (world +Y)  d1:-gx (-Y)  d2:+gy (+X)  d3:-gy (-X)
# ==========================================================================
CHAR_FRONT = ["+Y", "-Y", "+X", "-X"]
WALK_FRAMES = (3, 11)      # two extreme poses of the 16 frame walk cycle
CHAR_H = 0.9
TOWNSFOLK = {"cust_v0": "character-a", "cust_v1": "character-b", "cust_v2": "character-e", "cust_v3": "character-c",
             "cust_vip": "character-q"}


def pose_walk(holder, frame):
    act = bpy.data.actions.get("walk")
    if act is None:
        return
    for ob in hierarchy(holder):
        ad = ob.animation_data
        if ad is None:
            continue
        ad.use_nla = False
        ad.action = act
        for slot in act.slots:
            if slot.identifier == "OB" + ob.name.split(".")[0]:
                ad.action_slot = slot
                break
    bpy.context.scene.frame_set(frame)
    bpy.context.view_layer.update()


def crown(cx, cy, z, r=0.095, h=0.075):
    gold = M("#f5c542", 0.25, 0.9, emit=0.15)
    cyl(r, h * 0.55, (cx, cy, z), gold, seg=10, name="crown")
    cyl(r * 0.8, 0.012, (cx, cy, z + h * 0.55), gold, seg=10, name="crown")
    for k in range(5):
        a = 2 * math.pi * k / 5
        cone(r * 0.26, h * 0.8, (cx + math.cos(a) * r * 0.78, cy + math.sin(a) * r * 0.78, z + h * 0.4), gold, seg=4,
             name="crown")
        sphere(0.014, (cx + math.cos(a) * r * 0.78, cy + math.sin(a) * r * 0.78, z + h * 1.22),
               M("#d9402f", 0.3, emit=0.4), sub=1)


def build_char(model, d, frame, vip=False):
    shadow_catcher(1.7)
    h = import_model("blocky-characters", model, pos=(0, 0, 0), scale=CHAR_H / 2.7, front=CHAR_FRONT[d])
    pose_walk(h, WALK_FRAMES[frame])
    mn, mx = bbox(h)
    h.location.z -= mn.z            # feet on the ground whatever the walk-cycle bobbing does
    bpy.context.view_layer.update()
    if vip:
        gold = M("#f5c542", 0.22, 0.9, emit=0.15)
        head = [o for o in hierarchy(h) if o.name.startswith("head")][0]
        hmn, hmx = bbox([head])
        crown((hmn.x + hmx.x) / 2, (hmn.y + hmx.y) / 2, hmx.z - 0.005)
        torso = [o for o in hierarchy(h) if o.name.startswith("torso")][0]
        tmn, tmx = bbox([torso])
        fx, fy = {"+X": (1, 0), "-X": (-1, 0), "+Y": (0, 1), "-Y": (0, -1)}[CHAR_FRONT[d]]
        cx, cy = (tmn.x + tmx.x) / 2, (tmn.y + tmx.y) / 2
        hx, hy = (tmx.x - tmn.x) / 2, (tmx.y - tmn.y) / 2
        tz = tmn.z + (tmx.z - tmn.z) * 0.66
        rot = (0, 90, 0) if fx else (90, 0, 0)
        # gold medallion with a red gem on the chest, gold epaulettes on both shoulders
        cyl(0.036, 0.012, (cx + fx * (hx + 0.004), cy + fy * (hy + 0.004), tz), gold, seg=12, rot=rot, center=True, name="medal")
        sphere(0.013, (cx + fx * (hx + 0.014), cy + fy * (hy + 0.014), tz), M("#d9402f", 0.3, emit=0.5), sub=1)
        # golden cape hanging down the back
        th = tmx.z - tmn.z
        lat = (tmx.x - tmn.x) if fy else (tmx.y - tmn.y)
        csize = (0.03, lat * 1.08, th * 1.2) if fx else (lat * 1.08, 0.03, th * 1.2)
        box(csize, (cx - fx * (hx + 0.022), cy - fy * (hy + 0.022), tmx.z - th * 0.6 + 0.004), gold, center=True, name="cape")
        collar = (0.05, lat * 1.1, 0.035) if fx else (lat * 1.1, 0.05, 0.035)
        box(collar, (cx - fx * (hx + 0.012), cy - fy * (hy + 0.012), tmx.z + 0.004), M("#e0b13a", 0.3, 0.8),
            center=True, name="collar")


def _reg_char(base, model, vip):
    for d in range(4):
        for f in range(2):
            nm = "%s_d%d" % (base, d) + ("" if f == 0 else "_w1")

            def fn(model=model, d=d, f=f, vip=vip):
                build_char(model, d, f, vip)
            SPRITES[nm] = dict(canvas=CANVAS["char"], fn=fn, group="char", kw={})


for _b, _m in TOWNSFOLK.items():
    _reg_char(_b, _m, _b == "cust_vip")


# ==== BUILDERS-END ====


# --------------------------------------------------------------------------
# Driver
# --------------------------------------------------------------------------
AXES = {
    "gx": {"worldAxis": "+Y", "screen": "down-right"},
    "gy": {"worldAxis": "+X", "screen": "down-left"},
    "note": "game grid axis gx = world +Y (screen down-right), gy = world +X (screen down-left); "
            "building fronts / doors face world +X (screen down-left)",
}


def scene_extent(skip_prefix=("pad", "catcher")):
    objs = [o for o in bpy.context.scene.objects if o.type == "MESH" and not o.name.startswith(skip_prefix)]
    return bbox(objs) if objs else (Vector(), Vector())


def clean_and_crop(path, pad=2, clean=0.04):
    """Zero out faint alpha noise, trim the transparent margin (+pad px), overwrite the PNG.
    Returns (crop_box_in_canvas, canvas_w, canvas_h) with crop_box = [x0, y0, x1, y1] (top-left origin)."""
    img = bpy.data.images.load(path)
    w, h = img.size
    buf = np.empty(w * h * 4, dtype=np.float32)
    img.pixels.foreach_get(buf)
    buf = buf.reshape(h, w, 4)
    a = buf[..., 3]
    faint = a < clean
    buf[faint] = 0.0
    ys, xs = np.nonzero(buf[..., 3] > 0.0)
    if len(xs) == 0:
        bpy.data.images.remove(img)
        return [0, 0, w, h], w, h
    x0, x1 = max(0, int(xs.min()) - pad), min(w, int(xs.max()) + 1 + pad)
    yb0, yb1 = max(0, int(ys.min()) - pad), min(h, int(ys.max()) + 1 + pad)   # bottom-up rows
    crop = np.ascontiguousarray(buf[yb0:yb1, x0:x1, :])
    ch, cw = crop.shape[:2]
    out = bpy.data.images.new("crop_tmp", cw, ch, alpha=True)
    out.alpha_mode = "STRAIGHT"
    out.pixels.foreach_set(crop.reshape(-1))
    out.file_format = "PNG"
    out.filepath_raw = path
    out.save()
    bpy.data.images.remove(out)
    bpy.data.images.remove(img)
    return [x0, h - yb1, x1, h - yb0], w, h


def render_sprite(name, spec):
    canvas = spec["canvas"]
    new_scene(canvas, sun=True)
    spec["fn"]()
    mn, mx = scene_extent()
    if spec["group"] in ("building", "rubble", "locked"):
        h = mx.z
        fp = (mx.x - mn.x, mx.y - mn.y)
        if h > 2.4:
            log("WARNING %s: taller than 2.4 units (%.2f)" % (name, h))
        if spec["group"] == "building":
            bb_mn, bb_mx = scene_extent(("pad", "catcher", "m_"))
            over = [o.name for o in bpy.context.scene.objects if o.type == "MESH" and not o.name.startswith(("pad", "catcher"))
                    and (max(abs(c[0]) for c in [o.matrix_world @ Vector(v) for v in o.bound_box]) > PAD_HALF + 0.03
                         or max(abs(c[1]) for c in [o.matrix_world @ Vector(v) for v in o.bound_box]) > PAD_HALF + 0.03)]
            if over:
                log("WARNING %s: objects beyond the pad: %s" % (name, ",".join(sorted(set(over)))[:200]))
    out = os.path.join(CFG["out"], name + ".png")
    render_to(out)
    border = analyse_png(out)[3]
    if border > 0.06 and spec["group"] not in ("ground",):
        log("WARNING %s: content touches the canvas border (alpha %.2f)" % (name, border))
    crop, cw, chh = clean_and_crop(out)
    w, h, bb, _ = analyse_png(out)
    return {
        "file": name + ".png", "width": w, "height": h,
        "anchor": [cw / 2 - crop[0], chh / 2 - crop[1]],
        "canvas": [cw, chh], "crop": crop,
        "group": spec["group"], "sources": list(SOURCES),
    }


def write_manifest(entries):
    path = os.path.join(CFG["out"], "manifest.json")
    data = {}
    if os.path.exists(path):
        try:
            data = json.load(open(path, "r", encoding="utf-8"))
        except Exception:
            data = {}
    sprites = data.get("sprites", {})
    sprites.update(entries)
    data = {
        "generator": "tools/render_sprites.py",
        "blender": bpy.app.version_string,
        "pxPerUnit": round(PPU, 4),
        "tile": {"w": TILE_W, "h": TILE_H},
        "camera": {"type": "orthographic", "azimuthDeg": AZIMUTH, "elevationDeg": ELEVATION},
        "canvas": CANVAS,
        "axes": AXES,
        "license": "CC0 1.0 (Kenney) - see ASSETS.md",
        "sprites": dict(sorted(sprites.items())),
    }
    with open(path, "w", encoding="utf-8") as f:
        json.dump(data, f, indent=1)


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    ap = argparse.ArgumentParser()
    ap.add_argument("--models", default=CFG["models"])
    ap.add_argument("--out", default=CFG["out"])
    ap.add_argument("--only", default="", help="comma separated name prefixes")
    ap.add_argument("--samples", type=int, default=CFG["samples"])
    ap.add_argument("--list", action="store_true")
    a = ap.parse_args(argv)
    CFG.update(models=a.models, out=a.out, samples=a.samples,
               only=[s for s in a.only.split(",") if s])
    os.makedirs(CFG["out"], exist_ok=True)
    names = [n for n in SPRITES if not CFG["only"] or any(n.startswith(p) for p in CFG["only"])]
    if a.list:
        print("\n".join(names))
        return
    entries = {}
    for n in names:
        log("render", n)
        entries[n] = render_sprite(n, SPRITES[n])
        write_manifest({n: entries[n]})
    log("done", len(entries), "sprites")


if __name__ == "__main__":
    main()
