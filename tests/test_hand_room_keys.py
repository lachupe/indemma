"""Every room a hand layer names is a room of the map (FIX.832 slice a, Fable H2 contract test 1).

A hand line keyed by a room the map has not is read by nobody: the stage that would apply it finds no room and goes on, and no
receipt says so (25 `elevation` lines of data/overlays/layout_hand.json were keyed by `fp:` fingerprints no room has, stale copies of
tools/place_by_hand/bree_hill_1129.json's first write; deleted 2026-12-03, the spec's 178 rows held in the rooms' live lines). A rule,
not map state: whatever the layers hold, each overlay key (`mume:`, `mm:<MMapper id>`, bake/shared/keys.py overlay_keys(), resolved by
keys.resolver(); an old form by content or by the map file's hash names nothing) and each bare MMapper id in a room field names a
room of the current map. The overlay check of
FIX.915: a key that names no room fails here (and is a warning in the game's load, MapCatalogue.room_of_key()).
"""
import json
import os
import re
import unittest

from bake.inputs import hand_layers
from bake.shared import hand_layer_files
from bake.shared import keys, paths
from bake.inputs import room_reading as rr

KEY = re.compile(r"^(mume:\d+|fp:[0-9a-f]{12}|mm:\d+|local:[0-9a-f]{64}:\d+)$")
DIGITS = re.compile(r"^\d+$")
ROOM_FIELDS = ("room", "rooms", "upper", "lower", "from", "to", "across", "other")
EXTRA = ("sides_hand.json", "rock_hand.json", "frame_sides_hand.json")        # hand layers outside bake/inputs/hand_layers.py LAYERS


def layer_paths():
    """Every hand layer file: bake/inputs/hand_layers.py's LAYERS (by their folders) and the side and rock layers."""
    out = [hand_layer_files.path_of(name) for name in hand_layer_files.LAYERS]
    out += [os.path.join(hand_layer_files.OVERLAYS, name) for name in EXTRA]
    return [p for p in out if os.path.exists(p)]


def named_rooms(data):
    """(overlay keys, bare MMapper ids) a hand layer names: a key anywhere (as a dict key or a value), an id as a dict key of digits or
    the value of a room field."""
    found_keys, found_ids = [], []

    def walk(node, field=""):
        if isinstance(node, dict):
            for key, value in node.items():
                if KEY.match(key):
                    found_keys.append(key)
                elif DIGITS.match(key):
                    found_ids.append(key)
                walk(value, key)
        elif isinstance(node, list):
            for value in node:
                walk(value, field)
        elif isinstance(node, str) and KEY.match(node):
            found_keys.append(node)
        elif field in ROOM_FIELDS and isinstance(node, (str, int)) and not isinstance(node, bool) and DIGITS.match(str(node)):
            found_ids.append(str(node))

    walk(data)
    return found_keys, found_ids


class HandRoomKeys(unittest.TestCase):

    @classmethod
    def setUpClass(cls):
        path = paths.map_path()
        if not os.path.exists(path):
            raise unittest.SkipTest("no map at %s (tools/store.sh pull)" % path)
        mm = rr.load(path)
        cls.ids = {str(i) for i in mm}
        cls.resolve = staticmethod(keys.resolver(mm))

    def test_every_room_a_hand_layer_names_is_a_room_of_the_map(self):
        dead = []
        for path in layer_paths():
            with open(path, encoding="utf-8") as handle:
                found_keys, found_ids = named_rooms(json.load(handle))
            name = os.path.basename(path)
            dead += ["%s: key %s" % (name, k) for k in sorted(set(found_keys)) if self.resolve(k) is None]
            dead += ["%s: room %s" % (name, i) for i in sorted(set(found_ids) - self.ids)]
        self.assertEqual(dead, [], "hand lines naming no room of the map: re-key them (tools/map_rekey.py) or answer them by hand")

    def test_the_scan_sees_both_forms(self):
        found_keys, found_ids = named_rooms({"rooms": {"mume:12": {"elevation": 1.0}, "fp:0123456789ab": {}},
                                             "statements": [{"rooms": ["15269", 15266]}], "7": {"x": "mm:9"},
                                             "count": 3})
        self.assertEqual(sorted(found_keys), ["fp:0123456789ab", "mm:9", "mume:12"])
        self.assertEqual(sorted(found_ids), ["15266", "15269", "7"])


if __name__ == "__main__":
    unittest.main()
