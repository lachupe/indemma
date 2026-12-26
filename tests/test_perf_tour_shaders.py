"""The tour log's pipeline requests by phase of the start (tools/perf_tour_shaders.py, PERF.227).

    python3 -m unittest tests.test_perf_tour_shaders
"""
import os
import subprocess
import sys
import tempfile
import unittest

ROOT = os.path.join(os.path.dirname(__file__), "..")
sys.path.insert(0, os.path.join(ROOT, "tools"))
import perf_tour  # noqa: E402
import perf_tour_shaders  # noqa: E402


def shader_row(ms: int, frame: int, **counts: int) -> str:
    sources = " ".join("%s=%d" % (source, counts.get(source, 0)) for source in perf_tour.SOURCES)
    return "SHADER phase=play_compile ms=%d frame=%d room=a:1 frame_ms=20.0 %s fog=1 arrived=0 kinds=none" % (ms, frame, sources)


WARM = "draw=0 surface=7 canvas=0 mesh=9 specialization=30 running=1"
VIEW = "SHADER phase=view_shown ms=100 frame=10 pipelines=5 shown=%d of 3 capped=false warm_start=%s"


def shader_log(warm: str = WARM) -> list[str]:
    return [
        "Godot Engine v4",
        VIEW % (0, "true"),
        shader_row(110, 11, surface=4, specialization=2),
        shader_row(120, 12, surface=3, mesh=1),
        "SHADER phase=tail ms=120 frame=12 pipelines=8 kinds=3",
        shader_row(120, 12, specialization=1),
        "SHADER phase=wait_end ms=150 frame=20 pipelines=9 next=x marker_ms=30 quiet_ms=5 kinds=a",
        "SHADER phase=pass_end ms=170 frame=21 pipelines=9 pass=tail shown=3 skipped=0 capped=false",
        "START label=run loading_ms=1 settled_ms=2",
        shader_row(200, 30, specialization=4),
        "TOUR run leg=a start=1",
        "TOUR_WARM run " + warm,
    ]


