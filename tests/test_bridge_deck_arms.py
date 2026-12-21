"""FIX.752: the deck rooms with a dry way across their span, which DeckArms (src/runtime/rooms/deck_arms.gd) gives an arm, on the shipped world.

    python3 -m unittest tests.test_bridge_deck_arms
"""
# reads: world
import glob
import gzip
import json
import os
import re
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
WORLD = os.environ.get("MUME_WORLD_FINE") or os.path.join(ROOT, "data", "world")
SIDES = ("west", "north", "east", "south")
ARMED = {"257": "west", "3474": "north", "11312": "east", "11316": "north", "13368": "north south", "20238": "north", "21792": "west",
         "34325": "west east", "37442": "north", "37894": "north", "37896": "north", "106515": "south", "113480": "east", "113484": "east",
         "118836": "east", "122083": "east"}
WET_ONLY = {"3080", "7619", "11530", "13847", "14893", "21966", "37568", "96230", "102783"}
DEATHTRAP_ONLY = {"752", "34275"}
CURVED = {"5110"}
OWN_LANDINGS = {"11526"}


def source(name):
    with open(os.path.join(ROOT, "src", "runtime", "rooms", name), encoding="utf-8") as handle:
        return handle.read()


def text_table(name, code):
    return dict(re.findall(r'"([^"]+)"\s*:\s*"([^"]+)"', re.search(r"const %s: Dictionary = \{(.*?)\}" % name, code, re.S).group(1)))


class Census(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        path = os.path.join(WORLD, "rooms.json.gz")
        if not os.path.exists(path):
            raise unittest.SkipTest("no rooms.json.gz")
        with gzip.open(path, "rt", encoding="utf-8") as handle:
            cls.rooms = json.load(handle)["rooms"]
        with open(os.path.join(WORLD, "heights.json"), encoding="utf-8") as handle:
            cls.fixed = json.load(handle)["fixed"]
        with open(os.path.join(ROOT, "data", "props", "bridges.json"), encoding="utf-8") as handle:
            cls.catalogue = {str(row["map_id"]): row for row in json.load(handle)["rooms"].values()}
        cls.terrain = {}
        for path in glob.glob(os.path.join(ROOT, "data", "map", "rooms", "*.txt")):
            with open(path, encoding="utf-8") as handle:
                for block in re.finditer(r"^id (\S+)\n(?:(?!room ).*\n)*?terrain (\S+)", handle.read(), re.M):
                    cls.terrain[block.group(1)] = block.group(2)
        code = source("deck_arms.gd")
        with open(os.path.join(ROOT, "data", "vocab", "terrain_kinds.json"), encoding="utf-8") as handle:
            cls.wet = set(json.load(handle)[re.search(r'const WET: String = "(\w+)"', code).group(1)])
        cls.looks = text_table("MODEL_LOOKS", code)

    def across(self, rid):
        room = self.rooms[rid]
        adds = [str(p) for p in room["look"].get("add", [])]
        decks = [p for p in adds if re.split("[:@]", p)[0] in ("bridge", "drawbridge", "bridge_cross")]
        found = (room.get("sides") or {}).get("found")
        if not decks or re.split("[:@]", decks[0])[0] != "bridge" or room.get("waterfront_deck") or not found:
            return []
        ways = [side for side in range(4) if found[side]["targets"]]
        pinned = decks[0].partition("@")[2]
        if not pinned and len(ways) == 2 and (ways[0] - ways[1]) % 2:
            return []
        span = SIDES.index(pinned) % 2 if pinned else 0 if sum(1 for s in ways if s % 2 == 0) * 2 >= len(ways) else 1
        return [(side, [t for t in found[side]["targets"] if t != rid]) for side in ways if side % 2 != span]

    def dry(self, rid):
        return not self.rooms[rid].get("deathtrap") and self.terrain[rid] not in self.wet

    def level(self, rid):
        row = self.catalogue.get(rid, {})
        model = str(row.get("model", row.get("built_model", "")))
        arched = row.get("kind") == "stone_arch" and row.get("role") == "span"
        return not (self.fixed.get(rid) or {}).get("arch") and (not model or (model in self.looks and not arched))

    def test_the_rooms_with_an_arm_are_those_with_a_dry_way_across(self):
        armed = {}
        for rid in self.rooms:
            sides = [SIDES[side] for side, targets in self.across(rid) if any(self.dry(t) for t in targets)]
            if self.rooms[rid].get("bridge") and sides and self.level(rid):
                armed[rid] = " ".join(sides)
        self.assertEqual(armed, ARMED)

    def test_the_other_rooms_with_a_way_across_are_named_with_their_reason(self):
        left = {"wet": set(), "deathtrap": set(), "level": set()}
        for rid in self.rooms:
            across = [t for _side, targets in self.across(rid) for t in targets]
            if not self.rooms[rid].get("bridge") or not across or rid in ARMED:
                continue
            if any(self.dry(t) for t in across):
                left["level"].add(rid)
            else:
                left["deathtrap" if any(self.rooms[t].get("deathtrap") for t in across) else "wet"].add(rid)
        self.assertEqual(left["wet"], WET_ONLY)
        self.assertEqual(left["deathtrap"], DEATHTRAP_ONLY)
        self.assertEqual(left["level"], CURVED | OWN_LANDINGS)

    def test_no_room_is_named_in_the_rule(self):
        for name in ("deck_arms.gd", "prop_slots.gd"):
            for rid in sorted(set(ARMED) | WET_ONLY | DEATHTRAP_ONLY | CURVED | OWN_LANDINGS):
                self.assertNotRegex(source(name), r'"%s"|"mume:' % rid)


if __name__ == "__main__":
    unittest.main()
