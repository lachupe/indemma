"""The land pass's stones per key, in the piece store (bake reshaping, worker A; bake/shared/dirty.py is the contract): a key's candidates
are computed again only where what they read changed.

The user (2026-12-05): "Transformers shall be allowed to read inputs they need and write outputs they deem as changed. Change log will
show what changes." / "we expect the blast radius of changes to be rational and small".

side_pieces.candidates() is a pure function of the pass's context and the key (seeded by its key, ADR 0234), so the pass's work per key
is one piece. Four in-process steps, each its own kinds (bake/shared/store.py's guard: one owner a kind):

    side_view   what candidates() reads, as pieces: per key (its record, edge, frame, the holds prepare() gave it, the corridors and town
                walls round its line), per land tile (TILE_POINTS x TILE_POINTS points of height_fine, cuts and water sheet), per world
                tile (every world table's entries of the rooms, cells and edges in the tile) and one global piece (the tables no room or
                cell places, the land's box, found.json's lists). Whole every run (cheap); read-on-write keeps the unchanged ones.
    side_first  a key's first candidates (side_pieces.run()'s `first`): computed for the keys whose own view changed or whose line, MARGIN
                round it, meets a changed land or world tile (all keys when the global piece changed, the code key changed or the store
                is new); every other key's comes from the store.
    side_plan   owners_before()'s `given` per key (whole: one plan over every key's stones), put so the next step wakes on real changes.
    side_laid   a key's candidates round its `given`: again for a dirty key or one whose `given` changed.
    side_models the size of every model file (.glb) a run read, one piece a file (finish()): a size changed since recomputes every key,
                frame land and storey (models_changed()).

Memo.by_view() runs any call by its view the same way: the frames' land (frame_land.make_all(), a frame a call) and the frames'
storeys (side_frames.lay_storeys(), a (frame, storey, deck) a call, in the pool), each with a common view (what every call reads).

Kit looks (side_kits.LOOKS) are a process-wide list numbered by first use: each key is computed against a list of its own and renumbered
into the process's in key order (side_frames.renumber_looks(), as the frames' pool does), so a key read from the store numbers its looks
as a computed one would. The prop depths a key registers while laying (side_kits.PROPS, side_houses.houses()) are stored with it and
registered again when it is read. Stored values are pickles of candidates()' output as it returned (before commit() and the later passes touch
its pieces); a key's stones are unpickled fresh for each use.
"""
from __future__ import annotations

import hashlib
import json
import math
import os
import pickle
import time

import numpy as np

from bake.shared import common, piece_runner, pool_size
from bake.shared.dirty import ALL, Dirty

VIEW, FIRST, PLAN, LAID = "side_view", "side_first", "side_plan", "side_laid"
K_KEY, K_LAND, K_WORLD, K_GLOBAL = "side_view:key", "side_view:land", "side_view:world", "side_view:global"
K_FIRST, K_GIVEN, K_LAID = "side_first:cand", "side_plan:given", "side_laid:cand"
MODELS, K_MODELS = "side_models", "side_models:size"
VIEW_KINDS = (K_KEY, K_LAND, K_WORLD, K_GLOBAL)
TILE_POINTS = 32
WORLD_CELLS = 4
MARGIN = 64.0
PAD = 32.0
PICKLE = 4
LEVEL = 3


def pack(data):
    from compression import zstd
    return zstd.compress(data, LEVEL)


def sign(data):
    """A view's piece: the digest of its bytes (a view is only compared, never read back: no need to keep or compress the bytes)."""
    return hashlib.sha256(data).digest()


def row_order(row):
    """The order of a world table's rows in a tile's view: string keys by themselves, any other by its canon() (one total order, cheap)."""
    k = row[0]
    return (0, k) if isinstance(k, str) else (1, canon(k).decode("utf-8"))


def unpack(data):
    from compression import zstd
    return zstd.decompress(data)


