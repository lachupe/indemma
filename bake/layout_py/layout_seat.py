"""LayoutSeat (bake/layout/layout_seat.gd) over the layout state: a miniature space's rooms taken out of their drawn frame."""
from __future__ import annotations

import math

from bake.layout_py import map_layout, rect_index


def unrealise(layout):
    rects = layout.rects
    if not rects.realised:
        layout.lifted.lifts.clear()
        return
    for room in rects.realised:
        frame = rects.realised[room]
        index = map_layout.own_world_cells(layout) if frame == map_layout.WORLD else layout.frames.cells.get(frame, {})
        rect_index.leave(index, room, map_layout.cells_under(layout, room))
        authored = rects.authored[room]
        layout.places.local[room] = authored["cell"]
        if authored["centre"] is not None:
            rects.centres[room] = authored["centre"]
        else:
            rects.centres.pop(room, None)
        if authored["size"] is not None:
            rects.sizes[room] = authored["size"]
        else:
            rects.sizes.pop(room, None)
        if not math.isnan(float(authored["scale"])):
            rects.scales[room] = float(authored["scale"])
        else:
            rects.scales.pop(room, None)
    rects.realised.clear()
    rects.authored.clear()
    layout.lifted.lifts.clear()
    layout.lifted.subs.clear()


def realise(layout):
    raise NotImplementedError("LayoutSeat.realise is the G3 port (layer 4b)")
