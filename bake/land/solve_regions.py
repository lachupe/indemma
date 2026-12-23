"""The room heights solved by fixed regions: each block of REGION_CELLS cells takes its rooms' heights from one solve of the whole solve
stage over the rooms of its window (the block grown by HALO_CELLS), so an edit moves only the blocks whose windows hold the edited room.

A window's stored solve is reused when its key (the values it is handed, per room for the rooms and landform objects in the window) is
equal and every file the solve read (bake/shared/reads.py: the parent's reads before the fork and the worker's own) holds what it held.

A bake solves the windows once a pass (the story's trial passes, then the real one), each pass on other values, so each pass keeps its
windows as pieces of its own step (step_of(): `solve_regions.land.<pass>`, the pass named by land_pieces.pass_of(), kind
`<step>.window`, key the block): a pass reads back what the same pass of the bake before left, never another pass's piece. A window
read back ran no solve: its piece names the code set of the run that made it (`code_set`, kind `<step>.code`, bake/shared/code_ran.py keep()), checked
on the read back (code_ran.unchanged()) and handed to the records running (code_ran.saw_set()) so that a pass that read one back is kept like one
that solved it. A piece without a set is solved again.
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
import weakref

from bake.land import land_pieces, settle_rows
from bake.land.window_shared import WITHHELD, Withheld
from bake.shared import code_ran, reads, surface_resume, tile_keep
from bake.inputs.rect_points import drawn_cell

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


def step_of(args):
    """The store step of this pass's windows, or None (no --tile-pieces: every window solved, none kept)."""
    return "%s.%s.%s" % (RUNNER, tile_keep.STAGE, land_pieces.pass_of(args)) if getattr(args, "tile_pieces", False) else None


def kind_of(step):
    """The piece kind of a step's windows."""
    return step + ".window"


def _plain(o):
    if isinstance(o, (set, frozenset)):
        return sorted(o, key=repr)
    raise TypeError("a window key cannot hold a %s" % type(o).__name__)


def _sha(value):
    return hashlib.sha256(json.dumps(value, sort_keys=True, separators=(",", ":"), default=_plain).encode()).hexdigest()


def _ids_of(item):
    """Every string and number a landform object holds, at any depth: the room ids it names among them."""
    out, todo = set(), [item]
    while todo:
        value = todo.pop()
        if isinstance(value, dict):
            out.update(str(k) for k in value)
            todo.extend(value.values())
        elif isinstance(value, (list, tuple, set, frozenset)):
            todo.extend(value)
        elif isinstance(value, (str, int)) and not isinstance(value, bool):
            out.add(str(value))
    return out


def hand_of(i, room, hand):
    """What the solve takes from the hand's layers for room `i` (`hand`: {room id: {layer: hand_layers.solve_rows() row}},
    hand_layers.solve_rooms()): its own rows and the `waterfall` of each room its exits lead to (a hand waterfall's top takes its foot among
    them, water_falls.hand_falls())."""
    near = sorted({str(j) for _, targets, _ in room.get("exits") or () for j in targets if str(j) != i and _falls(hand.get(str(j)))})
    return [hand.get(i), [[j, _falls(hand[j])] for j in near]]


def _falls(rows):
    return {layer: row["waterfall"] for layer, row in sorted((rows or {}).items()) if "waterfall" in row}


