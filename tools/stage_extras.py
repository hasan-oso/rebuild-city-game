"""Extra sprites of the story update: portraits, 3D UI icons and ambient sprites (Blender, Cycles).

Job group `extras` of tools/render_stage.py:

    blender.exe --background --python tools/render_stage.py -- --models <art-src> --assets <assets> --tmp <scratch> ^
        --only extras [--extras portrait,ui_,amb_] [--samples 48]

Writes WebP with alpha (not cropped: the manifest anchor is the canvas centre) into assets/sprites/ and merges the
entries {file, w, h, anchor} into assets/sprites/customers.json -> "sprites" (existing entries are kept):

  portrait_{elder,teacher,engineer,mayor}   320x320  front bust (Kenney Blocky Characters CC0 + primitive props)
  ui_{chest_closed,chest_open,trophy,book,gift,star,medal}   256x256 chunky glossy 3/4 view icons (primitives)
  amb_cloud_0..2 512x256, amb_smoke_0..2 128x128, amb_bird_0/1 96x64, amb_spark 64x64   (isometric camera, primitives)
  ic_* / pb_* / pj_*   City Life icons, problem markers (192) and project icons: jobs of tools/city_icons.py, appended in run()

Only helpers of render_sprites / stage_core are used (no existing function is changed).  A job is a
function(samples, tmp) that builds one scene (or two for a frame pair) and returns [(name, png, w, h)];
`run` packs the PNGs with tools/pack_webp.py (mode "full": no crop, anchor = canvas centre).
"""
import os
import json
import math
import random
import time

import bpy
import bmesh
from mathutils import Vector

try:
    import numpy as np
except Exception:  # pragma: no cover
    np = None

import render_sprites as R
from render_sprites import M, box, cyl, cone, sphere, group, hierarchy, import_model, torus   # noqa: F401
import stage_core as C


def log(*a):
    C.log(*a)


# ==========================================================================
# materials and mesh helpers
# ==========================================================================
def G(hexstr, rough=0.4, metal=0.0, coat=0.0, emit=0.0, spec=0.5, alpha=1.0):
    """Cached principled material with clear coat (the cache is cleared by stage_core.clear_content)."""
    key = ("G", hexstr, rough, metal, coat, emit, spec, alpha)
    m = R._MAT_CACHE.get(key)
    if m is not None:
        return m
    m = bpy.data.materials.new("m_" + hexstr)
    m.use_nodes = True
    b = m.node_tree.nodes.get("Principled BSDF")
    b.inputs["Base Color"].default_value = R.hexcol(hexstr)
    b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = metal
    if "Specular IOR Level" in b.inputs:
        b.inputs["Specular IOR Level"].default_value = spec
    if coat > 0 and "Coat Weight" in b.inputs:
        b.inputs["Coat Weight"].default_value = coat
        b.inputs["Coat Roughness"].default_value = 0.1
    if emit > 0:
        b.inputs["Emission Color"].default_value = R.hexcol(hexstr)
        b.inputs["Emission Strength"].default_value = emit
    if alpha < 1.0:
        b.inputs["Alpha"].default_value = alpha
    R._MAT_CACHE[key] = m
    return m


def ramp_mat(stops, axis="Z", lo=0.0, hi=1.0, rough=0.9, emit=0.0, key="ramp", smooth_alpha=None):
    """Principled material whose colour is a colour ramp over the world position (axis, lo..hi) of the surface.
    stops = [(position 0..1, hex), ...]; smooth_alpha = (lo, hi) makes the silhouette soft (layer weight alpha)."""
    mk = (key, tuple(stops), axis, lo, hi, rough, emit, smooth_alpha)
    m = R._MAT_CACHE.get(mk)
    if m is not None:
        return m
    m = bpy.data.materials.new("m_" + key)
    m.use_nodes = True
    nt = m.node_tree
    b = nt.nodes.get("Principled BSDF")
    b.inputs["Roughness"].default_value = rough
    if "Specular IOR Level" in b.inputs:
        b.inputs["Specular IOR Level"].default_value = 0.15
    geo = nt.nodes.new("ShaderNodeNewGeometry")
    sep = nt.nodes.new("ShaderNodeSeparateXYZ")
    cr = nt.nodes.new("ShaderNodeValToRGB")
    rng_ = nt.nodes.new("ShaderNodeMapRange")
    rng_.clamp = True
    rng_.inputs["From Min"].default_value = lo
    rng_.inputs["From Max"].default_value = hi
    nt.links.new(geo.outputs["Position"], sep.inputs["Vector"])
    nt.links.new(sep.outputs[axis], rng_.inputs["Value"])
    nt.links.new(rng_.outputs["Result"], cr.inputs["Fac"])
    el = cr.color_ramp.elements
    while len(el) < len(stops):
        el.new(0.5)
    for e, (p, h) in zip(el, stops):
        e.position = p
        e.color = R.hexcol(h)
    nt.links.new(cr.outputs["Color"], b.inputs["Base Color"])
    if emit > 0:
        nt.links.new(cr.outputs["Color"], b.inputs["Emission Color"])
        b.inputs["Emission Strength"].default_value = emit
    if smooth_alpha is not None:
        lw = nt.nodes.new("ShaderNodeLayerWeight")
        lw.inputs["Blend"].default_value = 0.5
        mr = nt.nodes.new("ShaderNodeMapRange")
        mr.clamp = True
        mr.inputs["From Min"].default_value = smooth_alpha[0]
        mr.inputs["From Max"].default_value = smooth_alpha[1]
        mr.inputs["To Min"].default_value = 1.0
        mr.inputs["To Max"].default_value = 0.0
        nt.links.new(lw.outputs["Facing"], mr.inputs["Value"])
        nt.links.new(mr.outputs["Result"], b.inputs["Alpha"])
    R._MAT_CACHE[mk] = m
    return m


def build_mesh(name, verts, faces, mat, pos=(0, 0, 0), rot=(0, 0, 0), smooth=False, parent=None,
               recalc=True, sharp=40):
    bm = bmesh.new()
    vs = [bm.verts.new(v) for v in verts]
    for f in faces:
        try:
            bm.faces.new([vs[i] for i in f])
        except ValueError:
            pass
    if recalc:
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    ob = R._finish(name, bm, mat, pos, rot, parent)
    if smooth:
        for p in ob.data.polygons:
            p.use_smooth = True
        es = ob.modifiers.new("es", "EDGE_SPLIT")
        es.split_angle = math.radians(sharp)
    return ob


def poly_prism(points, t, mat, pos=(0, 0, 0), rot=(0, 0, 0), parent=None, name="slab"):
    """Polygon (x, y) extruded t along local Z (centred)."""
    n, h = len(points), t / 2.0
    verts = [(x, y, -h) for x, y in points] + [(x, y, h) for x, y in points]
    faces = [list(range(n - 1, -1, -1)), list(range(n, 2 * n))]
    for i in range(n):
        j = (i + 1) % n
        faces.append([i, j, n + j, n + i])
    return build_mesh(name, verts, faces, mat, pos, rot, parent=parent)


def slab_xz(points, length, mat, pos=(0, 0, 0), parent=None, name="slab"):
    """Polygon given as (x, z) points, extruded `length` along world Y (centred on pos)."""
    return poly_prism(points, length, mat, pos, rot=(90, 0, 0), parent=parent, name=name)


