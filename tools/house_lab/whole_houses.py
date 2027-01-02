from __future__ import annotations

import argparse
import itertools
import json
import sys
from collections.abc import Sequence
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
if not __package__:
    sys.path.insert(0, str(ROOT))

from bake.edges import frames as edge_frames
from bake.edges.plots_beside import concealed
from bake.shared import game_file, outer_crowns
from bake.ways import way_records
from tools.house_drawers import dict_rows
from tools.house_lab import drawn_scale, laid_town, shared_place, smial_rooms, whole_plan, whole_record, whole_size
from tools.house_lab.whole_plan import Seen, Way

KIT = ROOT / "data" / "house_kit"
OUT = KIT / "whole_houses.json"
PLANS, OUTSIDES = KIT / "whole", KIT / "whole_outside"
SCHEMA, OUTSIDE_SCHEMA = "whole-houses-4", "whole-outside-2"
VIEWS = ROOT / "src" / "runtime" / "houses" / "shaders"
CLIMBS = ("up", "down")
STEPS = {"west": (-1, 0), "east": (1, 0), "north": (0, 1), "south": (0, -1)}


class NoHouse(ValueError):
    pass


def frame_of(frames: dict, room: str) -> str:
    held = [name for name, frame in frames.items() if room in frame["rooms"]]
    if len(held) != 1:
        raise NoHouse(f"{room} stands in no frame of its own: {held}")
    return held[0]


def way_of(face: dict, leaf: bool, size: Sequence[float]) -> Way:
    """A doorway in the metres of its room. The record tells its place in the room's own frame, which the game stretches over the cells of the room (`way_records.RoomFrame`), and `window` keeps the record as it is: the game knows the way by it."""
    window = face["window"]
    along = window["at"][0] * size[0] if face["dir"] in ("north", "south") else -window["at"][1] * size[1]
    return Way(face["dir"], along, window["width"], window["height"], (*window["at"], window["width"], window["height"]), leaf)


def ways_of(sides: list[dict], room: str, size: Sequence[float]) -> tuple[list[Way], list[Way]]:
    """The doorways of a room of `size` cells as first seen, and those a player finds later."""
    found: tuple[list[Way], list[Way]] = ([], [])
    for row in sides:
        faces = list(row["faces"].values())
        for face in faces:
            if face["room"] != room or not face.get("exit"):
                continue
            if face["dir"] in CLIMBS:
                raise NoHouse(f"{room} has a way {face['dir']}: a whole house has one floor and no stair")
            if not face.get("window"):
                raise NoHouse(f"{room}: the way {face['dir']} has no doorway in this world")
            if any(way.side == face["dir"] for way in (*found[0], *found[1])):
                raise NoHouse(f"{room}: two ways share the {face['dir']} wall; a wall has one doorway")
            found[concealed(faces)].append(way_of(face, row.get("leaf", {}).get("kind", "none") != "none", size))
    return found


def ends_held(room: str, plan: dict, ends: dict) -> None:
    west, east, north, south = plan["inside"]
    frame = way_records.RoomFrame((0.0, 0.0), plan["size"])
    for way, end in ends.items():
        for x0, y0, x1, y1 in filter(None, (way_records.piece_box(way, end, frame), way_records.hole_box(end, frame))):
            if x0 < -west or x1 > east or y0 < -south or y1 > north:
                raise NoHouse(f"{room}: the stair or climb {way} does not stand inside the walls of its house")


def views_held(room: str, plan: dict) -> None:
    for name in sorted({row["view"] for row in plan["miniature_ground"] if "view" in row}):
        if not (VIEWS / f"view_{name}.gdshader").is_file():
            raise NoHouse(f"{room} has a window on the view {name or 'without a name'}, which nobody drew")


def middle(rect: list) -> tuple[float, float]:
    return rect[0] + rect[2] / 2, rect[1] + rect[3] / 2


def touching(rooms: dict, room: str) -> tuple[str, ...]:
    wide, deep = rooms[room][2:4]
    x, y = middle(rooms[room])
    found = []
    for side, (dx, dy) in STEPS.items():
        for other, rect in rooms.items():
            if other not in whole_plan.forms() or other == room:
                continue
            at = middle(rect)
            if abs(at[0] - x - dx * (wide + rect[2]) / 2) < 0.01 and abs(at[1] - y - dy * (deep + rect[3]) / 2) < 0.01:
                found.append(side)
    return tuple(found)


