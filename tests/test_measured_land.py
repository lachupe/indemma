"""A tool that measures frames on the game's world asks first whether that world stands on its land (PERF.45).

A load whose land fails (data/world/height.bin not matching world.json: a store pack pulled for another commit) only
warns, and the game runs on without land rings, crags or ground: far fewer draws, far faster frames. The perf train of
2026-11-27 measured its three "before" commits that way and reported the land's own cost as a +55 % regression of the
package after them (PERF.45). A file under tools/ that reads a frame or draw measurement (RenderingServer's rendering
info, the measured render time, the fps, Performance monitors) and boots the world scene, itself or through the file it
extends, calls HeadlessWorld.require_land() after the load. The files that do not yet are counted; the ceiling in
tests/measured_land_ratchet.json only falls.

    python3 -m unittest tests/test_measured_land.py
"""
# reads: world

from __future__ import annotations

import json
import re
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
RATCHET = ROOT / "tests/measured_land_ratchet.json"
MEASURES = re.compile(r"RENDERING_INFO_TOTAL|viewport_get_measured_render_time|get_frames_per_second|Performance\.get_monitor")
BOOTS = re.compile(r"scenes/world\.tscn|HeadlessWorld\.boot\(")
ASKS = re.compile(r"require_land\(")
EXTENDS = re.compile(r'^extends\s+"res://([^"]+)"', re.M)


def _chain(path: Path) -> list[str]:
    """The file's text and every file it extends, nearest first."""
    texts: list[str] = []
    seen: set[Path] = set()
    while path.is_file() and path not in seen:
        seen.add(path)
        text = path.read_text(encoding="utf-8", errors="replace")
        texts.append(text)
        parent = EXTENDS.search(text)
        if parent is None:
            break
        path = ROOT / parent.group(1)
    return texts


def unguarded() -> list[str]:
    found: list[str] = []
    for path in sorted((ROOT / "tools").rglob("*.gd")):
        texts = _chain(path)
        whole = "\n".join(texts)
        if MEASURES.search(whole) and BOOTS.search(whole) and not ASKS.search(whole):
            found.append(path.relative_to(ROOT).as_posix())
    return found


class MeasuredLand(unittest.TestCase):
    def test_the_perf_tour_and_perf_quick_ask(self) -> None:
        for tool in ("tools/perf_tour.gd", "tools/perf_probe.gd"):
            self.assertNotIn(tool, unguarded(), "%s measures without HeadlessWorld.require_land()" % tool)

    def test_the_unguarded_measures_only_shrink(self) -> None:
        ceiling = json.loads(RATCHET.read_text(encoding="utf-8"))["ceiling"]
        found = unguarded()
        self.assertLessEqual(len(found), ceiling, "a tool measures frames on the world without "
                             "HeadlessWorld.require_land() after the load: %s" % found)


if __name__ == "__main__":
    unittest.main()
