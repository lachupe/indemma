"""The planes tiles' records and their fold into the documents (bake/planes/tile_documents.py, BAKE.108): a record is made of the tile's result alone, the
documents come out of the records in the tiles' order, and where two tiles say something of one room the later one is weighed against what stands.

    python3 -m unittest tests.test_tile_documents
"""
import copy
import json
import unittest

import numpy as np

from bake.planes import tile_documents
from tests import plane_tiles_sample as sample

NO_SEA = np.zeros((1, 1), bool)
SHAPE = (64, 64)


def record(**parts):
    return {"reaches": [], "steps": [], "rooms": [], "rocks": [], "banks": {}, **parts}


def reach(level, *rooms, by_the_sea=False):
    return {"reach": {"level": level, "kind": "river", "rooms": list(rooms)}, "points": 3, "bbox": [0, 0, 2, 0], "rooms": [[rid, 0.0, 0.0, by_the_sea] for rid in rooms]}


def step(upper, lower, points):
    return {"upper": upper, "lower": lower, "drop": 1.0, "lip": points, "foot": points}


def documents():
    heights = {"rooms": {rid: {"floor": 1.0, "sides": "FFFF", "core": [2, 6, 2, 6], "inset": [1, 1, 1, 1]} for rid in "123"}, "fixed": {}}
    surface = {"plates": {rid: {"c": [0, 0], "f": 1.0} for rid in "12"}}
    water = {"reaches": [{"id": 1, "level": 0.0, "kind": "sea", "sea": True, "rooms": ["1"]}], "rooms": {"1": 1}, "steps": [step(1, 1, [[40, 40]]), step(1, 1, [[3, 3]])]}
    return heights, surface, water


def folded(records, cores=((0, 16, 0, 16),)):
    docs = documents()
    counts = tile_documents.fold(records, cores, SHAPE, *docs)
    return (*docs, counts)


class Fold(unittest.TestCase):
    def test_reaches_steps_and_rooms_are_numbered_in_the_tiles_order(self):
        _heights, _surface, water, counts = folded([record(reaches=[reach(5.0, "2"), reach(4.0)], steps=[step(1, 2, [[1, 1]])]), record(reaches=[reach(3.0, "3")])])
        self.assertEqual([(r["id"], r["level"]) for r in water["reaches"]], [(1, 0.0), (2, 5.0), (3, 4.0), (4, 3.0)])
        self.assertEqual(water["rooms"], {"1": 1, "2": 2, "3": 4})
        self.assertEqual([(s["upper"], s["lower"]) for s in water["steps"]], [(1, 1), (2, 3)])
        self.assertEqual([(c["reaches_added"], c["steps_added"]) for c in counts], [(2, 1), (1, 0)])

    def test_the_surfaces_steps_go_where_a_tile_is_laid_and_only_there(self):
        for cores, kept in ((((0, 16, 0, 16),), [[40, 40]]), (((32, 48, 32, 48),), [[3, 3]]), ((), [[40, 40], [3, 3]])):
            _h, _s, water, _c = folded([record() for _ in cores], cores)
            self.assertEqual([s["lip"][0] for s in water["steps"]], kept)

    def test_a_room_by_the_sea_keeps_its_reach_and_a_reach_at_the_seas_level_is_the_seas(self):
        _h, _s, water, _c = folded([record(reaches=[reach(0.01, "1", "3", by_the_sea=True), reach(2.0, "1")])])
        self.assertEqual(water["rooms"], {"1": 3, "3": 2})
        self.assertEqual([bool(r.get("sea")) for r in water["reaches"]], [True, True, False])

    def test_a_gentler_side_gives_way_to_a_cliff_unless_an_exit_walks_over_it(self):
        def side(letter, walks):
            return record(rooms=[["1", {"letters": {"n": [letter, walks]}}]])
        for said, want, changed in (([("C", False), ("S", False)], "C", [1, 0]), ([("C", False), ("S", True)], "S", [1, 1]), ([("S", False), ("F", False)], "F", [1, 1])):
            heights, _s, _w, counts = folded([side(*one) for one in said])
            self.assertIn(want, heights["rooms"]["1"]["sides"])
            self.assertEqual(heights["rooms"]["1"]["sides"].count("F"), 4 if want == "F" else 3)
            self.assertEqual([c["sides_changed"] for c in counts], changed)

    def test_a_plate_moves_with_its_core_but_not_a_plate_of_water(self):
        plate = {"c": [9, 9], "rim": [1.0], "middle": [9, 9], "f": 7.0, "tilt": [0.1, 0.0]}
        said = record(rooms=[["1", {"floor": 6.0, "tilt": [0.0, 0.0], "core": [3, 5, 3, 5], "plate": plate}]], rocks=["1", "77"])
        heights, surface, _w, counts = folded([said])
        self.assertEqual(heights["rooms"]["1"], {"floor": 6.0, "sides": "FFFF", "core": [3, 5, 3, 5], "inset": [2, 2, 2, 2]})
        self.assertEqual(surface["plates"]["1"], {**plate, "class": "rock"})
        self.assertEqual((counts[0]["floors"], counts[0]["cores"]), (1, 1))
        docs = documents()
        docs[1]["plates"]["1"]["water"] = 3.0
        tile_documents.fold([said], ((0, 16, 0, 16),), SHAPE, *docs)
        self.assertEqual(docs[1]["plates"]["1"]["c"], [0, 0])

    def test_a_bridge_and_the_banks(self):
        heights, surface, _w, _c = folded([record(rooms=[["2", {"deck": 8.5}], ["9", {"deck": 2.0}]], banks={"3": {"n": "cut"}}), record(banks={"1": {"s": "bar"}})])
        self.assertEqual(heights["fixed"], {"2": {"kind": "bridge", "floor": 8.5}, "9": {"kind": "bridge", "floor": 2.0}})
        self.assertEqual(surface["plates"]["2"]["f"], 8.5)
        self.assertEqual(json.dumps(surface["borders"]), '{"banks": {"3": {"n": "cut"}, "1": {"s": "bar"}}}')

    def test_a_record_the_documents_cannot_take_raises_before_it_is_laid(self):
        docs = documents()
        stood = json.dumps(docs)
        good = record(reaches=[reach(5.0, "2")], rooms=[["1", {"floor": 6.0, "tilt": [0.0, 0.0]}]], banks={"3": {"n": "cut"}})
        tile_documents.try_record(good, *docs)
        self.assertEqual(json.dumps(docs), stood)
        with self.assertRaises(KeyError):
            tile_documents.try_record(record(rooms=[["1", {"letters": {"n": ["X", False]}}]]), docs[0] | {"rooms": {"1": {"sides": "CCCC"}}}, *docs[1:])


