"""The landing kind of a handed-over branch (tools/landing_kind.py, FEAT.666) and where the board shows it: the four kinds,
the bake bucket with its window, and the text rule land.sh shares with it.

    python3 -m unittest tests.test_landing_kind
"""
import datetime
import re
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path
from unittest import mock

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
import landing_kind  # noqa: E402
import status_board  # noqa: E402
import status_overview  # noqa: E402
import status_page  # noqa: E402
import status_store  # noqa: E402

NOW = status_store.moment("2026-12-09T12:00:00Z")


def rows(*paths: str) -> list[tuple[str, bool]]:
    return [(path, False) for path in paths]


def bake_inputs(path: str) -> str:
    return "bake" if path.startswith("data/world/") else "godot" if path == "src/shared/map/reach.gd" else "not"


class Decide(unittest.TestCase):
    def kind(self, changed, needs="", branch="feat/x", rule_files=frozenset()):
        return landing_kind.decide(changed, needs, branch, bake_inputs, rule_files)

    def test_text_alone_is_docs_only(self):
        for changed in (rows("README.md", "docs/a.txt"), [], [(".agents/skills/x", True)]):
            self.assertEqual(self.kind(changed)["kind"], landing_kind.DOCS, changed)

    def test_code_with_no_bake_input_is_runtime_code_only(self):
        found = self.kind(rows("docs/setup.md", "src/runtime/ui/panel.gd", "tools/x.py"))
        self.assertEqual((found["kind"], found["label"], found["bake"], found["alone"]),
                         (landing_kind.RUNTIME, "runtime code only", False, False))

    def test_a_bake_input_the_godot_reach_code_under_bake_or_the_gate_says_needs_bake(self):
        for changed, needs in ((rows("data/world/rooms.json"), ""), (rows("src/shared/map/reach.gd"), ""),
                               (rows("bake/ways/kinds.py", "data/world/rooms.json"), ""), (rows("tools/x.py"), "data/world")):
            found = self.kind(changed, needs)
            self.assertEqual((found["kind"], found["label"], found["bake"]), (landing_kind.BAKE, "needs bake", True), changed)

    def test_a_shader_that_a_bake_step_draws_with_needs_a_bake(self):
        from bake import bake_inputs
        from bake.shared import manifest
        kind = bake_inputs.kind_of_path
        includes = sorted(rel for row in manifest.STEP_CODE.values() for rel in row.godot if rel.endswith(".gdshaderinc"))
        self.assertTrue(includes)
        for rel in includes:
            self.assertEqual(landing_kind.decide(rows(rel), "", "perf/x", kind)["label"], "needs bake", rel)

    def test_the_pipeline_found_rules_and_a_bake_perf_branch_are_full_bake_and_ride_with_others(self):
        for changed, branch, rule_files in ((rows("bake/recipe.py"), "feat/x", frozenset()),
                                            (rows("bake/shared/call_cache.py"), "fix/y", frozenset()),
                                            (rows("tools/found_gd/layout/rules_hash.gd"), "fix/y", {"tools/found_gd/layout/rules_hash.gd"}),
                                            (rows("bake/cave_shell/tone.py"), "perf/faster-7k", frozenset())):
            found = self.kind(changed, "", branch, rule_files)
            self.assertEqual((found["kind"], found["label"], found["bake"], found["alone"]),
                             (landing_kind.FULL, "full bake (maybe)", True, False), changed)

    def test_a_speed_change_is_what_the_branch_changes_and_not_what_it_is_called(self):
        for branch in ("perf/faster-7k", "bake/BAKE.9", "fix/y"):
            found = self.kind(rows("bake/cave_shell/tone.py", "tests/test_tone.py"), "", branch)
            self.assertEqual(found["kind"], landing_kind.FULL, branch)
        for changed in (rows("bake/cave_shell/tone.py", "data/world/rooms.json"), rows("tools/x.py", "src/shared/map/reach.gd")):
            self.assertNotEqual(self.kind(changed, "", "perf/faster-7k")["kind"], landing_kind.FULL, changed)

    def test_a_landing_tool_lands_alone_with_or_without_a_bake(self):
        for changed, kind, bake in ((rows("tools/land_package.sh"), landing_kind.RUNTIME, False),
                                    (rows("bake/recipe.py", "tools/land_package.sh"), landing_kind.FULL, True)):
            found = self.kind(changed)
            self.assertEqual((found["kind"], found["bake"], found["alone"]), (kind, bake, True), changed)
            self.assertIn("R3", found["why"])

    def test_the_raw_diff_marks_symlinks_added_and_removed(self):
        raw = (":000000 120000 0 1 A\t.agents/skills/x\n:120000 000000 1 0 D\t.agents/skills/y\n"
               ":100644 100644 1 2 M\ttools/x.py\n")
        self.assertEqual(landing_kind.changed_rows(raw), [(".agents/skills/x", True), (".agents/skills/y", True), ("tools/x.py", False)])

    def test_the_worst_of_a_package_decides_it(self):
        self.assertEqual(landing_kind.worst([landing_kind.DOCS, landing_kind.BAKE, landing_kind.RUNTIME]), landing_kind.BAKE)
        self.assertEqual(landing_kind.worst([]), "")


