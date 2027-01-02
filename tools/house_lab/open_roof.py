"""A room without a ceiling of its own: its roof is what one sees from within, so a hole in the one is a hole in the other. Also the light in a gable end."""
from __future__ import annotations

import math

from tools.house_lab import broken_roof, hull, plan
from tools.house_lab.whole_openings import SIDES, WALL
from tools.house_lab.whole_record import NoPlan

LIGHT_WIDE, LIGHT_HIGH, LIGHT_OVER = 1.0, 1.3, 1.0
LIGHT_FREE = 0.3
TRIM = 0.2
PANE, PANE_IN = 0.1, 0.02
TIMBER = "timber"
RULE = "rafters carry an open roof"


def moulded(row: dict, points: list, faces: list) -> dict:
    """The same piece in another shape."""
    low, high = hull.bounds(points)
    centre = [(a + b) / 2 for a, b in zip(low, high, strict=True)]
    return {**row, "origin": [round(v, 4) for v in centre], "size": [round(b - a, 4) for a, b in zip(low, high, strict=True)],
            "points": [[round(point[at] - centre[at], plan.ROUND) for at in range(3)] for point in points], "faces": faces}


def rafters(body, tall: float, pitch: float, axis: str) -> list[dict]:
    """Rafters from the ridge to the wall on both slopes, one in every stretch the holes show one in, and the beam they meet on."""
    (wide, deep), (x, z) = body.size, body.middle
    long, half, start, middle = (wide, deep / 2, -body.west, z) if axis == "x" else (deep, wide / 2, -body.north, x)
    rise = math.tan(math.radians(pitch))
    lean = math.hypot(1.0, rise)
    ridge = tall + half * rise
    rows = []

    def add(key: str, part: str, along: tuple[float, float], over: tuple[float, float], low: tuple, high: tuple) -> None:
        corners = [(u, v) if axis == "x" else (v, u) for u, v in hull.rect(*along, *over)]
        planes = [plane if axis == "x" else (plane[0], plane[2], plane[1]) for plane in (low, high)]
        rows.append(moulded({"key": f"roof/{key}", "part": part, "shape": "hull", "role": "cutaway", "layer": "roof", "yaw": 0.0, "pitch": 0.0, "material": TIMBER}, *hull.column(corners, planes[0], [planes[1]])))

    for at in range(int(long / broken_roof.RAFTER_EACH)):
        u = start + (at + 0.5) * broken_roof.RAFTER_EACH
        if min(u - start, start + long - u) < WALL:
            continue
        for side, name in ((1, "near"), (-1, "far")):
            top = (ridge + side * middle * rise, 0.0, -side * rise)
            under, over = ((top[0] - lift, *top[1:]) for lift in (broken_roof.SINK + broken_roof.RAFTER_DEEP * lean, broken_roof.SINK))
            add(f"rafter-{at}/{name}", "bare_rafter", (u - broken_roof.RAFTER / 2, u + broken_roof.RAFTER / 2), tuple(sorted((middle, middle + side * (half - WALL / 2)))), under, over)
    top = ridge - broken_roof.RAFTER_DEEP * lean
    add("ridge-beam", "bare_ridge", (start + WALL / 2, start + long - WALL / 2), (middle - broken_roof.BEAM / 2, middle + broken_roof.BEAM / 2), (top - broken_roof.BEAM_DEEP, 0.0, 0.0), (top, 0.0, 0.0))
    return rows


def opened(form: dict, body, tall: float, axis: str, roof: list[dict]) -> list[dict]:
    """The roof of a room without a ceiling: the rafters of its holes run on from ridge to wall."""
    if form["roof_form"]["is"] != "gable" or form["roof_ends"]["is"] != "gable":
        raise NoPlan("ceiling is open: only a gable roof with gable ends shows its rafters")
    if form.get("roof_broken", {}).get("is", "").startswith("half"):
        raise NoPlan("ceiling is open: a roof torn off at one end leaves the room without a wall top there")
    return [row for row in roof if row["part"] != "bare_rafter"] + rafters(body, tall, form["roof_pitch"]["is"], axis)


def lit(roof: list[dict], body, side: str, tall: float, pitch: float) -> list[dict]:
    """A light through the gable on one side: the wall is cut through, so the same pane is seen from the street and from within."""
    axis, sign, yaw = SIDES[side]
    out, along = (0, 2) if axis == "x" else (2, 0)
    gables = [row for row in roof if row["part"] == "gable" and row["origin"][out] * sign > 0]
    if len(gables) != 1:
        raise NoPlan(f"gable_light is {side!r}: no gable end stands on this side")
    gable, middle = gables[0], body.middle[0 if along == 0 else 1]
    half = LIGHT_WIDE / 2
    foot, head = tall + LIGHT_OVER, tall + LIGHT_OVER + LIGHT_HIGH
    low, high = body.reach(side)
    if tall + ((high - low) / 2 - half - LIGHT_FREE) * math.tan(math.radians(pitch)) < head + LIGHT_FREE:
        raise NoPlan(f"gable_light is {side!r}: the gable is too low for a light of {LIGHT_WIDE:g} by {LIGHT_HIGH:g} m")

    def plane(at: int, toward: int, line: float) -> tuple:
        return (*(float(toward) if axis_at == at else 0.0 for axis_at in range(3)), toward * line)

    points = [tuple(gable["origin"][at] + point[at] for at in range(3)) for point in gable["points"]]
    between = [plane(along, 1, middle + half), plane(along, -1, middle - half)]
    parts = {"left": [plane(along, 1, middle - half)], "right": [plane(along, -1, middle + half)], "under": [*between, plane(1, 1, foot)], "over": [*between, plane(1, -1, head)]}
    made = [{**moulded(gable, *hull.cut(points, gable["faces"], spaces)), "key": f"{gable['key']}/{name}"} for name, spaces in parts.items()]
    face = body.line(side)

    def piece(name: str, part: str, at: float, up: float, line: float, size: tuple[float, float, float], material: str) -> dict:
        origin = [0.0, round(up, 4), 0.0]
        origin[along], origin[out] = round(middle + at, 4), round(sign * line, 4)
        return {"key": f"{gable['key']}/light/{name}", "part": part, "shape": "box", "role": "detail", "layer": "roof", "origin": origin, "size": list(size), "yaw": yaw, "pitch": 0.0, "material": material}

    for name, line in (("outside", face), ("inside", face - WALL)):
        made += [piece(f"{name}/lintel", "window", 0.0, head + TRIM / 2, line, (LIGHT_WIDE + 2 * TRIM, TRIM, 0.1), TIMBER), piece(f"{name}/sill", "window", 0.0, foot - TRIM / 2, line, (LIGHT_WIDE + 2 * TRIM, TRIM, 0.1), TIMBER),
                 *(piece(f"{name}/jamb-{hand}", "window", turn * (half + TRIM / 2), (foot + head) / 2, line, (TRIM, LIGHT_HIGH, 0.1), TIMBER) for hand, turn in (("left", -1), ("right", 1)))]
    made.append(piece("glass", "blind_glass", 0.0, (foot + head) / 2, face - PANE_IN - PANE / 2, (LIGHT_WIDE, LIGHT_HIGH, PANE), "glass"))
    return [row for row in roof if row is not gable] + made
