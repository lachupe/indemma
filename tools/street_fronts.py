from __future__ import annotations

import argparse
import json
import random
import sys
from pathlib import Path

if not __package__:
    sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

from bake.shared import paths as store_paths  # noqa: E402

ROOT = Path(store_paths.ROOT)

UNIT = 8
LANE = 2
ALLEY = 3
ALLEY_CENTRE = 3.0
DOORWAY = 2
REPAIRS = 5
CHOICES = 6
TRIES = 90
OFFSETS = {"west": (-1, 0), "north": (0, 1), "east": (1, 0), "south": (0, -1)}
OPPOSITE = {"west": "east", "east": "west", "north": "south", "south": "north"}
SPEC_DIR = ROOT / "tools" / "place_by_hand"
WIDTHS = ROOT / "data" / "house_kit" / "street_widths.json"
CROWNS = ROOT / "data" / "house_kit" / "bree_crowns.json"
WORDS = "MAPEDIT.1490, the user, 2026-12-19: \"I was promised narrow street, like in the POC\""


class Town:
    def __init__(self, cells: dict, taken: dict, streets: set, houses: set, open_rooms: set, roofed: set, exits: dict, fixed: dict, profiles: dict):
        self.cells, self.taken = cells, taken
        self.streets, self.houses, self.open_rooms = streets, houses, open_rooms
        self.roofed, self.exits, self.fixed, self.profiles = roofed, exits, fixed, profiles
        at = {cell: room for room, cell in cells.items()}
        self.at = at
        self.beside = {room: {side: at.get((x + dx, y + dy)) for side, (dx, dy) in OFFSETS.items()} for room, (x, y) in cells.items()}

    def grows(self, room: str) -> bool:
        return room in self.houses or room in self.streets or room in self.open_rooms

    def rects(self, trims: dict) -> dict | None:
        found = {}
        for room in {room for room, _ in trims} | {self.beside[room][side] for room, side in trims}:
            x, y = self.cells[room]
            box = [x * UNIT, y * UNIT, (x + 1) * UNIT, (y + 1) * UNIT]
            for index, (side, sign) in enumerate((("west", 1), ("south", 1), ("east", -1), ("north", -1))):
                other = self.beside[room][side]
                trim = trims.get((room, side), 0)
                gain = trims.get((other, OPPOSITE[side]), 0) if other else 0
                if trim and gain:
                    return None
                box[index] += sign * (trim - gain)
            if box[2] - box[0] < 2 or box[3] - box[1] < 2:
                return None
            found[room] = box
        return found

    def faults(self, trims: dict) -> list:
        for room, side in trims:
            other = self.beside[room][side]
            if room not in self.streets or not other or not self.grows(other):
                return [("side", room, side)]
        rects = self.rects(trims)
        if rects is None:
            return [("side",)]
        owner, faults = {}, []
        for room, box in rects.items():
            for x in range(box[0], box[2]):
                for y in range(box[1], box[3]):
                    if (x, y) in owner:
                        faults.append(("over", x, y))
                    owner[(x, y)] = room
        for room in rects:
            cx, cy = self.cells[room]
            faults.extend(("hole", x, y) for x in range(cx * UNIT, (cx + 1) * UNIT) for y in range(cy * UNIT, (cy + 1) * UNIT)
                          if (x, y) not in owner)
        for x, y in owner:
            held = self.taken.get((x // UNIT, y // UNIT), ())
            if not held or any(room not in rects for room in held):
                faults.append(("over", x, y))
        for room, box in rects.items():
            for side in self.exits[room]:
                other = self.beside[room][side]
                if not other:
                    continue
                ox, oy = self.cells[other]
                far = rects.get(other, [ox * UNIT, oy * UNIT, (ox + 1) * UNIT, (oy + 1) * UNIT])
                axis = 1 if side in ("west", "east") else 0
                if min(box[axis + 2], far[axis + 2]) - max(box[axis], far[axis]) < DOORWAY:
                    faults.append(("side", room, side))
                elif {room, other} & self.roofed and box[axis] + box[axis + 2] != far[axis] + far[axis + 2]:
                    faults.append(("door", *self.cells[room]))
            for side, (low, high) in self.fixed[room].items():
                axis = 1 if side in ("west", "east") else 0
                if min(box[axis + 2], high) - max(box[axis], low) < min(DOORWAY, high - low, UNIT):
                    faults.append(("side", room, side))
        return faults

    def repaired(self, trims: dict, depth: int, seen: set) -> dict | None:
        key = frozenset(trims.items())
        if key in seen:
            return None
        seen.add(key)
        faults = self.faults(trims)
        if not faults:
            return trims
        if not depth or any(fault[0] == "side" for fault in faults):
            return None
        near = set()
        for kind, x, y in (faults[0], faults[-1]):
            cell = (x, y) if kind == "door" else (x // UNIT, y // UNIT)
            near.update(self.at.get((cell[0] + dx, cell[1] + dy)) for dx in (-1, 0, 1) for dy in (-1, 0, 1))
        options = []
        for room in sorted((near - {None}) & self.streets):
            for side, other in self.beside[room].items():
                if (room, side) in trims or not other or not self.grows(other):
                    continue
                for trim in sorted(set(trims.values())):
                    wider = {**trims, (room, side): trim}
                    left = len(self.faults(wider))
                    if left < len(faults):
                        options.append((left, room, side, trim))
        for _, room, side, trim in sorted(options)[:CHOICES]:
            found = self.repaired({**trims, (room, side): trim}, depth - 1, seen)
            if found:
                return found
        return None

    def axis(self, room: str) -> tuple:
        return ("north", "south") if self.profiles[room]["axis"] == "ew" else ("west", "east")

    def wanted(self) -> list:
        fronts = [(room, side) for room in sorted(self.streets) for side, other in self.beside[room].items() if other in self.houses]
        yards = [(room, side) for room in sorted(self.streets & set(self.profiles)) for side in self.axis(room)
                 if self.beside[room][side] in self.open_rooms]
        return fronts + yards

    def worth(self, trims: dict) -> float:
        total = -0.05 * len(trims)
        for room in self.streets:
            faced = {side for side, other in self.beside[room].items() if other in self.houses and (room, side) in trims}
            weight = 3 if room in self.profiles else 1
            total += weight * (len(faced) + 2 * any(OPPOSITE[side] in faced for side in faced))
            if room in self.profiles:
                total += sum(1 for side in self.axis(room) if (room, side) in trims and side not in faced)
        return total

    def solved(self) -> dict:
        rng, best = random.Random(0), {}
        for _ in range(TRIES):
            sizes = {room: ALLEY if row["centre"] <= ALLEY_CENTRE and rng.random() < 0.7 else LANE for room, row in self.profiles.items()}
            order = sorted(self.wanted(), key=lambda want: (want[0] not in self.profiles) + rng.random() * 1.5)
            trims = {}
            for room, side in order:
                if (room, side) not in trims:
                    trims = self.repaired({**trims, (room, side): sizes.get(room, LANE)}, REPAIRS, set()) or trims
            if self.worth(trims) > self.worth(best):
                best = trims
        return best


def dry_layout():
    from bake.layout_py import layout_load
    from bake.layout_rooms import solve
    people = json.loads((ROOT / "data/world/people.json").read_text(encoding="utf-8"))
    return solve.place(layout_load.load(store_paths.map_path(), str(ROOT), people, bake_folder=str(ROOT / "data/world")))


def own_rooms(name: str) -> set:
    path = SPEC_DIR / (name + ".json")
    return {row["room"].removeprefix("map:") for row in json.loads(path.read_text(encoding="utf-8"))["rooms"]} if path.exists() else set()


def town_of(state, facts: dict, frame: str, own: set) -> Town:
    from bake.layout_py import map_layout as ml
    layout = state.layout
    plans = json.loads(CROWNS.read_text(encoding="utf-8"))["crowns"].values()
    single = {plan["rooms"][0] for plan in plans if len(plan["rooms"]) == 1}
    cells, taken = {}, {}
    for room, row in facts.items():
        if ml.frame_of(layout, room) != frame or ml.storey_of(layout, room) != 0:
            continue
        cell = ml.cell_of(layout, room)
        taken.setdefault((cell[0], cell[1]), []).append(room)
        whole = room in own or ml.rect_of(layout, room) == (cell[0] - 0.5, cell[1] - 0.5, 1.0, 1.0)
        if whole and not ml.realised(layout, room):
            cells[room] = (cell[0], cell[1])
    cells = {room: cell for room, cell in cells.items() if len(taken[cell]) == 1}
    open_sky = {room for room in cells if facts[room]["sky"] == "open" and not facts[room]["bridge"]}
    streets = {room for room in open_sky if facts[room]["floor_terrain"] == "CITY" and not facts[room]["natural_city"]}
    houses = {room for room in cells if facts[room]["sky"] == "roofed" and room in single and not facts[room]["home"]}
    roofed = {room for room in cells if facts[room]["sky"] == "roofed"}
    exits = {room: [side for side in OFFSETS if set(facts[room]["exits"].get(side, {}).get("targets", ())) & set(cells)] for room in cells}
    profiles = {room: row for room, row in json.loads(WIDTHS.read_text(encoding="utf-8")).items() if room in streets}
    fixed = {room: {} for room in cells}
    for room in cells:
        for side in OFFSETS:
            for far in facts[room]["exits"].get(side, {}).get("targets", ()):
                if far in facts and far not in cells and ml.frame_of(layout, far) == frame and ml.storey_of(layout, far) == 0:
                    rect, axis = ml.rect_of(layout, far), 1 if side in ("west", "east") else 0
                    low, high = ((edge + 0.5) * UNIT for edge in (rect[axis], rect[axis] + rect[axis + 2]))
                    if min(high, (cells[room][axis] + 1) * UNIT) > max(low, cells[room][axis] * UNIT):
                        fixed[room][side] = (low, high)
    return Town(cells, taken, streets, houses, open_sky - streets, roofed, exits, fixed, profiles)


def described(town: Town, trims: dict, room: str) -> str:
    said = []
    for side in OFFSETS:
        other = town.beside[room][side]
        if (room, side) in trims:
            said.append("its %s edge moves in %g m" % (side, trims[(room, side)] * 16 / UNIT))
        elif other and (other, OPPOSITE[side]) in trims:
            said.append("it reaches %g m further %s, up to the lane" % (trims[(other, OPPOSITE[side])] * 16 / UNIT, side))
    return ", ".join(said)


def spec_of(town: Town, trims: dict, frame: str, name: str) -> dict:
    rows = []
    for room, box in sorted(town.rects(trims).items(), key=lambda item: int(item[0])):
        size = [(box[2] - box[0]) / UNIT, (box[3] - box[1]) / UNIT]
        row = {"room": "map:" + room, "frame": frame, "at": [(box[0] + box[2]) / 2 / UNIT - 0.5, (box[1] + box[3]) / 2 / UNIT - 0.5, 0],
               "size": size, "evidence": "%s. Houses stand up to the lane, the cell is unchanged: %s. Undo: drop this line" % (WORDS, described(town, trims, room))}
        if size[0] * size[1] < 1.0:
            row["fields"] = {"scale": 1}
        rows.append(row)
    return {"name": name, "who": "the user, 2026-12-22, House kit MAPEDIT.1490", "rooms": rows}


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("frame")
    parser.add_argument("name")
    taken = parser.parse_args()
    from bake.shared import godot_variant
    facts = godot_variant.json_value(str(ROOT / "data/world/rooms.json.gz"))["rooms"]
    town = town_of(dry_layout(), facts, taken.frame, own_rooms(taken.name))
    trims = town.solved()
    spec = spec_of(town, trims, taken.frame, taken.name)
    path = SPEC_DIR / (taken.name + ".json")
    path.write_text(json.dumps(spec, indent="\t", ensure_ascii=False) + "\n", encoding="utf-8")
    left = [want for want in town.wanted() if want not in trims]
    print("%s: %d rooms, %d edges moved, not moved %s" % (path.name, len(spec["rooms"]), len(trims), left))


if __name__ == "__main__":
    main()
