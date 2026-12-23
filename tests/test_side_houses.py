"""A settlement's own side on the open land (FEAT.271 step 1b, bake/side_pieces/side_houses.py) on synthetic maps: rules any correct map satisfies.

The contract: no kit module (a wall kit's, a cave kit's or a wall look's piece) is laid on a side of a room of the open land whose cause is a town's
own side (KitFace's `town`); the side is a row of house models, the town wall's modules, the words' course, or nothing.

    python3 -m unittest tests.test_side_houses
"""
import math
import unittest

import numpy as np

from bake.side_pieces import city_ring as cr
from bake.coarse_plan import plan_world as pw
from bake.side_pieces import gap_rule
from bake.side_pieces import side_census as census
from bake.side_pieces import side_compose as sc
from bake.side_pieces import side_houses as sh
from bake.side_pieces import side_kits as sk
from bake.side_pieces import side_pieces as sp
from tests.test_side_kits import closed, ground_of, room, stone

KIT_DIRS = ("kit:wallkits/", "kit:cavekit/", "kit:dungeonkit/", "kit:look/")       # the kit modules (side_kits.file_of(), PACKS)


def town(**more):
    """KitFace.of()'s face of a town's own side (FIX.530's town wall: cause building, `town`)."""
    return dict(stone("building"), town=True, **more)


def village(text="This village is formed by little houses of hobbits.", across_text="", name="The Village", low=None, rows=None):
    """A town room t (CITY) with a road r south of it: their shared side and t's three other sides are the town's own (`town` on every face)."""
    rooms = {"t": dict(room(0, 0, "CITY"), name=name, text=text), "r": dict(room(0, -1, "ROAD"), name="The Road", text=across_text)}
    face = town(low=low) if low else town()
    edges = [closed("r", "north", "t", "south", kit_a=dict(face), kit_b=dict(face), closure_a={"kind": "stone"}, closure_b={"kind": "stone"})]
    edges += [closed("t", s, kit_a=dict(face), closure_a={"kind": "stone"}) for s in ("north", "east", "west")]
    edges += [closed("r", s) for s in ("east", "south", "west")]
    return rooms, edges


def laid(rooms, edges, ground, area="the Shire"):
    """tests.test_side_kits.laid() with the rooms' area (world["town_edge"], side_city.town_edges()): the people of a row (ADR 0126)."""
    world = pw.make_world(rooms)
    world["plates"], world["town_edge"] = {}, ({r: area for r in rooms}, {})
    composed = sc.compose(world, edges)
    doc = {"sides": composed["sides"], "runs": composed["runs"]}
    return composed, sp.verify(sp.run(world, edges, doc, ground), world, edges, doc, ground)


def flat():
    return ground_of(lambda X, Y: np.full(X.shape, 10.0))


def kit_modules(ps):
    return [p for p in ps if str(p.mesh).startswith(KIT_DIRS)]


class OpenSides(unittest.TestCase):
    def side(self):
        return sp.Geo("t:south|", (0.0, 0.0), (16.0, 0.0), (0.0, -1.0), -2.0, 2.0, sc.run_course("t:south|", 1, 4.0))

    def house(self, g, u):
        file = sh.PICKS["hobbit"][0]
        _, size = sh.scale_of(file)
        return cr.place(sp, g, file, "kit_wall", *g.xy(u, -(sh.BACK + size[2] / 2.0)), sh.front_of(g, {"face": "a"}), size, 0.0)

    def fence(self, g, low, high):
        return [sp.Piece(g, "fence", "core", u + 1.0, 0.0, 0.1, 1.0, 1.9, 0.0, (0, 0, 0), 0.0, 0.0, "fence") for u in np.arange(low, high - 0.5, 2.0)]

    def widest(self, g, ps):
        return census.crossing_widest(sp, g, ps, 1.0, [], [])

    def test_a_house_with_its_back_on_the_line_closes_the_line(self):
        g = self.side()
        house = self.house(g, 4.0)
        _, middle, deep = census.body(g, house)
        self.assertAlmostEqual(middle + deep, -sh.BACK, places=2)
        self.assertLess(self.widest(g, [house] + self.fence(g, 8.0, 16.0)), gap_rule.GAP_MOST)

    def test_a_house_and_nothing_beside_it_leave_the_side_open(self):
        g = self.side()
        self.assertGreater(self.widest(g, [self.house(g, 4.0)]), 7.0)

    def test_a_house_across_the_room_closes_no_line(self):
        g = self.side()
        house = self.house(g, 4.0)
        house.x, house.y = g.xy(house.u, -12.0)
        self.assertGreaterEqual(self.widest(g, [house] + self.fence(g, 8.0, 16.0)), gap_rule.GAP_MOST)


