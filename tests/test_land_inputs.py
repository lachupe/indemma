# tier: fast
import os
import random
import sys
import tempfile
import unittest

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

import numpy as np  # noqa: E402
from bake.land_inputs import land_inputs as li
from bake.shared import game_file, godot_bytes  # noqa: E402

OVERLAY = {
    "terrain": {"FIELD": {"ground_color": "666b5a"}, "SHALLOW": {"ground_color": "56615c"}},
    "regions": {"misty": {"land": {"rock": "707478", "strata_dip": 1.5}}, "red": {"land": {"rock": "8a5a4a"}}},
    "areas": {"the Misty Mountains": {"region": "misty"}, "Redhorn": {"region": "red"}, "Vale": {}},
    "rooms": {"mume:9": {"land": {"rock": "334455"}}},
}


def made_up(seed=3, wide=150, deep=130):
    rng = random.Random(seed)
    box = li.Box(-40, 60, wide, deep)
    rooms = []
    for n in range(900):
        terrain = rng.choice(("MOUNTAINS", "HILLS", "FIELD", "FOREST", "MOUNTAINS"))
        area = rng.choice(("the Misty Mountains", "Redhorn", "Vale"))
        key = "mume:%d" % rng.randrange(40)
        x, y = box.west + rng.randrange(wide), box.north - rng.randrange(deep)
        rooms.append({"id": str(n), "x": x, "y": y, "terrain": terrain, "land": li.regions.land_of_room(area, key, OVERLAY)})
    ranges = [{"area": "Redhorn", "summits": [{"at": [10.0, 20.0], "radius": 3.5}]}]
    spots = [{"at": [60.5, -30.0], "rock": "6c6e72", "whole": 4.0, "reach": 10.0}]
    mask = np.array([[rng.random() < 0.3 for _ in range(wide)] for _ in range(deep)])
    plates = {"p%d" % n: (x - 0.5, y - 0.5, x + 1.5, y + 0.5) for n, (x, y) in
              enumerate((box.west + rng.randrange(wide), box.north - rng.randrange(deep)) for _ in range(30))}
    plates["half"] = (3.25, 4.0, 4.5, 5.5)
    held = {"": ["tent", "shed"], "space:yard": ["hut"]}
    return li.Inputs(box, rooms, OVERLAY, ranges, spots, mask, plates, held)


