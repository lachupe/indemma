"""Checks tools/relief_show.py (docs/current/map-knowledge.md, "The relief reading") on the made-up map of tests/test_relief_read.py, without a
map file, a heightmap file or a bake: the graphs are written, a kept round is drawn on the spine's profile, the
permanent copies stay under the repository's limit, the land of a dry-run bake is cut and measured against today's
(and never taken from the shipped folder), the README names what the reading's round 2 added, and two folders of
pictures become panels. The charts need matplotlib and the pictures Pillow; without them those tests are skipped.

    python3 -m unittest tests.test_relief_show
"""
# reads: world
import json
import os
import sys
import tempfile
import unittest
from unittest import mock
import zlib

import numpy as np

sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "tools"))
sys.path.insert(0, os.path.dirname(__file__))
import relief_read as rr  # noqa: E402
import relief_show as rs  # noqa: E402
from test_relief_read import made_up  # noqa: E402

try:
    import matplotlib  # noqa: F401
    CHARTS = True
except ImportError:
    CHARTS = False
try:
    from PIL import Image
    PICTURES = True
except ImportError:
    PICTURES = False


def reading(**params):
    """The made-up map read, with a land of today's standing 8 over the heightmap's valley level."""
    rooms, mask, key_of, heightmap = made_up()
    params = dict(rr.PARAMS, pass_level=40.0, **params)
    area = {"spine_via": "t:110", "spine_from": "t:100", "spine_to": "t:120"}
    today = rr.Heightmap(np.full(heightmap.cells.shape, 18.0), 5, 5)
    result = rr.read_area(rooms, mask, key_of, heightmap, params, area, today=today)
    ring, seams = rr.blend_ring(rooms, mask, result, today, params)
    return rr.build_output(result, rooms, mask, key_of, heightmap, today, params, "made-up", {},
                           {(r["x"], r["y"]) for r in rooms.values()}, ring, seams, [{"pass_level": 40.0, "p95": 39.0}],
                           {"p95": 30.0, "max": 40.0})


def write_world(folder, grid, box, per=2):
    os.makedirs(folder, exist_ok=True)
    with open(os.path.join(folder, "height.bin"), "wb") as handle:
        handle.write(zlib.compress(np.asarray(grid, dtype="<f2").tobytes(), 9))
    with open(os.path.join(folder, "world.json"), "w") as handle:
        json.dump({"box": box, "height": {"file": "height.bin", "width": grid.shape[1], "height": grid.shape[0], "texels_per_room": per}}, handle)


class Rounds(unittest.TestCase):
    def test_a_round_is_kept_and_read_back(self):
        data = reading()
        with tempfile.TemporaryDirectory() as folder:
            path = os.path.join(folder, "docs", "rounds.json")
            rs.save_round(data, "round 1", path)
            rs.save_round(data, "round 2", path)
            rs.save_round(data, "round 1", path)                 # kept again: replaced, not doubled
            rounds = rs.load_rounds(path)
            self.assertEqual([name for name, _ in rounds], ["round 2", "round 1"])
            self.assertEqual(rounds[0][1]["t:110"], round(data["rooms"]["t:110"]["height"], 1))
            self.assertEqual(len(rounds[0][1]), len(data["rooms"]))
            self.assertEqual(rs.load_rounds(os.path.join(folder, "none.json")), [])
        self.assertTrue(rs.rounds_path("made-up").endswith(os.path.join("data", "world", "relief", "made-up", "rounds.json")))
        self.assertTrue(os.path.isfile(os.path.join(rs.ROOT, "data", "world", "relief", "misty-block", "rounds.json")))
        self.assertTrue(os.path.isfile(os.path.join(rs.ROOT, "data", "world", "relief", ".gdignore")))

    def test_the_default_graphs_folder_is_storage_not_docs(self):
        with tempfile.TemporaryDirectory() as tmp, mock.patch.dict(os.environ, {"MUME_STORAGE": tmp}):
            self.assertEqual(rs.graphs_folder("made-up"), os.path.join(tmp, "reports", "relief", "made-up"))


