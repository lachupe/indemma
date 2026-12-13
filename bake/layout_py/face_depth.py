"""FaceDepth (bake/ground/face_depth.gd): how deep the face of a step down or up to a neighbour stands into a room's side
(MapElevation.across), as the way rules keep their spots off it. The land's own face reads the land: with land it raises (3l has none)."""
from __future__ import annotations

from bake.layout_py import elevation_read, map_elevation, map_layout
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
    if map_layout.frame_of(layout, rid) != map_layout.WORLD or not map_layout.has_land(layout):
        return 0.0
    raise map_layout.Unported("FaceDepth.land_face_depth reads the land: the land steps' (6w, 8s)")
