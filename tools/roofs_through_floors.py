#!/usr/bin/env python3
from __future__ import annotations

import argparse
import json
import re
import sys
from pathlib import Path

sys.path[:0] = [str(Path(__file__).resolve().parents[1]), str(Path(__file__).resolve().parent)]

import house_drawers  # noqa: E402

from bake.edges import plots  # noqa: E402
from bake.shared import game_file, mapxml  # noqa: E402
from bake.shared import paths as store_paths  # noqa: E402
from bake.shared.grid import CELL_UNITS, LEVEL_HEIGHT  # noqa: E402
from tools.house_lab.past_walls import in_units_of  # noqa: E402

ROOT = Path(store_paths.ROOT)
ROOF_CODE = ROOT / "src" / "runtime" / "rooms" / "map_roof.gd"
WALL_CODE = ROOT / "src" / "runtime" / "rooms" / "wall_pieces.gd"
RAISED = "fornost_crowns.json"
CROWNS = ("bree_crowns.json", "fornost_crowns.json", "elven_roofs.json")
ELVEN = ("elven", "silvan")
NEAR = 0.01
SHARE = 0.002


def lid_heights() -> dict[str, tuple[float, float]]:
    code = ROOF_CODE.read_text(encoding="utf-8")
    base = float(re.search(r"^const HEIGHT: float = ([\d.]+)", WALL_CODE.read_text(encoding="utf-8"), re.M)[1])

    def span(name: str) -> tuple[float, float]:
        block = re.search(rf"^const {name}: Dictionary = \{{(.*?)^\}}", code, re.M | re.S) or re.search(rf"^const {name}: Dictionary = (.*)$", code, re.M)
        rises = [float(value) for pair in re.findall(r"\"rise\": Vector2\(([\d.]+), ([\d.]+)\)", block[1]) for value in pair]
        return base + min(rises), base + max(rises)

    return {"wall": (base, base), "elven": span("ELVEN"), "other": span("COVERINGS")}


class Drawn:
    def __init__(self, root: Path):
        self.world = house_drawers.Baked(str(root))
        world = root / "data" / "world"
        tables = game_file.read_file(world / "layout.var")["tables"]
        names = {name: f"layout/{name}" for name in ("rects", "places", "frames")}
        fields = house_drawers.dict_rows(tables["fields"], set(names.values()))
        ids = {name: str(next(iter(fields[path].values()))["@"]) for name, path in names.items()}
        objects = house_drawers.dict_rows(tables["objects"], set(ids.values()))
        self.rects, self.local = objects[ids["rects"]], objects[ids["places"]]["local"]
        self.frames: dict[str, dict[str, list]] = {}
        self.frame_of: dict[str, str] = {}
        edges = house_drawers.Baked.read(str(world / "edges.json.gz"))
        self.plots = {str(plot["rooms"][0]): plot["design"] for plot in edges.get("plots", ())}
        for frame, held in edges["frames"].items():
            for room, row in held["rooms"].items():
                if row:
                    self.put(frame, room, [*row[:4], row[4] * LEVEL_HEIGHT + row[5], row[6]])
        self.homes = {}
        for space, record in self.world.spaces.items():
            built, front = (self.world.facts.get(space) or {}).get("lh"), record.get("front") or {}
            street = str(front.get("room", ""))
            if not record.get("legend_house") or not built or street not in self.frame_of:
                continue
            at, size = record["front_fit"]["at"], record["front_fit"]["size"]
            self.homes[str(front["to"])] = built.get("roof") or {}
            self.put(self.frame_of[street], str(front["to"]), [at[0] - size[0] / 2, at[1] - size[1] / 2, *size, self.row(street)[4], 1.0])
        cells = {str(room): cell for cluster in self.world.clusters.values() for room, cell in zip(cluster["rooms"], cluster["cells"], strict=True)}
        inside = objects[ids["frames"]]["frame_of"]
        land = {str(room.id): (room.x, room.y, room.z) for room in mapxml.rooms_of(mapxml.default_map()) if str(room.id) not in inside}
        cells = {**land, **cells}
        left = [room for room in {*cells, *self.rects["realised"], *self.local} if room not in self.frame_of]
        grounds = house_drawers.dict_rows(tables["grounds"], set(left))
        for room in left:
            cell = self.local.get(room) or cells.get(room)
            if cell:
                x, y = self.rects["centres"].get(room) or cell[:2]
                wide, deep = self.rects["sizes"].get(room, (1.0, 1.0))
                floor = cell[2] * LEVEL_HEIGHT + grounds.get(room, {}).get("f", 0.0)
                self.put(self.rects["realised"].get(room, ""), room, [x - wide / 2, y - deep / 2, wide, deep, floor, self.rects["scales"].get(room, 1.0)])

    def put(self, frame: str, room: str, row: list) -> None:
        self.frames.setdefault(frame, {})[room] = row
        self.frame_of[room] = frame

    def row(self, room: str) -> list:
        return self.frames[self.frame_of[room]][room]

    def around(self, room: str) -> dict[str, list]:
        return {other: row for other, row in self.frames[self.frame_of[room]].items() if other != room and not self.world.rooms.get(other, {}).get("deathtrap")}


def shared(one: list, other: list) -> float:
    wide, deep = (min(one[i] + one[i + 2], other[i] + other[i + 2]) - max(one[i], other[i]) for i in (0, 1))
    return max(0.0, wide) * max(0.0, deep) / (one[2] * one[3])


