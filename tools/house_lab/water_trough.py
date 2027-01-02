"""A rusty iron trough in the middle of a stable, its water green with algae, clear of every way to the middle of the room."""
from __future__ import annotations

from tools.house_lab.whole_openings import box
from tools.house_lab.whole_record import NoPlan

WIDE, HIGH, PLATE, FOOT = 0.9, 0.62, 0.06, 0.12
LANE = 1.05
RUST, WATER, MAT = "8a5138", "4d6130", "6c8038"


def standing(said: dict, inside: list[float], ways: list) -> list[dict]:
    """Its rows belong to the south side as its rails do: nothing of it reaches a wall."""
    (x, z), long = said["at"], said["long"]
    west, east, north, south = inside
    low, high = (x - WIDE / 2, z - long / 2), (x + WIDE / 2, z + long / 2)
    if low[0] < -west + LANE or high[0] > east - LANE or low[1] < -north + LANE or high[1] > south - LANE:
        raise NoPlan(f"trough stands at {x:g}, {z:g}: no way round it is left inside the walls")
    for way in ways:
        lane = (way.at - LANE, 0.0, way.at + LANE, south) if way.side == "south" else (way.at - LANE, -north, way.at + LANE, 0.0) if way.side == "north" else \
            (-west, way.at - LANE, 0.0, way.at + LANE) if way.side == "west" else (0.0, way.at - LANE, east, way.at + LANE)
        if low[0] < lane[2] and lane[0] < high[0] and low[1] < lane[3] and lane[1] < high[1]:
            raise NoPlan(f"trough stands at {x:g}, {z:g}: it blocks the way {way.side}")
    middle = FOOT + (HIGH - FOOT) / 2

    def piece(name: str, part: str, at: tuple[float, float, float], size: tuple[float, float, float], material: str, colour: str) -> dict:
        return box("south", f"trough/{name}", part, x + at[0], at[1], z + at[2], size, material, colour, role="interior")

    rows = [piece("bottom", "trough", (0.0, FOOT + PLATE / 2, 0.0), (WIDE, PLATE, long), "rust_iron", RUST)]
    for sign, name in ((-1, "a"), (1, "b")):
        rows += [piece(f"side-{name}", "trough", (sign * (WIDE - PLATE) / 2, middle, 0.0), (PLATE, HIGH - FOOT, long), "rust_iron", RUST),
                 piece(f"end-{name}", "trough", (0.0, middle, sign * (long - PLATE) / 2), (WIDE - 2 * PLATE, HIGH - FOOT, PLATE), "rust_iron", RUST),
                 piece(f"rim-{name}", "trough", (sign * (WIDE - PLATE) / 2, HIGH, 0.0), (PLATE + 0.05, 0.05, long + 0.05), "rust_iron", RUST),
                 piece(f"foot-{name}", "trough", (0.0, FOOT / 2, sign * long * 0.36), (WIDE * 0.8, FOOT, 0.14), "rust_iron", RUST)]
    top = HIGH - 0.12
    rows.append(piece("water", "trough_water", (0.0, top - 0.02, 0.0), (WIDE - 2 * PLATE, 0.04, long - 2 * PLATE), "earth", WATER))
    rows += [piece(f"algae-{i}", "trough_water", (across, top + 0.004, along * long), (wide, 0.012, deep), "earth", MAT)
             for i, (across, along, wide, deep) in enumerate(((-0.2, -0.33, 0.3, 0.42), (0.17, -0.06, 0.38, 0.5), (-0.14, 0.24, 0.42, 0.36), (0.25, 0.37, 0.2, 0.24)))]
    return rows
