"""Checks tools/readings_ways.py (the ways readings as a layer over a Pandora layout): on made-up rooms, a move in
Pandora's numbers is applied as a difference to where the layer stands the room; a room Pandora does not place takes
the client's numbers, one it is given a place for the layout's shift; the later of two fixes stands; a room stays on
its storey while its floor is within two storeys of it, else goes to a storey whose cell is free; a slope's room
never leaves its storey; every line carries the reviewer's sentence. And the shipped layer: every room of it is in the
Pandora layer, its floor within the schema's limit, and the tool makes the file again byte for byte.

    python3 -m unittest tests.test_readings_ways
"""
import json
import os
import subprocess
import sys
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, "tools"))
import readings_ways as rw  # noqa: E402

LAYER = os.path.join(ROOT, "data", "overlays", "readings_ways.json")


def room(x, y, storey, elevation=None):
    entry = {"position": {"at": [x, y, storey], "frame": "patch:x", "origin": "pandora", "evidence": "pandora:test"}}
    if elevation is not None:
        entry["elevation"] = elevation
    return entry


def made_up():
    return {"rooms": {"a": room(10.0, 5.0, 0), "b": room(11.0, 5.0, 0, 2.3), "c": room(12.0, 5.0, 3), "d": room(10.0, 5.0, -2),
                      "e": room(20.0, 5.0, 0), "f": room(21.0, 5.0, 0)}}


def fix(item, room_key, **move):
    return {"item": item, "from": "a", "exit": "up", "to": room_key, "fix": "Move it.", "note": "",
            "moves": [dict(room=room_key, name=room_key.upper(), **move)]}


REVIEW = [{"item": "U1", "from": "a", "to": "b", "exit": "up", "sentence": "The text is plain: \"a stair climbs\".", "verdict": "text_plain_map_wrong", "fix": ""}]


class Layer(unittest.TestCase):
    def lay(self, fixes, slopes=None):
        return rw.layer(fixes, REVIEW, made_up(), {}, shift=(-100.0, -50.0, 98.0), slopes=slopes)

    def test_a_move_is_a_difference_and_keeps_the_storey_within_two_storeys(self):
        rooms, changes, problems, notes, _ = self.lay([fix("U1", "b", pandora_from=[300.0, 70.0, -97], pandora_to=[301.0, 70.5, -94])])
        self.assertEqual(problems, [])
        self.assertEqual(rooms["b"]["position"]["at"], [12.0, 5.5, 0])
        self.assertAlmostEqual(rooms["b"]["elevation"], 2.3 + 3 * 2.3)
        self.assertEqual(rooms["b"]["position"]["was"], [11.0, 5.0, 0])
        self.assertEqual((rooms["b"]["position"]["origin"], rooms["b"]["position"]["frame"]), ("reading", "patch:x"))
        self.assertIn("a stair climbs", rooms["b"]["position"]["evidence"])
        self.assertIn("pandora:test", rooms["b"]["position"]["evidence"])

    def test_past_two_storeys_the_room_goes_to_a_storey_whose_cell_is_free(self):
        # a lowered by 4 half-storeys under its own: storey -2 holds d in that cell, so it is written a storey off it
        rooms, _, _, notes, _ = self.lay([fix("U1", "a", pandora_from=[0, 0, 0], pandora_to=[0, 0, -10])])
        self.assertEqual(rooms["a"]["position"]["at"][2], -5)
        self.assertEqual(rooms["a"]["elevation"], None)
        rooms, _, _, notes, _ = self.lay([fix("U1", "a", pandora_from=[0, 0, 0], pandora_to=[0, 0, -5])])
        self.assertEqual(rooms["a"]["position"]["at"][2], -3)       # -2 is d's: the storey of its height is taken
        self.assertAlmostEqual(rooms["a"]["elevation"], 2.3)
        self.assertEqual(notes, [])

    def test_the_clients_numbers_a_place_given_anew_and_the_later_fix(self):
        fixes = [fix("U1", "e", pandora_from=None, pandora_to=None, client_from=[20, 5, 0], client_to=[25.0, 6.0, 4.0]),
                 fix("U2", "f", pandora_from=None, pandora_to=[130.0, 60.0, -96]),
                 fix("U3", "c", pandora_from=[0, 0, 0], pandora_to=[1, 0, 0]), fix("U4", "c", pandora_from=[0, 0, 0], pandora_to=[2, 0, 0])]
        rooms, changes, problems, _, _ = self.lay(fixes)
        self.assertEqual(problems, [])
        self.assertEqual(rooms["e"]["position"]["at"], [25.0, 6.0, 0])
        self.assertAlmostEqual(rooms["e"]["elevation"], 9.2)
        self.assertEqual(rooms["f"]["position"]["at"], [30.0, 10.0, 0])
        self.assertAlmostEqual(rooms["f"]["elevation"], 4.6)
        self.assertEqual(rooms["c"]["position"]["at"][0], 14.0)       # the later fix stands: 12 + 2, not 12 + 1 + 2
        self.assertEqual(changes["c"]["items"], ["U3", "U4"])

    def test_a_room_the_layer_does_not_place_is_a_problem(self):
        _, _, problems, _, _ = self.lay([fix("U1", "zz", pandora_from=[0, 0, 0], pandora_to=[0, 0, 2])])
        self.assertEqual(len(problems), 1)

    def test_a_slopes_room_stays_on_its_storey_and_its_floor_is_held(self):
        slopes = lambda rooms, changes: ({"e": {"h": 3.0, "run": "S1", "kind": "flat", "quote": "rising steadily", "was": 0.0},  # noqa: E731
                                          "f": {"h": 7.0, "run": "S1", "kind": "flat", "quote": "rising steadily", "was": 0.0}}, [], {})
        rooms, changes, _, _, _ = self.lay([], slopes)
        self.assertEqual((rooms["e"]["position"]["at"], rooms["f"]["position"]["at"]), ([20.0, 5.0, 0], [21.0, 5.0, 0]))
        self.assertAlmostEqual(rooms["e"]["elevation"], 6.9)
        self.assertAlmostEqual(rooms["f"]["elevation"], 9.2)
        self.assertAlmostEqual(changes["f"]["held"], 6.9)
        self.assertIn("slope S1", rooms["f"]["position"]["evidence"])


