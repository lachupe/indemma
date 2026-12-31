# tier: fast
"""The inside of a tree's trunk (MAPEDIT.891): which space is one, who draws it, what is over it, and the round wooden hollow, on made-up rooms."""
import json
import os
import sys
import unittest
from unittest import mock

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [ROOT, os.path.join(ROOT, "tools")]
import readings_skies  # noqa: E402

from bake.cave_shell import frame_rule, masonry, mesh, rooms, step, surface, trunk_hollow  # noqa: E402
from bake.cave_shell.field import StoreyField  # noqa: E402
from bake.edges import door_look, frames, records  # noqa: E402
from bake.room_rules import trunks  # noqa: E402
from tests.test_cave_shell import place, room  # noqa: E402
from tests.test_edges_doors import door, piece, table, world  # noqa: E402

SPACE = "space:made-up-trunk"
INSIDE = "Inside this fallen tree the wood is soft."
COVERED = {"sky": "roofed", "environment": "interior"}
NORTH_SOUTH = (True, (0.0, 1.0))
WOOD = ("wood", "wood")


def framed(said, covered="12"):
    step_ = trunk_world(said, covered)
    step_.records = records.Records(step_)
    return frames.frames(step_)[SPACE]


def trunk_world(said, covered=("1", "2")):
    step_ = world({"1": {"north": door(["2"]), "south": door(["3"])}, "2": {"south": door(["1"])}, "3": {"north": door(["1"])}},
                  [("1", "north", "2")], said=said, terrain="BRUSH", hand={rid: dict(COVERED) for rid in covered})
    for at, rid in enumerate("12"):
        piece(step_, rid).update(frame=SPACE, space=SPACE, cell=[0, at, 0])
    step_.layout.spaces = {SPACE: {"space": SPACE, "display": "instance", "has_display": True, "icon": "", "family": "enclosed", "members": ["1", "2"], "front": "",
                                   "claimed": [], "has_claimed": False, "front_way": {"room": "", "to": "", "dir": ""}, "footprints": []}}
    return step_


class WhichSpaceIsATrunk(unittest.TestCase):
    def test_a_covered_space_of_trunk_hollows_only_is_the_shells(self):
        frame = framed({"1": INSIDE, "2": INSIDE})
        self.assertTrue(frame_rule.shell_takes(frame))
        self.assertEqual(frame["trunks"], {rid: {"lying": True, "axis": [0.0, 1.0]} for rid in "12"})

    def test_a_space_with_another_room_or_an_open_sky_is_not(self):
        for said, covered in (({"1": INSIDE, "2": "A glade."}, "12"), ({"1": INSIDE, "2": INSIDE}, "1")):
            self.assertFalse(frame_rule.shell_takes(framed(said, covered)))

    def test_a_space_without_a_trunk_says_nothing_of_one(self):
        frame = framed({})
        self.assertFalse({"trunks", "hollow"} & set(frame))


class TheChamberByTheEastRoad(unittest.TestCase):
    def test_the_chamber_inside_the_tree_is_an_instance_of_its_own_under_ground(self):
        with open(os.path.join(ROOT, "data/overlays/layout_hand.json"), encoding="utf-8") as handle:
            layer = json.load(handle)
        space = layer["spaces"]["space:at-the-base-of-a-large-tree"]
        self.assertEqual(("instance", ["mume:8322764"]), (space["display"], space["rooms"]))
        self.assertEqual("underground", layer["rooms"]["mume:8322764"]["sky"])


class WhoDrawsIt(unittest.TestCase):
    def forms(self, frame, answers):
        with mock.patch.object(masonry.hall_owner, "settled", return_value={}), mock.patch.object(masonry.hall_owner, "own_words", return_value=()):
            return masonry.Masonries({1: "k:1"}, answers, frozenset()).among({"edges": [], "doors": {}, "world": {}, "frames": {SPACE: dict(frame, rooms={"1": [0] * 12})}})

    def test_the_shell_draws_a_built_room_of_a_trunk_space_alone(self):
        built = {"k:1": {"drawer": "kit"}}
        self.assertEqual(self.forms({"hollow": trunks.HOLLOW}, built).form(1), "natural")
        self.assertEqual(self.forms({}, built).form(1), masonry.BUILT)

    def test_a_form_the_record_gives_the_shell_is_kept(self):
        cut = {"k:1": {"drawer": "shell", "finish": "rough"}}
        self.assertEqual(self.forms({"hollow": trunks.HOLLOW}, cut).form(1), "rough")


class ItsDoor(unittest.TestCase):
    def leaf(self, said):
        made, _ = table(trunk_world(said))
        return made.doors.look_of_face("1", "north")["leaf"]

    def test_a_door_nothing_names_is_planks_and_never_a_kits_or_a_hedge(self):
        self.assertEqual(self.leaf({"1": INSIDE, "2": INSIDE}), "plank")

    def test_a_door_with_a_look_of_its_own_keeps_it(self):
        self.assertEqual(door_look.leaf_of({"door": {"family": "cloth", "look": "cloth"}, "in_trunk": True}, {})["leaf"], "cloth")


