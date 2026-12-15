"""Shared scene definition for the isometric stage renders (pure Python, no bpy import).

The Blender scripts (tools/render_*.py) and the game read the SAME numbers, so baked images and
game overlays line up exactly.

Conventions
-----------
* Grid axes: gx points to screen DOWN-RIGHT, gy to screen DOWN-LEFT. 1 grid unit = 1 tile = 1 Blender unit.
* Blender world: X = gy, Y = gx, Z = height (camera sits at +X,+Y,+Z looking at the stage centre,
  elevation 30 degrees, orthographic).  grid_to_world(gx, gy, z) -> (X, Y, Z).
* One tile's diamond is TW x TW/2 px in the stage frame; a unit of height is KZ px.
* Frame = FRAME_W x FRAME_H px, identical for all stages; every stage layer (background, buildings,
  rubble) is positioned in this frame, the game scales the whole frame by screen_width / FRAME_W.
* A plot is a 2x2 tile pad whose centre is a grid point (integers).  Its pad diamond is 2*TW wide and TW tall.
"""
import json
import math

# Mayor Campaign (v3): the world grew from the old 1440 x 3600 frame by MARGIN px on every side.  Everything of the old
# frame (plots, pads, roads, walks, gold spots, bubbles) keeps its place relative to it, i.e. moves by MARGIN.
OLD_FRAME = (1440, 3600)
MARGIN = (480, 450)
FRAME_W, FRAME_H = OLD_FRAME[0] + 2 * MARGIN[0], OLD_FRAME[1] + 2 * MARGIN[1]     # 2400 x 4500
TW = 256.0
PX_PER_UNIT = TW / math.sqrt(2)            # 181.019 px per world unit on the ground
ELEV_DEG = 30.0
KZ = PX_PER_UNIT * math.cos(math.radians(ELEV_DEG))   # px per world unit of height (156.77)
ORTHO_SCALE = FRAME_W / PX_PER_UNIT        # Blender camera.ortho_scale (horizontal fit) = 13.258

ANCHOR = 0.16                               # engine customer anchor (fraction of the walk)
PATH_TILES = 7.0                            # length of the whole walk (engine x from -0.06 to 1.06)
ROAD_EXTEND = 7                             # extra road tiles drawn beyond the walk at both ends

# Plot centres (gx, gy), lane order. Stage n uses the first PLOTS[n] cells.
PLOT_CELLS = [(0, 3), (4, 2), (3, 6), (7, 5), (6, 9)]

STAGES = {
    1: dict(env="village", buildings=["bakery", "market", "well"]),
    2: dict(env="town", buildings=["school", "hospital", "library", "bank"]),
    3: dict(env="city", buildings=["hotel", "mall", "factory", "stadium", "tower"]),
}

# VISUAL centre of the playable content (plots + buildings + bubbles). The game centres this point in the
# area between the HUD and the bottom bar. Buildings/bubbles rise ~500 px above the top plot but only
# ~230 px of badge/pad hang below the last plot, so the plots' own bbox centre sits VISUAL_UP px lower.
PLAY_CENTER = (FRAME_W / 2, FRAME_H / 2 + 60)
VISUAL_UP = 135


# lane -> index into PLOT_CELLS. Stage 1 puts the tall water tower (well) on the back plot and the
# bakery on the front plot so the tower does not hide the first building the player sees.
CELL_ORDER = {1: [2, 1, 0]}


def cells(stage):
    n = len(STAGES[stage]["buildings"])
    order = CELL_ORDER.get(stage, list(range(n)))
    return [PLOT_CELLS[i] for i in order[:n]]


def origin(stage):
    """Frame px of grid point (0, 0) at height 0 for [stage]."""
    cs = cells(stage)
    us = [gx - gy for gx, gy in cs]
    vs = [gx + gy for gx, gy in cs]
    uc = (min(us) + max(us)) / 2
    vc = (min(vs) + max(vs)) / 2
    return (PLAY_CENTER[0] - uc * TW / 2, PLAY_CENTER[1] + VISUAL_UP - vc * TW / 4)


def project(stage, gx, gy, z=0.0):
    """Grid point (+height in world units) -> frame px."""
    x0, y0 = origin(stage)
    return (x0 + (gx - gy) * TW / 2, y0 + (gx + gy) * TW / 4 - z * KZ)


def grid_to_world(gx, gy, z=0.0):
    return (gy, gx, z)


