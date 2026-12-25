# ticket: FIX.1619
"""The heights of every room after each stage of the height solve of step 5h (FIX.1619's census): the stages' functions are wrapped where the
solve calls them, in the forked window workers too, and the marks ride back in the window payload to the merge (harvest["stages"]), kept by the
window that owns the room. No window is read back from the store: each is solved. A stage a window never runs (no silent room, no area) has the mark of the stage before it."""
import functools

from bake.land import landform_field, room_heights, solve_regions, water_rules, window_pieces, window_solve
from bake.shared import solver

ORDER = ("first solve", "river", "hill faces", "clamps", "water", "areas", "silent", "canyons", "channel cut", "story", "final")
harvest = {"stages": {}}
_marks = {}


def mark(name, height):
    if name not in _marks:
        _marks[name] = {i: round(v, 2) for i, v in height.items()}


def around(owner, attr, before=None, after=None, at=lambda *a: a[0]):
    real = getattr(owner, attr)

    @functools.wraps(real)
    def wrapped(*args, **kwargs):
        if before:
            mark(before, at(*args))
        result = real(*args, **kwargs)
        if after:
            mark(after, at(*args))
        return result
    setattr(owner, attr, wrapped)


def filled(marks, ids):
    out, last = {}, None
    for name in ORDER:
        last = marks.get(name, last)
        if last is not None:
            out[name] = {i: last[i] for i in ids if i in last}
    return out


def solving(real):
    @functools.wraps(real)
    def solve(problem):
        _marks.clear()
        payload = real(problem)
        mark("final", payload["height"])
        payload["solve"]["stage_heights"] = filled(_marks, payload["height"])
        return payload
    return solve


def harvesting(real):
    @functools.wraps(real)
    def merged(rooms, results, story, land_hills):
        owner = solve_regions._owner(rooms, results)
        stages = {name: {} for name in ORDER}
        for block, payload in results.items():
            for name, heights in (payload["solve"].get("stage_heights") or {}).items():
                stages[name].update((i, v) for i, v in heights.items() if owner(i) == block)
        for payload in results.values():
            for name, heights in (payload["solve"].get("stage_heights") or {}).items():
                for i, v in heights.items():
                    stages[name].setdefault(i, v)
        harvest["stages"] = stages
        return real(rooms, results, story, land_hills)
    return merged


def install():
    around(solver, "on_grid", after="first solve")
    around(landform_field, "stand_faces", before="river", after="hill faces", at=lambda height, *a: height)
    around(water_rules, "let_down_water", before="clamps", after="water", at=lambda height, *a: height)
    around(room_heights, "listen", before="areas", after="silent", at=lambda silent, height, *a: height)
    around(landform_field, "room_canyons", before="silent", after="canyons", at=lambda height, *a: height)
    around(water_rules, "cut_channel", after="channel cut", at=lambda flows, height, *a: height)
    around(window_solve, "story_enforce", after="story", at=lambda story, rooms, height, *a: height)
    window_solve.solve = solving(window_solve.solve)
    solve_regions.merged = harvesting(solve_regions.merged)
    window_pieces.kept = lambda data, code_of: window_pieces.Kept("census", {}, None, None, None)
