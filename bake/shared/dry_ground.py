from __future__ import annotations

from bake.shared import vocab

FIELD = "water_dry"
RECORD = "dry_ground"
LAND, BED, WATER = "land", "bed", "water"
DRY = (LAND, BED)
GROUNDS = DRY + (WATER,)
WATERS = vocab.terrain("water")


def ground_of(entry):
    value = entry.get(FIELD) if isinstance(entry, dict) else None
    ground = value.get("ground") if isinstance(value, dict) else None
    return ground if ground in DRY else ""


def stated(entries):
    found = {str(rid): ground_of(entry) for rid, entry in entries.items()}
    return {rid: ground for rid, ground in found.items() if ground}


def laid_dry(terrain, natural):
    return terrain in WATERS and bool(natural) and natural not in WATERS


def of_settle(settle, terrain_of):
    if not settle:
        return {}
    if "dry_beds" not in settle:
        raise ValueError("settle_input has no `dry_beds` (made before FIX.1347): run step 3r again")
    beds = {str(rid) for rid in settle["dry_beds"]}
    return {str(rid): {"terrain": natural, "ground": BED if str(rid) in beds else LAND}
            for rid, natural in sorted((settle.get("natural") or {}).items(), key=lambda row: int(row[0])) if laid_dry(terrain_of(str(rid)), natural)}


def laid(rooms, record):
    out = dict(rooms)
    for rid, row in (record or {}).items():
        key = rid if rid in rooms else int(rid) if rid.isdigit() and int(rid) in rooms else None
        if key is not None and rooms[key]["terrain"] in WATERS:
            out[key] = dict(rooms[key], terrain=row["terrain"], dry_ground=row["ground"])
    return out


def record_of(rooms):
    return {str(rid): {"terrain": room["terrain"], "ground": room["dry_ground"]} for rid, room in sorted(rooms.items(), key=lambda row: int(row[0]))
            if room.get("dry_ground")}