def camera_shift(stage):
    """Blender (shift_x, shift_y) so that the grid origin lands on origin(stage).

    Blender shifts are fractions of the sensor's larger dimension (here the horizontal fit = FRAME_W px)
    measured from the frame centre; positive shift_x moves the image content LEFT... verify with a test
    render (project a marker object at world (0,0,0) and compare with origin(stage)).
    """
    x0, y0 = origin(stage)
    return ((FRAME_W / 2 - x0) / FRAME_W, (y0 - FRAME_H / 2) / FRAME_W)


def _footprint_hit(i, j, cs):
    # tile (i, j) covers [i, i+1] x [j, j+1]; plot at (gx, gy) covers [gx-1, gx+1] x [gy-1, gy+1]
    return any(i < gx + 1 and i + 1 > gx - 1 and j < gy + 1 and j + 1 > gy - 1 for gx, gy in cs)


def _strip_tiles(alongGx, fixed, lo, hi):
    f = math.floor(fixed)
    return [((p, f) if alongGx else (f, p)) for p in range(math.floor(lo), math.floor(hi) + 1)]


def lane_path(stage, lane):
    """Straight road strip the customers of [lane] walk along (in front of the plot)."""
    cs = cells(stage)
    gx, gy = cs[lane]
    before = (ANCHOR + 0.06) / 1.12 * PATH_TILES
    after = (1.06 - ANCHOR) / 1.12 * PATH_TILES
    best, best_score = None, -1.0
    for alongGx in (True, False):
        for sign in (1, -1):
            fixed = gy + 1.5 if alongGx else gx + 1.5
            anchor = gx if alongGx else gy
            a, b = anchor - sign * before, anchor + sign * after
            lo, hi = min(a, b), max(a, b)
            tiles = _strip_tiles(alongGx, fixed, lo, hi)
            if any(_footprint_hit(i, j, cs) for i, j in tiles):
                continue
            vis = 0
            for i, j in tiles:          # visibility inside the OLD frame (so the walks never change with the margin)
                px, py = project(stage, i + 0.5, j + 0.5)
                if MARGIN[0] <= px <= MARGIN[0] + OLD_FRAME[0] and MARGIN[1] <= py <= MARGIN[1] + OLD_FRAME[1]:
                    vis += 1
            score = vis + (0.01 if alongGx else 0)
            if score > best_score:
                best, best_score = dict(alongGx=alongGx, sign=sign, fixed=fixed, anchor=anchor, before=before, after=after), score
    if best is None:  # should not happen for PLOT_CELLS
        best = dict(alongGx=True, sign=1, fixed=gy + 1.5, anchor=gx, before=before, after=after)
    return best


def path_point(stage, lane, x):
    """Engine walk position x (-0.06..1.06) -> (gx, gy)."""
    p = lane_path(stage, lane)
    pos = p["anchor"] + p["sign"] * (x - ANCHOR) / 1.12 * PATH_TILES
    return (pos, p["fixed"]) if p["alongGx"] else (p["fixed"], pos)


def road_tiles(stage):
    """{(i, j): kind} kind: 1 = road along gx, 2 = along gy, 3 = crossing. Extended past the walks."""
    cs = cells(stage)
    out = {}
    for lane in range(len(cs)):
        p = lane_path(stage, lane)
        a = p["anchor"] - p["sign"] * p["before"]
        b = p["anchor"] + p["sign"] * p["after"]
        lo, hi = min(a, b) - ROAD_EXTEND, max(a, b) + ROAD_EXTEND
        for i, j in _strip_tiles(p["alongGx"], p["fixed"], lo, hi):
            if _footprint_hit(i, j, cs):
                continue
            out[(i, j)] = out.get((i, j), 0) | (1 if p["alongGx"] else 2)
    return out


def gold_spots(stage):
    """4 grid points on the roads, far from every building bubble (bubbles hover over the plots)."""
    cs = cells(stage)
    pts = []
    for lane in range(len(cs)):
        gx, gy = path_point(stage, lane, 0.82)
        pts.append((gx, gy))
    return pts[:4] if len(pts) >= 4 else pts + [path_point(stage, 0, 0.9)] * (4 - len(pts))


