"""FoundMatch (tools/found_gd/layout/found_match.gd), the part the found tool's land verb and a load read: a space's placement answer as found_land.json
keeps it (placements: the fit beside its anchor, the place it was searched at) and whether a stored answer still holds for the space a load
lays out (placed_holds). match_ids and same_family (the found tool's run, FEAT.605's steps 1/1s) are not ported yet: they belong here."""
from __future__ import annotations

from bake.layout_py import godot_math as gm
from bake.layout_py import overlay_load, space_schema
from bake.layout_py.godot_values import Vector3i

FIT = "fit"
SCALE_STEP = 0.001


def placed_was(layout, record):
    from bake.layout_py import map_layout as ml
    cell = ml.cell_of(layout, space_schema.front_room(record))
    box = record.get("box", {})
    low, high = box.get("low", Vector3i(0, 0, 0)), box.get("high", Vector3i(0, 0, 0))
    was = {"front": [cell[0], cell[1], cell[2]], "rooms": len(record.get("members", [])),
           "box": [[low[0], low[1], low[2]], [high[0], high[1], high[2]]]}
    stair = space_schema.front_stair(record)
    if stair:
        was["way"] = stair
    else:
        was["side"] = space_schema.front_side(record)
    return was


def stored_family(stored):
    return str(stored.get("family", ""))


def placements(layout, portable):
    from bake.layout_py import map_layout as ml
    answers = {}
    for space, answer in layout.fit_answers.items():
        fit = answer["fit"]
        placed = {"by": FIT, "fit": list(fit), "was": placed_was(layout, ml.space(layout, space))}
        if len(fit) == 4:
            placed["scale"] = gm.snappedf(float(answer["scale"]), SCALE_STEP)
        answers[str(portable(str(space)))] = placed
    return answers


def placed_holds(layout, record, placed):
    return overlay_load.same(placed.get("was"), placed_was(layout, record))
