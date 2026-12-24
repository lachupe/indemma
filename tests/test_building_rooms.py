"""A building's rooms (FIX.768; fact house.front, FIX.934 slice 3): side_small.building_of() reads the edge table's house records
(EdgeTable.house_records(): MapBuildings.key_of()'s building, the rooms one model instance stands over), never a grouping of its own; a kit
wall under a building model is shown from its own building's rooms
(the header's `inside_only`). Two models sharing a side are one building (their walls show and their models come off together,
MapRoof.holds()); a house's walls never show from a room of a building it shares no side with. Rule tests on synthetic edges, and a check of the baked header (MUME_WORLD_FINE, else data/world): no `inside_only`
list holds a room of a building none of its own side's rooms belongs to (a
room no building model stands over is nobody's building).

    python3 -m unittest tests.test_building_rooms
"""
# reads: world
import gzip
import json
import os
import struct
import unittest

from bake.side_pieces import side_frames as sf
from bake.side_pieces import side_small as sm

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def way(a, b, dir_a="east", dir_b="west"):
    return {"a": a, "b": b, "dir_a": dir_a, "dir_b": dir_b, "exit_a": True, "exit_b": True, "key": "%s:%s|%s:%s" % (a, dir_a, b, dir_b)}


def wall(a, b, dir_a="east", dir_b="west"):
    return {"a": a, "b": b, "dir_a": dir_a, "dir_b": dir_b, "key": "%s:%s|%s:%s" % (a, dir_a, b, dir_b)}


def house(*rooms):
    return {"rooms": list(rooms), "model": "h.glb"}


class Rule(unittest.TestCase):
    def test_two_houses_beside_each_other_are_two_buildings(self):
        of = sm.building_of([house("home"), house("inn")])
        self.assertNotEqual(of["inn"], of["home"])
        inside = {"inn:north|": ["inn"], "home:north|": ["home"], "inn:east|home:west": ["home", "inn"]}
        whole = sm.whole_buildings(inside, of)
        self.assertEqual(whole["inn:east|home:west"], ["home", "inn"])
        self.assertEqual(whole["inn:north|"], ["inn"])
        self.assertEqual(whole["home:north|"], ["home"])

    def test_a_list_naming_two_houses_joins_nothing_else(self):
        of = sm.building_of([house("a", "a2"), house("b")])
        whole = sm.whole_buildings({"a:north|b:south": ["a", "b"], "a2:east|": ["a2"], "b:east|": ["b"]}, of)
        self.assertEqual(whole["a:north|b:south"], ["a", "a2", "b"])
        self.assertEqual(whole["a2:east|"], ["a", "a2"])
        self.assertEqual(whole["b:east|"], ["b"])

    def test_one_model_over_three_rooms_stays_one_building(self):
        of = sm.building_of([house("1", "2", "3")])
        self.assertEqual(set(of.values()), {"1"})
        whole = sm.whole_buildings({"3:west|": ["3"]}, of)
        self.assertEqual(whole["3:west|"], ["1", "2", "3"])

    def test_a_room_no_house_stands_over_stays_itself(self):
        of = sm.building_of([house("hut")])
        self.assertEqual(of, {"hut": "hut"})
        self.assertEqual(sm.whole_buildings({"gate:north|": ["gate"], "hut:west|gate:east": ["gate", "hut"]}, of),
                         {"gate:north|": ["gate"], "hut:west|gate:east": ["gate", "hut"]})

    def test_two_models_sharing_a_side_are_drawn_together(self):
        of = sm.table_buildings({"houses": [house("home"), house("inn", "inn2")], "edges": [wall("inn", "home")]})
        self.assertEqual(len(set(of.values())), 1)
        whole = sm.whole_buildings({"inn:north|": ["inn"], "home:north|": ["home"], "inn:east|home:west": ["home", "inn"]}, of)
        self.assertEqual({tuple(rooms) for rooms in whole.values()}, {("home", "inn", "inn2")})

    def test_the_table_reads_its_houses(self):
        self.assertEqual(sm.table_buildings({"houses": [house("7", "9")], "edges": []}), {"7": "7", "9": "7"})
        self.assertEqual(sm.table_buildings({"edges": []}), {})

    def test_the_header_joins_nothing_across_the_parts(self):
        parts = [("", 0, {"inside": {"a:north|": ["a", "c"], "a:east|b:west": ["a", "b", "c"]}, "pieces": {"a:north|": [1], "a:east|b:west": [1]}}),
                 ("", 1, {"inside": {"c:north|": ["a", "c"]}, "pieces": {"c:north|": [1]}})]
        got = sf.inside_only(parts)
        self.assertEqual(got, {"a:east|b:west": ["a", "b", "c"], "a:north|": ["a", "c"], "c:north|": ["a", "c"]})

    def test_the_pass_that_lays_a_wall_says_where_it_is_seen(self):
        judged = {"street:north|hall:south": ["hall"], "door:west|hall:east": ["door", "hall"]}
        land = {"inside": dict(judged, **{"hut:north|": ["hut"]}), "pieces": {"hut:north|": [1], "door:west|hall:east": []}}
        frame = {"inside": {"door:west|hall:east": ["door", "hall"]}, "pieces": {"street:north|hall:south": [1], "door:west|hall:east": [1]}}
        self.assertEqual(sf.inside_only([("", 0, land), ("space:town", 0, frame)]), {"door:west|hall:east": ["door", "hall"], "hut:north|": ["hut"]})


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