def solids_of(size: tuple[float, float], ends: dict) -> tuple[whole_size.Block, ...]:
    """What the stairs and climbs of a room take of its floor."""
    frame = way_records.RoomFrame((0.0, 0.0), size)
    found = []
    for way, end in ends.items():
        boxes = [way_records.piece_box(way, end, frame), way_records.hole_box(end, frame) if way == "down" else None]
        if any(boxes):
            x0, y0, x1, y1 = (pick(box[at] for box in boxes if box) for at, pick in enumerate((min, min, max, max)))
            found.append(whole_size.Block((x0 + x1) / 2, -(y0 + y1) / 2, (x1 - x0) / 2, (y1 - y0) / 2, False, 0.0))
    return tuple(found)


def one_row(rooms: dict, members: list[str]) -> None:
    """The rooms of one house stand side by side from west to east, centred on one line: nothing else is drawn yet."""
    row = sorted(members, key=lambda room: rooms[room][0])
    for west, east in itertools.pairwise(row):
        (x, y), (wide, deep) = middle(rooms[west]), rooms[west][2:4]
        (other_x, other_y), (other_wide, other_deep) = middle(rooms[east]), rooms[east][2:4]
        if abs(y - other_y) > 0.01 or abs(deep - other_deep) > 0.01 or abs(other_x - x - (wide + other_wide) / 2) > 0.01:
            raise NoHouse(f"{west} and {east} do not stand in one west to east row, centred and touching: such a house is not drawn yet")


def room_rects(world: Path) -> dict:
    tables = game_file.read_file(str(world / "layout.var"))["tables"]
    field = dict_rows(tables["fields"], {"layout/rects"})["layout/rects"]
    key = str(next(iter(field.values()))["@"])
    return dict_rows(tables["objects"], {key})[key]


