from __future__ import annotations

import argparse
import json
import math
import multiprocessing
import random
import re
import sys
from pathlib import Path

if not __package__:
    sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

from bake.shared import paths as store_paths  # noqa: E402

ROOT = Path(store_paths.ROOT)

UNIT = 8
LANE = 4
ALLEY = 2
ALLEY_CENTRE = 3.0
STEPS = (0, 2, 3, 4)
LONGEST = 13
DOORWAY = 2
REPAIRS = 4
CHOICES = 5
TRIES = 8
WORKERS = 2
MOVES = 4000
WARMTH = 0.6
GROWTH = 0.04
BROAD = re.compile(r"\b(wide|square|plaza|gate|yard|range|sign|entrance|front)\b", re.IGNORECASE)
OFFSETS = {"west": (-1, 0), "north": (0, 1), "east": (1, 0), "south": (0, -1)}
OPPOSITE = {"west": "east", "east": "west", "north": "south", "south": "north"}
SPEC_DIR = ROOT / "tools" / "place_by_hand"
WIDTHS = ROOT / "data" / "house_kit" / "street_widths.json"
FENCES = ROOT / "data" / "house_kit" / "street_fences.json"
CROWNS = ROOT / "data" / "house_kit" / "bree_crowns.json"
TICKET = re.compile(r"\b[A-Z]+\.\d+\b")
WORDS = "MAPEDIT.1490, the user, 2026-12-19: \"I was promised narrow street, like in the POC\""


