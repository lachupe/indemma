"""Fixture edge-table serializer for Godot smoke tests (tools/lib/baked_fixture.gd)."""
from __future__ import annotations

import os

from bake.shared import game_rows
from bake.shared.gzip_io import gzip_writer


def write(data, out):
    folder = os.path.dirname(os.path.abspath(out))
    os.makedirs(folder, exist_ok=True)
    if os.path.islink(out):
        os.unlink(out)
    temporary = out + ".part"
    with gzip_writer(temporary, compresslevel=-1) as handle:
        handle.write(data)
    os.replace(temporary, out)
    game_rows.write(out)
