"""The layout port's layers 1-3 (bake/layout_py: map_catalogue, overlay_load, space_rules_load, layout_found, rule_settings) on made-up
fixtures: each rule as the GDScript states it. The whole map's proof is tools/layout_port_compare.py against the B3 dump."""
import json
import os
import sys
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)

from bake.layout_py import layout_found, map_catalogue, overlay_load, space_rules_load, space_schema
from bake.layout_py.godot_values import Vector2, Vector3i, var_to_str

ROOMS = """room mume:501
id 1
name A Bridge
coord 3 -2 0
terrain ROAD
exit east
  to 2
  exitflag DOOR

room mm:2
id 2
name Shed
coord 4 -2 0
terrain INDOORS
exit west
  to 1
  exitflag NO_EXIT
"""
MARKERS = """marker
  type TEXT
  class MOB
  pos1 310 -190 0
  text a goat
"""


def seed(folder):
    os.makedirs(os.path.join(folder, "rooms"))
    for name, text in (("map.txt", "type mmapper2xml\nversion 1.0.0\n"), ("markers.txt", MARKERS), ("rooms/000.txt", ROOMS)):
        with open(os.path.join(folder, name), "w", encoding="utf-8") as handle:
            handle.write(text)


class MapCatalogue(unittest.TestCase):
    def setUp(self):
        self.dir = tempfile.TemporaryDirectory()
        seed(os.path.join(self.dir.name, "map"))
        self.catalogue = map_catalogue.Catalogue(self.dir.name)
        self.catalogue.load_map(os.path.join(self.dir.name, "map"))

    def tearDown(self):
        self.dir.cleanup()

    def test_a_room_is_the_seed_room_in_the_catalogue_shape(self):
        room = self.catalogue.rooms["1"]
        self.assertEqual(list(room), ["room_id", "server_id", "name", "attributes", "fields", "exits", "map_position_enu"])
        self.assertEqual(room["server_id"], "501")
        self.assertEqual(room["attributes"], {"id": "1", "server_id": "501", "name": "A Bridge"})
        self.assertEqual(room["exits"]["east"]["flags"], ["DOOR", "EXIT"])
        self.assertEqual(self.catalogue.rooms["2"]["exits"]["west"]["flags"], [])
        self.assertEqual(self.catalogue.cells[Vector3i(3, -2, 0)], ["1"])
        self.assertEqual(self.catalogue.server_ids, {"501": "1"})

    def test_a_mob_mark_goes_to_the_nearest_room_within_reach(self):
        self.assertEqual(dict(self.catalogue.mob_marks), {"1": ["a goat"]})

    def test_only_rooms_without_a_server_id_are_fingerprinted(self):
        self.assertEqual(self.catalogue.fingerprint_census["rooms"], 1)
        self.assertEqual(list(self.catalogue.keys), ["2"])

    def test_an_mm_key_binds_only_on_a_map_of_its_lineage(self):
        self.assertEqual(self.catalogue.lineage_state, "unchecked")
        self.assertEqual(self.catalogue.room_of_key("mm:2"), "")
        self.assertEqual(self.catalogue.room_of_key("mm:2", own=True), "2")
        self.assertEqual(self.catalogue.room_of_key("mume:501"), "1")


