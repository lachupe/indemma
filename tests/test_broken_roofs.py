import functools
import itertools
import math
import os
import sys
import unittest
from dataclasses import replace
from typing import ClassVar
from unittest import mock

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [ROOT]
from bake.edges import plots  # noqa: E402
from bake.room_rules.side_records import kit_house  # noqa: E402
from tools.house_lab import broken_roof, city_crowns, plot_houses  # noqa: E402
from tools.house_lab import hull as H  # noqa: E402

COVERS = {"thatch": "house-limewash-old-mannish-0.0.0.0.0-s1-100x100-%s0.0.w275x340", "shingle": "house-stone-old-mannish-1.0.0.0.0-s1-100x100-%s0.0.w275x340"}
HIP = "house-stone-ramshackle-mannish-2.0.2.1.0-s1-100x100-%s0.0.e130x355"
TWO_STOREYS = "house-stone-old-mannish-3.0.0.3.0-s2-100x50-%s0.0.s130x355"
MARKS = [f"{state}{layout}-" for state in plots.BROKEN_ROOFS for layout in range(plots.ROOF_LAYOUTS)]
CUT = {"roof_plane", "ridge", "gable", "thatch_eave", "thatch_ridge", "ridge_spar"}
BARE = {"bare_rafter", "bare_batten", "bare_ridge"}
SEAM = 0.01


def footprint(row):
    points = sorted({(round(row["origin"][0] + x, 4), round(row["origin"][2] + z, 4)) for x, _y, z in row["points"]})

    def half(run):
        out = []
        for p in run:
            while len(out) > 1 and (out[-1][0] - out[-2][0]) * (p[1] - out[-2][1]) - (out[-1][1] - out[-2][1]) * (p[0] - out[-2][0]) <= 0:
                out.pop()
            out.append(p)
        return out[:-1]
    return half(points) + half(points[::-1])


def covers(shape, x, z):
    return all((b[0] - a[0]) * (z - a[1]) - (b[1] - a[1]) * (x - a[0]) >= -1e-6 for a, b in zip(shape, [*shape[1:], shape[0]], strict=True))


def faces(row):
    for face in row["faces"]:
        a, b, c, *_ = points = [tuple(o + v for o, v in zip(row["origin"], row["points"][i], strict=True)) for i in face]
        one, other = (tuple(p[i] - a[i] for i in range(3)) for p in (b, c))
        normal = [one[(i + 1) % 3] * other[(i + 2) % 3] - one[(i + 2) % 3] * other[(i + 1) % 3] for i in range(3)]
        long = math.hypot(*normal)
        if long > 1e-6:
            normal = [v / long for v in normal]
            yield normal, sum(p * q for p, q in zip(normal, a, strict=True)), points


def shared(one, other, normal):
    drop = max(range(3), key=lambda i: abs(normal[i]))
    left, right = (H.ccw([tuple(p[i] for i in range(3) if i != drop) for p in points]) for points in (one, other))
    for p, q in zip(right, [*right[1:], right[0]], strict=True):
        out = []
        for s, t in zip(left, [*left[1:], *left[:1]], strict=True):
            ds, dt = ((q[0] - p[0]) * (v[1] - p[1]) - (q[1] - p[1]) * (v[0] - p[0]) for v in (s, t))
            if ds >= 0:
                out.append(s)
            if ds * dt < 0:
                out.append(tuple(v + (w - v) * ds / (ds - dt) for v, w in zip(s, t, strict=True)))
        left = out
    return abs(H.area(left)) if len(left) > 2 else 0.0


def parts(made, *names):
    return [row for row in made["placements"] if row["part"] in names]


class Marks(unittest.TestCase):
    def test_the_name_of_a_house_says_how_its_roof_is_broken_and_a_whole_one_says_nothing(self):
        for name in COVERS.values():
            self.assertEqual(plots.Plot.read(name % "").roof, "")
            for mark in MARKS:
                plot = plots.Plot.read(name % mark)
                self.assertEqual((plot.roof + "-", plot.name), (mark, name % mark))

    def test_the_holes_are_fixed_by_the_key_of_the_house(self):
        keys = [f"mume:{at}" for at in range(40)]
        for state in kit_house.ROOF_STATES:
            marks = [plots.roof_mark(state, key) for key in keys]
            self.assertEqual(marks, [plots.roof_mark(state, key) for key in keys])
            self.assertEqual({plots.read_roof(mark)[0] for mark in marks}, {state if state in plots.BROKEN_ROOFS else ""})
            self.assertEqual(len(set(marks)), plots.ROOF_LAYOUTS if state in plots.BROKEN_ROOFS else 1)


def barn(anchor, mark):
    fixture, axis, stone, shutter = city_crowns._fornost_spec(anchor, 0, [(0, 0)], "south")
    return city_crowns._extract_crown(replace(fixture, broken=mark.removesuffix("-")), axis, [anchor], stone_colour=stone, shutter_colour=shutter)


def plot_house(design, mark):
    return plot_houses.built(design % mark)


SHAPES = {name: (functools.partial(plot_house, design), (7.5, 7.5), plots.BROKEN_ROOFS) for name, design in COVERS.items()}
SHAPES["hip"] = (functools.partial(plot_house, HIP), (7.5, 7.5), (kit_house.HOLED,))
SHAPES["two storeys"] = (functools.partial(plot_house, TWO_STOREYS), (7.5, 3.5), plots.BROKEN_ROOFS)
SHAPES.update({"barn " + anchor: (functools.partial(barn, anchor), (7.0, 7.0), plots.BROKEN_ROOFS) for anchor in city_crowns.RED_BARN})


