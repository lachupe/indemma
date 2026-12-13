"""The ground the layout layers read while they lay out (GroundChoice, bake/ground/ground_choice.gd, over GroundHeight,
src/shared/map/height/ground_height.gd): the layout's own ground object, `layout.ground`. The land is one of GroundHeight.Source;
the readers here answer for a ground without land (Source.NONE, 3l's run) and refuse any other."""
from __future__ import annotations

import math

from bake.layout_py import map_layout

NONE, SAMPLER, FINE = 0, 1, 2
LEVEL_HEIGHT = 4.6


class LandNotPorted(NotImplementedError):
    pass


def _source(layout):
    source = layout.ground.land.source
    if source != NONE:
        raise LandNotPorted("the layout's ground has land (source %d): only a ground without land is ported" % source)
    return source


def has_land(layout):
    return _source(layout) != NONE


def at_cell(layout, cell):
    _source(layout)
    return 0.0


def land_under(layout, id):
    _source(layout)
    return 0.0


def raise_of(layout, id):
    _source(layout)
    lifts = layout.lifted.lifts
    if lifts and id in lifts:
        return lifts[id]
    elevation = layout.land.elevation
    if not elevation:
        return 0.0
    return elevation.get(id, 0.0)


def same_band(layout, a, b):
    lifts = layout.lifted.lifts
    if not lifts:
        return True
    la = lifts.get(a, 0.0)
    lb = lifts.get(b, 0.0)
    if la == lb:
        return True
    return abs(la - lb) < LEVEL_HEIGHT * 0.5 * min(map_layout.scale_of(layout, a), map_layout.scale_of(layout, b))


def seated_floor(layout, baked, id):
    if not math.isnan(baked) or not map_layout.realised(layout, id):
        return baked
    drawn = map_layout.space(layout, map_layout.space_of(layout, id)).get("drawn")
    return float(drawn["ground"]) + raise_of(layout, id) if isinstance(drawn, dict) else math.nan


def room_floor(layout, id):
    _source(layout)
    stood = seated_floor(layout, math.nan, id)
    return land_under(layout, id) + raise_of(layout, id) if math.isnan(stood) else stood


def relative_elevation(layout, id, in_town):
    if in_town and str(map_layout.elevation_record(layout, id).get("origin", "")) == "hand":
        return 0.0
    return float(layout.land.elevation.get(id, 0.0))


def entrance_lift(layout, id):
    space = map_layout.space_of(layout, id)
    spaces = layout.frames.spaces
    if space == map_layout.WORLD or space not in spaces \
            or not (bool(spaces[space].get("open", False)) or map_layout.miniature_space(layout, space)):
        return 0.0
    in_town = map_layout.drawn_frame(layout, spaces[space]["parent"]) != map_layout.WORLD
    into = str(spaces[space].get("front", {}).get("to", ""))
    return relative_elevation(layout, id, in_town) - relative_elevation(layout, into, in_town)
