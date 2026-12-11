#!/usr/bin/env python3
"""CLI of the readings' blocked sides (the library, its documentation and its usage text are bake/inputs/readings_sides.py).

    python3 tools/readings_sides.py [--map=$MUME_MAP] [--out=data/overlays/readings_sides.json]
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake.inputs.readings_sides import main  # noqa: E402

if __name__ == '__main__':
    sys.exit(main())
