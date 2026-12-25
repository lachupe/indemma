"""FIX.791 9c: a failed package's gate red is put on the branches whose own change reaches it (tools/package_culprit.py), so
tools/land_package.sh drops those and lands the rest. The picker is faked; no git, no Godot.

    python3 -m unittest tests/test_package_culprit.py
"""
import io
import sys
import unittest
from contextlib import redirect_stderr, redirect_stdout
from pathlib import Path
from unittest import mock

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools"))
import package_culprit  # noqa: E402

# hand774b, 2026-12-02: ten branches; the lamp branch's room turned hand_edits_hold_smoke red and stopped the other nine.
REACH = {
    "fix/hand-lines": {"hand_edits_hold_smoke", "layout_hand_smoke", "test_hand_merge"},
    "fix/lamp-room": {"hand_edits_hold_smoke", "props_smoke"},
    "fix/first-person": {"camera_smoke"},
    "docs/notes": set(),
}


EDITED = {"fix/hand-lines": {"test_hand_merge"}}


def picker(base, branch):
    return EDITED.get(branch, set()), REACH[branch]


class CulpritTest(unittest.TestCase):
    def run_main(self, reds, branches):
        out, err = io.StringIO(), io.StringIO()
        with mock.patch.object(package_culprit, "picked_by", picker), redirect_stdout(out), redirect_stderr(err):
            code = package_culprit.main(["--base=abc", f"--reds={reds}", *branches])
        return code, out.getvalue().split(), err.getvalue()

    def test_a_woken_file_names_the_branches_that_change_it_and_a_folder_its_files(self):
        changed = {"a": "bake/x.py\ndocs/a.md", "b": "data/woken/one.json", "c": "data/wokenish.json"}
        with mock.patch.object(package_culprit, "git", lambda *args, root=None: changed[args[-1].split("origin/")[1]]):
            self.assertEqual(package_culprit.woke("abc", ["bake/x.py", "data/woken/"], ["a", "b", "c"]), ["a", "b"])
            self.assertEqual(package_culprit.woke("abc", ["nothing.py"], ["a", "b", "c"]), [])

    def test_one_red_one_branch_drops_it_and_keeps_the_rest(self):
        code, drop, _ = self.run_main("props_smoke", list(REACH))
        self.assertEqual((code, drop), (0, ["fix/lamp-room"]))

    def test_a_red_two_branches_reach_drops_both(self):
        code, drop, err = self.run_main("hand_edits_hold_smoke", list(REACH))
        self.assertEqual((code, drop), (0, ["fix/hand-lines", "fix/lamp-room"]))
        self.assertIn("hand_edits_hold_smoke <- fix/hand-lines, fix/lamp-room", err)

    def test_a_red_no_branch_reaches_fails_the_package_whole(self):
        code, drop, err = self.run_main("props_smoke,world_verify_smoke", list(REACH))
        self.assertEqual((code, drop), (1, []))
        self.assertIn("no merged branch reaches world_verify_smoke", err)

    def test_nothing_left_fails_the_package_whole(self):
        code, drop, err = self.run_main("camera_smoke", ["fix/first-person"])
        self.assertEqual((code, drop), (1, []))
        self.assertIn("nothing would be left", err)

    def test_no_red_named_attributes_nothing(self):
        self.assertEqual(self.run_main("", list(REACH))[0], 1)

    def test_one_spelling_for_a_test(self):
        for spelling in ("tests.test_hand_merge", "tests/test_hand_merge.py", "test_hand_merge", "test_hand_merge.py"):
            self.assertEqual(package_culprit.name_of(spelling), "test_hand_merge")
        self.assertEqual(package_culprit.name_of("tests/props_smoke.gd"), "props_smoke")
        code, drop, _ = self.run_main("tests.test_hand_merge", list(REACH))
        self.assertEqual((code, drop), (0, ["fix/hand-lines"]))

    def test_the_branch_that_edits_the_red_test_owns_it(self):
        reach = {"fix/tools": (set(), {"props_smoke", "camera_smoke"}), "fix/props": ({"props_smoke"}, {"props_smoke"})}
        drop, owners = package_culprit.culprits("abc", ["props_smoke"], list(reach), lambda base, b: reach[b])
        self.assertEqual((drop, owners), (["fix/props"], {"props_smoke": ["fix/props"]}))


if __name__ == "__main__":
    unittest.main()