class Town:
    def __init__(self, cells: dict, taken: dict, streets: set, houses: set, open_rooms: set, exits: dict, fixed: dict, profiles: dict,
                 held: frozenset = frozenset()):
        self.cells, self.taken = cells, taken
        self.streets, self.houses, self.open_rooms = streets, houses, open_rooms
        self.exits, self.fixed, self.profiles, self.held = exits, fixed, profiles, held
        at = {cell: room for room, cell in cells.items()}
        self.at = at
        self.beside = {room: {side: at.get((x + dx, y + dy)) for side, (dx, dy) in OFFSETS.items()} for room, (x, y) in cells.items()}

    def grows(self, room: str) -> bool:
        return room in self.houses or room in self.streets or room in self.open_rooms

    def rects(self, trims: dict) -> dict | None:
        found = {}
        for room in sorted({room for room, _ in trims} | {self.beside[room][side] for room, side in trims}):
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
            for side, (low, high) in self.fixed[room].items():
                axis = 1 if side in ("west", "east") else 0
                if min(box[axis + 2], high) - max(box[axis], low) < min(DOORWAY, high - low, UNIT):
                    faults.append(("side", room, side))
        return faults

    def moved(self, trims: dict, room: str, side: str, trim: int) -> dict:
        found = {want: size for want, size in trims.items() if want != (room, side)}
        return {**found, (room, side): trim} if trim else found

    def movable(self, room: str) -> list:
        return [side for side, other in self.beside[room].items() if other and self.grows(other) and (room, side) not in self.held]

    def repaired(self, trims: dict, depth: int, locked: frozenset) -> dict | None:
        faults = self.faults(trims)
        if not faults:
            return trims
        if not depth or any(fault[0] == "side" for fault in faults):
            return None
        near = set()
        for _, x, y in (faults[0], faults[-1]):
            near.update(self.at.get((x // UNIT + dx, y // UNIT + dy)) for dx in (-1, 0, 1) for dy in (-1, 0, 1))
        options = []
        for room in sorted((near - {None}) & self.streets):
            for side in self.movable(room):
                for trim in STEPS:
                    if (room, side) in locked or trim == trims.get((room, side), 0):
                        continue
                    other = self.moved(trims, room, side, trim)
                    left = self.faults(other)
                    if len(left) < len(faults) and all(fault[0] != "side" for fault in left):
                        options.append((len(left), self.cost(other), room, side, trim))
        for _, _, room, side, trim in sorted(options)[:CHOICES]:
            found = self.repaired(self.moved(trims, room, side, trim), depth - 1, locked | {(room, side)})
            if found is not None:
                return found
        return None

    def lanes(self) -> list:
        found = []
        for room in sorted(self.streets):
            profile = self.profiles.get(room)
            for axis, sides in enumerate((("west", "east"), ("south", "north"))):
                walk = [side for side in self.exits[room] if side not in sides and self.beside[room][side] not in self.houses]
                along = profile is not None and (profile["axis"] == "ew") == (axis == 1)
                if along or (walk and any(self.beside[room][side] in self.houses for side in sides)):
                    found.append((room, axis, ALLEY if along and profile["centre"] <= ALLEY_CENTRE else LANE, 3 if profile else 1))
        return found

    def owners(self, rects: dict) -> dict:
        return {(x, y): room for room, box in rects.items() for x in range(box[0], box[2]) for y in range(box[1], box[3])}

    def fronted(self, rects: dict, owner: dict, room: str, side: str) -> bool:
        box, (dx, dy) = rects[room], OFFSETS[side]
        line = {"west": box[0], "east": box[2] - 1, "south": box[1], "north": box[3] - 1}[side]
        cells = [(line + dx, y) for y in range(box[1], box[3])] if dx else [(x, line + dy) for x in range(box[0], box[2])]
        fronts = self.houses | (self.open_rooms if room in self.profiles else set())
        beyond = [owner.get(cell) or self.at.get((cell[0] // UNIT, cell[1] // UNIT)) for cell in cells]
        return 2 * sum(other in fronts for other in beyond) >= len(beyond)

    def widths(self, trims: dict, rects: dict) -> list:
        owner = self.owners(rects)
        found = []
        for room, axis, wanted, weight in self.lanes():
            sides = [side for side in (("west", "east"), ("south", "north"))[axis] if (room, side) in trims]
            given = sum(trims[(room, side)] for side in sides if self.fronted(rects, owner, room, side))
            found.append((room, axis, UNIT - given, wanted, weight))
        return found

    def cost(self, trims: dict) -> float:
        rects = self.rects(trims)
        if rects is None:
            return math.inf
        total = 0.03 * len(trims)
        for room, axis, width, wanted, weight in self.widths(trims, rects):
            left = rects[room][axis + 2] - rects[room][axis] if room in rects else UNIT
            total += weight * (max(0, width - wanted) + max(0, wanted - left)) / 2
        for room in sorted(set(rects) - self.streets):
            box = rects[room]
            wide, deep = box[2] - box[0], box[3] - box[1]
            if max(wide, deep) > LONGEST:
                return math.inf
            total += GROWTH * ((wide - UNIT) ** 2 + (deep - UNIT) ** 2) / 4
        return total

    def moves(self) -> list:
        return [(room, side) for room in sorted(self.streets) for side in self.movable(room)]

    def searched(self, seed: int) -> tuple:
        rng, here = random.Random(seed), {}
        cost = self.cost(here)
        best = (cost, [], here)
        moves = self.moves()
        for step in range(MOVES if moves else 0):
            room, side = rng.choice(moves)
            trim = rng.choice(STEPS)
            if trim == here.get((room, side), 0):
                continue
            tried = self.repaired(self.moved(here, room, side, trim), REPAIRS, frozenset({(room, side)}))
            if tried is None:
                continue
            after = self.cost(tried)
            if after <= cost or rng.random() < math.exp((cost - after) / (WARMTH * (1 - step / MOVES))):
                here, cost = tried, after
                best = min(best, (cost, sorted(here.items()), here), key=lambda one: one[:2])
        return best

    def settled(self, trims: dict) -> dict:
        cost, better = self.cost(trims), True
        while better:
            better = False
            for room, side in self.moves():
                for trim in STEPS:
                    if trim == trims.get((room, side), 0):
                        continue
                    tried = self.repaired(self.moved(trims, room, side, trim), REPAIRS, frozenset({(room, side)}))
                    if tried is not None and self.cost(tried) < cost - 1e-9:
                        trims, cost, better = tried, self.cost(tried), True
        return trims

    def solved(self) -> dict:
        with multiprocessing.Pool(min(TRIES, WORKERS)) as pool:
            return self.settled(min(pool.map(self.searched, range(TRIES)), key=lambda one: one[:2])[2])


def dry_layout():
    from bake.layout_py import layout_load
    from bake.layout_rooms import solve
    people = json.loads((ROOT / "data/world/people.json").read_text(encoding="utf-8"))
    return solve.place(layout_load.load(store_paths.map_path(), str(ROOT), people, bake_folder=str(ROOT / "data/world")))


def own_rooms(name: str) -> set:
    path = SPEC_DIR / (name + ".json")
    return {row["room"].removeprefix("map:") for row in json.loads(path.read_text(encoding="utf-8"))["rooms"]} if path.exists() else set()


def town_of(state, facts: dict, frame: str, own: set, keep: set) -> Town:
    from bake.layout_py import map_layout as ml
    layout = state.layout
    plans = json.loads(CROWNS.read_text(encoding="utf-8"))["crowns"].values()
    single = {plan["rooms"][0] for plan in plans if len(plan["rooms"]) == 1}
    cells, taken = {}, {}
    for room in facts:
        if ml.frame_of(layout, room) != frame or ml.storey_of(layout, room) != 0:
            continue
        cell = ml.cell_of(layout, room)
        taken.setdefault((cell[0], cell[1]), []).append(room)
        whole = room in own or ml.rect_of(layout, room) == (cell[0] - 0.5, cell[1] - 0.5, 1.0, 1.0)
        if whole and room not in keep and not ml.realised(layout, room):
            cells[room] = (cell[0], cell[1])
    cells = {room: cell for room, cell in cells.items() if len(taken[cell]) == 1}
    open_sky = {room for room in cells if facts[room]["sky"] == "open" and not facts[room]["bridge"]}
    streets = {room for room in open_sky if facts[room]["floor_terrain"] == "CITY" and not facts[room]["natural_city"]
               and not BROAD.search(state.catalogue.rooms[room]["name"])}
    houses = {room for room in cells if facts[room]["sky"] == "roofed" and room in single and not facts[room]["home"]}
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
    held = set()
    for edge in json.loads(FENCES.read_text(encoding="utf-8")):
        for room, side in (face.split(":") for face in edge.split("|")):
            held.update((room, other) for other in OFFSETS if other != OPPOSITE[side])
    return Town(cells, taken, streets, houses, open_sky - streets, exits, fixed, profiles, frozenset(held))


def described(town: Town, trims: dict, room: str) -> str:
    said = []
    for side in OFFSETS:
        other = town.beside[room][side]
        if (room, side) in trims:
            said.append("its %s edge moves in %g m" % (side, trims[(room, side)] * 16 / UNIT))
        elif other and (other, OPPOSITE[side]) in trims:
            said.append("it reaches %g m further %s, up to the lane" % (trims[(other, OPPOSITE[side])] * 16 / UNIT, side))
    return ", ".join(said)


def older_moves(name: str) -> dict:
    found = {}
    for path in sorted(SPEC_DIR.glob("*.json")):
        spec = json.loads(path.read_text(encoding="utf-8"))
        if spec.get("name") == path.stem != name:
            for row in spec.get("rooms", ()):
                ticket = TICKET.search(row.get("evidence", ""))
                if "at" in row and ticket:
                    found[(row["room"].removeprefix("map:"), row["frame"], *map(float, row["at"][:2]))] = ticket.group()
    return found


def undo(town: Town, older: dict, frame: str, room: str) -> str:
    x, y = town.cells[room]
    ticket = older.get((room, frame, float(x), float(y)))
    if not ticket:
        return "Undo: drop this line and its size"
    return "Undo: set `at` back to [%d, %d], where %s put this room, and drop the size; without the line %s is undone too" % (x, y, ticket, ticket)


def spec_of(town: Town, trims: dict, frame: str, name: str, older: dict) -> dict:
    rows = []
    for room, box in sorted(town.rects(trims).items(), key=lambda item: int(item[0])):
        size = [(box[2] - box[0]) / UNIT, (box[3] - box[1]) / UNIT]
        row = {"room": "map:" + room, "frame": frame, "at": [(box[0] + box[2]) / 2 / UNIT - 0.5, (box[1] + box[3]) / 2 / UNIT - 0.5, 0],
               "size": size, "evidence": "%s. Houses stand up to the lane, the cell is unchanged: %s. %s"
               % (WORDS, described(town, trims, room), undo(town, older, frame, room))}
        if size[0] * size[1] < 1.0:
            row["fields"] = {"scale": 1}
        rows.append(row)
    return {"name": name, "who": "the user, 2026-12-22, House kit MAPEDIT.1490", "rooms": rows}


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("frame")
    parser.add_argument("name")
    parser.add_argument("--keep", nargs="*", default=[], help="rooms whose rectangle stays as it is")
    taken = parser.parse_args()
    from bake.shared import godot_variant
    facts = godot_variant.json_value(str(ROOT / "data/world/rooms.json.gz"))["rooms"]
    town = town_of(dry_layout(), facts, taken.frame, own_rooms(taken.name), set(taken.keep))
    trims = town.solved()
    spec = spec_of(town, trims, taken.frame, taken.name, older_moves(taken.name))
    path = SPEC_DIR / (taken.name + ".json")
    path.write_text(json.dumps(spec, indent="\t", ensure_ascii=False) + "\n", encoding="utf-8")
    wide = ["%s %g m" % (room, width * 16 / UNIT) for room, _, width, wanted, _ in town.widths(trims, town.rects(trims)) if width > wanted]
    print("%s: %d rooms, %d edges moved, still wider than asked: %s" % (path.name, len(spec["rooms"]), len(trims), ", ".join(wide)))


if __name__ == "__main__":
    main()
