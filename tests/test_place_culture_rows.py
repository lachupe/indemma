from __future__ import annotations

import json
import re
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
COUNTED = re.compile(r"rooms? reads? (\w+): (.*)$")


class PlaceCultureRows(unittest.TestCase):
    def test_a_tie_is_no_place(self):
        rooms = json.loads((ROOT / "data" / "overlays" / "place_culture.json").read_text(encoding="utf-8"))["rooms"]
        tied = {}
        for key, row in rooms.items():
            found = COUNTED.search(row.get("note", ""))
            if not found:
                continue
            counts = {name: int(count) for name, count in (part.split() for part in found[2].split(", "))}
            named = counts.pop(found[1], 0)
            if any(other >= named for other in counts.values()):
                tied[key] = row["note"]
        self.assertEqual({}, tied)


if __name__ == "__main__":
    unittest.main()