class WhatIsOverIt(unittest.TestCase):
    def closed(self, spaces=(("k:1", "k:2"),), decided=(), rooms=(), **changed):
        mm = {i: {"name": "", "desc": INSIDE, "terrain": "BRUSH", "at": [0, i, 0], "exs": {"n": [2]} if i == 1 else {"s": [1]}, "flags": {}} for i in (1, 2)}
        mm[2].update(changed)
        out, _ = readings_skies.in_trunks(mm, {"k:1": 1, "k:2": 2}, spaces, dict(decided), dict(rooms), {})
        return sorted(key for key, row in out.items() if row.get("sky") == "roofed")

    def test_a_space_of_trunk_hollows_has_the_wood_over_it(self):
        self.assertEqual(self.closed(), ["k:1", "k:2"])

    def test_a_trunk_on_the_land_or_beside_another_room_keeps_its_sky(self):
        self.assertEqual(self.closed(spaces=()), [])
        self.assertEqual(self.closed(desc="A glade."), [])

    def test_the_games_flag_a_terrain_with_a_roof_and_a_stated_sky_win(self):
        self.assertEqual(self.closed(flags={"sundeath": "SUNDEATH"}), ["k:1"])
        self.assertEqual(self.closed(terrain="TUNNEL"), ["k:1"])
        self.assertEqual(self.closed(decided={"k:2": {"sky": "open"}}), ["k:1"])
        self.assertEqual(self.closed(rooms={"k:2": {"sky": "open"}}), ["k:1"])


class ItsSize(unittest.TestCase):
    def test_words_of_the_space_size_it_and_words_of_a_hole_do_not(self):
        for text, size in (("It opens into a surprisingly vast space.", 1), ("This space is so tight and cramped.", -1), ("There is not much room.", -1),
                           ("There are tiny holes and a large hole in the wall.", 0), ("Inside a huge oak.", 0)):
            self.assertEqual(trunks.size_of_text("", text), size, text)


def dug(rooms, ways=(), stubs=(), vertical=()):
    made = place(rooms, ways)
    made.stubs.extend(stubs)
    made.vertical.extend(vertical)
    trunk_hollow.dig(made)
    return made


def hollow(k, y, trunk=NORTH_SOUTH, desc=""):
    return room(k, 10, y, trunk=trunk, tree=WOOD, desc=desc)


class ItsLine(unittest.TestCase):
    def lines(self, places, exits):
        found = trunks.trunks_of({rid: ("", INSIDE, exits[rid], places[rid]) for rid in places})
        return {rid: found[rid].line(rid) for rid in places}

    def test_a_straight_trunk_has_one_line(self):
        self.assertEqual(self.lines({"1": (0, 0), "2": (0, 1)}, {"1": {"north": ["2"], "east": ["9"], "west": ["9"]}, "2": {"south": ["1"]}}),
                         {"1": (0.0, 1.0), "2": (0.0, 1.0)})

    def test_each_arm_of_a_bent_trunk_runs_its_own_way_and_the_bend_keeps_the_trunks(self):
        lines = self.lines({"1": (0, 0), "2": (0, 1), "3": (1, 1)}, {"1": {"north": ["2"]}, "2": {"south": ["1"], "east": ["3"]}, "3": {"west": ["2"]}})
        self.assertEqual((lines["1"], lines["3"]), ((0.0, 1.0), (1.0, 0.0)))
        self.assertLess(max(lines["2"]), trunks.ON_GRID)

    def test_the_ways_within_the_trunk_go_before_those_out_of_it(self):
        lines = self.lines({"1": (0, 0), "2": (0, 1), "3": (1, 1)},
                           {"1": {"north": ["2"], "south": ["1"], "east": ["8"], "west": ["9"]}, "2": {"south": ["1"], "east": ["3"], "west": ["9"]}, "3": {"west": ["2"]}})
        self.assertEqual((lines["1"], lines["2"]), ((0.0, 1.0), (1.0, 0.0)))


class ItsLoading(unittest.TestCase):
    def loaded(self, said):
        both = lambda value: {"1": value, "2": value}
        row = lambda y: [0.0, y, 1.0, 1.0, 0, 0.0, 1.0, "", "roofed", "BRUSH"]
        edge = {"key": "1|north", "a": "1", "b": "2", "dir_a": "north", "dir_b": "south", "exit_a": True, "exit_b": True, "passage": "level", "kind": "open"}
        return rooms.load_from({"frame": SPACE, "rows": {"1": row(0.0), "2": row(1.0)}, "mine": [edge], "pilot": {}, "doors": {},
                                "names": both({"name": "", "desc": "A dark place."}), "art": {}, "forms": both("natural"), "chambers": both(True), "trunks": said, "tight": {}, "spans": {},
                                "shown": False, "ceilings": {}, "envelopes": {}, "halls": {}, "floor_rows": [], "open_land": [], "bridges": [], "records": None, "index": {}})

    def test_the_edge_tables_trunk_reaches_the_shells_rooms(self):
        made = self.loaded({rid: {"lying": True, "axis": [0.0, 1.0]} for rid in "12"})
        for r in made.rooms.values():
            self.assertEqual((r.trunk, r.tree), (NORTH_SOUTH, WOOD))
            self.assertGreater(r.bore, 0.0)
        self.assertTrue(StoreyField(made, 0).trunk)
        self.assertFalse(StoreyField(self.loaded({}), 0).trunk)


