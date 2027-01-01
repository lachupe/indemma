"""The foot of a post over a room of a lower storey (bake/side_pieces/piece_footing.py over_lower_room(), FIX.1986).

    python3 -m unittest tests.test_post_foot
"""
import json
import os
import tempfile
import unittest
import unittest.mock
from types import SimpleNamespace

import numpy as np

from bake.coarse_plan import plan_world as pw
from bake.shared import grid, world_io
from bake.shared.grid import CELL_UNITS as CELL
from bake.side_pieces import piece_footing
from bake.side_pieces import side_compose as sc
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
        _, result = flat.flat(tk.house_map("dwarven_hall"))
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


class HangingPost(unittest.TestCase):
    """A post its seating left in the air (piece_footing.reach_ground())."""

    def drawn(self, low=OWN - 3.0, foot=OWN - 1.0, below=None, others=(), buried=(), told=10):
        """The foot of a post at the corner of room "r", left at `foot` over land at `low`; `below` is a row under it, `told` how much its row says."""
        rows = {"r": [0.0, 0.0, 1.0, 1.0, 0, OWN, 1.0, "kkkk", "roofed", "INDOORS"][:told], **({"b": below} if below else {})}
        land = sp.Ground(np.full((24, 24), low, np.float32), -1, 1, 3, 3, 8)
        own = SimpleNamespace(land=land, at=land.at)
        p = post(0.5)
        p.z, p.h = foot, 5.0 - foot
        with unittest.mock.patch.object(piece_footing.side_key, "rooms_of", return_value=["r"]):
            moved = piece_footing.reach_ground({"r:west|": [p, *others]}, SimpleNamespace(of=lambda key: own), {"rooms": {"r": {}}, "frame_rows": rows}, set(buried))
        self.assertAlmostEqual(p.z + p.h, 5.0, 3, "its top stays")
        self.assertEqual(moved, int(p.z != foot))
        return p.z

    def test_a_hanging_post_reaches_the_land(self):
        self.assertAlmostEqual(self.drawn(), OWN - 3.0, 3)

    def test_a_hanging_post_stops_on_the_floor_under_it(self):
        self.assertAlmostEqual(self.drawn(below=[-0.5, -0.5, 2.0, 2.0, 0, OWN - 2.0, 1.0, "----", "open", "FIELD"]), OWN - 2.0, 3)

    def test_a_hanging_post_of_a_storey_without_a_frame_stays(self):
        self.assertEqual(self.drawn(told=8), OWN - 1.0)

    def test_a_hanging_post_stays_over_a_drop_of_more_than_a_storey(self):
        self.assertEqual(self.drawn(low=OWN - 1.1 - grid.LEVEL_HEIGHT), OWN - 1.0)

    def test_a_hanging_post_of_an_underground_room_stays(self):
        self.assertEqual(self.drawn(buried=("r",)), OWN - 1.0)

    def test_a_post_on_a_wall_of_its_pass_stays(self):
        wall = SimpleNamespace(role="kit_wall", x=0.0, y=0.0, z=OWN - 3.0, h=4.0, ar=2.0, yaw=0.0)
        self.assertEqual(self.drawn(others=(wall,)), OWN - 1.0)

    def test_a_post_on_the_corner_of_a_roofed_room_of_another_pass_stays(self):
        below = [0.0, 0.0, 1.0, 1.0, -1, grid.LEVEL_HEIGHT - 3.0, 1.0, "kkkk", "roofed", "INDOORS"]
        self.assertEqual(self.drawn(below=below), OWN - 1.0)


LOW = 7.0
OPENING = {"width": 1.7, "height": 3.6, "depth": 1.2}


def doored(a, side, b="", dir_b="", **more):
    way = tk.closed(a, side, b, dir_b)
    way.update(dict({"kind": "opening", "exit_a": True, "doorway": {"piece": "gate", "file": "dungeonkit/gate", "family": "worked", "opening": OPENING}},
                    **more))
    return way


def lower(rects, *ways):
    facts = {rid: dict(tk.room(0, 0, floor=LOW), rect=rect) for rid, rect in rects.items()}
    edges_of = {}
    for e in ways:
        for face in (e["a"], e["b"]):
            edges_of.setdefault(face, []).append(e)
    return sf.lower_doorways({"rooms": facts}, {rid: sf.world_row(room, -1) for rid, room in facts.items()}, edges_of, 0)


