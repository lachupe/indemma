#!/usr/bin/env python3
from __future__ import annotations

import os
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake.room_tiles import rooms  # noqa: E402

if __name__ == "__main__":
    sys.exit(rooms.main(sys.argv))
