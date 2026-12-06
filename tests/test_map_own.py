"""tools/map_own.py names the map tests that cannot share a Godot (PERF.57): by the machine's own record of passed runs,
over a peak or a run time, never a test already own, serial or idle, never one outside the map tier."""
import importlib.util
import tempfile
import unittest
from pathlib import Path

HERE = Path(__file__).resolve().parent
spec = importlib.util.spec_from_file_location("map_own", HERE.parent / "tools" / "map_own.py")
map_own = importlib.util.module_from_spec(spec)
spec.loader.exec_module(map_own)


def line(at: str, name: str, ran: float, peak: int, code: int = 0) -> str:
    return f"{at} waited=0.2 ran={ran} code={code} peak={peak} wt=/w sha=abc cmd=tests/{name}.gd"


class MapOwn(unittest.TestCase):
    def setUp(self):
        self.tests = Path(tempfile.mkdtemp())
        for name, header in {"big_smoke": "# tier: map", "long_smoke": "# tier: map timeout=900 -- --x=1", "small_smoke": "# tier: map",
                             "own_smoke": "# tier: map own", "fast_smoke": "# tier: fast", "serial_smoke": "# tier: map serial"}.items():
            (self.tests / f"{name}.gd").write_text(header + "\nextends Node\n")

    def test_the_picked_are_over_a_peak_or_a_time_and_only_map_and_not_alone_yet(self):
        lines = [line("2026-12-01T10:00:00", "big_smoke", 40, 11000), line("2026-12-01T11:00:00", "big_smoke", 50, 11200),
                 line("2026-12-01T10:00:00", "long_smoke", 300, 3000), line("2026-12-01T10:00:00", "small_smoke", 20, 3000),
                 line("2026-12-01T10:00:00", "own_smoke", 500, 20000), line("2026-12-01T10:00:00", "fast_smoke", 500, 20000),
                 line("2026-12-01T10:00:00", "serial_smoke", 500, 20000), line("2026-12-01T10:00:00", "small_smoke", 900, 90000, code=1)]
        picked = map_own.chosen(map_own.runs(lines), self.tests, 8500, 200.0)
        self.assertEqual([row[0] for row in picked], ["big_smoke", "long_smoke"])
        self.assertEqual(picked[0][2], 11100)

    def test_old_runs_are_left_out(self):
        lines = [line("2026-10-01T10:00:00", "big_smoke", 40, 20000)]
        self.assertEqual(map_own.runs(lines, "2026-11-20"), {})

    def test_a_resident_size_alone_picks_by_peak_and_never_by_time(self):
        found = {"big_smoke": [(float("nan"), 12000)], "small_smoke": [(float("nan"), 3000)]}
        picked = map_own.chosen(found, self.tests, 8500, 200.0)
        self.assertEqual([row[0] for row in picked], ["big_smoke"])


if __name__ == "__main__":
    unittest.main()
