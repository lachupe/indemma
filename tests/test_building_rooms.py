"""A building's rooms (fact building.rooms, FIX.768): side_small.building_of() is the one owner. A building is the rooms one model instance
stands over, rooms joined by a way (MapBuildings.key_of()'s cluster); a kit wall under a building model is shown from its own building's rooms
(the header's `inside_only`). A party wall shows from both houses, every other wall of a house from its own rooms only; a wall with no exit
never joins two houses. Rule tests on synthetic edges, and a check of the baked header (MUME_WORLD_FINE, else data/world): no `inside_only`
list holds a room of a building none of its own side's rooms belongs to (a
room no building model stands over is nobody's building).

    python3 -m unittest tests.test_building_rooms
"""
import gzip
import json
import os
import struct
import unittest

from bake import side_frames as sf
from bake import side_small as sm

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def way(a, b, dir_a="east", dir_b="west"):
    return {"a": a, "b": b, "dir_a": dir_a, "dir_b": dir_b, "exit_a": True, "exit_b": True, "key": "%s:%s|%s:%s" % (a, dir_a, b, dir_b)}


def wall(a, b, dir_a="east", dir_b="west"):
    return {"a": a, "b": b, "dir_a": dir_a, "dir_b": dir_b, "key": "%s:%s|%s:%s" % (a, dir_a, b, dir_b)}


class Rule(unittest.TestCase):
    def test_two_houses_beside_each_other_are_two_buildings(self):
        # 110566 / 110630: two house models side by side, a party wall (no exit) between them, each entered from the street
        over = {"inn": "building", "home": "building"}
        edges = [wall("inn", "home"), way("street", "inn", "north", "south"), way("street", "home", "north", "south")]
        of = sm.building_of(over, edges)
        self.assertNotEqual(of["inn"], of["home"])
        inside = {"inn:north|": ["inn"], "home:north|": ["home"], "inn:east|home:west": ["home", "inn"]}
        whole = sm.whole_buildings(inside, of)
        self.assertEqual(whole["inn:east|home:west"], ["home", "inn"])      # the party wall shows from both houses
        self.assertEqual(whole["inn:north|"], ["inn"])                      # the other walls from their own house only
        self.assertEqual(whole["home:north|"], ["home"])

    def test_a_list_naming_two_houses_joins_nothing_else(self):
        over = {"a": "building", "b": "building", "a2": "building"}
        of = sm.building_of(over, [way("a", "a2"), wall("a", "b", "north", "south")])
        whole = sm.whole_buildings({"a:north|b:south": ["a", "b"], "a2:east|": ["a2"], "b:east|": ["b"]}, of)
        self.assertEqual(whole["a:north|b:south"], ["a", "a2", "b"])
        self.assertEqual(whole["a2:east|"], ["a", "a2"])
        self.assertEqual(whole["b:east|"], ["b"])

    def test_one_model_over_three_rooms_stays_one_building(self):
        over = {"1": "building", "2": "building", "3": "building"}
        of = sm.building_of(over, [way("1", "2"), way("2", "3", "north", "south")])
        self.assertEqual(set(of.values()), {"1"})        # keyed by its lowest room (MapBuildings.register())
        whole = sm.whole_buildings({"3:west|": ["3"]}, of)
        self.assertEqual(whole["3:west|"], ["1", "2", "3"])

    def test_a_storey_up_a_stair_joins_its_building(self):
        edges = [way("hall", "loft", "up", "down")]
        over = sm.model_rooms({"building_models": {"hall": "h.glb", "loft": "h.glb"}}, edges)
        self.assertEqual(over["loft"], "storey")
        of = sm.building_of(over, edges)
        self.assertEqual(of["hall"], of["loft"])

    def test_a_room_no_building_model_stands_over_stays_itself(self):
        of = sm.building_of({"hut": "building", "gate": "portal"}, [way("hut", "gate")])
        self.assertEqual(of, {"hut": "hut"})
        self.assertEqual(sm.whole_buildings({"gate:north|": ["gate"], "hut:west|gate:east": ["gate", "hut"]}, of),
                         {"gate:north|": ["gate"], "hut:west|gate:east": ["gate", "hut"]})

    def test_the_header_joins_nothing_across_the_parts(self):
        # each part's lists are whole already (the whole table's buildings); the header only gathers them
        parts = [("", 0, {"inside": {"a:north|": ["a", "c"], "a:east|b:west": ["a", "b", "c"]}}), ("", 1, {"inside": {"c:north|": ["a", "c"]}})]
        got = sf.inside_only(parts, {"a:north|", "c:north|", "a:east|b:west"})
        self.assertEqual(got, {"a:east|b:west": ["a", "b", "c"], "a:north|": ["a", "c"], "c:north|": ["a", "c"]})


def baked(folder):
    """(the header of folder's side_pieces.bin, its edge table) or None."""
    path, table = os.path.join(folder, "side_pieces.bin"), os.path.join(folder, "edges.json.gz")
    if not os.path.exists(path) or not os.path.exists(table):
        return None
    with open(path, "rb") as handle:
        raw = handle.read()
    if raw[:1] == b"Z":
        from compression import zstd
        raw = zstd.decompress(raw[1:])
    elif raw[:1] == b"D":
        import zlib
        raw = zlib.decompress(raw[1:])
    with gzip.open(table, "rt", encoding="utf-8") as handle:
        doc = json.load(handle)
    return json.loads(raw[8:8 + struct.unpack_from("<I", raw, 4)[0]]), doc


class Shipped(unittest.TestCase):
    def test_no_inside_only_list_reaches_into_another_building(self):
        found = baked(os.environ.get("MUME_WORLD_FINE") or os.path.join(ROOT, "data", "world"))
        if found is None:
            self.skipTest("no side_pieces.bin or edges.json.gz")
        header, doc = found
        of = sm.table_buildings(doc)
        rooms_of = {}
        for room, owner in of.items():
            rooms_of.setdefault(owner, set()).add(room)
        bad = []
        for key, rooms in sorted((header.get("inside_only") or {}).items()):
            ids = {of[h.split(":")[0]] for h in key.split("|") if h.split(":")[0] in of}       # the buildings of the side's own rooms
            other = sorted(r for r in rooms if r in of and ids and of[r] not in ids)
            if other:
                bad.append((key, other[:4]))
        self.assertEqual(bad, [], "%d inside_only lists reach into another building: %s" % (len(bad), bad[:8]))


if __name__ == "__main__":
    unittest.main()
