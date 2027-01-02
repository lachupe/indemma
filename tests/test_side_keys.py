"""bake/side_pieces/side_keys.py (the land pass's keys in the piece store) and side_stretches.Lines: rules over synthetic inputs.

A key is computed again exactly where what it reads changed (its own view, a land or world tile within MARGIN of its line); every
other key comes from the store with the same output, its kit looks numbered as a computed key's would be. Lines answers what the
per-key scans answered (the keys on one line, never another's).

    python3 -m unittest tests.test_side_keys
"""
import json
import os
import struct
import sys
import tempfile
import types
import unittest
from pathlib import Path

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake.coarse_plan import coarse_bodies as cb  # noqa: E402
from bake.shared import code_ran
from bake.shared.store import Store  # noqa: E402
from bake.side_pieces import kit_batches, side_keys
from bake.side_pieces import side_kits as sk
from bake.side_pieces import side_pieces as sp  # noqa: E402
from bake.side_pieces import side_stretches as st


def shared(a, da, b, db):
    return {"key": "%s:%s|%s:%s" % (a, da, b, db), "a": a, "dir_a": da, "b": b, "dir_b": db}


class Pc:
    def __init__(self, x, y, role="core", ar=2.0):
        self.x, self.y, self.role, self.ar, self.z, self.h = x, y, role, ar, 0.0, 1.0


class LinesAnswersAsTheScan(unittest.TestCase):
    """others(), covered(), way_spans() and unclosed() through one Lines equal a scan of every key's line_of()."""

    def setUp(self):
        self.rooms = {r: {"x": x, "y": 0} for r, x in (("a", 0), ("b", 1), ("c", 2))}
        self.rooms.update({r: {"x": x, "y": 1} for r, x in (("d", 0), ("e", 1), ("f", 2))})
        edges = [shared("a", "north", "d", "south"), shared("b", "north", "e", "south"), shared("c", "north", "f", "south"),
                 shared("a", "east", "b", "west")]
        self.by_key = {e["key"]: e for e in edges}
        ka, kb, kc = (e["key"] for e in edges[:3])
        self.pieces = {kb: [Pc(16.0 + t, 8.0) for t in (-6.0, -2.0, 2.0, 6.0)], kc: [Pc(32.0, 8.0)], edges[3]["key"]: [Pc(8.0, 0.0)]}
        self.ways = {kc: {"cx": 32.0, "cy": 8.0, "hw": 2.0}}
        self.keys = (ka, kb, kc)

    def test_one_index_equals_fresh_scans(self):
        lines = st.Lines(self.rooms, self.by_key)
        for k in self.keys:
            self.assertEqual(st.others(self.rooms, self.by_key, self.pieces, k, lines=lines), st.others(self.rooms, self.by_key, self.pieces, k))
            self.assertEqual(st.covered(self.rooms, self.by_key, self.pieces, k, 0.5, self.ways, (), lines=lines),
                             st.covered(self.rooms, self.by_key, self.pieces, k, 0.5, self.ways))
            self.assertEqual(lines.of(k), st.line_of(self.rooms, self.by_key[k]))

    def test_keys_on_a_line_only(self):
        lines = st.Lines(self.rooms, self.by_key)
        line = lines.of(self.keys[0])[0]
        self.assertEqual(list(lines.on(line)), sorted(self.keys))
        self.assertNotIn("a:east|b:west", lines.on(line))
        self.assertEqual(st.unclosed(self.rooms, self.by_key, self.pieces, {self.keys[0]: [(0.0, 1.0)]}, self.ways),
                         [(self.keys[0], (0.0, 1.0))])


class Place(unittest.TestCase):
    def test_entries_find_their_tile(self):
        cells = side_keys.cells_of({"rooms": {"7": {"x": 9, "y": -5}}, "stands": {"p1": [40.5, 3.5, 42.5, 5.5, -1]}})
        self.assertEqual(side_keys.place(cells, "7"), (2, -2))
        self.assertEqual(side_keys.place(cells, (9, -5)), (2, -2))
        self.assertEqual(side_keys.place(cells, ("7", "north")), (2, -2))
        self.assertEqual(side_keys.place(cells, "7:north|8:south"), (2, -2))
        self.assertEqual(side_keys.place(cells, "p1:east|p2:west"), (10, 1))
        self.assertEqual(side_keys.place(cells, ((140.0, -84.0, 150.0, -76.0), "front 7:south")), (2, -2))
        self.assertIsNone(side_keys.place(cells, "plate 3"))

    def test_canon_is_one_answer(self):
        a = side_keys.canon({"s": {3, 1, 2}, "t": (1, (2, 3)), (4, 5): np.float32(1.5)})
        b = side_keys.canon({(4, 5): 1.5, "t": [1, [2, 3]], "s": {2, 3, 1}})
        self.assertEqual(a, b)