def scene_json(stage, bg_file="bg.webp"):
    """Skeleton of assets/stages/stageN/scene.json (the baker adds nothing but may add decor info)."""
    cs = cells(stage)
    plots, paths = [], []
    for lane, (gx, gy) in enumerate(cs):
        px, py = project(stage, gx, gy)
        plots.append({
            "lane": lane,
            "building": STAGES[stage]["buildings"][lane],
            "grid": [gx, gy],
            "anchor": [round(px, 2), round(py, 2)],           # ground centre of the 2x2 pad
            "front": [round(px, 2), round(py + TW / 2, 2)],   # pad's front (bottom) corner
            "depth": gx + gy,
        })
        p = lane_path(stage, lane)
        a = path_point(stage, lane, -0.06)
        b = path_point(stage, lane, 1.06)
        pa, pb = project(stage, *a), project(stage, *b)
        paths.append({
            "lane": lane,
            "from": [round(pa[0], 2), round(pa[1], 2)],       # engine x = -0.06
            "to": [round(pb[0], 2), round(pb[1], 2)],         # engine x = 1.06
            "depthFrom": a[0] + a[1],
            "depthTo": b[0] + b[1],
            "alongGx": p["alongGx"],
            "sign": p["sign"],
        })
    return {
        "stage": stage,
        "env": STAGES[stage]["env"],
        "frame": {"w": FRAME_W, "h": FRAME_H},
        "tile": {"w": TW, "h": TW / 2},
        "pxPerUnit": PX_PER_UNIT,
        "kz": KZ,
        "bg": bg_file,
        "playCenter": list(PLAY_CENTER),
        "margin": list(MARGIN),         # v3: offset of the old 1440x3600 frame (extra key, ignored by the parser)
        "plots": plots,
        "paths": paths,
        "goldSpots": [[round(x, 2), round(y, 2)] for x, y in (project(stage, *g) for g in gold_spots(stage))],
        "roadTiles": [[i, j, k] for (i, j), k in sorted(road_tiles(stage).items())],
    }


# --------------------------------------------------------------------------
# Mayor Campaign (docs/mayor-contract.md sections 1-2): districts + parcels
# --------------------------------------------------------------------------
# Every tile belongs to ONE district: `core` (the old frame's developed content with the income plots, always owned)
# or one of the four expansion districts.  bg.webp shows the core developed and every district WILD; d_<id>.webp is
# the district DEVELOPED, cut along tile boundaries from a second "everything developed" render
# (tools/pack_districts.py).  A tile is `core` when its centre lies in one of REGIONS[stage]["core"] rects (frame px),
# else north (centre above REGIONS["north"]), south (below REGIONS["south"]), west / east (left / right half).
# DISTRICTS is the list order in city.json = the draw order of the d_ layers (back to front).
DISTRICTS = ("north", "west", "east", "south")
PARCEL_TILES = {"S": 1.5, "L": 3.0}       # pad side in tiles
LZ = 0.07                                 # top of every parcel pad / sprite pad (world units)
TAP_K = 0.8                               # tap rect = central 80 % of the pad width, top of the tallest sprite -> 80 % of the front
PARCEL_TOP = {"S": 340.0, "L": 545.0}     # px above the anchor of the tallest sprite (replaced by the rendered sprites)

REGIONS = {
    1: dict(core=[(420, 1480, 1980, 3160), (640, 960, 1860, 3640)], north=960, south=3640),
    2: dict(core=[(420, 1450, 1980, 3300), (480, 1080, 1920, 3650)], north=1080, south=3650),
    3: dict(core=[(420, 1380, 1980, 3340), (480, 1000, 1920, 3600)], north=1000, south=3600),
}

# Extra streets (axis, fixed, lo, hi) = tiles (p, fixed) along gx or (fixed, p) along gy, p in [lo, hi].  Like the lane
# roads (which run on to the frame edges) they are baked on core tiles in both worlds and on district tiles only in
# the developed one (a bought district "builds" its streets).
STREETS = {
    1: [("gx", -10, -22, 0), ("gy", -11, -9, 4), ("gx", 17, 6, 26)],
    2: [("gx", -15, -17, -6), ("gy", -14, -18, -9), ("gy", 14, 12, 24), ("gx", 21, 11, 18)],
    3: [("gx", -12, -19, -10), ("gy", -14, -17, -8), ("gx", 17, 7, 15), ("gy", 15, 12, 17)],
}

