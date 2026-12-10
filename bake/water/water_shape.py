"""The shape of a room of water's stand on the fine grid (FIX.295; the user at 110836 Curve in the River, 2026-10-25, of the river's
rectangular, cell-cornered water and square pits: "And then there are some squares").

The planes stage keeps every natural room a flat core (planes_region.stand_areas_step(), round 4: heights.json's core box, shrunk to
CORE_KEEP points on a side with a face). For a room of water that box was the water's own outline: its bed carved under the level over the
whole box, its plate's partition taking the box as a rect, so the water stood in a rectangle with cell corners, a square pit in the land,
one box a room down the river. A room of water's stand is a rounded, wandering shape inside the box instead: an ellipse through the box's
side middles, its radius wandering by a noise of the world's points (so neighbours never line up), never a corner of the box, its middle
always water."""
from __future__ import annotations

import numpy as np

## The shape's radius, as a share of the box's half sides: WATER_ROUND_LEAST and up to WATER_ROUND_WANDER more by the noise, which turns
## over WATER_ROUND_SCALE points. 1.0 reaches the middle of a box's side; a corner lies at 1.41, never reached.
WATER_ROUND_LEAST = 0.7
WATER_ROUND_WANDER = 0.45
WATER_ROUND_SCALE = 2.7
## The points round the box's middle that are always the water's (a swimmer's stand, planes_faces.STAND_DISC's share).
WATER_ROUND_MIDDLE = 1.0
## A room of a river reach (water.json reach kind "river"), not a lake's: its stand smaller, so the river is a channel from room to room
## (planes_faces' CHANNEL) with land beside it, not a chain of cell-sized pools; two rooms at a bend stood as a square basin that read as a
## lake of its own (the user, 2026-10-30, at Rivendell's River Bruinen: "rooms are often looking like they are disconnected lakes").
RIVER_ROUND_LEAST = 0.42
RIVER_ROUND_WANDER = 0.25


def water_core_mask(c0, c1, c2, c3, river=False):
    """The points of the core box (columns c0..c1, rows c2..c3, half open, world fine points) a room of water's stand holds: a bool array
    (c3 - c2, c1 - c0). With `river`, a river reach's room: the narrower RIVER_ROUND shape."""
    from bake.shared.noise import value_noise
    w, h = c1 - c0, c3 - c2
    if w <= 0 or h <= 0:
        return np.zeros((max(h, 0), max(w, 0)), bool)
    J, I = np.mgrid[c2:c3, c0:c1].astype(np.float64)
    mx, my = (c0 + c1 - 1) / 2.0, (c2 + c3 - 1) / 2.0
    hx, hy = max(w / 2.0 - 0.5, 0.5), max(h / 2.0 - 0.5, 0.5)
    u, v = (I - mx) / hx, (J - my) / hy
    least, wander = (RIVER_ROUND_LEAST, RIVER_ROUND_WANDER) if river else (WATER_ROUND_LEAST, WATER_ROUND_WANDER)
    reach = least + wander * value_noise(I / WATER_ROUND_SCALE + 31.7, J / WATER_ROUND_SCALE + 7.9)
    mask = np.hypot(u, v) <= reach
    mask |= np.hypot(I - mx, J - my) <= WATER_ROUND_MIDDLE
    return mask
