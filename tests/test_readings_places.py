"""Checks tools/readings_places.py (the place readings' accepted lines as the generated layer
data/overlays/readings_places.json; archive: tasks/place-readings/APPLY-2026-10-08.md (git tag docs-archive-2026-10-21)): what it refuses to write, and the
shipped layer against the accept list, the stored readings and the hand layers.

    python3 -m unittest tests/test_readings_places.py
"""
import json
import os
import sys
import unittest

ROOT = os.path.join(os.path.dirname(__file__), "..")
sys.path.insert(0, os.path.join(ROOT, "tools"))
sys.path.insert(0, ROOT)
import readings_places as rp  # noqa: E402
from bake.shared import paths as store_paths  # noqa: E402

READING = {"prompt": "pr-1", "rooms": [
    {"key": "k:hut", "name": "Hut", "setting": "indoors", "made": "built", "level": 0, "basis": "stated", "quote": "under the thatched roof"},
    {"key": "k:cellar", "name": "Cellar", "setting": "under_rock", "made": "built", "level": -1, "basis": "implied", "quote": "this damp cellar"},
    {"key": "k:yard", "name": "Yard", "setting": "outdoor_level", "made": "natural", "level": 0, "basis": "context", "quote": "terrain:FIELD"},
    {"key": "k:lake", "name": "Lake", "setting": "under_rock", "made": "natural", "level": -1, "basis": "stated", "quote": "the domed cave"},
    {"key": "k:mine", "name": "Mine", "setting": "under_rock", "made": "hewn", "level": -1, "basis": "context", "quote": "near:Lake"}]}


def plan(rows, hand=None, skies=None, held=None, stone=None, materials=None):
    return rp.plan(rows, {"farm": READING}, hand or {}, skies or {}, held or {}, stone, materials)


