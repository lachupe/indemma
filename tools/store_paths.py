#!/usr/bin/env python3
"""Where the files kept outside git are (CLI; the library is bake/shared/paths.py, which documents the folders and records).

    tools/store_paths.py [meshy|images|tripo|downloads|storage|keep|repo|knowledge|reports|readings-runs|readings-sides|height-field|map|pandora|cache|scratch|arda|common|beside|machine]
    tools/store_paths.py sibling NAME   a checkout beside the main one by its Indemma name, else its old one
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake.shared.paths import main  # noqa: E402

if __name__ == '__main__':
    main()
