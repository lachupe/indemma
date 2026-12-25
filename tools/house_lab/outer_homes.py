from __future__ import annotations

import json
import sys
from dataclasses import replace
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
if not __package__:
    sys.path.insert(0, str(ROOT))

from bake.room_rules.side_records import kit_house
from bake.ways import way_records
from tools.house_lab import home_site, homes

OUT_PATH = ROOT / "data" / "house_kit" / "outer" / "homes.json"

OPEN_HOMES: tuple[tuple[str, str, dict], ...] = (
    ("space:house-11110", "farmhouse", {}),
    ("space:house-113698", "farmhouse", {}),
    ("space:house-113702", "farmhouse", {}),
    ("space:an-old-mountain-hut", "hut", {}),
    ("space:abandoned-mountain-cabin", "cabin", {}),
    ("space:house-108347", "cabin", {}),
    ("space:humble-home", "cottage", {}),
    ("space:abandoned-farmhouse", "farmhouse", {}),
    ("space:house-18769", "farmhouse", {}),
    ("space:house-113072", "cabin", {}),
    ("space:house-5497", "hut", {"sag": True}),
    ("space:house-5514", "hut", {}),
    ("space:house-113080", "cottage", {}),
    ("space:house-119768", "cottage", {}),
    ("space:house-11030", "barn", {}),
    ("space:house-10960", "cottage", {}),
    ("space:house-4750", "hut", {}),
    ("space:house-120206", "barn", {}),
    ("space:house-438", "hut", {}),
    ("space:an-old-decaying-farmhouse", "cabin", {}),
)

OPERABLE_HOMES: tuple[tuple[str, str, dict], ...] = (
    ("space:a-farmer-s-hut", "hut", {}),
    ("space:house-13125", "cabin", {}),
    ("space:an-abandoned-mountain-cabin", "cabin", {}),
    ("space:house-117262", "hut", {}),
    ("space:house-1389", "barn", {}),
    ("space:an-untidy-kitchen", "cabin", {}),
    ("space:house-103449", "cabin", {}),
    ("space:house-2044", "hut", {}),
    ("space:sleeping-quarters", "hut", {}),
    ("space:house-12035", "hut", {}),
    ("space:house-11331", "cabin", {}),
    ("space:shepherdess-home", "cabin", {}),
    ("space:house-7360", "hut", {}),
    ("space:seedy-hideout", "cottage", {}),
    ("space:house-15920", "hut", {}),
    ("space:house-2176", "farmhouse", {}),
    ("space:a-small-farmhouse", "cottage", {}),
    ("space:entranceway-inside-a-farmhouse", "farmhouse", {}),
    ("space:house-973", "hut", {}),
)


def _single_entry(space: str, members: list[str], rows: dict) -> tuple[str, dict, dict]:
    entries = [(key, face) for key, row in rows.items() if row.get("drawer") == "model:" + space
               for face in row["faces"].values() if face["room"] in members and face.get("exit")]
    if len(entries) != 1:
        raise ValueError(f"{space}: expected one exterior way")
    key, face = entries[0]
    return key, face, rows[key]


def open_home_plan(look: homes.Look, seed: str, old: bool, members: list[str], face_dir: str) -> dict:
    laid = homes.laid(look, seed, face_dir)
    laid["placements"] = [p for p in laid["placements"] if p["part"] != "door_leaf"]
    return laid | {"old": old, "rooms": members, "leaf_kind": "none"}


def operable_home_plan(look: homes.Look, seed: str, old: bool, members: list[str], key: str, face: dict, row: dict) -> dict:
    window = face["window"]
    size = [window["width"], window["height"]]
    if "closed" not in row["states"] or row["leaf"]["size"] != size:
        raise ValueError(f"{seed}: {key} needs a fitted operable door")
    for end in row["faces"].values():
        if [end["window"]["width"], end["window"]["height"]] != size:
            raise ValueError(f"{seed}: {key} has incompatible door openings")
    laid = homes.laid(look, seed, face["dir"])
    return laid | {"old": old, "rooms": members, "way": key, "way_opening": size, "leaf_kind": row["leaf"]["kind"]}


