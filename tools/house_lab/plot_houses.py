from __future__ import annotations

import argparse
import itertools
import json
import sys
from collections.abc import Callable
from dataclasses import replace
from pathlib import Path
from typing import NamedTuple

ROOT = Path(__file__).resolve().parents[2]
if not __package__:
    sys.path.insert(0, str(ROOT))

from bake.edges import plots
from bake.edges.plots_beside import WALL_FACE
from bake.room_rules.side_records import plot_house
from bake.room_rules.side_records.kit_house import HALF
from tools.house_lab import bree, bree_crowns, log_houses, plan, shut_door, trade_front
from tools.house_lab import parts as P
from tools.house_lab.past_walls import higher_beside

OUT = ROOT / plots.FOLDER


class WalkRoof(NamedTuple):
    form: str
    covering: str
    pitch: float
    ends: str


WALK_ROOFS = {plot_house.WALKED_HIP: WalkRoof("low", "slate", 15.0, "hip"), plot_house.WALKED_PLANKS: WalkRoof("flat", "slab", 0.0, "gable")}
LAST_WORD = "doorway sizes come from the last bake; the edge step names the final list"


STEP = {"north": (0, 1), "south": (0, -1), "east": (1, 0), "west": (-1, 0)}


def wall_sides(cells: list) -> list[tuple[int, str]]:
    return [(at, side) for at, (x, y) in enumerate(cells) for side, (dx, dy) in STEP.items() if (x + dx, y + dy) not in cells]


def panes(plot: plots.Plot, fixture: plan.Fixture, at: int, side: str, count: int, window_size: list[float] | None = None) -> list[plan.Opening]:
    if not plot.parted and side in plot.closed.get(list(plot.cells)[at], ()):
        return []
    found = []
    sized = P.Opening(*map(P.q, window_size)) if window_size else None
    for room in (room for room in fixture.rooms if room.key.endswith(f"-r{at}")):
        low = room.x0 if side in ("north", "south") else room.z0
        spots = (low + P.q("3.4"), low + P.q("8.0"), low + P.q("12.6")) if count == 3 else tuple(low + P.CELL * (2 * i + 1) / (2 * count) for i in range(count))
        for i, spot in enumerate(spots):
            op = bree._w(room.key, side, spot, source=f"win:{room.key}-{side}-{i}")
            found.append(replace(op, opening=sized) if sized else op)
    return found


def blind_stretches(plot: plots.Plot) -> tuple[tuple[str, float, float], ...]:
    return tuple((side, low, high) for side in plots.SIDES for cell, low, high in plot.stretches(side) if side in plot.closed.get(cell, ()))


def blind_sides(plot: plots.Plot) -> set[str]:
    if plot.parted:
        return {side for side in plots.SIDES if all(side in plot.closed.get(cell, ()) for cell, _low, _high in plot.stretches(side))}
    return set.intersection(*(set(sides) for sides in plot.closed.values())) if plot.closed else set()


def shut_walls(plot: plots.Plot, members: list[str]) -> Callable | None:
    """A closed side stays dark however the house is glazed, and a low one dark on the ground."""
    named = dict(zip(members, plot.cells, strict=True))
    closed = {} if plot.parted else plot.closed
    if not (plot.low or any(closed.values())):
        return None
    return lambda room, side, storey, _at: side in closed.get(named[room], ()) or (storey == 0 and side in plot.low.get(named[room], ()))


def body_of(plot: plots.Plot) -> bree_crowns.Body | None:
    if not plot.parted:
        return None
    wide, deep = map(P.q, plot.size)
    rooms = tuple(bree_crowns.Ground(P.CELL * wide * P.q(x), P.CELL * deep * P.q(y), wide * plot.span(cell)[0], deep * plot.span(cell)[1])
                  for cell, (x, y) in zip(plot.cells, plot.offsets, strict=True))
    return bree_crowns.Body(plot.outline, rooms, blind_stretches(plot))


def windowless(plot: plots.Plot) -> bool:
    return all(set(plots.SIDES) <= set(plot.closed.get(cell, ())) for cell in plot.cells)