def prism_yz(points, x0, x1, mat, pos=(0, 0, 0), parent=None, name="prism"):
    """Polygon given as (y, z) points extruded along X from x0 to x1."""
    n = len(points)
    verts = [(x0, y, z) for y, z in points] + [(x1, y, z) for y, z in points]
    faces = [list(range(n - 1, -1, -1)), list(range(n, 2 * n))]
    for i in range(n):
        j = (i + 1) % n
        faces.append([i, j, n + j, n + i])
    return build_mesh(name, verts, faces, mat, pos, parent=parent)


def arc(r, a0, a1, n, cx=0.0, cy=0.0):
    return [(cx + r * math.cos(math.radians(a0 + (a1 - a0) * i / n)),
             cy + r * math.sin(math.radians(a0 + (a1 - a0) * i / n))) for i in range(n + 1)]


def lathe(profile, seg, mat, pos=(0, 0, 0), rot=(0, 0, 0), parent=None, smooth=True, name="lathe", sharp=35):
    """Surface of revolution about local Z; profile = [(r, z), ...] travelled so that the outside is on the right."""
    verts, rings = [], []
    for r, z in profile:
        if r <= 1e-6:
            verts.append((0.0, 0.0, z))
            rings.append([len(verts) - 1] * seg)
        else:
            idx = []
            for k in range(seg):
                a = 2 * math.pi * k / seg
                verts.append((r * math.cos(a), r * math.sin(a), z))
                idx.append(len(verts) - 1)
            rings.append(idx)
    faces = []
    for i in range(len(rings) - 1):
        for k in range(seg):
            k2 = (k + 1) % seg
            f = [rings[i][k], rings[i][k2], rings[i + 1][k2], rings[i + 1][k]]
            g = []
            for a in f:
                if not g or g[-1] != a:
                    g.append(a)
            if len(g) > 1 and g[0] == g[-1]:
                g.pop()
            if len(g) >= 3:
                faces.append(g)
    return build_mesh(name, verts, faces, mat, pos, rot, smooth=smooth, parent=parent, recalc=False, sharp=sharp)


def rbox(size, pos, mat, bev=0.05, seg=3, rot=(0, 0, 0), center=True, parent=None, name="rbox"):
    """Box with rounded (bevel modifier) edges, soft shaded."""
    ob = box(size, pos, mat, rot=rot, center=center, parent=parent, name=name)
    for p in ob.data.polygons:
        p.use_smooth = True
    b = ob.modifiers.new("bev", "BEVEL")
    b.width = min(bev, min(size) * 0.45)
    b.segments = seg
    b.limit_method = "NONE"
    es = ob.modifiers.new("es", "EDGE_SPLIT")
    es.split_angle = math.radians(30)
    return ob


def cap_box(size, pos, mat, r=0.2, seg=6, parent=None, name="cap"):
    """Base-anchored box whose top edges and vertical edges are rounded (a squarish dome: hard hat crown)."""
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    for v in bm.verts:
        v.co.x *= size[0]
        v.co.y *= size[1]
        v.co.z = v.co.z * size[2] + size[2] / 2
    edges = [e for e in bm.edges if not all(v.co.z < size[2] * 0.01 for v in e.verts)]
    bmesh.ops.bevel(bm, geom=edges, offset=r, offset_type="OFFSET", segments=seg, profile=0.5, affect="EDGES")
    ob = R._finish(name, bm, mat, pos, (0, 0, 0), parent)
    for p in ob.data.polygons:
        p.use_smooth = True
    es = ob.modifiers.new("es", "EDGE_SPLIT")
    es.split_angle = math.radians(40)
    return ob


def dome(r, scale, mat, pos=(0, 0, 0), sub=3, parent=None, name="dome", smooth=True):
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=sub, radius=r)
    for v in bm.verts:
        v.co.x *= scale[0]
        v.co.y *= scale[1]
        v.co.z *= scale[2]
    geom = list(bm.verts) + list(bm.edges) + list(bm.faces)
    bmesh.ops.bisect_plane(bm, geom=geom, plane_co=(0, 0, 0), plane_no=(0, 0, 1), clear_inner=True)
    ob = R._finish(name, bm, mat, pos, (0, 0, 0), parent)
    if smooth:
        for p in ob.data.polygons:
            p.use_smooth = True
    return ob


def star_fat(r_out, r_in, t, d, mat, pos=(0, 0, 0), rot=(0, 0, 0), parent=None, points=5, name="star", smooth=False):
    """Puffy star in the local XY plane (tip up), side band +-t, apex +-d, one intermediate ring for roundness."""
    n = points * 2
    levels = [(1.0, t), (0.60, t + (d - t) * 0.62)]
    verts, rings = [], []
    for sgn in (1, -1):
        for sc, z in levels:
            idx = []
            for i in range(n):
                a = math.pi / 2 + math.pi * i / points
                r = (r_out if i % 2 == 0 else r_in) * sc
                verts.append((r * math.cos(a), r * math.sin(a), sgn * z))
                idx.append(len(verts) - 1)
            rings.append(idx)
    top = len(verts)
    verts.append((0, 0, d))
    bot = len(verts)
    verts.append((0, 0, -d))
    faces = []
    for i in range(n):
        j = (i + 1) % n
        faces.append([rings[0][i], rings[0][j], rings[1][j], rings[1][i]])
        faces.append([rings[1][i], rings[1][j], top])
        faces.append([rings[2][j], rings[2][i], rings[3][i], rings[3][j]])
        faces.append([rings[3][j], rings[3][i], bot])
        faces.append([rings[0][j], rings[0][i], rings[2][i], rings[2][j]])
    return build_mesh(name, verts, faces, mat, pos, rot, smooth=smooth, parent=parent, sharp=50)


def glow(pos, size, colour=(1.0, 0.78, 0.25), strength=1.6, power=2.0, name="glow"):
    """Camera-facing plane with a radial emission falloff (visible to the camera only)."""
    me = bpy.data.meshes.new(name)
    me.from_pydata([(-.5, -.5, 0), (.5, -.5, 0), (.5, .5, 0), (-.5, .5, 0)], [], [(0, 1, 2, 3)])
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    mat = bpy.data.materials.new("m_glow")
    mat.use_nodes = True
    nt = mat.node_tree
    for n in list(nt.nodes):
        nt.nodes.remove(n)
    tc = nt.nodes.new("ShaderNodeTexCoord")
    ln = nt.nodes.new("ShaderNodeVectorMath")
    ln.operation = "LENGTH"
    mul = nt.nodes.new("ShaderNodeMath")
    mul.operation = "MULTIPLY"
    mul.inputs[1].default_value = 2.0
    sub = nt.nodes.new("ShaderNodeMath")
    sub.operation = "SUBTRACT"
    sub.inputs[0].default_value = 1.0
    sub.use_clamp = True
    pw = nt.nodes.new("ShaderNodeMath")
    pw.operation = "POWER"
    pw.inputs[1].default_value = power
    em = nt.nodes.new("ShaderNodeEmission")
    em.inputs["Color"].default_value = (*colour, 1.0)
    em.inputs["Strength"].default_value = strength
    tr = nt.nodes.new("ShaderNodeBsdfTransparent")
    mix = nt.nodes.new("ShaderNodeMixShader")
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    nt.links.new(tc.outputs["Object"], ln.inputs[0])
    nt.links.new(ln.outputs["Value"], mul.inputs[0])
    nt.links.new(mul.outputs["Value"], sub.inputs[1])
    nt.links.new(sub.outputs["Value"], pw.inputs[0])
    nt.links.new(pw.outputs["Value"], mix.inputs["Fac"])
    nt.links.new(tr.outputs["BSDF"], mix.inputs[1])
    nt.links.new(em.outputs["Emission"], mix.inputs[2])
    nt.links.new(mix.outputs["Shader"], out.inputs["Surface"])
    me.materials.append(mat)
    ob.location = pos
    ob.scale = (size, size, size)
    cam = bpy.context.scene.camera
    d = cam.matrix_world.to_3x3() @ Vector((0, 0, 1))
    ob.rotation_euler = d.to_track_quat("Z", "Y").to_euler()
    for a in ("visible_shadow", "visible_diffuse", "visible_glossy", "visible_transmission", "visible_volume_scatter"):
        try:
            setattr(ob, a, False)
        except Exception:
            pass
    ob["nofit"] = True
    return ob