def clipped(face: list[list[float]], axis: int, bound: float, sign: float) -> list[list[float]]:
    out = []
    for a, b in zip(face, face[1:] + face[:1], strict=True):
        near, far = (sign * (bound - point[axis]) for point in (a, b))
        if near >= 0:
            out.append(a)
        if near * far < 0:
            out.append([a[i] + (b[i] - a[i]) * near / (near - far) for i in range(3)])
    return out


def reach_of(pieces: list[dict], own: list, other: list) -> tuple[float, float] | None:
    across = (other[0] + other[2] / 2 - own[0] - own[2] / 2) * CELL_UNITS
    down = (own[1] + own[3] / 2 - other[1] - other[3] / 2) * CELL_UNITS
    wide, deep = other[2] * CELL_UNITS / 2 - NEAR, other[3] * CELL_UNITS / 2 - NEAR
    tops = []
    for piece in pieces:
        if piece["part"] != "roof_plane":
            continue
        points = [[value + from_ for value, from_ in zip(point, piece["origin"], strict=True)] for point in piece["points"]]
        for face in piece["faces"]:
            held = [points[i] for i in face]
            for axis, bound, sign in ((0, across + wide, 1.0), (0, across - wide, -1.0), (2, down + deep, 1.0), (2, down - deep, -1.0)):
                held = clipped(held, axis, bound, sign) if held else held
            tops += [point[1] for point in held]
    return (min(tops), max(tops)) if tops else None


def over_member(drawn: Drawn, plan: dict, room: str, row: list) -> bool:
    return any(shared(drawn.row(member), row) > SHARE for member in plan.get("rooms", ()) if member != room and member in drawn.frame_of)


def census(drawn: Drawn, planned: bool = True) -> list[dict]:
    world, heights = drawn.world, lid_heights()
    plans, lifts = {}, {}
    for name in CROWNS if planned else CROWNS[:-1]:
        held = house_drawers.Baked.read(str(ROOT / "data" / "house_kit" / name))
        plans.update({**held["roofs"], **held["homes"]} if "roofs" in held else held["crowns"])
        if name == RAISED:
            lifts = dict.fromkeys(held["crowns"], LEVEL_HEIGHT)
    for room, design in drawn.plots.items():
        plans[room] = house_drawers.Baked.read(str(ROOT / plots.FOLDER / f"{design}.json"))
    out = []
    inside = {key: {**cluster, "capped": [cap or str(room) in drawn.homes for room, cap in zip(cluster["rooms"], cluster["capped"], strict=True)]} for key, cluster in world.clusters.items()}
    homes = {f"home {room}": {"rooms": [room], "capped": [False], "roof": roof} for room, roof in drawn.homes.items()}
    for key, cluster in (inside | homes).items():
        roof = cluster["roof"]
        if roof.get("smial") or (roof.get("house") or {}).get("model"):
            continue
        members = {str(room) for room in cluster["rooms"]}
        capped = {str(room): bool(cap) for room, cap in zip(cluster["rooms"], cluster["capped"], strict=True)}
        people = str(roof.get("culture_around", "")) or "none"
        low, high = heights["elven" if people in ELVEN else "other"]
        for room, covered in capped.items():
            own = drawn.row(room)
            for other, row in drawn.around(room).items():
                rise = row[4] - own[4]
                share = shared(own, row)
                plan = plans.get(room)
                if covered or rise <= heights["wall"][0] * own[5]:
                    continue
                if plan:
                    tall = plan.get("tall", 1.0)
                    seen = in_units_of({room: [*own[:4], 0, 0.0, tall], other: [*row[:4], 0, 0.0, 1.0]}, room)
                    found = reach_of(plan["placements"], seen[room], seen[other]) if other not in members and not over_member(drawn, plan, room, row) else None
                    low_high = [height * tall + lifts.get(room, 0.0) - rise for height in found] if found else [0.0, -1.0]
                    least = most = low_high[1] if low_high[0] < heights["wall"][0] else -1.0
                else:
                    least, most = (low * own[5] - rise, high * own[5] - rise) if share > SHARE else (-1.0, -1.0)
                if most > NEAR:
                    out.append({"house": str(key), "room": room, "people": people, "over": other, "place": drawn.frame_of[room] or "the land", "share": round(share, 2),
                                "drawn": "plan" if plan else "lid", "metres": [round(least, 2), round(most, 2)], "names": [world.words(room)[0], world.words(other)[0]]})
    return sorted(out, key=lambda row: (-row["metres"][1], int(row["room"]), int(row["over"])))


def main() -> None:
    parser = argparse.ArgumentParser(description="Every house whose roof stands higher than the floor of a room over or beside it, on the baked map (docs/current/house-parts.md)")
    parser.add_argument("--root", type=Path, default=ROOT, help="the checkout whose baked data is read")
    parser.add_argument("--lids", action="store_true", help="as if no elven roof were planned: the older lid everywhere")
    parser.add_argument("--json", action="store_true")
    args = parser.parse_args()
    rows = census(Drawn(args.root), not args.lids)
    if args.json:
        print(json.dumps(rows, indent=1))
        return
    for row in rows:
        least, most = row["metres"]
        span = f"{most:.2f}" if least == most else f"{least:.2f} to {most:.2f}"
        print(f"{row['room']} {row['names'][0]} ({row['people']}, {row['drawn']}, {row['place']}) in {row['over']} {row['names'][1]}: {span} m, {row['share']:.0%} of the house under it")
    print(f"{len({row['house'] for row in rows})} houses, {len(rows)} rooms over them")


if __name__ == "__main__":
    main()
