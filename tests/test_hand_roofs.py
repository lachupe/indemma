"""A hand line that says how a house's roof stands (the room field `roof_state`) is what the drawn house has: a town's planned house carries the
broken roof's dark boards in its crown (tools/house_lab/broken_roof.py shut()), a house on a plot the state in its design's name (Plot.roof), and a room of neither the state in its baked room facts,
which the client draws its ceiling by (room_ceiling.gd).

    python3 -m unittest tests.test_hand_roofs
"""
# reads: world
import glob
import gzip
import json
import os
import unittest

from bake.edges import plots
from bake.inputs import pandora_survey
from bake.shared import keys, mapxml, paths

EDGES = os.path.join(paths.ROOT, "data", "world", "edges.json.gz")
ROOMS = os.path.join(paths.ROOT, "data", "world", "rooms.json.gz")
LAYERS = ("layout_hand.json", "readings.json")


def asked(field="roof_state"):
    said = {}
    for name in LAYERS:
        with open(os.path.join(paths.ROOT, "data", "overlays", name), encoding="utf-8") as handle:
            said.update({key: row[field] for key, row in json.load(handle)["rooms"].items() if isinstance(row, dict) and row.get(field)})
    of_map = keys.overlay_keys(pandora_survey.load_mmapper(mapxml.default_map()))
    return {str(room): said[key] for room, key in of_map.items() if key in said}


def crowned():
    broken = {}
    for path in sorted(glob.glob(os.path.join(paths.ROOT, "data", "house_kit", "*_crowns.json"))):
        with open(path, encoding="utf-8") as handle:
            crowns = json.load(handle).get("crowns") or {}
        broken.update({str(room): bool(crown.get("board")) for crown in crowns.values() for room in crown.get("rooms") or ()})
    return broken


def on_plots():
    with gzip.open(EDGES, "rt", encoding="utf-8") as handle:
        rows = json.load(handle).get("plots") or []
    return {str(room): plots.Plot.read(row["design"]).roof for row in rows for room in row["rooms"]}


def told():
    with gzip.open(ROOMS, "rt", encoding="utf-8") as handle:
        return {room: row.get("roof_state") for room, row in json.load(handle)["rooms"].items()}


def wrong(said, crowns, designs, facts):
    out = []
    for room, state in sorted(said.items()):
        if state == "unknown":
            continue
        broken = state in plots.BROKEN_ROOFS
        if room in crowns:
            held = crowns[room] == broken
        elif room in designs:
            held = designs[room].startswith(state) if broken else not designs[room]
        else:
            held = facts.get(room) == state
        if not held:
            out.append((room, state))
    return out


class HandRoofs(unittest.TestCase):
    def test_a_line_no_drawn_house_answers_is_named(self):
        broken = plots.BROKEN_ROOFS[0]
        self.assertEqual(wrong({"1": broken, "2": broken, "3": "whole"}, {"1": True}, {"2": broken + "1", "3": ""}, {}), [])
        self.assertEqual(wrong({"1": broken, "2": broken, "3": "whole", "4": broken}, {"1": False}, {"2": "", "3": broken + "1"}, {}),
                         [("1", broken), ("2", broken), ("3", "whole"), ("4", broken)])

    def test_a_room_of_no_drawn_house_is_answered_by_its_own_fact_only(self):
        broken = plots.BROKEN_ROOFS[0]
        said = {"1": broken, "2": broken, "3": broken, "4": broken}
        self.assertEqual(wrong(said, {"3": False}, {"4": ""}, {"1": broken, "2": "", "3": broken, "4": broken}),
                         [("2", broken), ("3", broken), ("4", broken)])

    def test_a_line_that_says_unknown_needs_no_drawn_house(self):
        self.assertEqual(wrong({"1": "unknown", "2": "unknown"}, {"1": True}, {}, {}), [])

    def test_the_rooms_whose_words_show_no_whole_roof_are_unknown_by_hand(self):
        said = asked()
        for room in ("101442", "119744", "105229", "7593", "5630", "110002", "98948", "8058", "120684", "22317", "113334"):
            self.assertEqual(said.get(room), "unknown", room)

    def test_the_farmhouse_whose_words_name_what_stands_is_open_to_the_west_by_hand(self):
        self.assertEqual(asked("roof_open_side").get("106417"), "west")

    def test_every_drawn_house_has_the_roof_its_hand_line_says(self):
        if not (os.path.exists(EDGES) and os.path.exists(ROOMS)):
            self.skipTest("no baked world")
        self.assertEqual(wrong(asked(), crowned(), on_plots(), told()), [])


if __name__ == "__main__":
    unittest.main()
