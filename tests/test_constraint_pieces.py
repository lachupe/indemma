"""The constraint objects as pieces (bake/surface/constraint_pieces.py, ADR 0261): each builder reads only within its STATED REACH, and the pieces
give the objects a build gives.

- the recording index: plate_rule(), room_cuts(), corridor() and line_cuts() run on a made-up map with every room table, index, plate
  table, context set and land source wrapped in a recorder; a read outside the builder's stated reach (a room, a plate, a context entry,
  a land sample) fails;
- a build on a primed store reads every object back and gives the same objects (bytes) as a build on an empty one; an edit to one room
  rebuilds only the objects whose reach holds it.

    python3 -m unittest tests.test_constraint_pieces
"""
import os
import pickle
import re
import sys
import tempfile
import unittest
from types import SimpleNamespace
from unittest import mock

import numpy as np

ROOT = os.path.join(os.path.dirname(__file__), "..")
sys.path.insert(0, ROOT)
from bake.surface import constraint_pieces as cp  # noqa: E402
from bake.planes import join_pieces, room_planes  # noqa: E402
from bake.shared import code_ran, ctx, surface_resume  # noqa: E402
from bake.surface import surface_bake as sb  # noqa: E402
from bake.shared import surface_pieces as sp  # noqa: E402
from bake.surface.ridge_lips import line_cuts, lip_lines  # noqa: E402
from bake.shared.store import ENV as STORE_ENV, Store  # noqa: E402
from bake.surface.surface_corridors import corridor  # noqa: E402
from bake.surface.surface_cuts import room_cuts  # noqa: E402
from bake.surface.surface_plates import plate_rule  # noqa: E402

BOX = {"west": 0, "east": 23, "south": 0, "north": 11}


