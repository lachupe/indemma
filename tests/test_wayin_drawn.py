"""Fact wayin.drawn (E3, MAPEDIT.1314): what every way into a place draws is ONE word the bake writes on the way's row of
mouth_seats.json `drawn` (bake/planes/mouth_choice.py drawn_table(): cave mouths; bake/planes/entrance_fronts.py drawn_word(): models and fronts), and
the game only reads it (CaveMouth.look_of()). Before, seven yes/no tests in the game chose at load and an unmatched end drew nothing
(Tharbad's 11595 N, under its bridge and in its town: now the opening in the abutment, FIX.904).

Rules any map satisfies: every way into a place (an edge of kind `drawn` with its portal row) has exactly one word of DRAWN; `none` only
with a reason of the closed list WHY_NONE, and no other word carries one; the rules on made-up rows (a seated mouth a pocket, an unlaid
one the rock, at the water the water's rock, in a place's own frame the whole rock unless a town's, behind a waterfall its opening, a gem's
front or a hand's outside none nothing, a building's row its front, any other look a model). The verify's check `way_in_words` (step 7y) holds
the shipped file to the first two.

    python3 -m unittest tests/test_wayin_drawn.py
"""
import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake.planes import mouth_choice as mc  # noqa: E402
from bake.verification import world_rules  # noqa: E402
from bake.water import mouth_water  # noqa: E402


def edge(room, side, portal, cls="land", into="under", kind="drawn"):
    other = {"north": "south", "south": "north", "east": "west", "west": "east"}[side]
    return {"a": room, "b": "9" + room, "dir_a": side, "dir_b": other, "key": "%s:%s|9%s:%s" % (room, side, room, other), "kind": kind, "way_kind": "portal",
            "class_pair": "%s>%s/into-space" % (cls, into), "portal": dict({"face": "a", "space": "space:" + room}, **portal)}


CAVE = {"icon": "cave", "piece": "cut", "mouth": "outcrop"}


