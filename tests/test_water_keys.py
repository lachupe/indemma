"""The water pass's identity rules (FEAT.517 water, bake/water_bake.py):

  - no hash seed: the water of one map is the same bytes under PYTHONHASHSEED 0 and 1 (water_joins.water_links() returns a sorted list;
    a river room's meander side comes from its two neighbours sorted by id), each seed a child process;
  - keys, not places: every reach carries a key made of rooms (roomed_key(), rapid_key(), course_key()); the dense number in water.json
    and water.bin is number_reaches()'s, by key, the one owner of numbers.

    python3 -m unittest tests.test_water_keys
"""
import hashlib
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