class Overlay(unittest.TestCase):
    def test_a_v3_space_is_read_as_v4(self):
        candidate = {"spaces": {"old": {"anchor": {"room": "7", "side": "north", "to": "8"}, "display": "legendhome", "name": "x",
                                        "footprint": {"size": [32.0, 16.0]}}}, "rooms": {}}
        space_schema.translate_ids(candidate, {"old": "space:new"})
        said = []
        space_schema.spaces_from_v3(candidate, said)
        self.assertEqual(candidate["spaces"], {"space:new": {"display": "instance", "name": "x", "front": "7 north",
                                                             "portals": {"7 north": {"look": "door", "size": [2.0, 1.0]}}, "into": "8"}})

    def test_layers_lay_rooms_over_field_by_field_and_keyed_fields_key_by_key(self):
        target = overlay_load.empty()
        overlay_load.layer(target, {"rooms": {"1": {"note": "a", "boundaries": {"north": "wall"}}}})
        overlay_load.layer(target, {"rooms": {"1": {"boundaries": {"east": "door"}, "note": "b"}}})
        self.assertEqual(target["rooms"]["1"], {"note": "b", "boundaries": {"north": "wall", "east": "door"}})

    def test_layer_preserves_a_local_position_merges_portals_and_owns_its_values(self):
        target = overlay_load.empty()
        first = {"local": {"space": "hall", "at": [1, 2]}, "size": {"in": "local"},
                 "portals": {"1 up": {"size": [1, 2], "at": [2, 4]}}}
        second = {"local": {"space": "hall"}, "portals": {"1 up": {"at": [5, 6]}}}
        for entry in (first, second):
            overlay_load.layer(target, {"rooms": {"1": entry}})
        room = target["rooms"]["1"]
        self.assertEqual(room["local"], first["local"])
        self.assertEqual(room["portals"]["1 up"], {"size": [1, 2], "at": [5, 6]})
        room["portals"]["1 up"]["at"][0] = 9
        self.assertEqual(second["portals"]["1 up"]["at"], [5, 6])
        overlay_load.layer(target, {"rooms": {"1": {"local": {"space": "yard"}}}})
        self.assertNotIn("size", target["rooms"]["1"])
        self.assertIn("size", first)

    def test_provenance_notes_each_layer_that_names_an_entry(self):
        index_of, paths = {}, []
        overlay_load.note_layer(index_of, paths, "b", 2, {"rooms": {"1": {}}})
        self.assertEqual(paths, ["", "", "b"])
        self.assertEqual(index_of, {"rooms": {"1": [2]}})

    def test_the_props_layer_drops_rooms_with_no_baked_props_and_nothing_else(self):
        rooms = {"mume:1": {"baked_props": []}, "mume:2": {"baked_props": [{"prop": "well"}]}}
        props = overlay_load.read_file(overlay_load.props_candidate(rooms), "store:props_room", {}, [], True)
        self.assertEqual(sorted(props["rooms"]), ["mume:2"])
        other = overlay_load.read_file(overlay_load.props_candidate(rooms), "res://data/overlays/x.json", {}, [])
        self.assertEqual(sorted(other["rooms"]), ["mume:1", "mume:2"])

    def test_non_default_res_layer_binds_mm_keys_as_own(self):
        with tempfile.TemporaryDirectory() as tmp:
            seed(os.path.join(tmp, "map"))
            catalogue = map_catalogue.Catalogue(tmp)
            catalogue.load_map(os.path.join(tmp, "map"))
            os.makedirs(os.path.join(tmp, "data", "overlays"), exist_ok=True)
            os.makedirs(os.path.join(tmp, "tests"), exist_ok=True)
            with open(os.path.join(tmp, "data", "overlays", "space_ids.json"), "w", encoding="utf-8") as handle:
                json.dump({"ids": {}}, handle)
            layer_doc = {"schema": 4, "world": "mume", "rooms": {"mm:2": {"note": "from-layer"}}}
            with open(os.path.join(tmp, "data", "overlays", "regions.json"), "w", encoding="utf-8") as handle:
                json.dump(layer_doc, handle)
            with open(os.path.join(tmp, "tests", "own_layer.json"), "w", encoding="utf-8") as handle:
                json.dump(layer_doc, handle)
            shipped_ov = overlay_load.load_files(catalogue, tmp, layers=["res://data/overlays/regions.json"])
            self.assertNotIn("2", shipped_ov.props["data"]["rooms"])
            self.assertIn("mm:2", shipped_ov.props["data"]["rooms"])
            own_ov = overlay_load.load_files(catalogue, tmp, layers=["res://tests/own_layer.json"])
            self.assertEqual(own_ov.props["data"]["rooms"].get("2"), {"note": "from-layer"})
            own_ov.props["data"]["rooms"]["2"]["note"] = "local"
            self.assertEqual(own_ov.props["base"]["rooms"]["2"]["note"], "from-layer")


