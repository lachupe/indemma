"""Rain that came through the roof and stands on an earthen floor, in a hollow with a wet rim."""
from __future__ import annotations

import math

from tools.house_lab.whole_openings import WALL, box
from tools.house_lab.whole_record import NoPlan

LANE = 0.75
REACHES = (1.0, 0.86, 0.93, 0.74, 0.88, 1.0, 0.8, 0.95, 0.83, 0.7, 0.9, 0.97, 0.78, 0.92)
FLAT = 0.68
WET = (("rim", "earth", "4a3d30", 1.16, 0.014), ("water", "silver_inlay", "343b3d", 1.0, 0.022))


def lying(said: dict, inside: list[float], ways: list) -> list[dict]:
    """Its rows belong to the south side, as all do that stands free on the floor."""
    (x, z), half = said["at"], said["wide"] / 2 * max(row[3] for row in WET)
    west, east, north, south = inside
    if x - half < -west or x + half > east or z - half < -north or z + half > south:
        raise NoPlan(f"puddle lies at {x:g}, {z:g}: it runs under a wall")
    for way in ways:
        across, out = (x, z) if way.side in ("north", "south") else (z, x)
        line = {"west": -west, "east": east, "north": -north, "south": south}[way.side]
        if abs(across - way.at) < way.width / 2 + LANE + half and abs(line - out) < WALL + LANE + half:
            raise NoPlan(f"puddle lies at {x:g}, {z:g}: it stands before the way {way.side}")
    rows = []
    for name, material, colour, share, top in WET:
        ring = [(math.cos(i * math.tau / len(REACHES)) * reach, math.sin(i * math.tau / len(REACHES)) * reach * FLAT) for i, reach in enumerate(REACHES)]
        ring = [(round(a * said["wide"] / 2 * share, 4), round(b * said["wide"] / 2 * share, 4)) for a, b in ring]
        count = len(ring)
        points = [[a, up, b] for up in (-top / 2, top / 2) for a, b in [*ring, (0.0, 0.0)]]
        under, over = count, 2 * count + 1
        faces = [face for i, after in ((i, (i + 1) % count) for i in range(count)) for face in ([under, i, after], [over, over - count + i, over - count + after], [i, after, over - count + after, over - count + i])]
        size = [round(max(point[axis] for point in points) - min(point[axis] for point in points), 4) for axis in range(3)]
        rows.append(dict(box("south", f"puddle/{name}", "puddle", x, top / 2, z, (size[0], size[1], size[2]), material, colour, role="interior"), shape="hull", points=points, faces=faces))
    return rows
