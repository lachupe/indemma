import unittest

from bake.layout import layout_spaces
from bake.layout.map_state import MapState
from bake.tools.room_facts_fixture import catalogue_of

SETTINGS = {"space_cut": 3, "give_way": 0.8, "model_cells": 2, "storey_levels": 8, "detached_rooms": 6, "raised_reach": 3}


def room(at, exits=None, name="Room", terrain="FIELD", said=""):
    return {"name": name, "map_position_enu": list(at), "fields": {"terrain": [terrain], "description": [said]},
            "exits": {d: {"outgoing": [t], "flags": []} for d, t in (exits or {}).items()}}


def placed(rooms, positions=None, bridges=()):
    state = MapState(catalogue_of({"rooms": rooms}), positions, dict(SETTINGS))
    state.bridges = set(bridges)
    layout_spaces.apply_spaces(state, {}, {})
    return state


class ByHand(unittest.TestCase):
    def test_a_hand_position_moves_a_world_room_and_its_cell(self):
        state = placed({"1": room((0, 0, 0)), "2": room((5, 5, 0))}, {"1": {"at": [3.0, 4.0, 0.0]}})
        self.assertEqual((state.cell_of("1"), state.moved["1"]["by"], state.world_cells.get((3, 4, 0)), state.world_cells.get((0, 0, 0))),
                         ((3, 4, 0), "hand", ["1"], None))

    def test_a_hand_size_growing_north_east_takes_the_cells_beside(self):
        state = placed({"1": room((0, 0, 0))}, {"1": {"size": {"cells": [2.0, 2.0], "grow": "ne"}}})
        self.assertEqual((state.centre_of("1"), sorted(cell for cell, there in state.world_cells.items() if "1" in there)),
                         ((0.5, 0.5), [(0, 0, 0), (0, 1, 0), (1, 0, 0), (1, 1, 0)]))


class Detached(unittest.TestCase):
    def test_a_room_drawn_away_from_the_side_it_opens_onto_comes_back_beside_it(self):
        state = placed({"0": room((-1, 0, 0), {"east": "1"}), "1": room((0, 0, 0), {"east": "2", "west": "0"}), "2": room((6, 0, 0), {"west": "1"})})
        self.assertEqual((state.cell_of("2"), state.moved["2"]["rule"]), ((1, 0, 0), "across the side it opens onto"))

    def test_a_group_bigger_than_the_rule_allows_stays_where_it_was_drawn(self):
        rooms = {"1": room((0, 0, 0), {"east": "2"}), "2": room((10, 0, 0), {"west": "1", "east": "3"})}
        for n in range(3, 10):
            rooms[str(n)] = room((8 + n, 0, 0), {"west": str(n - 1), "east": str(n + 1)} if n < 9 else {"west": str(n - 1)})
        self.assertEqual(placed(rooms).cell_of("2"), (10, 0, 0))

    def test_a_stacking_room_up_a_way_stands_over_its_room(self):
        state = placed({"0": room((-1, 0, 0), {"east": "1"}), "1": room((0, 0, 0), {"up": "2", "west": "0"}),
                        "2": room((4, 4, 3), {"down": "1"}, name="The Tower Top")})
        self.assertEqual((state.cell_of("2"), state.moved["2"]["rule"]), ((0, 0, 1), "over its way up"))


class OnlyWay(unittest.TestCase):
    def test_an_indoor_room_led_to_only_up_is_the_cellar_under_its_room(self):
        state = placed({"1": room((0, 0, 0), {"down": "2"}), "2": room((0, 0, -1), {"up": "1"}, terrain="INDOORS")},
                       {"2": {"at": [7.0, 7.0, -1.0]}})
        self.assertEqual(state.cell_of("2"), (7, 7, -1))
        state = placed({"1": room((0, 0, 0), {"down": "2"}), "2": room((0, 0, -3), {"up": "1"}, terrain="INDOORS")})
        self.assertEqual((state.cell_of("2"), state.moved["2"]["rule"]), ((0, 0, -1), "under its way up"))

    def test_a_room_up_a_tree_led_to_only_down_is_the_crown_over_its_foot(self):
        state = placed({"1": room((0, 0, 0), {"up": "2"}), "2": room((0, 0, 4), {"down": "1"}, name="Treetop")})
        self.assertEqual((state.cell_of("2"), state.moved["2"]["rule"]), ((0, 0, 1), "over its way down, up its tree"))


class RiversUnder(unittest.TestCase):
    def test_a_river_between_two_waters_runs_under_the_bridge_between_them(self):
        rooms = {"a": room((0, 0, 0), {"east": "r"}, terrain="WATER"), "b": room((2, 0, 0), {"west": "r"}, terrain="WATER"),
                 "x": room((1, 0, 0), name="A Bridge"), "r": room((1, 0, -1), {"west": "a", "east": "b"}, terrain="WATER")}
        state = placed(rooms, bridges=("x",))
        self.assertEqual((state.under.get("r"), state.cell_of("r"), sorted(state.world_cells[(1, 0, 0)])), (["x", "a", "b"], (1, 0, 0), ["r", "x"]))

    def test_waters_joined_to_each_other_take_no_river_under(self):
        rooms = {"a": room((0, 0, 0), {"east": "r", "south": "b"}, terrain="WATER"), "b": room((2, 0, 0), {"west": "r"}, terrain="WATER"),
                 "x": room((1, 0, 0), name="A Bridge"), "r": room((1, 0, -1), {"west": "a", "east": "b"}, terrain="WATER")}
        self.assertEqual(placed(rooms, bridges=("x",)).under, {})


if __name__ == "__main__":
    unittest.main()
