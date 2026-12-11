import unittest

from bake.layout import layout_spaces, storey_fit
from bake.layout.map_state import MapState
from bake.tools.room_facts_fixture import catalogue_of

SETTINGS = {"space_cut": 3, "give_way": 0.8, "model_cells": 2, "storey_levels": 8, "detached_rooms": 6, "raised_reach": 3}


def room(at, exits=None, name="Room"):
    return {"name": name, "map_position_enu": list(at),
            "exits": {d: {"outgoing": [t], "flags": []} for d, t in (exits or {}).items()}}


def laid(rooms, members, positions=None, **entry):
    state = MapState(catalogue_of({"rooms": rooms}), positions, dict(SETTINGS))
    layout_spaces.apply_spaces(state, {"space:a": dict({"rooms": members, "front": "9 east"}, **entry)}, {})
    return state, state.spaces["space:a"]


def tower():
    return {"9": room((-1, 0, 0), {"east": "1"}), "1": room((0, 0, 0), {"west": "9", "east": "3", "up": "2"}),
            "3": room((3, 0, 0), {"west": "1", "up": "4"}), "2": room((0, 0, 9), {"down": "1", "east": "4"}),
            "4": room((1, 0, 9), {"west": "2", "down": "3"})}


class Storeys(unittest.TestCase):
    def test_a_storey_up_stands_over_the_room_its_way_leaves(self):
        rooms = {"9": room((-1, 0, 0), {"east": "1"}), "1": room((0, 0, 0), {"west": "9", "up": "2"}),
                 "2": room((5, 5, 0), {"down": "1"})}
        state, record = laid(rooms, ["1", "2"])
        self.assertEqual((state.local["1"], state.local["2"], record["storeys"]), ((0, 0, 0), (0, 0, 1), 2))

    def test_the_storey_on_the_frames_level_is_laid_first(self):
        rooms = {"9": room((-1, 0, 0), {"east": "1"}), "2": room((4, 4, 3), {"down": "1"}),
                 "1": room((0, 0, 0), {"west": "9", "up": "2"})}
        state, _ = laid(rooms, ["2", "1"])
        self.assertEqual((state.local["1"], state.local["2"]), ((0, 0, 0), (0, 0, 1)))

    def test_a_storey_its_ways_cannot_seat_takes_the_level_they_vote_for(self):
        state, record = laid(tower(), ["1", "3", "2", "4"])
        self.assertEqual(record["fallbacks"], [{"rooms": ["2", "4"], "reason": "the way up from Room (3) does not come out over it",
                                                "level": -8}])
        self.assertEqual((state.local["2"], state.local["4"]), ((0, 0, 1), (1, 0, 1)))

    def test_a_storey_no_way_joins_takes_the_nearest_free_level(self):
        rooms = {"9": room((-1, 0, 0), {"east": "1"}), "1": room((0, 0, 0), {"west": "9"}), "5": room((0, 0, 0))}
        state, record = laid(rooms, ["1", "5"])
        self.assertEqual((state.local["5"], [row["reason"] for row in record["fallbacks"]]),
                         ((0, 0, 1), ["no way inside the space joins it to the entrance's storey"]))

    def test_the_front_level_is_the_level_of_the_room_entered(self):
        rooms = {"9": room((-1, 0, 0), {"east": "2"}), "2": room((0, 0, 4), {"west": "9", "down": "1"}),
                 "1": room((0, 0, 0), {"up": "2"})}
        state, record = laid(rooms, ["1", "2"])
        self.assertEqual((record["front_level"], state.local["2"]), (4, (0, 0, 4)))


    def test_a_storey_takes_the_level_most_of_its_ways_out_vote_for(self):
        state = MapState(catalogue_of({"rooms": {"1": room((0, 0, 0), {"up": "2"}), "2": room((0, 0, 9), {"down": "1"})}}), None,
                         dict(SETTINGS))
        self.assertEqual(storey_fit.storey_level(state, ["2"], {"1": (0, 0, 0)}, [("1", "2", 1)], 0), -8)


class HandPlaces(unittest.TestCase):
    def street(self):
        return {"9": room((-1, 0, 0), {"east": "1"}), "1": room((0, 0, 0), {"west": "9", "east": "3"}), "3": room((1, 0, 0), {"west": "1"})}

    def test_a_hand_place_in_the_frame_moves_the_room_there(self):
        state, _ = laid(self.street(), ["1", "3"], {"3": {"local": {"space": "space:a", "at": [2.5, 0, 0]}}})
        self.assertEqual((state.local["3"], tuple(float(v) for v in state.centres["3"]), state.stacked["3"], state.moved["3"]["by"]),
                         ((2, 0, 0), (2.5, 0.0), (1, 0, 0), "hand"))

    def test_a_hand_place_made_in_another_frame_is_stale_and_the_room_stays(self):
        state, _ = laid(self.street(), ["1", "3"], {"3": {"local": {"space": "space:b", "at": [5, 0, 0]}}})
        self.assertEqual((state.local["3"], [(row["room"], row["reason"]) for row in state.stale]), ((1, 0, 0), [("3", "frame_undefined")]))

    def test_a_hand_place_whose_base_moved_is_noted(self):
        state, _ = laid(self.street(), ["1", "3"], {"3": {"local": {"space": "space:a", "at": [4, 0, 0], "was": [7, 0, 0]}}})
        self.assertEqual((state.local["3"], [row["text"] for row in state.base_moved]),
                         ((4, 0, 0), ["the base of the room moved from (7, 0, 0) to (1, 0, 0) in space:a; the hand's position still applies"]))

    def test_a_hand_size_in_the_frame_grows_to_the_north_east(self):
        state, record = laid(self.street(), ["1", "3"], {"3": {"local": {"space": "space:a", "at": [1, 0, 0]},
                                                              "size": {"in": "local", "cells": [2, 2], "grow": "ne"}}})
        self.assertEqual((state.local["3"], tuple(float(v) for v in state.centres["3"]), sorted(record["box"].items())),
                         ((1, 0, 0), (1.5, 0.5), [("high", (2, 1, 0)), ("low", (0, 0, 0))]))


class Perch(unittest.TestCase):
    def test_an_open_space_lays_its_rooms_in_a_line_from_its_foot(self):
        rooms = {"9": room((-1, 0, 0), {"east": "1"}), "1": room((0, 0, 0), {"west": "9", "up": "2"}),
                 "2": room((0, 0, 1), {"down": "1", "up": "3"}), "3": room((0, 0, 2), {"down": "2"})}
        state = MapState(catalogue_of({"rooms": rooms}), None, dict(SETTINGS))
        layout_spaces.apply_spaces(state, {}, {"space:a": {"members": ["1", "2", "3"], "own": ["1", "2", "3"], "front": "9 east",
                                                           "origin": "rule", "family": "tree", "depth": 0, "open": True}})
        self.assertEqual([state.local[r] for r in ("1", "2", "3")], [(0, 0, 0), (1, 0, 0), (2, 0, 0)])


if __name__ == "__main__":
    unittest.main()