def facing_rot():
    """Euler (radians) that turns a local +Z / +Y plane to face the scene camera."""
    cam = bpy.context.scene.camera
    d = cam.matrix_world.to_3x3() @ Vector((0, 0, 1))
    return d.to_track_quat("Z", "Y").to_euler()


def sparkle_mesh(r_out, r_in, t, mat, pos, name="sparkle", twist=0.0):
    pts = []
    for i in range(8):
        a = math.radians(90 + 45 * i + twist)
        r = r_out if i % 2 == 0 else r_in
        pts.append((r * math.cos(a), r * math.sin(a)))
    ob = poly_prism(pts, t, mat, pos, name=name)
    ob.rotation_euler = facing_rot()
    return ob


# ==========================================================================
# scene, light, camera
# ==========================================================================
SUN_DEFAULT = (20.0, 52.0)


def set_sun(az, el, energy=None, angle=5.0):
    sun = bpy.data.objects["sun"]
    sun.data.angle = math.radians(angle)
    a, e = math.radians(az), math.radians(el)
    d = Vector((math.cos(e) * math.cos(a), math.cos(e) * math.sin(a), math.sin(e)))
    sun.rotation_euler = d.to_track_quat("Z", "Y").to_euler()
    sun.location = d * 30
    if energy is not None:
        sun.data.energy = energy


def new_scene(res, samples, ortho, sun=(SUN_DEFAULT[0], SUN_DEFAULT[1], 4.6), sky=0.85, angle=5.0):
    sc = C.new_stage_scene((0.0, 0.0), res, samples, True, sun_energy=sun[2], sky=sky, ortho=ortho)
    set_sun(sun[0], sun[1], sun[2], angle)
    return sc


def area_light(loc, target, energy, size, col=(1.0, 0.97, 0.9), name="box"):
    ld = bpy.data.lights.new(name, "AREA")
    ld.energy = energy
    ld.size = size
    ld.color = col
    lo = bpy.data.objects.new(name, ld)
    bpy.context.scene.collection.objects.link(lo)
    lo.location = loc
    lo.rotation_euler = (Vector(target) - Vector(loc)).normalized().to_track_quat("-Z", "Y").to_euler()
    return lo


def icon_lights(target=(0, 0, 0.5), k=1.0):
    """Soft boxes so the metals have something to reflect (same idea as stage_jobs.ui_light)."""
    area_light((6 * k, -3 * k, 5 * k), target, 190 * k * k, 5 * k)
    area_light((-4 * k, 5 * k, 4 * k), target, 70 * k * k, 4 * k)


def mesh_bounds(sc, right, up, origin):
    xs, ys = [], []
    for o in sc.objects:
        if o.type != "MESH" or o.is_shadow_catcher or o.get("nofit") or o.hide_render:
            continue
        n = len(o.data.vertices)
        if n == 0:
            continue
        co = np.empty(n * 3, dtype=np.float32)
        o.data.vertices.foreach_get("co", co)
        co = co.reshape(n, 3).astype(np.float64)
        mw = np.array(o.matrix_world)
        pw = co @ mw[:3, :3].T + mw[:3, 3] - origin
        xs.append(pw @ right)
        ys.append(pw @ up)
    xs, ys = np.concatenate(xs), np.concatenate(ys)
    return xs.min(), xs.max(), ys.min(), ys.max()


def fit_params(sc, res, margin=0.07):
    """Ortho scale and shift that centre the visible meshes and leave `margin` (fraction) free on every side."""
    bpy.context.view_layer.update()
    cam = sc.camera
    mw = cam.matrix_world
    right = np.array(mw.col[0][:3])
    up = np.array(mw.col[1][:3])
    x0, x1, y0, y1 = mesh_bounds(sc, right, up, np.array(mw.col[3][:3]))
    cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
    asp = res[0] / res[1]
    s = max((x1 - x0), (y1 - y0) * asp) / (1.0 - 2.0 * margin)
    return (s, cx / s, cy / s)


def apply_fit(sc, fit):
    sc.camera.data.ortho_scale = fit[0]
    sc.camera.data.shift_x, sc.camera.data.shift_y = fit[1], fit[2]


def cam_icon(sc, az, el, res, margin=0.07, fit=None, target=(0, 0, 0.4)):
    C.aim_camera(sc.camera, az, el, target)
    if fit is None:
        fit = fit_params(sc, res, margin)
    apply_fit(sc, fit)
    return fit


def render_png(sc, name, tmp, bevel=0.014):
    path = os.path.join(tmp, name + ".png")
    if bevel:
        C.add_bevels(sc, radius=bevel)
    C.render_safe(path, bevel=False)
    return path


# ==========================================================================
# 1. PORTRAITS (320x320, front bust, ortho)
# ==========================================================================
PORTRAIT = 320
P_ORTHO = 1.7
P_SUN = (16.0, 30.0, 2.6)


def P_char(model):
    h = import_model("blocky-characters", "character-" + model, pos=(0, 0, 0), scale=1.0, front="+X")
    for o in hierarchy(h):
        if o.animation_data:
            o.animation_data_clear()
        if o.type == "MESH" and o.name.startswith("leg"):
            bpy.data.objects.remove(o, do_unlink=True)
    bpy.context.view_layer.update()
    return h


def P_scene(samples, top):
    sc = new_scene((PORTRAIT, PORTRAIT), samples, P_ORTHO, sun=P_SUN, sky=0.95)
    return sc


def P_finish(sc, name, tmp, top, az=9.0, el=5.0):
    zc = top + 0.1 - P_ORTHO / 2
    area_light((6.0, -3.0, zc + 0.3), (0, 0, zc), 70, 4.0)
    area_light((-3.5, 3.5, zc + 2.0), (0, 0, zc), 80, 3.0, col=(0.85, 0.92, 1.0))
    C.aim_camera(sc.camera, az, el, (0, 0, zc))
    return render_png(sc, name, tmp, 0.012)


def sleeves(mat, z0=1.12, z1=1.93):
    for s in (-1, 1):
        rbox((0.44, 0.44, z1 - z0), (-0.1, s * 0.6, (z0 + z1) / 2), mat, bev=0.04)