class Decide(unittest.TestCase):
    def world(self, rooms):
        return {"rooms": rooms}

    def test_houses_where_the_words_name_houses_or_a_village(self):
        rooms, edges = village()
        self.assertEqual(sh.decide(self.world(rooms), edges[0]), sh.ROW)
        rooms, edges = village("A narrow road runs through a small village.")
        self.assertEqual(sh.decide(self.world(rooms), edges[0]), sh.ROW)
        rooms, edges = village("A narrow road runs through a small elven village.")
        self.assertEqual(sh.decide(self.world(rooms), edges[0]), sh.ROW)                 # the elven cottage and house (FIX.734), never a Mannish one

    def test_a_wall_where_the_sides_own_words_name_one(self):
        rooms, edges = village(across_text="High walls rise up in the north.")
        self.assertEqual(sh.what(self.world(rooms), edges[0]), sh.WALL_COURSE)
        self.assertEqual(sh.decide(self.world(rooms), edges[0]), sh.WALL_COURSE)     # the land's wall course, never the ring's modules (ring_inner)
        from bake.side_pieces import side_compose as sc
        self.assertIn(sh.WALL_COURSE, sc.CATALOGUE)

    def test_the_sides_own_course_ruins_and_else_open(self):
        rooms, edges = village()
        self.assertIsNone(sh.decide(self.world(rooms), edges[0], named={"fence"}))          # the side's words: side_compose's named course
        rooms, edges = village("Only the rundown ruins of the village remain. The halflings made a home here.")
        self.assertEqual(sh.decide(self.world(rooms), edges[0]), sh.RUIN_COURSE)          # ruins before houses
        rooms, edges = village("The road bends from the east toward the north.", name="A Bend")
        self.assertEqual(sh.decide(self.world(rooms), edges[0]), sh.OPEN)                 # Fable E1

    def test_other_sides_keep_side_kits_verdict(self):
        rooms, edges = village()
        world = self.world(rooms)
        plain = dict(edges[0], kit_a=stone("building"), kit_b=stone("building"))           # a building's wall: no `town`
        self.assertEqual(sh.decide(world, plain), sk.decide(world, plain))
        rooms, edges = village(low=1.6)                                # an open place's low parapet (FIX.530)
        self.assertEqual(sh.decide(self.world(rooms), edges[0]), "lay")
        self.assertEqual(sh.decide(dict(world, framed=True), edges[0]), "lay")           # a frame's storey: an instance, a miniature
        for kind in ("held", "small"):                                                     # Hobbiton's rooms; a room drawn smaller than its cell
            self.assertEqual(sh.decide(dict(world, town_rows={kind: {"t"}}), edges[0]), "lay", kind)
        rooms, edges = village()
        rooms["t"]["terrain"] = "FIELD"                                                    # no town room among its faces
        self.assertEqual(sh.decide(self.world(rooms), edges[0]), "lay")

    def test_the_people_of_the_words_then_the_area(self):
        world = {"rooms": {"h": dict(room(0, 0, "CITY"), text="little houses of hobbits"), "e": dict(room(1, 0, "CITY"), text="a small elven village"),
                           "s": dict(room(2, 0, "CITY"), text="a village"), "d": dict(room(3, 0, "CITY"), text="a village"), "m": dict(room(4, 0, "CITY"), text="a village")},
                 "town_edge": ({"s": "the Shire", "d": "Dunland", "m": "Bree"}, {})}
        self.assertEqual([sh.people_of(world, r) for r in "hesdm"], ["mannish", "elven", "hobbit", "dunland", "mannish"])     # ADR 0126: hobbits by the Shire only; elves their own (FIX.734)

    def test_slots_fit_the_side_and_leave_busy_ends(self):
        self.assertEqual(len(sh.slots(0.0, 16.0)), 2)
        self.assertEqual(len(sh.slots(7.5, 16.0)), 1)
        self.assertEqual(sh.slots(0.0, 5.0), [])
        for u in sh.slots(0.0, 16.0):
            self.assertTrue(sh.WIDTH / 2.0 <= u <= 16.0 - sh.WIDTH / 2.0)


class Contract(unittest.TestCase):
    """No kit module on a town's own side of the open land, whatever its words say."""

    def test_no_kit_module_on_a_town_side(self):
        for text, across in (("little houses of hobbits", ""), ("a small village", "High walls rise up in the north."),
                             ("the rundown ruins of the village", ""), ("A road bends here.", "")):
            rooms, edges = village(text, across, name="A Place")
            composed, result = laid(rooms, edges, flat())
            for e in edges:
                if any((e.get("kit_" + k) or {}).get("town") for k in ("a", "b")):
                    self.assertEqual(kit_modules(result["pieces"].get(e["key"], [])), [], (text, e["key"]))
            for rule in ("T1", "T3", "T9"):
                self.assertEqual(result["failures"][rule], [], (text, rule))


