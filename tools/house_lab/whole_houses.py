from __future__ import annotations

import argparse
import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
if not __package__:
    sys.path.insert(0, str(ROOT))

from bake.edges.plots_beside import concealed
from bake.shared import outer_crowns
from bake.ways import way_records
from tools.house_lab import laid_town, whole_plan
from tools.house_lab.whole_plan import Seen, Way

KIT = ROOT / "data" / "house_kit"
OUT = KIT / "whole_houses.json"
OUTSIDES = KIT / "whole_outsides.json"
PLANS = KIT / "whole"
SCHEMA, OUTSIDE_SCHEMA = "whole-houses-2", "whole-outsides-1"
STEPS = {"west": (-1, 0), "east": (1, 0), "north": (0, 1), "south": (0, -1)}


class NoHouse(ValueError):
    pass


def frame_of(frames: dict, room: str) -> str:
    held = [name for name, frame in frames.items() if room in frame["rooms"]]
    if len(held) != 1:
        raise NoHouse(f"{room} stands in no frame of its own: {held}")
    return held[0]


def way_of(face: dict) -> Way:
    window = face["window"]
    along = window["at"][0] if face["dir"] in ("north", "south") else -window["at"][1]
    return Way(face["dir"], along, window["width"], window["height"], (*window["at"], window["width"], window["height"]))


def ways_of(sides: list[dict], room: str) -> tuple[list[Way], list[Way]]:
    """The doorways of the room as first seen, and those a player finds later."""
    found: tuple[list[Way], list[Way]] = ([], [])
    for row in sides:
        faces = list(row["faces"].values())
        for face in faces:
            if face["room"] == room and face["dir"] in whole_plan.SIDES and face.get("window"):
                found[concealed(faces)].append(way_of(face))
    return found


def touching(rooms: dict, room: str) -> tuple[str, ...]:
    x, y, wide, deep = rooms[room][:4]
    found = []
    for side, (dx, dy) in STEPS.items():
        for other, rect in rooms.items():
            if other in whole_plan.forms() and other != room and abs(rect[0] - x - dx * (wide + rect[2]) / 2) < 0.01 and abs(rect[1] - y - dy * (deep + rect[3]) / 2) < 0.01:
                found.append(side)
    return tuple(found)


class Site:
    def __init__(self, frames: dict, sides: list[dict]) -> None:
        self.frames, self.sides = frames, sides
        self.frame = {room: frame_of(frames, room) for room in whole_plan.forms()}

    def rooms(self, room: str) -> dict:
        return self.frames[self.frame[room]]["rooms"]

    def size(self, room: str) -> tuple[float, float]:
        return tuple(self.rooms(room)[room][2:4])

    def inside(self, room: str) -> dict:
        shown, kept = ways_of(self.sides, room)
        if not shown and not kept:
            raise NoHouse(f"{room} has no doorway")
        return whole_plan.inside(room, self.size(room), shown, kept, touching(self.rooms(room), room))

    def outside(self, space: str) -> dict:
        members = sorted((room for room in self.frame if self.frame[room] == space), key=lambda room: self.rooms(room)[room][0])
        home = outer_crowns.kit_plans(str(ROOT)).get(space) or {}
        if not isinstance(home.get("look"), dict) or not home.get("door_side"):
            raise NoHouse(f"{space}: no planned home stands outside")
        made = whole_plan.outside(home, [Seen(room, self.size(room)) for room in members])
        return {"rooms": members, "key": made["key"], "placements": made["placements"]}

    def files(self) -> dict[Path, str]:
        forms = whole_plan.forms()
        rows = [{"rooms": [room], "key": form["key"], "frame": self.frame[room], "design": room} for room, form in forms.items()]
        made = {OUT: listed({"schema": SCHEMA, "houses": rows}), OUTSIDES: compact({"schema": OUTSIDE_SCHEMA, "spaces": {space: self.outside(space) for space in sorted(set(self.frame.values()))}})}
        return made | {PLANS / f"{room}.json": compact(self.inside(room)) for room in forms}


def listed(doc: dict) -> str:
    return json.dumps(doc, indent=1, ensure_ascii=False) + "\n"


def compact(doc: dict) -> str:
    return json.dumps(doc, separators=(",", ":"), ensure_ascii=False) + "\n"


def stored() -> list[dict]:
    return json.loads(OUT.read_text(encoding="utf-8"))["houses"]


def plan_of(row: dict) -> dict:
    return json.loads((PLANS / f"{row['design']}.json").read_text(encoding="utf-8"))


def outsides() -> dict[str, dict]:
    return json.loads(OUTSIDES.read_text(encoding="utf-8"))["spaces"]


def from_bake() -> Site:
    return Site(laid_town.baked("edges.json.gz")["frames"], list(way_records.read_sides(way_records.path_in(laid_town.WORLD)).values()))


def stale(files: dict[Path, str]) -> list[str]:
    wrong = [path.name for path, text in files.items() if not path.exists() or path.read_text(encoding="utf-8") != text]
    return wrong + [path.name for path in sorted(PLANS.glob("*.json")) if path not in files]


def main() -> None:
    ask = argparse.ArgumentParser(description="The houses of the land drawn from one plan inside and outside, each by the words of its rooms (data/house_kit/whole_forms.json)")
    ask.add_argument("--world", type=Path, default=laid_town.WORLD, help="the baked world whose rooms and doorways they are planned on")
    ask.add_argument("--check", action="store_true", help="exit 1 where the stored houses are not what this world and these words ask for")
    given = ask.parse_args()
    laid_town.WORLD = given.world
    files = from_bake().files()
    wrong = stale(files)
    if given.check:
        if wrong:
            sys.exit(f"not what this world and these words ask for: {', '.join(wrong)}: python3 -m tools.house_lab.whole_houses")
        return
    PLANS.mkdir(exist_ok=True)
    for path in PLANS.glob("*.json"):
        if path not in files:
            path.unlink()
    for path, text in files.items():
        path.write_text(text, encoding="utf-8")
    print("written:", ", ".join(wrong) or "nothing new")


if __name__ == "__main__":
    main()