def job_portrait_elder(samples, tmp):
    sc = P_scene(samples, 2.95)
    P_char("c")
    white = G("#f7f7f2", 0.95, spec=0.2)
    straw = G("#ecc766", 0.85, spec=0.25)
    straw_d = G("#cf9f45", 0.9, spec=0.2)
    brown = G("#8b4f2a", 0.55, coat=0.15)
    brown_d = G("#6a3a1f", 0.6)
    # bushy white eyebrows (inner ends up: kind look) over the ginger ones
    for s in (-1, 1):
        rbox((0.07, 0.25, 0.085), (0.425, s * 0.2, 2.44), white, bev=0.025, rot=(-s * 9, 0, 0), name="brow")
    # moustache: centre block with curled tips
    rbox((0.14, 0.34, 0.115), (0.46, 0, 2.11), white, bev=0.04, name="mous")
    for s in (-1, 1):
        rbox((0.12, 0.17, 0.09), (0.45, s * 0.225, 2.15), white, bev=0.04, rot=(s * 28, 0, 0), name="mous")
    # stepped beard
    for s in (-1, 1):
        rbox((0.085, 0.16, 0.36), (0.435, s * 0.32, 2.07), white, bev=0.03, name="whisker")
    rbox((0.09, 0.62, 0.13), (0.445, 0, 1.995), white, bev=0.035, name="beard")
    rbox((0.13, 0.52, 0.17), (0.465, 0, 1.885), white, bev=0.045, name="beard")
    rbox((0.13, 0.34, 0.16), (0.47, 0, 1.745), white, bev=0.05, name="beard")
    # vest
    rbox((0.64, 0.84, 0.93), (0, 0, 1.46), brown, bev=0.03, name="vest")
    sleeves(G("#efe2bf", 0.85), 1.12, 1.93)
    prism_yz([(-0.17, 1.93), (0.17, 1.93), (0.0, 1.46)], 0.30, 0.325, G("#f5ecd2", 0.9), name="shirt")
    for s in (-1, 1):
        prism_yz([(s * 0.16, 1.93), (s * 0.31, 1.93), (s * 0.05, 1.42)], 0.318, 0.336, brown_d, name="lapel")
    for k in range(3):
        cyl(0.028, 0.012, (0.339, 0.0, 1.56 - 0.12 * k), G("#e6b53a", 0.3, 1.0), seg=12, rot=(0, 90, 0), center=True)
    # straw hat: square crown + round brim + band
    cyl(0.70, 0.045, (0, 0, 2.555), straw, seg=40, radius_top=0.66, name="brim")
    cyl(0.62, 0.30, (0, 0, 2.58), straw, seg=4, radius_top=0.54, rot=(0, 0, 45), name="crown")
    cyl(0.64, 0.075, (0, 0, 2.60), brown_d, seg=4, rot=(0, 0, 45), name="hatband")
    cyl(0.56, 0.03, (0, 0, 2.88), straw_d, seg=4, rot=(0, 0, 45), name="crowntop")
    return [("portrait_elder", P_finish(sc, "portrait_elder", tmp, 2.95), PORTRAIT, PORTRAIT)]


def job_portrait_teacher(samples, tmp):
    sc = P_scene(samples, 2.95)
    P_char("n")
    teal = G("#0e9aa0", 0.8, coat=0.1)
    teal_l = G("#d9fff6", 0.8)
    frame = G("#3b2a2a", 0.3, 0.2, coat=0.3)
    # round glasses
    for s in (-1, 1):
        torus(0.115, 0.017, (0.412, s * 0.2, 2.295), frame, rot=(0, 90, 0), major=32, minor=8, name="rim")
    box((0.03, 0.12, 0.022), (0.412, 0, 2.33), frame, center=True, name="bridge")
    for s in (-1, 1):
        box((0.42, 0.022, 0.022), (0.2, s * 0.325, 2.335), frame, center=True, name="temple")
    # hair bun + pencil
    sphere(0.17, (-0.12, 0.0, 2.76), G("#4d5270", 0.7), sub=3, name="bun")
    for p in bpy.context.scene.objects:
        if p.name.startswith("bun"):
            for q in p.data.polygons:
                q.use_smooth = True
    # scarf: neck band, knot and a hanging tail with stripes
    sleeves(G("#2fd1b0", 0.8), 1.12, 1.93)
    rbox((0.86, 0.96, 0.2), (0.0, 0, 1.86), teal, bev=0.06, name="scarf")
    rbox((0.1, 0.46, 0.14), (0.44, 0, 1.9), teal, bev=0.04, name="scarf")
    tail = group("tail", pos=(0.4, -0.2, 1.62), rot=(0, 10, 0))
    rbox((0.075, 0.24, 0.58), (0, 0, 0), teal, bev=0.03, parent=tail, name="tail")
    for dz in (0.1, -0.06, -0.22):
        box((0.082, 0.246, 0.032), (0, 0, dz), teal_l, center=True, parent=tail, name="stripe")
    return [("portrait_teacher", P_finish(sc, "portrait_teacher", tmp, 2.95), PORTRAIT, PORTRAIT)]


def job_portrait_engineer(samples, tmp):
    sc = P_scene(samples, 3.0)
    P_char("b")
    yellow = G("#ffcf1c", 0.32, coat=0.5)
    orange = G("#ff7a00", 0.6, coat=0.1)
    silver = G("#eef3f8", 0.3, 0.35)
    white = G("#e8eef5", 0.8)
    # hard hat
    cap_box((0.96, 0.96, 0.4), (0, 0, 2.56), yellow, r=0.2, seg=6, name="hat")
    rbox((1.06, 1.06, 0.06), (0, 0, 2.58), yellow, bev=0.028, name="hatbrim")
    rbox((0.26, 0.74, 0.05), (0.54, 0, 2.6), yellow, bev=0.022, rot=(0, -9, 0), name="visor")
    rbox((0.64, 0.12, 0.07), (0.0, 0, 2.96), yellow, bev=0.035, name="ridge")
    rbox((0.02, 0.26, 0.09), (0.455, 0, 2.74), G("#ff7a00", 0.5, coat=0.1), bev=0.01, name="badge")
    # hi-vis vest + shirt sleeves
    sleeves(G("#d3deec", 0.8), 1.12, 1.93)
    rbox((0.64, 0.84, 0.93), (0, 0, 1.46), orange, bev=0.03, name="vest")
    prism_yz([(-0.17, 1.93), (0.17, 1.93), (0.0, 1.55)], 0.30, 0.325, white, name="collar")
    for s in (-1, 1):
        box((0.012, 0.085, 0.93), (0.322, s * 0.22, 1.46), silver, center=True, name="stripe")
    box((0.012, 0.84, 0.07), (0.322, 0, 1.38), silver, center=True, name="stripe")
    box((0.014, 0.02, 0.62), (0.325, 0, 1.6), G("#2a2a30", 0.5), center=True, name="zip")
    return [("portrait_engineer", P_finish(sc, "portrait_engineer", tmp, 3.0), PORTRAIT, PORTRAIT)]


