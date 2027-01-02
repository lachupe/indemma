"""The form of a Fornost town house that keeps its upper storeys (`crown_kept`): what its crown already says is read from there, so a new house gives only its key, what it sells and who stands against it."""
from __future__ import annotations

import functools
import json
import math

from bake.shared.grid import LEVEL_HEIGHT
from tools.house_lab import checks, kept_storeys
from tools.house_lab.whole_record import NoPlan

ROOF = "the roof of the kept crown"
LINING = "d8cfbb"
LINE = 8.0
FLAT_PITCH = 1.5


def said(value: object, ours: str) -> dict:
    return {"is": value, "ours": ours}


def roof_of(room: str, above: list[dict]) -> dict:
    """The form, cover, pitch, ends and ridge of the roof a crown carries: a flat one behind a parapet, or thatch between two stone gables."""
    gables = [checks.extents(row) for row in above if row["part"] == "gable"]
    if not gables:
        if not any(row["part"] == "roof_parapet" for row in above):
            raise NoPlan(f"{room}: its crown has neither gables nor a parapet, and the profile knows no other roof")
        return {"roof_form": said("flat", ROOF), "roof_cover": said("slab", ROOF), "roof_pitch": said(FLAT_PITCH, ROOF),
                "roof_ends": said("gable", "a flat roof has no ends to shape"), "ridge": said("z", "a flat roof has no ridge to turn")}
    covers = {row["material"] for row in above if row["part"] == "roof_plane"}
    if len(gables) != 2 or len(covers) != 1:
        raise NoPlan(f"{room}: its crown has {len(gables)} gables under {', '.join(sorted(covers)) or 'no cover'}, and the profile knows two under one")
    wide = [gables[0][at + 3] - gables[0][at] for at in (0, 2)]
    pitch = round(math.degrees(math.atan2(gables[0][4] - gables[0][1], max(wide) / 2)))
    return {"roof_form": said("gable", ROOF), "roof_cover": said(covers.pop(), ROOF), "roof_pitch": said(pitch, ROOF),
            "roof_ends": said("gable", ROOF), "ridge": said("z" if wide[0] > wide[1] else "x", ROOF)}


@functools.cache
def bare_stone() -> str:
    """The colour the game gives stone whose row names none."""
    return json.loads((kept_storeys.CROWNS.parent / "materials.json").read_text(encoding="utf-8"))["materials"]["stone"]["tint"]


def form(room: str, key: str, kind: dict) -> dict:
    """The whole form of one house. `kind` is its own row, with the words or the reason it rests on."""
    _, above = kept_storeys.parted(room)
    stones = {row.get("colour", bare_stone()) for row in above if row["part"] in (kept_storeys.COURSES, kept_storeys.CORNER)}
    if len(stones) != 1:
        raise NoPlan(f"{room}: the storeys over it have {len(stones)} stones, and one house is of one")
    lit = kept_storeys.windows(room)
    worn = bool(kept_storeys.crowns()[room]["old"])
    return {
        "key": key,
        "kind": kind,
        "state": said("old" if worn else "kept", f"its crown has {'a' if worn else 'no'} worn face"),
        "wall_material": said("stone", "the storey over it is stone, one house from the street to the eaves"),
        "wall_colour": said(stones.pop(), "the stone of the storey over it"),
        "lining_material": said("plaster", "a shop of a stone town is plastered within"),
        "lining_colour": said(LINING, "warm lime plaster, lighter than the stone outside"),
        "body": said(dict.fromkeys(("west", "east", "north", "south"), LINE), "on the line of the storey it carries, which fills the cell"),
        "crown_kept": said(kept_storeys.KEPT, "the architect, 2 January 2027: the storey over it, its windows, roof and chimney stay as they are"),
        **roof_of(room, above),
        "tall": said(LEVEL_HEIGHT, "the walls end where the storey over them begins"),
        "door": said("house", "a shop door on the market street"),
        "wall_corners": said("wall", "one stone to the corners, as in the storey over it"),
        "wall_pattern": said("", "bare stone has no frame"),
        "windows": said({}, "none of its own: the crown's stand in the ground storey with their frames and shutters" if lit else "the ground storey has none today; the light is in the storey over it"),
        "shutters": said("", "those of the crown stand with its own windows" if lit else "no window, no shutter"),
        "not_shown": [],
    }


def shared(key: str, beside: dict[str, list[str]], source: str, why: str) -> dict:
    """Its row among the houses of shared places. `beside` names every roofed room against each side: the storeys over it fill the cell, so it stands flush with all of them."""
    return {"rooms": [key], "frame": "space:fornost-erain", "replaces": kept_storeys.KEPT,
            "sides": {side: {"beside": rooms, "stands": "flush"} for side, rooms in beside.items()}, "source": source, "why": why}
