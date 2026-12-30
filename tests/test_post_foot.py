"""The foot of a post over a room of a lower storey (bake/side_pieces/piece_footing.py over_lower_room(), FIX.1986).

    python3 -m unittest tests.test_post_foot
"""
import unittest
import unittest.mock
from types import SimpleNamespace

import numpy as np

from bake.coarse_plan import plan_world as pw
from bake.shared import grid
from bake.shared.grid import CELL_UNITS as CELL
from bake.side_pieces import piece_footing
from bake.side_pieces import side_frames as sf
from bake.side_pieces import side_kits as sk
from bake.side_pieces import side_pieces as sp
from tests import test_side_frames as tf
from tests import test_side_kits as tk

OWN = 0.0
UNDER_FLOOR = OWN - grid.LEVEL_HEIGHT
WALL_TOP = UNDER_FLOOR + grid.WALL_HEIGHT


def ground(low):
    """Ground at `low` everywhere over the lattice cells 0 to 2; the room of the storey below lies in the cell east of the post's."""
    g = sp.Ground(np.full((8, 16), low, np.float32), 0, 0, 2, 1, 8)
    g.under = piece_footing.rooms_under({"under": [0.5, -0.5, 1.0, 1.0, -1, 0.0, 1.0]}, 0)
    return g


def post(x=1.5):
    return SimpleNamespace(role="kit_post", u=0.0, x=(x - 0.5) * CELL, y=0.0, yaw=0.0, wr=0.6, r=0.01, z=OWN, h=5.0, lift=0.01, held_up=False)


class PostOverLowerRoom(unittest.TestCase):
    def seated(self, g, p=None):
        p = p or post()
        sk.seat({"k": [p]}, g)
        self.assertAlmostEqual(p.z + p.h, OWN + 5.0, 3, "its top stays")
        return p.z

    def test_a_post_drawn_into_the_room_below_stops_on_its_wall(self):
        self.assertAlmostEqual(self.seated(ground(UNDER_FLOOR + 1.0)), WALL_TOP, 3)

    def test_ground_over_the_wall_holds_the_post(self):
        self.assertAlmostEqual(self.seated(ground(-0.2)), -0.2, 3)

    def test_a_post_standing_on_its_floor_is_not_drawn_to_a_room_below(self):
        self.assertAlmostEqual(self.seated(ground(OWN - 1e-6)), OWN, 3)

    def test_a_post_over_no_room_goes_down_to_the_ground(self):
        self.assertAlmostEqual(self.seated(ground(-3.0), post(0.25)), -3.0, 3)

    def test_the_foot_is_never_over_the_posts_own_floor(self):
        g = ground(-2.0)
        g.under = [(x0, y0, x1, y1, floor, OWN + 1.0) for x0, y0, x1, y1, floor, _ in g.under]
        self.assertAlmostEqual(self.seated(g), OWN, 3)

    def test_a_post_laid_under_its_floor_into_the_room_below_stops_on_its_wall(self):
        for start in (-3.0, -1.0):
            p = post()
            p.z, p.h, p.floor = start, 5.0 - start, OWN
            self.assertAlmostEqual(self.seated(ground(-3.0), p), WALL_TOP, 3)

    def test_ground_over_the_wall_holds_a_post_laid_under_its_floor(self):
        p = post()
        p.z, p.h, p.floor = -3.0, 8.0, OWN
        self.assertAlmostEqual(self.seated(ground(-0.2), p), -0.2, 3)

    def test_a_post_sunk_in_its_floor_clear_of_the_room_below_is_left(self):
        p = post()
        p.z, p.h, p.floor, p.lift = -0.35, 5.35, OWN, 0.01
        self.assertAlmostEqual(self.seated(ground(OWN), p), -0.35, 3)

    def test_a_raised_post_counts_as_off_the_land(self):
        p = post()
        p.z, p.h, p.floor, p.lift = -3.0, 8.0, OWN, 0.0
        self.seated(ground(-3.0), p)
        self.assertEqual((p.held_up, p.lift), (sk.STACKED, 0.01))

    def test_a_course_wholly_in_the_room_below_is_taken_out(self):
        course, upper = post(), post()
        course.z, course.h, course.floor, course.lift = -3.0, 3.0, OWN, 0.0
        upper.z, upper.h, upper.floor = -0.35, 5.35, OWN
        g = ground(-3.0)
        g.under = [(x0, y0, x1, y1, floor, OWN + 1.0) for x0, y0, x1, y1, floor, _ in g.under]
        pieces = {"k": [course, upper]}
        sk.seat(pieces, g)
        self.assertEqual(pieces["k"], [upper])
        self.assertAlmostEqual(upper.z, OWN, 3)

    def test_a_room_of_a_lower_storey_that_lies_above_the_post_is_not_below_it(self):
        g = ground(OWN - 2.0)
        g.under = piece_footing.rooms_under({"over": [0.5, -0.5, 1.0, 1.0, -1, grid.LEVEL_HEIGHT + 1.0, 1.0]}, 0)
        self.assertAlmostEqual(self.seated(g), OWN - 2.0, 3)

    def test_a_half_covered_post_stays_on_the_ground_beside_the_room_below(self):
        self.assertAlmostEqual(self.seated(ground(UNDER_FLOOR + 1.0), post(1.0)), UNDER_FLOOR + 1.0, 3)

    def test_a_half_covered_post_laid_under_its_floor_rises_no_higher_than_the_open_ground(self):
        g = ground(UNDER_FLOOR)
        g.fine[:, :9] = OWN - 1.0
        g.fine[:, 9:] = OWN - 3.0
        p = post(1.0)
        p.z, p.h, p.floor = UNDER_FLOOR, 5.0 - UNDER_FLOOR, OWN
        self.assertAlmostEqual(self.seated(g, p), OWN - 1.0, 3)

    def test_a_room_far_below_the_foot_does_not_cover_the_open_ground(self):
        g = ground(UNDER_FLOOR + 1.0)
        g.under += piece_footing.rooms_under({"deep": [-0.5, -0.5, 1.0, 1.0, -3, 0.0, 1.0]}, 0)
        self.assertAlmostEqual(self.seated(g, post(1.0)), UNDER_FLOOR + 1.0, 3)

    def strip(self, room_east):
        """A post over the room below but for a strip 0.15 of its width, where the ground falls from its own floor to that room's."""
        g = ground(UNDER_FLOOR)
        g.fine[:, :8] = OWN
        g.under = piece_footing.rooms_under({"under": [0.5, -0.5, 1.0, 1.0, -1, 0.6, 1.0]}, 0)
        g.drawn = [(0.0, 0.0, room_east, 1.0)]
        p = post(1.0 + 0.7 * 0.6 / CELL)
        p.z, p.h, p.floor = UNDER_FLOOR - 1.0, 5.0 - UNDER_FLOOR + 1.0, OWN
        return self.seated(g, p)

    def test_the_falling_edge_of_a_floor_beside_the_room_below_is_not_ground(self):
        self.assertAlmostEqual(self.strip(1.0), OWN, 3)

    def test_the_edge_past_a_floor_is_not_open_land(self):
        self.assertAlmostEqual(self.strip(0.95), OWN, 3)

    def test_the_posts_own_floor_is_the_lowest_built_one_beside_it(self):
        self.assertEqual(piece_footing.own_floor([2.0, -1.0, -1.5], [True, True]), -1.0)
        self.assertEqual(piece_footing.own_floor([2.0, -1.0, -1.5], [True, False]), 2.0)
        self.assertEqual(piece_footing.own_floor([2.0, -1.0, -1.5], [False, False]), 2.0)

    def test_a_laid_post_carries_its_own_floor(self):
        flat = tk.Buildings("test_one_post_per_corner_stood_by_its_middle")
        flat.setUp()
        _, result = flat.flat(tk.house_map("dwarven"))
        posts = [p for ps in result["pieces"].values() for p in ps if p.role == "kit_post"]
        self.assertTrue(posts)
        for p in posts:
            self.assertIsNotNone(getattr(p, "floor", None))

    def test_a_storey_is_laid_with_the_rooms_below_it(self):
        table, facts = tf.frame_table(2, (0, 1))
        rows = table["frames"][tf.FRAME]["rooms"]
        seen = []
        real = sk.seat
        with unittest.mock.patch.object(sk, "seat", lambda pieces, g: seen.append(getattr(g, "under", None)) or real(pieces, g)):
            edges_of = {}
            for e in table["edges"]:
                edges_of.setdefault(e["a"], []).append(e)
            base = pw.make_world(facts)
            sf.lay_storey(base, rows, ["s1r0", "s1r1"], edges_of)
        self.assertEqual(len(seen), 1)
        self.assertEqual(sorted(t[5] for t in seen[0] or ()), [WALL_TOP, WALL_TOP])


