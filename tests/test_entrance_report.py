"""The bake says aloud which ways in it gave no setting (tools/entrance_report.py)."""
import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools"))
import entrance_report


class EntranceReport(unittest.TestCase):
    def test_every_way_without_a_setting_is_named(self):
        seats = {"unlaid": {"1:north": "a walk across", "2:east": "water before the side", "5:west": "a walk across",
                            "6:south": entrance_report.UNDER},
                 "buildings": {"3:south": {"piece": "house", "laid": False, "inside": True, "why": "another's land under it"},
                               "4:west": {"piece": "hut", "laid": True},
                               "9:north": {"piece": "tower", "laid": True, "inside": True, "air": 0.5, "why": "the land beyond falls away"},
                               "11:north": {"piece": "tower", "laid": True, "inside": True, "air": 0.1, "why": "the land beyond falls away"},
                               "10:north": {"piece": "tower", "laid": True, "inside": True, "why": entrance_report.HAND},
                               "7:east": {"piece": "town", "laid": False, "why": entrance_report.CITY},
                               "8:east": {"piece": "house", "laid": False, "why": entrance_report.UNDER}}}
        lines = entrance_report.lines_of(seats, wet={"5:west"})
        self.assertTrue(lines[0].startswith("WARNING: 5 ways in"))
        text = "\n".join(lines)
        for key in ("1:north", "2:east", "3:south", "5:west", "9:north"):
            self.assertIn(key, text)
        for key in ("4:west", "7:east", "8:east", "10:north", "11:north"):       # laid, a city's own gate, a way from inside a frame: nothing refused
            self.assertNotIn(key, text)
        self.assertIn("mouth 5:west: a walk across -> the free rock rising out of the water at the waterline", text)
        self.assertIn("mouth 2:east: water before the side (a dry room) -> NOTHING is drawn", text)
        self.assertIn("mouth 1:north: a walk across -> a small rock", text)
        self.assertIn("1 ways under the land or the water have nothing to draw (not counted)", text)

    def test_the_edge_table_names_mouths_and_doors_with_no_setting(self):
        edges = [{"a": "1", "dir_a": "north", "class_pair": "land>under/into-space", "portal": {"piece": "cut", "look": "model", "mouth": ""}},
                 {"a": "2", "dir_a": "east", "class_pair": "land>under/into-space", "portal": {"piece": "cut", "look": "model", "mouth": "hump"}},
                 {"a": "3", "dir_a": "west", "class_pair": "land>indoors/into-space", "closure_a": {"kind": "none"}, "portal": {"piece": "door", "look": "door"}},
                 {"a": "4", "dir_a": "west", "class_pair": "land>indoors/into-space", "closure_a": {"kind": "stone"}, "doorway": {"file": "k/gate"},
                  "portal": {"piece": "door", "look": "door"}}]
        text = "\n".join(entrance_report.lines_of({}, table=entrance_report.table_lines(edges)))
        self.assertIn("WARNING: 2 ways in", text)
        self.assertIn("mouth 1:north", text)
        self.assertIn("door 3:west", text)
        self.assertNotIn("2:east", text)
        self.assertNotIn("4:west", text)

    def test_a_door_the_side_stage_laid_something_on_has_something_to_stand_in(self):
        """B5 step 5 (FIX.727: 17396 east, 9083 north): the table alone says a door with no wall and no doorway piece is bare; where side_pieces.bin
        has pieces (the course's gap) or a hold row (a way-in model) on its face or its pair's key, it is not."""
        edges = [{"a": "3", "b": "9", "dir_a": "west", "dir_b": "east", "key": "3:west|9:east", "class_pair": "land>indoors/into-space",
                  "closure_a": {"kind": "none"}, "portal": {"piece": "door", "look": "door", "face": "a"}},
                 {"a": "5", "b": "8", "dir_a": "north", "dir_b": "south", "key": "5:north|8:south", "class_pair": "land>indoors/into-space",
                  "closure_a": {"kind": "none"}, "portal": {"piece": "door", "look": "door", "face": "a"}}]
        bare = "\n".join(entrance_report.lines_of({}, table=entrance_report.table_lines(edges)))
        self.assertIn("door 3:west", bare)
        self.assertIn("door 5:north", bare)
        laid = "\n".join(entrance_report.lines_of({}, table=entrance_report.table_lines(edges, {"3:west|", "5:north|8:south"})))
        self.assertNotIn("door ", laid)

    def test_a_mouth_from_water_says_what_the_game_draws(self):
        seats = {"unlaid": {"1:west": "behind a waterfall", "2:east": "under the water", "3:south": "under a bridge", "4:north": "a walk across"}}
        seats["unlaid"]["5:up"] = "water before the side"
        text = "\n".join(entrance_report.lines_of(seats, wet={"1:west", "3:south", "4:north"}, deep={"5:up"}))
        self.assertIn("5:up: water before the side -> nothing outside", text)
        self.assertIn("1:west: behind a waterfall -> left to the waterfall", text)
        self.assertIn("2:east: under the water -> nothing outside", text)
        self.assertIn("3:south: under a bridge -> nothing under the deck", text)
        self.assertIn("4:north: a walk across -> the free rock rising out of the water", text)
        self.assertNotIn("NOTHING", text)

    def test_nothing_to_say_where_all_are_set(self):
        self.assertEqual(entrance_report.lines_of({"unlaid": {}, "buildings": {"4:west": {"laid": True}}}), [])

    def test_water_rooms_reads_the_class_pair(self):
        edges = [{"a": "1", "b": "2", "dir_a": "north", "dir_b": "south", "class_pair": "water>under/into-space", "portal": {"piece": "cut"}},
                 {"a": "3", "b": "4", "dir_a": "east", "dir_b": "west", "class_pair": "land>under/into-space", "portal": {"piece": "cut"}}]
        self.assertEqual(entrance_report.water_rooms(edges), {"1:north"})

    def test_census_finds_a_frame_standing_proud(self):
        # a frame 6.6 high on a rock lip 4.6 high stands proud by 2.0; under a face 8 high it is backed; a knoll falling away behind
        # a frame leaves its back in the air
        import numpy as np
        jj, ii = np.mgrid[0:20, -12:13]
        out, along = jj * 2.0 - 4.0, ii * 2.0
        box = (-2.0, 2.0, 6.6, 3.0)
        for land, proud in ((4.6, True), (8.0, False)):
            over = np.where(out > 2.0, land, 0.0)
            b = entrance_report.backing(over, out, along, (2.0, 0.0), box)
            self.assertEqual(entrance_report.proud_of(b), proud, b)
        over = np.where((out > 2.0) & (out < 4.0), 8.0, 0.0)
        self.assertTrue(entrance_report.proud_of(entrance_report.backing(over, out, along, (2.0, 0.0), box)))

    def test_a_laid_frame_is_set_into_rock_behind_and_beside_it(self):
        # MAPEDIT.887 (2718 W): "the back side of the entrance does not touch the actual wall". A pocket laid into a hill (mouth_land
        # pocket()) and its frame fitted (mouth_frames.fit() with fill_of()): at every seat between the grid's points the land at the
        # frame's back plane stands at its top (no ramp open to the sky behind it) and beside both its sides 2/3 of its height
        import numpy as np
        sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
        from bake import mouth_frames as mf, mouth_land as ml
        row = next(r for r in mf.table() if r["id"] == "way_cave_mouth_narrow")
        jj, ii = np.mgrid[-12:13, -2:14]
        ex, ny = ii / 8.0, jj / 8.0                       # cells, a point every 2 units; the side line at x 0, the room west of it
        out, along = ex * ml.CELL, ny * ml.CELL
        for k in range(8):
            seat = (2.0 + 0.25 * k, 0.0)
            over = ml.pocket(np.full(ex.shape, 6.0), ex, ny, (seat[0] / ml.CELL, 0.0), (-1.0, 0.0), 0.0, 2.0, earth=True, half=3.0)[0]
            fill = mf.fill_of(out, along, seat)
            got = {}
            for name, scale in (("fill", mf.fit(row, 6.0, over=-mf.UNDER_LAND, fill=fill)), ("old", mf.fit(row, 6.0, over=-mf.UNDER_LAND))):
                got[name] = entrance_report.setting(over, out, along, seat, entrance_report.frame_box(row, scale))
            self.assertEqual(got["fill"]["classes"], [], (seat, got))
            if k == 0:      # the frame drawn only to POCKET_DEPTH stood before the ramp up to the back row: open behind
                self.assertIn("back not in rock", got["old"]["classes"], got)

    def test_a_frame_behind_the_shallow_pocket_has_its_sides_in_the_face(self):
        # 2026-11-18: a narrow frame 1.6 deep behind the shallow pocket, the floor before the face: as drawn (the face's cut stands at the
        # seat) its sides stand in the face, though the grid's rows a unit round it (the floor's and the face's) have a median of half the
        # face (the census read 35 "sides open"); with another's land at the floor beside one side, that side is open
        import numpy as np
        sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
        from bake import mouth_frames as mf, mouth_land as ml
        row = next(r for r in mf.table() if r["id"] == "way_cave_mouth_narrow")
        jj, ii = np.mgrid[-12:13, -6:14]
        out, along = ii * 2.0, jj * 2.0                    # a point every 2 units; the side line at 0, the room before it
        for k in range(8):
            seat = (0.25 * k, 0.0)
            beside = -ml.POCKET_HALF - 1.0
            over = np.where(out >= seat[0], 6.0, 0.0)
            scale = mf.fit(row, 6.0, over=-mf.UNDER_LAND, fill=mf.fill_of(out, along, seat))
            for land, open_ in ((lambda o, at: np.where(o >= seat[0], 6.0, 0.0), []),
                                (lambda o, at: np.where((o >= seat[0]) & (at > beside), 6.0, 0.0), ["sides open"])):
                got = entrance_report.setting(over, out, along, seat, entrance_report.frame_box(row, scale), land=land)
                self.assertEqual(got["classes"], open_, (seat, got))

    def test_a_mouth_on_the_land_with_no_seat_is_the_small_closed_rock_where_installed(self):
        """The census names what the game draws (CaveMouth.knob_frame()): the closed rock where one of FREE_FRAMES is installed, a
        through frame standing free only where none is; both classes are printed, the other 0."""
        import json
        import os
        import tempfile
        self.assertEqual(entrance_report.land_knob(True), (entrance_report.KNOB_ON_LAND, entrance_report.KNOB_THROUGH))
        self.assertEqual(entrance_report.land_knob(False), (entrance_report.KNOB_THROUGH, entrance_report.KNOB_ON_LAND))
        self.assertEqual(entrance_report.KNOB_ON_LAND, "small closed rock on land")
        with tempfile.TemporaryDirectory() as root:
            self.assertFalse(entrance_report.closed_rock_installed(root))
            os.makedirs(os.path.join(root, "data", "props"))
            os.makedirs(os.path.join(root, "assets"))
            with open(os.path.join(root, "data", "props", "free_mouths.json"), "w") as handle:
                json.dump({"frames": [{"id": "rock_entrance_free", "path": "res://assets/rock.glb"}]}, handle)
            self.assertFalse(entrance_report.closed_rock_installed(root), "its row, but not its model")
            open(os.path.join(root, "assets", "rock.glb"), "w").close()
            self.assertTrue(entrance_report.closed_rock_installed(root))