class Broken(unittest.TestCase):
    made: ClassVar[dict] = {}

    @classmethod
    def setUpClass(cls):
        cls.made = {(shape, mark): build(mark) for shape, (build, _half, states) in SHAPES.items() for mark in ("", *MARKS) if not mark or plots.read_roof(mark[:-1])[0] in states}

    def each(self, *states):
        for (shape, mark), made in self.made.items():
            if mark and plots.read_roof(mark[:-1])[0] in (states or plots.BROKEN_ROOFS):
                with self.subTest(shape=shape, mark=mark):
                    yield made, self.made[shape, ""], SHAPES[shape][1]

    def bare_spots(self, made, half):
        planes = [footprint(row) for row in parts(made, "roof_plane")]
        across, along = (int(reach * 4) for reach in half)
        spots = [(x / 4 + 0.05, z / 4 + 0.03) for x, z in itertools.product(range(-across, across), range(-along, along))]
        return [spot for spot in spots if not any(covers(plane, *spot) for plane in planes)]

    def test_the_roof_is_open_over_the_room_and_rafters_run_through_the_opening(self):
        for made, whole, half in self.each():
            self.assertEqual(self.bare_spots(whole, half), [])
            spots, rafters = self.bare_spots(made, half), [footprint(row) for row in parts(made, "bare_rafter")]
            self.assertGreater(len(spots), 20)
            self.assertGreater(sum(any(covers(rafter, *spot) for rafter in rafters) for spot in spots), 3)

    def test_a_hole_stays_off_the_walls_and_off_the_chimney(self):
        for made, _whole, half in self.each(kit_house.HOLED):
            wide, deep = (reach + 0.5 for reach in half)
            for x, z in self.bare_spots(made, half):
                self.assertTrue(abs(x) < wide - broken_roof.CLEAR + 0.5 and abs(z) < deep - broken_roof.CLEAR + 0.5, (x, z))
                for chimney in parts(made, "chimney"):
                    self.assertGreater(max(abs(x - chimney["origin"][0]) - chimney["size"][0] / 2, abs(z - chimney["origin"][2]) - chimney["size"][2] / 2), broken_roof.FROM_CHIMNEY - 0.01)

    def test_a_roof_half_gone_keeps_one_gable_and_shows_its_ridge_beam(self):
        def ends(made):
            return {max(row["origin"][::2], key=abs) > 0 for row in parts(made, "gable")}
        for made, whole, half in self.each(kit_house.HALF):
            self.assertEqual((len(ends(whole)), len(ends(made)), len(parts(made, "bare_ridge"))), (2, 1, 1))
            self.assertLess(len(self.bare_spots(made, half)), 0.65 * 64 * half[0] * half[1])

    def test_no_two_faces_of_the_broken_parts_lie_in_one_plane(self):
        for made, whole, _half in self.each():
            old, planes = [str(row) for row in whole["placements"]], {}
            for row in [*made["placements"], *made["board"]]:
                for normal, off, points in faces(row) if row["shape"] == "hull" else ():
                    planes.setdefault(round(off, 2), []).append((row["key"], str(row) in old, normal, off, points))
            for off, here in planes.items():
                for one, other in itertools.combinations(here + planes.get(round(off + 0.01, 2), []), 2):
                    if one[0] == other[0] or (one[1] and other[1]) or abs(one[3] - other[3]) > 0.002 or sum(p * q for p, q in zip(one[2], other[2], strict=True)) < 0.9999:
                        continue
                    self.assertLess(shared(one[4], other[4], one[2]), SEAM, (one[0], other[0]))

    def test_the_board_covers_the_room_and_is_no_part_of_the_roof(self):
        for made, whole, half in self.each():
            self.assertNotIn("board", whole)
            self.assertEqual(parts(made, "dark_board"), [])
            board, = made["board"]
            for spot in self.bare_spots(made, half):
                self.assertTrue(covers(footprint(board), *spot))
            self.assertLess(board["origin"][1] + board["size"][1] / 2, min(row["origin"][1] + row["size"][1] / 2 for row in parts(made, "roof_plane", "bare_rafter")))

    def test_all_that_is_no_roof_cover_stands_as_in_the_whole_house(self):
        for made, whole, _half in self.each():
            rows, before = ([row for row in house["placements"] if row["part"] not in CUT | BARE] for house in (made, whole))
            self.assertEqual([row for row in before if row not in rows and "/gable-" not in row["key"]], [])
            self.assertEqual([row for row in rows if row not in before], [])
            self.assertEqual(made.get("miniature_ground"), whole.get("miniature_ground"))
            self.assertFalse({row["part"] for row in whole["placements"]} & BARE)

    def test_a_roof_no_hole_fits_is_the_whole_roof(self):
        with mock.patch.object(broken_roof, "CLEAR", 20.0):
            for cover, name in COVERS.items():
                self.assertEqual(plot_houses.built(name % "holed0-"), {**self.made[cover, ""], "key": name % "holed0-"})


if __name__ == "__main__":
    unittest.main()
