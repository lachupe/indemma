from __future__ import annotations

from bake.edges import doorway_openings
from bake.shared import surface_rank

LAYER = "model_floor"


def own_floor(file):
    return doorway_openings.document().get("floors", {}).get(file)


def seated(file, foot, walked, scale=1.0):
    own = own_floor(file)
    if not own:
        return foot
    low, high = (foot + height * scale for height in own)
    over = walked + max(surface_rank.offset(name) for name in surface_rank.RANKS) + surface_rank.STEP
    under = walked + surface_rank.offset(LAYER)
    return foot if high <= under or low >= over else under - own[1] * scale