class SpaceRules(unittest.TestCase):
    FOUND = {"found": {"rules": "r"}, "spaces": {
        "space:b": {"rooms": ["9", "3"], "depth": 1.0, "flags": ["odd"], "notes": ["n", "odd: why"], "rule": "cave", "front": "3 north",
                    "icon": "cave"},
        "space:a": {"rooms": ["5", "77"], "depth": 1.0, "rule": "house", "front": ""},
        "space:c": {"rooms": ["4"], "depth": 0.0, "rule": "tower"},
        "space:gone": {"rooms": ["404"], "rule": "keep"}}}

    def test_stored_spaces_stand_by_depth_then_first_own_room_then_id(self):
        rooms = {str(n): {} for n in (3, 4, 5, 9, 77)}
        rules = space_rules_load.from_found(self.FOUND, rooms, None)
        entries = rules.props["entries"]
        self.assertEqual(list(entries), ["space:c", "space:b", "space:a"])
        self.assertEqual(entries["space:b"]["members"], ["3", "9"])
        self.assertEqual(entries["space:b"]["flags"], [{"kind": "odd", "reason": "why"}])
        self.assertEqual(entries["space:b"]["notes"], ["n"])
        self.assertEqual(rules.props["dropped"][0]["reason"], "none of its stored rooms is in this map")
        self.assertEqual(rules.props["census"]["found"], {"cave cave": 1, "house hidden": 1, "tower hidden": 1})

    def test_the_stated_fingerprint_reads_sky_environment_building_and_region(self):
        one = space_rules_load.fingerprint_of({"rooms": {"1": {"sky": "open", "note": "x"}}})
        self.assertEqual(one, space_rules_load.fingerprint_of({"rooms": {"1": {"sky": "open"}}}))
        self.assertNotEqual(one, space_rules_load.fingerprint_of({"rooms": {"1": {"sky": "roofed"}}}))


class Found(unittest.TestCase):
    class Rooms:
        def __init__(self, rooms):
            self.rooms, self.server_ids = rooms, {}

        def room_of_key(self, key):
            return key[3:] if key.startswith("mm:") and key[3:] in self.rooms else ""

    def test_detached_moves_sort_by_anchor_way_start_and_step(self):
        rooms = {"1": {"exits": {"north": {"outgoing": ["2", "3"]}}}, "2": {}, "3": {}}
        found = {"found": {"steps": "1-5"}, "rooms": {
            "3": {"position": {"rule": "L-4", "at": [1.0, 2.0, 0.0], "was": [0.0, 0.0, 0.0]},
                  "found": {"move": {"anchor": "mm:1", "start": "mm:3", "way": "north", "how": "h", "n": 0.0}}},
            "2": {"position": {"rule": "L-4", "at": [5.0, 2.0, 0.0], "was": [0.0, 0.0, 0.0]},
                  "found": {"move": {"anchor": "mm:1", "start": "mm:2", "way": "north", "how": "h", "n": 0.0}}}}}
        moves = layout_found.stored_moves(self.Rooms(rooms), found, "stored")
        self.assertEqual([move[0] for move in moves["detached"]], ["2", "3"])
        self.assertEqual(moves["detached"][0][1], Vector3i(5, 2, 0))
        self.assertEqual(layout_found.stored_moves(self.Rooms(rooms), found, "computed")["state"], "computed")
        found["found"]["steps"] = "1-4"
        self.assertEqual(layout_found.stored_moves(self.Rooms(rooms), found, "stored")["state"], "computed")

    def test_a_hand_position_gathers_place_size_scale_and_exit_spots(self):
        data = {"rooms": {"1": {"local": {"space": "s"}, "scale": 2.0, "place": {"exit:north": {"at": [0.5, 0.1]}}}}}
        self.assertEqual(layout_found.room_positions(data), {"1": {"local": {"space": "s"}, "scale": 2.0,
                                                                   "exits_at": {"north": Vector2(0.5, 0.10000000149011612)}}})


class GodotText(unittest.TestCase):
    def test_var_to_str_of_settings_values(self):
        self.assertEqual(var_to_str([1.0, 2.0 / 3.0], "Array[float]"), "Array[float]([1.0, 0.6666666666666666])")
        self.assertEqual(var_to_str(["a\\b", 'q"'], "Array[String]"), 'Array[String](["a\\\\b", "q\\""])')
        self.assertEqual(var_to_str(10), "10")


if __name__ == "__main__":
    unittest.main()
