"""A read row (the room field `house_words`, data/overlays/readings.json) gives a house's inside what the words outside say of that house: the
quote stands in the outside room's text, a way, hidden or not, joins the two rooms (through the house's own rooms at most), the inside's own
words do not say otherwise, and the inside's walls are built as quoted.

    python3 -m unittest tests.test_house_words
"""
# reads: world
import json
import os
import unittest
from types import SimpleNamespace

from bake.inputs import pandora_survey
from bake.room_rules.room_facts import look, words
from bake.room_rules.room_facts import sky as room_sky
from bake.room_rules.side_records import kit_house
from bake.shared import keys, mapxml, paths

READINGS = os.path.join(paths.ROOT, "data", "overlays", "readings.json")
ROWS = {"mume:8099637": "half", "mume:15745681": "holed", "mume:15551599": "", "mume:1960965": "", "mume:15236627": "", "mume:9249556": "",
        "mume:10432460": "", "mume:4473689": "", "mume:11381800": "holed",
        "mm:2176": "", "mume:15171240": "", "mume:1571916": "", "mume:15491247": "", "mume:8244748": "", "mume:11234736": "", "mume:1041185": "holed",
        "mume:9587575": "", "mume:8490842": "", "mume:8956755": "", "mume:4985331": ""}
OTHERS = {"timber": ("stone", "earth"), "dressed_stone": ("wood", "earth"), "brick": ("wood", "earth")}


def rows():
    with open(READINGS, encoding="utf-8") as handle:
        rooms = json.load(handle)["rooms"]
    return {key: row["house_words"] for key, row in rooms.items() if isinstance(row, dict) and "house_words" in row}


def joined(rooms, start, goal):
    seen, edge = {start}, [start]
    while edge:
        at = edge.pop()
        for way in rooms[at].exits:
            for to in (int(t) for t in way.to):
                if to == goal:
                    return True
                if to not in seen and to in rooms and rooms[to].terrain == "INDOORS":
                    seen.add(to)
                    edge.append(to)
    return False


def roof_of(patch, description):
    catalogue = SimpleNamespace(name=lambda rid: "A Room", field=lambda rid, key: description if key == "description" else "")
    sky = SimpleNamespace(look_sky=lambda rid: room_sky.ROOFED)
    return kit_house.roof_state(SimpleNamespace(resolve=lambda rid: patch, sky=sky, catalogue=catalogue), "1")


class HouseWords(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        parsed = list(mapxml.rooms_of(mapxml.default_map()))
        cls.rooms = {int(r.id): r for r in parsed}
        cls.ids = {key: int(room) for room, key in keys.overlay_keys(pandora_survey.load_mmapper(mapxml.default_map())).items()}

    def test_the_houses_that_were_read_have_their_row(self):
        said = rows()
        self.assertEqual({key: said.get(key, {}).get("roof", "") for key in ROWS}, ROWS)
        self.assertEqual(set(said), set(ROWS))

    def test_every_quote_stands_in_the_words_of_the_outside_room(self):
        for key, row in rows().items():
            text = " ".join(self.rooms[self.ids[row["from"]]].desc.split())
            for part in ("walls", "roof"):
                if part in row:
                    self.assertIn(row[part + "_quote"], text, (key, part))

    def test_a_way_joins_the_two_rooms(self):
        for key, row in rows().items():
            self.assertTrue(joined(self.rooms, self.ids[row["from"]], self.ids[key]), key)

    def test_no_row_says_otherwise_than_the_rooms_own_words(self):
        for key, row in rows().items():
            room = self.rooms[self.ids[key]]
            self.assertEqual([m for m in OTHERS.get(row.get("walls"), ()) if words.walls_said(m, room.desc)], [], key)
            if "roof" in row:
                self.assertIn(kit_house.roof_told(room.name, room.desc), (kit_house.WHOLE, row["roof"]), key)

    def test_the_walls_are_built_as_quoted(self):
        reading = {"walls": "dressed_stone", "how": {"walls": "building"}, "tone": "pale", "roof": "timber"}
        got = look.outside_walls(reading, rows().get("mume:8099637"), "A tavern.")
        self.assertEqual((got["walls"], got["how"]["walls"], look.wall_look(got), "tone" in got, got["roof"]), ("timber", "stated", look.LOGS, False, "timber"))
        self.assertEqual(look.wall_look(look.outside_walls(None, rows().get("mume:15551599"), "A room.")), look.TIMBER)
        self.assertEqual(look.outside_walls(None, rows().get("mume:4985331"), "A room.")["walls"], "brick")

    def test_no_roof_row_stands_under_a_storey(self):
        under = [key for key, row in rows().items() if "roof" in row and any(
            way.dir == "up" and int(to) in self.rooms and self.rooms[int(to)].terrain == "INDOORS"
            for way in self.rooms[self.ids[key]].exits for to in way.to)]
        self.assertEqual(under, [])

    def test_the_rooms_own_words_win(self):
        row = {"from": "mume:1", "walls": "timber", "walls_quote": "a small wooden shed"}
        stated = {"walls": "dressed_stone", "how": {"walls": "stated"}}
        self.assertEqual(look.outside_walls(stated, row, "A room."), stated)
        read = {"walls": "dressed_stone", "how": {"walls": "building"}}
        self.assertEqual(look.outside_walls(read, row, "The walls are made of stone."), read)

    def test_the_roof_is_told_as_quoted_unless_the_rooms_own_words_or_the_hand_say(self):
        row = {"house_words": rows()["mume:8099637"]}
        self.assertEqual(roof_of(row, "A table stands here."), "half")
        self.assertEqual(roof_of(row, "The roof has holes in it."), "holed")
        self.assertEqual(roof_of(dict(row, roof_state="gone"), "A table stands here."), "gone")


if __name__ == "__main__":
    unittest.main()
