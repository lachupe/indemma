from __future__ import annotations

import dataclasses

from bake.land import water_rules
from bake.land.held import Growing, Held
from bake.land.landform_field import Land
from bake.land.room_heights import room_heights
from bake.land.story import story_enforce
from bake.shared import solver

STORY_PER_ROOM = ("held_why", "solved", "cluster_of")


@dataclasses.dataclass(frozen=True)
class Problem:
    """All that solve() takes of a height window (bake/land/solve_prepare.py prepare()): values only, none of them changed by it.

    `rooms`: the rooms the window solves (`stood`: the map's `body` and the gems' beds), those their exits lead to, and those a touched area's
    climbs, drops and readings name, of each only solve_prepare.ROOM_FIELDS; `prior`: {place: the heightmap's height} of every place the solve asks for; `occupied`: the cells round its
    water rooms where a room of the map stands; `seen`: {room: {target: the bed that stands for it}}; `way_in`: {target: its space's front
    room}; `layer`: the touched areas whole, the others as a name (None: no knowledge layer asked); `story`: what story_enforce() reads of
    story_begin()'s; `shifts`: the earlier pass's floor shifts (None: none handed)."""
    rooms: Held
    stood: frozenset
    body: frozenset
    heights: dict
    prior: Held
    occupied: frozenset
    seen: dict
    way_in: Held
    layer: dict
    readings: dict | None
    land: Land
    faces_across: list
    story: dict | None
    spaces: dict
    shifts: dict | None
    sea_cliffs: frozenset
    sea_level: float


def initial(problem):
    problem = dataclasses.replace(problem, shifts=None)
    return room_heights(
        problem.rooms, problem.heights, lambda x, y: problem.prior[(x, y)], problem.stood, layer=problem.layer, readings=problem.readings,
        land=problem.land, seen=problem.seen, way_in=problem.way_in, statement_edges=problem.story["statement_edges"] if problem.story else (),
        occupied=problem.occupied, faces_across=problem.faces_across)


def solve(problem, first=None):
    story = None if problem.story is None else Growing(problem.story)
    height, neighbours, report, solved = initial(problem) if first is None else first
    rh_height = dict(height)
    hill_lifted = solved.pop("hill_lifted")
    banks, below, drop, before_water, channel = solved.pop("water_let_down")
    solved["sea_cliffs"] = (problem.sea_cliffs, problem.sea_level)
    story_solved = None
    if story is not None:
        story_solved = story_enforce(story, problem.rooms, height, neighbours, solved, problem.spaces, problem.body, frozenset(), problem.shifts)
    let_water_down_last(height, solved, story, banks, below, drop, before_water, channel)
    solver.on_grid(height)
    if solved.get("first") is not None:
        solver.on_grid(solved["first"])
    return dict(window_payload(height, rh_height, neighbours, report, solved, story, story_solved), hill_lifted=hill_lifted)


def let_water_down_last(height, solved, story, banks, below, drop, before_water, channel):
    holds = []
    for a, b, limit in solved.get("limits") or ():
        holds += [(a, b, -limit), (b, a, -limit)]
    for kind, upper, lower, need in (story.get("guarantees") if story is not None else None) or ():
        holds += [(upper, lower, -need), (lower, upper, -need)] if kind == "kept_step" else [(upper, lower, need)]
    stood = {i: height[i] for i in banks if i in height}
    water_rules.let_down_last(height, banks, below, drop, {i: max(0.0, before_water[i] - height[i]) for i in stood}, channel, holds)
    water_rules.cut_channel(solved.get("flows") or [], height, holds=holds)
    first = solved.get("first")
    for i, was in stood.items():
        if first is not None and i in first:
            first[i] += height[i] - was


def window_payload(height, rh_height, neighbours, report, solve, story, story_solved):
    """What a window's solve hands the merge: its state after the story's solve, before the gems' nodes are taken out, and `rh_height`,
    the heights room_heights() left (its report's table and steps are counted on them)."""
    return {"height": dict(height), "rh_height": dict(rh_height), "neighbours": {i: list(v) for i, v in neighbours.items()}, "report": report,
            "solve": {k: v for k, v in solve.items() if k not in ("house_rooms", "house_spaces", "sea_cliffs", "areas")},
            "story": {k: story[k] for k in STORY_PER_ROOM + ("guarantees",) if k in story} if story is not None else None,
            "story_solved": story_solved}
