import unittest

from bake.layout import frame_numbers, hand_spaces, in_world, layout_spaces, space_patch
from bake.layout.map_state import MapState
from bake.tools.room_facts_fixture import catalogue_of

SETTINGS = {"space_cut": 3, "give_way": 0.8, "model_cells": 2, "detached_rooms": 6, "raised_reach": 3, "storey_levels": 8}


def room(at, exits=None, name="Room", server=""):
    return {"name": name, "server_id": server, "map_position_enu": list(at),
            "exits": {d: {"outgoing": [t], "flags": []} for d, t in (exits or {}).items()}}


def state_of(rooms, positions=None):
    return MapState(catalogue_of({"rooms": rooms}), positions, dict(SETTINGS))


def street():
    return {"1": room((0, 0, 0), {"east": "2"}), "2": room((1, 0, 0), {"west": "1", "east": "3"}),
            "3": room((2, 0, 0), {"west": "2", "east": "4"}), "4": room((3, 0, 0), {"west": "3"})}


def found(members, front, **fields):
    return dict({"members": members, "own": members, "front": front, "origin": "rule", "family": "house", "depth": 0}, **fields)


class DisplacedPatch(unittest.TestCase):
    def test_rooms_past_the_cut_stay_out(self):
        rooms = {"1": room((0, 0, 0), {"east": "2"}), "2": room((1, 0, 0), {"west": "1", "east": "3"}),
                 "3": room((9, 0, 0), {"west": "2"})}
        self.assertEqual(sorted(space_patch.displaced_patch(state_of(rooms), "1")), ["1", "2"])

    def test_a_room_near_that_leads_in_joins(self):
        rooms = {"1": room((0, 0, 0)), "2": room((1, 0, 0), {"west": "1"})}
        self.assertEqual(sorted(space_patch.displaced_patch(state_of(rooms), "1")), ["1", "2"])


class Resolve(unittest.TestCase):
    def test_the_rules_front_finds_its_room_inside(self):
        state = state_of(street())
        layout_spaces.settle_spaces(state, {}, {"space:a": found(["3", "4"], "2 east")})
        self.assertEqual(state.spaces["space:a"]["front"], {"room": "2", "dir": "east", "to": "3"})

    def test_a_front_room_among_its_own_rooms_is_refused(self):
        state = state_of(street())
        layout_spaces.settle_spaces(state, {"space:a": {"rooms": ["2", "3"], "front": "2 east"}}, {})
        self.assertEqual((list(state.spaces), state.warnings), ([], ["Space space:a: its front room 2 is one of its own rooms"]))

    def test_a_way_said_only_from_inside_is_entered_through_the_back_exit(self):
        rooms = street()
        del rooms["2"]["exits"]["east"]
        state = state_of(rooms)
        layout_spaces.settle_spaces(state, {"space:a": {"rooms": ["3", "4"], "front": "2 east"}}, {})
        self.assertEqual(state.spaces["space:a"]["front"]["to"], "3")

    def test_a_way_said_only_from_inside_seeds_the_frame_at_a_real_way_in(self):
        rooms = street()
        del rooms["2"]["exits"]["east"]
        rooms["5"] = room((3, 1, 0), {"south": "4"})
        state = state_of(rooms)
        layout_spaces.settle_spaces(state, {"space:a": {"rooms": ["3", "4"], "front": "2 east"}}, {})
        self.assertEqual((state.spaces["space:a"]["front"]["to"], state.spaces["space:a"]["frame"]["base"]), ("3", (3, 0, 0)))

    def test_a_rejected_entry_is_listed_and_dropped(self):
        state = state_of(street())
        layout_spaces.settle_spaces(state, {"space:a": {"state": "rejected"}}, {"space:a": found(["3", "4"], "2 east")})
        self.assertEqual((list(state.spaces), state.rejected), ([], ["space:a"]))

    def test_a_server_key_names_the_room(self):
        rooms = street()
        rooms["4"]["server_id"] = "77"
        state = state_of(rooms)
        layout_spaces.settle_spaces(state, {"space:a": {"rooms": ["3", "mume:77"], "front": "2 east"}}, {})
        self.assertEqual(state.spaces["space:a"]["members"], ["3", "4"])


class GiveWay(unittest.TestCase):
    def test_the_rules_space_through_the_hands_door_gives_way(self):
        state = state_of(street())
        layout_spaces.settle_spaces(state, {"space:hand": {"rooms": ["3"], "front": "2 east"}},
                                    {"space:rule": found(["3", "4"], "2 east")})
        self.assertEqual((list(state.spaces), state.superseded), (["space:hand"], {"space:rule": "space:hand"}))

    def test_a_rules_space_sharing_few_rooms_stays(self):
        state = state_of(street())
        layout_spaces.settle_spaces(state, {"space:hand": {"rooms": ["4"], "front": "3 east"}},
                                    {"space:rule": found(["2", "3", "4"], "1 east")})
        self.assertEqual(sorted(state.spaces), ["space:hand", "space:rule"])

    def test_the_hands_places_in_the_loser_move_to_the_winner(self):
        positions = {"4": {"local": {"space": "space:rule", "at": [1, 0]}}}
        state = state_of(street(), positions)
        layout_spaces.settle_spaces(state, {"space:hand": {"rooms": ["3"], "front": "2 east"}},
                                    {"space:rule": found(["3", "4"], "2 east")})
        self.assertEqual(state.hand["4"]["local"]["space"], "space:hand")


