"""The plain wall that stands in a door's or a window's bay while the world may not show that opening: one rule for
every crown and every plot house. `with_twins(house)` gives the house its `shut` list: for each bay of a wall that holds
a door or a window, the plain wall beside that opening, with its rail and plinth, as wide as the bay. That is the bay's
own field, or the nearest plain bay of the same wall where the opening fills the bay. A twin has the bay's key with
`/shut` behind it. `ways` names the room and the side of the way each door bay was laid for. The game
(HouseKitCrown.shut_bays) puts a twin in its bay's place and leaves a bay without a twin as it is.

    python3 -m tools.house_lab.shut_bays FILE...    write the twins of stored crown files again; nothing else in them changes"""
from __future__ import annotations

import json
import math
import sys
from pathlib import Path

OPENING_ANCHORS = ("portal", "gate_arch", "door", "gate", "window", "arrow_slit")
FIELDS = ("field-left", "field-right")
WALL_FACES = ("ashlar", "ashlar_half", "ashlar_end", "wall", "wall_half", "plain_end", "base_course")


def home_of(piece: dict) -> str:
    return piece["key"].rpartition("/")[0]


def is_face(piece: dict) -> bool:
    return piece["shape"] == "box" and piece["layer"] == "walls" and piece["size"][1] > 1.0


def bays_of(pieces: list[dict]) -> dict[str, list[dict]]:
    groups: dict[str, list[dict]] = {}
    for piece in pieces:
        groups.setdefault(home_of(piece), []).append(piece)
    return {home: group for home, group in groups.items() if anchor_in(group)}


def anchor_in(group: list[dict]) -> dict | None:
    return next((p for p in group if p["shape"] == "anchor" and p["part"] in OPENING_ANCHORS and p["layer"] == "walls"), None)


def aside(anchor: dict, piece: dict) -> tuple[float, float]:
    turn = math.radians(anchor["yaw"])
    x, z = piece["origin"][0] - anchor["origin"][0], piece["origin"][2] - anchor["origin"][2]
    return x * math.cos(turn) - z * math.sin(turn), x * math.sin(turn) + z * math.cos(turn)


def plain_beside(home: str, anchor: dict, group: list[dict], pieces: list[dict]) -> dict | None:
    fields = [p for p in group if p["key"].rpartition("/")[2] in FIELDS and is_face(p)]
    if fields:
        return max(fields, key=lambda p: p["size"][1])
    line = home.rpartition("/")[0] + "/"
    beside = [p for p in pieces if p["key"].startswith(line) and is_face(p) and p["part"] in WALL_FACES and p["yaw"] == anchor["yaw"]
              and not p["key"].startswith(home + "/")]
    return min(beside, key=lambda p: (-p["size"][1], abs(aside(anchor, p)[0])), default=None)


def twin(home: str, anchor: dict, plain: dict, pieces: list[dict], way: list[str] | None) -> list[dict]:
    turn, made = math.radians(anchor["yaw"]), []
    for piece in pieces:
        if piece is plain or piece["key"].startswith(plain["key"] + "/"):
            out = aside(anchor, piece)[1]
            made.append({
                **piece, "key": home + "/shut" + piece["key"][len(plain["key"]):],
                "origin": [round(anchor["origin"][0] + math.sin(turn) * out, 4) + 0.0, piece["origin"][1],
                           round(anchor["origin"][2] + math.cos(turn) * out, 4) + 0.0],
                "size": [anchor["size"][0], *piece["size"][1:]],
            })
            if way and piece is plain:
                made[-1]["way"] = way
    return made


def twins_of(pieces: list[dict], ways: dict[str, list[str]]) -> list[dict]:
    made = []
    for home, group in sorted(bays_of(pieces).items()):
        anchor = anchor_in(group)
        plain = plain_beside(home, anchor, group, pieces)
        if plain is not None:
            made += twin(home, anchor, plain, pieces, ways.get(home))
    return made


def with_twins(house: dict, ways: dict[str, list[str]] | None = None) -> dict:
    pieces = house["placements"] + house.get("miniature_ground", [])
    return {**house, "shut": twins_of(pieces, ways or {})}


def main() -> None:
    for name in sys.argv[1:]:
        path = Path(name)
        text = path.read_text(encoding="utf-8")
        held = json.loads(text)
        for anchor, crown in held["crowns"].items():
            held["crowns"][anchor] = with_twins(crown, {home_of(p): p["way"] for p in crown.get("shut", []) if "way" in p})
        path.write_text(json.dumps(held, separators=(",", ":")) + "\n" * text.endswith("\n"), encoding="utf-8")


if __name__ == "__main__":
    main()
