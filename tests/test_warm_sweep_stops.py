import importlib.util
import json
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
spec = importlib.util.spec_from_file_location("warm_sweep_stops", ROOT / "tools/warm_sweep_stops.py")
sweep = importlib.util.module_from_spec(spec)
spec.loader.exec_module(sweep)


def layout() -> dict:
    rooms = {}
    for index in range(400):
        rooms["r%04d" % index] = {"frame": "world", "storey": index % 2, "centre": [(index % 40) * 3.0, (index // 40) * 3.0]}
    rooms["m1"] = {"frame": "mini", "storey": 0, "centre": [0.0, 0.0]}
    rooms["m2"] = {"frame": "mini", "storey": 0, "centre": [500.0, 0.0]}
    return rooms


class WarmSweepStops(unittest.TestCase):
    def test_every_room_is_within_a_stop(self) -> None:
        rooms = layout()
        radius, cap = sweep.reach_cells(), sweep.room_cap()
        stops = sweep.choose(rooms, radius, cap)
        self.assertEqual(set(rooms), sweep.covered_all(rooms, stops, radius, cap))
        self.assertLess(len(stops), len(rooms))

    def test_stops_are_deterministic_and_unique(self) -> None:
        rooms = layout()
        radius, cap = sweep.reach_cells(), sweep.room_cap()
        first = sweep.choose(rooms, radius, cap)
        self.assertEqual(first, sweep.choose(dict(reversed(list(rooms.items()))), radius, cap))
        self.assertEqual(len(first), len(set(first)))

    def test_the_cap_adds_stops(self) -> None:
        rooms = layout()
        radius = sweep.reach_cells()
        self.assertGreater(len(sweep.choose(rooms, radius, 5)), len(sweep.choose(rooms, radius, len(rooms))))

    def test_shards_are_disjoint_and_complete(self) -> None:
        stops = sweep.choose(layout(), sweep.reach_cells(), sweep.room_cap())
        for count in (1, 2, 3, 7):
            parts = [sweep.shard_of(stops, "%d/%d" % (index, count)) for index in range(1, count + 1)]
            joined = [stop for part in parts for stop in part]
            self.assertEqual(sorted(joined), sorted(stops))
            self.assertEqual(len(joined), len(set(joined)))

    def test_only_and_shard_through_main(self) -> None:
        with tempfile.TemporaryDirectory() as work:
            dump = Path(work) / "layout.json"
            out = Path(work) / "stops.json"
            dump.write_text(json.dumps({"rooms": layout()}))
            self.assertEqual(0, sweep.main(["--layout", str(dump), "--out", str(out), "--only", "r0001,m2"]))
            self.assertEqual(["r0001", "m2"], json.loads(out.read_text())["stops"])
            self.assertEqual(2, sweep.main(["--layout", str(dump), "--out", str(out), "--only", "nope"]))
            self.assertEqual(0, sweep.main(["--layout", str(dump), "--out", str(out), "--shard", "1/2"]))
            first = json.loads(out.read_text())["stops"]
            self.assertEqual(0, sweep.main(["--layout", str(dump), "--out", str(out), "--shard", "2/2"]))
            second = json.loads(out.read_text())["stops"]
            self.assertFalse(set(first) & set(second))

    def test_radius_and_cap_come_from_the_game(self) -> None:
        self.assertGreater(sweep.reach_cells(), 0)
        self.assertGreater(sweep.room_cap(), 0)


if __name__ == "__main__":
    unittest.main()