class Triggers(unittest.TestCase):
    def test_every_table_of_every_row_of_a_step_is_a_trigger(self):
        from bake import bake_inputs, recipe
        from bake.shared import manifest
        triggers = bake_inputs.trigger_paths()
        for tag, row in recipe.RELEASE_STEPS.items():
            for rel in (*row.data, *row.files):
                self.assertIn(rel, triggers, f"recipe row {tag}")
        for tag, row in manifest.STEP_CODE.items():
            for rel in row.data:
                self.assertIn(rel, triggers, f"manifest row {tag}")

    def test_a_list_is_kept_and_read_for_a_clean_tree_only(self):
        with tempfile.TemporaryDirectory() as tmp:
            def run(*args):
                subprocess.run(["git", "-c", "user.name=t", "-c", "user.email=t@t", *args], cwd=tmp, check=True, capture_output=True)
            run("init", "-q")
            Path(tmp, "a.txt").write_text("one\n")
            run("add", "a.txt")
            run("commit", "-q", "-m", "one")
            head = subprocess.run(["git", "rev-parse", "HEAD"], cwd=tmp, capture_output=True, text=True).stdout.strip()
            kept = Path(tmp, ".git", "landing-kind")
            kept.mkdir()
            (kept / f"{head}.json").write_text('{"triggers": ["only/kept.json"], "reach": []}')
            with mock.patch.dict(landing_kind.TRIGGERS, clear=True):
                self.assertEqual(landing_kind.bake_kinds(Path(tmp))("only/kept.json"), "bake")
            Path(tmp, "a.txt").write_text("two\n")
            with mock.patch.dict(landing_kind.TRIGGERS, clear=True):
                self.assertEqual(landing_kind.bake_kinds(Path(tmp))("only/kept.json"), "not")
                self.assertEqual(landing_kind.TRIGGERS, {})


class Window(unittest.TestCase):
    def at(self, hour: int, minute: int = 0) -> datetime.datetime:
        return datetime.datetime(2026, 12, 9, hour, minute).astimezone()

    def test_the_next_cutoff_is_13_or_22_local_time(self):
        self.assertEqual(landing_kind.window(self.at(9))["label"], "13:00 today")
        self.assertEqual(landing_kind.window(self.at(13))["label"], "22:00 today")
        self.assertEqual(landing_kind.window(self.at(21, 59))["label"], "22:00 today")
        self.assertEqual(landing_kind.window(self.at(22, 30))["label"], "13:00 tomorrow")


class LandShParity(unittest.TestCase):
    def test_land_sh_text_rule_is_the_module_rule(self):
        script = (ROOT / "tools/land.sh").read_text()
        lib = (ROOT / "tools/lib/path_lists.sh").read_text()
        self.assertIn(f"text_paths_re='{landing_kind.TEXT.pattern}'", lib)
        self.assertIn('grep -q -v -E "$text_paths_re"', script)
        self.assertIn(f'm[2] != "{landing_kind.LINK}"', script)