class Row(unittest.TestCase):
    def test_houses_stand_in_the_town_room_backs_on_the_line_fronts_to_it(self):
        composed, result = laid(*village(), flat())
        key = "r:north|t:south"
        rec = composed["sides"][key]
        self.assertEqual((rec["blocker"], rec["row"]["kind"]), (sk.KIT, sh.HOUSES))
        houses = [p for p in result["pieces"][key] if sh.is_row_piece(p)]
        self.assertEqual(len(houses), 2)                                     # two to a side of one cell
        g = result["geos"][key]
        for p in houses:
            self.assertIn(p.mesh[4:], sh.PICKS["hobbit"])
            u, v = g.uv(p.x, p.y)
            self.assertGreater(v, 0.0)                                        # g's normal points out of face a's room r, into t (face b)
            door = (math.sin(p.yaw), -math.cos(p.yaw))                        # the model's +Z in the world (CaveKit.facing(), city_ring.place())
            self.assertGreater(door[0] * g.nx + door[1] * g.ny, 0.99)         # the front looks into t, away from the line
        self.assertFalse([p for p in result["pieces"].get(key, []) if p.role == "kit_post"])
        self.assertTrue(all(sh.is_row_piece(p) for p in result["pieces"]["t:north|"]))

    def test_the_back_is_on_the_line_and_the_foot_on_the_ground(self):
        composed, result = laid(*village(), flat())
        g = result["geos"]["t:north|"]
        for p in result["pieces"]["t:north|"]:
            s, (w, h, d) = sh.scale_of(p.mesh[4:])
            mid_v = g.uv(*_middle(p, s))[1]
            self.assertAlmostEqual(abs(mid_v), sh.BACK + d / 2.0, delta=0.05)
            self.assertLessEqual(p.z, 10.0 + 1e-6)                              # no air under it
        self.assertEqual(result["failures"]["T1"], [])

    def test_a_wall_is_the_lands_wall_course_never_a_ring_module(self):
        # s1125t: the ring's town-wall modules on 1122 S, a side no ring holds, broke test_place_walls' ring_inner (a ring piece only on a ring)
        composed, result = laid(*village("a small village", "High walls rise up in the north."), flat())
        self.assertEqual(composed["sides"]["r:north|t:south"]["blocker"], sh.WALL_COURSE)
        ps = result["pieces"].get("r:north|t:south") or []
        self.assertFalse([p for p in ps if p.mesh == "kit:" + cr.MODULE[cr.STONE][0]])
        self.assertEqual(kit_modules(ps), [])

    def test_ruins_are_the_ruin_course_and_nothing_named_is_open(self):
        composed, _ = laid(*village("Only the rundown ruins of the village remain."), flat())
        self.assertEqual(composed["sides"]["r:north|t:south"]["blocker"], sh.RUIN_COURSE)
        composed, result = laid(*village("A road bends here.", name="A Bend"), flat())
        self.assertEqual(composed["sides"]["r:north|t:south"].get("reason"), sh.OPEN)
        self.assertFalse(result["pieces"].get("r:north|t:south"))
        self.assertEqual(result["held"].get("r:north|t:south"), sh.OPEN)       # the room's old builders stand down

    def test_an_east_row_leaves_its_corner_to_a_south_row(self):
        composed, result = laid(*village(), flat())
        rec = composed["sides"]["t:east|"]
        self.assertEqual(sorted(rec["row"]["faces"][0]["busy"]), ["hi", "lo"])     # both corners: the room's north and south rows
        self.assertEqual(composed["sides"]["r:north|t:south"]["row"]["faces"][0]["busy"], [])

    def test_seeded_the_same_every_bake(self):
        one = [(k, p.mesh, p.x, p.y, p.z, p.yaw) for k, ps in sorted(laid(*village(), flat())[1]["pieces"].items()) for p in ps]
        two = [(k, p.mesh, p.x, p.y, p.z, p.yaw) for k, ps in sorted(laid(*village(), flat())[1]["pieces"].items()) for p in ps]
        self.assertEqual(one, two)


def _middle(p, s):
    """The world middle of house piece `p` drawn at scale `s` (city_ring.place(): the origin moved off the middle by the model's box)."""
    lo, hi = sk.box(p.mesh[4:])
    mid = (-(lo[0] + hi[0]) / 2.0 * s, -(lo[2] + hi[2]) / 2.0 * s)
    mx = mid[0] * math.cos(p.yaw) + mid[1] * math.sin(p.yaw)
    mz = -mid[0] * math.sin(p.yaw) + mid[1] * math.cos(p.yaw)
    return p.x - mx, p.y + mz


if __name__ == "__main__":
    unittest.main()
