"""pack_districts.py for stages 4 and 5 (installs tools/scene_def_r5.py first).  Usage as pack_districts.py."""
import os
import runpy
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import scene_def_r5  # noqa: F401,E402

runpy.run_path(os.path.join(HERE, "pack_districts.py"), run_name="__main__")