class PerfTourShaders(unittest.TestCase):
    def read(self, lines: list[str], end: str = "\n") -> tuple[bool, str]:
        complete, said = perf_tour_shaders.report_of("\n".join(lines) + end)
        return complete, "\n".join(said)

    def assert_partial(self, lines: list[str], reason: str, end: str = "\n") -> str:
        complete, said = self.read(lines, end)
        self.assertFalse(complete, said)
        self.assertIn("shader evidence: partial", said)
        self.assertNotIn("shader evidence: complete", said)
        self.assertIn(reason, said)
        return said

    def test_rows_are_placed_by_their_order_not_their_time(self) -> None:
        complete, said = self.read(shader_log())
        self.assertTrue(complete, said)
        self.assertIn("phase early_view rows=2 canvas=0 mesh=1 surface=7 draw=0 specialization=2", said)
        self.assertIn("phase tail rows=1 canvas=0 mesh=0 surface=0 draw=0 specialization=1", said)
        self.assertIn("phase settled_tour rows=1 canvas=0 mesh=0 surface=0 draw=0 specialization=4", said)
        self.assertIn("total rows=4 canvas=0 mesh=1 surface=7 draw=0 specialization=7", said)

    def test_background_requests_without_a_row_are_reported_apart(self) -> None:
        said = self.read(shader_log())[1]
        self.assertIn("source=mesh rows=1 tour_warm=9 unrowed=8", said)
        self.assertIn("source=specialization rows=7 tour_warm=30 unrowed=23", said)

    def test_a_late_tail_leaves_the_early_view_until_it_comes(self) -> None:
        lines = shader_log()
        lines.insert(5, lines.pop(4))
        complete, said = self.read(lines)
        self.assertTrue(complete, said)
        self.assertIn("phase early_view rows=3", said)
        self.assertIn("phase tail rows=0", said)

    def test_a_row_before_the_view_is_its_own_phase(self) -> None:
        lines = shader_log()
        lines.insert(1, shader_row(90, 9, canvas=2))
        self.assertIn("phase before_view rows=1 canvas=2", self.read(lines)[1])

    def test_a_trace_cut_short_keeps_its_counts_and_does_not_pass(self) -> None:
        said = self.assert_partial(shader_log()[:6], "no START line")
        self.assertIn("phase unknown rows=1", said)
        self.assertIn("total rows=3 canvas=0 mesh=1 surface=7", said)
        self.assert_partial(shader_log(), "last line is cut", end="")

    def test_with_no_later_boundary_the_phase_after_the_view_is_unknown(self) -> None:
        said = self.assert_partial(shader_log()[:4], "no START line")
        self.assertIn("phase early_view rows=0", said)
        self.assertIn("phase unknown rows=2", said)

    def test_a_missing_trace_cannot_pass(self) -> None:
        self.assert_partial([], "no SHADER phase rows")
        self.assert_partial(["Godot Engine v4", "Shader warm-up: 3 of 3 kinds shown, 0 pipelines in 0.0 s"], "no SHADER phase rows")
        for prefix in ("Godot", "SHADER phase=view_shown", "SHADER phase=tail", "START", "TOUR_WARM"):
            self.assert_partial([line for line in shader_log() if not line.startswith(prefix)], "partial")

    def test_a_malformed_row_is_said(self) -> None:
        lines = shader_log()
        lines[2] = lines[2].replace("surface=4", "surface=x")
        self.assert_partial(lines, "lacks surface")
        lines = shader_log()
        lines[3] = "noise " + lines[3]
        self.assert_partial(lines, "inside line 4")

    def test_a_reset_and_a_second_run_are_said(self) -> None:
        lines = shader_log()
        lines[7] = lines[7].replace("pipelines=9", "pipelines=1")
        self.assert_partial(lines, "reset: pipelines")
        self.assert_partial(shader_log() + shader_log(), "multi-run")

    def test_totals_that_rows_cannot_explain_are_said(self) -> None:
        self.assert_partial(shader_log("draw=0 surface=9 canvas=0 mesh=9 specialization=30 running=1"), "no row holds")
        self.assert_partial(shader_log("draw=0 surface=7 canvas=0 mesh=0 specialization=30 running=1"), "inconsistent: mesh")
        self.assert_partial(shader_log("draw=0 surface=5 canvas=0 mesh=9 specialization=30 running=1"), "inconsistent: surface")
        self.assert_partial(shader_log("draw=0 surface=7 canvas=0 mesh=9 specialization=30 running=0"), "unmeasured")

    def test_surface_explained_in_a_draw_row_is_suppression_not_a_gap(self) -> None:
        lines = shader_log("draw=1 surface=7 canvas=0 mesh=9 specialization=30 running=1")
        lines.insert(6, shader_row(130, 13, surface=2, draw=1))
        complete, said = self.read(lines)
        self.assertTrue(complete, said)
        self.assertIn("source=surface rows=9 tour_warm=7 unrowed=0 suppressed=2", said)

    def test_intervals_need_both_ends_and_waits_stand_apart(self) -> None:
        said = self.read(shader_log())[1]
        self.assertIn("interval view_shown..tail elapsed_ms=20", said)
        self.assertIn("interval tail..pass_end_tail elapsed_ms=50", said)
        self.assertIn("wait marker_ms n=1 sum=30 max=30", said)
        said = self.read([line for line in shader_log() if "phase=tail" not in line])[1]
        self.assertNotIn("interval tail", said)

    def test_every_source_count_is_needed_in_tour_warm(self) -> None:
        for source in perf_tour.SOURCES:
            warm = " ".join(word for word in WARM.split() + ["canvas=0"] if not word.startswith(source + "="))
            said = self.assert_partial(shader_log(warm), "TOUR_WARM has no %s count" % source)
            self.assertIn("source=%s rows=" % source, said)
        self.assert_partial(shader_log("running=1"), "TOUR_WARM has no surface count")
        self.assert_partial(shader_log(WARM.replace("mesh=9", "mesh=x")), "TOUR_WARM mesh is not a count")

    def test_a_tail_the_log_shows_needs_its_line(self) -> None:
        def without_tail(view: str, pass_end: bool) -> list[str]:
            lines = [line for line in shader_log() if "phase=tail" not in line and (pass_end or "pass=tail" not in line)]
            lines[1] = view
            return lines

        for view, pass_end in ((VIEW % (3, "false"), True), (VIEW % (0, "true"), False), (VIEW % (2, "false"), False)):
            self.assert_partial(without_tail(view, pass_end), "no tail line")
        lines = shader_log()
        lines[4] = "noise " + lines[4]
        self.assert_partial(lines, "no tail line")
        complete, said = self.read(without_tail(VIEW % (3, "false"), False))
        self.assertTrue(complete, said)
        skipped = without_tail(VIEW % (2, "false"), False)
        skipped.insert(1, "SHADER phase=pass_end ms=90 frame=9 pipelines=4 pass=start shown=2 skipped=1 capped=false")
        complete, said = self.read(skipped)
        self.assertTrue(complete, said)
        self.assert_partial(without_tail("SHADER phase=view_shown ms=100 frame=10 pipelines=5", False), "how many kinds")

    def test_a_started_tail_needs_its_end(self) -> None:
        lines = shader_log()
        del lines[7]
        self.assert_partial(lines, "no pass_end pass=tail line")

    def test_rows_that_a_lost_tail_line_could_split_are_unknown(self) -> None:
        said = self.assert_partial([line for line in shader_log() if "phase=tail" not in line], "no tail line")
        self.assertIn("phase early_view rows=0", said)
        self.assertIn("phase unknown rows=3", said)
        self.assertIn("phase settled_tour rows=1", said)

    def test_surface_in_a_settled_draw_row_is_not_suppression(self) -> None:
        lines = shader_log("draw=1 surface=7 canvas=0 mesh=9 specialization=30 running=1")
        lines.insert(10, shader_row(210, 31, surface=2, draw=1))
        self.assert_partial(lines, "inconsistent: surface")

    def test_boundaries_out_of_order_are_said_and_place_nothing(self) -> None:
        for moved, to in ((8, 1), (4, 1), (7, 4), (11, 8)):
            lines = shader_log()
            lines.insert(to, lines.pop(moved))
            said = self.assert_partial(lines, "out of order")
            self.assertIn("phase unknown rows=4", said)

    def test_the_command_exits_by_the_completeness_of_the_log(self) -> None:
        with tempfile.TemporaryDirectory() as folder:
            log = os.path.join(folder, "godot.log")
            for lines, code in ((shader_log(), 0), (shader_log()[:6], 1)):
                with open(log, "w") as file:
                    file.write("\n".join(lines) + "\n")
                done = subprocess.run([sys.executable, os.path.join(ROOT, "tools", "perf_tour_shaders.py"), log],
                                      capture_output=True, text=True, timeout=60, stdin=subprocess.DEVNULL)
                self.assertEqual(done.returncode, code, done.stdout + done.stderr)


if __name__ == "__main__":
    unittest.main()
