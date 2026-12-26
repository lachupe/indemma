# reads: world
import gzip
import json
import unittest

import numpy as np

from bake.shared import grid
from tests.test_havens_beacons import ROOMS, read
from tools.house_lab import havens_beacons as beacons

WORLD = beacons.ROOT / "data/world"


def clearance(readings, rooms, ways, edges):
    for name, room_id, frame in (("harlond", "1705", "space:inside-the-lighthouse"),
                                 ("forlond", "1781", "space:lighthouse-2")):
        row = readings[ROOMS[name]]
        lamp = next(item for item in row["hand"] if item["prop"] == "lamp")
        position = np.array(lamp["at"])
        model = read(beacons.targets(beacons.OUT, name)[0])
        coords = np.concatenate([surface[1] for surface in model])
        radius = float(np.linalg.norm(coords[:, [0, 2]], axis=1).max())
        rect = edges["frames"][frame]["rooms"][room_id]
        extent = np.asarray(rect[2:4]) * grid.CELL_UNITS / 2
        way = ways["ends"][room_id]["down"]
        point = np.asarray(way["at"])
        opening = np.asarray(way["opening_off"]).reshape(2, 2)
        low, high = point + opening[0], point + opening[1]
        yield name, "within the room", bool(np.all(np.abs(position) + radius + .35 < extent))
        nearest = np.clip(position, low, high)
        yield name, "clear of the actual stair", float(np.linalg.norm(position - nearest)) > radius + .35
        arrive = point + np.asarray(way["arrive_off"])
        length_squared = float(arrive @ arrive)
        fraction = float(np.clip(position @ arrive / length_squared, 0, 1)) if length_squared else 0.0
        yield name, "clear of the path from the landing", float(np.linalg.norm(position - arrive * fraction)) > radius + .35
        yield name, "has actual down exit", "down" in rooms["rooms"][room_id]["exits"]


@unittest.skipUnless(all((WORLD / name).is_file() for name in ("ways.json.gz", "edges.json.gz", "rooms.json.gz")), "no baked world")
class HavensBeaconClearance(unittest.TestCase):
    def test_each_beacon_keeps_its_room_and_actual_stair_passable(self):
        readings = json.loads((beacons.ROOT / "data/overlays/readings.json").read_text())["rooms"]
        def baked(name):
            with gzip.open(WORLD / name, "rt") as stream:
                return json.load(stream)
        for name, fact, result in clearance(readings, baked("rooms.json.gz"), baked("ways.json.gz"), baked("edges.json.gz")):
            self.assertTrue(result, f"{name}: {fact}")


if __name__ == "__main__":
    unittest.main()