class Board(unittest.TestCase):
    def board(self, kinds: dict[str, str]) -> dict:
        sha = "a" * 40
        events = [{"at": "2026-12-09T10:00:00Z", "machine": "one", "kind": "message", "id": f"r{n}", "request": True,
                   "to": "coordinator", "text": f"PLEASE LAND {name} @ {sha}"} for n, name in enumerate(kinds)]
        return {"main": "abc", "notes": [], "records": [], "goals": "", "bake_track": "", "events": events,
                "branches": [{"name": name, "sha": sha, "committed": 0} for name in kinds],
                "machines": [{"machine": "one", "at": "2026-12-09T11:59:00Z", "sessions": [], "jobs": []}],
                "landing_kinds": {name: landing_kind.decide(rows(path), "", name, bake_inputs) for name, path in kinds.items()}}

    def test_bake_branches_wait_in_their_own_bucket_with_the_window(self):
        data = self.board({"docs/a": "docs/setup.md", "fix/b": "src/runtime/ui/x.gd", "fix/c": "data/world/rooms.json",
                           "feat/d": "bake/release.sh"})
        found = status_board.queue(data, NOW)
        self.assertEqual(sorted(one["branches"][0] for one in found["waiting"]), ["docs/a", "fix/b"])
        self.assertEqual(sorted(one["branches"][0] for one in found[status_board.BAKE_PART]), ["feat/d", "fix/c"])
        window = landing_kind.window(NOW)["label"]
        marks = {one["branches"][0]: status_board.landing_mark(one["landing"]) for part in status_board.WAITING_PARTS for one in found[part]}
        self.assertEqual(marks, {"docs/a": "docs only", "fix/b": "runtime code only", "fix/c": f"needs bake · bake window {window}",
                                 "feat/d": f"full bake (maybe) · bake window {window}"})
        text = status_board.render(data, NOW)
        self.assertIn(f"waiting for a bake (the next bake window: {window}): 2", text)
        self.assertIn("handed over fix/c @ aaaaaaaaaa [needs bake", text)
        page = status_page.glass(data, NOW)
        self.assertIn(f"next bake window {window}", page)
        self.assertIn('class="landing-kind needs-bake"', page)
        self.assertIn("<strong>4</strong> waiting to land", status_overview.pulse(data, NOW, 0))

    def test_a_landing_tool_branch_is_marked_alone_on_the_board(self):
        one, = status_board.queue(self.board({"fix/e": "tools/land.sh"}), NOW)["waiting"]
        self.assertEqual(status_board.landing_mark(one["landing"]), "runtime code only · lands alone (R3)")

    def test_a_branch_of_unknown_kind_waits_unmarked(self):
        data = self.board({"fix/b": "x.gd"})
        data["landing_kinds"] = {}
        found = status_board.queue(data, NOW)
        self.assertEqual(([one["landing"] for one in found["waiting"]], found[status_board.BAKE_PART]), ([{}], []))

    def test_collect_asks_only_for_handed_over_and_queued_branches(self):
        data = self.board({"fix/b": "x.gd"})
        data["branches"].append({"name": "fix/quiet", "sha": "b" * 40, "committed": 0})
        data["branches"].append({"name": "fix/queued", "sha": "c" * 40, "committed": 0})
        data["machines"][0]["queue"] = ["p fix/queued"]
        self.assertEqual(status_board.handed_over(data), {"fix/b", "fix/queued"})


if __name__ == "__main__":
    unittest.main()


class Unknown(unittest.TestCase):
    def test_a_branch_whose_diff_fails_is_unknown_not_docs_only(self):
        found = landing_kind.of_branch(landing_kind.ROOT, "HEAD", "feat/x", base="origin/no-such-base-ever")
        self.assertEqual(found["kind"], "")
        self.assertFalse(found["bake"])
        self.assertEqual(found["label"], "unknown")
