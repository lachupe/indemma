import json
import os
import tempfile
import types
import unittest
from unittest import mock

from bake.shared import outer_crowns
from bake.side_pieces import home_clear
from bake.side_pieces import side_pieces as sp
from tools.house_lab import home_site

WAY = "1:east|2:west"
LOOK = {"length": 10.4, "depth": 5.6, "front": "gable", "shift": 0.0}
HOME = {"family": "home", "way": WAY, "rooms": ["2"], "look": LOOK}
ENDS = ((0.0, -8.0), (0.0, 8.0))


def boxes(plan=HOME, edges=None, fronts=(("1", "east"),)):
    world = {"rooms": {"1": {}, "2": {}}, "home_fronts": set(fronts)}
    edges = edges or [{"key": WAY, "a": "1", "b": "2", "dir_a": "east", "dir_b": "west"}]
    with mock.patch.object(outer_crowns, "kit_plans", return_value={"space:barn": plan}), \
            mock.patch.object(home_clear.sm, "mouth_ends", return_value=ENDS):
        return home_clear.boxes(world, edges)


class Flat:
    def at(self, x, _y):
        return x * 0.0


def side():
    """A side along the barn's north wall, its band from 2 to 6 north of the door."""
    return sp.Geo("3:south|", (0.0, 4.0), (16.0, 4.0), (0.0, 1.0), -2.0, 2.0, {"wave": 9.0, "swell": 9.0, "phase": 0.0, "amp": 0.0})


def rock(g, u, v, role="filler", mesh="rock", r=0.9):
    x, y = g.xy(u, v)
    return types.SimpleNamespace(mesh=mesh, role=role, u=u, v=v, x=x, y=y, z=0.0, r=r, wr=r, ar=r, h=2.0, lift=0.0)


def clear(g, pieces, stands=True):
    stub = types.SimpleNamespace(
        ROCK_MESHES=sp.ROCK_MESHES, out_of_band=sp.out_of_band, clear_ways=sp.clear_ways,
        stand=lambda _ground, ps, side=None: (ps if stands else [], 0), sw=types.SimpleNamespace(out_of_water=lambda ps, _ground: (ps, 0)))
    return home_clear.clear(stub, g, pieces, boxes(), Flat(), [])


class HomeClear(unittest.TestCase):
    def test_the_box_is_the_body_and_its_roof_behind_the_door(self):
        (box,) = boxes()
        for got, want in zip(box, (0.0, 0.0, 1.0, 0.0, -3.25, 3.25, -0.6, 11.0), strict=True):
            self.assertAlmostEqual(got, want)

    def test_a_way_laid_as_its_two_faces_gives_the_one_house(self):
        faces = [{"key": "1:east|", "edge": WAY, "a": "1", "dir_a": "east"}, {"key": "2:west|", "edge": WAY, "a": "2", "dir_a": "west"}]
        self.assertEqual(boxes(edges=faces), boxes())

    def test_a_shifted_body_lies_as_the_house_generator_lays_it(self):
        site = home_site.Site("space:barn", (0.0, 0.0), "west", 0.0)
        (box,) = boxes(plan={**HOME, "look": {**LOOK, "shift": 1.5}})
        for x, y in ((3.0, -4.0), (3.0, 4.0), (3.0, 1.0), (-1.0, 0.0)):
            along, out = site.local(x, y)
            within = box[4] < along < box[5] and box[6] < -out < box[7]
            self.assertEqual(home_clear.stands_in(x, y, 0.0, box), within)

    def test_a_house_set_along_its_side_or_inside_the_room_is_left_alone(self):
        rows = {"1:east": {"along": 0}, "3:south": {"along": 1.71}, "4:north": {"along": 0, "inside": True}}
        with tempfile.TemporaryDirectory() as folder:
            self.assertEqual(home_clear.fronts_of(folder), set())
            with open(os.path.join(folder, "mouth_seats.json"), "w", encoding="utf-8") as handle:
                json.dump({"buildings": rows}, handle)
            self.assertEqual(home_clear.fronts_of(folder), {("1", "east")})
        self.assertEqual(boxes(fronts=()), [])

    def test_a_filler_in_the_wall_goes_across_the_side_and_keeps_its_place_along_it(self):
        g = side()
        (box,) = boxes()
        (p,) = clear(g, [rock(g, 3.0, -0.6)])
        self.assertEqual(p.u, 3.0)
        self.assertFalse(home_clear.stands_in(p.x, p.y, p.wr, box))
        self.assertFalse(sp.out_of_band(g, p))
        self.assertAlmostEqual(p.y, 3.25 + 0.9 + home_clear.SPARE, delta=home_clear.STEP + 1e-6)

    def test_other_pieces_and_those_with_no_place_stay(self):
        g = side()
        for piece in (rock(g, 3.0, -0.6, role="core"), rock(g, 3.0, -0.6, mesh="thicket"), rock(g, 14.0, -0.6), rock(g, 3.0, 1.5)):
            was = piece.v
            self.assertEqual(clear(g, [piece])[0].v, was)
        held = rock(g, 3.0, -0.6)
        was = vars(held).copy()
        self.assertEqual(vars(clear(g, [held], stands=False)[0]), was)


if __name__ == "__main__":
    unittest.main()
