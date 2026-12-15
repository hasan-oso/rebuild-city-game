"""Rework R5: scene definition of the two new cities (4 = port, 5 = green valley), pure Python (no bpy).

Import this module BEFORE the renderers: it extends the dicts of tools/scene_def.py (STAGES, REGIONS, STREETS, PARCELS,
SIGNS) in place, so every existing job (`scene_def.parcels(4)`, `city_json(4, ...)`, `district_of(4, ...)`) works for
stages 4 and 5 without editing the published stages.  Both cities use the five plot cells of city 3 (same camera origin),
the districts / regions of city 3, and more parcels than city 3 (28): 34 in the port, 38 in the green valley.

    python tools/scene_def_r5.py            # prints the parcel tables and checks them (gaps, roads, plots, frame)
"""
import math

import scene_def as SD

STAGES_R5 = {
    4: dict(env="port", buildings=["fishery", "tradehouse", "shipyard", "ferry", "harbour"]),
    5: dict(env="green", buildings=["greenhouse", "ecomarket", "solarfarm", "techlab", "ecotower"]),
}

# extra parcels (district, size, gx, gy) added to the 28 parcels of city 3 (index 0..27 are the same places)
EXTRA = {
    4: [("core", "S", 0.25, 0.75), ("core", "S", -7.0, -6.75), ("north", "S", -4.25, -11.75), ("west", "S", 0.75, 9.25),
        ("east", "S", 13.25, 5.75), ("south", "S", 16.0, 22.5)],
    5: [("core", "S", 0.25, 0.75), ("core", "S", -7.0, -6.75), ("north", "S", -4.25, -11.75), ("west", "S", 0.75, 9.25),
        ("east", "S", 13.25, 5.75), ("south", "S", 16.0, 22.5), ("north", "S", -12.25, -3.75), ("east", "S", 1.25, -6.25),
        ("south", "S", 22.0, 16.5), ("core", "S", -3.5, 0.0)],
}


def install():
    for st, d in STAGES_R5.items():
        SD.STAGES[st] = d
        SD.REGIONS[st] = SD.REGIONS[3]
        # no streets across the sea / river of the north band; the green valley has no extra streets at all (lake in the south)
        SD.STREETS[st] = SD.STREETS[3][2:] if st == 4 else []
        SD.SIGNS[st] = SD.SIGNS[3]
        SD.PARCELS[st] = list(SD.PARCELS[3]) + EXTRA[st]


install()


def problems(stage):
    """Gap / road / plot / frame checks of the parcel table of [stage]."""
    out = []
    ps = SD.parcels(stage)
    roads = SD.world_roads(stage, "dev")
    cs = SD.cells(stage)
    for p in ps:
        ax, ay = p["anchor"]
        if p["i"] >= 28 and not (150 <= ax <= SD.FRAME_W - 150 and p["top"] + 120 <= ay <= SD.FRAME_H - 160):
            out.append("parcel %d outside the frame (%.0f, %.0f)" % (p["i"], ax, ay))
        h = p["tiles"] / 2 + 0.05
        for i in range(math.floor(p["gx"] - h), math.floor(p["gx"] + h) + 1):
            for j in range(math.floor(p["gy"] - h), math.floor(p["gy"] + h) + 1):
                if i < p["gx"] + h and i + 1 > p["gx"] - h and j < p["gy"] + h and j + 1 > p["gy"] - h:
                    if (i, j) in roads:
                        out.append("parcel %d on road tile %s" % (p["i"], (i, j)))
                    if SD._footprint_hit(i, j, cs):
                        out.append("parcel %d on a plot tile %s" % (p["i"], (i, j)))
        if SD.district_of(stage, math.floor(p["gx"]), math.floor(p["gy"])) != p["district"]:
            out.append("parcel %d is not in its district %s" % (p["i"], p["district"]))
    for a in ps:
        for b in ps:
            if a["i"] < b["i"]:
                d = math.hypot(a["gx"] - b["gx"], a["gy"] - b["gy"])
                need = (a["tiles"] + b["tiles"]) / 2 + 0.4
                if d < need:
                    out.append("parcels %d and %d too close (%.2f < %.2f)" % (a["i"], b["i"], d, need))
    return out


if __name__ == "__main__":
    for st in (4, 5):
        ps = SD.parcels(st)
        print("stage", st, len(ps), "parcels")
        for p in ps[28:]:
            print("   ", p["i"], p["district"], p["size"], [round(v) for v in p["anchor"]])
        print("   problems:", problems(st))