# parcels: (district, size, gx, gy) - list index = parcel index (core first, most visible first)
PARCELS = {
    1: [("core", "S", -4.25, -4.5), ("core", "S", -6.25, -3.0), ("core", "S", -3.25, -6.25), ("core", "S", 11.0, 11.0),
        ("core", "S", 9.25, 12.25), ("core", "S", 12.25, 9.25), ("north", "S", -14.0, -11.5), ("north", "S", -11.0, -11.5),
        ("north", "S", -8.0, -11.5), ("west", "S", -9.0, -2.25), ("west", "S", 2.5, 10.75), ("west", "S", 7.75, 15.0),
        ("east", "S", -2.0, -8.0), ("east", "S", 2.75, -4.5), ("east", "S", 8.75, 1.25), ("south", "S", 14.0, 16.0),
        ("south", "S", 17.0, 16.0), ("south", "S", 20.0, 16.0)],
    2: [("core", "S", -6.5, -2.25), ("core", "S", -5.0, -3.5), ("core", "S", -3.75, -5.0), ("core", "S", -0.75, -4.75),
        ("core", "S", 9.75, 14.0), ("core", "S", 11.25, 12.75), ("core", "S", 12.5, 11.25), ("core", "S", 13.75, 9.75),
        ("north", "S", -13.25, -6.5), ("north", "S", -11.75, -9.0), ("north", "S", -9.5, -11.25), ("north", "S", -7.0, -12.75),
        ("west", "S", -9.0, -0.75), ("west", "S", -4.75, 3.5), ("west", "S", -0.25, 8.0), ("west", "S", 4.25, 12.5),
        ("east", "S", -1.25, -8.5), ("east", "S", 3.0, -4.25), ("east", "S", 7.5, 0.25), ("east", "S", 12.0, 4.75),
        ("south", "L", 17.0, 18.75), ("south", "S", 12.5, 19.25), ("south", "S", 17.75, 14.25), ("south", "S", 19.25, 12.75)],
    3: [("core", "S", -6.5, -2.25), ("core", "S", -5.0, -3.5), ("core", "S", -3.75, -5.0), ("core", "S", -1.0, -5.0),
        ("core", "S", 10.25, 14.5), ("core", "S", 11.5, 13.0), ("core", "S", 13.0, 11.75), ("core", "S", 14.25, 10.25),
        ("north", "S", -14.25, -5.75), ("north", "L", -11.0, -6.5), ("north", "S", -10.25, -9.75), ("north", "L", -7.0, -10.5),
        ("north", "S", -6.25, -13.75), ("west", "S", -8.5, -0.25), ("west", "S", -4.75, 3.5), ("west", "S", -1.0, 7.25),
        ("west", "S", 2.75, 11.0), ("west", "S", 6.5, 14.75), ("east", "S", -0.75, -8.0), ("east", "S", 3.0, -4.25),
        ("east", "S", 7.5, 0.25), ("east", "S", 11.25, 4.0), ("east", "S", 15.0, 7.75), ("south", "L", 18.25, 18.75),
        ("south", "S", 12.5, 20.75), ("south", "S", 14.0, 19.25), ("south", "S", 18.75, 14.5), ("south", "S", 20.25, 13.0)],
}

# for-sale board of every district (grid point on wild ground near the core boundary)
SIGNS = {
    1: {"north": (-9.25, -8.75), "west": (-6.25, 1.25), "east": (3.25, -3.25), "south": (13.5, 14.0)},
    2: {"north": (-8.5, -8.0), "west": (-6.0, 1.25), "east": (0.75, -5.5), "south": (14.25, 14.75)},
    3: {"north": (-8.0, -7.5), "west": (-2.5, 4.75), "east": (4.75, -1.75), "south": (14.75, 15.25)},
}


def _cache(fn):
    memo = {}

    def f(*a):
        if a not in memo:
            memo[a] = fn(*a)
        return memo[a]
    f.cache = memo
    return f


@_cache
def district_of(stage, i, j):
    """District id of tile (i, j) (the tile covers [i, i+1] x [j, j+1])."""
    cx, cy = project(stage, i + 0.5, j + 0.5)
    r = REGIONS[stage]
    for (x0, y0, x1, y1) in r["core"]:
        if x0 <= cx < x1 and y0 <= cy < y1:
            return "core"
    if cy < r["north"]:
        return "north"
    if cy >= r["south"]:
        return "south"
    return "west" if cx < FRAME_W / 2 else "east"


def px_to_grid(stage, x, y):
    x0, y0 = origin(stage)
    u, v = (x - x0) / (TW / 2), (y - y0) / (TW / 4)
    return ((u + v) / 2, (v - u) / 2)


def district_at(stage, x, y):
    """District of the ground point under frame pixel (x, y)."""
    gx, gy = px_to_grid(stage, x, y)
    return district_of(stage, math.floor(gx), math.floor(gy))