class Site:
    def __init__(self, frames: dict, sides: list[dict], ends: dict, records: dict, plots: Sequence[dict] = (), *, sizes: dict | None = None) -> None:
        self.sizes = sizes or {}
        self.frames, self.sides, self.ends, self.records = frames, sides, ends, records
        self.frame = {room: frame_of(frames, room) for room in whole_plan.forms()}
        try:
            self.shared = shared_place.buildings(whole_plan.shared(), whole_plan.forms(), frames, records, plots)
        except shared_place.NoRow as found:
            raise NoHouse(str(found)) from None
        for space in sorted(set(self.frame.values())):
            members = [room for room in self.frame if self.frame[room] == space and room not in self.shared]
            strangers = sorted(set(frames[space]["rooms"]) - set(members))
            if members and strangers:
                raise NoHouse(f"{space} also holds {', '.join(strangers)}: write a form for every room of a house, or for none, or a shared row for {', '.join(members)}")
            if len(members) > 1:
                one_row(frames[space]["rooms"], members)
        self.sized = {}
        for room, form in whole_plan.forms().items():
            self.said(room, form)
        for room, form in whole_plan.forms().items():
            whole_plan.FITTED.pop(form["key"], None)
            found = self.sized[room] = self.size_of(room, form)
            if found.body and "body" not in form:
                whole_plan.FITTED[form["key"]] = found.body._asdict()

    def said(self, room: str, form: dict) -> None:
        """Refuses a form before anything is built from it: its fields and values, its quotes, and windows on a wall already taken."""
        try:
            whole_record.checked(room, form, lambda other: self.records[other]["text"])
            whole_plan.asked_for(room, form, self.touch(room))
        except whole_plan.NoPlan as found:
            raise NoHouse(str(found)) from None

    def demands(self, room: str, form: dict) -> tuple:
        """What the size of a room is computed from: its ways, what stands in it, what the client adds, and its stairs."""
        shown, kept = self.ways(room)
        things = whole_size.things_of(self.records[room], form)
        return shown, kept, things, whole_size.furniture_of(self.records[room], form["kind"]["is"], things), solids_of(self.size(room), self.ends.get(room, {}))

    def size_of(self, room: str, form: dict) -> whole_size.Sized:
        shown, kept, things, _, solids = self.demands(room, form)
        try:
            return whole_size.sized(form, self.size(room), shown, kept, things, self.records[room], solids)
        except whole_plan.NoPlan as found:
            raise NoHouse(f"{room}: {found}") from None

    def rooms(self, room: str) -> dict:
        return self.frames[self.frame[room]]["rooms"]

    def touch(self, room: str) -> tuple[str, ...]:
        """The sides on which the walls of a room run to its line."""
        return self.shared[room].flush if room in self.shared else touching(self.rooms(room), room)

    def scale(self, room: str) -> float:
        return shared_place.scale_of(self.rooms(room)[room])

    def plot_size(self, room: str) -> tuple[float, float]:
        if room in self.sizes:
            width, depth = self.sizes[room]
            return edge_frames.laid(width), edge_frames.laid(depth)
        return tuple(self.rooms(room)[room][2:4])

    def size(self, room: str) -> tuple[float, float]:
        """The cells of a room in its own measure: one drawn smaller is planned as large as it is for the people in it."""
        scale = self.scale(room)
        return tuple(size if scale == 1.0 else round(size / scale, 4) for size in self.plot_size(room))

    def ways(self, room: str) -> tuple[list[Way], list[Way]]:
        return ways_of(self.sides, room, self.size(room))

    def inside(self, room: str) -> dict:
        shown, kept = self.ways(room)
        if not shown and not kept:
            raise NoHouse(f"{room} has no doorway")
        plan = whole_plan.inside(room, self.size(room), shown, kept, self.touch(room))
        if room in self.shared:
            try:
                shared_place.within_plot(self.shared[room], plan)
            except shared_place.NoRow as found:
                raise NoHouse(str(found)) from None
        views_held(room, plan)
        ends_held(room, plan, self.ends.get(room, {}))
        if self.scale(room) != 1.0 and room not in self.shared:
            raise NoHouse(f"{room} is drawn at {self.scale(room):g}: only a house in a shared place is drawn smaller yet")
        try:
            return drawn_scale.plan_at(plan, self.scale(room), self.plot_size(room))
        except drawn_scale.NoScale as found:
            raise NoHouse(f"{room}: {found}") from None

    def outside(self, space: str) -> dict:
        members = sorted((room for room in self.frame if self.frame[room] == space), key=lambda room: self.rooms(room)[room][0])
        home = outer_crowns.kit_plans(str(ROOT)).get(space) or {}
        if not isinstance(home.get("look"), dict) or not home.get("door_side"):
            raise NoHouse(f"{space}: no planned home stands outside")
        made = whole_plan.outside(home, [Seen(room, self.size(room)) for room in members], {room: [way.side for way in self.ways(room)[1]] for room in members})
        return {"schema": OUTSIDE_SCHEMA, "rooms": members, "key": made["key"], "old": made["old"], **{name: made[name] for name in ("placements", "shut") if name in made}}

    def same_ridge(self, room: str, space: str) -> None:
        shown, kept = self.ways(room)
        door = outer_crowns.kit_plans(str(ROOT))[space]["door_side"]
        inside, outside = (whole_plan.ridge_of(whole_plan.forms()[room], front) for front in ((shown or kept)[0].side, door))
        if inside != outside:
            raise NoHouse(f"{room} is not one house: its ridge runs along {inside} inside, {outside} on the land")

    def under(self, room: str) -> dict:
        held = self.frames[frame_of(self.frames, room)]["rooms"][room]
        shown, kept = ways_of(self.sides, room, held[2:4])
        if kept:
            raise NoHouse(f"{room} has a way this drawing does not know")
        ways, deep = {}, held[2:4]
        for way in shown:
            east, north, wide, tall = way.window
            ax, az = smial_rooms.ALONG[way.side]
            ways[way.side] = (east * deep[0] * ax - north * deep[1] * az, wide, tall, way.window)
        plan = smial_rooms.plan(room, ways)
        sky = "roofed" if smial_rooms.ROOMS[room].roofed else "underground"
        if held[8] != sky:
            raise NoHouse(f"{room} does not lie {'under a roof' if sky == 'roofed' else 'under the ground'}")
        views_held(room, plan)
        ends_held(room, plan, self.ends.get(room, {}))
        return plan

    def files(self) -> dict[Path, str]:
        forms = whole_plan.forms()
        plans = {room: self.inside(room) for room in forms}
        outsides = {space: self.outside(space) for space in sorted({space for room, space in self.frame.items() if room not in self.shared})}
        for space, drawn in outsides.items():
            for room in drawn["rooms"]:
                same_house(room, plans[room], drawn)
                self.same_ridge(room, space)
        rows = [{"rooms": [room], "key": form["key"], "frame": self.frame[room], "design": room} for room, form in forms.items()]
        names = {space: "-".join(drawn["rooms"]) for space, drawn in outsides.items()}
        under = {room: self.under(room) for room in smial_rooms.ROOMS}
        below = [{"rooms": [room], "key": smial_rooms.ROOMS[room].key, "frame": frame_of(self.frames, room), "design": room} for room in under]
        plans |= under
        made = {OUT: listed({"schema": SCHEMA, "houses": rows, "under": below, "outsides": names})}
        made |= {OUTSIDES / f"{names[space]}.json": compact(drawn) for space, drawn in outsides.items()}
        return made | {PLANS / f"{room}.json": compact(plan) for room, plan in plans.items()}