def job_portrait_mayor(samples, tmp):
    sc = P_scene(samples, 2.78)
    P_char("k")
    blue = G("#2860d8", 0.45, coat=0.25)
    blue_d = G("#1b3f9e", 0.5, coat=0.2)
    white = G("#f7f7f4", 0.8)
    green = G("#12a355", 0.5, coat=0.3)
    gold = G("#ffc21f", 0.28, 0.9)
    # jacket
    rbox((0.64, 0.84, 0.93), (0, 0, 1.46), blue, bev=0.04, name="jacket")
    sleeves(blue, 1.12, 1.93)
    prism_yz([(-0.19, 1.93), (0.19, 1.93), (0.0, 1.38)], 0.30, 0.324, white, name="shirt")
    for s in (-1, 1):
        prism_yz([(s * 0.17, 1.93), (s * 0.34, 1.93), (s * 0.06, 1.36)], 0.31, 0.338, blue_d, name="lapel")
    rbox((0.03, 0.07, 0.34), (0.335, 0, 1.68), G("#d9402f", 0.4, coat=0.3), bev=0.012, name="tie")
    rbox((0.04, 0.085, 0.07), (0.336, 0, 1.84), G("#d9402f", 0.4, coat=0.3), bev=0.015, name="tieknot")
    # sash: green with gold edges, over the viewer's left shoulder, across the chest
    sash = group("sash", pos=(0.35, 0.0, 1.5), rot=(45, 0, 0))
    rbox((0.03, 0.16, 0.98), (0, 0, 0), green, bev=0.012, parent=sash, name="sash")
    for s in (-1, 1):
        rbox((0.036, 0.022, 0.98), (0, s * 0.066, 0), gold, bev=0.008, parent=sash, name="sashedge")
    # small flag pin on the lapel
    cyl(0.052, 0.016, (0.338, 0.215, 1.72), gold, seg=20, rot=(0, 90, 0), center=True, name="pinbase")
    cyl(0.007, 0.15, (0.352, 0.2, 1.68), G("#c8c8d0", 0.3, 0.9), seg=8, name="pinpole")
    box((0.012, 0.11, 0.035), (0.354, 0.255, 1.805), green, center=True, name="flag")
    box((0.012, 0.11, 0.035), (0.354, 0.255, 1.77), gold, center=True, name="flag")
    return [("portrait_mayor", P_finish(sc, "portrait_mayor", tmp, 2.78), PORTRAIT, PORTRAIT)]


# ==========================================================================
# 2. UI ICONS (256x256, 3/4 view, chunky and glossy)
# ==========================================================================
ICON = 256
GOLD = "#ffbf24"
GOLD_D = "#e0950f"
GOLD_L = "#ffe27a"


def icon_scene(samples, catcher=4.5, sky=0.85, ortho=2.0):
    sc = new_scene((ICON, ICON), samples, ortho, sun=(25.0, 62.0, 3.3), sky=sky, angle=14.0)
    if catcher:
        R.shadow_catcher(catcher)
    return sc


def chest_parts(open_):
    D, W, H = 0.74, 1.16, 0.46          # depth (X), width (Y), body height
    rl = D / 2                          # lid radius
    woods = [G("#9c521f", 0.5, coat=0.12), G("#ac6029", 0.5, coat=0.12), G("#8a4818", 0.5, coat=0.12),
             G("#a45822", 0.5, coat=0.12)]
    dark = G("#4a250f", 0.7)
    gold = G(GOLD, 0.26, 0.95)
    gold_d = G(GOLD_D, 0.32, 0.95)
    box((D, W, H), (0, 0, 0), dark, name="core")
    n = 6
    pw = W / n
    for i in range(n):
        y = -W / 2 + pw * (i + 0.5)
        box((D + 0.016, pw - 0.014, H - 0.014), (0, y, 0.007), woods[i % 4], name="plank")
    for s in (-1, 1):
        for k in range(3):
            bh = H / 3
            box((D - 0.03, 0.022, bh - 0.014), (0, s * (W / 2), k * bh + 0.007), woods[(k + 1) % 4], name="endboard")
    box((D + 0.04, W + 0.04, 0.05), (0, 0, 0), gold_d, name="baserim")
    for s in (-1, 1):
        box((D + 0.05, 0.13, H + 0.012), (0, s * 0.4, 0), gold, name="band")
    for sx in (-1, 1):
        for sy in (-1, 1):
            box((0.06, 0.06, 0.06), (sx * (D / 2 + 0.012), sy * (W / 2 + 0.006), H - 0.05), gold, name="corner")
    # lid
    lid_pos = (0, 0, H)
    hinge = None
    if open_:
        hinge = group("hinge", pos=(-rl, 0, H), rot=(0, -112, 0))
        lid_pos = (rl, 0, 0)
    par = hinge

    def lid_slab(points, length, mat, y=0.0, name="lid"):
        return slab_xz(points, length, mat, pos=(lid_pos[0], y, lid_pos[2]), parent=par, name=name)

    ns = 6
    for k in range(ns):
        a0, a1 = 180.0 * k / ns, 180.0 * (k + 1) / ns
        pts = [(0.0, 0.0)] + arc(rl, a0, a1, 4)
        lid_slab(pts, W + 0.02, woods[k % 4], name="lidplank")
    for s in (-1, 1):
        pts = arc(rl + 0.028, 0, 180, 18)
        lid_slab(pts, 0.13, gold, y=s * 0.4, name="lidband")
    if open_:
        box((D - 0.05, W - 0.05, 0.02), (lid_pos[0], 0, -0.012), G("#b3182a", 0.8), parent=par, name="lidlining")
    else:
        # lock plate with keyhole
        box((0.06, 0.2, 0.26), (D / 2 + 0.018, 0, H - 0.17), gold, name="lock")
        box((0.07, 0.15, 0.06), (D / 2 + 0.03, 0, H + 0.0), gold, name="lockhasp")
        box((0.03, 0.034, 0.08), (D / 2 + 0.052, 0, H - 0.1), G("#2a1a10", 0.6), name="keyhole")
    return D, W, H


def job_chests(samples, tmp):
    out = []
    # open chest first: its framing is shared with the closed one so that both icons swap in place
    sc = icon_scene(samples, 2.8)
    D, W, H = chest_parts(True)
    rng = random.Random(7)
    coin = G(GOLD, 0.25, 1.0, emit=0.5)
    coin_d = G(GOLD_D, 0.3, 1.0, emit=0.3)
    box((D - 0.1, W - 0.13, 0.03), (0, 0, H - 0.015), G("#b3182a", 0.8), name="lining")
    n = 70
    for i in range(n):
        while True:
            u, v = rng.uniform(-1, 1), rng.uniform(-1, 1)
            if u * u + v * v <= 1.0:
                break
        rx, ry = (D - 0.2) / 2, (W - 0.24) / 2
        x, y = u * rx, v * ry
        z = H + 0.03 + 0.2 * (1 - (u * u + v * v)) ** 0.8 + rng.uniform(0, 0.025)
        tilt = (rng.uniform(-30, 30), rng.uniform(-30, 30), rng.uniform(0, 360))
        cyl(0.085, 0.026, (x, y, z), coin, seg=22, rot=tilt, center=True, name="coin")
        cyl(0.06, 0.03, (x, y, z), coin_d, seg=16, rot=tilt, center=True, name="coinface")
    ld = bpy.data.lights.new("chestglow", "POINT")
    ld.energy = 26
    ld.shadow_soft_size = 0.12
    ld.color = (1.0, 0.72, 0.3)
    lo = bpy.data.objects.new("chestglow", ld)
    bpy.context.scene.collection.objects.link(lo)
    lo.location = (0.02, 0, H + 0.34)
    icon_lights((0, 0, 0.6))
    fit = cam_icon(sc, 32, 24, (ICON, ICON), 0.1, target=(0, 0, 0.5))
    glow((0.0, 0.0, H + 0.34), 1.0, (1.0, 0.78, 0.3), 1.0, 1.8)
    for (px, py, pz, sz, tw) in ((0.22, -0.34, H + 0.58, 0.17, 0), (-0.16, 0.38, H + 0.7, 0.13, 20),
                                 (0.28, 0.26, H + 0.82, 0.09, 0)):
        sparkle_mesh(sz, sz * 0.2, 0.01, G("#ffe27a", 0.4, emit=5.0), (px, py, pz), twist=tw)
    out.append(("ui_chest_open", render_png(sc, "ui_chest_open", tmp, 0.012), ICON, ICON))
    # closed chest
    sc = icon_scene(samples, 2.8)
    chest_parts(False)
    icon_lights((0, 0, 0.6))
    cam_icon(sc, 32, 24, (ICON, ICON), fit=fit, target=(0, 0, 0.5))
    out.append(("ui_chest_closed", render_png(sc, "ui_chest_closed", tmp, 0.012), ICON, ICON))
    return out