class LandInputsTest(unittest.TestCase):
    def setUp(self):
        from bake.shared import store as store_mod
        self.tmp = tempfile.TemporaryDirectory()
        self.store = store_mod.Store(os.path.join(self.tmp.name, "p.sqlite"))
        self.said = []

    def tearDown(self):
        self.store.close()
        self.tmp.cleanup()

    def build(self, inputs):
        return li.build(inputs, self.store, self.said.append)

    def test_the_tiles_assemble_to_the_whole_box(self):
        inputs = made_up()
        tiled = self.build(inputs)
        box = inputs.box
        np.testing.assert_array_equal(tiled["country"], li.country(inputs.rooms, box))
        np.testing.assert_array_equal(tiled["rock"], li.region_rock(inputs.rooms, inputs.ranges, inputs.spots, OVERLAY, box,
                                                                     inputs.palette["rock_color"]))
        np.testing.assert_array_equal(tiled["owned"], li.owned_image(inputs.mask, inputs.whole, box))

    def test_a_warm_run_solves_nothing_and_an_edit_solves_only_the_tiles_its_window_reaches(self):
        inputs = made_up()
        self.build(inputs)
        calls = []
        solve = li.Inputs.solve
        li.Inputs.solve = lambda own, tile: calls.append(tile) or solve(own, tile)
        try:
            self.build(made_up())
            self.assertEqual(calls, [])
            edited = made_up()
            edited.rooms[0] = dict(edited.rooms[0], terrain="MOUNTAINS" if edited.rooms[0]["terrain"] != "MOUNTAINS" else "FIELD")
            self.build(edited)
        finally:
            li.Inputs.solve = solve
        reach = li.MARGIN["rock"]
        x, y = edited.rooms[0]["x"], edited.rooms[0]["y"]
        for tile in calls:
            part = li.tile_box(edited.box, tile).grown(reach)
            self.assertTrue(part.holds(x, y), tile)
        self.assertTrue(0 < len(calls) < len(li.tiles_of(edited.box)))

    def test_country_never_marks_a_cell_with_a_room_that_is_not_a_mountain(self):
        inputs = made_up()
        values = li.country(inputs.rooms, inputs.box)
        plain = {(r["x"], r["y"]) for r in inputs.rooms if r["terrain"] != "MOUNTAINS"} - \
                {(r["x"], r["y"]) for r in inputs.rooms if r["terrain"] == "MOUNTAINS"}
        for x, y in plain:
            col, row = inputs.box.at(x, y)
            self.assertEqual(values[row, col], 0)
        for r in inputs.rooms:
            if r["terrain"] == "MOUNTAINS":
                col, row = inputs.box.at(r["x"], r["y"])
                self.assertEqual(values[row, col], 255)

    def test_a_whole_plate_clears_its_cells_and_a_partial_plate_is_a_cut(self):
        whole, partial = li.plate_cut({"a": (1.5, 1.5, 3.5, 2.5), "b": (0.25, 0.0, 0.75, 1.0)})
        self.assertEqual(whole, {(2, 2), (3, 2)})
        self.assertEqual(partial, [(0.25, 0.0, 0.75, 1.0)])

    def test_the_game_file_reads_back_with_the_one_decoder(self):
        inputs = made_up()
        images = self.build(inputs)
        with tempfile.TemporaryDirectory() as folder:
            path = os.path.join(folder, li.FILE)
            li.export(folder, inputs, images, self.said.append)
            with open(path, "rb") as handle:
                data = handle.read()
            value = game_file.read_file(path)
            self.assertEqual(os.listdir(folder), [li.FILE])
        self.assertEqual(value["format"], li.FORMAT)
        self.assertEqual(bytes(value["country"]), images["country"].tobytes())
        self.assertEqual(bytes(value["rock"]), images["rock"].tobytes())
        self.assertEqual(bytes(value["owned"]), images["owned"].tobytes())
        self.assertEqual(len(value["plate_cuts"]), len(inputs.partial))
        self.assertEqual({str(frame): sorted(str(rid) for rid in rids) for frame, rids in value["held_rooms"].items()},
                         {"": ["shed", "tent"], "space:yard": ["hut"]})
        self.assertTrue(godot_bytes.MAGIC == data[:4])

    def test_the_step_takes_its_input_and_output_folders_by_name(self):
        with self.assertRaises(SystemExit):
            li.main(["--in=somewhere"])
        from bake import recipe
        self.assertEqual([name for name in recipe.RELEASE_STEPS["8i"].writes if isinstance(name, str)], [li.FILE])

    def test_the_palette_takes_the_overlay_colours_and_turns(self):
        colours = li.palette(OVERLAY)
        self.assertEqual(colours["grass_color"], li.html("666b5a"))
        self.assertAlmostEqual(float(colours["meadow_color"][0]), float(li.html("666b5a")[0]) * 1.047, places=5)
        self.assertEqual(colours["rock_color"], li.html(li.PALETTE["rock_color"]))


ROCK = li.html("62625e")
ROCK_OVERLAY = {
    "regions": {"high": {"land": {"rock": "5d6064", "strata_dip": 0.6}}},
    "areas": {"Peaks": {"region": "high"}, "Red Pass": {"region": "high", "land": {"rock": "6a5651"}}, "Fields": {},
              "Blue Range": {"region": "high", "land": {"rock": "5a6068"}}},
    "rooms": {"mume:5": {"land": {"rock": "6a5651"}}},
}


def rock_room(rid, x, y, terrain, area):
    return {"id": rid, "x": x, "y": y, "terrain": terrain, "land": li.regions.land_of_room(area, "mume:" + rid, ROCK_OVERLAY)}


ROCK_ROOMS = [rock_room("1", 2, 2, "MOUNTAINS", "Peaks"), rock_room("2", 12, 2, "HILLS", "Red Pass"),
              rock_room("3", 20, 2, "MOUNTAINS", "Fields"), rock_room("4", 2, 6, "FIELD", "Peaks"),
              rock_room("5", 26, 2, "MOUNTAINS", "Peaks")]
ROCK_BOX = li.Box(0, 10, 30, 12)


def texel(image, box, x, y):
    col, row = box.at(x, y)
    return image[row, col].astype(np.float64) / 255.0


def near(a, colour, alpha):
    return np.allclose(a, list(li.html(colour)) + [alpha], atol=0.01)