def made_up(edit=None):
    rooms = []
    for x in range(3, 21):
        for y in (3, 4, 5, 7, 8):
            if (x + y) % 7 == 0:
                continue
            i = str(1000 + 100 * y + x)
            f = 10.0 + 0.4 * x + (7.0 if y >= 7 and x % 4 < 2 else 0.0) + (5.0 if (x // 3) % 2 else 0.0) + 6.0 * (y % 2)
            exits = [("east", [str(1000 + 100 * y + x + 1)], [])] if x < 20 and x % 2 and (x + y + 1) % 7 else []
            if x == 10 and y == 4:
                exits.append(("north", ["1918"], []))           # a far target: its record is in this room's reach
            rooms.append({"id": i, "x": x, "y": y, "terrain": "MOUNTAINS" if x % 5 == 0 else "HILLS", "f": f, "exits": exits, "sides": "CCCC",
                          "words": x % 3 == 0})             # (a cliff in its words: its steep sides are cuts)
    rooms.append({"id": "2200", "x": 14.5, "y": 10.0, "w": 2.0, "h": 2.0, "terrain": "FIELD", "f": 30.0, "exits": [], "sides": "CFCF"})
    if edit:
        rooms = edit(rooms)
    inputs = sb.synthetic(BOX, rooms, land=12.0)
    rows, cols = inputs["coarse"].shape
    J, I = np.mgrid[0:rows, 0:cols]
    inputs["coarse"] = (12.0 + 0.15 * I + 6.0 * np.sin(I / 5.0) * np.cos(J / 4.0)).astype(np.float32)
    inputs["fine_old"] = np.full(inputs["fine_old"].shape, 12.0, np.float16)
    inputs["ridges"] = [{"id": "r1", "coarse": True, "toward": 90, "rooms": ["1305", "1306", "1307"], "crest": 40.0, "cells": 3}]
    return inputs


class Recorder:
    def __init__(self):
        self.ids, self.points, self.attrs = set(), [], set()


class RecDict(dict):
    def __init__(self, data, rec, name):
        super().__init__(data)
        self.rec, self.name = rec, name

    def get(self, k, default=None):
        self.rec.ids.add((self.name, k))
        return super().get(k, default)

    def __getitem__(self, k):
        self.rec.ids.add((self.name, k))
        return super().__getitem__(k)

    def __contains__(self, k):
        self.rec.ids.add((self.name, k))
        return super().__contains__(k)


class RecIndex:
    def __init__(self, index, rec):
        self.index, self.rec, self.cells = index, rec, index.cells

    def at(self, x, y, skip=None):
        self.rec.points.append(("cell", x, y))
        r = self.index.at(x, y, skip)
        if r is not None:
            self.rec.ids.add(("index", r["id"]))
        return r

    def near(self, x, y, reach=1):
        self.rec.points.append(("cell", x - reach, y - reach))
        self.rec.points.append(("cell", x + reach, y + reach))
        out = self.index.near(x, y, reach)
        self.rec.ids.update(("index", k) for k in out)
        return out


class RecUp:
    def __init__(self, up, rec):
        self.up, self.rec = up, rec

    def at(self, js, is_, source=None):
        self.rec.points.extend(("point", int(j), int(i)) for j, i in zip(np.ravel(js), np.ravel(is_)))
        return self.up.at(js, is_, source)

    def __getattr__(self, name):
        return getattr(self.up, name)


class RecContext:
    TABLES = ("rooms", "bridges", "traps", "portal_sides", "plate_by_id")

    def __init__(self, C, rec):
        object.__setattr__(self, "_C", C)
        object.__setattr__(self, "_rec", rec)

    def __getattr__(self, name):
        rec, value = self._rec, getattr(self._C, name)
        rec.attrs.add(name)
        if name in self.TABLES:
            return RecDict(value, rec, name)
        if name in ("up_land", "up_water"):
            return RecUp(value, rec)
        if name in ("index", "all_index"):
            return RecIndex(value, rec)
        if name in ("open_water", "open_side_letters"):
            return RecDict({k: True for k in value}, rec, name)
        return value


def inside(reach, rect, margin, rec):
    """The recorded land samples and cells outside the rect grown by `margin` cells (the stated reach)."""
    j0, j1, i0, i1 = reach.points(rect, margin)
    w, s, ww, hh = rect
    out = []
    for p in rec.points:
        if p[0] == "point" and not (j0 <= p[1] < j1 and i0 <= p[2] < i1):
            out.append(p)
        if p[0] == "cell" and not (w - margin - 0.5 <= p[1] <= w + ww + margin + 0.5 and s - margin - 0.5 <= p[2] <= s + hh + margin + 0.5):
            out.append(p)
    return out


SIDE_TABLES = ("portal_sides", "open_side_letters", "open_water")      # keyed (room, side): only the builder's own room's
# the context a builder may read besides its tables (each hashed in its stamp, or a constant of the build: the box, the detail)
PLATE_ATTRS = {"open_water", "portal_sides", "up_land", "up_water", "mountain", "box", "detail", "columns", "rows"}
CUT_ATTRS = PLATE_ATTRS | {"open_side_letters", "entrances", "bridges", "traps", "rooms"}


class StatedReach(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.C = sb.build_constraints(made_up(), 1, lambda m: None)
        cls.reach = cp.Reach(cls.C)

    def test_plates_read_within_their_reach(self):
        C, reach = self.C, self.reach
        for i, r in sorted(C.rooms.items()):
            rec = Recorder()
            plate_rule(RecContext(C, rec), r, RecIndex(C.index, rec))
            near = set(reach.ids_in(r["rect"], cp.PLATE_REACH)) | {i}
            self.assertEqual({k for t, k in rec.ids if t not in SIDE_TABLES and k not in near}, set(), "plate %s read rooms outside its reach" % i)
            self.assertEqual({k for t, k in rec.ids if t in SIDE_TABLES and k[0] != i}, set(), "plate %s read another room's sides" % i)
            self.assertEqual(inside(reach, r["rect"], cp.PLATE_REACH, rec), [], "plate %s read land outside its reach" % i)
            self.assertLessEqual(rec.attrs, PLATE_ATTRS, "plate %s read context its stamp does not hold" % i)

    def test_side_cuts_read_within_their_reach(self):
        C, reach = self.C, self.reach
        made = 0
        for i, r in sorted(C.rooms.items()):
            rec = Recorder()
            RC = RecContext(C, rec)
            cuts = room_cuts(RC, r, RecDict(C.rooms, rec, "rooms"), RecDict(C.plate_by_id, rec, "plates"), RecIndex(C.index, rec),
                             RecIndex(C.all_index, rec))
            made += len(cuts)
            targets = {t for _d, ts, _f in r["exits"] for t in ts}
            near = set(reach.ids_in(r["rect"], cp.CUT_REACH)) | {i} | targets
            self.assertEqual({k for t, k in rec.ids if t not in SIDE_TABLES and k not in near}, set(),
                             "cuts of %s read rooms outside its reach" % i)
            self.assertEqual({k for t, k in rec.ids if t in SIDE_TABLES and k[0] != i}, set(),
                             "cuts of %s read another room's sides" % i)
            self.assertEqual(inside(reach, r["rect"], cp.CUT_REACH, rec), [], "cuts of %s read land outside its reach" % i)
            self.assertLessEqual(rec.attrs, CUT_ATTRS, "cuts of %s read context its stamp does not hold" % i)
        self.assertGreater(made, 0, "the made-up map makes cuts")

    def test_corridors_read_their_two_plates(self):
        C = self.C
        for rec_ in C.corridor_records:
            key = (rec_["a"], rec_["b"])
            rec = Recorder()
            corridor(key, C.pairs[key], RecDict(C.plate_by_id, rec, "plates"), None)
            self.assertLessEqual({k for _t, k in rec.ids}, set(key))
        self.assertGreater(len(C.corridor_records), 0)

    def test_lip_lines_read_within_their_reach(self):
        C, reach = self.C, self.reach
        lines = lip_lines(made_up()["ridges"], C.plate_by_id)
        self.assertGreater(len(lines), 0)
        for ln in lines:
            rec = Recorder()
            line_cuts(RecContext(C, rec), ln)
            self.assertEqual(inside(reach, reach.lip_rect(ln), cp.LIP_REACH, rec), [], "lip line %s read land outside its reach" % ln["id"])
            near = set(reach.ids_in(reach.lip_rect(ln), cp.LIP_REACH))
            self.assertEqual({k for _t, k in rec.ids if k not in near}, set(), "lip line %s read plates outside its reach" % ln["id"])
            self.assertLessEqual(rec.attrs, PLATE_ATTRS | {"index", "plate_by_id"}, "lip line %s read context its stamp does not hold" % ln["id"])


def objects(C):
    return {kind: [pickle.dumps(o, protocol=4) for o in getattr(C, kind)] for kind in ("plates", "corridors", "cuts", "areas", "lips")}


class Pieces(unittest.TestCase):
    def build(self, store, inputs):
        pieces = sp.Pieces(store)
        C = sb.build_constraints(inputs, 1, lambda m: None, pieces=pieces)
        got, built = objects(C), dict(pieces.built)
        pieces.done()
        return got, built

    def test_primed_equals_empty_and_an_edit_stays_local(self):
        with tempfile.TemporaryDirectory() as tmp:
            a, b = Store(os.path.join(tmp, "a.sqlite")), Store(os.path.join(tmp, "b.sqlite"))
            cold, built = self.build(a, made_up())
            self.assertGreater(built[cp.PLATE], 0)
            again, built = self.build(a, made_up())
            self.assertEqual(again, cold)
            self.assertEqual(sum(built.values()), 0, "a second build reads every object back")

            def raise_one(rooms):
                return [dict(r, f=r["f"] + 1.0) if r["id"] == "1510" else r for r in rooms]
            inc, built = self.build(a, made_up(raise_one))
            fresh, _ = self.build(b, made_up(raise_one))
            self.assertEqual(inc, fresh, "incremental == cold")
            C = ctx.fork_context()
            reach = cp.Reach(C)
            holds = {i for i, r in C.rooms.items() if "1510" in reach.ids_in(r["rect"], cp.PLATE_REACH)}
            self.assertLessEqual(built[cp.PLATE], len(holds), "a one-room edit rebuilds only the plates whose reach holds the room")
            # a room's cuts read its neighbours' plates: the rooms whose reach holds a plate that may have changed
            ring = {i for i, r in C.rooms.items() if holds & set(reach.ids_in(r["rect"], cp.CUT_REACH))}
            self.assertLessEqual(built[cp.CUTS], len(ring), "... and only the cuts whose reach holds one of those plates")
            self.assertLess(len(ring), len(C.rooms) * 3 // 4)

    def test_a_hand_walk_builds_its_own_corridor_again_and_the_hands_file_is_no_table_of_the_surface(self):
        def walked(*rows):
            return dict(made_up(), walks=[{"rooms": list(pair), "grade": grade} for pair, grade in rows])
        with tempfile.TemporaryDirectory() as tmp:
            store = Store(os.path.join(tmp, "a.sqlite"))
            self.addCleanup(store.close)
            plain, _ = self.build(store, walked())
            C = ctx.fork_context()
            pairs = [key for key, info in sorted(C.pairs.items()) if not info["climb"]][:2]
            one, two = [(pair, 0.05) for pair in pairs]
            for rows, made in (((one,), 1), ((one, two), 1), ((two, one), 0), ((two,), 1), ((), 1)):
                got, built = self.build(store, walked(*rows))
                self.assertEqual(sum(built.values()), built.get(cp.CORRIDOR, 0))
                self.assertEqual(built.get(cp.CORRIDOR, 0), made, rows)
                fresh = Store(os.path.join(tmp, "fresh%d%d.sqlite" % (len(rows), made)))
                self.addCleanup(fresh.close)
                self.assertEqual(got, self.build(fresh, walked(*rows))[0])
                self.assertEqual(got == plain, not rows)
            pieces = sp.Pieces(store)
            self.addCleanup(pieces.d.close)
            sb.build_constraints(walked(one), 1, lambda m: None, pieces=pieces)
            self.assertNotIn("data/overlays/land_hand.json", pieces.d.run.tables())

    def test_inputs_without_the_hands_walks_are_refused(self):
        inputs = made_up()
        del inputs["walks"]
        with self.assertRaises(KeyError):
            sb.build_constraints(inputs, 1, lambda m: None)

    def test_the_inputs_of_the_store_stamp_every_object_as_the_inputs_the_land_was_made_of(self):
        with tempfile.TemporaryDirectory() as tmp:
            store = Store(os.path.join(tmp, "a.sqlite"))
            self.addCleanup(store.close)

            def two_ways_to_one_target(rooms):
                return [dict(r, exits=r["exits"] + [("up", r["exits"][0][1], [])]) if r["exits"] else r for r in rooms]
            inputs = made_up(two_ways_to_one_target)
            cold, _ = self.build(store, inputs)
            cp.put_inputs(store, inputs, "world")
            again, built = self.build(store, cp.inputs_of(store.reader(), "world"))
            self.assertEqual(again, cold)
            self.assertEqual(sum(built.values()), 0)

    def test_a_step_that_does_not_own_them_reads_them_back_and_puts_nothing(self):
        with tempfile.TemporaryDirectory() as tmp:
            path = os.path.join(tmp, "a.sqlite")
            a = Store(path)
            cold, _ = self.build(a, made_up())

            def raise_one(rooms):
                return [dict(r, f=r["f"] + 1.0) if r["id"] == "1510" else r for r in rooms]
            fresh, _ = self.build(Store(os.path.join(tmp, "b.sqlite")), made_up(raise_one))
            seq = a.db.execute("SELECT value FROM meta WHERE name='seq'").fetchone()
            reader = cp.Readback(path)
            got = objects(sb.build_constraints(made_up(raise_one), 1, lambda m: None, pieces=reader))
            built = dict(reader.built)
            self.assertEqual(got, fresh, "read back == built")
            self.assertGreater(built[cp.PLATE], 0)
            self.assertLess(built[cp.PLATE], len(cold["plates"]), "only the objects whose stamp moved are built")
            self.assertEqual(a.db.execute("SELECT value FROM meta WHERE name='seq'").fetchone(), seq, "nothing put")

    def test_a_step_that_does_not_own_them_reads_none_of_other_code(self):
        with tempfile.TemporaryDirectory() as tmp:
            path = os.path.join(tmp, "a.sqlite")
            store = Store(path)
            cold, _ = self.build(store, made_up())

            def read():
                reader = cp.Readback(path)
                got = objects(sb.build_constraints(made_up(), 1, lambda m: None, pieces=reader))
                return got, dict(reader.built), len(reader.kept(cp.PLATE))
            got, built, held = read()
            self.assertEqual((got, built[cp.PLATE], held), (cold, 0, len(cold["plates"])))
            sums = code_ran._sum_of
            other = "bake/surface/surface_plates.py"
            with mock.patch.object(code_ran, "_sum_of", lambda file, *rest: "0" * 64 if str(file).endswith(other) else sums(file, *rest)):
                got, built, held = read()
            self.assertEqual((got, built[cp.PLATE], held), (cold, len(cold["plates"]), 0))

    def test_windows_only_inherit_fresh_constraint_bytes(self):
        import sqlite3

        from bake.shared.store import recording

        with tempfile.TemporaryDirectory() as tmp, mock.patch.dict(os.environ, {cp.ENV: os.path.join(tmp, "owner.sqlite")}):
            self.assertIsNone(cp.window_pieces())
            store = Store(os.environ[cp.ENV])
            self.addCleanup(store.close)
            self.assertIsNone(cp.window_pieces())
            self.build(store, made_up())
            reader = Store(os.environ[cp.ENV], create=False)
            with mock.patch("bake.shared.store.Store", return_value=reader), recording() as rec:
                snapshot = cp.window_pieces()
            with self.assertRaises(sqlite3.ProgrammingError):
                reader.reader().step(cp.OWNER)
            self.assertEqual(rec.read, {cp.PLATE, cp.CUTS, cp.CORRIDOR, code_ran.kind_of(cp.OWNER)})
            self.assertFalse(rec.written)
            self.assertEqual(pickle.loads(pickle.dumps(snapshot)).read, snapshot.read)
            with store.tx() as tx:
                tx.set_step(cp.OWNER, "")
            self.assertIsNone(cp.window_pieces())

    def test_overlapping_windows_keep_portals_ridges_and_local_edits(self):
        from bake.planes import planes_faces as pf
        from bake.planes import planes_faces_stage as stage
        from bake.planes import planes_keep
        from bake.shared.surface_resume import unshared

        def inputs(floor):
            made = made_up(lambda rooms: rooms + [dict(id="51", x=6, y=1, f=floor, terrain="FIELD")])
            made["entrances"] = [dict(room="51", side="south", display="portal", icon="cave")]
            return made

        def projection(C):
            objects_in = sb.objects_for_window(C, pf.window_points(cells, C.box, pf.MARGIN))
            del objects_in["cuts"]
            return unshared((C.plates, C.corridor_records, C.areas, C.reports, objects_in))

        with tempfile.TemporaryDirectory() as tmp, mock.patch.dict(os.environ, {cp.ENV: os.path.join(tmp, "owner.sqlite")}):
            store = Store(os.environ[cp.ENV])
            self.build(store, inputs(1.0))
            store.close()
            snapshot = cp.window_pieces()
            before = {}
            for floor in (1.0, 2.0):
                made = inputs(floor)
                whole = sb.whole_map_of(planes_keep.TileInputs(made))
                for cells in ((0, 6, 0, 9), (7, 13, 0, 9)):
                    full = planes_keep.TileInputs(made)
                    with mock.patch.dict(planes_keep.TILE_READS, {"in.summits": planes_keep.WHOLE}):
                        C = sb.build_constraints(pf.sub_inputs(full, cells, pf.MARGIN + pf.SUB_EXTRA), 1, lambda m: None, whole=whole)
                    self.assertTrue(C.Tcell.size and C.cuts and C.lips)
                    self.assertTrue({"portal face", "portal door", "ridge:r1"} <= {a["why"] for a in C.areas})
                    expected = projection(C)
                    if cells in before:
                        self.assertNotEqual(before[cells], expected)
                    before[cells] = expected
                    for pieces in (None, snapshot):
                        view = planes_keep.TileInputs(made)
                        with (mock.patch.object(sb, "t_cells", side_effect=AssertionError),
                              mock.patch.object(sb, "cut_cover", side_effect=AssertionError),
                              mock.patch.object(sb, "cut_joins", side_effect=AssertionError),
                              mock.patch.object(sb, "lip_cuts", side_effect=AssertionError)):
                            C = stage.build_window(view, cells, whole, pieces)
                        self.assertEqual(view.read, full.read - {"summits"})
                        self.assertTrue({"Tcell", "cuts", "lips", "active"}.isdisjoint(sb.window_state(C)))
                        self.assertFalse(any(bucket["cuts"] for bucket in C.reg.values()))
                        self.assertEqual(projection(C), expected)
                    self.assertLess(snapshot.built[cp.PLATE], len(C.rooms))
                    if floor == 2.0:
                        self.assertGreater(snapshot.built[cp.PLATE], 0)

    def test_the_steps_that_read_them_declare_the_owners_code(self):
        from bake import recipe
        self.assertIn(code_ran.kind_of(cp.OWNER), recipe.CONSTRAINT_KINDS)


class FillReach(unittest.TestCase):
    """The covered land is filled hole by hole (surface_bake.fill_coarse()): a hole's fill reads its window (the hole and FILL_MARGIN texels
    round it) and nothing else."""

    def test_a_hole_reads_only_its_window(self):
        inputs = made_up()
        C = sb.build_constraints(inputs, 1, lambda m: None)
        filled, _ = sb.fill_coarse(C, inputs, C.covers)
        k = sb.FINE // C.texels
        mask = np.zeros((C.rows, C.columns), np.uint8)
        for (i0, i1, j0, j1) in C.covers:
            mask[max(j0, 0):max(j1, 0), max(i0, 0):max(i1, 0)] = 1
        known = mask.reshape(C.rows // k, k, C.columns // k, k).mean(axis=(1, 3)) < 0.5
        holes = sb.coarse_holes(known)
        self.assertGreater(len(holes), 3)
        rng = np.random.default_rng(3)
        for first, hole in holes[:6]:
            y0, y1, x0, x1 = sb.hole_window(hole, known.shape)
            other = dict(inputs)
            noise = rng.normal(0.0, 5.0, inputs["coarse"].shape).astype(np.float32)
            inside = np.zeros(known.shape, bool)
            inside[y0:y1, x0:x1] = True
            other["coarse"] = np.where(inside, inputs["coarse"], inputs["coarse"] + noise)
            again, _ = sb.fill_coarse(C, other, C.covers)
            hj, hi = np.array([p[0] for p in hole]), np.array([p[1] for p in hole])
            self.assertTrue(np.array_equal(again[hj, hi], filled[hj, hi]), "hole %s read land outside its window" % (first,))

    def test_a_fill_raises_no_needle_and_digs_no_pit(self):
        # the fill is smooth inside a hole (pull-push, then Laplace sweeps): no filled texel stands over all of its neighbours, or under all
        # of them, by more than a small share of the land's own step round it (a needle or a pit of land is never right)
        inputs = made_up()
        rows, cols = inputs["coarse"].shape
        rng = np.random.default_rng(5)
        inputs["coarse"] = (inputs["coarse"] + rng.normal(0.0, 3.0, (rows, cols))).astype(np.float32)
        C = sb.build_constraints(inputs, 1, lambda m: None)
        filled, _ = sb.fill_coarse(C, inputs, C.covers)
        k = sb.FINE // C.texels
        mask = np.zeros((C.rows, C.columns), np.uint8)
        for (i0, i1, j0, j1) in C.covers:
            mask[max(j0, 0):max(j1, 0), max(i0, 0):max(i1, 0)] = 1
        unknown = mask.reshape(C.rows // k, k, C.columns // k, k).mean(axis=(1, 3)) >= 0.5
        f = np.pad(filled.astype(np.float64), 1, mode="edge")
        nbs = np.stack([f[1 + dj:f.shape[0] - 1 + dj, 1 + di:f.shape[1] - 1 + di] for dj in (-1, 0, 1) for di in (-1, 0, 1) if dj or di])
        over = (filled - nbs.max(axis=0))[unknown]
        under = (nbs.min(axis=0) - filled)[unknown]
        from bake.shared.needles import NEEDLE
        self.assertLess(float(over.max()), NEEDLE, "a filled texel stands %.2f over all its neighbours" % over.max())
        self.assertLess(float(under.max()), NEEDLE, "a filled texel lies %.2f under all its neighbours" % under.max())

    def test_fill_pieces_primed_equals_empty(self):
        inputs = made_up()
        C = sb.build_constraints(inputs, 1, lambda m: None)
        with tempfile.TemporaryDirectory() as tmp:
            store = Store(os.path.join(tmp, "s.sqlite"))
            p = sp.Pieces(store)
            cold, _ = sb.fill_coarse(C, inputs, C.covers, p)
            p.done()
            p = sp.Pieces(store)
            warm, _ = sb.fill_coarse(C, inputs, C.covers, p)
            p.done()
            self.assertTrue(np.array_equal(cold, warm))
            self.assertTrue(np.array_equal(cold, sb.fill_coarse(C, inputs, C.covers)[0]))


class OnePath(unittest.TestCase):
    def test_no_stage_calls_build_constraints_for_the_whole_map(self):
        found = []
        for sub in ("bake", "tools"):
            for folder, dirs, files in os.walk(os.path.join(ROOT, sub)):
                dirs[:] = [d for d in dirs if d != "__pycache__"]
                for name in sorted(files):
                    if name.endswith(".py") and name != "constraint_pieces.py":
                        with open(os.path.join(folder, name), encoding="utf-8") as handle:
                            found += ["%s/%s" % (os.path.relpath(folder, ROOT), name) for line in handle
                                      if re.search(r"(?<!def )\bbuild_constraints\(.*caller=", line) and "\"\"\"" not in line]
        self.assertEqual(found, [])


class HandedOn(unittest.TestCase):
    """The room planes take the constraints the surface was made with (constraint_pieces.handed(), taken()) instead of building them again."""

    @classmethod
    def setUpClass(cls):
        side = 6
        cells = {str(1 + y * side + x): (x + 2, y + 2) for x in range(side) for y in range(side)}
        terrain = ("HILLS", "FIELD", "MOUNTAINS", "WATER", "CITY")
        rooms = []
        for i, (x, y) in cells.items():
            exits = [(d, [str(j)], []) for d, j, there in (("east", int(i) + 1, x < side + 1), ("west", int(i) - 1, x > 2), ("north", int(i) + side, y < side + 1),
                                                           ("south", int(i) - side, y > 2)) if there and (int(i) + j) % 5]
            rooms.append({"id": i, "x": x, "y": y, "terrain": terrain[int(i) % 5], "f": 10.0 + (7 * int(i)) % 11, "name": "A Hill", "exits": exits, "sides": "FSTC"})
        cls.inputs = sb.synthetic({"west": 0, "east": 12, "south": 0, "north": 12}, rooms, land=10.0)
        cls.inputs["entrances"] = [{"room": "8", "side": "north", "display": "portal"}]

    def surface(self):
        sb.solved_surface(self.inputs, "release", 1, lambda m: None, None, None)
        return ctx.fork_context()

    def solve(self, **more):
        told = {}
        planes = room_planes.solve(self.inputs, {}, set(), {}, say=lambda m: None, result=told, **more)
        return surface_resume.value_bytes([planes, told])

    def test_the_planes_on_the_surfaces_constraints_are_those_on_their_own(self):
        given = pickle.loads(pickle.dumps(cp.handed(self.surface())))
        own = self.solve()
        ctx.fork_context().install({})
        sb.setup_context(ctx.fork_context(), self.inputs)
        said = []
        with mock.patch.object(sb, "build_constraints", side_effect=AssertionError("built again")):
            handed = self.solve(constraints=cp.taken(given, said.append))
        self.assertEqual((handed == own, said), (True, []))

    def test_constraints_changed_since_they_were_built_are_not_taken(self):
        C, said = self.surface(), []
        C.plate_by_id["1"]["f"] += 1.0
        self.assertIsNone(cp.taken(cp.handed(C), said.append))
        self.assertIn("value plate_by_id", said[0])
        self.assertNotIn("value rooms", said[0])

    def test_nothing_is_handed_without_a_surface(self):
        C = ctx.SurfaceContext()
        self.assertIsNone(cp.taken(cp.handed(C)))

    def test_the_kept_solve_is_of_the_constraints_it_was_handed(self):
        calls = []

        def solve(*_words, constraints=None, result=None, **_more):
            calls.append(constraints.sum)
            return {"1": [constraints.sum, 0.0, 0.0]}
        with tempfile.TemporaryDirectory() as folder, mock.patch.dict(os.environ, {STORE_ENV: os.path.join(folder, "pieces.sqlite")}):
            Store(os.environ[STORE_ENV]).close()
            got = [join_pieces.solved_planes(solve, {}, {"store": "planes.land"}, {}, {}, set(), {}, lambda m: None, constraints=SimpleNamespace(sum=name))["1"][0]
                   for name in ("a", "a", "b")]
        self.assertEqual((got, calls), (["a", "a", "b"], ["a", "b"]))


if __name__ == "__main__":
    unittest.main()