class FrontDependencies(unittest.TestCase):
    def sides(self, folder):
        from bake.side_pieces import city_ring, side_compose, side_small
        portal = dict(shared("a", "east", "b", "west"), way_kind="portal",
                      portal={"face": "a", "piece": "tower", "by": "hand", "look": "model", "model": "res://tower.glb", "space": "space:tower"})
        door = dict(shared("a", "north", "c", "south"), way_kind="door", door={"face": "a", "look": "rockdoor"})
        enclosure = {"flank": True}
        laid = side_small.building_laid_of(folder)
        sp.free_laid_rock({"sides": {door["key"]: {"enclosure": enclosure}}}, [door], laid)
        self.assertNotIn("flank", enclosure)
        rooms = {"a": {"terrain": "WATER", "x": 0, "y": 0}}
        self.assertEqual(list(side_compose.model_bodies(rooms, [portal]).values()), ["a"])
        return city_ring.front_of(portal, "a")

    def fit(self):
        from tests.test_building_fronts import lay
        _, _, row, _, _, _ = lay(piece="tower")
        return row["along"], row["width"], row["depth"]

    def test_only_shared_front_edits_invalidate_both_fit_and_sides(self):
        with tempfile.TemporaryDirectory() as folder:
            seats = {"buildings": {"a:north": {}}, "laid": {"a:north": "1:2-3"}}
            Path(folder, "mouth_seats.json").write_text(json.dumps(seats))
            with code_ran.step("side_fronts") as side:
                footprint = self.sides(folder)
            with code_ran.step("fit_front") as fit:
                self.assertEqual(self.fit(), footprint)
            sides, fitted = side.code(), fit.code()
            self.assertIn("bake/planes/mouth_land.py", sides)
            self.assertIn("bake/layout_py/overlay_check.py", sides)
            roots = (folder, *code_ran.ROOTS)
            for name, edit, invalidated in (
                ("bake/planes/building_fronts.py", "FILL_MOST += 1", []),
                ("bake/planes/front_rules.py", "SIZES['tower'] = (9., 7.)", ["bake/planes/front_rules.py"]),
            ):
                change = Path(folder, name)
                change.parent.mkdir(exist_ok=True, parents=True)
                change.write_text(Path(ROOT, name).read_text() + "\n" + edit + "\n")
                self.assertEqual(code_ran.changed_files(sides, roots), invalidated)
                self.assertEqual(code_ran.changed_files(fitted, roots), [name])
                change.unlink()
                self.assertTrue(code_ran.unchanged(sides, roots))
                self.assertTrue(code_ran.unchanged(fitted, roots))
            directions = "data/vocab/directions.json"
            changed = Path(folder, directions)
            changed.parent.mkdir(parents=True)
            changed.write_text("{}")
            for run in (side, fit):
                tables = run.tables()
                self.assertNotEqual(tables[directions], code_ran.tables_now(tables, roots)[directions])