def looks_of(room: str, plan: dict, drawn: dict) -> tuple[whole_plan.Look, whole_plan.Look]:
    seen = [row for row in drawn["placements"] if row["key"].startswith(f"{room}/")]
    return whole_plan.look_of(plan["placements"] + plan["miniature_ground"], plan["old"]), whole_plan.look_of(seen, drawn["old"])


def same_house(room: str, plan: dict, drawn: dict) -> None:
    inside, outside = looks_of(room, plan, drawn)
    apart = [f"{name} {a} inside, {b} on the land" for name, a, b in zip(inside._fields, inside, outside, strict=True) if a != b]
    if apart:
        raise NoHouse(f"{room} is not one house: {'; '.join(apart)}")


def listed(doc: dict) -> str:
    return json.dumps(doc, indent=1, ensure_ascii=False) + "\n"


def compact(doc: dict) -> str:
    return json.dumps(doc, separators=(",", ":"), ensure_ascii=False) + "\n"


def stored() -> list[dict]:
    return json.loads(OUT.read_text(encoding="utf-8"))["houses"]


def plan_of(row: dict) -> dict:
    return json.loads((PLANS / f"{row['design']}.json").read_text(encoding="utf-8"))


def outsides() -> dict[str, dict]:
    named = json.loads(OUT.read_text(encoding="utf-8"))["outsides"]
    return {space: json.loads((OUTSIDES / f"{name}.json").read_text(encoding="utf-8")) for space, name in named.items()}


def from_bake() -> Site:
    edges = laid_town.baked("edges.json.gz")
    return Site(edges["frames"], list(way_records.read_sides(way_records.path_in(laid_town.WORLD)).values()), way_records.read(way_records.path_in(laid_town.WORLD))["ends"], laid_town.baked("rooms.json.gz")["rooms"], edges["plots"],
                sizes=room_rects(laid_town.WORLD)["sizes"])


def standing() -> list[Path]:
    return sorted([*PLANS.glob("*.json"), *OUTSIDES.glob("*.json")])


def stale(files: dict[Path, str]) -> list[str]:
    wrong = [path.name for path, text in files.items() if not path.exists() or path.read_text(encoding="utf-8") != text]
    return wrong + [path.name for path in standing() if path not in files]


def write(files: dict[Path, str]) -> list[str]:
    """Stores the houses and returns the names of what changed."""
    wrong = stale(files)
    for folder in (PLANS, OUTSIDES):
        folder.mkdir(exist_ok=True)
    for path in standing():
        if path not in files:
            path.unlink()
    for path, text in files.items():
        path.write_text(text, encoding="utf-8")
    return wrong


def main() -> None:
    ask = argparse.ArgumentParser(description="The houses of the land drawn from one plan inside and outside, each by the words of its rooms (data/house_kit/whole_forms.json)")
    ask.add_argument("--world", type=Path, default=laid_town.WORLD, help="the baked world whose rooms and doorways they are planned on")
    ask.add_argument("--check", action="store_true", help="exit 1 where the stored houses are not what this world and these words ask for")
    given = ask.parse_args()
    laid_town.WORLD = given.world
    site = from_bake()
    files = site.files()
    for room in whole_size.far(site.sized):
        print(f"far from its comparables: {room} is {site.sized[room].side} m inside")
    wrong = stale(files)
    if given.check:
        if wrong:
            sys.exit(f"not what this world and these words ask for: {', '.join(wrong)}: python3 -m tools.house_lab.whole_houses")
        return
    print("written:", ", ".join(write(files)) or "nothing new")


if __name__ == "__main__":
    main()
