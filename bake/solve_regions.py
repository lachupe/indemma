"""The room heights solved by fixed regions (R2-C; the user: "All 3 steps should be fully reproducible, at least with the height effect.
Unless you touch a warp point or move a river or something - all 3 should produce the same result every time").

The map's cells are cut into fixed blocks of REGION_CELLS (aligned at cell 0, by where a room is drawn: rect_points.drawn_cell()). Each
block's rooms take their heights from one solve of the whole solve stage (the first solve, the readings, the rivers, the clamps, the areas,
the story's solve) over the rooms of its window only: the block grown by HALO_CELLS on every side. A room outside the window is in none
of the window's equations: the window's seam stands on its own rooms' clean inputs (the heightmap's prior, the readings, the exits), never
on another window's result nor on an earlier bake. So a block's heights are a function of its window's inputs alone: an edit changes at
most the blocks whose windows hold the edited room (its own and the neighbours within HALO_CELLS), every other room keeps its bytes.

Measured on the kept release snapshot (storage bake-model/R2-C.md): blocks of 128 cells with windows 64 cells wider come out as the
whole-map solve gives them to within one grid step (1/1024; 182 rooms one step off); a halo of 32 or 48 cells cut rivers and long
walks at the seam (rooms up to 0.52 off).
"""
from __future__ import annotations

import collections
import contextlib
import copy
import hashlib
import json
import math
import os
import pickle
import sys

from bake.rect_points import drawn_cell

REGION_CELLS = 128
HALO_CELLS = 64


def block_of(room):
    """The block (bx, by) a room belongs to: where it is drawn, in blocks of REGION_CELLS."""
    x, y = drawn_cell(room)
    return (math.floor(x / REGION_CELLS), math.floor(y / REGION_CELLS))


def in_window(room, block):
    """Whether a room is drawn inside the window of `block` (the block grown by HALO_CELLS)."""
    x, y = drawn_cell(room)
    bx, by = block
    return (bx * REGION_CELLS - HALO_CELLS <= x < (bx + 1) * REGION_CELLS + HALO_CELLS
            and by * REGION_CELLS - HALO_CELLS <= y < (by + 1) * REGION_CELLS + HALO_CELLS)


def blocks(rooms, body):
    """The blocks holding a room of `body`, sorted."""
    return sorted({block_of(rooms[i]) for i in body if i in rooms})


def window_body(rooms, body, block):
    """The rooms of `body` the window of `block` solves."""
    return {i for i in body if i in rooms and in_window(rooms[i], block)}


_TASK = {}

KIND = "solve_regions.window"
STEP = "solve_regions"


def _plain(o):
    if isinstance(o, (set, frozenset)):
        return sorted(o, key=repr)
    return repr(o)


def _sha(value):
    return hashlib.sha256(json.dumps(value, sort_keys=True, separators=(",", ":"), default=_plain).encode()).hexdigest()


def _ids_of(item):
    """The room ids a landform object names (members, summits, ridge, floors, line, its rooms, a saddle's top and crossing)."""
    out = set()
    for name in ("members", "summits", "ridge", "floors", "line", "rooms", "top", "crossing"):
        value = item.get(name)
        if isinstance(value, dict):
            out.update(str(v) for v in value)
        elif isinstance(value, (list, tuple, set)):
            out.update(str(v) for v in value if isinstance(v, (str, int)))
        elif isinstance(value, str):
            out.add(value)
    return out


def window_keys(blocks_, rooms, body, land, shared):
    """{block: the sha256 of what its window's solve reads}: `shared` (what every window reads whole: the code key, the recipe, the
    hand's and the layer's files, the spaces, Arda's key), and per room drawn in the window one sha of its record, whether the main body
    holds it, its landform row and the earlier pass's floor shift (`shared["story_shifts"]`, {room: shift}), plus the landform objects
    naming one of those rooms. Each room's and object's sha is made once, not once a window."""
    shifts = shared.get("story_shifts") or {}
    common = _sha({k: v for k, v in shared.items() if k != "story_shifts"})
    body = set(body)
    room_sha = {i: _sha([r, i in body, land.rows.get(i), shifts.get(i)]) for i, r in rooms.items()}
    objects = [(_ids_of(item), _sha(item)) for name in ("hills", "canyons", "crests", "saddles") for item in (getattr(land, name, None) or [])]
    keys, cells = {}, {i: drawn_cell(r) for i, r in rooms.items()}
    for block in blocks_:
        (bx, by), lo, hi = block, -HALO_CELLS, REGION_CELLS + HALO_CELLS
        inside = {i for i, (x, y) in cells.items() if lo <= x - bx * REGION_CELLS < hi and lo <= y - by * REGION_CELLS < hi}
        keys[block] = _sha({"shared": common, "block": list(block), "rooms": [[i, room_sha[i]] for i in sorted(inside)],
                            "land_objects": [sha for ids, sha in objects if ids & inside]})
    return keys


