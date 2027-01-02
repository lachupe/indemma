"""Every planned house of data/house_kit/street_plots.json has a free lot in the committed layout data.
The ground and the water of a lot come from the baked land and are not checked here.

    python3 -m unittest tests.test_street_plots
"""
import json
import unittest
from pathlib import Path

from bake.layout_py import rect_index
from bake.shared import mapxml, paths

ROOT = Path(__file__).resolve().parents[1]
CELL = 16.0
STEPS = {"west": (-1, 0), "north": (0, 1), "east": (1, 0), "south": (0, -1)}
BELOW, ABOVE = 1, 2
SEEN_AT_THE_ENDS = ("11504", "11506", "11507", "11515", "11520")


def read(path):
    return json.loads((ROOT / path).read_text(encoding="utf-8"))


def lot_of(rect, plot):
    step = STEPS[plot["side"]]
    across = 0 if step[0] else 1
    if rect[2 + 1 - across] != 1.0:
        return None
    size = [1.0, 1.0]
    size[across] = plot.get("depth_m", CELL) / CELL
    inset = plot.get("inset_m", 0.0) / CELL
    middle = [rect[i] + rect[2 + i] / 2 + step[i] * (rect[2 + i] + size[i]) / 2 for i in (0, 1)]
    return [middle[i] - size[i] / 2 + inset for i in (0, 1)] + [size[i] - 2 * inset for i in (0, 1)]


def fault(room, plot, rects, exits):
    if room not in rects:
        return "the room does not lie in %s" % plot["frame"]
    rect, storey = rects[room]
    lot = lot_of(rect, plot)
    if lot is None:
        return "the side is no whole cell long"
    if plot["side"] in exits.get(room, ()):
        return "a way leads through the side"
    taken = sorted(other for other, (there, level) in rects.items()
                   if storey - BELOW <= level <= storey + ABOVE and rect_index.rects_overlap(there, lot))
    return "the lot is taken by %s" % taken if taken else ""


class StreetPlots(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.plots = read("data/house_kit/street_plots.json")
        cls.hand = read("data/overlays/layout_hand.json")["rooms"]
        cls.spaces = read("data/overlays/found.json")["spaces"]
        cls.rooms = {"mume:%s" % room.server: room for room in mapxml.rooms_of(paths.map_path())}
        cls.exits = {key: {way.dir for way in room.exits if way.to} for key, room in cls.rooms.items()}

    def rects(self, frame):
        nested = {key for name, space in self.spaces.items() if space.get("parent") == frame for key in space["rooms"]}
        found = {}
        for key in set(self.spaces[frame]["rooms"]) | {key for key, plot in self.plots.items() if plot["frame"] == frame}:
            row, room = self.hand.get(key, {}), self.rooms.get(key)
            local = row.get("local")
            if room is None or (local["space"] != frame if local else key in nested):
                continue
            at = local["at"] if local else (room.x, room.y, room.z)
            size = row.get("size", {}).get("cells", [1, 1])
            found[key] = ([at[0] - size[0] / 2, at[1] - size[1] / 2, size[0], size[1]], round(at[2]))
        return found

    def test_every_planned_house_has_a_free_lot(self):
        self.assertTrue(self.plots)
        rects = {frame: self.rects(frame) for frame in {plot["frame"] for plot in self.plots.values()}}
        for key, plot in self.plots.items():
            with self.subTest(room=self.rooms[key].id, side=plot["side"]):
                self.assertEqual(fault(key, plot, rects[plot["frame"]], self.exits), "")

    def test_no_two_planned_houses_share_a_lot(self):
        for frame in {plot["frame"] for plot in self.plots.values()}:
            rects = self.rects(frame)
            lots = sorted((key, lot_of(rects[key][0], plot)) for key, plot in self.plots.items() if plot["frame"] == frame)
            for i, (key, lot) in enumerate(lots):
                for other, there in lots[i + 1:]:
                    self.assertFalse(rect_index.rects_overlap(lot, there), (self.rooms[key].id, self.rooms[other].id))

    def test_a_house_whose_ends_are_seen_from_a_street_fills_its_lot(self):
        fills = {str(self.rooms[key].id): plot.get("fill") for key, plot in self.plots.items()}
        self.assertEqual({room: fills.get(room) for room in SEEN_AT_THE_ENDS}, dict.fromkeys(SEEN_AT_THE_ENDS, True))

    def test_a_taken_lot_a_way_and_a_short_side_are_faults(self):
        plot = {"frame": "town", "side": "east"}
        street = {"a": ([0.0, 0.0, 0.5, 1.0], 0)}
        self.assertEqual(fault("a", plot, street, {}), "")
        for level, free in ((-2, True), (-1, False), (2, False), (3, True)):
            self.assertEqual(fault("a", plot, {**street, "b": ([1.25, 0.5, 1.0, 1.0], level)}, {}) == "", free, level)
        self.assertEqual(fault("a", {**plot, "depth_m": 8}, {**street, "b": ([1.0, 0.0, 1.0, 1.0], 0)}, {}), "")
        self.assertIn("way", fault("a", plot, street, {"a": {"east"}}))
        self.assertIn("whole cell", fault("a", {**plot, "side": "north"}, street, {}))
        self.assertIn("does not lie", fault("c", plot, street, {}))


if __name__ == "__main__":
    unittest.main()