@unittest.skipUnless(CHARTS and PICTURES, "needs matplotlib and Pillow")
class Charts(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.data = reading()

    def test_the_graphs_are_written(self):
        with tempfile.TemporaryDirectory() as folder:
            earlier = [("round 1", {key: room["height"] - 5.0 for key, room in self.data["rooms"].items() if key != "t:105"})]
            made = rs.charts(self.data, folder, earlier, "round 2")
            self.assertEqual(made, ["map-classes.png", "map-heights.png", "profile-spine.png", "profile-sides.png"])
            for name in made:
                with Image.open(os.path.join(folder, name)) as picture:
                    self.assertGreater(picture.width, 800, name)
            # smaller for the repository
            small = tempfile.mkdtemp(dir=folder)
            rs.charts(self.data, small, earlier, "round 2", scale=0.5)
            with Image.open(os.path.join(folder, "profile-spine.png")) as big, Image.open(os.path.join(small, "profile-spine.png")) as little:
                self.assertLess(little.width, big.width * 0.6)

    def test_the_land_of_a_dry_run_is_drawn_and_measured(self):
        box = {"west": 0, "east": 39, "south": -9, "north": 10}
        flat = np.full((40, 80), 18.0)
        raised = flat.copy()
        raised[10:20, 30:50] += 12.0                         # the dry run stands a block of land higher
        with tempfile.TemporaryDirectory() as folder:
            write_world(os.path.join(folder, "today"), flat, box)
            write_world(os.path.join(folder, "dry"), raised, box)
            land, report = rs.land_of(self.data, os.path.join(folder, "today"), os.path.join(folder, "dry"))
            old, new, west, north, per = land
            self.assertEqual((per, north), (2, 10))
            self.assertEqual(old.shape, new.shape)
            self.assertEqual(report["land"]["today"]["max"], 18.0)
            self.assertEqual(report["land"]["relief"]["max"], 30.0)
            self.assertEqual(report["changed"], 200)
            self.assertEqual(report["steepest_texel_step"], {"today": 0.0, "relief": 12.0})
            made = rs.charts(self.data, os.path.join(folder, "out"), land=land)
            self.assertIn("map-land.png", made)
            # the shipped land is never the dry run
            with self.assertRaises(SystemExit):
                rs.land_of(self.data, os.path.join(folder, "today"), os.path.join(folder, "today"))
            write_world(os.path.join(folder, "other"), np.full((20, 40), 18.0), dict(box, east=19), per=2)
            with self.assertRaises(SystemExit):
                rs.land_of(self.data, os.path.join(folder, "today"), os.path.join(folder, "other"))

    def test_the_permanent_copies_stay_under_the_limit(self):
        with tempfile.TemporaryDirectory() as folder:
            relief = os.path.join(folder, "relief.json")
            with open(relief, "w") as handle:
                json.dump(self.data, handle)
            docs = os.path.join(folder, "docs")
            self.assertEqual(rs.main(["--relief", relief, "--docs", docs, "--save-round", "round 2", "--name", "round 2"]), 0)
            names = sorted(name for name in os.listdir(docs) if name.endswith(".png"))
            self.assertEqual(names, ["map-classes.png", "map-heights.png", "profile-sides.png", "profile-spine.png"])
            for name in names:
                self.assertLessEqual(os.path.getsize(os.path.join(docs, name)), rs.DOCS_LIMIT, name)
            self.assertTrue(os.path.exists(os.path.join(docs, "rounds.json")))

    def test_shrink_brings_a_picture_under_its_limit(self):
        noise = np.random.default_rng(1).integers(0, 255, size=(600, 900, 3), dtype=np.uint8)
        with tempfile.TemporaryDirectory() as folder:
            path = os.path.join(folder, "noise.png")
            Image.fromarray(noise).save(path)
            before = os.path.getsize(path)
            after = rs.shrink(path, limit=200 * 1000)
            self.assertGreater(before, 200 * 1000)
            self.assertLessEqual(after, 200 * 1000)
            self.assertEqual(after, os.path.getsize(path))
            self.assertEqual(rs.shrink(path, limit=200 * 1000), after)       # already under: left alone

    def test_panels_put_two_pictures_side_by_side(self):
        with tempfile.TemporaryDirectory() as folder:
            for side, colour in (("left", (200, 0, 0)), ("right", (0, 0, 200))):
                os.makedirs(os.path.join(folder, side))
                Image.new("RGB", (120, 80), colour).save(os.path.join(folder, side, "1-a-place.png"))
            Image.new("RGB", (120, 80)).save(os.path.join(folder, "left", "2-only-left.png"))
            made = rs.panels(os.path.join(folder, "left"), os.path.join(folder, "right"), os.path.join(folder, "out"), ["TODAY", "RELIEF"])
            self.assertEqual(made, ["1-a-place.png"])
            with Image.open(os.path.join(folder, "out", "1-a-place.png")) as sheet:
                self.assertEqual(sheet.size, (120 + 120 + 12, 80 + 56))
                self.assertEqual(sheet.getpixel((10, 100)), (200, 0, 0))
                self.assertEqual(sheet.getpixel((240, 100)), (0, 0, 200))

    def test_three_folders_make_three_columns(self):
        with tempfile.TemporaryDirectory() as folder:
            for side, colour in (("left", (200, 0, 0)), ("middle", (0, 200, 0)), ("right", (0, 0, 200))):
                os.makedirs(os.path.join(folder, side))
                Image.new("RGB", (120, 80), colour).save(os.path.join(folder, side, "1-a-place.png"))
            Image.new("RGB", (120, 80)).save(os.path.join(folder, "left", "2-not-in-the-middle.png"))
            Image.new("RGB", (120, 80)).save(os.path.join(folder, "right", "2-not-in-the-middle.png"))
            made = rs.panels(os.path.join(folder, "left"), os.path.join(folder, "right"), os.path.join(folder, "out"),
                             ["TODAY", "ROUND 2", "ROUND 3"], os.path.join(folder, "middle"))
            self.assertEqual(made, ["1-a-place.png"])
            with Image.open(os.path.join(folder, "out", "1-a-place.png")) as sheet:
                self.assertEqual(sheet.size, (3 * 120 + 2 * 12, 80 + 56))
                self.assertEqual([sheet.getpixel((x, 100)) for x in (10, 142, 274)], [(200, 0, 0), (0, 200, 0), (0, 0, 200)])

    def test_the_lands_ranges_are_the_areas_own(self):
        # A room of another area read with this one, far east: the land round it is measured apart.
        data = dict(self.data, rooms=dict(self.data["rooms"]))
        data["with"] = ["hills"]
        data["rooms"]["t:900"] = {"name": "Hill", "at": [36, 0], "area": "hills", "height": 20.0}
        box = {"west": 0, "east": 59, "south": -9, "north": 10}
        flat = np.full((40, 120), 18.0)
        lowered = flat.copy()
        lowered[:, 80:] -= 6.0                                # the dry run lowers the land east of x 40, round the hill only
        with tempfile.TemporaryDirectory() as folder:
            write_world(os.path.join(folder, "today"), flat, box)
            write_world(os.path.join(folder, "dry"), lowered, box)
            _, report = rs.land_of(data, os.path.join(folder, "today"), os.path.join(folder, "dry"))
        self.assertEqual(report["land"]["relief"]["min"], 18.0)              # the area's own land did not move
        self.assertEqual(report["read_with_it"]["hills"]["relief"]["min"], 12.0)
        self.assertEqual(report["read_with_it"]["hills"]["today"]["min"], 18.0)


class Readme(unittest.TestCase):
    def test_it_says_what_round_3_added(self):
        data = reading()
        data["report"]["bridges"] = [{"room": "t:105", "name": "A Sloping Bridge", "at": [15, 0], "height": 30.0,
                                      "banks": [{"name": "Trail", "height": 29.5}], "water_under": [{"name": "Stream", "height": 25.0}],
                                      "text_said": {"p": 0.4, "class": "slope"}}]
        data["report"]["ledges"] = {"placed": 3, "climbs": 9, "spaces_turned_down": 1, "not_drawable_yet": {"joined along the ground only": 6}}
        data["report"]["areas"] = {"hills": {"rooms_read": 4, "in_the_mask": 5, "by": {"rules": 4}, "climbs": 0,
                                             "today": rs.quantiles([1.0, 2.0]), "heightmap": rs.quantiles([1.0, 2.0]), "relief": rs.quantiles([1.0, 2.0]),
                                             "moved": {"median": -3.0, "by_more_than_10": 1, "largest": -12.0}},
                                   "seam_between_them": {"exits": 2, "largest_step": 3.1, "mean_step": 2.0, "over_a_walked_step": 0}}
        text = rs.readme(data)
        for part in ("READ AND SOLVED TOGETHER", "hills", "the exits that join them: 2", "BRIDGES", "A Sloping Bridge", "water under it: Stream 25.0",
                     "FACES:", "LEDGES", "3 of the 9 climbs are placed", "not drawable yet:   6  joined along the ground only"):
            self.assertIn(part, text)

    def test_it_says_what_round_2_added(self):
        text = rs.readme(reading(), {"land": {"today": rs.quantiles([1.0, 2.0]), "relief": rs.quantiles([1.0, 3.0])}}, "A NOTE BY HAND\n")
        for part in ("WHAT WAS READ", "THE ZONE", "a crest: High Pass", "THE SEAMS", "the ring:", "not flatter than: 95% 30.0 and max 40.0",
                     "The land of the area as the bake drew it", "CLIMBS:", "forced: nothing in the text", "A NOTE BY HAND"):
            self.assertIn(part, text)
        self.assertNotIn("DO NOT reach", text)


if __name__ == "__main__":
    unittest.main()
