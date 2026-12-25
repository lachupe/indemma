STEP = 0.02
LAND_UNDER = 0.3
EASE_RANKS = 3

LAYERS = (
    ("land", None),
    ("model_floor", -4),
    ("surround_ground", -3),
    ("foundation", -2),
    ("frame_land", -1),
    ("foot_ground", -1),
    ("plate", 0),
    ("pad", 0),
    ("deck", 0),
    ("way_piece", 0),
    ("prop_base", 0),
    ("water", 0),
    ("shell_floor", 0),
    ("well", 1),
    ("apron", 1),
    ("cover", 2),
    ("water_sheet", 2),
    ("track", 3),
)

RANKS = {name: rank for name, rank in LAYERS}
EASE_OVER_LAND = EASE_RANKS * STEP


def offset(layer):
    rank = RANKS[layer]
    if rank is None:
        return -LAND_UNDER
    return rank * STEP
