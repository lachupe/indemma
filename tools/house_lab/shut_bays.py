from __future__ import annotations

import math

OPENING_ANCHORS = ("portal", "gate_arch", "door", "gate", "window", "arrow_slit")
FIELDS = ("field-left", "field-right")
WALL_FACES = ("ashlar", "ashlar_half", "ashlar_end", "wall", "wall_half", "plain_end", "base_course")


def home_of(piece: dict) -> str:
    return piece["key"].rpartition("/")[0]


def is_face(piece: dict) -> bool:
    return piece["shape"] == "box" and piece["layer"] == "walls" and piece["size"][1] > 1.0


def aside(anchor: dict, piece: dict) -> tuple[float, float]:
    turn = math.radians(anchor["yaw"])
    x, z = piece["origin"][0] - anchor["origin"][0], piece["origin"][2] - anchor["origin"][2]
    return x * math.cos(turn) - z * math.sin(turn), x * math.sin(turn) + z * math.cos(turn)


def plain_beside(home: str, anchor: dict, pieces: list[dict]) -> dict | None:
    fields = [p for p in pieces if home_of(p) == home and p["key"].rpartition("/")[2] in FIELDS and is_face(p)]
    if fields:
        return max(fields, key=lambda p: p["size"][1])
    line = home.rpartition("/")[0] + "/"
    beside = [p for p in pieces if p["key"].startswith(line) and is_face(p) and p["part"] in WALL_FACES and p["yaw"] == anchor["yaw"]
              and not p["key"].startswith(home + "/")]
    return min(beside, key=lambda p: (-p["size"][1], abs(aside(anchor, p)[0])), default=None)


def twin(home: str, way: list[str], pieces: list[dict]) -> list[dict]:
    anchor = next((p for p in pieces if home_of(p) == home and p["shape"] == "anchor" and p["part"] in OPENING_ANCHORS and p["layer"] == "walls"), None)
    plain = plain_beside(home, anchor, pieces) if anchor else None
    if plain is None:
        return []
    turn, made = math.radians(anchor["yaw"]), []
    for piece in pieces:
        if piece is plain or piece["key"].startswith(plain["key"] + "/"):
            out = aside(anchor, piece)[1]
            made.append({
                **piece, "key": home + "/shut" + piece["key"][len(plain["key"]):],
                "origin": [round(anchor["origin"][0] + math.sin(turn) * out, 4) + 0.0, piece["origin"][1],
                           round(anchor["origin"][2] + math.cos(turn) * out, 4) + 0.0],
                "size": [anchor["size"][0], *piece["size"][1:]],
                **({"way": way} if piece is plain else {}),
            })
    return made


def with_twins(house: dict, secret_ways: dict[str, list[str]]) -> dict:
    made = [piece for home, way in sorted(secret_ways.items()) for piece in twin(home, way, house["placements"])]
    return {**house, "shut": made} if made else house