LOW = 7.0
OPENING = {"width": 1.7, "height": 3.6, "depth": 1.2}


class PostOverLowerDoorway(unittest.TestCase):
    def setUp(self):
        sk.use({"edges": [], "kit_table": tk.KIT_TABLE})

    def tearDown(self):
        sk.use({"edges": []})

    def laid(self, west=0.0, door=True):
        rooms, edges = tk.house_map("dwarven")
        low = dict(tk.room(0, 0, floor=LOW), rect=(west + 0.5, 0.0, west + 1.5, 1.0))
        way = tk.closed("low", "north")
        if door:
            way.update(kind="opening", exit_a=True, doorway={"piece": "gate", "file": "dungeonkit/gate", "family": "worked", "opening": OPENING})
        world = pw.make_world(dict(rooms, low=low))
        framed = sf.world_storeys(world, {"f": 1, "h": 1}, edges + [way], tf.level_support(10.0))
        result = framed[0]["result"]
        posts = {(round(p.x), round(p.y)) for ps in result["pieces"].values() for p in ps if p.role == "kit_post"}
        return posts, result

    def test_a_post_in_the_opening_of_a_doorway_below_is_not_laid(self):
        walled, _ = self.laid(door=False)
        posts, result = self.laid()
        self.assertEqual(len(walled), 4)
        self.assertEqual(len(posts), 3)
        self.assertEqual(result["counts"]["kit_posts_left_for_lower_doors"], 1)

    def test_a_post_beside_the_opening_stays(self):
        posts, _ = self.laid(west=-0.25)
        self.assertEqual(len(posts), 4)

    def test_a_post_over_a_wall_without_a_door_stays(self):
        posts, result = self.laid(door=False)
        self.assertEqual(len(posts), 4)
        self.assertEqual(result["counts"].get("kit_posts_left_for_lower_doors", 0), 0)


if __name__ == "__main__":
    unittest.main()
