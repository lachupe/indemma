import os
import runpy
import sys

if __name__ == "__main__":
    sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
    runpy.run_module("bake.planes.planes_faces_stage", run_name="__main__", alter_sys=True)