class Settle(unittest.TestCase):
    def test_the_smaller_space_takes_its_rooms_first_and_nests_in_the_one_its_front_is_in(self):
        state = state_of(street())
        holder = layout_spaces.settle_spaces(state, {"space:big": {"rooms": ["2", "3", "4"], "front": "1 east"},
                                                     "space:small": {"rooms": ["4"], "front": "3 east"}}, {})
        self.assertEqual((holder["4"], state.spaces["space:big"]["members"], state.spaces["space:small"]["parent"]),
                         ("space:small", ["2", "3"], "space:big"))

    def test_a_space_whose_rooms_all_went_to_smaller_ones_drops(self):
        state = state_of(street())
        layout_spaces.settle_spaces(state, {"space:big": {"rooms": ["3", "4"], "front": "2 east"},
                                            "space:x": {"rooms": ["3"], "front": "2 east"}, "space:y": {"rooms": ["4"], "front": "3 east"}}, {})
        self.assertNotIn("space:big", state.spaces)

    def test_spaces_entered_from_inside_each_other_drop(self):
        state = state_of(street())
        layout_spaces.settle_spaces(state, {"space:a": {"rooms": ["2"], "front": "1 east", "parent": "space:b"},
                                            "space:b": {"rooms": ["3", "4"], "front": "2 east"}}, {})
        self.assertEqual((sorted(state.spaces), len(state.warnings)), ([], 2))

    def test_a_lost_way_in_is_found_again_from_outside(self):
        state = state_of(street())
        layout_spaces.settle_spaces(state, {"space:big": {"rooms": ["3", "4"], "front": "2 east"},
                                            "space:x": {"rooms": ["3"], "front": "2 east", "parent": ""}}, {})
        self.assertEqual(state.spaces["space:big"]["front"], {"room": "3", "dir": "east", "to": "4"})


class InWorld(unittest.TestCase):
    def test_a_rules_house_laid_as_its_exits_say_stands_in_the_world(self):
        state = state_of(street())
        layout_spaces.settle_spaces(state, {}, {"space:h": found(["3", "4"], "2 east", rule="house")})
        self.assertEqual((list(state.spaces), state.in_world), ([], ["space:h"]))

    def test_a_room_not_its_own_in_the_box_keeps_it_a_space(self):
        rooms = street()
        rooms["4"]["exits"]["north"] = {"outgoing": ["6"], "flags": []}
        rooms["6"] = room((3, 1, 0), {"south": "4"})
        rooms["5"] = room((2, 1, 0))
        state = state_of(rooms)
        layout_spaces.settle_spaces(state, {}, {"space:h": found(["3", "4", "6"], "2 east", rule="house")})
        self.assertEqual(list(state.spaces), ["space:h"])

    def test_a_member_sharing_its_cell_keeps_it_a_space(self):
        rooms = street()
        rooms["6"] = room((9, 9, 0))
        rooms["5"] = room((9, 9, 0))
        state = state_of(rooms)
        layout_spaces.settle_spaces(state, {}, {"space:h": found(["3", "4", "6"], "2 east", rule="house")})
        self.assertEqual(list(state.spaces), ["space:h"])

    def test_a_cave_never_stands_in_the_world(self):
        self.assertTrue(in_world.cave({"rule": "house", "found": {"skies": {"underground": 3, "open": 1}}}))


class Groups(unittest.TestCase):
    def test_a_group_takes_the_rooms_of_its_frame_and_the_most_common_name(self):
        rooms = street()
        rooms["3"]["name"] = rooms["4"]["name"] = "Garden"
        state = state_of(rooms)
        layout_spaces.settle_spaces(state, {"space:g": {"rooms": ["2", "3", "4"], "display": "group", "front": "1 east"}}, {})
        self.assertEqual((state.groups["space:g"]["members"], state.groups["space:g"]["name"], state.group_of["2"]),
                         (["2", "3", "4"], "Garden", "space:g"))


class Frames(unittest.TestCase):
    def test_an_open_space_faces_toward_its_next_room(self):
        state = state_of(street())
        record = {"found": {"open": True}, "entry": {}, "members": ["3", "4"], "frame_seed": "3", "front": {"to": "3"}}
        self.assertEqual(frame_numbers.frame_numbers(state, record), {"base": (2, 0, 0), "toward": (1, 0, 0)})

    def test_a_stored_frame_wins(self):
        state = state_of(street())
        record = {"found": {}, "entry": {"frame": {"base": [5, 6, 0]}}, "members": ["3"], "frame_seed": "3", "front": {"to": "3"}}
        self.assertEqual(frame_numbers.frame_numbers(state, record), {"base": (5, 6, 0)})


class HandSpaces(unittest.TestCase):
    def test_an_older_layers_anchor_becomes_its_front(self):
        spaces = hand_spaces.layer_spaces({"schema": 3, "spaces": {"space:a": {"rooms": ["3"], "anchor": {"room": "2", "side": "east", "to": "3"}}}}, {})
        self.assertEqual(spaces["space:a"], {"rooms": ["3"], "front": "2 east", "into": "3"})

    def test_an_older_layers_legend_home_is_an_instance_with_a_door(self):
        spaces = hand_spaces.layer_spaces({"schema": 3, "spaces": {"space:a": {"display": "legendhome"}}}, {})
        self.assertEqual(spaces["space:a"], {"display": "instance", "portals": {"front": {"look": "door"}}})


if __name__ == "__main__":
    unittest.main()