def fixture_of(plot: plots.Plot) -> tuple[plan.Fixture, tuple[float, float]]:
    table = plot_house.table()
    dress, wall, kind = table["dresses"][plot.people], table["walls"][plot.wall], table["types"][plot.kind]
    roof, paint, accent, pattern, ridge = plot.look
    covering, pitch, ends = plots.roofs_of(plot.people, plot.kind, bool(plot.front))[roof]
    cells = [(0, 0)] if plot.parted else list(plot.cells)
    wide, deep = plot.outline if plot.parted else plot.tiles
    walk = WALK_ROOFS.get(plot.roof)
    burned_ruin = plot.state == "ramshackle" and plot.wall == "stone" and plot.kind == "smithy"
    broken = plot.roof
    if not broken and not walk and plot.state == "ramshackle":
        broken = f"half{plot.look[0] % 2}" if burned_ruin else f"holed{plot.look[0] % 4}"
    if plots.read_roof(broken)[0] == HALF:
        ends = P.ROOF_ENDS[0]
    if walk:
        covering, pitch, ends = walk.covering, walk.pitch, walk.ends
    axis = plots.RIDGES[ridge] if wide == deep else "x" if wide > deep else "z"
    if plot.gable_side:
        axis = "z" if plot.gable_side in ("north", "south") else "x"
    face = plan.Face(pattern="" if wall["infill"] in ("stone", "red_brick") else dress["patterns"][pattern], infill=wall["infill"], paint=wall["paints"][paint],
                     windows=kind["windows"] or "plain", accent=dress["accents"][accent])
    fixture, anchor = bree_crowns._multi_room_fixture(plot.name, cells, plot.storeys, axis, covering, pitch, face, ends, kind["chimney"] and not walk and not burned_ruin)
    pane_count = 0 if burned_ruin else (2 if plot.kind == "barracks" and plot.wall == "stone" else kind["panes"])
    fixture = replace(fixture, openings=tuple(o for side in wall_sides(cells) for o in panes(plot, fixture, *side, pane_count, kind.get("window_size"))))
    dormers = kind.get("dormers", 0) if ends == "gable" and not walk and not windowless(plot) and not broken else 0
    fixture = replace(fixture, roof_form=walk.form) if walk else replace(fixture, broken=broken)
    return replace(fixture, old=plot.state != "kept", dormers=dormers), anchor


def beside_as_built(plot: plots.Plot) -> dict[str, dict]:
    """The sides as the walls take them: masonry carries no jetty, and a side without windows is held from end to end."""
    blind = blind_sides(plot)
    whole = [(-1.0, float(P.CELL) * max(plot.outline if plot.parted else plot.size) + 1.0)]
    return {side: {**beside, **({"free": 0.0} if plot.wall in plot_house.table()["masonry"] else {}), **({"held": whole} if side in blind and not beside["held"] else {})}
            for side, beside in plot.around.items()}


def plot_bounds(fixture: plan.Fixture, around: dict) -> tuple[float, float, float, float]:
    ground = [room for room in fixture.rooms if room.storey == 0] or list(fixture.rooms)
    west, north = min(float(room.x0) for room in ground), min(float(room.z0) for room in ground)
    east, south = max(float(room.x1) for room in ground), max(float(room.z1) for room in ground)
    return (west + (WALL_FACE if around["west"]["out"] else 0.0), north + (WALL_FACE if around["north"]["out"] else 0.0),
            east - (WALL_FACE if around["east"]["out"] else 0.0), south - (WALL_FACE if around["south"]["out"] else 0.0))


def framed_crown(plot: plots.Plot) -> dict:
    fixture, anchor = fixture_of(plot)
    members, offsets = ["%d.%d" % cell for cell in plot.cells], plot.offsets
    rows = {member: [x * plot.size[0], y * plot.size[1], *plot.size] for member, (x, y) in zip(members, offsets, strict=True)}
    ways = {member: {side: {"source": f"{member}:{side}", "at": [way.at if side in ("north", "south") else 0.0, 0.0 if side in ("north", "south") else way.at],
                            "width": way.width, "height": way.height} for side, way in found.items()}
            for member, found in zip(members, plot.cells.values(), strict=True)}
    for found in ways.values():
        for side, window in found.items():
            window["at"][side in ("north", "south")] = 8.0 if side in ("north", "east") else -8.0
    around = beside_as_built(plot)
    crown = bree_crowns._extract_crown(fixture, anchor, members, offsets, ways, rows, around, body_of(plot),
                                       higher=lambda made: higher_beside(plot_bounds(made, around), plot.higher), shut=shut_walls(plot, members))
    crown["size"] = list(plot.size)
    if plot.roof in WALK_ROOFS:
        crown["walked"] = True
        crown["placements"] = [piece for piece in crown["placements"] if piece["part"] != "roof_parapet"]
    if plot.spans:
        crown["spans"] = [list(plot.span(cell)) for cell in plot.cells]
    bree_crowns.dressed(crown, offsets)
    crown["finish"]["lining"] = plot_house.table()["walls"][plot.wall]["lining"]
    return crown


def roof_over(plot: plots.Plot) -> log_houses.Roof:
    return log_houses.roof_of(framed_crown(plot), log_houses.house_of(plot))


