#!/usr/bin/env python3
"""CLI of the room readings (the library, its documentation and its usage text are bake/inputs/room_reading.py)."""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake.inputs.room_reading import main  # noqa: E402

if __name__ == '__main__':
    sys.exit(main())
