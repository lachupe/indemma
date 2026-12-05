"""The water pass's identity rules (FEAT.517 water, bake/water_bake.py):

  - no hash seed: the water of one map is the same bytes under PYTHONHASHSEED 0 and 1 (water_joins.water_links() returns a sorted list;
    a river room's meander side comes from its two neighbours sorted by id), each seed a child process;
  - keys, not places: every reach carries a key made of rooms (roomed_key(), rapid_key(), course_key()); the dense number in water.json
    and water.bin is number_reaches()'s, by key, the one owner of numbers.

    python3 -m unittest tests.test_water_keys
"""
import hashlib
import json
import os
import subprocess
import sys
import unittest

ROOT = os.path.join(os.path.dirname(__file__), "..")
sys.path.insert(0, ROOT)
from bake import water_bake as wb  # noqa: E402

CHILD = r"""
import hashlib, sys
sys.path.insert(0, sys.argv[1])
from bake import surface_bake as sb
from tests.test_water_keys import made_up
res = sb.build(made_up(), "quick", 1, lambda m: None)
d = hashlib.sha256()
d.update(res["fine"].tobytes())
d.update(res["water"]["runs"].tobytes())
d.update(repr(sorted((r["key"], r["level"]) for r in res["water"]["document"]["reaches"])).encode())
print(d.hexdigest())
"""


def room(i, x, y, terrain, f, exits=(), name="room"):
    return {"id": i, "x": x, "y": y, "terrain": terrain, "f": f, "exits": list(exits), "sides": "FFFF", "name": name}


def made_up():
    """A bent river of five rooms (two at one floor, then down in steps), a lake of four, land round them, a hand course."""
    from bake import surface_bake as sb
    box = {"west": 0, "east": 23, "south": 0, "north": 13}
    rooms = [room("1", 4, 5, "WATER", 30.0, [("east", ["2"], ["FLOW"])]),
             room("2", 5, 5, "WATER", 30.0, [("east", ["3"], ["FLOW"]), ("west", ["1"], [])]),
             room("3", 6, 5, "WATER", 27.5, [("north", ["16"], ["FLOW"]), ("west", ["2"], [])]),
             room("16", 6, 6, "WATER", 27.4, [("north", ["17"], ["FLOW"]), ("south", ["3"], [])]),
             room("17", 6, 7, "WATER", 26.0, [("south", ["16"], [])]),
             room("4", 4, 6, "FIELD", 33.0), room("5", 5, 6, "FIELD", 33.0), room("6", 7, 6, "FIELD", 31.0),
             room("7", 4, 4, "FIELD", 33.0), room("8", 5, 4, "FIELD", 33.0), room("9", 6, 4, "FIELD", 31.0),
             room("18", 5, 7, "FIELD", 30.0), room("19", 7, 7, "FIELD", 29.0), room("20", 7, 5, "FIELD", 31.0),
             room("10", 15, 5, "WATER", 20.0), room("11", 16, 5, "WATER", 20.0), room("12", 15, 6, "WATER", 20.0),
             room("13", 16, 6, "WATER", 20.0), room("14", 14, 5, "FIELD", 23.0), room("15", 17, 6, "FIELD", 23.0)]
    course = {"id": "T.1", "points": [(9.4, 8.0), (10.5, 8.0), (12.0, 8.0)], "width": 0.5}
    return sb.synthetic(box, rooms, land=32.0, rivers=[course])


class Keys(unittest.TestCase):
    def test_key_order_reads_numbers_as_numbers(self):
        self.assertEqual(sorted(["r10", "r9", "s1-2.0", "cT.1.0", "r100"], key=wb.key_order), ["cT.1.0", "r9", "r10", "r100", "s1-2.0"])

    def test_number_reaches_is_dense_and_by_key(self):
        self.assertEqual(wb.number_reaches(["s3-4.1", "r12", "r3", "s3-4.0"]), {"r3": 1, "r12": 2, "s3-4.0": 3, "s3-4.1": 4})

    def test_keys(self):
        self.assertEqual(wb.roomed_key(["12", "9", "100"]), "r9")
        self.assertEqual(wb.rapid_key("3", "b17", 2), "s3-b17.2")
        self.assertEqual(wb.course_key("GB.5", 0), "cGB.5.0")