def window_keys(blocks_, rooms, body, land, shared, hand=None, part=None, spaces=None, statements=(), linked=()):
    """{block: the sha256 of the values its window's solve is handed}: `shared` (what every window takes whole) and, per room drawn in the
    window, its record, whether the main body holds it, its landform row, the earlier pass's floor shift (`shared["story_shifts"]`;
    whether the pass was handed shifts at all is shared) and what it takes from the hand's layers (hand_of(); `hand`: {room id:
    {layer: hand_layers.solve_rows() row}}), the libraries' versions (land_pieces.libraries()), plus the landform objects and the settle's
    chasms (settle_rows.fall_rows()) naming one of those rooms. The settle (`part`: settle_rows.solve_part()) by room (room_rows()): of the
    window's rooms and of every room tied to one of them (joined(): the story judges a hand statement by every room it names, joins the unions
    of statements sharing a room, and a gem's bed stands for its spaces' rooms). The spaces (`spaces`: {id: space}) naming one of those rooms or a
    room their exits lead to (a way into a space is heard through its front room: spaces.cut_off_ways()), each with every space a gem links
    to it (`linked`: [[space id, ...]], a gem's space and its `also` spaces, gem_nodes.merged_space()), present or not. `statements`: the
    hand's statements as story_hand() hands them. The files the solve reads are not here: Regions keeps them (bake/shared/reads.py)."""
    shifts, hand, part, spaces = shared.get("story_shifts") or {}, hand or {}, part or {}, spaces or {}
    common = _sha(dict(shared, story_shifts=shared.get("story_shifts") is not None, libraries=land_pieces.libraries()))
    body, settled = set(body), settle_rows.room_rows(part)
    room_sha = {i: _sha([r, i in body, land.rows.get(i), shifts.get(i), hand_of(i, r, hand)]) for i, r in rooms.items()}
    objects = [(_ids_of(item), _sha(item)) for name in ("hills", "canyons", "crests", "saddles") for item in (getattr(land, name, None) or [])]
    falls = [(ids, _sha(group)) for ids, group in settle_rows.fall_rows(part, rooms)]
    space_groups = joined([[sid] for sid in spaces] + [list(ids) for ids in linked])
    held = [(set().union(*[_ids_of(spaces.get(sid)) | {str(sid)} for sid in group]), _sha([[sid, spaces.get(sid)] for sid in sorted(group)]))
            for group in space_groups]
    tied = joined([set(e["rooms"]) for e in statements] + [set().union(*[(spaces.get(sid) or {}).get("rooms") or () for sid in group])
                                                          for group in space_groups])
    keys, cells = {}, {i: drawn_cell(r) for i, r in rooms.items()}
    for block in blocks_:
        (bx, by), lo, hi = block, -HALO_CELLS, REGION_CELLS + HALO_CELLS
        inside = {i for i, (x, y) in cells.items() if lo <= x - bx * REGION_CELLS < hi and lo <= y - by * REGION_CELLS < hi}
        reach = inside | {str(j) for i in inside for _, targets, _ in rooms[i].get("exits") or () for j in targets}
        named = inside.union(*[group for group in tied if group & inside])
        keys[block] = _sha({"shared": common, "block": list(block), "rooms": [[i, room_sha[i]] for i in sorted(inside)],
                            "settle": [[i, settled[i]] for i in sorted(named) if i in settled],
                            "land_objects": [sha for ids, sha in objects if ids & inside],
                            "falls": [sha for ids, sha in falls if ids & inside],
                            "spaces": [sha for ids, sha in held if ids & reach]})
    return keys


def joined(groups):
    """`groups` (iterables) with every two sharing a member joined: [set], each member in one."""
    parent = {}

    def root(x):
        while parent[x] != x:
            parent[x] = parent[parent[x]]
            x = parent[x]
        return x
    for group in groups:
        members = [str(m) for m in group]
        for m in members:
            parent.setdefault(m, m)
        for m in members[1:]:
            parent[root(m)] = root(members[0])
    out = {}
    for m in parent:
        out.setdefault(root(m), set()).add(m)
    return [out[k] for k in sorted(out)]


def _solve_block(solve_one, ctx, block):
    with open(os.devnull, "w") as quiet, contextlib.redirect_stdout(quiet), surface_resume.making("height window") as (made, _record):
        mine = copy.copy(ctx)
        for name in WITHHELD:
            setattr(mine, name, Withheld(name))
        for name in ("rooms", "spaces", "recipe"):
            setattr(mine, name, copy.deepcopy(getattr(ctx, name)))
        result = solve_one(mine, block)
    return result, reads.merged(made)