@_cache
def tile_range(stage, pad=3):
    pts = [px_to_grid(stage, x, y) for x in (0, FRAME_W) for y in (0, FRAME_H)]
    return (math.floor(min(p[0] for p in pts)) - pad, math.ceil(max(p[0] for p in pts)) + pad,
            math.floor(min(p[1] for p in pts)) - pad, math.ceil(max(p[1] for p in pts)) + pad)


@_cache
def district_tiles(stage):
    """{(i, j): district} of every tile whose diamond touches the frame."""
    i0, i1, j0, j1 = tile_range(stage)
    out = {}
    for i in range(i0, i1 + 1):
        for j in range(j0, j1 + 1):
            cx, cy = project(stage, i + 0.5, j + 0.5)
            if -TW / 2 <= cx <= FRAME_W + TW / 2 and -TW / 4 <= cy <= FRAME_H + TW / 4:
                out[(i, j)] = district_of(stage, i, j)
    return out


def road_strips(stage):
    """All road strips (axis, fixed tile, lo, hi): the lane roads run on to the frame edges, plus STREETS."""
    i0, i1, j0, j1 = tile_range(stage)
    out = []
    for lane in range(len(cells(stage))):
        p = lane_path(stage, lane)
        f = math.floor(p["fixed"])
        out.append(("gx", f, i0, i1) if p["alongGx"] else ("gy", f, j0, j1))
    return out + list(STREETS.get(stage, []))


def walk_tiles(stage):
    out = set()
    for lane in range(len(cells(stage))):
        for k in range(61):
            gx, gy = path_point(stage, lane, -0.06 + 1.12 * k / 60)
            out.add((math.floor(gx), math.floor(gy)))
    return out


def parcel_tiles(stage, margin=0.3):
    """Tiles within `margin` of a parcel pad (no road, no decor there)."""
    out = set()
    for p in parcels(stage):
        h = p["tiles"] / 2 + margin
        for i in range(math.floor(p["gx"] - h), math.floor(p["gx"] + h) + 1):
            for j in range(math.floor(p["gy"] - h), math.floor(p["gy"] + h) + 1):
                if i < p["gx"] + h and i + 1 > p["gx"] - h and j < p["gy"] + h and j + 1 > p["gy"] - h:
                    out.add((i, j))
    return out


@_cache
def world_roads(stage, mode):
    """Road tiles {(i, j): kind (1 along gx, 2 along gy, 3 crossing)}.  'dev' = everything developed: the lane roads
    run from their walk outwards until the frame edge or the first parcel in the way (the road ends at the lot), plus
    STREETS.  'wild' = the same tiles restricted to the core (so the core is identical in both worlds)."""
    tiles = district_tiles(stage)
    cs = cells(stage)
    walk = walk_tiles(stage)
    blocked = parcel_tiles(stage) - walk
    out = {}

    def add(t, axis):
        out[t] = out.get(t, 0) | (1 if axis == "gx" else 2)

    nlanes = len(cs)
    for n, (axis, fixed, lo, hi) in enumerate(road_strips(stage)):
        seq = [((p, fixed) if axis == "gx" else (fixed, p)) for p in range(lo, hi + 1)]
        if n < nlanes:                                  # lane road: grow outwards from its walk
            idx = [k for k, t in enumerate(seq) if t in walk]
            a, b = (min(idx), max(idx)) if idx else (0, len(seq) - 1)
            keep = list(range(a, b + 1))
            for rng in (range(a - 1, -1, -1), range(b + 1, len(seq))):
                for k in rng:
                    if seq[k] in blocked or seq[k] not in tiles:
                        break
                    keep.append(k)
            run = [seq[k] for k in keep]
        else:
            run = [t for t in seq if t in tiles and t not in blocked]
        for t in run:
            if t in tiles and not _footprint_hit(t[0], t[1], cs):
                add(t, axis)
    if mode != "dev":
        out = {t: k for t, k in out.items() if tiles[t] == "core"}
    return out


def parcels(stage):
    """Parcels of [stage]: dicts i, district, size ('S'|'L'), tiles (pad side), gx, gy, anchor (frame px), top (px)."""
    out = []
    for i, (dist, size, gx, gy) in enumerate(PARCELS.get(stage, [])):
        out.append(dict(i=i, district=dist, size=size, tiles=PARCEL_TILES[size], gx=gx, gy=gy,
                        anchor=project(stage, gx, gy), top=PARCEL_TOP[size]))
    return out


