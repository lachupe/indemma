"""MapPresentation's layout reads (tools/found_gd/rooms/map_presentation.gd): raised_face, whether a side of a room shows a raised face, the
one rule 3l (the layout's emit) and 6e (the land faces, FEAT.601) ask; boundary_closed, whether a side is closed, as the room rules'
boundary (bake/room_rules/side_records/boundary.py) answers it over a World with no land."""
from __future__ import annotations

from bake.layout_py import elevation_read, ground_choice, map_elevation, map_layout
from bake.room_rules.side_records import boundary


def raised_face(view, layout, rid, side):
    step = map_elevation.across(view, layout, rid, side)
    higher = ""
    if bool(step.get("face", False)):
        higher = str(step["room"]) if float(step["rise"]) > 0.0 else rid
    elif not step and abs(ground_choice.raise_of(layout, rid)) > elevation_read.SAME:
        higher = rid
    return bool(higher) and str(map_layout.elevation_record(layout, higher).get("kind", "")) != "tree"


def boundary_closed(w, rid, side):
    return str(boundary.boundary(w, rid, side).get("kind", "none")) != "none"
