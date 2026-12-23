"""How deep a room's four sides stand into it for its ways (RoomWays.wall_depths): the side's boundary (the rooms rules' boundary with
the land's answers), a wall kit of its masonry or cave family, a canopy round a room up a tree, and the land's face (the layout's
`fd`, LandLayout.face_depth)."""
from __future__ import annotations

from bake.room_rules import wall_packs
from bake.room_rules.room_facts import look, presentation
from bake.room_rules.side_records import boundary
from bake.shared import way_shape as ws


def wall_depths(ctx, rid):
    w = ctx.w
    masonry = str(w.resolve(rid).get("masonry", look.default_family(w.catalogue.field(rid, "terrain", ""))))
    aloft = presentation.stands_aloft(w, rid)
    result = []
    for side in range(4):
        side_boundary = boundary.boundary(w, rid, side, ctx.land)
        kind = str(side_boundary["kind"])
        family = presentation.cave_masonry(w, rid, side)
        kit = (bool(family) and kind != "none" and wall_packs.available(family)) or (kind == "stone" and wall_packs.available(masonry))
        depth = ws.wall_open()
        if aloft and not bool(side_boundary["door"]) and kind != "none":
            depth = ws.number("wall_canopy")
        elif kit:
            depth = ws.number("wall_kit")
        elif kind in ("rock", "hedge"):
            depth = ws.wall_natural()
        result.append(max(float(depth), ctx.laid.face_depth(rid, side)))
    return result