def _solve_block(block):
    """In a forked worker: the window's solve on a copy of what the stage reads and changes, its own output silenced."""
    solve_one, ctx = _TASK["solve_one"], _TASK["ctx"]
    with open(os.devnull, "w") as quiet, contextlib.redirect_stdout(quiet):
        mine = copy.copy(ctx)
        for name in ("rooms", "spaces", "spaces_source", "recipe"):
            setattr(mine, name, copy.deepcopy(getattr(ctx, name)))
        return block, solve_one(mine, block)


class Regions:
    """The windows' solves, started in forked workers before the stage changes anything (start()), collected with take(). With `keys`
    ({block: inputs sha}) and `store` (bake/store.py Store), a window whose stored piece was made from the same inputs is read back and
    not solved (the same bytes: its solve is a function of those inputs alone); the others are solved and put."""

    def __init__(self, solve_one, ctx, rooms, body, workers, keys=None, store=None):
        self.blocks = blocks(rooms, body)
        self.keys, self.store, self.reused = keys, store, {}
        if keys is not None and store is not None:
            with store.tx() as tx:
                for block in self.blocks:
                    data = tx.get_bytes(KIND, _name(block))
                    piece = pickle.loads(data) if data is not None else None
                    if piece is not None and piece.get("inputs") == keys[block]:
                        self.reused[block] = piece["result"]
        self.solving = [b for b in self.blocks if b not in self.reused]
        _TASK.update(solve_one=solve_one, ctx=ctx)
        self.pool, self.pending = None, None
        if self.solving:
            import multiprocessing as mp
            self.pool = mp.get_context("fork").Pool(max(1, min(workers, len(self.solving))))
            self.pending = self.pool.map_async(_solve_block, self.solving, chunksize=1)

    def take(self):
        """{block: the window's result}, in block order; the solved ones put in the store."""
        results = dict(self.reused)
        try:
            if self.pending is not None:
                results.update(dict(self.pending.get()))
        finally:
            if self.pool is not None:
                self.pool.close()
                self.pool.join()
            _TASK.clear()
        if self.keys is not None and self.store is not None and self.solving:
            with self.store.tx() as tx:
                for block in self.solving:
                    tx.put_bytes(KIND, _name(block), pickle.dumps({"inputs": self.keys[block], "result": results[block]}, protocol=5), STEP)
        return {block: results[block] for block in self.blocks}


def _name(block):
    return "%d,%d" % block


PER_ROOM = ("first", "first_solve", "landform", "owner", "silent")
ROWS = ("limits", "faces", "canyon_faces", "drops_across", "faces_across", "sea_cliff_rows")
SORTED_ROWS = ("flows", "flagged")
STORY_PER_ROOM = ("held_why", "solved", "cluster_of")


def _owner(rooms, results):
    blocks_ = set(results)
    def owner(i):
        room = rooms.get(i)
        if room is None:
            return None
        block = block_of(room)
        return block if block in blocks_ else None
    return owner


def _per_room(results, name, owner, pick=lambda payload, name: payload.get(name)):
    merged = {}
    for block, payload in results.items():
        for i, v in (pick(payload, name) or {}).items():
            o = owner(i)
            if o == block or (o is None and i not in merged):
                merged[i] = v
    return merged


def _rows(results, name, owner, pick, at=0):
    merged, seen = [], set()
    for block, payload in results.items():
        for row in pick(payload, name) or ():
            o = owner(row[at])
            if (o == block or o is None) and repr(row) not in seen:
                seen.add(repr(row))
                merged.append(row)
    return merged


def window_payload(height, rh_height, neighbours, report, solve, story, story_solved):
    """What a window's solve hands the merge: its state after the story's solve, before the gems' nodes are taken out, and `rh_height`,
    the heights room_heights() left (its report's table and steps are counted on them)."""
    return {"height": dict(height), "rh_height": dict(rh_height), "neighbours": {i: list(v) for i, v in neighbours.items()}, "report": report,
            "solve": {k: v for k, v in solve.items() if k not in ("house_rooms", "house_spaces", "sea_cliffs")},
            "story": {k: story[k] for k in STORY_PER_ROOM + ("guarantees",) if k in story} if story is not None else None,
            "story_solved": story_solved}