def job_trophy(samples, tmp):
    sc = icon_scene(samples, 2.4)
    gold = G(GOLD, 0.22, 1.0)
    gold_l = G(GOLD_L, 0.2, 1.0)
    wood = G("#6a3a20", 0.35, coat=0.5)
    wood_l = G("#8f5530", 0.35, coat=0.5)
    rbox((0.8, 0.8, 0.12), (0, 0, 0.0), wood, bev=0.03, center=False, name="plinth")
    rbox((0.58, 0.58, 0.09), (0, 0, 0.12), wood_l, bev=0.025, center=False, name="plinth2")
    box((0.014, 0.26, 0.06), (0.403, 0, 0.03), gold, name="plate")
    body = [(0.25, 0.21), (0.25, 0.235), (0.20, 0.27), (0.11, 0.31), (0.07, 0.36), (0.07, 0.47),
            (0.12, 0.50), (0.12, 0.54), (0.075, 0.57), (0.11, 0.62), (0.22, 0.70), (0.31, 0.82), (0.37, 0.98),
            (0.385, 1.14), (0.39, 1.19), (0.36, 1.205),
            (0.35, 1.17), (0.345, 1.0), (0.3, 0.86), (0.2, 0.76), (0.0, 0.72)]
    lathe(body, 40, gold, name="cup", sharp=32)
    for s in (-1, 1):
        t = torus(0.2, 0.04, (0.0, s * 0.43, 0.96), gold, rot=(90, 0, 0), major=32, minor=12, name="handle")
        t.scale = (1.0, 1.0, 1.0)
    # emblem star on the cup
    star_fat(0.15, 0.07, 0.02, 0.05, gold_l, pos=(0.355, 0, 0.93), rot=(90, 0, 90), name="emblem")
    icon_lights((0, 0, 0.6))
    fit = cam_icon(sc, 28, 16, (ICON, ICON), 0.07, target=(0, 0, 0.6))
    return [("ui_trophy", render_png(sc, "ui_trophy", tmp, 0.012), ICON, ICON)]


def job_book(samples, tmp):
    sc = icon_scene(samples, 2.4)
    T, Wd, Ht, ct = 0.36, 0.84, 1.08, 0.05
    leather = G("#6c3bc4", 0.42, coat=0.45)
    leather_d = G("#4f2a99", 0.5, coat=0.3)
    gold = G(GOLD, 0.26, 1.0)
    gold_l = G(GOLD_L, 0.2, 1.0)
    p1, p2 = G("#fdf6e0", 0.8), G("#eadbb4", 0.85)
    rbox((ct, Wd, Ht), (-T / 2 + ct / 2, 0, 0), leather_d, bev=0.012, center=False, name="back")
    rbox((ct, Wd, Ht), (T / 2 - ct / 2, 0, 0), leather, bev=0.014, center=False, name="front")
    rbox((T, ct * 1.1, Ht), (0, -Wd / 2 + ct * 0.55, 0), leather_d, bev=0.014, center=False, name="spine")
    # page block with a stack of leaves visible on the fore edge and on top
    box((T - 2 * ct + 0.01, Wd - ct - 0.045, Ht - 0.07), (0, ct * 0.5 - 0.0075, 0.035), p1, name="pages")
    n = 10
    leaf = (T - 2 * ct - 0.01) / n
    ymax = Wd / 2 - 0.045
    ymin = -Wd / 2 + ct
    for k in range(n):
        x = -T / 2 + ct + 0.005 + leaf * (k + 0.5)
        box((leaf * 0.86, 0.01, Ht - 0.075), (x, ymax + 0.003, 0.0375), p2 if k % 2 else p1, center=False, name="leaf")
        box((leaf * 0.86, ymax - ymin - 0.01, 0.01), (x, (ymax + ymin) / 2, Ht - 0.04), p2 if k % 2 else p1, center=False,
            name="leaf")
    # gold frame, corners, star, title plate
    fx = T / 2 + 0.002
    for s in (-1, 1):
        box((0.014, 0.024, Ht - 0.2), (fx, s * (Wd / 2 - 0.095), 0.1), gold, name="frame")
        box((0.014, Wd - 0.2, 0.024), (fx, 0, 0.1 if s < 0 else Ht - 0.124), gold, name="frame")
    for sy in (-1, 1):
        for z in (0.0, Ht - 0.15):
            rbox((0.02, 0.15, 0.15), (fx, sy * (Wd / 2 - 0.075), z + 0.075), gold, bev=0.01, name="cornercap")
    star_fat(0.25, 0.115, 0.022, 0.065, gold_l, pos=(fx + 0.01, 0.0, 0.64), rot=(90, 0, 90), name="coverstar")
    rbox((0.018, 0.42, 0.075), (fx + 0.004, 0, 0.27), gold, bev=0.012, name="plate")
    # spine bands (gold) and a ribbon bookmark
    for z in (0.18, Ht - 0.18):
        box((T + 0.01, ct * 1.2, 0.04), (0, -Wd / 2 + ct * 0.55, z), gold, name="spineband")
    rbox((0.03, 0.07, 0.26), (0.0, 0.18, -0.2), G("#d9402f", 0.5, coat=0.2), bev=0.01, center=False, name="ribbon")
    icon_lights((0, 0, 0.55))
    cam_icon(sc, 32, 22, (ICON, ICON), 0.07, target=(0, 0, 0.55))
    return [("ui_book", render_png(sc, "ui_book", tmp, 0.012), ICON, ICON)]


def job_gift(samples, tmp):
    sc = icon_scene(samples, 2.4)
    red = G("#d81f2a", 0.35, coat=0.25)
    red_d = G("#b8141f", 0.38, coat=0.25)
    gold = G(GOLD, 0.26, 0.9, coat=0.3)
    B, Hb, Hl = 0.84, 0.54, 0.17
    rbox((B, B, Hb), (0, 0, 0), red, bev=0.025, center=False, name="base")
    rbox((B + 0.07, B + 0.07, Hl), (0, 0, Hb), red_d, bev=0.03, center=False, name="lid")
    z0 = Hb + Hl
    rbox((B + 0.012, 0.15, Hb + 0.004), (0, 0, 0), gold, bev=0.008, center=False, name="ribx")
    rbox((0.15, B + 0.012, Hb + 0.004), (0, 0, 0), gold, bev=0.008, center=False, name="riby")
    rbox((B + 0.082, 0.16, Hl + 0.012), (0, 0, Hb), gold, bev=0.01, center=False, name="lidribx")
    rbox((0.16, B + 0.082, Hl + 0.012), (0, 0, Hb), gold, bev=0.01, center=False, name="lidriby")
    # bow
    for s in (-1, 1):
        lp = torus(0.15, 0.05, (0.0, s * 0.19, z0 + 0.15), gold, rot=(90, 0, 0), major=32, minor=12, name="loop")
        lp.rotation_euler = (math.radians(90), math.radians(s * 22), math.radians(0))
        lp.scale = (1.0, 1.25, 1.0)
    sphere(0.1, (0.0, 0.0, z0 + 0.1), gold, sub=3, name="knot")
    for s in (-1, 1):
        rbox((0.04, 0.12, 0.3), (0.13, s * 0.08, z0 + 0.03), gold, bev=0.014, rot=(0, -55, s * 20), name="tail")
    icon_lights((0, 0, 0.5))
    cam_icon(sc, 32, 26, (ICON, ICON), 0.07, target=(0, 0, 0.5))
    return [("ui_gift", render_png(sc, "ui_gift", tmp, 0.012), ICON, ICON)]


