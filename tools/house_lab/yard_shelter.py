"""The open shelter of the practice yard beside the shabby stable: a lean-to of poles and planks against the stable's west wall, on one line of posts."""
from __future__ import annotations

from itertools import pairwise

from tools.house_lab import whole_plan
from tools.house_lab.rough import Site, mixed, stretch, unit

STABLE, YARD = "21419", "21421"
CELL = whole_plan.CELL
NEAR, FAR = 2.0, 7.8
OUT = 2.9
HIGH, LOW = 3.05, 2.35
EAVE = 0.45
POLE, WEATHERED = "6f5b47", "857766"


def wall() -> float:
    """Where the stable's west wall stands in the yard."""
    return CELL - whole_plan.forms()[STABLE]["body"]["is"]["west"]


def court() -> dict:
    site = Site("yard shelter", [])
    back = wall()
    front = back - OUT
    edge = front - EAVE

    def under(x: float) -> float:
        return mixed(HIGH, LOW, (back - x) / OUT)

    site.board("ledger", (back - 0.02, HIGH - 0.08, NEAR), (back - 0.02, HIGH - 0.08, FAR), 0.2, 0.09, (-1, 0, 0), "timber", POLE)
    for z in stretch(NEAR + 0.15, FAR - 0.15, 2.7):
        site.pole("post", (front + site.rng.uniform(-0.04, 0.04), -0.35, z), (front, LOW - 0.14, z), 0.1, 0.085, POLE)
        site.pole("brace", (front, LOW - 0.85, z), (front + 0.62, under(front + 0.62) - 0.04, z), 0.045, 0.04, WEATHERED)
    site.pole("beam", (front, LOW - 0.1, NEAR - 0.1), (front, LOW - 0.1, FAR + 0.1), 0.085, 0.08, POLE)
    for z in stretch(NEAR + 0.1, FAR - 0.1, 0.95):
        site.pole("rafter", (back - 0.06, HIGH, z), (edge, under(edge), z), 0.055, 0.05, WEATHERED)
    for i, (low, high) in enumerate(pairwise(stretch(edge - 0.08, back - 0.03, 0.33))):
        rise = 0.055 + 0.022 * (i % 2)
        for a, b in pairwise((NEAR - 0.14, mixed(NEAR, FAR, 0.36 + 0.28 * (i % 2)), FAR + 0.14)):
            middle = (high + low) / 2
            site.board("roof", (middle, under(middle) + rise, a + 0.01), (middle, under(middle) + rise, b - 0.01 + site.rng.uniform(-0.05, 0.02)), 0.37, 0.035, unit((LOW - HIGH, OUT, 0.0)))
    return {"seat": [round((front + back) / 2, 3), 0.0, round((NEAR + FAR) / 2, 3)], "courses": [{"side": "east", "placements": site.rows}]}