class PostOverLowerDoorway(unittest.TestCase):
    def setUp(self):
        sk.use({"edges": [], "kit_table": tk.KIT_TABLE})

    def tearDown(self):
        sk.use({"edges": []})

    def laid(self, west=0.0, door=True, wide=1.0, across=False):
        rooms, edges = tk.house_map("dwarven_hall")
        low = {"low": dict(tk.room(0, 0, floor=LOW), rect=(west + 0.5, 0.0, west + 0.5 + wide, 1.0))}
        if across:
            low["next"] = dict(tk.room(0, 1, floor=LOW), rect=(west + 0.5, 1.0, west + 2.0, 2.0))
        way = doored("low", "north", *(("next", "south") if across else ())) if door else tk.closed("low", "north")
        world = pw.make_world(dict(rooms, **low))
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

    def test_a_doorway_stands_where_the_two_rooms_meet_and_not_mid_side(self):
        alone, _ = self.laid(west=-0.25, wide=3.0)
        posts, _ = self.laid(west=-0.25, wide=3.0, across=True)
        self.assertEqual(len(alone), 4)
        self.assertEqual(len(posts), 3)

    def test_a_void_side_that_is_a_way_out_has_its_doorway(self):
        self.assertEqual(len(lower({"low": (0.0, 0.0, 1.0, 1.0)}, doored("low", "north", kind="void"))), 1)

    def test_a_hill_front_doorway_stands_on_its_flank_part(self):
        rects = {"low": (0.0, 0.0, 1.0, 1.0)}
        mid, = lower(rects, doored("low", "north"))
        flank, = lower(rects, doored("low", "north", across=True, portal={"hill_flank": [0.0, 0.5], "face": "a"}))
        self.assertAlmostEqual(abs(flank["cx"] - mid["cx"]), CELL / 4.0, 3)
        self.assertAlmostEqual(flank["cy"], mid["cy"], 3)


class PostAndSill(unittest.TestCase):
    def hit(self, z):
        way = {"key": "way", "cx": 0.0, "cy": 0.0, "ax": 0.0, "ay": 1.0, "hw": 1.0, "hl": 1.0, "sill": 0.0, "head": 3.6}
        plan = SimpleNamespace(corridors_near=lambda index, *box: [way])
        g = SimpleNamespace(L=CELL, px=0.0, py=0.0, key="wall", xy=lambda u, v: (CELL, 0.0))
        p = SimpleNamespace(role="kit_post", x=0.0, y=0.0, yaw=0.0, wr=0.6, r=0.01, z=z, h=5.0)
        return sk.ways_hit(plan, g, [p], None, None)

    def test_a_post_reaching_into_the_opening_is_in_the_way(self):
        self.assertEqual(len(self.hit(-4.0)), 1)

    def test_a_post_wholly_below_the_sill_is_not(self):
        self.assertEqual(self.hit(-6.0), [])


class Laid(Exception):
    pass


class LandPass(unittest.TestCase):
    def test_the_land_pass_knows_the_doorways_of_the_storeys_below(self):
        world = {"rooms": {"low": dict(tk.room(0, 0, floor=LOW), rect=(0.0, 0.0, 1.0, 1.0))}}
        way = doored("low", "north")
        seen = []

        def run(_world, _edges, _doc, ground, *rest):
            seen.append(ground.doorways)
            raise Laid

        def stub(**values):
            return {name: unittest.mock.Mock(return_value=value) for name, value in values.items()}

        stubs = [(sp, dict(stub(flat_of=set(), plan_of={"off": [], "sides": {}}, bridges_of={}, free_laid_rock=None), run=run)),
                 (world_io, stub(parse_edges={"edges": [way]}, surface_of={})),
                 (world_io.WorldFolder, stub(read_bytes=b"")),
                 (pw, stub(load_world=world)),
                 (sk, stub(use=None, slab_floors={}, named_ways={})),
                 (sc, stub(load_plates={})),
                 (sp.portals, stub(split=[way])),
                 (sp.side_miniature, dict(load=unittest.mock.Mock(), unbodied=lambda _world, edges: edges)),
                 (sp.sc_city, stub(footprints=None)),
                 (sp.support, stub(of_folder=tf.level_support(10.0))),
                 (sp.rim, stub(open_sides=[])),
                 (sp.sm, stub(mouth_laid_of={}, building_laid_of={}, course_faces_of={}, mouth_knobs_of={})),
                 (sp.st, stub(boxes_of=[])),
                 (sp.mouth_opening, stub(openings_of={})),
                 (sp.sb, stub(lips_of=[], steps_of=[])),
                 (sp.landform_field, stub(hill_and_dry=())),
                 (sp.way_records, stub(sides={})),
                 (sp.side_hand, stub(check_housed_rooms=None)),
                 (sf, stub(table_rooms=None))]
        for module, names in stubs:
            patch = unittest.mock.patch.multiple(module, **names)
            patch.start()
            self.addCleanup(patch.stop)
        for name in ("bake.sockets.gem_fronts.after_fit", "bake.side_pieces.side_variants.places_of"):
            patch = unittest.mock.patch(name, return_value={"housed": {}})
            patch.start()
            self.addCleanup(patch.stop)
        with tempfile.TemporaryDirectory() as out:
            with open(os.path.join(out, "heights.json"), "w", encoding="utf-8") as handle:
                json.dump({"rooms": {"low": {"floor": LOW, "storey": -1}}}, handle)
            with self.assertRaises(Laid):
                sp.stage("map", out, "overlays", None)
        self.assertEqual([len(d) for d in seen], [1])


if __name__ == "__main__":
    unittest.main()