class Rules(unittest.TestCase):
    def word(self, e, doc=None, **kw):
        return mc.drawn_table([e], doc or {}, **kw)["%s:%s" % (e["a"], e["dir_a"])]

    def test_a_seated_mouth_is_its_pocket_and_an_unlaid_one_the_rock(self):
        self.assertEqual(self.word(edge("1", "north", CAVE), {"seats": {"1:north": [2.0, 0.0]}}), {"drawn": "pocket"})
        self.assertEqual(self.word(edge("1", "north", CAVE), {"seats": {"1:north": [2.0, 0.0]}, "unlaid": {"1:north": "a walk across"}}),
                         {"drawn": "knob"})
        self.assertEqual(self.word(edge("1", "north", CAVE)), {"drawn": "knob"}, "no seat: the rock on the land as it is")
        self.assertEqual(self.word(edge("1", "north", dict(CAVE, mouth=""), cls="indoors")), {"drawn": "pocket"},
                         "no setting value in a walled room: the opening in its wall")
        self.assertEqual(self.word(edge("1", "north", dict(CAVE, mouth="hole"))), {"drawn": "pocket"}, "the bake's hole: cut into the land")

    def test_a_rock_no_seat_was_tried_for_names_why(self):
        shut = dict(edge("1", "north", dict(CAVE, mouth="")), way_kind="open")
        self.assertEqual(self.word(shut), {"drawn": "knob", "untried": "the way is open, not a portal"})
        self.assertEqual(self.word(edge("1", "north", dict(CAVE, mouth=""))), {"drawn": "knob", "untried": "the portal's mouth is not set"})
        self.assertEqual(self.word(edge("1", "north", CAVE)), {"drawn": "knob"}, "a mouth the land stage tries")
        self.assertEqual(mc.untried_rows(mc.drawn_table([shut], {})), {"1:north": "the way is open, not a portal"})

    def test_water_and_frames(self):
        self.assertEqual(self.word(edge("1", "north", CAVE, cls="water")), {"drawn": "water_rock"}, "a room of water with no bridge over it")
        self.assertEqual(self.word(edge("1", "north", CAVE), {"unlaid": {"1:north": "water before the side"}}), {"drawn": "water_rock"})
        frames = {"space:place": {"rooms": {"1": []}}}
        self.assertEqual(self.word(edge("1", "north", CAVE), frames=frames), {"drawn": "free_rock"})
        town = edge("2", "east", {"icon": "town", "piece": "town", "space": "space:place"})
        table = mc.drawn_table([edge("1", "north", CAVE), town], {}, frames=frames)
        self.assertEqual(table["1:north"], {"drawn": "knob"}, "in a town's own frame the small rock, never the whole one")
        self.assertEqual(self.word(edge("1", "north", CAVE, cls="water"), frames=frames), {"drawn": "water_rock"})

    def test_a_front_leading_into_no_room_of_its_space_draws_nothing(self):
        """The user, MAPEDIT.83: "Remove the instance 'entrance', its a one way out. This may be a general rule btw": a space's front that
        leads into none of its rooms (its way out only, or no way there; bake_edges.gd mark_fronts() `in` false) has the word `none`, so
        every front the game draws has a word; a front that is a way in keeps the word of its way, and a front of none is no row."""
        frames = {"space:hill": {"rooms": {"5": []}, "front": {"room": "7", "dir": "north", "in": False}},
                  "space:cave": {"rooms": {"91": []}, "front": {"room": "1", "dir": "north", "in": True}},
                  "space:none": {"rooms": {"6": []}}}
        table = mc.drawn_table([edge("1", "north", CAVE)], {}, frames=frames)
        self.assertEqual(table["7:north"], {"drawn": "none", "why": mc.WAY_OUT_WHY})
        self.assertIn(mc.WAY_OUT_WHY, mc.WHY_NONE, "the reason is one of the closed list")
        self.assertEqual(table["1:north"], {"drawn": "knob"}, "a front that is a way in: its own way's word")
        self.assertEqual(mc.way_out_fronts(frames), ["7:north"])
        for space, row in frames.items():
            front = row.get("front")
            if front:
                self.assertIn("%s:%s" % (front["room"], front["dir"]), table, "every front has its word: %s" % space)

    def test_under_a_bridge_the_opening_in_the_abutment(self):
        """FIX.904, the user 2026-12-04: "Dark opening in the abutment" (over Fable's water_rock default): a cave way with no pocket from a
        room of water under a bridge's deck is the opening in the abutment; the rock at the waterline stays where no bridge stands."""
        fixed = {"7": {"kind": "bridge", "river": "1", "floor": 9.0}, "8": {"kind": "deck", "floor": 1.0}}
        self.assertEqual(self.word(edge("1", "north", CAVE, cls="water"), fixed=fixed), {"drawn": "abutment_opening"}, "the river a bridge spans")
        self.assertEqual(self.word(edge("1", "north", CAVE), {"unlaid": {"1:north": "under a bridge"}}), {"drawn": "abutment_opening"},
                         "the land stage's reason: under a bridge")
        self.assertEqual(self.word(edge("2", "north", CAVE, cls="water"), fixed=fixed), {"drawn": "water_rock"}, "another river: no bridge")
        self.assertEqual(self.word(edge("1", "north", CAVE, cls="water"), {"seats": {"1:north": [2.0, 0.0]}}, fixed=fixed), {"drawn": "pocket"},
                         "a pocket the land stage seated stays its pocket")
        # in a place's own frame: a dry room of the frame straight over the room of water is its deck (Tharbad's On the Bridge over 11595)
        frames = {"space:town": {"rooms": {"1": [2.5, -3.5, 1, 1, -1, 0, 1, "----", "open", "WATER", "river", ""],
                                           "3": [2.5, -3.5, 1, 1, 0, 0, 1, "k-k-", "open", "CITY", "", ""],
                                           "4": [3.5, -3.5, 1, 1, -1, 0, 1, "----", "open", "WATER", "river", ""]}}}
        self.assertEqual(mc.under_decks(None, frames), {"1"})
        town = edge("5", "east", {"icon": "town", "piece": "town", "space": "space:town"})
        table = mc.drawn_table([edge("1", "north", CAVE, cls="water"), edge("4", "north", CAVE, cls="water"), town], {}, frames=frames)
        self.assertEqual((table["1:north"], table["4:north"]), ({"drawn": "abutment_opening"}, {"drawn": "water_rock"}))
        self.assertIn("abutment_opening", mc.MOUTHS)

    def test_a_way_out_of_a_room_under_the_water_is_its_rock_whatever_the_land_stage_says(self):
        for doc in ({}, {"unlaid": {"1:west": "under the water"}}, {"unlaid": {"1:west": "water before the side"}},
                    {"unlaid": {"1:west": "the room has no plate on the land"}}, {"seats": {"1:west": [2.0, 0.0]}}):
            self.assertEqual(self.word(edge("1", "west", CAVE, cls="underwater"), doc), {"drawn": "knob"}, doc)

    def test_the_land_stage_seats_no_mouth_under_the_water_even_where_the_plate_has_no_water_yet(self):
        for plate in ({"c": [0, 0]}, {"c": [0, 0], "water": 1.0}):
            self.assertEqual(mouth_water.excluded({"ground": "underwater"}, plate, {}, None), mouth_water.UNDER, plate)

    def test_falls_and_none(self):
        self.assertEqual(self.word(edge("1", "west", CAVE), falls={"1": "w"}), {"drawn": "fall_opening"})
        self.assertEqual(self.word(edge("1", "west", CAVE), {"unlaid": {"1:west": "behind a waterfall"}}), {"drawn": "fall_opening"})
        self.assertEqual(self.word(edge("1", "west", CAVE, cls="water"), {"unlaid": {"1:west": "the room has no plate on the land"}}),
                         {"drawn": "water_rock"}, "a room of a place's own frame has no plate on the land: its rock all the same (with no deck over it)")
        self.assertEqual(self.word(edge("1", "west", {"icon": "town", "piece": "", "gem": "gem.x"})), {"drawn": "none", "why": "a gem is its front"})
        self.assertEqual(self.word(edge("1", "west", dict(CAVE, piece="", gem="gem.x"))), {"drawn": "none", "why": "a gem is its front"})
        self.assertEqual(self.word(edge("1", "west", CAVE), outside={"space:1"}), {"drawn": "none", "why": "a hand's outside: none"})

    def test_models_and_fronts(self):
        self.assertEqual(self.word(edge("1", "east", {"icon": "hut", "piece": "hut"})), {"drawn": "model"})
        self.assertEqual(self.word(edge("1", "east", {"icon": "ship", "piece": "ship"}, cls="underwater")), {"drawn": "model"},
                         "a sunken ship's model stands under the water all the same")
        self.assertEqual(self.word(edge("1", "east", {"icon": "hut", "piece": "hut"}), {"buildings": {"1:east": {"piece": "hut"}}}),
                         {"drawn": "front"})
        for piece in ("window", "door", "course"):
            self.assertEqual(self.word(edge("1", "east", {"icon": "house", "piece": piece})), {"drawn": "front"}, piece)
        self.assertEqual(self.word(edge("1", "east", {"icon": "cave", "piece": "window", "mouth": "hump"})), {"drawn": "front"},
                         "a miniature's window is its rooms', never a mouth")

    def test_a_bank_way_up_is_the_waters_rock_and_one_way_edges_have_no_row(self):
        table = mc.drawn_table([], {"banks": {"5:up": {"side": "east", "sill": 0.5}}})
        self.assertEqual(table, {"5:east": {"drawn": "water_rock"}})
        seated = mc.drawn_table([], {"banks": {"5:up": {"side": "east", "sill": 0.5}}, "seats": {"5:east": [-1.5, 0.0]}})
        self.assertEqual(seated, {"5:east": {"drawn": "pocket"}}, "a bank way the land stage seated in its bank's face: the inset (FIX.645)")
        lone = edge("1", "north", {})
        lone["portal"] = {}
        self.assertEqual(mc.drawn_table([lone], {}), {})
        self.assertEqual(mc.one_ways([lone]), [lone["key"]])

    def test_a_ring_gate_that_hangs_its_own_gate_is_none_with_the_sides_reason(self):
        e = {"a": "10", "b": "20", "dir_a": "west", "dir_b": "east", "key": "10:west|20:east", "kind": "drawn",
             "class_pair": "city>land/into-space",
             "portal": {"face": "a", "space": "space:west", "look": "model", "piece": "waymark",
                        "spaces": [{"face": "b", "space": "space:town", "look": "model", "icon": "waymark"}],
                        "by_space": {"space:town": {"piece": "waymark"}}}}
        frames = {"space:town": {"rooms": {"10": [10.0, 0.0, 1.0, 1.0, 0]}},
                  "space:west": {"rooms": {"20": [9.0, 0.0, 1.0, 1.0, 0]}}}
        sides = {"10:west|20:east": {"leaf": {"kind": "palisade_gate"},
                                     "faces": {"a": {"room": "10", "dir": "west"}, "b": {"room": "20", "dir": "east"}}}}
        courses = {"space:town": [{"parts": [{"kind": "palisade", "points": [[10.0, -2.0], [10.0, 2.0]],
                                              "assembly": "town-gate", "beyond": "space:west", "reason": "test"}]}]}
        table = mc.drawn_table([e], {}, frames=frames, sides=sides, courses=courses)
        self.assertEqual(table["10:west"], {"drawn": "none", "why": mc.SIDE_WHY})
        self.assertEqual(table["20:east"], {"drawn": "none", "why": mc.SIDE_WHY})
        no_assembly = {"space:town": [{"parts": [{"kind": "stone", "points": [[10.0, -2.0], [10.0, 2.0]], "reason": "test"}]}]}
        plain = mc.drawn_table([e], {}, frames=frames, sides=sides, courses=no_assembly)
        self.assertEqual(plain["10:west"], {"drawn": "model"})
        self.assertEqual(plain["20:east"], {"drawn": "model"})
        no_leaf = {"10:west|20:east": {"leaf": {"kind": "none"}, "faces": sides["10:west|20:east"]["faces"]}}
        bare = mc.drawn_table([e], {}, frames=frames, sides=no_leaf, courses=courses)
        self.assertEqual(bare["10:west"], {"drawn": "model"})
        self.assertEqual(bare["20:east"], {"drawn": "model"})
        one_sided = {"10:west|20:east": {"leaf": {"kind": "palisade_gate"},
                                         "faces": {"a": {"room": "10", "dir": "west", "leafless": True},
                                                   "b": {"room": "20", "dir": "east"}}}}
        half = mc.drawn_table([e], {}, frames=frames, sides=one_sided, courses=courses)
        self.assertEqual(half["10:west"], {"drawn": "model"})
        self.assertEqual(half["20:east"], {"drawn": "none", "why": mc.SIDE_WHY})

    def test_a_portal_with_several_faces_gets_a_row_for_each_drawn_face(self):
        e = {"a": "10", "b": "20", "dir_a": "west", "dir_b": "east", "key": "10:west|20:east", "kind": "drawn",
             "class_pair": "under>land/into-space",
             "portal": {"face": "a", "space": "space:west", "look": "door", "piece": "door",
                        "spaces": [{"face": "b", "space": "space:east", "look": "model", "icon": "waymark"}],
                        "by_space": {"space:east": {"piece": "waymark"}}}}
        table = mc.drawn_table([e], {})
        self.assertEqual(table, {"10:west": {"drawn": "front"}, "20:east": {"drawn": "model"}})
        self.assertEqual([k for k, _e, _p in mc.ways_in([e])], ["10:west", "20:east"])
        hidden = dict(e, portal=dict(e["portal"], spaces=[{"face": "b", "space": "space:east", "look": "none"}]))
        self.assertEqual(mc.drawn_table([hidden], {}), {"10:west": {"drawn": "front"}})
        self.assertEqual([k for k, _e, _p in mc.ways_in([hidden])], ["10:west"])

    def test_a_secondary_face_never_takes_the_row_of_another_edges_primary(self):
        first = {"a": "10", "b": "20", "dir_a": "west", "dir_b": "east", "key": "10:west|20:east", "kind": "drawn",
                 "class_pair": "under>land/into-space",
                 "portal": {"face": "a", "space": "space:west", "look": "door", "piece": "door",
                            "spaces": [{"face": "b", "space": "space:east", "look": "model", "icon": "waymark"}],
                            "by_space": {"space:east": {"piece": "waymark"}}}}
        second = {"a": "20", "b": "30", "dir_a": "east", "dir_b": "west", "key": "20:east|30:west", "kind": "drawn",
                  "class_pair": "land>under/into-space",
                  "portal": {"face": "a", "space": "space:other", "look": "door", "piece": "door"}}
        self.assertEqual([k for k, _e, _p in mc.ways_in([first, second])], ["10:west", "20:east", "20:east"])
        self.assertEqual(mc.drawn_table([first, second], {}), {"10:west": {"drawn": "front"}, "20:east": {"drawn": "front"}})


class World(unittest.TestCase):
    """The rule of the baked file: every way into a place has exactly one word, `none` only with a reason of the closed list."""

    def faults(self, drawn):
        return world_rules.way_in_word_faults([edge("1", "north", CAVE)], drawn)

    def test_every_way_in_has_exactly_one_word(self):
        self.assertEqual(self.faults({"1:north": {"drawn": "knob"}}), [])
        self.assertEqual(self.faults({}), ["1:north: no word"])
        self.assertEqual(self.faults({"1:north": {"drawn": "hump"}}), ["1:north: hump"])
        self.assertEqual(self.faults({"1:north": "knob"}), ["1:north: knob"])

    def test_none_only_with_a_reason_of_the_closed_list(self):
        self.assertEqual(self.faults({"1:north": {"drawn": "none", "why": mc.WAY_OUT_WHY}}), [])
        self.assertEqual(self.faults({"1:north": {"drawn": "none", "why": "lost"}}), ["1:north: none because lost"])
        self.assertEqual(self.faults({"1:north": {"drawn": "knob", "why": mc.WAY_OUT_WHY}}), ["1:north: knob because " + mc.WAY_OUT_WHY])


if __name__ == "__main__":
    unittest.main()
