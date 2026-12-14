"""LayoutSeat.realise() and unrealise() (tools/found_gd/layout/layout_seat.gd): the rooms of a miniature space drawn into the frame that shows
it (their authored cells and rects kept), and taken back."""
from __future__ import annotations

import math

from bake.layout_py import godot_math as gm
from bake.layout_py import ground_choice
from bake.layout_py import map_layout as ml
from bake.layout_py import rect_index
from bake.layout_py import storeys
from bake.layout_py.godot_values import Vector2
from bake.shared import grid


def unrealise(layout):
    rects = layout.rects
    if not rects.realised:
        layout.lifted.lifts.clear()
        return
    for room, frame in rects.realised.items():
        index = ml.own_world_cells(layout) if frame == ml.WORLD else layout.frames.cells.get(frame, {})
        rect_index.leave(index, room, ml.cells_under(layout, room))
        authored = rects.authored[room]
        layout.places.local[room] = authored["cell"]
        if isinstance(authored["centre"], Vector2):
            rects.centres[room] = authored["centre"]
        else:
            rects.centres.pop(room, None)
        if isinstance(authored["size"], Vector2):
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
    unrealise(layout)
    spaces = layout.frames.spaces
    rects = layout.rects
    places = layout.places
    for id in layout.frames.order:
        record = spaces[id]
        if not ml.miniature_space(layout, id):
            record.pop("drawn", None)
            continue
        parent = record["parent"]
        front_room = str(ml.front_way(layout, id)["room"])
        frame = ml.drawn_frame(layout, parent)
        into = rect_index.frame_in(layout, id, frame)
        height = gm.basis_get_scale(gm.transform_basis(into))[1]
        front_level = int(record.get("front_level", 0))
        if ml.miniature_space(layout, parent) and "drawn" in spaces[parent]:
            drawn = dict(spaces[parent]["drawn"])
        else:
            drawn = {"frame": frame, "storey": ml.storey_of(layout, front_room),
                     "ground": float(record.get("land", 0.0)) + float(record.get("relief", 0.0))}
        record["drawn"] = drawn
        if frame != ml.WORLD and frame not in layout.frames.cells:
            layout.frames.cells[frame] = {}
        index = ml.own_world_cells(layout) if frame == ml.WORLD else layout.frames.cells[frame]
        for room in record["members"]:
            if room not in places.local:
                continue
            own_scale = ml.scale_of(layout, room)
            authored = {"cell": places.local[room], "centre": rects.centres.get(room), "size": rects.sizes.get(room),
                        "scale": float(rects.scales.get(room, math.nan))}
            rects.authored[room] = authored
            rect = rect_index.authored_rect(layout, room)
            cell = authored["cell"]
            middle = gm.rect_center(rect)
            at = gm.transform_xform(into, gm.v3(middle[0] * grid.CELL_UNITS, cell[2] * grid.LEVEL_HEIGHT + ground_choice.entrance_lift(layout, room),
                                                -middle[1] * grid.CELL_UNITS))
            basis = gm.transform_basis(into)
            east = gm.basis_xform(basis, gm.v3(rect.w, 0.0, 0.0))
            north = gm.basis_xform(basis, gm.v3(0.0, 0.0, -rect.h))
            size = gm.v2(abs(east[0]) + abs(north[0]), abs(east[2]) + abs(north[2]))
            centre = gm.v2(at[0] / grid.CELL_UNITS, -at[2] / grid.CELL_UNITS)
            storey = drawn["storey"]
            floor_height = at[1] - storey * grid.LEVEL_HEIGHT
            scale = gm.clampf(own_scale * height, 0.01, 1.0)
            at_cell = rect_index.centre_cell(centre, storey)
            places.local[room] = at_cell
            if gm.equal_approx2(centre, gm.v2_of(at_cell)):
                rects.centres.pop(room, None)
            else:
                rects.centres[room] = centre
            if gm.equal_approx2(size, gm.ONE2):
                rects.sizes.pop(room, None)
            else:
                rects.sizes[room] = size
            rects.scales[room] = scale
            rects.realised[room] = frame
            layout.lifted.lifts[room] = floor_height - float(drawn["ground"])
            layout.lifted.subs[room] = cell[2] - front_level
            rect_index.enter(index, room, ml.cells_under(layout, room))
    storeys.group_lifts(layout)
    storeys.frame_hand_floors(layout)