class OddFamily(unittest.TestCase):
    def test_a_mouths_face_unlike_its_rooms_others_or_no_ground_alone(self):
        self.assertEqual(entrance_report.odd_family("nR0eS1", "e"), "sandstone")
        self.assertEqual(entrance_report.odd_family("nR0eR1", "e"), "")
        self.assertEqual(entrance_report.odd_family("eS1", "e"), "sandstone", "alone and orange: no room's ground")
        self.assertEqual(entrance_report.odd_family("eC1", "e"), "", "alone, the room's earth")

    def test_an_open_cut_behind_the_plate_is_counted(self):
        # the census class (MAPEDIT.887, FIX.531): land behind a bare plate (0.4 behind the seat) within its width lying under the
        # plate's top; a bare opening's top read over the floor (its clear height)
        import numpy as np
        out, along = np.meshgrid(np.arange(-5.0, 14.0, 2.0), np.arange(-7.0, 9.0, 2.0), indexing="ij")
        bare, low = {"bare": [2.6, 3.3]}, {"bare": [5.0, 1.8], "open": True}
        self.assertEqual(entrance_report.plate_of(low, {})[3], 1.8)
        seat = (3.0, 0.0)
        whole = np.where(out >= 5.0, 4.6, 0.0)                          # the back row the first behind the plate: the hill whole
        hollow = np.where(out >= 7.0, 4.6, 0.0)                         # the old pocket: a floor row behind the plate
        self.assertEqual(entrance_report.open_behind(whole, out, along, seat, entrance_report.plate_of(bare, {})), 0.0)
        self.assertEqual(entrance_report.open_behind(hollow, out, along, seat, entrance_report.plate_of(bare, {})), 3.3)
        self.assertEqual(entrance_report.open_behind(np.where(out >= 5.0, 1.8, 0.0), out, along, seat, entrance_report.plate_of(low, {})), 0.0)
        b = entrance_report.backing(np.where((out >= 5.0) | (np.abs(along) >= 2.5), 1.8, -1.2), out, along, seat, (-2.5, 2.5, 1.8, 2.7))
        self.assertFalse(entrance_report.proud_of(b), b)


class HandPlaced(unittest.TestCase):
    """A seated mouth whose model a hand stands elsewhere in the room (a room place `exit:<side>` with `at`) is listed apart, not judged
    behind a plate that is not at its pocket (5706 west, FIX.555); one a hand stands at its seat is judged as any."""

    def test_the_north_west_corner_is_away_and_turned(self):
        why = entrance_report.hand_away((-5.25, 5.25), "west", [0.0, 0.0])
        self.assertIn("5.9 units", why)
        self.assertIn("turned 45", why)

    def test_at_its_seat_it_is_judged(self):
        self.assertEqual(entrance_report.hand_away((-8.0, 0.0), "west", [0.0, 0.0]), "")
        self.assertEqual(entrance_report.hand_away((0.0, -9.5), "south", [1.5, 0.0]), "")
        self.assertEqual(entrance_report.hand_away((-7.5, 0.0), "west", [-0.5, 0.0]), "")
        self.assertNotEqual(entrance_report.hand_away((-8.0, 3.0), "west", [0.0, 0.0]), "", "slid along the side")


if __name__ == "__main__":
    unittest.main()
