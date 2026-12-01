"""No smoke defines a new local copy of test_support's shared helpers (T4, docs/tasks/optimize/PLAN.md).

tests/test_support.gd gives every test check(), check_eq(), settle(), real_map_path(), load_real_map() and
made_up_catalogue(). A smoke that carries its own `func check(` or `func settle(` forks the pass/fail rule (the
`FAILED CHECK:` line, the counted check) and the frame count, and the copies drift: 339 of them were removed when
this lint came. What is left is listed below with the reason it is not the shared one. The allowlist only shrinks:

  - a file not listed may not define either function (use the shared one; a different frame count is settle(n));
  - a file listed must still define it (delete its entry when you remove the copy), so the list is the real remainder;
  - the totals are pinned at MAX_CHECK / MAX_SETTLE: lower them with the list, never raise them.

A local `check` that keeps the shared signature (`check(bool, String) -> void`) still overrides the shared one; one
with another signature does not parse under a test_support base, so such a test names its helper otherwise.
"""
import glob
import os
import re
import unittest

TESTS = os.path.dirname(os.path.abspath(__file__))

# Local check() copies that differ from the shared one in what they do: they count `failures` (a member the test
# reads at its end), stop at the first failure, print a warning instead of failing, or limit the errors they print;
# and the bases other smokes extend.
CHECK_COPIES = {
    "animation_support.gd": "base of the animation_* smokes; a family of its own",
    "attachment_teardown_smoke.gd": "counts failures",
    "combat_smoke.gd": "family base (combat_timing_smoke)",
    "crowd_smoke.gd": "limits the errors it prints",
    "demo_studio_smoke.gd": "counts failures",
    "equipment_doll_smoke.gd": "counts failures",
    "exit_teardown_smoke.gd": "counts failures",
    "fight_tethers_smoke.gd": "counts failures",
    "figure_pool_smoke.gd": "counts failures",
    "follow_protect_smoke.gd": "counts failures",
    "friends_fight_smoke.gd": "counts failures",
    "ground_model_smoke.gd": "family base (ground_model_fixture_smoke)",
    "group_figures_smoke.gd": "counts failures",
    "group_sync_smoke.gd": "counts failures",
    "instance_cache_smoke.gd": "family base (instance_step_perf_smoke)",
    "inventory_operations_smoke.gd": "counts failures",
    "inventory_visual_smoke.gd": "counts failures",
    "local_spaces_base.gd": "family base (local_spaces_smoke, local_spaces_synthetic_smoke)",
    "reach_preload_smoke.gd": "warns instead of failing",
    "rectangles_smoke.gd": "limits the errors it prints",
    "relax_smoke.gd": "prints a slice of the message",
    "session_live_smoke.gd": "ends the test at the first failure",
    "socials_smoke.gd": "counts failures",
    "trade_windows_smoke.gd": "counts a second tally",
    "weapon_assets_smoke.gd": "counts failures",
    "weapons_smoke.gd": "counts failures",
    "zone_models_smoke.gd": "counts failures",
}
# Local settle(n: int = k) copies whose body waits for more than frames (the shared one waits frames only).
SETTLE_COPIES = {
    "ground_build_smoke.gd": "waits for the horizon and the window",
    "ground_jobs_stress_smoke.gd": "waits for the horizon and the window",
    "ground_model_smoke.gd": "family base; settles the window now",
}
MAX_CHECK = 27
MAX_SETTLE = 3


def defining(function: str) -> set[str]:
    found = set()
    for path in glob.glob(os.path.join(TESTS, "*.gd")):
        name = os.path.basename(path)
        if name == "test_support.gd":
            continue
        with open(path, encoding="utf-8") as handle:
            if re.search(r"^(?:static )?func %s\(" % function, handle.read(), re.M):
                found.add(name)
    return found


class SharedHelpersTest(unittest.TestCase):
    def check_list(self, function: str, allowed: dict, ceiling: int) -> None:
        found = defining(function)
        self.assertEqual(sorted(found - set(allowed)), [],
                         "a test defines its own %s(): use test_support's (settle(n) for another frame count), "
                         "or name the helper otherwise" % function)
        self.assertEqual(sorted(set(allowed) - found), [],
                         "these no longer define %s(): delete their entries from the list" % function)
        self.assertEqual(len(allowed), ceiling,
                         "the list only shrinks, and the pinned maximum is its length: lower it with the list")

    def test_check(self) -> None:
        self.check_list("check", CHECK_COPIES, MAX_CHECK)

    def test_settle(self) -> None:
        self.check_list("settle", SETTLE_COPIES, MAX_SETTLE)

    def test_support_has_them(self) -> None:
        with open(os.path.join(TESTS, "test_support.gd"), encoding="utf-8") as handle:
            text = handle.read()
        for name in ("check", "check_eq", "settle", "real_map_path", "load_real_map", "made_up_catalogue"):
            self.assertRegex(text, r"(?m)^func %s\(" % name, "test_support.gd lost %s()" % name)


if __name__ == "__main__":
    unittest.main()