class Plan(unittest.TestCase):
    def test_a_row_writes_the_readings_sky_with_its_provenance(self):
        rooms, refused = plan([{"place": "farm", "key": "k:cellar", "batch": "T", "with": {"building": True}}])
        self.assertEqual(refused, [])
        self.assertEqual(rooms["k:cellar"]["sky"], "underground")
        self.assertIs(rooms["k:cellar"]["building"], True)
        for part in ("farm", "pr-1", "batch T", "implied", '"this damp cellar"'):
            self.assertIn(part, rooms["k:cellar"]["note"])

    def test_context_is_never_written(self):
        rooms, refused = plan([{"place": "farm", "key": "k:yard"}])
        self.assertEqual(rooms, {})
        self.assertIn("basis is context", refused[0])

    def test_a_hand_and_a_held_room_keep_what_they_have(self):
        row = [{"place": "farm", "key": "k:hut"}]
        self.assertIn("a hand states", plan(row, hand={"k:hut": "readings.json sky open"})[1][0])
        self.assertIn("SKY_HELD", plan(row, held={"k:hut": "why"})[1][0])

    def test_the_single_room_layer_is_overridden_only_by_name(self):
        row = {"place": "farm", "key": "k:hut"}
        skies = {"k:hut": {"sky": "open"}}
        self.assertIn("over_skies", plan([row], skies=skies)[1][0])
        self.assertEqual(plan([dict(row, over_skies=True)], skies=skies)[0]["k:hut"]["sky"], "roofed")
        self.assertEqual(plan([row], skies={"k:hut": {"sky": "roofed"}})[1], [])

    def test_a_masonry_row_writes_the_stone_and_no_sky(self):
        rooms, refused = plan([{"place": "farm", "key": "k:lake", "batch": "M1", "line": "masonry"},
                               {"place": "farm", "key": "k:cellar", "batch": "M1", "line": "masonry"}])
        self.assertEqual(refused, [])
        self.assertEqual(rooms["k:lake"]["masonry"], "natural")
        self.assertEqual(rooms["k:cellar"]["masonry"], "worked")
        self.assertNotIn("sky", rooms["k:lake"])
        for part in ("farm", "batch M1", "under_rock, natural", '"the domed cave"', "walls natural"):
            self.assertIn(part, rooms["k:lake"]["note"])

    def test_a_masonry_row_is_refused_above_ground_on_context_and_against_a_hand(self):
        row = {"place": "farm", "key": "k:lake", "line": "masonry"}
        self.assertIn("under rock", plan([dict(row, key="k:hut")])[1][0])
        self.assertIn("basis is context", plan([dict(row, key="k:mine")])[1][0])
        self.assertIn("a hand states", plan([row], stone={"k:lake": "pandora.json masonry worked"})[1][0])
        self.assertIn("no `with`", plan([dict(row, **{"with": {"building": True}})])[1][0])
        self.assertIn("`line` is one of", plan([dict(row, line="storey")])[1][0])

    def test_the_single_room_materials_are_overridden_only_by_name(self):
        row = {"place": "farm", "key": "k:lake", "line": "masonry"}
        for materials in ({"walls": "hewn_rock"}, {"family": "worked"}, {"culture": "dwarven"}):
            self.assertIn("over_materials", plan([row], materials={"k:lake": {"materials": materials}})[1][0], materials)
        for materials in ({"walls": "living_rock"}, {"culture": "orcish"}, {"state": "ruined", "floor": "earth"}, {"walls": "timber"}):
            self.assertEqual(plan([row], materials={"k:lake": {"materials": materials}})[1], [], materials)
        rooms, refused = plan([dict(row, over_materials=True)], materials={"k:lake": {"materials": {"walls": "brick"}}})
        self.assertEqual((rooms["k:lake"]["masonry"], refused), ("natural", []))

    def test_a_sky_row_and_a_masonry_row_of_one_room_make_one_entry(self):
        rows = [{"place": "farm", "key": "k:lake", "batch": "M1", "line": "masonry"}, {"place": "farm", "key": "k:lake", "batch": "A1"}]
        for order in (rows, rows[::-1]):
            rooms, refused = plan(order)
            self.assertEqual(refused, [])
            self.assertEqual((rooms["k:lake"]["sky"], rooms["k:lake"]["masonry"]), ("underground", "natural"))
            self.assertRegex(rooms["k:lake"]["note"], r"batch A1\).* \| .*batch M1\)")
        self.assertIn("twice", plan(rows + rows[:1])[1][0])
        self.assertIn("already", plan([dict(rows[1], **{"with": {"masonry": "worked"}}), rows[0]])[1][0])

    def test_the_stone_tables_are_the_games(self):
        with open(os.path.join(ROOT, "tools", "found_gd", "rooms", "material_rule.gd"), encoding="utf-8") as handle:
            text = handle.read()
        for name, table in (("FAMILY_OF_WALLS", rp.FAMILY_OF_WALLS), ("CULTURE_MASONRY", rp.CULTURE_MASONRY)):
            body = text.split("const %s: Dictionary = {" % name, 1)[1].split("}", 1)[0]
            self.assertEqual(json.loads("{" + body + "}"), table, name)

    def test_a_hewn_room_is_written_hewn_over_materials_of_another_family_only_by_name(self):
        row = {"place": "farm", "key": "k:mine", "line": "masonry"}
        reading = dict(READING, rooms=[dict(r, basis="stated") if r["key"] == "k:mine" else r for r in READING["rooms"]])
        rooms, refused = rp.plan([row], {"farm": reading}, {}, {}, {})
        self.assertEqual((rooms["k:mine"]["masonry"], refused), ("hewn", []))
        self.assertIn("walls hewn", rooms["k:mine"]["note"])
        living = {"k:mine": {"materials": {"walls": "living_rock"}}}
        self.assertEqual(rp.plan([row], {"farm": reading}, {}, {}, {}, None, living)[1], [], "hewn is cut in the natural rock")
        dressed = {"k:mine": {"materials": {"walls": "dressed_stone"}}}
        self.assertIn("over_materials", rp.plan([row], {"farm": reading}, {}, {}, {}, None, dressed)[1][0])
        self.assertEqual(rp.plan([dict(row, over_materials=True)], {"farm": reading}, {}, {}, {}, None, dressed)[1], [])

    def test_a_hewn_room_of_a_dressed_place_is_its_peoples_stonework(self):
        rows = [{"place": "farm", "key": key, "line": "masonry"} for key in ("k:mine", "k:lake")]
        reading = dict(READING, rooms=[dict(r, basis="stated") if r["key"] == "k:mine" else r for r in READING["rooms"]])
        for places, stone in ((("farm",), "worked"), (("elsewhere",), "hewn")):
            rooms, refused = rp.plan(rows, {"farm": reading}, {}, {}, {}, dressed=frozenset(places))
            self.assertEqual((rooms["k:mine"]["masonry"], rooms["k:lake"]["masonry"], refused), (stone, "natural", []), places)
            self.assertEqual([rooms[key].get("dressed", False) for key in ("k:mine", "k:lake")], [stone == "worked", False], places)
        living = {"k:mine": {"materials": {"walls": "living_rock"}}}
        rooms, refused = rp.plan(rows[:1], {"farm": reading}, {}, {}, {}, None, living, frozenset(("farm",)))
        self.assertEqual((rooms["k:mine"]["masonry"], refused), ("hewn", []), "its own words say living rock")

    def test_a_dressed_row_names_a_read_place_once_with_its_reason(self):
        good = {"place": "farm", "why": "finished work"}
        self.assertEqual(rp.dressed_places([good], {"farm": READING}), (frozenset(("farm",)), []))
        for rows in ([good, good], [{"place": "farm"}], [{"place": "nowhere", "why": "x"}], [{"why": "x"}]):
            self.assertEqual(len(rp.dressed_places(rows, {"farm": READING})[1]), 1, rows)

    def test_unknown_rooms_fields_and_doubles(self):
        self.assertIn("no such room", plan([{"place": "farm", "key": "k:none"}])[1][0])
        self.assertIn("`with` takes", plan([{"place": "farm", "key": "k:hut", "with": {"elevation": 3}}])[1][0])
        self.assertIn("twice", plan([{"place": "farm", "key": "k:hut"}] * 2)[1][0])


