"""MapPresentation's layout reads (bake/rooms/map_presentation.gd): raised_face, whether a side of a room shows a raised face, the
one rule 3l (the layout's emit) and 6e (the land faces, FEAT.601) ask."""
from __future__ import annotations

from bake.layout_py import elevation_read, ground_choice, map_elevation, map_layout


def raised_face(view, layout, rid, side):
    step = map_elevation.across(view, layout, rid, side)
    higher = ""
    if bool(step.get("face", False)):
        higher = str(step["room"]) if float(step["rise"]) > 0.0 else rid
    elif not step and abs(ground_choice.raise_of(layout, rid)) > elevation_read.SAME:
        higher = rid
    return bool(higher) and str(map_layout.elevation_record(layout, higher).get("kind", "")) != "tree"