class MadeUpKeys(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        from bake import surface_bake as sb
        cls.doc = sb.build(made_up(), "quick", 1, lambda m: None)["water"]["document"]

    def test_every_reach_has_a_unique_key(self):
        keys = [r["key"] for r in self.doc["reaches"]]
        self.assertEqual(len(keys), len(set(keys)))
        self.assertIn("r1", keys, "the river's two rooms at one floor: their reach is keyed by its lowest room")
        self.assertIn("r10", keys, "the lake keyed by its lowest room")

    def test_numbers_are_number_reaches(self):
        """The dense ids are number_reaches()'s over the keys: no list position leaks into water.json."""
        number = wb.number_reaches(r["key"] for r in self.doc["reaches"])
        self.assertEqual([r["id"] for r in self.doc["reaches"]], [number[r["key"]] for r in self.doc["reaches"]])
        self.assertEqual(sorted(number.values()), list(range(1, len(number) + 1)))
        for rid, n in self.doc["rooms"].items():
            self.assertIn(rid, self.doc["reaches"][n - 1].get("rooms", []))


class NoHashSeed(unittest.TestCase):
    def test_same_bytes_under_two_seeds(self):
        out = []
        for seed in ("0", "1"):
            env = dict(os.environ, PYTHONHASHSEED=seed)
            res = subprocess.run([sys.executable, "-c", CHILD, os.path.abspath(ROOT)], env=env, capture_output=True, text=True, cwd=ROOT,
                                 timeout=600)
            self.assertEqual(res.returncode, 0, res.stderr[-2000:])
            out.append(res.stdout.strip().splitlines()[-1])
        self.assertEqual(out[0], out[1], "the water under PYTHONHASHSEED 0 and 1")


if __name__ == "__main__":
    unittest.main()


class WindowPieces(unittest.TestCase):
    """bake/water_pieces.py: a window whose inputs hash the same is read back; incremental == cold by bytes; the change log names the
    reaches whose records changed."""

    def run_with(self, store, rooms_edit=None):
        from bake import surface_bake as sb
        orig = wb.water_reaches
        seen = {}

        def wrapped(C, h, say=print, pieces=None):
            from bake.surface_pieces import Pieces
            own = Pieces(store)
            out = orig(C, h, say, pieces=own)
            seen["solved"] = len(C.solved_water)
            seen["windows"] = len(out["windows"])
            seen["lines"] = out["change_log"]
            own.done()
            return out
        wb.water_reaches = wrapped
        try:
            inputs = made_up()
            if rooms_edit:
                rooms_edit(inputs)
            res = sb.build(inputs, "quick", 1, lambda m: None)
        finally:
            wb.water_reaches = orig
        return res, seen

    def digest(self, res):
        d = hashlib.sha256()
        d.update(res["fine"].tobytes())
        d.update(res["water"]["runs"].tobytes())
        d.update(json.dumps(res["water"]["document"], default=str).encode())      # (key order too: the bytes the bake writes)
        return d.hexdigest()

    def test_read_back_and_incremental_equals_cold(self):
        import tempfile
        from bake.store import Store

        def lower(inputs):           # the river's last room lowered: its reach's level moves
            for s in inputs["specs"]:
                if str(s["id"]) == "17":
                    s["f"] -= 0.5
            if "17" in inputs.get("info", {}):
                inputs["info"]["17"] = dict(inputs["info"]["17"], floor=inputs["info"]["17"]["floor"] - 0.5)
        with tempfile.TemporaryDirectory() as tmp:
            a = Store(os.path.join(tmp, "a.sqlite"))
            cold, s1 = self.run_with(a)
            self.assertEqual(s1["solved"], s1["windows"], "a new store: every window solved")
            again, s2 = self.run_with(a)
            self.assertEqual(s2["solved"], 0, "the same inputs: every window read back")
            self.assertEqual(self.digest(again), self.digest(cold))
            self.assertEqual(s2["lines"], [])
            inc, s3 = self.run_with(a, lower)
            b = Store(os.path.join(tmp, "b.sqlite"))
            cold2, _ = self.run_with(b, lower)
            self.assertEqual(self.digest(inc), self.digest(cold2), "incremental == cold after an edit")
            self.assertTrue(any("r17" in ln or "r16" in ln for ln in s3["lines"]), s3["lines"])
            a.close()
            b.close()


class FlipCensus(unittest.TestCase):
    """The flip census as a rule (FABLE-WATER.md P3): a room's floor moved one grid step (1/1024) changes no reach whose every rule's
    slack exceeds the step; a reach that does change names a near tie in its slacks."""

    def test_one_grid_step_flips_only_near_ties(self):
        from bake import surface_bake as sb
        from bake.water_joins import water_links
        C = sb.constraints(made_up(), 1, lambda m: None, "surface")
        rooms = wb.water_rooms(C)
        floor = {i: float(C.plate_by_id[i]["f"]) for i in rooms}
        links, _, _ = water_links(rooms, C.bridges)
        banks = wb.bank_floors(rooms, wb.land_beside(C.rooms, rooms))

        def run(fl):
            R, of = wb.room_reaches(rooms, fl, links, set(), [], banks, None, None, set())
            wb.reach_slacks(R, of, rooms, fl, links, set(), [], banks, None, set())
            return {r["key"]: r for r in R}
        base = run(floor)
        self.assertIn("same_level", base["r1"]["slack"], "a river reach records its SAME_LEVEL slack")
        self.assertTrue(base["r1"]["cause"], "and the cause of its level")
        step = 1.0 / 1024
        for i in sorted(rooms, key=int):
            for sign in (-1, 1):
                fl = dict(floor)
                fl[i] += sign * step
                moved = run(fl)
                for key, r in base.items():
                    m = moved.get(key)
                    same = m is not None and m["rooms"] == r["rooms"] and abs(m["level"] - r["level"]) <= 2 * step
                    if not same:
                        self.assertLessEqual(min(r["slack"].values(), default=0.0), 2 * step,
                                             "reach %s changed under one step on %s with no near tie: %s" % (key, i, r["slack"]))


class LineFieldParts(unittest.TestCase):
    """water_bake.LineField: a window's field from the samples that reach it equals the whole map's field over that window."""

    def test_window_equals_whole(self):
        import numpy as np
        from bake import surface_bake as sb
        C = sb.constraints(made_up(), 1, lambda m: None, "surface")
        h = np.zeros((C.rows, C.columns), np.float32)
        P = wb.plan(C, h, lambda m: None)
        whole = wb.LineField(P["seeds"], C.columns, C.rows, whole=True)
        part = wb.LineField(P["seeds"], C.columns, C.rows, whole=False)
        for win in ((0, C.rows, 0, C.columns), (10, 60, 20, 90), (30, 31, 40, 80)):
            a, b = whole.window(win), part.window(win)
            for x, y in zip(a, b):
                self.assertTrue(np.array_equal(x, y), win)
        self.assertGreater(len(whole.window((0, C.rows, 0, C.columns))[0]), 0)


class DeadBand(unittest.TestCase):
    """water_bake.DEAD_BAND (a trial, off by default): within THRESHOLD + DEVIATION_MARGIN of a rule's limit a fixed rule decides."""

    def setUp(self):
        self.was = wb.DEAD_BAND

    def tearDown(self):
        wb.DEAD_BAND = self.was

    def test_off_is_the_plain_rule(self):
        wb.DEAD_BAND = None
        self.assertTrue(wb._at_most(0.3, 0.3, ("5",)))
        self.assertFalse(wb._at_most(0.3001, 0.3, ("4",)))

    def test_key_decides_inside_the_band_only(self):
        from bake.solver import DEVIATION_MARGIN, THRESHOLD
        band = THRESHOLD + DEVIATION_MARGIN
        wb.DEAD_BAND = "key"
        for v in (0.3 - band * 0.9, 0.3, 0.3 + band * 0.9):
            self.assertEqual(wb._at_most(v, 0.3, ("4", "9")), True, "lowest room 4: even, the rule holds")
            self.assertEqual(wb._at_most(v, 0.3, ("5", "8")), False, "lowest room 5: odd, it does not")
        self.assertTrue(wb._at_most(0.3 - 2 * band, 0.3, ("5",)), "outside the band the plain rule")
        self.assertFalse(wb._at_most(0.3 + 2 * band, 0.3, ("4",)))
        wb.DEAD_BAND = "under"
        self.assertTrue(wb._at_most(0.3 + band * 0.9, 0.3, ("5",)))
