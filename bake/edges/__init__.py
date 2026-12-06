from __future__ import annotations

from bake import map_seed

SCHEMA = 1


def table(map_folder):
    seed = map_seed.read(map_folder)
    return {"schema": SCHEMA, "rooms": len(seed.rooms)}
