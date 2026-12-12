"""Kit trees ratchet (FEAT.67, the user 2026-11-05: "classic trees are mixed with the tree kit"): with Game > Graphics > Trees on, a tree's
model is chosen through NatureKit.trial_swap() (looks from NatureKit.trial_looks()), so no code outside nature_kit.gd may name a classic tree
model and draw it without that swap. The counts below are the lines naming one today (each allowlisted file swaps at its drawing step, or is
data/config/a conifer that stays by the trial's design: the kit has no conifer); they only go down, and a new file naming one fails.

    python3 -m unittest tests.test_kit_trees
"""
import re
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
NAME = re.compile(r'"(tree_(broadleaf|conifer|young|pale|ancient|mirk|dead|slender|simple)[a-z_]*|fir_[a-z_]+)"')
EXEMPT = {"src/shared/rooms/nature_kit.gd"}
ALLOWED = {
    "src/runtime/rooms/band_growth.gd": 3,
    "src/runtime/rooms/face_dressing.gd": 1,
    "src/runtime/rooms/portal_icon.gd": 6,
    "src/runtime/rooms/terrain_dressing.gd": 1,
    "src/runtime/world/filler_pose.gd": 1,
    "src/runtime/world/side_draw.gd": 3,
    "src/runtime/world/forest_band.gd": 3,
    "src/shared/rooms/feature_dressing.gd": 2,
    "src/shared/rooms/terrain_placing.gd": 4,
}


def counts() -> dict[str, int]:
    found = {}
    for path in (ROOT / "src").rglob("*.gd"):
        rel = path.relative_to(ROOT).as_posix()
        if rel in EXEMPT:
            continue
        n = sum(1 for line in path.read_text().splitlines() if not line.lstrip().startswith("#") and NAME.search(line))
        if n:
            found[rel] = n
    return found


class KitTrees(unittest.TestCase):
    def test_no_new_classic_tree_names(self):
        now = counts()
        problems = [f"{f}: {n} (allowed {ALLOWED.get(f, 0)}): choose the tree through NatureKit.trial_swap()" for f, n in now.items() if n > ALLOWED.get(f, 0)]
        self.assertEqual(problems, [])

    def test_allowlist_is_current(self):
        now = counts()
        stale = [f"{f}: now {now.get(f, 0)}, listed {n}: lower it" for f, n in ALLOWED.items() if now.get(f, 0) < n]
        self.assertEqual(stale, [])


if __name__ == "__main__":
    unittest.main()