def build_outer_homes(world_root: Path | None = None) -> dict:
    sys.path.insert(0, str(ROOT / "tools"))
    import house_drawers

    base = world_root or ROOT
    world = house_drawers.Baked(str(base))
    rows = way_records.read_sides(way_records.path_in(base / "data" / "world"))
    ground = home_site.read(base / "data" / "world", world.spaces)
    spaces = {}
    for operable, group in ((False, OPEN_HOMES), (True, OPERABLE_HOMES)):
        for space, kind, overrides in group:
            record = world.spaces[space]
            members = [str(room) for room in record.get("claimed") or record["members"]]
            key, face, row = _single_entry(space, members, rows)
            outside = next(held for held in row["faces"].values() if held["room"] == face["far"])
            fit = record["front_fit"]
            door = tuple(at * home_site.CELL_UNITS + toward + along for at, toward, along in zip(fit["at"], fit["toward"], outside["window"]["at"], strict=True))
            site = home_site.Site(space, door, face["dir"], record["land"])
            texts = {room: world.rooms[room]["text"].partition(" . ") for room in members}
            indoor = [room for room in members if world.rooms[room].get("indoor")] or members
            read = {room: (world.rooms[room]["look"].get("materials") or {}) for room in indoor}
            state = kit_house.state_named("cottage", {room: r.get("state") for room, r in read.items()},
                                          {room: kit_house.old_named(texts[room][0]) for room in indoor},
                                          {room: kit_house.falling_named(texts[room][0], texts[room][2]) for room in indoor})
            text = " ".join(part for _, _, part in texts.values()) + " " + world.rooms[face["far"]]["text"]
            near = replace(ground, homes={k: r for k, r in ground.homes.items() if k != space})
            look = home_site.chosen(site, kind, text, near)
            other_dirs = sorted({
                f["dir"] for rk, r in rows.items() if rk != key
                for f in r["faces"].values() if f["room"] in members and f.get("far") not in members and f.get("exit") and not f.get("secret") and f["dir"] in homes.COMPASS and f["dir"] != face["dir"]
                and r.get("drawer") == "way_object"
            })
            extra_doors = tuple(homes.compass_to_local(d, face["dir"]) for d in other_dirs if homes.compass_to_local(d, face["dir"]) != "front")
            if extra_doors:
                look = replace(look, extra_doors=extra_doors, chimney="ridge" if look.chimney in extra_doors else look.chimney)
            if overrides:
                if overrides.get("wall") == "log":
                    look = replace(look, wall="log", paint="")
                if "open_sides" in overrides:
                    look = replace(look, open_sides=overrides["open_sides"])
                if overrides.get("sag"):
                    look = replace(look, wear=look.wear + ("sag",))
            if operable:
                spaces[space] = operable_home_plan(look, space, state != "kept", members, key, face, row)
            else:
                if row["leaf"]["kind"] != "none":
                    raise ValueError(f"{space}: {key} expected open doorway")
                spaces[space] = open_home_plan(look, space, state != "kept", members, face["dir"])
    return {"schema": "house-kit-outer-1", "spaces": spaces}


def main() -> None:
    world_root = Path(sys.argv[1]) if len(sys.argv) > 1 else ROOT
    doc = build_outer_homes(world_root)
    OUT_PATH.parent.mkdir(parents=True, exist_ok=True)
    OUT_PATH.write_text(json.dumps(doc, separators=(",", ":")), encoding="utf-8")
    total_pieces = sum(len(v["placements"]) for v in doc["spaces"].values())
    print(f"wrote {OUT_PATH}: {len(doc['spaces'])} outer homes, {total_pieces} pieces")


if __name__ == "__main__":
    main()
