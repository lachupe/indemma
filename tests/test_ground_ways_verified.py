# tier: fast
"""FIX.1305: verify's rule of the ways over the ground (bake/verification/checks.py verify_ground_ways) stops a bake in which a way that is no
ledge carries a ledge's course or legs, which a figure would walk though nothing is drawn there. The climbs of steep paths, kept in layout.var
beside the way records, are judged by the same rule.

    python3 -m unittest tests.test_ground_ways_verified
"""
import os
import sys
import tempfile
import unittest
from unittest import mock

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake.shared import game_file, land_samples  # noqa: E402
from bake.verification import checks  # noqa: E402
from bake.ways import ground_between, way_records  # noqa: E402
from tests.test_ledge_points import DOORS, Grid, rows_of, sheer  # noqa: E402


class GroundWaysVerified(unittest.TestCase):
    def verdict(self, way, climb=None, water=None):
        grid, said = Grid(rows_of(sheer)), []
        ends = [("1", "up", way)] if way else []
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        if climb:
            self.lay(folder.name, climb)
        with tempfile.NamedTemporaryFile() as held, mock.patch.object(way_records, "path_in", return_value=held.name), \
                mock.patch.object(way_records, "read", return_value=ends), mock.patch.object(way_records, "ends", iter), \
                mock.patch.object(way_records, "ground_way", lambda end: end), mock.patch.object(land_samples, "load_cuts", return_value=None), \
                mock.patch.object(land_samples, "sample_drawn", lambda _f, _c, _b, x, y: grid.at(x * 16.0, -y * 16.0)), \
                mock.patch.object(land_samples, "sample_drawn_many", lambda _f, _c, _b, xs, ys: [grid.at(x * 16.0, -y * 16.0) for x, y in zip(xs, ys, strict=True)]):
            checks.verify_ground_ways(folder.name, None, {"box": {}}, lambda good, text, *_rest: said.append((bool(good), text)), water)
        self.assertEqual(len(said), 1)
        return said[0]

    def lay(self, folder, climb):
        def flat(points):
            return game_file.Vec3s(n for p in points for n in p)

        way = {name: value for name, value in climb.items() if name not in ("lo", "hi")}
        way["profile"] = flat(way["profile"])
        if "course" in way:
            way["course"] = flat(way["course"])
        if "legs" in way:
            way["legs"] = [flat(leg) for leg in way["legs"]]
        if "stages" in way:
            way["stages"] = [[game_file.Vec3(*p) for p in stage] for stage in way["stages"]]
        way.update(a=game_file.Vec3(*way["a"]), b=game_file.Vec3(*way["b"]))
        row = {"pc": [{"from": "5", "to": "7", "dir": "east", "direction": "up", "side": 0, "way": way}]}
        tables = {"grounds": {"rows": [{}, row], "keys": {"5": 0, "6": 1}}}
        with open(os.path.join(folder, "layout.var"), "wb") as out:
            out.write(game_file.rows_file({}, {}, tables))

    def ledge(self):
        grid = Grid(rows_of(sheer))
        a, b = ((x, grid.at(x, z), z) for x, z in DOORS)
        return dict(ground_between.between(grid, a, b, True, "ledge"), lo="1", hi="2")

    def test_a_ledge_passes_and_an_arrow_with_its_legs_or_course_does_not(self):
        self.assertTrue(self.verdict(self.ledge())[0])
        for kept in ("course", "legs"):
            way = dict(self.ledge(), piece="arrow", chosen_by="water")
            way.pop("legs" if kept == "course" else "course")
            good, text = self.verdict(way)
            self.assertFalse(good, kept)
            self.assertIn("1|2", text)
        way = self.ledge()
        ground_between.as_piece(way, "arrow", "water")
        self.assertTrue(self.verdict(way)[0])

    def test_a_ledge_between_two_waters_leaves_the_lower_one_at_its_surface(self):
        way = self.ledge()
        end, other = ("a", "b") if way["a"][1] <= way["b"][1] else ("b", "a")
        low = "ab".index(end)
        foot = way["course"][0]
        surface = foot[1] + 0.07
        way[end] = (foot[0], surface, foot[2])
        way["course"] = [way[end], *way["course"][1:]]

        def waters(level, rooms=("1", "2")):
            levels = [level, way[other][1]] if low == 0 else [way[other][1], level]
            return {"rooms": {room: 10 + i for i, room in enumerate(("1", "2")) if room in rooms},
                    "reaches": [{"id": 10 + i, "level": level} for i, level in enumerate(levels)]}

        self.assertTrue(self.verdict(way, water=waters(surface))[0])
        one_water = dict(waters(surface), rooms={"1": 10 + low, "2": 10 + low})
        for word, water in (("no water", None), ("another level", waters(surface - 0.03)), ("one room dry", waters(surface, (str(low + 1),))), ("one water", one_water)):
            good, text = self.verdict(way, water=water)
            self.assertFalse(good, word)
            self.assertIn("1 off the land", text, word)
        under = (foot[0], foot[1] - 0.07, foot[2])
        sunk = dict(way, course=[under, *way["course"][1:]], **{end: under})
        self.assertFalse(self.verdict(sunk, water=waters(under[1]))[0], "under the land")

    def test_a_steep_paths_climb_is_judged_as_a_way_is(self):
        good, text = self.verdict(self.ledge(), self.ledge())
        self.assertTrue(good, text)
        self.assertIn("2 ways, 1 climbs of steep paths among them, 2 ledges drawn", text)
        one_leg, moved, bare = self.ledge(), self.ledge(), dict(self.ledge(), piece="arrow")
        one_leg["legs"] = one_leg["legs"][:1]
        moved["course"] = [(x - 1.0, y, z) for x, y, z in moved["course"]]
        for word, climb in (("one leg", one_leg), ("off its face", moved), ("no ledge", bare)):
            good, text = self.verdict(self.ledge(), climb)
            self.assertFalse(good, word)
            self.assertIn("5|7 at 6", text, word)

    def test_a_climb_that_is_a_ladder_on_purpose_does_not_stop_the_bake(self):
        for by in (ground_between.NO_COURSE, "hand", "profile"):
            climb = self.ledge()
            ground_between.as_piece(climb, "ladder", by)
            climb["stages"] = ground_between.land_stages(Grid(rows_of(sheer)), climb)
            self.assertTrue(climb["stages"])
            good, text = self.verdict(None, climb)
            self.assertTrue(good, text)
            self.assertEqual("5|7 at 6" in text, by == ground_between.NO_COURSE)


if __name__ == "__main__":
    unittest.main()
