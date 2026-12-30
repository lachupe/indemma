from __future__ import annotations

from bake.shared import vocab

FIELD = "water_dry"
RECORD = "dry_ground"
MAP_TERRAIN = "map_terrain"
LAND, BED, WATER = "land", "bed", "water"
DRY = (LAND, BED)
GROUNDS = DRY + (WATER,)
WATERS = vocab.terrain("water")
LAID_WET = "WATER"


def ground_of(entry):
    value = entry.get(FIELD) if isinstance(entry, dict) else None
    ground = value.get("ground") if isinstance(value, dict) else None
    return ground if ground in GROUNDS else ""


def stated(entries):
    found = {str(rid): ground_of(entry) for rid, entry in entries.items()}
    return {rid: ground for rid, ground in found.items() if ground}


def laid_dry(terrain, natural):
    return terrain in WATERS and bool(natural) and natural not in WATERS


def laid_wet(ground, terrain):
    return ground == WATER and bool(terrain) and terrain not in WATERS


def of_settle(settle, terrain_of):
    if not settle:
        return {}
    if "dry" not in settle:
        raise ValueError("settle_input has no `dry` (made before FIX.1347): run step 3r again")
    natural = settle.get("natural") or {}
    found = {}
    for rid, ground in sorted(settle["dry"].items(), key=lambda row: int(row[0])):
        terrain = terrain_of(str(rid))
        if laid_wet(ground, terrain):
            found[str(rid)] = {"terrain": LAID_WET, "ground": ground}
        elif ground in DRY and laid_dry(terrain, natural.get(rid)):
            found[str(rid)] = {"terrain": natural[rid], "ground": ground}
    return found


def laid(rooms, record):
    out = dict(rooms)
    for rid, row in (record or {}).items():
        key = rid if rid in rooms else int(rid) if rid.isdigit() and int(rid) in rooms else None
        if key is not None and (rooms[key]["terrain"] in WATERS) != (row["ground"] == WATER):
            out[key] = dict(rooms[key], terrain=row["terrain"], dry_ground=row["ground"])
    return out


def map_terrain(room):
    return room.get(MAP_TERRAIN) or room.get("terrain")


def record_of(rooms):
    return {str(rid): {"terrain": room["terrain"], "ground": room["dry_ground"]} for rid, room in sorted(rooms.items(), key=lambda row: int(row[0]))
            if room.get("dry_ground")}