def plain(o):
    """`o` as plain JSON values: dicts with string keys (a tuple key as its JSON), sets sorted, tuples as lists, numpy as numbers, an
    object by its fields (its class named)."""
    t = type(o)
    if t is str or t is float or t is int or t is bool or o is None:
        return o
    if t is list or t is tuple:
        return [plain(v) for v in o]
    if t is dict:
        return {k if isinstance(k, str) else json.dumps(plain(k), sort_keys=True): plain(v) for k, v in o.items()}
    if isinstance(o, (str, bool, int, float)):
        return o
    if isinstance(o, dict):
        return {k if isinstance(k, str) else json.dumps(plain(k), sort_keys=True): plain(v) for k, v in o.items()}
    if isinstance(o, (list, tuple)):
        return [plain(v) for v in o]
    if isinstance(o, (set, frozenset)):
        return sorted((plain(v) for v in o), key=lambda v: json.dumps(v, sort_keys=True))
    if isinstance(o, np.ndarray):
        return o.tolist()
    if isinstance(o, (np.integer, np.floating, np.bool_)):
        return o.item()
    if hasattr(o, "__dict__"):
        return {"__class__": type(o).__name__, **plain(vars(o))}
    if hasattr(o, "__slots__"):
        return {"__class__": type(o).__name__, **{s: plain(getattr(o, s, None)) for s in o.__slots__}}
    raise TypeError("side_keys: no view of %r" % type(o))


def _default(o):
    if isinstance(o, (set, frozenset)):
        return sorted((plain(v) for v in o), key=lambda v: json.dumps(v, sort_keys=True))
    if isinstance(o, (np.ndarray, np.integer, np.floating, np.bool_)) or hasattr(o, "__dict__") or hasattr(o, "__slots__"):
        return plain(o)
    raise TypeError("side_keys: no view of %r" % type(o))


def canon(value):
    """A view's bytes: JSON, keys sorted, of the value as it is where JSON takes it (the json module's own walk), else of plain(value)
    (a dict with tuple keys). One value always takes the same path, so its bytes are one answer."""
    try:
        return json.dumps(value, sort_keys=True, separators=(",", ":"), ensure_ascii=False, default=_default).encode("utf-8")
    except TypeError:
        return json.dumps(plain(value), sort_keys=True, separators=(",", ":"), ensure_ascii=False).encode("utf-8")


