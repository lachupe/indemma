from __future__ import annotations

import math

from bake.room_rules.side_records import plot_house
from tools.house_lab import bree_crowns
from tools.house_lab import parts as P

BOARD_WOOD, RIG = "oak", "timber"
BOARD_MIDDLE, BOARD_TURN, BOARD_THICK = (0.7095, -0.79, 0.554), -38.0, 0.044
RELIEF, OVER_LAST = 0.02, 0.012
WALL_THICK, WALL_FRONT, NEAR_WALL = 0.25, 0.05, 1.0
YAW = {"south": 0, "east": 90, "north": 180, "west": 270}
WIDER = 0.2
COUNTER_DEEP, COUNTER_THICK = 0.6, 0.07
FLAP_DEEP, FLAP_THICK, FLAP_DROP, FLAP_ABOVE = 0.95, 0.05, 24.0, 0.32
STAY, STAY_IN = 0.06, 0.08
STRUT_FALL = 0.45


def turned(yaw: float, x: float, z: float) -> tuple[float, float]:
    a = math.radians(yaw)
    return x * math.cos(a) + z * math.sin(a), -x * math.sin(a) + z * math.cos(a)


def box(key: str, part: str, foot: list, yaw: float, at: tuple, size: tuple, pitch: float = 0.0, material: str = RIG, colour: str = "") -> dict:
    x, z = turned(yaw, at[0], at[2])
    out = {"key": key, "part": part, "shape": "box", "role": "detail", "layer": "wall", "origin": [round(foot[0] + x, 4), round(foot[1] + at[1], 4), round(foot[2] + z, 4)],
           "size": [round(v, 4) for v in size], "yaw": round(yaw % 360, 2), "pitch": round(pitch, 2), "material": material}
    return {**out, "colour": colour} if colour else out


def rod(key: str, foot: list, yaw: float, across: float, low: tuple, high: tuple) -> dict:
    out, up = high[0] - low[0], high[1] - low[1]
    return box(key, "trade_stay", foot, yaw, (across, (low[1] + high[1]) / 2, (low[0] + high[0]) / 2), (STAY, math.hypot(out, up), STAY), math.degrees(math.atan2(out, up)))


def ground_of(crown: dict, room: str) -> tuple[tuple[float, float], list[float]]:
    at, tile = crown["rooms"].index(room), [float(P.CELL) / 2 * v for v in crown["size"]]
    x, y = crown["offsets"][at]
    spans = crown.get("spans")
    return (2 * tile[0] * x, -2 * tile[1] * y), [half * count for half, count in zip(tile, spans[at], strict=True)] if spans else tile


def openings_of(crown: dict, room: str, side: str, part: str) -> list[tuple[str, dict]]:
    level = side in ("north", "south")
    middle, half = ground_of(crown, room)
    axis = 0 if level else 1
    face = middle[1 - axis] + half[1 - axis] * (1 if side in ("south", "east") else -1)
    found = [(p["key"].removesuffix("/lintel"), p) for p in crown["miniature_ground"] if p["part"] == part and p["key"].endswith("/lintel") and round(p["yaw"]) % 360 == YAW[side]
             and abs(p["origin"][2 * axis] - middle[axis]) < half[axis] and abs(p["origin"][2 * (1 - axis)] - face) < NEAR_WALL]
    return sorted(found, key=lambda one: one[0])


def windows_of(crown: dict, room: str, side: str) -> list[tuple[str, dict, dict]]:
    named = {p["key"]: p for p in crown["miniature_ground"]}
    return [(home, lintel, named[home + "/sill"]) for home, lintel in openings_of(crown, room, side, "window")]