def merged(rooms, results, story, land_hills):
    """The stage's (height, neighbours, report, solve, story report) from the windows' payloads (window_payload()), `story` (the stage's
    own story_begin(), its solve's keys put in place). Reports the windows cannot add up (the rivers', the readings', the story's
    numbers, an area's) are kept per window under "by_window"; the counts that can be recounted are."""
    owner = _owner(rooms, results)
    height = _per_room(results, "height", owner)
    rh_height = _per_room(results, "rh_height", owner)
    neighbours = collections.defaultdict(list)
    neighbours.update(_per_room(results, "neighbours", owner))
    solve = {name: _per_room(results, name, owner, lambda p, n: p["solve"].get(n)) for name in PER_ROOM}
    for name in ROWS:
        solve[name] = _rows(results, name, owner, lambda p, n: p["solve"].get(n))
    for name in SORTED_ROWS:
        solve[name] = sorted(_rows(results, name, owner, lambda p, n: p["solve"].get(n)), key=lambda f: (int(f[0]), int(f[1])))
    solve["first_solve_local"] = None
    first_window = next(iter(results.values()))["solve"]
    solve["areas"] = {}
    for payload in results.values():
        for name, row in (payload["solve"].get("areas") or {}).items():
            solve["areas"].setdefault(name, row)
    short = _rows(results, "short", owner, lambda p, n: (p["solve"].get("hills") or {}).get(n))
    beyond = _rows(results, "beyond", owner, lambda p, n: (p["solve"].get("hills") or {}).get(n))
    solve["hills"] = {"bodies": land_hills, "rooms": len(solve["landform"]),
                      "lifted": len(_rows(results, "hill_lifted", owner, lambda p, n: [[i] for i in p.get(n) or ()])),
                      "faces_short": len(short), "short": short, "faces_beyond": len(beyond), "beyond": beyond}
    solve["canyons"] = {"by_window": {_name(b): p["solve"].get("canyons") for b, p in results.items()}}
    del first_window
    if story is not None:
        for name in STORY_PER_ROOM:
            story[name] = _per_room(results, name, owner, lambda p, n: (p["story"] or {}).get(n))
        story["guarantees"] = _rows(results, "guarantees", owner, lambda p, n: (p["story"] or {}).get(n), at=1)
    report = {"by_window": {_name(b): p["report"] for b, p in results.items()}}
    for name in ("rivers", "readings"):
        report[name] = {"by_window": {_name(b): p["report"].get(name) for b, p in results.items() if name in p["report"]}}
    story_solved = None
    if story is not None:
        rows = {_name(b): p["story_solved"] for b, p in results.items() if p["story_solved"] is not None}
        capped = [c for b, p in results.items() for c in (p["story_solved"] or {}).get("capped") or () if owner(c["room"]) == b]
        story_solved = {"by_window": rows, "capped": capped}
    return height, rh_height, neighbours, report, solve, story_solved


def recount(report, height, limits, ids, moved=frozenset()):
    """The report's counts the merged heights give again, as room_heights() counts them: rooms, exits, steps, the table's md5."""
    steps = sorted(abs(height[b] - height[a]) for a, b, _ in limits if a in height and b in height)
    report.update(rooms=len(ids), exits=len(limits),
                  steps={"median": round(steps[len(steps) // 2], 2) if steps else 0, "p90": round(steps[9 * len(steps) // 10], 2) if steps else 0,
                         "p99": round(steps[99 * len(steps) // 100], 2) if steps else 0,
                         "over_limit": sum(1 for a, b, limit in limits if a in height and b in height and abs(height[b] - height[a]) > limit + 0.01)})
    table, outside, count = hashlib.md5(), hashlib.md5(), 0
    for i in sorted(ids, key=int):
        line = ("%s %r\n" % (i, height[i])).encode()
        table.update(line)
        if i not in moved:
            outside.update(line)
            count += 1
    report["table"] = {"what": "md5 of the lines '<room id> <height>' of every room the solve stood on the land, by id; "
                               "outside: the same without the rooms of the surface areas solved from the knowledge layer",
                       "rooms": len(ids), "md5": table.hexdigest(), "outside": {"rooms": count, "md5": outside.hexdigest()}}


def in_order(rows, index, at=(0, 1)):
    """`rows` in the order of `index` ({(a, b): position}, the whole map's order of their pairs); a row it does not name last, by repr."""
    far = len(index)
    return sorted(rows, key=lambda r: (index.get(tuple(r[k] for k in at), far), repr(r)))


def order_guarantees(rows, limits_index, falls_index, cliffs_index):
    """story_enforce()'s guarantees in its own order: the kinds sorted, each kind's rows as its source lists them (the kept steps as the
    limits, the falls as the story's water-fall edges, the sea cliffs as their rows; the rest come sorted)."""
    sources = {"kept_step": limits_index, "fall": falls_index, "sea_cliff": cliffs_index}
    out = []
    for kind in sorted({r[0] for r in rows} - {"kept_step"}) + ["kept_step"]:
        mine = [r for r in rows if r[0] == kind]
        out += in_order(mine, sources[kind], at=(1, 2)) if kind in sources else sorted(mine)
    return out


def in_key_order(values, order):
    """`values` (a dict) with its keys in `order` first, the rest as they come: the whole map's dict order, which later loops follow."""
    out = {k: values[k] for k in order if k in values}
    out.update((k, v) for k, v in values.items() if k not in out)
    return out
