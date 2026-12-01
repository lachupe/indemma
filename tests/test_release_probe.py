"""bake/release.sh --probe (BAKE.10 G2): the probe branch runs before the release's own folders are named, under `set -u`.

A use of `$land`, `$work` or `$start1` in it aborts the probe ("unbound variable"), and land.sh then falls back to a full bake
for every Godot-code-only landing (review 2026-11-10 item 1: FEAT.223 J3's stage-1 check had been pasted into the branch)."""
import re
import unittest
from pathlib import Path

RELEASE = Path(__file__).resolve().parent.parent / "bake" / "release.sh"
LATER = ("land", "work", "start1", "ledges", "settle", "census")


class ReleaseProbe(unittest.TestCase):
    def test_probe_branch_names_nothing_set_after_it(self):
        text = RELEASE.read_text()
        start = text.index("if (( probe )); then")
        end = text.index("\nif (( run )); then", start)
        branch = text[start:end]
        for name in LATER:
            assigned = re.search(r"(^|[\s;(])" + name + r"=", text[end:], re.M)
            self.assertIsNotNone(assigned, f"{name} is set after the probe branch")
            used = re.findall(r"\$\{?" + name + r"\b", branch)
            self.assertEqual(used, [], f"the probe branch reads ${name}, which is set only after it")


if __name__ == "__main__":
    unittest.main()
