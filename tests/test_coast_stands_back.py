"""The coast stands back from every dry room (FIX.673, ADR 0414): bake/land/land_blend.py stand_back() on a made-up coast, and the release
check bake/verification/checks.py dry_plate_sea_faults(). Rules any correct map satisfies: no sea inside a dry room's rectangle, the water
kept under a deck, a bridge and a room of water, a lake left alone, the new shore wandering off the cells' lines."""
import unittest

import numpy as np
from PIL import Image

from bake.land import land_blend
from bake.land.sea import sea_mask
from bake.shared import land_codecs
from bake.shared.grid import rect_texels
from bake.verification.checks import dry_plate_sea_faults

TEXELS = 4
BOX = {"west": 0, "east": 23, "south": 0, "north": 23}
SIZE = ((BOX["east"] - BOX["west"] + 1) * TEXELS, (BOX["north"] - BOX["south"] + 1) * TEXELS)


def room(x, y, terrain="FIELD", **more):
    return dict({"x": x, "y": y, "z": 0, "terrain": terrain, "name": "%s %d,%d" % (terrain, x, y)}, **more)


def made_up():
    """Sea over the west half (x < 12) and a lake inland; a strip of dry rooms out in the sea (x 6-7), a room of water beside them (x 5),
    a deck (x 9, y 4) and a bridge (x 9, y 6) in the sea, a dry room on the lake (x 18, y 18) and a dry room on the land (x 16, y 4)."""
    columns, rows = SIZE
    blue = np.zeros((rows, columns), np.uint8)
    blue[:, : 12 * TEXELS] = 255
    lake = slice((BOX["north"] - 19) * TEXELS, (BOX["north"] - 16) * TEXELS)
    blue[lake, 17 * TEXELS: 20 * TEXELS] = 255
    masks = [Image.new("L", SIZE, 0), Image.new("L", SIZE, 0), Image.frombytes("L", SIZE, blue.tobytes()), Image.new("L", SIZE, 0)]
    rooms = {}
    for y in range(8, 16):
        rooms["s%d" % y] = room(6, y)
        rooms["t%d" % y] = room(7, y, "BRUSH")
        rooms["w%d" % y] = room(5, y, "WATER")
    rooms["deck"] = room(9, 4, "CITY", deck_front="wharf")
    rooms["bridge"] = room(9, 6, "ROAD")
    rooms["lake"] = room(18, 18)
    rooms["land"] = room(16, 4)
    rooms["up"] = dict(room(9, 20), z=1)
    surface = [-2.0] * (columns * rows)
    laid = {}
    for room_id, r in rooms.items():
        if r["terrain"] in ("FIELD", "BRUSH", "CITY", "ROAD"):
            for i, j in rect_texels((r["x"] - 0.5, r["y"] - 0.5, 1.0, 1.0), BOX, TEXELS):
                surface[j * columns + i] = laid[j * columns + i] = 0.4
    return rooms, masks, surface, laid


def sea_of(masks):
    return np.frombuffer(bytes(sea_mask(Image.merge("RGBA", masks).tobytes(), *SIZE)), np.uint8).reshape(SIZE[1], SIZE[0]) > 0


def texels_of(r):
    return rect_texels((r["x"] - 0.5, r["y"] - 0.5, 1.0, 1.0), BOX, TEXELS)