class RegionRockTest(unittest.TestCase):
    def rock(self, rooms=ROCK_ROOMS, ranges=(), spots=(), overlay=ROCK_OVERLAY):
        return li.region_rock(list(rooms), list(ranges), list(spots), overlay, ROCK_BOX, ROCK)

    def test_a_region_hill_or_mountain_cell_is_its_rock_and_eases_into_the_palette_rock(self):
        image = self.rock()
        self.assertEqual(image.shape, (12, 30, 4))
        peaks = texel(image, ROCK_BOX, 2, 2)
        self.assertTrue(near(peaks, "5d6064", 0.3), peaks)
        red = texel(image, ROCK_BOX, 12, 2)
        self.assertTrue(red[0] > red[2] + 0.03 and abs(red[3] - 0.3) < 0.01, red)
        self.assertTrue(np.allclose(texel(image, ROCK_BOX, 3, 2), peaks, atol=0.01))
        far = texel(image, ROCK_BOX, 2, 10)
        self.assertTrue(np.allclose(far, list(ROCK) + [0.5], atol=0.01), far)
        mid = texel(image, ROCK_BOX, 6, 2)
        self.assertTrue(peaks[2] - 0.004 > mid[2] > ROCK[2] + 0.004, mid)
        own = texel(image, ROCK_BOX, 26, 2)
        self.assertTrue(own[0] > own[2] + 0.03 and abs(own[3] - 0.3) < 0.01, own)

    def test_nothing_is_said_where_no_region_says(self):
        self.assertFalse(li.rock_said([rock_room("1", 2, 2, "MOUNTAINS", "Fields")], [], [], ROCK_OVERLAY))
        self.assertTrue(li.rock_said(ROCK_ROOMS, [], [], ROCK_OVERLAY))

    def test_a_range_is_whole_over_its_summits_whatever_room_stands_there(self):
        ranges = [{"area": "Blue Range", "summits": [{"at": [12.0, 2.0], "radius": 1.5}, {"at": [16.0, 2.0], "radius": 1.0}]}]
        image = self.rock(ranges=ranges)
        for x, y in ((12, 2), (11, 2), (13, 3), (16, 2), (14, 2)):
            self.assertTrue(near(texel(image, ROCK_BOX, x, y), "5a6068", 0.3), (x, y))
        self.assertEqual(len(li.range_cells([{"at": [3.0, 2.0], "radius": 1.0}], ROCK_BOX)), 5)

    def test_a_spot_needs_its_colour_a_reach_over_its_whole_and_who_said_it_and_paints_whole_near_its_middle(self):
        spot = {"id": "RH.0", "at": [10.0, 5.0], "rock": "b8b8b3", "whole": 2.0, "reach": 6.0, "reason": "a test",
                "author": "the test", "made": "2026-10-26"}
        self.assertTrue(li.valid_spot(spot))
        self.assertFalse(li.valid_spot({"at": [1.0, 2.0], "rock": "b8b8b3", "whole": 2.0, "reach": 6.0}))
        self.assertFalse(li.valid_spot(dict(spot, reach=1.0)))
        canvas = np.empty((12, 30, 4), np.uint8)
        canvas[:] = li.pixel_byte(list(li.html("665b54")) + [0.75])
        li.paint_spots(canvas, ROCK_BOX, [spot])
        self.assertTrue(near(texel(canvas, ROCK_BOX, 11, 6), "b8b8b3", 0.75))
        eased = texel(canvas, ROCK_BOX, 14, 5)
        self.assertTrue(li.html("665b54")[0] + 0.02 < eased[0] < li.html("b8b8b3")[0] - 0.02, eased)
        self.assertTrue(near(texel(canvas, ROCK_BOX, 17, 5), "665b54", 0.75))

    def test_the_rooms_start_the_walk_in_one_order_whatever_order_they_come_in(self):
        rng = random.Random(5)
        rooms = [rock_room(str(n), rng.randrange(30), 10 - rng.randrange(12), rng.choice(("MOUNTAINS", "HILLS")),
                           rng.choice(("Peaks", "Red Pass"))) for n in range(60)]
        first = self.rock(rooms)
        for _ in range(5):
            rng.shuffle(rooms)
            self.assertTrue(np.array_equal(self.rock(rooms), first))
        ordered = sorted(rooms, key=li.rock_start_order)
        self.assertEqual([(-r["y"], r["x"]) for r in ordered], sorted((-r["y"], r["x"]) for r in rooms))


if __name__ == "__main__":
    unittest.main()
