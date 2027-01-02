"""Block B9 (FIX.444): the floor a room's words state is decided once, by the bake (bake/rooms/room_floors.py), and the game lays what the record
says. Rules on made-up rooms, and the old terrain-gated floor choice forbidden across src/ (ratchet 0).

    python3 -m unittest tests.test_room_floors
"""
import os
import re
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake.rooms import room_floors as RF  # noqa: E402

TABLES = {"FLOOR_KINDS": {"planks": 1, "earth": 2, "rushes": 3, "cobbles": 4, "tiles": 5, "marble": 6, "rock": 7, "sand": 8, "broken": 9, "gravel": 10}}
SHELL = ("natural", "rough", "finished")


def laid(floor, terrain, owner="land", hand=False, tables=TABLES):
    return RF.decide(RF.stated_floor({"floor": floor}, terrain, True), terrain, owner in SHELL, tables, hand)


class Decide(unittest.TestCase):
    def test_a_stated_floor_wins_on_every_terrain(self):
        for terrain in ("FIELD", "FOREST", "HILLS", "ROAD", "MOUNTAINS", "CITY", "INDOORS", "TUNNEL", "CAVERN"):
            for floor in ("flagstones", "cobbles", "planks", "marble", "tiles", "rushes", "broken"):
                self.assertEqual(laid(floor, terrain), (floor, "floor"), (floor, terrain))

    def test_earth_sand_and_rock_are_stated_only_where_they_were(self):
        self.assertEqual(laid("earth", "CITY"), ("earth", "floor"))
        self.assertEqual(laid("earth", "INDOORS"), ("earth", "floor"))
        self.assertEqual(laid("rock", "INDOORS"), ("rock", "floor"))
        self.assertEqual(laid("earth", "FIELD"), ("", ""))     # the terrain's paint says it already
        self.assertEqual(laid("rock", "FIELD"), ("", ""))

    def test_gravel_is_laid_as_sand_is(self):
        self.assertEqual(laid("gravel", "CITY"), ("gravel", "floor"))
        self.assertEqual(laid("gravel", "INDOORS"), ("gravel", "floor"))
        self.assertEqual(laid("gravel", "UNDERWATER"), ("gravel", "floor"))
        self.assertEqual(laid("gravel", "FIELD"), ("", ""))
        self.assertEqual(laid("gravel", "INDOORS", tables={"FLOOR_KINDS": {}}), ("", "no_texture"))

    def test_a_water_room_keeps_a_bed_of_gravel_or_sand_only(self):
        for terrain in ("WATER", "SHALLOW", "RAPIDS"):
            self.assertEqual(laid("gravel", terrain), ("gravel", "bed"), terrain)
            self.assertEqual(laid("sand", terrain), ("sand", "bed"), terrain)
            for floor in ("cobbles", "planks", "flagstones"):
                self.assertEqual(laid(floor, terrain), ("", "water"), (floor, terrain))
            for floor in ("earth", "rock"):
                self.assertEqual(laid(floor, terrain), ("", ""), (floor, terrain))
            self.assertEqual(laid("gravel", terrain, tables={"FLOOR_KINDS": {}}), ("", "water"), terrain)

    def test_every_floor_the_words_name_has_a_texture_or_is_carpet(self):
        sys.path.insert(0, os.path.join(ROOT, "tools"))
        import readings_materials as rm
        kinds = RF.game_tables()["FLOOR_KINDS"]
        missing = [f for f in rm.FLOORS if f != "carpet" and not RF.has_texture(f, {"FLOOR_KINDS": kinds})]
        self.assertEqual(missing, [])

    def test_readings_and_bake_share_one_water_bed_set(self):
        sys.path.insert(0, os.path.join(ROOT, "tools"))
        import readings_materials as rm
        self.assertEqual(rm.BED_GROUND, set(RF.BEDS))
        self.assertIs(rm.room_floors.BEDS, RF.BEDS)
        with open(os.path.join(ROOT, "tools", "readings_materials.py"), encoding="utf-8") as handle:
            text = handle.read()
        self.assertIn("BED_GROUND = set(room_floors.BEDS)", text)

    def test_the_shell_water_and_the_hand_are_left_alone(self):
        self.assertEqual(laid("planks", "CAVERN", "natural"), ("", "shell"))
        self.assertEqual(laid("planks", "TUNNEL", "finished"), ("", "shell"))
        self.assertEqual(laid("planks", "CAVERN", "built"), ("planks", "floor"))   # a built room in a cave is no shell's
        self.assertEqual(laid("cobbles", "SHALLOW"), ("", "water"))
        self.assertEqual(laid("planks", "UNDERWATER"), ("planks", "floor"))
        self.assertEqual(laid("cobbles", "CITY", hand=True), ("", "hand"))
        self.assertEqual(laid("cobbles", "FIELD", hand=True), ("cobbles", "floor"))    # a hand's `streets` is a street's

    def test_a_floor_with_no_texture_is_listed_never_invented(self):
        self.assertEqual(laid("carpet", "INDOORS"), ("", "no_texture"))
        self.assertEqual(laid("planks", "FIELD", tables={"FLOOR_KINDS": {}}), ("", "no_texture"))
        self.assertEqual(laid("flagstones", "FIELD", tables={"FLOOR_KINDS": {}}), ("flagstones", "floor"))   # the paving every plate has

    def test_no_words_no_record(self):
        self.assertEqual(RF.decide(RF.stated_floor({}, "FIELD", True), "FIELD", False, TABLES), ("", ""))

    def test_the_game_table_is_read_from_its_file(self):
        kinds = RF.game_tables()["FLOOR_KINDS"]
        self.assertTrue(all(RF.has_texture(f, {"FLOOR_KINDS": kinds}) for f in RF.BUILT))

    def test_whole_house_fallback_by_walls_and_kind(self):
        from tools.house_lab import whole_floors as WF
        plank = {"material": "plank", "lining": "plank"}
        plaster = {"material": "white_plaster", "lining": "plaster"}
        stone = {"material": "stone", "lining": "stone"}
        self.assertEqual(WF.whole_house_floor(plank, "Old Captain's Home", "INDOORS"), "planks")
        self.assertEqual(WF.whole_house_floor(plank, "A Large Dwelling", "INDOORS"), "planks")
        self.assertEqual(WF.whole_house_floor(plaster, "Cosy Smial", "INDOORS"), "planks")
        self.assertEqual(WF.whole_house_floor(plank, "Inside a Cosy Hut", "INDOORS"), "earth")
        self.assertEqual(WF.whole_house_floor(plank, "Inside the Barn", "INDOORS"), "earth")
        self.assertEqual(WF.whole_house_floor(plank, "A Simple Shed", "INDOORS"), "earth")
        self.assertEqual(WF.whole_house_floor(stone, "Low Stone Cabin", "INDOORS"), "flagstones")
        self.assertEqual(WF.whole_house_floor(plank, "A Town House", "CITY"), "")
        self.assertEqual(WF.whole_house_floor(None, "Old Captain's Home", "INDOORS"), "")

    def test_stated_floor_beats_whole_house_fallback(self):
        self.assertEqual(RF.floor_for({"floor": "rushes"}, "INDOORS", "earth"), "rushes")
        self.assertEqual(RF.floor_for({"floor": "rock"}, "INDOORS", "flagstones"), "rock")
        self.assertEqual(RF.floor_for({"floor": "planks"}, "INDOORS", "earth"), "planks")
        self.assertEqual(RF.floor_for({}, "INDOORS", "planks"), "planks")
        self.assertEqual(RF.floor_for({}, "INDOORS", ""), "")
        self.assertEqual(RF.floor_for({}, "CITY", "planks"), "")

    def test_stored_whole_floors_matches_rule(self):
        from tools.house_lab import whole_floors as WF
        self.assertEqual(RF.whole_house_floors(), WF.compute())


