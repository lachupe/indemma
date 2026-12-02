"""Legacy hand lines only fall (ADR 0210), offline, without the map.

A hand line is exact when it has an `anchor` (OverlaySchema.exact_hand_error(): prop, pieces, anchor and its fields, facing,
height, tint, evidence; MapProps.lay_exact() draws it as written). A line without one is a legacy line: still read, drawn by the
spot search, and rewritten into the exact form by the freeze (ADR 0210 step 3). The count of legacy lines across the shipped
layers (docs/current/overlay-layers.md) may not rise over tests/hand_lines_legacy_ratchet.json's ceiling; lower the ceiling
as lines are frozen, to 0.

    python3 -m unittest tests.test_hand_lines_legacy
"""
import gzip
import json
import re
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
LAYERS_PAGE = ROOT / "docs" / "current" / "overlay-layers.md"
RATCHET = ROOT / "tests" / "hand_lines_legacy_ratchet.json"
GROUPS = ("terrain", "regions", "areas", "rooms")


def layer_paths():
    """The shipped layers, lowest first, as the generated page lists them."""
    return re.findall(r"^\| \d+ \| `([^`]+)` \|$", LAYERS_PAGE.read_text(), re.M)


def read(path):
    full = ROOT / path
    if not full.exists():
        return {}
    if path.endswith(".gz"):
        with gzip.open(full, "rt") as handle:
            return json.load(handle)
    return json.loads(full.read_text())


def legacy_lines():
    """{layer path: how many hand lines without an `anchor` it holds}, layers holding none left out."""
    counts = {}
    for path in layer_paths():
        layer = read(path)
        count = 0
        for group in GROUPS:
            section = layer.get(group, {})
            for entry in (section.values() if isinstance(section, dict) else ()):
                hand = entry.get("hand") if isinstance(entry, dict) else None
                if isinstance(hand, list):
                    count += sum(1 for line in hand if not (isinstance(line, dict) and "anchor" in line))
        if count:
            counts[path] = count
    return counts


class HandLinesLegacyTest(unittest.TestCase):
    def test_layers_listed(self):
        self.assertTrue(layer_paths(), "docs/current/overlay-layers.md lists the shipped layers")

    def test_legacy_lines_only_fall(self):
        ceiling = json.loads(RATCHET.read_text())["legacy_hand_lines_max"]
        counts = legacy_lines()
        total = sum(counts.values())
        self.assertLessEqual(total, ceiling, "legacy hand lines (no `anchor`) rose to %d over the ceiling %d: write new hand "
                             "lines in the exact form (ADR 0210; its recipe is in docs/manual/curate-rooms.md); by layer: %s" % (total, ceiling, counts))


if __name__ == "__main__":
    unittest.main()