def shutters(crown: dict, room: str, side: str, counter: bool, colour: str) -> list[dict]:
    rows = []
    for home, lintel, sill in windows_of(crown, room, side):
        key, yaw, wide = "trade/" + home, lintel["yaw"], lintel["size"][0] + WIDER
        foot = [lintel["origin"][0], 0.0, lintel["origin"][2]]
        ledge = sill["origin"][1] + sill["size"][1] / 2
        hinge = lintel["origin"][1] + FLAP_ABOVE
        drop = math.radians(FLAP_DROP)
        middle = (WALL_THICK + FLAP_DEEP / 2 * math.cos(drop), hinge - FLAP_DEEP / 2 * math.sin(drop))
        reach = FLAP_DEEP - STAY_IN
        edge = (WALL_THICK + reach * math.cos(drop), hinge - reach * math.sin(drop) - FLAP_THICK)
        rows.append(box(key + "/flap", "trade_flap", foot, yaw, (0.0, middle[1], middle[0]), (wide, FLAP_THICK, FLAP_DEEP), FLAP_DROP, "shutter", colour))
        stand = (WALL_THICK, ledge)
        if counter:
            stand = (WALL_THICK + COUNTER_DEEP - STAY_IN, ledge + COUNTER_THICK / 2)
            rows.append(box(key + "/counter", "trade_counter", foot, yaw, (0.0, ledge, WALL_THICK + COUNTER_DEEP / 2), (wide, COUNTER_THICK, COUNTER_DEEP), 0.0, "shutter", colour))
        for hand, across in (("l", -wide / 2 + STAY), ("r", wide / 2 - STAY)):
            rows.append(rod(f"{key}/stay-{hand}", foot, yaw, across, stand, edge))
            if counter:
                rows.append(rod(f"{key}/strut-{hand}", foot, yaw, across, (WALL_THICK, ledge - STRUT_FALL), (stand[0], ledge - COUNTER_THICK / 2)))
    return rows


def bracket(crown: dict, room: str, side: str) -> dict:
    doors = openings_of(crown, room, side, "door")
    if len(doors) != 1:
        raise ValueError(f"{room}: a sign hangs beside the one door of its side")
    door, yaw = doors[0][1], doors[0][1]["yaw"]
    level = side in ("north", "south")
    along = turned(yaw, 1.0, 0.0)[0 if level else 1]
    middle, halves = ground_of(crown, room)
    half = halves[0 if level else 1]
    at = (door["origin"][0 if level else 2] - middle[0 if level else 1]) * along
    aside = door["size"][0] / 2 + bree_crowns.SIGN_BESIDE
    spot = next((aside + spare for spare in (0.0, -2 * aside - bree_crowns.SIGN_REACH) if abs(at + aside + spare) < half and at + aside + spare + bree_crowns.SIGN_REACH < half), None)
    if spot is None:
        raise ValueError(f"{room}: no wall beside the door for a sign")
    x, z = turned(yaw, spot, WALL_FRONT)
    return {"key": f"sign/{side}", "part": "inn_sign", "shape": "anchor", "role": "detail", "layer": "wall",
            "origin": [round(door["origin"][0] + x, 4), bree_crowns.SIGN_HIGH, round(door["origin"][2] + z, 4)], "size": [0.0, 0.0, 0.0], "yaw": yaw, "pitch": 0.0, "material": BOARD_WOOD}


def sign(crown: dict, room: str, side: str, emblem: str) -> list[dict]:
    hung = bracket(crown, room, side)
    rows, yaw = [hung], hung["yaw"]
    x, z = turned(yaw, BOARD_MIDDLE[0], BOARD_MIDDLE[2])
    foot = [hung["origin"][0] + x, hung["origin"][1] + BOARD_MIDDLE[1], hung["origin"][2] + z]
    for at, (material, colour, along, up, wide, high) in enumerate(plot_house.table()["signs"][emblem]):
        rows.append(box(f"{hung['key']}/emblem-{at}", "sign_emblem", foot, yaw + BOARD_TURN, (along, up, 0.0), (wide, high, BOARD_THICK + 2 * (RELIEF + OVER_LAST * at)), 0.0, material, colour))
    return rows


def dress(crown: dict, room: str, side: str, kind: dict, board: str, colour: str) -> None:
    if kind.get("front"):
        crown["placements"] += shutters(crown, room, side, kind["front"] == "stall", colour)
    if board:
        crown["placements"] += sign(crown, room, side, board)