class ItsHollow(unittest.TestCase):
    def pair(self):
        return dug([hollow(1, 10, desc="a vast space"), hollow(2, 11, desc="a cramped space")], [("1", "2")], [("1", (0, -1), "open", "9")])

    def test_a_vast_trunk_is_wider_and_higher_than_a_plain_one_and_a_tight_one_less(self):
        rows = [dug([hollow(1, 10, desc=desc)]).rooms["1"] for desc in ("a cramped space", "", "a vast space")]
        for part in ("bore", "ceiling"):
            sizes = [getattr(r, part) for r in rows]
            self.assertEqual(sizes, sorted(set(sizes)))

    def test_a_lying_trunk_is_a_tube_along_its_axis_and_a_standing_one_round(self):
        lying = trunk_hollow.shape(dug([hollow(1, 10)]).rooms["1"])
        self.assertGreater(lying[4], lying[3])
        self.assertEqual(lying[3], lying[5])
        self.assertTrue(trunk_hollow.shape(dug([hollow(1, 10, trunk=(False, ()))]).rooms["1"])[0])

    def test_a_hand_told_ceiling_stands(self):
        told = hollow(1, 10)
        told.ceiling = 5.0
        self.assertEqual(dug([told]).rooms["1"].ceiling, 5.0)

    def test_a_way_up_has_the_room_its_seat_needs(self):
        way = dug([hollow(1, 10, desc="a cramped space")], vertical=[("1", "up", 0.0, 0.0)]).rooms["1"]
        self.assertGreaterEqual(way.bore / 2.0, min(way.half) - 0.5)

    def test_its_mesh_is_closed_and_open_only_where_its_ways_are(self):
        made = self.pair()
        f = StoreyField(made, 0)
        self.assertEqual([len(edges) for edges in mesh.loose_edges(f, step.storey_parts(f, made, 0))], [0, 0])
        cx, cy = made.rooms["1"].centre
        reach = np.linspace(-1.0, 1.0, 21) * 8.0
        self.assertTrue((f(np.full(3, cx), np.array([cy, cy + 8.0, cy - 8.0])) < 0.0).all())
        self.assertTrue((f(np.full(21, cx - 8.0), cy + reach) > 0.0).all())
        self.assertTrue((f(np.full(21, cx + 8.0), cy + reach) > 0.0).all())

    def test_only_the_trunks_own_wall_stands_round_it_and_no_rock(self):
        f = StoreyField(self.pair(), 0)
        cap = step.storey_parts(f, f.place, 0)["cap"][0]
        self.assertLess(float(f(cap[:, 0], -cap[:, 2]).max()), trunk_hollow.WALL + mesh.EDGE_OUT + 0.2)

    def test_among_other_rooms_the_rock_stays(self):
        made = dug([hollow(1, 10), room(2, 10, 11)])
        self.assertFalse(StoreyField(made, 0).trunk)


class ItsWood(unittest.TestCase):
    def spread(self, trunk, along):
        f = StoreyField(dug([hollow(1, 10, trunk=trunk)]), 0)
        (cx, cy), n = f.place.rooms["1"].centre, 60
        at = np.zeros((n, 3)) + [cx + 1.5, 3.0, -cy]
        at[:, along] += np.linspace(-2.5, 2.5, n)
        return float(np.ptp(surface.wood(f, at[:, 0], at[:, 1], -at[:, 2])[:, 0]))

    def test_its_grain_runs_along_a_lying_trunk_and_up_a_standing_one(self):
        self.assertLess(self.spread(NORTH_SOUTH, 2), self.spread(NORTH_SOUTH, 0))
        self.assertLess(self.spread((False, ()), 1), self.spread((False, ()), 0))

    def test_among_other_rooms_its_own_room_shows_the_grain_and_the_others_the_rock(self):
        made = dug([hollow(1, 10), room(2, 10, 13)])
        f = StoreyField(made, 0)
        (x, y), (ox, oy) = made.rooms["1"].centre, made.rooms["2"].centre
        share = surface.in_wood(f, np.array([x, ox]), np.array([y, oy]))[:, 0]
        self.assertGreater(share[0], 0.95)
        self.assertLess(share[1], 0.05)


if __name__ == "__main__":
    unittest.main()