def job_star(samples, tmp):
    sc = icon_scene(samples, 0, sky=0.95)
    gold = G(GOLD, 0.2, 1.0)
    st = star_fat(0.55, 0.26, 0.07, 0.19, gold, pos=(0, 0, 0.0), rot=(90, 0, 90), name="star")
    st.rotation_euler = (math.radians(90 - 6), 0, math.radians(90))
    icon_lights((0, 0, 0.0))
    cam_icon(sc, 28, 10, (ICON, ICON), 0.06, target=(0, 0, 0))
    return [("ui_star", render_png(sc, "ui_star", tmp, 0.014), ICON, ICON)]


def job_medal(samples, tmp):
    sc = icon_scene(samples, 0, sky=0.95)
    gold = G(GOLD, 0.2, 1.0)
    gold_d = G(GOLD_D, 0.28, 1.0)
    gold_l = G(GOLD_L, 0.2, 1.0)
    blue = G("#2569e0", 0.45, coat=0.3)
    blue_d = G("#1a4aa8", 0.5)
    white = G("#f4f8ff", 0.5, coat=0.2)
    rd = 0.46
    cyl(rd, 0.08, (0, 0, 0), gold, seg=64, rot=(0, 90, 0), center=True, name="disc")
    torus(rd - 0.045, 0.04, (0.04, 0, 0), gold_l, rot=(0, 90, 0), major=64, minor=12, name="rim")
    cyl(rd - 0.1, 0.07, (0, 0, 0), gold_d, seg=64, rot=(0, 90, 0), center=True, name="inner")
    star_fat(0.25, 0.115, 0.02, 0.055, gold_l, pos=(0.05, 0, 0.0), rot=(90, 0, 90), name="medalstar")
    for k in range(28):
        a = 2 * math.pi * k / 28
        box((0.02, 0.022, 0.05), (0.036, math.cos(a) * (rd - 0.03), math.sin(a) * (rd - 0.03)), gold_d,
            rot=(math.degrees(a) - 90, 0, 0), center=True, name="tooth")
    # ribbon: two straps in a V, joined by a small ring
    rz = rd + 0.03
    torus(0.055, 0.017, (0.0, 0, rz + 0.01), gold, rot=(90, 0, 0), major=24, minor=8, name="ring")
    for s in (-1, 1):
        g = group("strap", pos=(0.0 - 0.004 * s, 0, rz + 0.0), rot=(s * 24, 0, 0))
        rbox((0.026, 0.23, 0.62), (0, 0, 0.31), blue, bev=0.008, parent=g, name="strap")
        for e in (-1, 1):
            box((0.03, 0.026, 0.62), (0.002, e * 0.082, 0.31), white, center=True, parent=g, name="stripe")
        box((0.03, 0.012, 0.62), (0.002, 0, 0.31), blue_d, center=True, parent=g, name="stripe")
    icon_lights((0, 0, 0.3))
    cam_icon(sc, 24, 8, (ICON, ICON), 0.06, target=(0, 0, 0.4))
    return [("ui_medal", render_png(sc, "ui_medal", tmp, 0.012), ICON, ICON)]


# ==========================================================================
# 3. AMBIENT SPRITES (isometric camera)
# ==========================================================================
def amb_scene(res, samples, sun_energy=4.6, sky=1.1):
    sc = new_scene(res, samples, 4.0, sun=(SUN_DEFAULT[0], SUN_DEFAULT[1], sun_energy), sky=sky)
    return sc


def ico(r, pos, mat, sub=2, scale=(1, 1, 1), cut_z=None, smooth=False, name="puff"):
    """Icosphere, optionally cut flat at world z = cut_z (the lower part is removed)."""
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=sub, radius=r)
    for v in bm.verts:
        v.co.x *= scale[0]
        v.co.y *= scale[1]
        v.co.z *= scale[2]
    if cut_z is not None:
        geom = list(bm.verts) + list(bm.edges) + list(bm.faces)
        bmesh.ops.bisect_plane(bm, geom=geom, plane_co=(0, 0, cut_z - pos[2]), plane_no=(0, 0, 1), clear_inner=True)
    ob = R._finish(name, bm, mat, pos, (0, 0, 0))
    if smooth:
        for p in ob.data.polygons:
            p.use_smooth = True
    return ob


CLOUD_SPEC = [dict(n=6, L=3.3, hs=0.95, tops=2), dict(n=5, L=2.7, hs=1.25, tops=3), dict(n=7, L=3.7, hs=0.85, tops=2)]


def job_cloud(i):
    def fn(samples, tmp):
        sc = amb_scene((512, 256), samples, sun_energy=3.0, sky=0.95)
        spec = CLOUD_SPEC[i]
        rng = random.Random(40 + i * 7)
        mat = ramp_mat([(0.0, "#8fa6cc"), (0.35, "#d6e3f4"), (0.75, "#f7faff")], "Z", 0.0, 1.5, rough=0.95,
                       emit=0.04, key="cloud")
        ux, uy, vx, vy = -0.7071, 0.7071, 0.7071, 0.7071
        n, L, hs = spec["n"], spec["L"], spec["hs"]
        for k in range(n):
            t = k / (n - 1)
            s = (t - 0.5) * L
            env = math.sin(math.pi * (0.1 + 0.8 * t))
            r = (0.36 + 0.42 * env) * hs * rng.uniform(0.88, 1.1)
            d = rng.uniform(-0.28, 0.28)
            ico(r, (ux * s + vx * d, uy * s + vy * d, r * 0.55), mat, 2, (1.05, 1.0, 0.86), cut_z=0.0, name="puff")
        for k in range(spec["tops"]):
            s = rng.uniform(-0.3, 0.3) * L
            r = rng.uniform(0.42, 0.6) * hs
            d = rng.uniform(-0.15, 0.15)
            ico(r, (ux * s + vx * d, uy * s + vy * d, 0.5 * hs + r * 0.55), mat, 2, (1.0, 1.0, 0.9), cut_z=0.0,
                name="puff")
        C.aim_camera(sc.camera, R.AZIMUTH, R.ELEVATION, (0, 0, 0.5 * hs))
        fit = fit_params(sc, (512, 256), 0.04)
        apply_fit(sc, fit)
        nm = "amb_cloud_%d" % i
        return [(nm, render_png(sc, nm, tmp, 0.03), 512, 256)]
    return fn


SMOKE_SPEC = [
    [(0.0, 0.0, 0.0, 0.30), (0.17, 0.1, 0.12, 0.24), (-0.16, 0.05, 0.2, 0.22), (0.04, -0.12, 0.34, 0.2),
     (-0.05, 0.14, 0.46, 0.15), (0.2, -0.08, 0.3, 0.14)],
    [(0.0, 0.0, 0.0, 0.27), (-0.17, -0.06, 0.1, 0.21), (0.16, 0.1, 0.2, 0.23), (-0.04, 0.08, 0.36, 0.19),
     (0.2, -0.14, 0.04, 0.15), (-0.12, 0.12, 0.5, 0.13), (0.08, -0.02, 0.5, 0.12)],
    [(0.0, 0.0, 0.0, 0.29), (0.14, -0.1, 0.18, 0.25), (-0.1, 0.15, 0.26, 0.2), (0.17, 0.16, 0.04, 0.16),
     (-0.18, -0.12, 0.14, 0.15), (0.02, 0.0, 0.42, 0.17), (-0.2, 0.04, 0.4, 0.1)],
]


