#!/usr/bin/env python3
"""CLI of the native build cache (the library is bake/shared/native_cache.py).

    tools/native_cache.py flags     print the parity flags, with semicolons (a CMake list)
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake.shared.native_cache import main  # noqa: E402

if __name__ == "__main__":
    main(sys.argv[1:])