def land_tile_range(ground, x0, y0, x1, y1):
    """The land tiles (bi, bj) whose points a world box reads (its points and their neighbours)."""
    per = ground.per

    def col(x):
        return (x / 16.0 - (ground.west - 0.5)) * per - 0.5

    def row(y):
        return ((ground.north + 0.5) - y / 16.0) * per - 0.5
    i0, i1 = int(math.floor(col(x0))) - 2, int(math.ceil(col(x1))) + 2
    j0, j1 = int(math.floor(row(y1))) - 2, int(math.ceil(row(y0))) + 2
    w, d = ground.wide * per, ground.deep * per
    i0, i1, j0, j1 = max(i0, 0), min(i1, w - 1), max(j0, 0), min(j1, d - 1)
    if i1 < i0 or j1 < j0:
        return set()
    return {(bi, bj) for bi in range(i0 // TILE_POINTS, i1 // TILE_POINTS + 1) for bj in range(j0 // TILE_POINTS, j1 // TILE_POINTS + 1)}


def land_tiles(ground):
    """{"bi,bj": bytes} of every land tile: height_fine's points, the cuts and the water sheet under them."""
    out = {}
    rows, cols = ground.fine.shape
    for bj in range(0, (rows + TILE_POINTS - 1) // TILE_POINTS):
        for bi in range(0, (cols + TILE_POINTS - 1) // TILE_POINTS):
            sl = (slice(bj * TILE_POINTS, (bj + 1) * TILE_POINTS), slice(bi * TILE_POINTS, (bi + 1) * TILE_POINTS))
            parts = [np.ascontiguousarray(ground.fine[sl]).astype("<f2").tobytes()]
            parts.append(np.ascontiguousarray(ground.cuts[sl]).tobytes() if ground.cuts is not None else b"")
            parts.append(np.ascontiguousarray(ground.sheet[sl]).tobytes() if ground.sheet is not None else b"")
            out["%d,%d" % (bi, bj)] = sign(b"|".join(parts))
    return out


def world_tile_of_cell(x, y):
    return int(math.floor(x / WORLD_CELLS)), int(math.floor(y / WORLD_CELLS))


def world_tile_range(x0, y0, x1, y1):
    """The world tiles (of WORLD_CELLS cells) a world box meets."""
    c0, c1 = world_tile_of_cell(math.floor(x0 / 16.0 + 0.5), math.floor(y0 / 16.0 + 0.5)), world_tile_of_cell(math.floor(x1 / 16.0 + 0.5), math.floor(y1 / 16.0 + 0.5))
    return {(tx, ty) for tx in range(c0[0], c1[0] + 1) for ty in range(c0[1], c1[1] + 1)}


def cells_of(world):
    """{room id: its cell (x, y)}: a world room's, and a frame's room by its stand (world["stands"]: [x0, y0, x1, y1, z] in cells)."""
    out = {}
    for rid, st in (world.get("stands") or {}).items():
        if isinstance(st, (list, tuple)) and len(st) >= 4:
            out[rid] = (int(math.floor((st[0] + st[2]) / 2.0)), int(math.floor((st[1] + st[3]) / 2.0)))
    for rid, r in (world.get("rooms") or {}).items():
        if isinstance(r, dict) and isinstance(r.get("x"), (int, float)) and isinstance(r.get("y"), (int, float)):
            out[rid] = (int(math.floor(r["x"])), int(math.floor(r["y"])))
    return out


def _number(v):
    return isinstance(v, (int, float, np.integer, np.floating)) and not isinstance(v, bool)


def place(cells, k):
    """The world tile entry key `k` of a world table belongs to (`cells`: cells_of()): a room id's, a cell's (x, y), a (room, side)'s,
    an edge key's or a "room:dir"'s first placed room, a (world box, label)'s box middle; None where it names no place (the global piece)."""
    if isinstance(k, str):
        if k in cells:
            return world_tile_of_cell(*cells[k])
        for half in k.split("|"):
            rid = half.split(":")[0]
            if rid in cells:
                return world_tile_of_cell(*cells[rid])
        return None
    if isinstance(k, tuple) and len(k) == 2:
        if all(_number(v) for v in k) and all(float(v).is_integer() for v in k):
            return world_tile_of_cell(int(k[0]), int(k[1]))
        if isinstance(k[0], str) and k[0] in cells:
            return world_tile_of_cell(*cells[k[0]])
        if isinstance(k[0], tuple) and len(k[0]) == 4 and all(_number(v) for v in k[0]):
            x, y = (k[0][0] + k[0][2]) / 2.0, (k[0][1] + k[0][3]) / 2.0
            return world_tile_of_cell(int(math.floor(x / 16.0 + 0.5)), int(math.floor(y / 16.0 + 0.5)))
    return None


def world_pieces(world, extra):
    """({"tx,ty": bytes}, global bytes): every world table (and `extra`, {name: table}) split by place(); a table no entry of which has
    a place (a list of dicts, a flag) is global whole. Returns too the names of the tables with a global part (the report)."""
    cells = cells_of(world)
    tiles, glob = {}, {}
    for name, table in sorted(list(world.items()) + list(extra.items()), key=lambda kv: kv[0]):
        if isinstance(table, dict):
            items = list(table.items())
        elif isinstance(table, (set, frozenset, list, tuple)):
            try:
                items = [(v, True) for v in table]
                {k for k, _ in items}
            except TypeError:
                glob[name] = table
                continue
        else:
            glob[name] = table
            continue
        for k, v in items:
            t = place(cells, k)
            if t is None:
                glob.setdefault(name, []).append([k, v])
            else:
                tiles.setdefault(t, {}).setdefault(name, []).append([k, v])
    out = {}
    for t, tables in tiles.items():
        out["%d,%d" % t] = sign(canon({n: sorted(rows, key=row_order) for n, rows in tables.items()}))
    gl = {n: (sorted(v, key=row_order) if isinstance(v, list) and v and isinstance(v[0], list) and len(v[0]) == 2 else v) for n, v in glob.items()}
    return out, gl, sorted(glob)


def cells_near(index, box, pad):
    """[(cell, entries)] of a cell index (corridors, town walls) round a world box."""
    x0, y0, x1, y1 = box
    out = []
    for i in range(int(math.floor((x0 - pad) / 16.0)) - 1, int(math.floor((x1 + pad) / 16.0)) + 2):
        for j in range(int(math.floor((y0 - pad) / 16.0)) - 1, int(math.floor((y1 + pad) / 16.0)) + 2):
            if index.get((i, j)):
                out.append([[i, j], index[(i, j)]])
    return out


class _Written(dict):
    """side_kits.PROPS while one key is laid alone: a copy that remembers the names written."""

    def __init__(self, base):
        super().__init__(base)
        self.written = set()

    def __setitem__(self, name, value):
        self.written.add(name)
        super().__setitem__(name, value)


def isolated(fn):
    """fn() (a key's candidates, a storey) as if laid alone in a fresh process: (its value, its kit looks in order of first use, the prop
    depths it set {model: depth}, the model sizes it asked for {"boxes", "sizes"}, cached or not). The process's LOOKS and PROPS are left as
    they were (register() and renumber_looks() put a value's in, in key order): so the bytes of a key's piece do not depend on which keys the
    same process laid before it, and a pool's worker (bake/shared/piece_runner.py) gives the bytes one process gives."""
    from bake.side_pieces import side_kits as sk
    from bake.planes import building_size as bs
    saved, props, outer = list(sk.LOOKS), sk.PROPS, sk.READ
    sk.LOOKS[:] = []
    sk.PROPS, sk.READ = _Written(props), set()
    bs.READ = sk.READ
    try:
        value = fn()
        looks, written, read = list(sk.LOOKS), sk.PROPS, sk.READ
    finally:
        sk.LOOKS[:] = saved
        sk.PROPS, sk.READ = props, outer
        bs.READ = outer
    if outer is not None:
        outer |= read
    added = {f: written[f] for f in sorted(written.written)}
    models = {"boxes": {f: sk._BOXES[f] for kind, f in sorted(read) if kind == "box" and f in sk._BOXES},
              "sizes": {f: bs.BOUNDS[f] for kind, f in sorted(read) if kind == "size" and f in bs.BOUNDS}}
    return value, looks, added, models


def register(props, models):
    """A laid-alone value's prop depths and model sizes into this process (side_kits.PROPS, the caches finish() puts)."""
    from bake.side_pieces import side_kits as sk
    from bake.planes import building_size as bs
    sk.PROPS.update(props)
    sk._BOXES.update(models.get("boxes") or {})
    bs.BOUNDS.update(models.get("sizes") or {})


class Memo:
    """The four steps over one store (bake/shared/dirty.py's Dirty each). One Memo a stage() run: view() after prepare() and plan_ring(),
    first() for run()'s `first`, laid() for the keys `given`. `report` gathers what was computed and read."""

    def __init__(self, store):
        self.store = store
        self.report = {"computed_first": 0, "kept_first": 0, "computed_laid": 0, "kept_laid": 0, "dirty_by": {}, "global_tables": []}
        self.dirty = None
        self.deps = {}
        self.land_sign = {}
        self._models = None
        self._retired = []
        scratch = common.env("BAKE_STEP_SCRATCH")
        self.portal = None
        if scratch and os.path.isfile(os.path.join(scratch, "portal_change.json")):
            with open(os.path.join(scratch, "portal_change.json")) as handle:
                self.portal = json.load(handle)["frame"]

    def view(self, c):
        """Puts every view piece (side_view), then reads the side_first step's dirty set from them."""
        from bake.side_pieces import side_bodies as sb, side_canopy as cn, side_pieces as sp
        if self.portal:
            self.land_sign = {key: value for key, value in self.store_rows(K_LAND).items() if value is not None}
            self.report["global_tables"] = ["retained for " + self.portal]
            return
        world, ground = c.world, c.ground
        from bake.side_pieces import side_kits as sk
        from bake.room_rules import aloft_tree
        extra = {"found.aloft": set(cn.aloft_rooms()), "found.model_sides": set(sb.model_sides()), "kit_table": [dict(sk.TABLE)],
                 "tree_model": [aloft_tree.model_now(), sorted(aloft_tree.kept_areas())]}
        wtiles, glob, names = world_pieces(world, extra)
        glob = sign(canon({"tables": glob, "box": [ground.west, ground.north, ground.wide, ground.deep, ground.per],
                      "shape": list(ground.fine.shape), "cuts": ground.cuts is not None, "sheet": ground.sheet is not None}))
        self.report["global_tables"] = names
        keys = {}
        for k in sorted(c.geos):
            g = c.geos[k]
            box = sp.box_of(g)
            e = c.by_key.get(k) or {}
            keys[k] = sign(canon({"rec": c.sides.get(k), "edge": c.by_key.get(k), "geo": vars(g), "trimmed": c.trimmed.get(k), "taken": c.taken.get(k),
                             "towered": c.towered.get(k), "gate_yield": k in c.gate_yield, "tower_gate": k in c.tower_gate,
                             "material": c.materials.get(str(e.get("coarse"))), "ruin": sp.RUIN_MAKE.get(k), "rim": c.rims.get(k),
                             "corridors": cells_near(c.index, box, PAD), "walls": cells_near(c.walls, box, PAD)}))
            wide = (box[0] - MARGIN, box[1] - MARGIN, box[2] + MARGIN, box[3] + MARGIN)
            self.deps[k] = ({"%d,%d" % t for t in land_tile_range(ground, *wide)}, {"%d,%d" % t for t in world_tile_range(*wide)})
        self.land_sign = land_tiles(ground)
        d = Dirty(VIEW, [], store=self.store)
        try:
            for kind, pieces in ((K_KEY, keys), (K_LAND, self.land_sign), (K_WORLD, wtiles), (K_GLOBAL, {"": glob})):
                old = set(d.all_bytes(kind))
                for key, data in pieces.items():
                    d.put(kind, key, data)
                for key in sorted(old - set(pieces)):
                    d.remove(kind, key)
            self.report["view"] = d.done()
        finally:
            d.close()

    @staticmethod
    def box_view(ground):
        """The bytes of the land's box (the global piece's part every view by land tiles reads too): its corner, size, points a cell, shape."""
        return canon({"box": [ground.west, ground.north, ground.wide, ground.deep, ground.per], "shape": list(ground.fine.shape),
                      "cuts": ground.cuts is not None, "sheet": ground.sheet is not None})

    def _dirty(self, d, keys):
        """The keys of `keys` whose view changed since step `d`'s cursor (all of them on ALL or a changed global piece)."""
        moved = {kind: d.keys(kind) for kind in VIEW_KINDS}
        if self.models_changed():
            self.report["dirty_by"][d.step] = "all (a model's size changed: %s)" % ",".join(self._models[:3])
            return set(keys)
        if any(v is ALL for v in moved.values()):
            self.report["dirty_by"][d.step] = "all (new store or code changed)"
            return set(keys)
        if moved[K_GLOBAL]:
            self.report["dirty_by"][d.step] = "all (global piece changed)"
            return set(keys)
        land, wt, own = set(moved[K_LAND]), set(moved[K_WORLD]), set(moved[K_KEY])
        if not land and not wt:
            out = own.intersection(keys)
        elif self.portal:
            out = set(keys)
        else:
            out = {k for k in keys if k in own or self.deps[k][0] & land or self.deps[k][1] & wt}
        self.report["dirty_by"][d.step] = {"keys": len(own), "land_tiles": len(land), "world_tiles": len(wt), "dirty": len(out)}
        return out

    @staticmethod
    def _compute(candidates, c, key, given=()):
        """candidates(c, key, given) laid alone (isolated()): its output pickled as it returned, its look list, the prop depths it set and the
        model sizes it read (side_kits.PROPS, side_kits.box(), building_size.model_size()): the same bytes in any process, after any other key."""
        return pack(pickle.dumps(isolated(lambda: candidates(c, key, given)), protocol=PICKLE))

    @staticmethod
    def _use(data):
        """A stored output, its kit looks renumbered into the process's list (side_frames.renumber_looks()), its prop depths and model sizes
        registered (what finish() puts)."""
        from bake.side_pieces import side_frames as sf
        out, looks, props, models = pickle.loads(unpack(data))
        register(props, models)
        return sf.renumber_looks(out, looks)

    def _held(self, d, kind):
        """The keys a stopped run of `d`'s step finished (Dirty.resumed()), none when a model's size changed (who read which is not kept)."""
        return set() if self.models_changed() else d.resumed(kind)

    def _fresh(self, d, kind, step, todo, fn):
        """{key: fn(key)} for `todo`, each put as `kind` as it comes and committed (Dirty.checkpoint()): a stopped run keeps them."""
        fresh = {}
        started = time.monotonic()

        def take(k, data):
            fresh[k] = data
            d.put(kind, k, data)
            d.checkpoint()
        piece_runner.as_done(fn, todo, pool_size.workers_for(step, len(todo)), take, step)
        self.report.setdefault("by_view", {})[step] = "%d computed, %.1f s" % (len(todo), time.monotonic() - started)
        return fresh

    def first(self, c, keys, candidates):
        """{key: candidates(c, key)} for `keys` in order: computed for the dirty ones, the rest from the store. `candidates`:
        side_pieces.candidates."""
        d = Dirty(FIRST, VIEW_KINDS, store=self.store)
        try:
            dirty = self._dirty(d, keys) - self._held(d, K_FIRST)
            kept = d.all_bytes(K_FIRST)
            out = {}
            fresh = self._fresh(d, K_FIRST, FIRST, [k for k in keys if k in dirty or kept.get(k) is None], lambda k: self._compute(candidates, c, k))
            for k in keys:
                data = fresh.get(k)
                if data is not None:
                    self.report["computed_first"] += 1
                else:
                    data = kept[k]
                    self.report["kept_first"] += 1
                out[k] = self._use(data)
            for k in sorted(set(kept) - set(keys)):
                d.remove(K_FIRST, k)
            self.dirty = dirty
            self.report["first"] = d.done()
        finally:
            d.close()
        return out

    def laid(self, c, given, candidates):
        """{key: candidates(c, key, given[key])} for every key of `given`: computed for a dirty key or one whose `given` changed, the rest
        from the store. `candidates`: side_pieces.candidates."""
        p = Dirty(PLAN, [], store=self.store)
        try:
            old = set(p.all_bytes(K_GIVEN))
            for k in sorted(given):
                p.put(K_GIVEN, k, canon(given[k]))
            for k in sorted(old - set(given)):
                p.remove(K_GIVEN, k)
            self.report["plan"] = p.done()
        finally:
            p.close()
        d = Dirty(LAID, VIEW_KINDS + (K_GIVEN,), store=self.store)
        try:
            moved = d.keys(K_GIVEN)
            dirty = (self._dirty(d, sorted(given)) | (set(given) if moved is ALL else set(moved))) - self._held(d, K_LAID)
            kept = d.all_bytes(K_LAID)
            out = {}
            fresh = self._fresh(d, K_LAID, LAID, [k for k in sorted(given) if k in dirty or kept.get(k) is None],
                                lambda k: self._compute(candidates, c, k, given[k]))
            for k in sorted(given):
                data = fresh.get(k)
                if data is not None:
                    self.report["computed_laid"] += 1
                else:
                    data = kept[k]
                    self.report["kept_laid"] += 1
                out[k] = self._use(data)
            for k in sorted(set(kept) - set(given)):
                d.remove(K_LAID, k)
            self.report["laid"] = d.done()
        finally:
            d.close()
        return out

    def by_view(self, step, views, compute, common=None, part=1, *, view=None, queued=None, models_in_view=False):
        """{key: value} for every key of `views` ({key: the canon() of what the call for `key` reads}): computed again where its view changed
        (step `step`_view's kind `step`_view:in, read by step `step`, whose kind `step`:out holds the pickled values), every key where
        `common` (the bytes of what every call reads) changed. `compute(keys)` -> {key: value} for `part` keys at a time, in the pool,
        each part put as it is done. The frames' land (frame_land.make_all()), the frames' storeys (side_frames.lay_storeys()) and the
        sides' census (parts of CENSUS_PART: a call has a cost of its own) run through this. With a verified portal move,
        build view(key) only for queued or missing inputs while the shared inputs, models and producer code hold."""
        vstep, vkind, okind = step + "_view", step + "_view:in", step + ":out"
        ckind = step + "_view:common"
        v = Dirty(vstep, [], store=self.store)
        try:
            old = set(v.held(vkind))
            keys = set(views)
            shared = sign(common or b"")
            check = keys
            if self.portal and queued is not None and not v.all and v.get_bytes(ckind, "") == shared and not self.models_changed():
                check = (keys - old) | (keys & queued)
            for k in sorted(check):
                v.put(vkind, k, sign(view(k) if view else views[k]))
            for k in sorted(old - keys):
                v.remove(vkind, k)
            v.put(ckind, "", shared)
            v.done()
        finally:
            v.close()
        d = Dirty(step, [vkind, ckind], store=self.store)
        try:
            moved, moved_common = d.keys(vkind), d.keys(ckind)
            held = d.resumed(okind) if models_in_view else self._held(d, okind)
            dirty = (set(views) if moved is ALL or moved_common or (not models_in_view and self.models_changed()) else set(moved)) - held
            kept = d.all_bytes(okind)
            todo = [k for k in sorted(views) if k in dirty or k not in kept]
            fresh = {}
            started = time.monotonic()
            parts = [tuple(todo[at:at + part]) for at in range(0, len(todo), part)]

            def take(_keys, values):
                for k, value in values.items():
                    fresh[k] = pack(pickle.dumps(value, protocol=PICKLE))
                    d.put(okind, k, fresh[k])
                d.checkpoint()
            piece_runner.as_done(compute, parts, pool_size.workers_for(step, len(parts)), take, step)
            out = {}
            for k in sorted(views):
                out[k] = pickle.loads(unpack(fresh[k] if k in fresh else kept[k]))
            for k in sorted(set(kept) - set(views)):
                d.remove(okind, k)
            d.done()
        finally:
            d.close()
        self.report.setdefault("by_view", {})[step] = "%d computed, %d from the store, %.1f s" % (len(todo), len(views) - len(todo),
                                                                                                    time.monotonic() - started)
        return out

    def models_changed(self):
        """Whether a model file an earlier run read has another size now (side_kits.box(), building_size.model_size(); the sizes as pieces
        of kind side_models:size, one a file): then every key, frame land and storey is computed again (who read which model is not kept).
        A file first read by this run is no change: it is put at finish()."""
        if self._models is None:
            from bake.side_pieces import side_kits as sk
            from bake.planes import building_size as bs
            changed = []
            self._retired = []
            for name, data in sorted(self.store_rows(K_MODELS).items()):
                if data is None:
                    continue
                kind, _, f = name.partition(":")
                try:
                    now = sk.box(f) if kind == "box" else bs.model_size(f)
                except FileNotFoundError:
                    self._retired.append(name)
                    changed.append(f)
                    continue
                if pack(canon(now)) != data:
                    changed.append(f)
            self._models = changed
            self.report["models_changed"] = changed
        return bool(self._models)

    def store_rows(self, kind):
        return self.store.reader().rows(kind)

    def finish(self):
        """Puts the size of every model file this process read (step side_models, one piece a file): what models_changed() compares next run."""
        from bake.side_pieces import side_kits as sk
        from bake.planes import building_size as bs
        d = Dirty(MODELS, [], store=self.store)
        try:
            for f, v in sorted(sk._BOXES.items()):
                d.put(K_MODELS, "box:" + f, pack(canon(v)))
            for f, v in sorted(bs.BOUNDS.items()):
                d.put(K_MODELS, "size:" + f, pack(canon(v)))
            for name in self._retired:
                d.remove(K_MODELS, name)
            d.done()
        finally:
            d.close()

    def report_line(self):
        r = self.report
        return ("side keys (the store): first %d computed, %d from the store; laid %d computed, %d from the store; dirty by %s; global tables %s"
                % (r["computed_first"], r["kept_first"], r["computed_laid"], r["kept_laid"], json.dumps(r["dirty_by"], sort_keys=True),
                   ",".join(r["global_tables"]))) + "".join("; %s: %s" % kv for kv in sorted((r.get("by_view") or {}).items()))
