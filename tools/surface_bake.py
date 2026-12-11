#!/usr/bin/env python3
"""The surface bake as a command (the library is bake/surface/surface_bake.py, docs/current/bake-pipeline.md, "The surface").

    python3 tools/surface_bake.py --inputs DUMP --mode release --save DIR     # re-run from the bake's dump (world_bake --surface-dump)
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake.surface import surface_bake  # noqa: E402

if __name__ == "__main__":
    surface_bake.pin_hash_seed()
    sys.exit(surface_bake.main())
