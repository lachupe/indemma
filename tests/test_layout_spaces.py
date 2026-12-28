import json
import os
import sys
import unittest

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))

from bake.layout_py import land_read, map_layout, space_entries, space_nesting
from bake.layout_py.godot_values import GodotObject as O, Vector2, Vector3i
from bake.layout_py.layout_spaces import mark_falls, settle_spaces

BACK = {"north": "south", "south": "north", "east": "west", "west": "east", "up": "down", "down": "up"}


def room(cell, name="A Room", exits=None, deathtrap=False, words=""):
    fields = {"terrain": ["FIELD"], "description": [words]}
    if deathtrap:
        fields["loadflag"] = ["DEATHTRAP"]
    return {"name": name, "map_position_enu": list(cell), "fields": fields,
            "exits": {way: {"outgoing": [to], "flags": ["EXIT"]} for way, to in (exits or {}).items()}}


def joined(cells, ways, names=None):
    rooms = {rid: room(cell, (names or {}).get(rid, "A Room")) for rid, cell in cells.items()}
    for here, way, there in ways:
        rooms[here]["exits"][way] = {"outgoing": [there], "flags": ["EXIT"]}
        rooms[there]["exits"][BACK[way]] = {"outgoing": [here], "flags": ["EXIT"]}
    return rooms


def layout_of(rooms):
    cells = {}
    for rid, entry in rooms.items():
        cells.setdefault(Vector3i(*entry["map_position_enu"]), []).append(rid)
    settings = O("RuleSettings", {"give_way": 0.8, "space_cut": 10, "model_cells": 2})
    tables = {
        "frames": O("LayoutFrames", {name: {} for name in ("spaces", "frame_of", "cells", "chain", "children", "fronts_from", "groups", "group_of",
                                                         "incoming")}),
        "claimed": O("SpaceClaims", {name: {} for name in ("cells", "touching", "rects", "vertical", "holes", "held_by")}),
        "places": O("RoomPlaces", {"local": {}, "moved": {}, "stacked": {}, "hand": {}, "stale": [], "base_moved": [], "version": 0, "held": {}}),
        "lifted": O("RoomLifts", {"lifts": {}, "subs": {}}),
        "land": O("LandState", {name: {} for name in ("under", "decks", "bridges", "elevation", "elevation_records", "border_ways", "ledge_rooms", "hand_stands")}),
        "rects": O("RoomRects", {name: {} for name in ("sizes", "centres", "scales", "realised", "authored")}),
        "doors": O("SpaceDoors", {name: {} for name in ("side_doors", "side_cells", "way_doors", "door_only", "portals", "portals_from", "front_ways", "way_fronts")}),
    }
    tables["frames"].props.update({"incoming_rooms": -1, "order": [], "levels": [], "levels_rooms": -1})
    props = {"rooms": rooms, "cells": cells, "server_ids": {}, "_world_cells": cells, "derived": {}, "rules_census": {}, "rules_dropped": [],
             "rules_source": "", "superseded": {}, "rejected": [], "falls": {}, "in_world": [], "warnings": [], "version": 0,
             "ground": O("GroundChoice"), "elevation_groups": [], "elevation_counts": {}, "elevation_version": 0, "settings": None,
             "repointed_positions": [], "_catalogue_ref": O("MapCatalogue", {"rule_settings": settings})}
    props.update(tables)
    return O("MapLayout", props)


def rules_of(entries):
    return O("SpaceRules", {"entries": entries, "census": {"spaces": len(entries)}, "dropped": [], "source": "rules"})


LINE = {"1": (0, 0, 0), "2": (0, 1, 0), "3": (0, 2, 0), "4": (0, 3, 0)}
LINE_WAYS = [("1", "north", "2"), ("2", "north", "3"), ("3", "north", "4")]