class StandBack(unittest.TestCase):
    def setUp(self):
        self.rooms, self.masks, self.surface, self.laid = made_up()
        self.before = np.array(self.masks[2])
        self.report = land_blend.stand_back(self.rooms, set(), {"bridge"}, BOX, TEXELS, self.masks, self.surface, self.laid)
        self.after = np.array(self.masks[2])
        self.sea = sea_of(self.masks)

    def test_no_dry_room_holds_sea(self):
        for room_id in [k for k in self.rooms if k[0] in "st"]:
            self.assertFalse(any(self.sea[j, i] for i, j in texels_of(self.rooms[room_id])), room_id)
        self.assertEqual(self.report["rooms"], 16)

    def test_decks_bridges_and_water_keep_their_water(self):
        for room_id in ["deck", "bridge"] + ["w%d" % y for y in range(8, 16)]:
            for i, j in texels_of(self.rooms[room_id]):
                self.assertEqual(self.after[j, i], self.before[j, i], room_id)
                self.assertTrue(self.sea[j, i], room_id)

    def test_lakes_rivers_other_storeys_and_dry_shores_are_left(self):
        for room_id in ("lake", "up"):
            for i, j in texels_of(self.rooms[room_id]):
                self.assertEqual(self.after[j, i], self.before[j, i], room_id)
        changed = np.argwhere(self.after != self.before)
        east, north = BOX["west"] - 0.5 + (changed[:, 1] + 0.5) / TEXELS, BOX["north"] + 0.5 - (changed[:, 0] + 0.5) / TEXELS
        self.assertTrue(np.all((east > 4.5) & (east < 9.0) & (north > 6.5) & (north < 16.5)))

    def test_the_shore_wanders(self):
        columns = SIZE[0]
        rows = range((BOX["north"] - 15) * TEXELS + TEXELS // 2, (BOX["north"] - 8) * TEXELS + TEXELS // 2)
        shore = [int(self.after[j, 8 * TEXELS + 1]) for j in rows]
        self.assertGreater(len(set(shore)), 3)
        self.assertLess(min(shore), 128)
        self.assertGreater(max(shore), 128)
        self.assertTrue(all(self.after[j, i] == self.before[j, i] for j in rows for i in range(9 * TEXELS, 11 * TEXELS)))
        for j in rows:
            index = j * columns + 8 * TEXELS + 1
            if self.after[j, 8 * TEXELS + 1] < 128:
                self.assertGreater(self.surface[index], -2.0)

    def test_the_same_everywhere(self):
        rooms, masks, surface, laid = made_up()
        land_blend.stand_back(rooms, set(), {"bridge"}, BOX, TEXELS, masks, surface, laid)
        self.assertTrue(np.array_equal(np.array(masks[2]), self.after))
        self.assertEqual(surface, self.surface)


class OpenSeaSide(unittest.TestCase):
    def setUp(self):
        self.rooms, self.masks, self.surface, self.laid = made_up()
        for y in range(8, 16):
            del self.rooms["w%d" % y]
        land_blend.stand_back(self.rooms, set(), {"bridge"}, BOX, TEXELS, self.masks, self.surface, self.laid, [("s10", "west")])
        self.after, self.sea = np.array(self.masks[2]), sea_of(self.masks)
        own = texels_of(self.rooms["s10"])
        self.own, self.west = own, min(i for i, _ in own)
        self.rows = sorted({j for _, j in own})

    def test_the_sea_meets_an_open_sea_side_and_the_room_stays_land(self):
        self.assertFalse(any(self.sea[j, i] for i, j in self.own))
        for j in self.rows:
            for i in range(self.west - TEXELS // 2, self.west):
                self.assertTrue(self.sea[j, i])
                self.assertEqual(self.surface[j * SIZE[0] + i], -2.0)

    def test_the_cut_wanders_and_fades_past_the_sides_ends(self):
        first = self.west - 1
        self.assertGreater(len({int(self.after[j, first]) for j in self.rows}), 1)
        for start, step in ((self.rows[0] - 1, -1), (self.rows[-1] + 1, 1)):
            fade = [int(self.after[start + step * k, first]) for k in range(TEXELS)]
            self.assertEqual(fade, sorted(fade, reverse=True))
            self.assertGreater(fade[0], 0)
            self.assertGreater(fade[0], fade[-1])


class CaveMouthOnTheCoast(unittest.TestCase):
    def test_a_places_room_of_water_before_a_mouth_keeps_its_water(self):
        """A cave mouth on a room of water's side, the room before it a place's (left out of the land) room of water, a dry room of the
        world beside that: the dry room's shore never takes the place's water, so the mouth stage still finds the water before the side
        and draws its rock at the water (bake1217z: 104383:south|104402:north, rock_face, no seat after the stand-back). A place's dry
        room stands nothing back."""
        rooms, masks, surface, laid = made_up()
        rooms["mouth"] = room(2, 12, "WATER")
        rooms["cove"] = room(2, 11, "WATER")
        rooms["shore"] = room(2, 10)
        rooms["placed"] = room(3, 4)
        for i, j in texels_of(rooms["shore"]):
            surface[j * SIZE[0] + i] = laid[j * SIZE[0] + i] = 0.4
        before = np.array(masks[2])
        report = land_blend.stand_back(rooms, {"cove", "placed"}, {"bridge"}, BOX, TEXELS, masks, surface, laid)
        after, sea = np.array(masks[2]), sea_of(masks)
        for i, j in texels_of(rooms["cove"]) + texels_of(rooms["mouth"]):
            self.assertEqual(after[j, i], before[j, i])
            self.assertTrue(sea[j, i])
        self.assertFalse(any(sea[j, i] for i, j in texels_of(rooms["shore"])))
        for i, j in texels_of(rooms["placed"]):
            self.assertEqual(after[j, i], before[j, i])
        self.assertEqual(report["rooms"], 17)


class DryPlates(unittest.TestCase):
    def test_a_dry_plate_in_the_sea_is_a_fault_and_water_deck_bridge_are_not(self):
        rooms, masks, _surface, _laid = made_up()
        sea = sea_of(masks)
        plates = {"6": {"class": "field", "middle": [6, 10], "part": [16, 16]},
                  "7": {"class": "field", "middle": [16, 4], "part": [16, 16]},
                  "8": {"class": "water", "middle": [5, 10], "part": [16, 16]},
                  "9": {"class": "city", "kind": "deck", "middle": [9, 4], "part": [16, 8]},
                  "10": {"kind": "bridge", "c": [9, 6]},
                  "11": {"class": "field", "middle": [6.25, 12.25], "part": [8, 8]}}
        self.assertEqual(dry_plate_sea_faults(plates, sea, BOX, TEXELS), ["6", "11"])
        land_blend.stand_back(rooms, set(), {"bridge"}, BOX, TEXELS, masks, _surface, _laid)
        self.assertEqual(dry_plate_sea_faults(plates, sea_of(masks), BOX, TEXELS), [])


if __name__ == "__main__":
    unittest.main()