def parcel_rect(p, top=None, k=TAP_K):
    """Tap rect [x, y, w, h] (frame px): central k of the pad width, from `top` px above the anchor (tallest sprite of
    that size) down to k of the pad's front half."""
    ax, ay = p["anchor"]
    hw, hh = p["tiles"] * TW / 2, p["tiles"] * TW / 4
    t = p["top"] if top is None else top
    x0, x1, y0, y1 = ax - hw * k, ax + hw * k, ay - t, ay + hh * k
    return [round(x0, 1), round(y0, 1), round(x1 - x0, 1), round(y1 - y0, 1)]


def districts(stage):
    """[{id, layer, anchor, rect, signAnchor}] in DISTRICTS order (core first); rect = bbox of the district's tiles in
    the frame, anchor = centre of its parcels (camera focus), signAnchor = foot of the for-sale board."""
    tiles = district_tiles(stage)
    ps = parcels(stage)
    out = []
    for did in ("core",) + DISTRICTS:
        xs, ys = [], []
        for (i, j), d in tiles.items():
            if d != did:
                continue
            cx, cy = project(stage, i + 0.5, j + 0.5)
            xs += [cx - TW / 2, cx + TW / 2]
            ys += [cy - TW / 4, cy + TW / 4]
        if not xs:
            continue
        x0, y0 = max(0.0, min(xs)), max(0.0, min(ys))
        x1, y1 = min(float(FRAME_W), max(xs)), min(float(FRAME_H), max(ys))
        mine = [p["anchor"] for p in ps if p["district"] == did]
        if did == "core":
            anchor = PLAY_CENTER
        elif mine:
            anchor = (sum(a[0] for a in mine) / len(mine), sum(a[1] for a in mine) / len(mine))
        else:
            anchor = ((x0 + x1) / 2, (y0 + y1) / 2)
        sg = SIGNS.get(stage, {}).get(did)
        sign = project(stage, *sg) if sg else anchor
        out.append({"id": did, "layer": None if did == "core" else "d_" + did,
                    "anchor": [round(anchor[0], 1), round(anchor[1], 1)],
                    "rect": [round(x0, 1), round(y0, 1), round(x1 - x0, 1), round(y1 - y0, 1)],
                    "signAnchor": [round(sign[0], 1), round(sign[1], 1)]})
    return out


def city_json(stage, layers, tops=None):
    """assets/stages/stageN/city.json (schema v2).  layers = {name: {x, y, w, h}} of the d_ layers (frame px),
    tops = {"S": px, "L": px} height of the tallest sprite of each parcel size above its anchor (customers.json)."""
    tops = tops or {}
    ps = []
    for p in parcels(stage):
        ax, ay = p["anchor"]
        ps.append({"i": p["i"], "size": p["size"], "district": p["district"], "anchor": [round(ax, 2), round(ay, 2)],
                   "rect": parcel_rect(p, tops.get(p["size"]))})
    ls = []
    for d in DISTRICTS:
        n = "d_" + d
        if n in layers:
            r = layers[n]
            ls.append({"name": n, "file": n + ".webp", "x": r["x"], "y": r["y"], "w": r["w"], "h": r["h"]})
    return {"version": 2, "frame": [FRAME_W, FRAME_H], "districts": districts(stage), "parcels": ps, "layers": ls}


def check_core(stage):
    """Every walk tile and plot pad tile must be core (returns a list of problems)."""
    bad = []
    for lane in range(len(cells(stage))):
        for s in range(31):
            gx, gy = path_point(stage, lane, -0.06 + 1.12 * s / 30)
            t = (math.floor(gx), math.floor(gy))
            if district_of(stage, *t) != "core":
                bad.append("walk %d tile %s" % (lane, t))
    for gx, gy in cells(stage):
        for i in range(gx - 1, gx + 1):
            for j in range(gy - 1, gy + 1):
                if district_of(stage, i, j) != "core":
                    bad.append("plot tile %s" % ((i, j),))
    return sorted(set(bad))


if __name__ == "__main__":
    for s in STAGES:
        d = scene_json(s)
        print(f"stage {s}: origin={tuple(round(v, 1) for v in origin(s))} plots={[p['anchor'] for p in d['plots']]}")
        print("   paths:", [(p['alongGx'], p['sign']) for p in d['paths']], "roads:", len(d['roadTiles']))
        print("   core problems:", check_core(s))
        print("   parcels:", [(p["district"], p["size"], [round(v) for v in p["anchor"]]) for p in parcels(s)])