class MemoComputesWhatChanged(unittest.TestCase):
    """Two keys far apart; a key's record or the land under it changes: that key alone is computed again."""

    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.store = Store(os.path.join(self.tmp.name, "p.sqlite"))
        self.calls = []

    def tearDown(self):
        self.store.close()
        self.tmp.cleanup()

    def context(self, recs, fine, rims=None, homes=None):
        geos = {}
        for k, x in (("near", 0.0), ("far", 400.0)):
            geos[k] = sp.Geo(k, (x, 0.0), (x + 16.0, 0.0), (0.0, 1.0), -2.0, 2.0, {"wave": 9.0, "swell": 13.0, "phase": 0.0, "amp": 0.5})
        ground = sp.Ground(fine, 0, 10, 40, 20, 8)
        return types.SimpleNamespace(world={"rooms": {}}, ground=ground, geos=geos, by_key={k: {"key": k} for k in geos}, sides=recs,
                                     trimmed={}, taken={}, towered={}, village_ways={}, gate_yield=frozenset(), tower_gate=frozenset(), materials={},
                                     index={}, walls={}, openings={}, homes=homes or {}, rims=rims or {})

    def module(self):
        calls = self.calls

        def candidates(c, key, given=()):
            calls.append(key)
            look = sk.look_of(["p", 1.0, c.sides[key]["look"], [1.0, 1.0, 1.0]])
            sk.PROPS["test/" + key] = 0.5
            p = types.SimpleNamespace(mesh="kit:wall", tint=(look << 8) | 3)
            return {"stones": [p], "rec": c.sides[key], "given": list(given)}
        return types.SimpleNamespace(candidates=candidates)

    def run_memo(self, recs, fine, rims=None, homes=None):
        c, mod = self.context(recs, fine, rims, homes), self.module()
        memo = side_keys.Memo(self.store)
        memo.view(c)
        del self.calls[:]
        out = memo.first(c, sorted(c.geos), mod.candidates)
        return out, list(self.calls)

    def test_binary_kit_batches_rebuild_only_changed_tiles(self):
        rows = np.zeros(5, sp.RECORD)
        rows["mesh"] = [1, 1, 1, 2, 0]
        rows["rgb"][1] = [1, 2, 3]
        rows["edge"] = [1, 1, 1, 2, 3]
        rows["x"] = [0, 100, 65535, 32767, 0]
        rows["w"] = 400
        rows["h"] = 300
        rows["z"] = -250
        sizes = [(2., 3.), (4., 3.)]
        deep = np.array([2., 2., 2., .5, 0.])
        tiles = [[0, 0, 0, 3, 0, 0], [1, 0, 3, 1, 0, 0], [2, 0, 4, 1, 0, 0]]

        def run(changed):
            memo = side_keys.Memo(self.store)
            args = tiles, rows, deep, [""], 1, sizes, sp.TILE
            result = kit_batches.encode(*args, memo)
            self.assertEqual(result, kit_batches.encode(*args))
            self.assertEqual(int(memo.report["by_view"]["side_batches"].split()[0]), changed)
            return result

        cold = run(2)
        self.assertEqual(struct.unpack_from("<4s4I", cold), (b"KTB1", 3, 164, 220, 220))
        self.assertEqual(struct.unpack_from("<3I", cold, 20), (2, 0, 2))
        self.assertEqual(struct.unpack_from("<12f", cold, 32 + 48), (2, 0, 0, sp.TILE, 0, 1, 0, -2.5, 0, 0, 2, 0))
        self.assertEqual(run(0), cold)
        rows["edge"] += 1
        rows["rgb"][:, 0] += 1
        self.assertEqual(run(0), cold)
        rows["rgb"][1] = rows["rgb"][0]
        self.assertNotEqual(run(1), cold)
        rows["rgb"][1] = [2, 2, 3]
        self.assertEqual(run(1), cold)
        rows["yaw"][0] = 16384
        moved = run(1)
        self.assertNotEqual(moved, cold)
        self.assertEqual(moved[184:], cold[184:])
        sizes[1] = (5., 3.)
        resized = run(1)
        self.assertNotEqual(moved, resized)
        self.assertEqual(resized[:184], moved[:184])
        rows["mesh"][3] = 0
        self.assertEqual(len(run(0)), 184)
        rows["mesh"] = 0
        self.assertEqual(run(0), b"")
        rows["mesh"][3] = 2
        run(1)

    def test_reuse_and_recompute(self):
        fine = np.zeros((160, 320), np.float32)
        recs = {"near": {"look": "x"}, "far": {"look": "y"}}
        sk.LOOKS[:] = []
        cold, calls = self.run_memo(recs, fine)
        self.assertEqual(calls, ["far", "near"])
        cold_tints = {k: v["stones"][0].tint for k, v in cold.items()}
        sk.LOOKS[:] = []
        sk.PROPS.pop("test/near", None)
        again, calls = self.run_memo(recs, fine)
        self.assertEqual(calls, [])
        self.assertEqual(sk.PROPS.pop("test/near"), 0.5)
        sk.PROPS.pop("test/far", None)
        self.assertEqual({k: v["stones"][0].tint for k, v in again.items()}, cold_tints)
        sk.LOOKS[:] = []
        _, calls = self.run_memo({"near": {"look": "z"}, "far": {"look": "y"}}, fine)
        self.assertEqual(calls, ["near"])
        raised = fine.copy()
        raised[80:90, 200:210] += 1.0
        sk.LOOKS[:] = []
        _, calls = self.run_memo({"near": {"look": "z"}, "far": {"look": "y"}}, raised)
        self.assertEqual(calls, ["far"])

    def test_a_house_beside_a_side_lays_that_side_again(self):
        fine, recs = np.zeros((160, 320), np.float32), {"near": {"look": "x"}, "far": {"look": "y"}}
        self.run_memo(recs, fine)
        for house in ((0.0, 0.0, 1.0, 0.0, -3.25, 3.25, -0.6, 11.0), (0.0, 0.0, 1.0, 0.0, -3.0, 3.0, -0.6, 9.0)):
            self.assertEqual(self.run_memo(recs, fine, homes={"near": [house]})[1], ["near"])
            self.assertEqual(self.run_memo(recs, fine, homes={"near": [house]})[1], [])

    def test_moving_a_front_reuses_the_distant_side_and_frame_and_matches_cold_bytes(self):
        from contextlib import closing

        from bake.coarse_plan import plan_world
        from bake.side_pieces import side_compose, side_frames
        from tests import test_side_frames as fixture

        def packed(store, moved, computed):
            memo = side_keys.Memo(store)
            rooms = {rid: dict(fixture.fact("FIELD"), x=x, floor=10.0) for rid, x in (("a", 0), ("b", 25))}
            world = plan_world.make_world(rooms)
            world["plates"] = {}
            world["hand_sides"] = {(room, "north"): ("ruined_wall", "hand") for room in rooms}
            start = 30 if moved else 36
            world["building_laid"] = {("a", "n"): {(j, i) for i in range(16, 25) for j in range(start, start + 5)}}
            edges = [fixture.closed(room, "north") for room in rooms]
            doc = side_compose.compose(world, edges)
            ground = sp.Ground(np.full((64, 256), 10.0, np.float32), -2, 4, 32, 8, 8)
            result = sp.verify(sp.run(world, edges, doc, ground, memo=memo), world, edges, doc, ground)
            table, facts = fixture.way_frame(models=["s0r0:east"] if moved else ())
            other, extra = fixture.frame_table(n=1, storeys=(1,))
            table["frames"]["another"] = other["frames"][fixture.FRAME]
            table["edges"] += other["edges"]
            frames = side_frames.lay_frames(plan_world.make_world({**facts, **extra}), table, memo=memo)
            self.assertEqual((memo.report["computed_first"], memo.report["kept_first"]), (computed, len(rooms) - computed))
            self.assertEqual(int(memo.report["by_view"]["frame_storeys"].split()[0]), computed)
            return sp.encode(result, frames), store.reader().all_bytes(side_keys.K_FIRST), store.reader().all_bytes("frame_storeys:out")

        first = packed(self.store, False, 2)
        self.assertEqual(packed(self.store, False, 0), first)
        moved = packed(self.store, True, 1)
        self.assertNotEqual(first[0], moved[0])
        with closing(Store(os.path.join(self.tmp.name, "fresh.sqlite"))) as fresh:
            self.assertEqual(moved, packed(fresh, True, 2))

    def test_a_rims_floor_or_kind_asks_for_its_side_alone(self):
        fine, recs = np.zeros((160, 320), np.float32), {"near": {"look": "x"}, "far": {"look": "y"}}
        rim = {"room": "1", "side": "north", "sign": 1.0, "floor": 10.0, "kind": "crag", "middle": (0.0, 0.0)}
        self.run_memo(recs, fine, {"near": rim})
        self.assertEqual(self.run_memo(recs, fine, {"near": rim})[1], [])
        for changed in (dict(rim, floor=10.5), dict(rim, floor=10.5, kind="boulder_field")):
            self.assertEqual(self.run_memo(recs, fine, {"near": changed})[1], ["near"])

    def test_a_stopped_pass_keeps_the_keys_it_finished(self):
        fine = np.zeros((160, 320), np.float32)
        recs = {"near": {"look": "x"}, "far": {"look": "y"}}
        sk.LOOKS[:] = []
        c, mod = self.context(recs, fine), self.module()
        laid = mod.candidates

        def stops(c, key, given=()):
            if key == "near":
                raise RuntimeError("stopped")
            return laid(c, key, given)
        mod.candidates = stops
        memo = side_keys.Memo(self.store)
        memo.view(c)
        with self.assertRaises(RuntimeError):
            memo.first(c, sorted(c.geos), mod.candidates)
        self.assertEqual(self.calls, ["far"])
        sk.LOOKS[:] = []
        _, calls = self.run_memo(recs, fine)
        self.assertEqual(calls, ["near"])
        sk.PROPS.pop("test/near", None)
        sk.PROPS.pop("test/far", None)




class ModelSizes(unittest.TestCase):
    """A model file an earlier run read with another size now recomputes everything; a file first read now is no change."""

    def test_changed_size(self):
        with tempfile.TemporaryDirectory() as tmp:
            store = Store(os.path.join(tmp, "p.sqlite"))
            try:
                memo = side_keys.Memo(store)
                self.assertFalse(memo.models_changed())
                with store.tx() as tx:
                    tx.put_bytes(side_keys.K_MODELS, "size:res://no/such.glb", side_keys.pack(side_keys.canon([1.0, 2.0, 3.0])), side_keys.MODELS)
                retired = side_keys.Memo(store)
                self.assertTrue(retired.models_changed())
                retired.finish()
                self.assertFalse(side_keys.Memo(store).models_changed())
            finally:
                store.close()


if __name__ == "__main__":
    unittest.main()
