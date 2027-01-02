"""The hinges, latch and ledges mounted on a house's outside door leaf: rows of the leaf itself, so they turn with it."""
from __future__ import annotations

import math

PAIRED, PAIR_WIDTH = "plank", 2.0
WIDE_LEAF = (1.8, 2.4)
GAP = 0.01
RAISED, SUNK = 0.014, 0.012
LATCH = 0.2
RING = (0.075, 0.022, 6)
STYLES = {"log": "banded", "patch": "patched", **dict.fromkeys(("stone", "brick", "mud", "daub", "plaster", "limewash", "whitewash"), "railed")}
RUINED = "ruined"
STEPS = ((0.0, 1.0, 0.13, 0.0), (0.0, 0.16, 0.28, 0.004), (0.16, 0.3, 0.2, 0.004), (0.8, 0.9, 0.24, 0.004))
FOLDS = ((0.016, 0.03, "8f8773"), (0.021, 0.0, "8f8773"), (0.015, 0.05, "7f7766"), (0.02, 0.02, "8f8773"), (0.016, 0.07, "7f7766"), (0.021, 0.04, "8f8773"), (0.015, 0.0, "7f7766"), (0.019, 0.06, "8f8773"))
BRONZE = {"material": "brass", "colour": "8f6a3c"}
ROSETTE, DROP = (0.1, 0.016), (0.065, 0.016, 8)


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
    faces = ((front + (RAISED - SUNK) / 2, True), (back - (RAISED - SUNK) / 2, False))
    deep = RAISED + SUNK
    reach = wide - 0.2 if style == "banded" else 0.52 * wide
    rows = [fitting((GAP + reach / 2, hand * up, z), (reach, strap, deep)) for z, _ in faces for hand in (-1, 1)]
    nails = [GAP + reach * share for share in ((0.3, 0.8) if style == "banded" else (0.5,))]
    rows += [fitting((along, hand * up, front + RAISED), (0.03, 0.03, 0.02), turn=45.0, near=True) for hand in (-1, 1) for along in nails]
    if leaf.get("role") == RUINED:
        return leaf | {"fittings": [row | {"at": [*row["at"][:2], round(row["at"][2] + (0.006 if row["at"][2] > 0 else 0.0), 4)]} for row in rows]}
    rows.append(fitting((wide - GAP - LATCH / 2, 0.0, faces[1][0]), (LATCH, 0.055, deep)))
    if style in ("banded", "railed"):
        rows += ring(wide - 0.16, front + RAISED)
        rows.append(fitting((wide - 0.16, 0.0, front + RAISED / 2), (0.09, 0.14 if style == "banded" else 0.1, deep)))
    else:
        rows.append(fitting((wide - GAP - LATCH / 2, 0.0, front + RAISED / 2), (LATCH, 0.06, deep)))
    if style == "railed":
        rows.append(fitting((wide / 2, 0.13, front), (wide - 0.06, 0.15, 0.024), wood=True))
    if style == "patched":
        run, rise = 0.66 * wide, 0.5 * high
        rows.append(fitting((wide / 2, -0.04 * high, front), (math.hypot(run, rise), 0.11, 0.024), wood=True, turn=round(math.degrees(math.atan2(rise, run)), 1)))
    if kicked:
        rows.append(fitting((wide / 2, 0.16 - high / 2, front), (wide - 0.06, 0.24, 0.024), wood=True))
    return leaf | {"fittings": rows}


def stepped(leaf: dict, kind: str = "plank") -> dict:
    """The leaf row with squared forged fittings: on both faces two straps that widen in steps at the hinge and before their end, and a stepped plate with a ring outside and a latch bar inside."""
    wide, high, thick = leaf["size"]
    wide /= 2 if kind == PAIRED and wide > PAIR_WIDTH else 1
    up, reach, deep = (high / 2 - 0.3) * 0.9, wide - 0.2, RAISED + SUNK
    front, back = thick / 2 - 0.01, -thick / 2 - 0.012
    rows = []
    for z in (front + (RAISED - SUNK) / 2, back - (RAISED - SUNK) / 2):
        face = math.copysign(1.0, z)
        rows += [fitting((GAP + (low + end) / 2 * reach, hand * up, z + face * out), ((end - low) * reach, tall, deep)) for low, end, tall, out in STEPS for hand in (-1, 1)]
        rows += [fitting((wide - 0.16, 0.0, z + face * out), (across, tall, deep)) for across, tall, out in ((0.11, 0.34, 0.0), (0.2, 0.2, 0.003))]
    rows += ring(wide - 0.16, front + RAISED)
    rows.append(fitting((wide - GAP - LATCH / 2, 0.0, back - 0.02), (LATCH, 0.055, deep)))
    return leaf | {"fittings": rows}


def rosettes(leaf: dict, along: float, up: float) -> dict:
    """The leaf row with a slim bronze rosette and a drop ring on each face, `along` from the hinge edge and `up` from the middle of one leaf."""
    half = leaf["size"][2] / 2
    across, thick = ROSETTE
    rows = []
    for face in (1, -1):
        rows += [fitting((along, up, face * (half + 0.004 + out)), (side, side, thick), turn=turn, **BRONZE)
                 for side, turn, out in ((across, 0.0, 0.0), (across, 45.0, 0.002), (0.03, 45.0, 0.01))]
        rows += [row | {"at": [row["at"][0], row["at"][1], round(face * row["at"][2], 4)]} | BRONZE for row in ring(along, half + 0.006, up, DROP)]
    return leaf | {"fittings": rows}


def cloth(leaf: dict) -> list[dict]:
    """A weathered cloth over the boards of a leaf's outer face, under its straps and short of its latch, held by a lath along its top: fittings to add to the leaf's own."""
    wide, high, thick = leaf["size"]
    low, end, top = 0.06, wide - GAP - LATCH - 0.03, high / 2 - 0.12
    step = (end - low) / len(FOLDS)
    face = thick / 2 - 0.02
    rows = []
    for i, (proud, short, colour) in enumerate(FOLDS):
        foot = 0.22 + short - high / 2
        rows.append(fitting((low + (i + 0.5) * step, (top + foot) / 2, face + proud / 2), (step, top - foot, proud), material="cloth", colour=colour))
    return [*rows, fitting(((low + end) / 2, top - 0.03, thick / 2), (end - low + 0.04, 0.05, 0.032), wood=True)]


def ring(along: float, out: float, up: float = 0.0, shape: tuple[float, float, int] = RING) -> list[dict]:
    radius, thick, count = shape
    step = 2 * math.pi / count
    side = 2 * radius * math.tan(step / 2)
    return [fitting((along + radius * math.cos(i * step), up - radius - 0.01 + radius * math.sin(i * step), out + 0.004), (thick, side, thick), turn=round(math.degrees(i * step), 1), near=True)
            for i in range(count)]
