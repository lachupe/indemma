"""The floor reads of GroundChoice (bake/ground/ground_choice.gd over src/shared/map/height/ground_height.gd) as the layout step
asks them: no land (step 3l lays the map out before the land is drawn), so a floor is the drawn space's ground or the elevation."""
from __future__ import annotations

import math

from bake.layout_py import map_layout

NONE, SAMPLER, FINE = 0, 1, 2


class LandAsked(NotImplementedError):
    pass


def has_land(layout):
    return layout.ground.land.source != NONE


def _no_land(layout):
    if has_land(layout):
        raise LandAsked("the layout port reads no land: GroundHeight with a land source is the land steps' (6w, 8s)")


def raise_of(layout, rid):
    _no_land(layout)
    lifts = layout.lifted.lifts
    if lifts and rid in lifts:
        return lifts[rid]
    elevation = layout.land.elevation
    if not elevation:
        return 0.0
    return elevation.get(rid, 0.0)


def land_under(layout, rid):
    _no_land(layout)
    return 0.0


def seated_floor(layout, rid):
    if not map_layout.realised(layout, rid):
        return math.nan
    drawn = map_layout.space(layout, map_layout.space_of(layout, rid)).get("drawn")
    return float(drawn["ground"]) + raise_of(layout, rid) if isinstance(drawn, dict) else math.nan


def ground_under(layout, rid):
    stood = seated_floor(layout, rid)
    return land_under(layout, rid) if math.isnan(stood) else stood - raise_of(layout, rid)


def room_floor(layout, rid):
    stood = seated_floor(layout, rid)
    return land_under(layout, rid) + raise_of(layout, rid) if math.isnan(stood) else stood


def space_level(layout, sid):
    _no_land(layout)
    return math.nan


def space_meets(layout, sid):
    _no_land(layout)
    return []
