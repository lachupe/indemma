"""A town's rooms and ways as the next bake lays them. The rooms' rectangles come from the layout solved now over the hand's rows
(data/overlays/layout_hand.json), and every way stands on the stretch its two rooms share by the edge step's own rule
(bake/edges/way_sides.py centre_windows()). A room's storey, sky and terrain (bake/edges/frames.py row_of()) and whether a face is walked,
secret or covered (bake/edges/step.py row_of()) are asked of the edge step again, over the rooms, readings and hand's rows as they are now.
A way without a row there is left out. The rest is read from the last bake: which rooms and ways can be there, a room's floor, a way's door
and its opening. A changed measured doorway piece gives today's opening where the former edge owned the cut; a standing model or later cut keeps its own. Where a house model is gone, today's doorway gives its opening. So the houses are planned, audited and tested before the bake that draws them."""
from __future__ import annotations

import copy
import functools
import gzip
import json
from dataclasses import replace
from pathlib import Path
from types import SimpleNamespace

from bake.edges import frames as edge_frames
from bake.edges import houses, plots, records, way_sides
from bake.edges import step as edge_step
from bake.inputs import open_air
from bake.layout_py import map_layout
from bake.layout_rooms import solve
from bake.room_rules.room_facts.layout import Layout
from bake.room_rules.side_records import kit_house
from bake.shared import paths
from bake.ways import way_records
from tools import street_fronts

WORLD = Path(__file__).resolve().parents[2] / "data" / "world"
READ_NOW = ("exit", "secret", "covered")
STOREY, SKY, TERRAIN = 4, 8, 9


def baked(name: str) -> dict:
    with gzip.open(WORLD / name, "rt", encoding="utf-8") as handle:
        return json.load(handle)


def view_of(layout, room: str) -> dict:
    return {"frame": map_layout.frame_of(layout, room), "cell": map_layout.cell_of(layout, room), "centre": map_layout.centre_of(layout, room),
            "size": map_layout.dims_of(layout, room), "scale": map_layout.scale_of(layout, room)}


@functools.lru_cache(maxsize=1)
def laid():
    people = json.loads((WORLD / "people.json").read_text(encoding="utf-8"))
    made = solve.seated(street_fronts.dry_layout(), paths.map_path(), people, {})
    world = made.stage_world()
    made.readers.attach(world)
    return made, world


def records_over(world) -> records.Records:
    step = edge_step.Step(world.catalogue, world.overlay, world.people, world.layout)
    step.prepare()
    return records.Records(step)


def row_again(rect: tuple, row: list, now: list) -> list:
    return [*map(float, rect), *(now[at] if at in (STOREY, SKY, TERRAIN) else row[at] for at in range(len(rect), len(row)))]


def rows_in(table: dict, frame_of, frames: tuple[str, ...]) -> dict[str, dict[str, list]]:
    held: dict[str, dict[str, list]] = {frame: {} for frame in frames}
    for town in table.values():
        for room, row in town["rooms"].items():
            if frame_of(room) in held:
                held[frame_of(room)][room] = row
    return held


def read_again(sides: dict, held: records.Records) -> dict:
    made = {row["key"]: row for row in held.paired() if row["key"] in sides}
    today = {key: edge_step.row_of(held, row) for key, row in made.items()}
    for key in [key for key in sides if not today.get(key)]:
        del sides[key]
    for key, row in sides.items():
        now = today[key]["faces"]
        for name, face in row["faces"].items():
            face.update({fact: now[name][fact] for fact in READ_NOW if name in now})
    return {key: held.emitted(made[key]) for key in sides}


def model_gone(step, face: dict, rooms: set[str]) -> bool:
    """Whether the last bake cut this face to a kit house that none of the way's `rooms` stands under now; a gate's or a portal's model is no house."""
    file = str((face.get("model") or {}).get("file", ""))
    return file.startswith(kit_house.FOLDER) and all(houses.record_of(step, room).get("model") != file for room in rooms)


def dimensions(opening: dict) -> tuple:
    return opening.get("width"), opening.get("height")


def own_doorways(step, edges: dict, sides: dict, previous: dict | None = None) -> None:
    for key, row in sides.items():
        opening = way_sides.opening_of(edges[key])
        if not opening:
            continue
        faces = row["faces"].values()
        rooms = {face["room"] for face in faces}
        models = [face for face in faces if (face.get("model") or {}).get("file")]
        drawer = str(row.get("drawer", ""))
        if any(not model_gone(step, face, rooms) for face in models):
            continue
        if not models and drawer.startswith("model:") and not drawer.startswith("model:kit:"):
            continue
        if (row.get("frame") or {}).get("kind") == "gate_towers" or (row.get("leaf") or {}).get("hung"):
            continue
        before = way_sides.opening_of(previous[key]) if previous is not None else opening
        carried = row.get("opening") or {}
        own_cut = not before or not carried or dimensions(carried) == dimensions(before)
        changed = dimensions(opening) != dimensions(before)
        if not models and not (changed and own_cut):
            continue
        row["opening"] = dict(opening)
        for face in faces:
            face["window"].update(width=opening["width"], height=opening["height"])


def frame_head(world, frame: str) -> dict:
    space = world.layout.space(frame)
    if not space:
        return {}
    front = space.get("front_way") or {}
    head = {"kind": str(space.get("display", "")) if space.get("has_display") else "portal"}
    if front.get("room"):
        head["front"] = {"room": str(front["room"]), "dir": str(front["dir"])}
    if bool(space.get("legend_house", False)) and str(space.get("front_to", "")):
        head["entrance"] = str(space.get("front_to", ""))
    return head


@functools.lru_cache(maxsize=1)
def laid_out(frames: tuple[str, ...]) -> tuple[dict, dict]:
    """({frame: {"rooms": {room: edge table row}, its kind, front and entrance}}, {way: side row}) of `frames`."""
    made, world = laid()
    layout, held = made.state.layout, records_over(world)
    table = baked("edges.json.gz")
    held_frames = table["frames"]
    towns = {frame: {**frame_head(world, frame), **{word: held_frames[frame][word] for word in ("rings",) if word in held_frames.get(frame, {})}, "rooms": {room: row_again(map_layout.rect_of(layout, room), row, edge_frames.row_of(held.step, room))
                                                            for room, row in rows.items()}}
             for frame, rows in rows_in(table["frames"], functools.partial(map_layout.frame_of, layout), frames).items()}
    rooms = {room for town in towns.values() for room in town["rooms"]}
    edges = {edge["key"]: edge for edge in table["edges"]}
    sides = {key: copy.deepcopy(row) for key, row in way_records.read_sides(way_records.path_in(WORLD)).items()
             if rooms & {face["room"] for face in row["faces"].values()}}
    ends = {face["room"] for row in sides.values() for face in row["faces"].values()}
    step = SimpleNamespace(layout=Layout({room: view_of(layout, room) for room in sorted(ends)}))
    for key, row in sides.items():
        placed = way_sides.hand_placed(edges[key], row["faces"], "closed" in row["states"])
        way_sides.centre_windows(step, edges[key], row["faces"], placed)
    current = read_again(sides, held)
    own_doorways(held.step, current, sides, edges)
    return towns, sides


def sight(frames: dict) -> plots.Sight:
    _made, world = laid()
    return sight_over(world, frames, baked("edges.json.gz"))


def sight_over(world, frames: dict, table: dict) -> plots.Sight:
    tops = {room: open_air.house_top(plots.Plot.read(plot["design"]).storeys) for plot in table["plots"] for room in plot["rooms"]}
    return replace(plots.sight_of(world.catalogue, world.overlay, frames, table["edges"]), tops=tops)
