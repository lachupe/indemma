# tier: fast
import os
import random
import sys
import tempfile
import unittest

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

import numpy as np  # noqa: E402
from bake import game_file, godot_bytes, land_inputs as li  # noqa: E402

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
    return li.Inputs(box, rooms, OVERLAY, ranges, spots, mask, plates)


class LandInputsTest(unittest.TestCase):
    def setUp(self):
        from bake import store as store_mod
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
            from bake import world_io
            world = world_io.WorldFolder(folder)
            li.export(world, inputs, images, self.said.append)
            data = world.read_bytes(li.FILE)
            value = game_file.read_file(world.path(li.FILE))
        self.assertEqual(value["format"], li.FORMAT)
        self.assertEqual(bytes(value["country"]), images["country"].tobytes())
        self.assertEqual(bytes(value["rock"]), images["rock"].tobytes())
        self.assertEqual(bytes(value["owned"]), images["owned"].tobytes())
        self.assertEqual(len(value["plate_cuts"]), len(inputs.partial))
        self.assertTrue(godot_bytes.MAGIC == data[:4])

    def test_the_palette_takes_the_overlay_colours_and_turns(self):
        colours = li.palette(OVERLAY)
        self.assertEqual(colours["grass_color"], li.html("666b5a"))
        self.assertAlmostEqual(float(colours["meadow_color"][0]), float(li.html("666b5a")[0]) * 1.047, places=5)
        self.assertEqual(colours["rock_color"], li.html(li.PALETTE["rock_color"]))


if __name__ == "__main__":
    unittest.main()