def _char_ruin(crown: dict) -> None:
    char_parts = {"roof_plane", "thatch_eave", "thatch_ridge", "ridge", "ridge_spar", "bare_rafter", "bare_ridge", "batten"}
    for key in ("placements", "miniature_ground"):
        kept = []
        for piece in crown.get(key, []):
            if piece["part"] in ("blind_glass", "window_pane"):
                continue
            if piece["part"] in char_parts:
                piece["colour"] = "221d1a"
            elif piece.get("material") == "stone" or piece["part"] in ("wall", "gable", "plinth"):
                piece["colour"] = "3a3530"
            elif piece["part"] not in ("dark_board",):
                piece["colour"] = "2a2420"
            kept.append(piece)
        crown[key] = kept


def crown_of(plot: plots.Plot) -> dict:
    crown = framed_crown(plot)
    if plot.people == log_houses.table()["people"] and plot.wall == "plank":
        log_houses.dress(crown, plot)
    if plot.front:
        trade_front.dress(crown, "%d.%d" % plot.front[0], plot.front[1], plot_house.table()["types"][plot.kind], plot.front[2], accent_of(plot))
    if plot.state == "ramshackle" and plot.wall == "stone" and plot.kind == "smithy":
        _char_ruin(crown)
    return crown


FRAME_BARS = ("lintel", "jamb-left", "jamb-right")


def wall_bay(crown: dict, home: str) -> list[dict]:
    return [p for p in crown["miniature_ground"] if p["key"].rpartition("/")[0] == home]


def wall_rows(crown: dict, side: str) -> list[dict]:
    framed = {at for sides in crown.get("frames", {}).values() for at in sides.get(side, {}).get("rows", ())}
    return [p for at, p in enumerate(crown["miniature_ground"]) if at in framed or (p["part"] == "blind_glass" and round(p["yaw"]) % 360 == trade_front.YAW[side])]


def side_ground(crown: dict, side: str) -> list[dict]:
    rows = {p["key"] for p in wall_rows(crown, side)}
    return [p for p in crown["miniature_ground"] if p["key"].split("/")[0] == side or p["key"] in rows]


def opened_wall(plot: plots.Plot, side: str, ways: dict, whole_side: bool = False) -> tuple[dict, dict]:
    if plot.dressed_front == side:
        raise ValueError(f"{plot.name}: a hidden way beside the open front of its own wall moves the windows its counter hangs under")
    crown = crown_of(replace(plot.base, cells={cell: {**open_ways, **({side: ways[cell]} if cell in ways else {})} for cell, open_ways in plot.cells.items()}))
    ground, whole = side_ground(crown, side) if whole_side else wall_rows(crown, side), crown["miniature_ground"]
    at = {p["key"]: i for i, p in enumerate(ground)}
    frames = {room: {**sides[side], "rows": [at[whole[row]["key"]] for row in sides[side]["rows"]]} for room, sides in crown.get("frames", {}).items() if side in sides}
    return crown, {"side": side, "out": float(bree_crowns.WALL_FACE) if plot.around[side]["out"] else 0.0, "ground": ground, "frames": frames}


def door_part(plot: plots.Plot, side: str, known: tuple) -> dict:
    """One wall of the house as it stands once the hidden ways of the rooms `known` are found: its ground frame, its windows, and its trade's counter and sign."""
    crown, wall = opened_wall(plot, side, {cell: plot.hidden[cell][side] for cell in known}, whole_side=plot.wall in plot_house.table()["masonry"])
    named = {cell: "%d.%d" % cell for cell in plot.cells}
    front, hung = "", []
    if plot.hidden_front and plot.hidden_front[1] == side and plot.hidden_front[0] in known:
        front, before = named[plot.hidden_front[0]], len(crown["placements"])
        trade_front.dress(crown, front, side, plot_house.table()["types"][plot.kind], plot.hidden_front[2], accent_of(plot))
        hung = crown["placements"][before:]
    return {**wall, "ways": [named[cell] for cell in known], "front": front, "hung": hung}


def painted_part(plot: plots.Plot) -> dict:
    cell, side = plot.painted
    room = "%d.%d" % cell
    crown, wall = opened_wall(plot, side, {cell: plot.painted_door})
    ((home, lintel),) = trade_front.openings_of(crown, room, side, "door")
    frame = [] if room in wall["frames"] else [p for p in wall_bay(crown, home) if p["key"].rpartition("/")[2] in FRAME_BARS]
    return {**wall, "frames": {at: {**own, "way": []} for at, own in wall["frames"].items()}, "ways": [], "front": room, "hung": frame + shut_door.rows(lintel)}


def door_parts(plot: plots.Plot) -> list[dict]:
    found = []
    for side in plots.SIDES:
        cells = [cell for cell in plot.cells if side in plot.hidden.get(cell, {})]
        found += [door_part(plot, side, known) for count in range(1, len(cells) + 1) for known in itertools.combinations(cells, count)]
    return found