FORBIDDEN = {
    "a floor kind read off the terrain by the game (MaterialRule.floor_kind)": re.compile(r"MaterialRule\.floor_kind\(|static func floor_kind\("),
    "a floor chosen by terrain in dress_floor": re.compile(r"terrain == GroundEdges\.TYPES\[\"INDOORS\"\] or terrain == GroundEdges\.TYPES\[\"UNDERWATER\"\]"),
}
# the one place the game sets the shader's floor_kind: from the bake's record (dress_floor) or the area's street rule (dress_street)
KIND_SETTERS = {os.path.join("src", "runtime", "rooms", "room_materials.gd")}


class NoOldFloorChoice(unittest.TestCase):
    def test_the_game_chooses_no_floor_of_its_own(self):
        found = []
        for base, _dirs, files in os.walk(os.path.join(ROOT, "src")):
            for name in files:
                if not name.endswith((".gd", ".gdshader", ".gdshaderinc")):
                    continue
                path = os.path.join(base, name)
                rel = os.path.relpath(path, ROOT)
                with open(path, encoding="utf-8") as handle:
                    for number, line in enumerate(handle, 1):
                        for why, pattern in FORBIDDEN.items():
                            if pattern.search(line):
                                found.append("%s:%d %s" % (rel, number, why))
                        if 'set_shader_parameter("floor_kind"' in line and rel not in KIND_SETTERS:
                            found.append("%s:%d a floor kind set outside RoomMaterials (the bake's record is the one decider)" % (rel, number))
        self.assertEqual(found, [], "room_floors.json (bake/rooms/room_floors.py) decides the floor a room's words state")


if __name__ == "__main__":
    unittest.main()
