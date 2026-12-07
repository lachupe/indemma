"""tools/release/promote.py's rules (ADR 0217): release moves forward only, to a main commit with a recorded map-tier
result, every red named; a version tag that is new and well formed."""
import os
import sys
import tempfile
import unittest
from unittest import mock

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "tools", "release"))
import promote  # noqa: E402

SHA = "a" * 40


def check(**changes):
    args = dict(sha=SHA, version="v0.1.0", reds=[], allowed=[], release_head="", is_ancestor=True, ff=True,
                tag_exists=False)
    args.update(changes)
    return promote.problems(**args)


class Promote(unittest.TestCase):
    def test_a_green_main_commit_goes(self):
        self.assertEqual(check(), [])

    def test_version_form(self):
        self.assertEqual(check(version="v1.2.3-rc.1"), [])
        self.assertTrue(check(version="1.2.3"))
        self.assertTrue(check(version="v1.2"))

    def test_an_existing_tag_is_refused(self):
        self.assertTrue(any("exists" in p for p in check(tag_exists=True)))

    def test_only_main_commits(self):
        self.assertTrue(any("not on origin/main" in p for p in check(is_ancestor=False)))

    def test_release_only_moves_forward(self):
        self.assertTrue(any("only moves forward" in p for p in check(release_head="b" * 40, ff=False)))
        self.assertEqual(check(release_head="b" * 40, ff=True), [])

    def test_no_result_no_release(self):
        self.assertTrue(any("no map-tier result" in p for p in check(reds=None)))

    def test_every_red_is_named(self):
        self.assertTrue(any("not named" in p for p in check(reds=["lava_smoke", "terrain_smoke"], allowed=["lava_smoke"])))
        self.assertEqual(check(reds=["lava_smoke"], allowed=["lava_smoke"]), [])


class Untested(unittest.TestCase):
    def test_a_quick_fix_release_needs_no_map_tier_result(self):
        self.assertEqual(check(reds=None, untested=True), [])

    def test_it_keeps_every_other_rule(self):
        self.assertTrue(any("not on origin/main" in p for p in check(reds=None, untested=True, is_ancestor=False)))
        self.assertTrue(any("exists" in p for p in check(reds=None, untested=True, tag_exists=True)))


class Nested(unittest.TestCase):
    def test_a_branch_under_release_is_named_before_anything_is_pushed(self):
        found = check(nested=["release/test-1204"])
        self.assertTrue(any("release/test-1204" in line for line in found), found)
        self.assertEqual(check(), [])


class Role(unittest.TestCase):
    def test_the_role_is_read_from_machine_conf_as_machine_sh_resolves_it(self):
        root = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
        for value in ("integrator", "worker"):
            with tempfile.TemporaryDirectory() as tmp:
                conf = os.path.join(tmp, "machine.conf")
                with open(conf, "w") as handle:
                    handle.write(f"ROLE={value}\n")
                env = {k: v for k, v in os.environ.items() if k != "ROLE"}
                env["MUME_MACHINE_CONF"] = conf
                with mock.patch.dict(os.environ, env, clear=True):
                    cwd = os.getcwd()
                    os.chdir(root)
                    try:
                        self.assertEqual(promote.role(), value)
                    finally:
                        os.chdir(cwd)


if __name__ == "__main__":
    unittest.main()
