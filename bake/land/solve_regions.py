"""The room heights solved by fixed regions: each block of REGION_CELLS cells takes its rooms' heights from one solve over the rooms of its
window (the block grown by HALO_CELLS), so an edit moves only the blocks whose windows hold the edited room.

A bake solves the windows once a pass (the story's trial passes, then the real one), each pass on other values, so each pass keeps its
windows as pieces of its own step (step_of(): `solve_regions.heights.<pass>`, the pass named by heights_pieces.PASSES, kind
`<step>.window`, key the block): a pass reads back what the same pass of the bake before left, never another pass's piece. What a kept window
hangs on, and what is read back, is bake/land/window_pieces.py's. Each window names the code set of its own solve (kind `<step>.code`,
bake/shared/code_ran.py keep()); one read back hands that code and its files to the records running.
"""
from __future__ import annotations

import collections
import contextlib
import copy
import hashlib
import math
import os
import sys
import weakref

from bake.inputs.rect_points import drawn_cell
from bake.land import heights_pieces, window_pieces
from bake.land.window_solve import STORY_PER_ROOM
from bake.shared import code_ran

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


RUNNER = "solve_regions"


def step_of(pass_name):
    """The store step of the windows of the pass `pass_name` of step 5h, or None for a pass that keeps no pieces (every window solved)."""
    return heights_pieces.WINDOWS_STEP % pass_name if pass_name else None


def kind_of(step):
    """The piece kind of a step's windows."""
    return step + ".window"


class Regions:
    """The windows' solves of one pass, started in forked workers before the stage changes anything, collected with take(). Every window prepares its
    problem; one whose piece of `step` in `store` still counts (bake/land/window_pieces.py) is read back, any other solved. Without a step every
    window is solved and none kept. `prepare(ctx, block)` gives (the window's problem, what lies beside it), `completed(solved, beside)` its
    payload. After take(): `solving` and `reused`, the blocks solved and read back, and `why` {block: what moved} of the solved."""

    def __init__(self, prepare, completed, ctx, rooms, body, step=None, store=None):
        from bake.shared import piece_runner
        self.blocks = blocks(rooms, body)
        self.step, self.store = step, store
        self.solving, self.reused, self.why = [], [], {}
        self.kept = self._kept()
        self.run = code_ran.step(RUNNER)
        self.run.__enter__()
        self.ended = weakref.finalize(self, self.run.__exit__, None, None, None)
        kept = self.kept
        self.initials = initials = ctx.initials
        self.capture = capture = initials is not None and ctx.pass_name in heights_pieces.TRIALS

        def work(block):
            with open(os.devnull, "w") as quiet, contextlib.redirect_stdout(quiet):
                mine = copy.copy(ctx)
                mine.rooms = {i: dict(room) for i, room in ctx.rooms.items()}
                initial = initials.get(block) if initials else None
                return window_pieces.window(prepare, completed, mine, block, kept[block], initial, capture)
        self.pending = piece_runner.start(RUNNER, self.blocks, work, isolate=True)

    def _kept(self):
        if self.step is None:
            return dict.fromkeys(self.blocks, window_pieces.kept(None, None))
        tx, sets = self.store.reader(), {}

        def code_of(name):
            if name not in sets:
                sets[name] = code_ran.load(tx, self.step, name)
            return sets[name]
        return {block: window_pieces.kept(tx.get_bytes(kind_of(self.step), _name(block)), code_of) for block in self.blocks}

    def take(self):
        """{block: the window's payload}, in block order; the solved windows put in the store, the files and the code of those read back handed on."""
        try:
            made = self.pending.take()
        finally:
            self.ended()
            if self.initials is not None and not self.capture:
                self.initials.clear()
        self.solving = [block for block in self.blocks if made[block].piece is not None]
        self.reused = [block for block in self.blocks if made[block].piece is None]
        self.initial_reused = [block for block in self.solving if made[block].initial_reused]
        if self.capture:
            self.initials.update((block, made[block].initial) for block in self.solving if made[block].initial is not None)
        self.why = {block: made[block].why for block in self.solving}
        for block in self.reused:
            self.kept[block].hand_on()
        if self.step is not None:
            self._put(made)
        self._say(made)
        return {block: made[block].payload for block in self.blocks}

    def _put(self, made):
        kind, used = kind_of(self.step), {self.kept[block].code_set for block in self.reused}
        with self.store.tx() as tx:
            for block in self.solving:
                name = code_ran.keep(tx, self.step, made[block].code)
                used.add(name)
                tx.put_bytes(kind, _name(block), window_pieces.piece_bytes(made[block].piece, name), self.step)
            for gone in set(tx.keys(kind)) - {_name(b) for b in self.blocks}:
                tx.remove(kind, gone, self.step)
            for held in set(tx.keys(code_ran.kind_of(self.step))) - used:
                code_ran.drop(tx, self.step, held)

    def _say(self, made):
        from bake.shared.common import log
        spent = {name: sum(window.seconds[name] for window in made.values()) for name in ("prepared", "compared", "solved")}
        log("  height windows (blocks of %d cells, %d cells wider each side): %d prepared, %d solved, %d read back; seconds in the workers: "
            "prepared %.1f, compared %.1f, solved %.1f" % (REGION_CELLS, HALO_CELLS, len(made), len(self.solving), len(self.reused),
                                                         spent["prepared"], spent["compared"], spent["solved"]))
        if self.solving:
            log("    initial heights: %d computed, %d reused" % (len(self.solving) - len(self.initial_reused), len(self.initial_reused)))
        for block, why in self.why.items():
            log("    window %s solved: %s" % (_name(block), why))


