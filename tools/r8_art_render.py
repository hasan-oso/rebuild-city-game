"""Rework R5 entry point: renders the new parcel sprites (and, with --only world / layers, the worlds of cities 4 and 5).

    blender.exe --background --python tools/render_r5.py -- --models %USERPROFILE%/art-src --assets <staging-assets> ^
        --tmp <scratch> --only buildings [--sprites b_dock,b_terminal] [--samples 48]

It is tools/render_stage.py with the R5 builders (tools/r5_models.py) registered into parcel_models.BUILDERS and the R5
scenes (tools/scene_def_r5.py) installed, so nothing of the published pipeline is edited.  Point --assets at a STAGING folder:
the sprite job merges its entries into <assets>/sprites/customers.json; the new WebP files and that json are then copied
(json as assets/sprites/customers_r5.json) into the game.
"""
import os
import sys

TOOLS = os.path.dirname(os.path.abspath(__file__))
if TOOLS not in sys.path:
    sys.path.insert(0, TOOLS)

import scene_def_r5  # noqa: F401,E402  (stages 4 and 5 into scene_def)
import parcel_models as PM  # noqa: E402
import stage_buildings  # noqa: F401,E402  (registers the shipped extra builders first)
import r5_models  # noqa: E402
import r8_art_models  # noqa: E402

PM.BUILDERS.update(r5_models.BUILDERS)
PM.BUILDERS.update(r8_art_models.BUILDERS)
PM.LEVELS.update(r5_models.LEVELS)
PM.LEVELS.update(r8_art_models.LEVELS)
PM.SIZE.update(r5_models.SIZE)

import stage_world as SW  # noqa: E402

# worlds of the two new cities: own recipes (harbour, green valley) in tools/r5_worlds.py
import r5_worlds  # noqa: E402

r5_worlds.install()
import stage_jobs  # noqa: E402
import r5_lanes  # noqa: E402

r5_lanes.install()
import r5_ambient  # noqa: E402

r5_ambient.install()

_sub_run = SW.subprocess.run


def _run(cmd, *a, **k):
    # the district packer runs in system Python: give it the R5 scenes
    cmd = [os.path.join(TOOLS, "pack_districts_r5.py") if str(c).endswith("pack_districts.py") else c for c in cmd]
    return _sub_run(cmd, *a, **k)


SW.subprocess.run = _run

import render_stage  # noqa: E402

if __name__ == "__main__":
    render_stage.main()