class SettledSpaces(unittest.TestCase):
    def test_a_smaller_space_takes_its_rooms_first_and_nests_in_the_one_it_is_entered_from(self):
        layout = layout_of(joined(LINE, LINE_WAYS))
        settled = settle_spaces(layout, {"space:hall": {"rooms": ["2", "3", "4"], "front": "1 north"},
                                         "space:attic": {"rooms": ["4"], "front": "3 north"}})
        hall, attic = layout.frames.spaces["space:hall"], layout.frames.spaces["space:attic"]
        self.assertEqual(list(layout.frames.spaces), ["space:attic", "space:hall"])
        self.assertEqual(settled["holder"], {"4": "space:attic", "2": "space:hall", "3": "space:hall"})
        self.assertEqual(hall["members"], ["2", "3"])
        self.assertEqual(hall["front"], {"room": "1", "dir": "north", "to": "2"})
        self.assertEqual((hall["parent"], attic["parent"]), ("", "space:hall"))
        self.assertEqual(hall["frame"], {"base": Vector3i(0, 1, 0)})
        self.assertIs(layout.doors.front_ways["space:hall"], hall["front"])
        self.assertEqual(layout.warnings, [])

    def test_a_way_in_taken_by_a_smaller_space_moves_to_a_way_into_the_rooms_left(self):
        layout = layout_of(joined({k: LINE[k] for k in "123"}, LINE_WAYS[:2]))
        settle_spaces(layout, {"space:a": {"rooms": ["2", "3"], "front": "1 north"}, "space:b": {"rooms": ["2"], "front": "1 north"}})
        a = layout.frames.spaces["space:a"]
        self.assertEqual(a["said_front"], {"room": "1", "dir": "north", "to": "2"})
        self.assertEqual(a["front"], {"room": "2", "dir": "north", "to": "3"})
        self.assertEqual(a["parent"], "space:b")
        self.assertEqual(len(layout.warnings), 1)

    def test_spaces_entered_from_inside_each_other_are_dropped(self):
        layout = layout_of(joined({k: LINE[k] for k in "23"}, [("2", "north", "3")]))
        settle_spaces(layout, {"space:p": {"rooms": ["2"], "front": "3 south"}, "space:q": {"rooms": ["3"], "front": "2 north"}})
        self.assertEqual(layout.frames.spaces, {})
        self.assertEqual(sorted(layout.warnings), ["Space space:p is entered from inside itself", "Space space:q is entered from inside itself"])

    def test_a_rule_space_gives_way_to_a_hand_space_at_its_door(self):
        layout = layout_of(joined({k: LINE[k] for k in "123"}, LINE_WAYS[:2]))
        found = {"members": ["2", "3"], "front": "1 north", "rule": "house", "origin": "rule", "family": "house", "name": "Found"}
        settle_spaces(layout, {"space:hand-hut": {"rooms": ["2", "3"], "front": "1 north"}}, rules_of({"space:found-hut": found}))
        self.assertEqual(layout.superseded, {"space:found-hut": "space:hand-hut"})
        self.assertEqual(list(layout.frames.spaces), ["space:hand-hut"])
        self.assertIsNone(layout.settings)

    def test_a_rule_space_gives_way_to_a_hand_space_holding_most_of_its_rooms(self):
        layout = layout_of(joined(LINE, LINE_WAYS))
        found = {"members": ["2", "3"], "front": "1 north", "rule": "house", "origin": "rule", "family": "house", "name": "Found"}
        settle_spaces(layout, {"space:hand-hut": {"rooms": ["2", "3"], "front": "4 south"}}, rules_of({"space:found-hut": found}))
        self.assertEqual(layout.superseded, {"space:found-hut": "space:hand-hut"})
        self.assertEqual(layout.frames.spaces["space:hand-hut"]["front"], {"room": "4", "dir": "south", "to": "3"})
        self.assertIs(layout.settings, layout._catalogue_ref.rule_settings)
        self.assertIsNot(layout.derived["space:found-hut"], found)
        self.assertIs(layout.derived["space:found-hut"]["members"], found["members"])

    def test_a_one_room_house_by_rule_that_fits_its_cell_stands_in_the_world_and_a_cave_does_not(self):
        for rule, in_world in (("house", ["space:shed"]), ("cave", [])):
            layout = layout_of(joined({k: LINE[k] for k in "12"}, LINE_WAYS[:1]))
            found = {"members": ["2"], "front": "1 north", "rule": rule, "origin": "rule"}
            settle_spaces(layout, {}, rules_of({"space:shed": found}))
            self.assertEqual(layout.in_world, in_world, rule)
            self.assertEqual("space:shed" in layout.frames.spaces, not in_world, rule)

    def test_a_group_holds_the_rooms_of_one_parent_and_takes_their_most_common_name(self):
        rooms = joined(LINE, LINE_WAYS, {"2": "Market Row", "3": "Market Row", "4": "A Stall"})
        layout = layout_of(rooms)
        settled = settle_spaces(layout, {"space:row": {"display": "group", "rooms": ["2", "3", "4"], "front": "1 north"}})
        row = layout.frames.groups["space:row"]
        self.assertEqual(settled["groups"], [row])
        self.assertEqual((row["members"], row["parent"], row["name"], row["display_by"]), (["2", "3", "4"], "", "Market Row", "hand"))
        self.assertEqual(layout.frames.group_of, {"2": "space:row", "3": "space:row", "4": "space:row"})
        self.assertEqual(layout.frames.spaces, {})

    def test_a_deathtrap_whose_words_say_a_fall_is_a_fall_cell(self):
        rooms = {"1": room((0, 0, 0), "A Cliff", deathtrap=True, words="You fall to the rocks far below."),
                 "2": room((1, 0, 0), "A Pyre", deathtrap=True, words="The flames burn you."),
                 "3": room((2, 0, 0), "A Ledge", words="You could fall from here."),
                 "4": room((3, 0, 0), "Roaring Waterfall", deathtrap=True, words="By the waterfall, you plunge downwards.")}
        layout = layout_of(rooms)
        mark_falls(layout)
        self.assertEqual(layout.falls, {"1": True, "4": True})

    def test_the_displaced_patch_keeps_rooms_within_the_cut_and_joins_rooms_that_lead_in(self):
        rooms = joined({"0": (0, 0, 0), "1": (1, 0, 0), "2": (2, 0, 0), "5": (5, 0, 0)}, [("0", "east", "1"), ("1", "east", "2"), ("2", "east", "5")])
        rooms["9"] = room((1, 1, 0), exits={"south": "1"})
        layout = layout_of(rooms)
        self.assertEqual(space_entries.displaced_patch(layout, "0", 3), ["0", "1", "2", "9"])
        self.assertEqual(sorted(layout.frames.levels), [0])


