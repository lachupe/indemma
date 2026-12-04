"""A tool that waits for a drawn frame asks first whether this run draws any (FIX.913).

Under the headless display server the engine draws nothing: RenderingServer.frame_post_draw never comes, and a capture
that awaits it waits until its time limit (the FEAT.503 sheet capture, tools/hud_capture.gd --sheet, sat after
"Built Bree" for its whole --limit). A file under tools/ or tests/ that awaits frame_post_draw calls
HeadlessWorld.require_drawing() (or reads DisplayServer.get_name() == "headless" itself) so that a --headless start
says why and stops. The files that do not yet are counted; the ceiling in tests/drawn_frames_ratchet.json only falls.

    python3 -m unittest tests/test_drawn_frames.py
"""

from __future__ import annotations

import json
import re
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
RATCHET = ROOT / "tests/drawn_frames_ratchet.json"
WAITS = re.compile(r"await\s+RenderingServer\.frame_post_draw")
ASKS = re.compile(r"require_drawing\(|\"headless\"")


def unguarded() -> list[str]:
    found: list[str] = []
    for top in ("tools", "tests"):
        for path in sorted((ROOT / top).rglob("*.gd")):
            text = path.read_text(encoding="utf-8", errors="replace")
            if WAITS.search(text) and not ASKS.search(text):
                found.append(path.relative_to(ROOT).as_posix())
    return found


class DrawnFrames(unittest.TestCase):
    def test_the_unguarded_waits_only_shrink(self) -> None:
        ceiling = json.loads(RATCHET.read_text(encoding="utf-8"))["ceiling"]
        found = unguarded()
        self.assertLessEqual(len(found), ceiling, "a new file awaits frame_post_draw without "
                             "HeadlessWorld.require_drawing() first: %s" % found)


if __name__ == "__main__":
    unittest.main()