class Record(unittest.TestCase):
    CELLS = (0, 15, 16, 31)

    def result(self):
        res = sample.blank(self.CELLS)
        game, (j0, _j1, i0, _i1) = res["game"], res["win"]
        for n, (rid, x, y, look) in enumerate((("1", 5, 20, "natural"), ("2", 6, 20, "natural"), ("3", 9, 20, "bridge"), ("4", 17, 20, "natural"), ("5", 12, 24, "water"))):
            game["rooms"][rid] = {**{k: v for k, v in sample.record(rid, {"x": x, "y": y}).items() if k in ("rect", "cx", "cy", "exits", "kind")}}
            c0, c2 = (x - sample.BOX["west"]) * 8 + 2, (sample.BOX["north"] - y) * 8 + 2
            game["owner"][c2 - j0:c2 + 4 - j0, c0 - i0:c0 + 4 - i0] = n
            game["core_box"][rid] = (c0, c0 + 4, c2, c2 + 4)
            game["oid"][n] = rid
            game["planes"][rid] = (np.float64(4.0 + n), 0.1, 0.0)
            game["klass"][rid] = look
            game["win_ids"].append(rid)
        game["reg_ids"] = ["1", "2", "3", "5"]
        game["held"] = ["2"]
        game["side_kinds"] = [{"a": "1", "b": "2", "side": "e", "kind": "walk", "drop": 1.0}, {"a": "2", "b": "3", "side": "e", "kind": "face", "drop": 5.0, "angle": 84.0}]
        game["water"]["_reaches"].append({"level": 3.0, "kind": "river", "points": 0, "rooms": ["5", "4"], "bbox": []})
        return res

    def test_it_says_each_thing_of_the_rooms_it_may_say_it_of(self):
        res = self.result()
        stood = copy.deepcopy(res)
        label = np.zeros(res["land"].shape, int)
        label[70:72, 50:53] = 1
        got = tile_documents.record_of(res, label, sample.BOX, NO_SEA, 2)
        self.assertEqual(json.dumps(got), json.dumps(json.loads(json.dumps(got))))
        said = dict(got["rooms"])
        self.assertEqual(list(said), ["1", "2", "3", "4", "5"])
        self.assertEqual({rid: sorted(one) for rid, one in said.items()}, {"1": ["core", "floor", "letters", "plate", "tilt"], "2": ["core", "letters", "plate"], "3": ["deck"],
                                                                            "4": ["floor", "tilt"], "5": ["core", "floor", "tilt"]})
        self.assertEqual((said["1"]["letters"], said["2"]["letters"]), ({"e": ["S", True]}, {"w": ["S", True], "e": ["C", False]}))
        self.assertAlmostEqual(said["1"]["plate"]["f"], 4.0 + 0.1 * (said["1"]["plate"]["c"][0] - 5.0) * 16.0, places=3)
        one, = got["reaches"]
        self.assertEqual((one["points"], one["bbox"], [row[0] for row in one["rooms"]]),
                         (6, [50 + res["win"][2], 70 + res["win"][0], 52 + res["win"][2], 71 + res["win"][0]], ["5"]))
        self.assertEqual({k: v for k, v in res["game"].items() if k not in ("owner", "water")}, {k: v for k, v in stood["game"].items() if k not in ("owner", "water")})


if __name__ == "__main__":
    unittest.main()