def job_smoke(i):
    def fn(samples, tmp):
        sc = amb_scene((128, 128), 256, sun_energy=2.6, sky=0.9)
        mat = ramp_mat([(0.0, "#9aa2b4"), (0.5, "#d2d7e1"), (1.0, "#f3f5f9")], "Z", -0.25, 0.8, rough=1.0, emit=0.22,
                       key="smoke", smooth_alpha=(0.0, 0.62))
        for (x, y, z, r) in SMOKE_SPEC[i]:
            ico(r, (x, y, z), mat, 3, smooth=True, name="smoke")
        C.aim_camera(sc.camera, R.AZIMUTH, R.ELEVATION, (0, 0, 0.2))
        fit = fit_params(sc, (128, 128), 0.07)
        apply_fit(sc, fit)
        nm = "amb_smoke_%d" % i
        return [(nm, render_png(sc, nm, tmp, 0.0), 128, 128)]
    return fn


def bird(wing_deg):
    body = G("#f4f6fa", 0.7)
    grey = G("#8e9ab0", 0.7)
    beak = G("#ff9a2a", 0.5)
    dark = G("#20242c", 0.4)
    ico(0.15, (0, 0, 0), body, 2, (0.9, 1.6, 0.85), name="body")
    ico(0.098, (0, 0.26, 0.05), body, 2, name="head")
    cone(0.038, 0.11, (0, 0.335, 0.045), beak, seg=5, rot=(-90, 0, 0), name="beak")
    for s in (-1, 1):
        ico(0.016, (s * 0.062, 0.31, 0.085), dark, 1, name="eye")
    poly_prism([(0, -0.12), (0.11, -0.38), (-0.11, -0.38)], 0.024, grey, pos=(0, 0, 0.0), name="tail")
    # wings (right wing built, left wing mirrored); flap about the heading axis (Y)
    wing = [(0.0, 0.12), (0.22, 0.14), (0.5, -0.06), (0.42, -0.16), (0.2, -0.2), (0.0, -0.17)]
    tip = [(0.3, 0.1), (0.5, -0.06), (0.42, -0.16), (0.27, -0.19)]
    for s in (-1, 1):
        g = group("wing", pos=(s * 0.08, 0.0, 0.06), rot=(0, -s * wing_deg, 0))
        poly_prism([(s * x, y) for x, y in wing][::s], 0.03, body, parent=g, name="wing")
        poly_prism([(s * x, y) for x, y in tip][::s], 0.034, grey, parent=g, name="wingtip")


def job_birds(samples, tmp):
    out = []
    for i, deg in enumerate((30.0, -22.0)):
        sc = amb_scene((96, 64), 128, sun_energy=3.4, sky=0.95)
        bird(deg)
        sc.camera.data.ortho_scale = 1.8
        C.aim_camera(sc.camera, R.AZIMUTH, R.ELEVATION, (0, 0, 0.0))
        nm = "amb_bird_%d" % i
        out.append((nm, render_png(sc, nm, tmp, 0.008), 96, 64))
    return out


def job_spark(samples, tmp):
    sc = amb_scene((64, 64), 128, sun_energy=4.0, sky=1.0)
    C.aim_camera(sc.camera, R.AZIMUTH, R.ELEVATION, (0, 0, 0))
    sc.camera.data.ortho_scale = 1.15
    sparkle_mesh(0.5, 0.075, 0.02, G("#ffc928", 0.4, emit=3.0), (0, 0, 0), name="spark")
    sparkle_mesh(0.27, 0.07, 0.02, G("#fff6c8", 0.4, emit=6.0), (0, 0, 0), name="sparkdiag", twist=45)
    sparkle_mesh(0.16, 0.06, 0.024, G("#ffffff", 0.4, emit=8.0), (0, 0, 0), name="sparkcore")
    glow((0, 0, 0), 0.95, (1.0, 0.8, 0.25), 1.2, 2.2)
    return [("amb_spark", render_png(sc, "amb_spark", tmp, 0.0), 64, 64)]


# ==========================================================================
# driver
# ==========================================================================
JOBS = [
    ("portrait_elder", job_portrait_elder), ("portrait_teacher", job_portrait_teacher),
    ("portrait_engineer", job_portrait_engineer), ("portrait_mayor", job_portrait_mayor),
    ("ui_chest", job_chests), ("ui_trophy", job_trophy), ("ui_book", job_book), ("ui_gift", job_gift),
    ("ui_star", job_star), ("ui_medal", job_medal),
    ("amb_cloud_0", job_cloud(0)), ("amb_cloud_1", job_cloud(1)), ("amb_cloud_2", job_cloud(2)),
    ("amb_smoke_0", job_smoke(0)), ("amb_smoke_1", job_smoke(1)), ("amb_smoke_2", job_smoke(2)),
    ("amb_bird", job_birds), ("amb_spark", job_spark),
]


def run(args, parts=None):
    """Render the selected extras, pack them to WebP and merge them into customers.json."""
    t0 = time.time()
    sel = [s for s in (getattr(args, "extras", "") or "").split(",") if s]
    tmp, assets = args.tmp, args.assets
    samples = args.samples + 16
    produced, names = [], []
    try:                                    # City Life icons / problem markers / project icons (tools/city_icons.py)
        import city_icons
        jobs_all = JOBS + [j for j in city_icons.JOBS if j[0] not in dict(JOBS)]
    except ImportError as e:                # pragma: no cover
        log("city_icons unavailable:", e)
        jobs_all = JOBS
    for key, fn in jobs_all:
        if sel and not any(s in key or key in s for s in sel):
            continue
        t1 = time.time()
        res = fn(samples if not key.startswith("amb_") else args.samples, tmp)
        produced.extend(res)
        log("extras %-18s %5.1fs  %s" % (key, time.time() - t1, ", ".join(r[0] for r in res)))
    if not produced:
        log("extras: nothing selected")
        return
    jobs = []
    for name, png, w, h in produced:
        shadowed = name.startswith(("ui_", "ic_", "pb_", "pj_")) and name not in ("ui_star", "ui_medal")
        extra = {"clean": 30} if shadowed else {}
        C.jobs_add(jobs, name, png, os.path.join(assets, "sprites", name + ".webp"), mode="full",
                   anchor=[w / 2.0, h / 2.0], quality=92, **extra)
        names.append(name)
    res = C.run_packer(jobs, "extras")
    cj = os.path.join(assets, "sprites", "customers.json")
    data = json.load(open(cj, encoding="utf-8")) if os.path.exists(cj) else {"sprites": {}}
    for n in names:
        data["sprites"][n] = {"file": res[n]["file"], "w": res[n]["w"], "h": res[n]["h"], "anchor": res[n]["anchor"]}
    with open(cj, "w", encoding="utf-8") as f:
        json.dump(data, f, indent=1)
    set_sun(SUN_DEFAULT[0], SUN_DEFAULT[1])
    log("extras: %d sprites, %d KB in %.1fs" % (len(names), sum(res[n]["bytes"] for n in names) // 1024,
                                                 time.time() - t0))