def built(name: str) -> dict:
    plot = plots.Plot.read(name)
    made = {"schema": "plot-house-1", **crown_of(plot.base)}
    return {**made, **({"doors": door_parts(plot)} if plot.hidden else {}), **({"painted": painted_part(plot)} if plot.painted else {})}


def accent_of(plot: plots.Plot) -> str:
    return P.PAINTS[plot_house.table()["dresses"][plot.people]["accents"][plot.look[2]]]


class Needed(NamedTuple):
    plots: set[str]
    fitted: set[str]


def planned() -> tuple[list[dict], dict, set[str]]:
    """The plot houses of the layout solved now over the hand's rows, the frames they stand in, and the files of its fitted houses."""
    from bake.edges import houses
    from bake.layout_py import map_buildings
    from bake.room_rules.side_records import door_models, kit_house
    from tools.house_lab import laid_town
    laid, world = laid_town.laid()
    parts, fitted = {}, set()
    for room in world.catalogue.rooms:
        house = laid.readers.plan_of(room)
        rooms = [str(member) for member in house.get("rooms", [])]
        if not rooms or rooms[0] != room:
            continue
        try:
            found = door_models.standing_for(world, rooms, map_buildings.house_front_of(house))["model"]
        except kit_house.NotBuilt as missing:
            found = kit_house.FOLDER + missing.design + ".json"
        if found.startswith(kit_house.FOLDER):
            fitted.add(found.removeprefix(kit_house.FOLDER).removesuffix(".json"))
        plot = {} if found else plot_house.part(world, rooms)
        if plot:
            parts[room] = {"plot": plot}
    legend_frames = set()
    for frame in world.layout.frames():
        record = plot_house.legend_record(world, frame)
        if not record:
            continue
        entrance, front = plot_house.record_front(record)
        if entrance not in world.catalogue.rooms:
            continue
        parent = world.layout.frame_of(front) if front else str(record.get("parent", ""))
        legend_frames.add(frame)
        if parent:
            legend_frames.add(parent)
        if entrance not in parts:
            plot = plot_house.part(world, [entrance])
            if plot:
                parts[entrance] = {"plot": plot}
    needed_frames = {world.layout.frame_of(room) for room in parts} | legend_frames
    frames, sides = laid_town.laid_out(tuple(sorted(needed_frames)))
    stood = houses.plots(parts)
    plots.every_look_worn(stood)
    return plots.table(stood, frames, list(sides.values()), laid_town.sight(frames)), frames, fitted


def needed() -> Needed:
    """The designs the next bake asks for: every house of the layout solved now over the hand's rows, plot houses by name and fitted houses by file."""
    from tools.house_lab import fornost_small

    rows, _, fitted = planned()
    icon = fornost_small.load(fornost_small.ICON_PLAN)
    return Needed({plot["design"] for plot in rows}.union(icon["designs"].values()), fitted)


def stored(folder: Path) -> set[str]:
    return {path.stem for path in folder.glob("*.json")}


def text_of(name: str) -> str:
    return json.dumps(built(name), separators=(",", ":")) + "\n"


def main() -> None:
    ask = argparse.ArgumentParser()
    ask.add_argument("names", nargs="*", help="designs to build; none: every design that stands in the folder")
    ask.add_argument("--check", action="store_true", help="exit 1 where a stored design is not what its name builds, or a house of today's layout has none")
    given = ask.parse_args()
    OUT.mkdir(parents=True, exist_ok=True)
    stale = []
    for name in given.names or sorted(p.stem for p in OUT.glob("*.json")):
        text, path = text_of(name), OUT / f"{name}.json"
        if given.check:
            stale += [name] if path.read_text(encoding="utf-8") != text else []
            continue
        path.write_text(text, encoding="utf-8")
        whole = plots.Plot.read(name).roof and '"bare_rafter"' not in text
        print(f"{name}: {len(text) // 1024} KB{', its roof stays whole: no layout of holes fits it' if whole else ''}")
    if given.check:
        today = needed()
        missing, unused = today.plots - stored(OUT), stored(OUT) - today.plots
        unfit = today.fitted - stored(OUT.parent / "plain")
        for told, names in (("not what its name builds", stale), ("missing", missing), ("no longer used", unused), ("missing fitted house", unfit),
                            ("fitted house no longer used", stored(OUT.parent / "plain") - today.fitted)):
            for name in sorted(names):
                print(f"{told}: {name}")
        if missing:
            print("python3 -m tools.house_lab.plot_houses " + " ".join(sorted(missing)))
        print(LAST_WORD)
        if stale or missing or unused or unfit:
            sys.exit(1)


if __name__ == "__main__":
    main()