class Spaces(unittest.TestCase):
    READING = {"prompt": "pr-1", "space": "perch:1", "rooms": [{"key": "k:foot", "name": "A Tall Oak"}, {"key": "k:top", "name": "Tree Top"}],
               "ways": [{"from": "k:foot", "exit": "up", "to": "k:top", "run": "over", "basis": "stated", "quote": "a ladder up the trunk"}]}
    FAMILIES = {"perch:1": "perch", "house:1": "house"}

    def test_a_perch_is_laid_over_its_foot_with_the_ways_sentence(self):
        row = {"place": "oak", "space": "perch:1", "batch": "L1", "layout": "over", "from": "k:foot"}
        spaces, refused = rp.spaces_of([row], {"oak": self.READING}, self.FAMILIES)
        self.assertEqual(refused, [])
        self.assertEqual(spaces["perch:1"]["layout"], "over")
        for part in ("oak", "batch L1", "A Tall Oak up to Tree Top", 'stated "a ladder up the trunk"'):
            self.assertIn(part, spaces["perch:1"]["evidence"])

    def test_only_a_perch_with_a_way_read_over_on_evidence(self):
        row = {"place": "oak", "space": "perch:1", "layout": "over", "from": "k:foot"}
        along = dict(self.READING, ways=[dict(self.READING["ways"][0], run="along")])
        guess = dict(self.READING, ways=[dict(self.READING["ways"][0], basis="guess")])
        house = dict(self.READING, space="house:1")
        self.assertIn("no way straight over", rp.spaces_of([row], {"oak": along}, self.FAMILIES)[1][0])
        self.assertIn("basis is guess", rp.spaces_of([row], {"oak": guess}, self.FAMILIES)[1][0])
        self.assertIn("only a perch", rp.spaces_of([dict(row, space="house:1")], {"oak": house}, self.FAMILIES)[1][0])
        self.assertIn("twice", rp.spaces_of([row, row], {"oak": self.READING}, self.FAMILIES)[1][0])


