from __future__ import annotations

import math

BEARINGS = 32


def radius_toward(rim, angle):
    count = len(rim)
    turns = math.fmod(angle, math.tau)
    if turns < 0.0:
        turns += math.tau
    turns /= math.tau / count
    first = int(math.floor(turns)) % count
    t = turns - math.floor(turns)
    return rim[first] + (rim[(first + 1) % count] - rim[first]) * t
