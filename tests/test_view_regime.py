"""What the camera is, for what is drawn, is one value: the window's ViewRegime (FIX.796 step 2).

Every drawer asked "first person?" (MapWindow.ceilings_on(), MapWindow.eyes, set_eyes()) and gave every other camera the map
camera's set, so the free third-person camera got a cave shell made for a camera looking down (REQ-33, 112302 Rough Fork:
"breaks if i look at it in third person. But it is ok in FPS"). Now the camera controller alone decides the regime
(CameraController.follow_regime(), ViewRegime.of()) and tells the window (MapWindow.set_view_regime()); drawers read
MapWindow.view_regime(). This forbids the old switches across the tree, and the regime set by anyone but the camera
controller in the game's code (tests may set it). Ratchet: none.
"""
from __future__ import annotations

import pathlib
import re
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[1]
SCANNED = [ROOT / "src", ROOT / "tools", ROOT / "tests"]
# The old ways of asking the camera, by name.
OLD = {
    "ceilings_on()": re.compile(r"\bceilings_on\("),
    "set_eyes()": re.compile(r"\bset_eyes\("),
    "the window's eyes": re.compile(r"\bwindow(?:\(\))?\.eyes\b"),
    "the window's show_ceilings()": re.compile(r"\bwindow(?:\(\))?\.show_ceilings\("),
}
SETTER = re.compile(r"\.set_view_regime\(")
# The one caller of the setter in the game's code.
SETS = {ROOT / "src" / "runtime" / "app" / "camera_controller.gd"}


def offenders() -> list[str]:
    out = []
    for top in SCANNED:
        for path in sorted(top.rglob("*.gd")):
            text = path.read_text(encoding="utf-8")
            for number, line in enumerate(text.splitlines(), 1):
                if line.lstrip().startswith("#"):
                    continue
                for name, pattern in OLD.items():
                    if pattern.search(line):
                        out.append("%s:%d %s (%s)" % (path.relative_to(ROOT), number, line.strip(), name))
                if SETTER.search(line) and path.is_relative_to(ROOT / "src") and path not in SETS:
                    out.append("%s:%d %s (the regime is the camera controller's)" % (path.relative_to(ROOT), number, line.strip()))
    return out


class ViewRegimeRule(unittest.TestCase):
    def test_no_drawer_asks_the_camera_its_own_way(self):
        self.assertEqual(offenders(), [], "read MapWindow.view_regime(); only CameraController.follow_regime() sets it (FIX.796)")

    def test_the_rule_sees_the_old_way(self):
        self.assertTrue(OLD["ceilings_on()"].search("_shell.follow(a, b, window.ceilings_on(), here)"))
        self.assertTrue(OLD["the window's eyes"].search("if not window.eyes else null"))
        self.assertTrue(OLD["set_eyes()"].search("ports.map.window().set_eyes(true)"))
        self.assertFalse(OLD["the window's eyes"].search("if occ.eyes:"))


if __name__ == "__main__":
    unittest.main()
