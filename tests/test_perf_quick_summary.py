"""tools/perf_quick_summary.py reads Godot's --print-fps and --gpu-profile output from a log, the second half of the run.

    python3 -m unittest tests.test_perf_quick_summary
"""
import os
import sys
import unittest

sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "tools"))
import perf_quick_summary as pqs  # noqa: E402

LOG = """Project FPS: 2 (500.00 mspf)
GPU PROFILE (total 0.0ms): 
Long frame 1: 2353 ms (work 1724 ms): kit.load 689 ms
GPU PROFILE (total 3.0ms): 
\t-Render Opaque + Transparent + Tonemap: 2.5ms
\t-Render Shadows: 0.5ms
Project FPS: 40 (25.00 mspf)
GPU PROFILE (total 4.0ms): 
\t-Render Opaque + Transparent + Tonemap: 3.5ms
\t-Setup Sky: 0.5ms
Project FPS: 50 (20.00 mspf)
"""


class PerfQuickSummaryTest(unittest.TestCase):
    def test_fps_second_half(self):
        self.assertEqual(pqs.fps_line(LOG), "print-fps: 3 samples; second half mean 45.0, min 40, max 50")

    def test_gpu_tables_and_means(self):
        tables = pqs.gpu_tables(LOG)
        self.assertEqual(len(tables), 3)
        self.assertEqual(tables[1], {"total": 3.0, "Render Opaque + Transparent + Tonemap": 2.5, "Render Shadows": 0.5})
        lines = pqs.gpu_lines(LOG)
        self.assertIn("2 tables in the second half; total mean 3.50 ms, max 4.00 ms", lines[0])
        self.assertTrue(lines[1].strip().startswith("gpu-profile:   Render Opaque"))

    def test_nothing_drawn(self):
        self.assertIn("no samples", pqs.fps_line("nothing"))
        self.assertIn("no tables", pqs.gpu_lines("nothing")[0])


if __name__ == "__main__":
    unittest.main()
