from __future__ import annotations

import numpy as np

from bake.shared import grid
from tools.house_lab import havens_halls, street_rows

SHINGLE = np.array([0.36, 0.47, 0.43], dtype=np.float64)
PLASTER = np.array([0.80, 0.82, 0.80], dtype=np.float64)
BOARDS = np.array([0.50, 0.38, 0.26], dtype=np.float64)
SIDES = {0.0: "south", 90.0: "east", 180.0: "north", 270.0: "west"}
FACE_OUT = 0.03


def rows_in(within) -> list[dict]:
    table, plans = street_rows.rows(), street_rows.plans()
    out = []
    for name, row in table.items():
        west, south, east, north = row["footprint"]
        if within([west / grid.CELL_UNITS, south / grid.CELL_UNITS, (east - west) / grid.CELL_UNITS, (north - south) / grid.CELL_UNITS]):
            out.append({"id": name, "block": name, "rect": (west, -north, east, -south), "scale": 1.0, "floor": 0.0, "wall_colour": PLASTER,
                        "glazing": [], "houses": plans[name], "street": row["faces"][0]["room"]})
    return out


def far_shapes(place) -> list[dict]:
    shapes = []
    for house in place.hall["houses"]:
        axis = house.get("axis", 0)
        half = place.half["east" if axis else "south"]
        low, high = house["span"]
        x, z, right, back = (-half, -high, half, -low) if axis else (low, -half, high, half)
        shapes.append({"rect": [place.at(x, 0, z)[0], place.at(x, 0, z)[2], place.at(right, 0, back)[0], place.at(right, 0, back)[2]],
                       "eave": place.height(house["eave"]), "top": place.height(house["ridge"]), "axis": axis, "foot": place.foot,
                       "wall": place.wall_colour, "slate": SHINGLE, "area": (high - low) * half})
    return shapes


def spread_of(pieces: list[dict], along: int) -> tuple[float, float, float, float]:
    lows = [(p["origin"][along] - p["size"][0] / 2, p["origin"][1] - p["size"][1] / 2) for p in pieces]
    highs = [(p["origin"][along] + p["size"][0] / 2, p["origin"][1] + p["size"][1] / 2) for p in pieces]
    return min(a for a, _ in lows), max(a for a, _ in highs), min(y for _, y in lows), max(y for _, y in highs)


def add_row(builder, place, lod: int) -> None:
    for shape in far_shapes(place):
        havens_halls.add_far_house(builder, shape)
    for house in place.hall["houses"]:
        for yaw, side in SIDES.items():
            along = 0 if side in ("south", "north") else 2
            shown = [p for p in house["placements"] if p["yaw"] == yaw and p["shape"] == "box"]
            shutter = [p for p in shown if p["part"] == "shutter_board"]
            if shutter:
                panel(builder, place, side, spread_of(shutter, along), FACE_OUT, BOARDS)
            for light in (p for p in shown if p["part"] == "gable_light"):
                left, right, low, high = spread_of([light], along)
                middle, wide, spring = (left + right) / 2, (right - left) / 2, low + 0.62 * (high - low)
                if lod == 0:
                    havens_halls.face(builder, havens_halls.pointed(place, side, place.half[side] + FACE_OUT, middle, wide, low, spring, high, None), havens_halls.outward(side), havens_halls.TRIM)
                pane = havens_halls.pointed(place, side, place.half[side] + 2 * FACE_OUT, middle, wide - 0.14, low + 0.14, spring, high - 0.2, None)
                havens_halls.face(builder, pane, havens_halls.outward(side), havens_halls.PANE)
            for sill in (p for p in shown if p["part"] == "window_sill") if lod == 0 else ():
                panel(builder, place, side, spread_of([sill], along), 1.5 * FACE_OUT, havens_halls.TRIM)


def panel(builder, place, side: str, span: tuple[float, float, float, float], proud: float, colour) -> None:
    left, right, low, high = span
    out = place.half[side] + proud
    havens_halls.face(builder, [place.on(side, out, a, y) for a, y in ((left, low), (right, low), (right, high), (left, high))], havens_halls.outward(side), colour)
