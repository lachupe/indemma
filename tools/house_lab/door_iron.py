"""The hinges, latch and ledges mounted on a house's outside door leaf: rows of the leaf itself, so they turn with it."""
from __future__ import annotations

import math

PAIRED, PAIR_WIDTH = "plank", 2.0
WIDE_LEAF = (1.8, 2.4)
GAP = 0.01
PROUD, SUNK = 0.014, 0.012
LATCH = 0.2
RING = (0.075, 0.022, 6)
STYLES = {"log": "banded", "patch": "patched", **dict.fromkeys(("stone", "brick", "mud", "daub", "plaster", "limewash", "whitewash"), "railed")}
RUINED = "ruined"


def style_of(wall: str, worn: bool = False) -> str:
    return "patched" if worn else STYLES.get(wall, "plank")


def fitting(at: tuple[float, float, float], size: tuple[float, float, float], **marks) -> dict:
    return {"at": [round(v, 4) for v in at], "size": [round(v, 4) for v in size], **marks}


def mounted(leaf: dict, style: str, kind: str = "plank", kicked: bool = False) -> dict:
    """The leaf row with its fittings. Each stands at its distance from the hinge edge and its height from the middle of one leaf; those of a pair are mirrored by the game."""
    wide, high, thick = leaf["size"]
    wide /= 2 if kind == PAIRED and wide > PAIR_WIDTH else 1
    broad = wide >= WIDE_LEAF[0] and high >= WIDE_LEAF[1]
    strap = round(0.036 * high, 3)
    up = (high / 2 - 0.3) * (1.2 / 1.3 if broad else 0.9)
    front, back = thick / 2 - 0.01, -thick / 2 - 0.012
    faces = ((front + (PROUD - SUNK) / 2, True), (back - (PROUD - SUNK) / 2, False))
    deep = PROUD + SUNK
    reach = wide - 0.2 if style == "banded" else 0.52 * wide
    rows = [fitting((GAP + reach / 2, hand * up, z), (reach, strap, deep)) for z, _ in faces for hand in (-1, 1)]
    nails = [GAP + reach * share for share in ((0.3, 0.8) if style == "banded" else (0.5,))]
    rows += [fitting((along, hand * up, front + PROUD), (0.03, 0.03, 0.02), turn=45.0, near=True) for hand in (-1, 1) for along in nails]
    if leaf.get("role") == RUINED:
        return leaf | {"fittings": [row | {"at": [*row["at"][:2], round(row["at"][2] + (0.006 if row["at"][2] > 0 else 0.0), 4)]} for row in rows]}
    rows.append(fitting((wide - GAP - LATCH / 2, 0.0, faces[1][0]), (LATCH, 0.055, deep)))
    if style in ("banded", "railed"):
        rows += ring(wide - 0.16, front + PROUD)
        rows.append(fitting((wide - 0.16, 0.0, front + PROUD / 2), (0.09, 0.14 if style == "banded" else 0.1, deep)))
    else:
        rows.append(fitting((wide - GAP - LATCH / 2, 0.0, front + PROUD / 2), (LATCH, 0.06, deep)))
    if style == "railed":
        rows.append(fitting((wide / 2, 0.13, front), (wide - 0.06, 0.15, 0.024), wood=True))
    if style == "patched":
        run, rise = 0.66 * wide, 0.5 * high
        rows.append(fitting((wide / 2, -0.04 * high, front), (math.hypot(run, rise), 0.11, 0.024), wood=True, turn=round(math.degrees(math.atan2(rise, run)), 1)))
    if kicked:
        rows.append(fitting((wide / 2, 0.16 - high / 2, front), (wide - 0.06, 0.24, 0.024), wood=True))
    return leaf | {"fittings": rows}


def ring(along: float, out: float) -> list[dict]:
    radius, thick, count = RING
    step = 2 * math.pi / count
    side = 2 * radius * math.tan(step / 2)
    return [fitting((along + radius * math.cos(i * step), -radius - 0.01 + radius * math.sin(i * step), out + 0.004), (thick, side, thick), turn=round(math.degrees(i * step), 1), near=True)
            for i in range(count)]