class Shipped(unittest.TestCase):
    def test_a_derived_move_says_so_takes_its_storey_and_must_keep_a_whole_way(self):
        entries = [{"item": "D-X", "replaces": ["U1"], "by": "a worker", "moves": [
            {"room": "e", "name": "E", "to": [12.0, 6.0, 8], "storey": 3, "sentence": "Raise it.", "laid": "north of c"}]}]
        got, problems = rw.derived(entries, made_up()["rooms"])
        self.assertEqual(problems, [])
        rooms, changes, problems, notes, _ = rw.layer([], REVIEW, made_up(), {}, groups=got)
        self.assertEqual(rooms["e"]["position"]["at"], [12.0, 6.0, 3])
        self.assertAlmostEqual(rooms["e"]["elevation"], 2 * 2.3)
        self.assertIn("DERIVED D-X", rooms["e"]["position"]["evidence"])
        self.assertIn("not the reader's own move", rooms["e"]["position"]["evidence"])
        self.assertIn("Raise it.", rooms["e"]["position"]["evidence"])
        # north of c on c's storey: whole by a way north from c, not by a way east, and not from another storey
        self.assertEqual(rw.lonely(["e"], changes, made_up()["rooms"], {"c": {"north": "e"}}), [])
        self.assertEqual(rw.lonely(["e"], changes, made_up()["rooms"], {"c": {"east": "e"}}), ["e"])
        self.assertEqual(rw.lonely(["e"], changes, made_up()["rooms"], {"a": {"north": "e"}}), ["e"])
        # a derived move into a cell another room holds on that storey is said
        got, _ = rw.derived([{"item": "D-Y", "replaces": [], "moves": [
            {"room": "e", "name": "E", "to": [12.0, 5.0, 6], "storey": 3, "sentence": "s", "laid": "l"}]}], made_up()["rooms"])
        _, _, _, notes, _ = rw.layer([], REVIEW, made_up(), {}, groups=got)
        self.assertEqual(len(notes), 1)

    def test_the_layer_names_rooms_of_the_pandora_layer_within_the_schemas_limits(self):
        with open(LAYER, encoding="utf-8") as handle:
            layer = json.load(handle)
        with open(os.path.join(ROOT, "data", "overlays", "pandora.json"), encoding="utf-8") as handle:
            pandora = json.load(handle)["rooms"]
        self.assertGreater(len(layer["rooms"]), 0)
        for key, entry in layer["rooms"].items():
            self.assertIn(key, pandora)
            self.assertEqual(set(entry), {"position", "elevation"})
            self.assertEqual(entry["position"]["origin"], "reading")
            self.assertEqual(entry["position"].get("frame"), pandora[key]["position"].get("frame"))
            self.assertLessEqual(abs(entry["elevation"] or 0.0), 9.2 + 1e-6)
            self.assertTrue(entry["position"]["evidence"].startswith("readings:moria-ways: "))

    def test_the_tool_makes_the_shipped_layer_again(self):
        try:
            import world_bake
            map_path = world_bake.default_map()
        except Exception:                                    # noqa: BLE001
            map_path = ""
        if not map_path or not os.path.exists(map_path):
            self.skipTest("needs the map")
        with tempfile.TemporaryDirectory() as folder:
            out = os.path.join(folder, "layer.json")
            done = subprocess.run([sys.executable, os.path.join(ROOT, "tools", "readings_ways.py"), "--map=" + map_path, "--out=" + out],
                                  capture_output=True, text=True)
            self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
            with open(out, "rb") as a, open(LAYER, "rb") as b:
                self.assertEqual(a.read(), b.read())


if __name__ == "__main__":
    unittest.main()