class Shipped(unittest.TestCase):
    def test_the_layers_are_what_the_tool_writes(self):
        rooms, refused, spaces, over = rp.build_all()
        self.assertEqual(refused, [])
        with open(rp.LAYER, encoding="utf-8") as handle:
            self.assertEqual(handle.read(), rp.text_of(rp.layer_of(rooms, spaces)))
        with open(rp.LAYER_OVER, encoding="utf-8") as handle:
            self.assertEqual(handle.read(), rp.text_of(rp.layer_of(over, over=True)))
        for key, entry in over.items():
            self.assertEqual(set(entry), {"masonry", "note"}, key)
            self.assertIn("rock instead of a hewn vault", entry["note"], key)

    def test_every_entry_says_where_it_comes_from_and_no_hand_is_touched(self):
        with open(rp.LAYER, encoding="utf-8") as handle:
            rooms = json.load(handle)["rooms"]
        accept = {}
        for row in [row for row in store_paths.read_json(rp.ACCEPT)["rooms"] if not row.get("over")]:
            accept.setdefault(row["key"], {})[row.get("line", "sky")] = row
        hand, stone = rp.hand_stated(), rp.hand_masonry()
        self.assertEqual(set(rooms), set(accept))
        for key, entry in rooms.items():
            self.assertLessEqual(set(entry), {"sky", "look_sky", "building", "masonry", "dressed", "note"}, key)
            self.assertTrue(entry["note"].startswith("place reading (tools/readings_places.py"), key)
            self.assertEqual("sky" in entry, "sky" in accept[key], key)
            for row in accept[key].values():
                self.assertIn(row["place"], entry["note"], key)
            if "sky" in entry:
                self.assertIn(entry["sky"], ("open", "roofed", "underground"), key)
                self.assertNotIn(key, hand, key)
                self.assertNotIn(key, rp.readings_skies.SKY_HELD, key)
            self.assertEqual("look_sky" in entry, "look_sky" in accept[key], key)
            if "look_sky" in entry:
                self.assertIn(entry["look_sky"], ("open", "roofed", "underground"), key)
                self.assertNotIn("sky", entry, key)
                self.assertNotIn("building", entry, key)
                self.assertIn("look only", entry["note"], key)
                self.assertTrue(key not in hand or accept[key]["look_sky"].get("over_hand"), key)
            if "masonry" in accept[key]:
                self.assertIn(entry["masonry"], ("natural", "worked", "hewn"), key)
                self.assertTrue(key not in stone or (entry["masonry"] == "hewn" and stone[key].endswith("masonry worked")), key)

    def test_a_hewn_row_stays_under_a_hands_built(self):
        readings = {"farm": {"prompt": "pr-1", "rooms": [{"key": "k:hole", "name": "Hole", "setting": "under_rock", "made": "hewn", "basis": "stated", "quote": "q"}]}}
        row = {"place": "farm", "key": "k:hole", "line": "masonry"}
        rooms, refused = rp.plan([row], readings, {}, {}, set(), {"k:hole": "layout_hand.json masonry worked"})
        self.assertEqual((refused, rooms["k:hole"]["masonry"]), ([], "hewn"))
        refused = rp.plan([row], readings, {}, {}, set(), {"k:hole": "layout_hand.json masonry natural"})[1]
        self.assertIn("a hand states", refused[0])

    def test_batch_m1_states_no_sky_and_no_hewn_room(self):
        """Batch M1 (APPLY-PLAN.md): the walls' stone of rooms already drawn under the ground, natural or built; a hewn
        room is the user's (M2), and no M1 row brings a sky, so no space is found anew by it."""
        readings = dict(rp.pr.stored_places())
        rows = [row for row in store_paths.read_json(rp.ACCEPT)["rooms"] if row.get("batch") == "M1"]
        self.assertTrue(rows)
        for row in rows:
            room = next(r for r in readings[row["place"]]["rooms"] if r["key"] == row["key"])
            self.assertEqual(row.get("line"), "masonry", row)
            self.assertEqual(room["setting"], "under_rock", row)
            self.assertIn(room["made"], ("natural", "built"), row)
            self.assertIn(room["basis"], ("stated", "implied"), row)

    def test_the_layer_is_loaded_over_the_single_room_skies_and_under_the_hands(self):
        from bake.shared.overlay_defaults import DEFAULTS, HAND
        places = DEFAULTS.index("data/overlays/readings_places.json")
        self.assertLess(DEFAULTS.index("data/overlays/readings_skies.json"), places)
        self.assertLess(places, DEFAULTS.index("data/overlays/readings.json"))
        self.assertLess(DEFAULTS.index(HAND), DEFAULTS.index("data/overlays/readings_places_over.json"))


if __name__ == "__main__":
    unittest.main()
