"""FaceDepth (tools/found_gd/ground/face_depth.gd): how deep the face of a step down or up to a neighbour stands into a room's side
(MapElevation.across), as the way rules keep their spots off it; with no step across, the face of the room's own lift or of the land
beside it (land_face_depth: no land, no face)."""
from __future__ import annotations

import math

from bake.layout_py import elevation_read, ground_choice, map_elevation, map_layout
from bake.layout_py import godot_math as gm
from bake.shared import relief_height as rm


def face_depth(view, layout, rid, side):
    if map_layout.realised(layout, rid) and not map_layout.in_open_space(layout, rid):
        return 0.0
    step = map_elevation.across(view, layout, rid, side)
    if not step:
        return land_face_depth(layout, rid, side)
    if not bool(step.get("face", False)) or bool(step.get("ledge", False)) or bool(step.get("climb", False)) \
            or bool(step.get("aloft", False)) or str(step.get("kind", "")) == "tree":
        return 0.0
    ground = float(step.get("ground", step.get("rise", 0.0)))
    if abs(ground) <= rm.CLIFF_LEAST:
        return 0.0
    low, high = elevation_read.CLIFF_SHOULDER
    return (elevation_read.CLIFF_REACH[2] if ground > 0.0 else min(max(0.6 + 0.25 * abs(ground), low), high)) + map_elevation.FACE_CLEAR


def land_face_depth(layout, rid, side):
    if map_layout.frame_of(layout, rid) != map_layout.WORLD or not map_layout.has_land(layout) or map_layout.in_open_space(layout, rid) \
            or elevation_read.on_grid(layout, rid):
        return 0.0
    beside = gm.add3i(map_layout.cell_of(layout, rid), map_layout.OFFSETS[side])
    if map_layout.rooms_at(layout, map_layout.WORLD, beside) or map_layout.covered(layout, map_layout.WORLD, beside):
        return 0.0
    own = ground_choice.raise_of(layout, rid)
    footprint = map_layout.footprint_level(layout, beside)
    land = (footprint if not math.isnan(footprint) else ground_choice.at_cell(layout, beside)) - ground_choice.ground_under(layout, rid)
    edge = land if not math.isnan(footprint) else land * 0.5
    faced = abs(own) > elevation_read.SAME or (math.isnan(footprint) and not elevation_read.water_level(layout, rid)
                                                and abs(edge) > map_elevation.CLIFF)
    ground = edge - own
    if not faced or abs(ground) <= rm.CLIFF_LEAST:
        return 0.0
    return (rm.CLIFF_TOE[1] if ground > 0.0 else rm.CLIFF_WANDER) + map_elevation.FACE_CLEAR