def begun(ctx, rooms, body, prepare, completed):
    """This pass's Regions; those of a named pass keep their windows as pieces of the bake store."""
    step = step_of(ctx.pass_name)
    if step is None:
        return Regions(prepare, completed, ctx, rooms, body)
    from bake.shared.store import Store, store_path
    return Regions(prepare, completed, ctx, rooms, body, step=step, store=Store(store_path()))


def _name(block):
    return "%d,%d" % block


PER_ROOM = ("first", "first_solve", "landform", "owner", "silent")
ROWS = ("limits", "faces", "canyon_faces", "drops_across", "faces_across", "sea_cliff_rows")
SORTED_ROWS = ("flows", "flagged")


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


def merged(rooms, results, members, story, land_hills):
    """The stage's (height, neighbours, report, solve, story report) from the windows' payloads (bake/land/window_solve.py window_payload()),
    `story` (the stage's own story_begin(), its solve's keys put in place). Reports the windows cannot add up (the rivers', the readings', the story's
    numbers) are kept per window under "by_window"; the counts that can be recounted are. Stops the step where a room of `members`, the rooms the solve
    stands on the land, was not solved by the window of
    the block it now belongs to."""
    _all_solved(rooms, results, members)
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
    short = _rows(results, "short", owner, lambda p, n: (p["solve"].get("hills") or {}).get(n))
    beyond = _rows(results, "beyond", owner, lambda p, n: (p["solve"].get("hills") or {}).get(n))
    solve["hills"] = {"bodies": land_hills, "rooms": len(solve["landform"]),
                      "lifted": len(_rows(results, "hill_lifted", owner, lambda p, n: [[i] for i in p.get(n) or ()])),
                      "faces_short": len(short), "short": short, "faces_beyond": len(beyond), "beyond": beyond}
    solve["canyons"] = {"by_window": {_name(b): p["solve"].get("canyons") for b, p in results.items()}}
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


def _all_solved(rooms, results, members):
    lost = [(i, block_of(room)) for i, room in rooms.items() if i in members and room["z"] == 0
            and i not in ((results.get(block_of(room)) or {}).get("solve") or {}).get("first_solve", ())]
    if lost:
        sys.exit("step 5h: rooms that the window of their own block never solved: %s" % ", ".join(
            "%s (block %s)" % (i, _name(block)) for i, block in lost[:12]) + (" and %d more" % (len(lost) - 12) if len(lost) > 12 else ""))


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