SHARED_PLACE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "fixtures", "parity", "shared_place.json")


def shared_place_layout(row):
    rooms = joined({"1": (0, 0, 0), "2": (0, 0, 0)}, [], {"1": row["dry"]["name"], "2": row["under"]["name"]})
    rooms["1"]["fields"]["terrain"] = [row["dry"]["terrain"]]
    rooms["2"]["fields"]["terrain"] = [row["under"]["terrain"]]
    if row["down"]:
        rooms["1"]["exits"]["down"] = {"outgoing": ["2"], "flags": ["EXIT"]}
    layout = layout_of(rooms)
    layout.rects.sizes["1"] = Vector2(*row["dry"]["size"])
    layout.rects.centres["1"] = Vector2(*row["dry"]["at"])
    return layout


class SharedPlace(unittest.TestCase):
    def test_a_dry_room_inside_a_water_rooms_rectangle_with_a_way_down_to_it_shares_its_place_by_design(self):
        with open(SHARED_PLACE, encoding="utf-8") as handle:
            rows = json.load(handle)["rows"]
        self.assertTrue(rows)
        for row in rows:
            for order in (("1", "2"), ("2", "1")):
                with self.subTest(row["case"], order=order):
                    layout = shared_place_layout(row)
                    rects = [map_layout.rect_of(layout, rid) for rid in order]
                    self.assertEqual(land_read.shares_by_design(layout, *order, *rects), row["by_design"])
                    space_nesting.warn_shared_cells(layout, "", {Vector3i(0, 0, 0): list(order)})
                    self.assertEqual(len(layout.warnings), row["warns"], layout.warnings)


if __name__ == "__main__":
    unittest.main()
