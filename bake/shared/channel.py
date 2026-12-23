"""A river's channel: the nearest stretch of its course, and whether it runs under the middle of a plate that carries one (surface.json plates[].channel)."""
from itertools import pairwise

import numpy as np

from bake.shared import grid


def nearest(spec, x, y):
    distance = np.full(np.broadcast(x, y).shape, np.inf)
    segment = np.zeros_like(distance, dtype=int)
    for i, ((ax, ay), (bx, by)) in enumerate(pairwise(spec["path"])):
        dx, dy = bx - ax, by - ay
        t = np.clip(((x - ax) * dx + (y - ay) * dy) / (dx * dx + dy * dy), 0, 1)
        here = np.hypot(x - ax - t * dx, y - ay - t * dy)
        segment = np.where(here < distance, i, segment)
        distance = np.minimum(distance, here)
    return distance, segment


def bed_at_centre(plate, per=grid.FINE):
    """Whether the land read at the plate's centre (its four fine points) is the channel's bed."""
    course = plate.get("channel")
    if not course:
        return False
    x, y = (np.floor((c + 0.5) * per - 0.5) + np.arange(2) for c in plate["c"])
    east, north = (((v + 0.5) / per - 0.5 - centre) * grid.CELL_UNITS for v, centre in zip((x, y), course["centre"], strict=True))
    return bool((nearest(course, east[None, :], north[:, None])[0] <= course["width"] / 2).any())