class Regions:
    """The windows' solves, started in forked workers before the stage changes anything, collected with take(). With `step` (step_of():
    this pass's), `keys` ({block: key}) and `store`, a window whose piece of that step has the same key and whose recorded reads are
    unchanged is read back, not solved; without a step nothing is kept. `before` (a bake/shared/reads.py Recording running since the process
    began): the reads the forked solve inherits. `leave`: the paths whose content reaches the solve as keyed values only (the map, the
    landform rows). `names` ({path: name}): the files the run was handed by path."""

    def __init__(self, solve_one, ctx, rooms, body, step=None, keys=None, store=None, before=None, leave=(), names=None):
        from bake.shared import piece_runner
        self.blocks = blocks(rooms, body)
        self.step, self.keys, self.store, self.reused = step, keys, store, {}
        self.before = reads.merged(before)
        self.leave, self.names = tuple(leave), dict(names or {})
        paths = {n: p for p, n in self.names.items()}
        self.run, self.sets = None, {}
        self.used, self.code_redone, self.code_files = set(), 0, set()
        if step is not None:
            self.run = code_ran.step(step)
            self.run.__enter__()
            self.ended = weakref.finalize(self, self.run.__exit__, None, None, None)
            with store.tx() as tx:
                for block in self.blocks:
                    data = tx.get_bytes(kind_of(step), _name(block))
                    piece = pickle.loads(data) if data is not None else None
                    seen = (piece or {}).get("reads") or [["f", "", "?"]]
                    if piece is not None and piece.get("inputs") == keys[block] and reads.unchanged(seen, paths):
                        if self._code_holds(tx, piece.get("code_set")):
                            reads.hand_on(seen, paths)
                            self.reused[block] = piece["result"]
                            self.used.add(piece["code_set"])
                        else:
                            self.code_redone += 1
        self.solving = [b for b in self.blocks if b not in self.reused]
        self.pending = piece_runner.start(RUNNER, self.solving, lambda block: _solve_block(solve_one, ctx, block), isolate=True)

    def _code_holds(self, tx, name):
        if name not in self.sets:
            recorded = code_ran.load(tx, self.step, name)
            self.sets[name] = recorded if recorded and code_ran.unchanged(recorded) else None
            if self.sets[name]:
                code_ran.saw_set(self.sets[name])
            elif recorded:
                self.code_files.update(code_ran.changed_files(recorded))
        return self.sets[name] is not None

    def take(self):
        """{block: the window's result}, in block order; the solved ones put in the store with their reads."""
        results = dict(self.reused)
        made = self.pending.take()
        results.update((block, result) for block, (result, _) in made.items())
        if self.step is not None:
            self.ended()
            kind = kind_of(self.step)
            with self.store.tx() as tx:
                name = None
                if self.solving:
                    name = code_ran.keep(tx, self.step, self.run.code())
                    self.used.add(name)
                for block in self.solving:
                    seen = reads.merged(self.before, made[block][1]).fingerprint(self.names, self.leave)
                    piece = {"inputs": self.keys[block], "reads": seen, "result": results[block], "code_set": name}
                    tx.put_bytes(kind, _name(block), pickle.dumps(piece, protocol=5), self.step)
                for gone in set(tx.keys(kind)) - {_name(b) for b in self.blocks}:
                    tx.remove(kind, gone, self.step)
                for held in set(tx.keys(code_ran.kind_of(self.step))) - self.used:
                    code_ran.drop(tx, self.step, held)
        if self.step is not None:
            from bake.shared.common import log
            log("  height windows: code: %d pieces read back, %d redone for code%s" % (
                len(self.reused), self.code_redone, " (files: %s)" % ", ".join(sorted(self.code_files)[:4]) if self.code_files else ""))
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
