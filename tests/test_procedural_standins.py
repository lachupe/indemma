#!/usr/bin/env python3
"""The catalogue of meshes built in code that stand in for art (data/art/procedural_standins.json, L10 item 4,
2026-10-29) holds: every entry is whole, every code owner it names exists, and every builder of the modules it covers
is either listed as a stand-in or excluded with a reason, so a new builder in SignKit, BarrierOpening, PortalIcon ...
is not left off the list of models to make later.

    python3 -m unittest tests.test_procedural_standins
"""

import json
import re
import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
import ticket_ids  # noqa: E402

CATALOGUE = ROOT / "data/art/procedural_standins.json"
FIELDS = ("id", "stands_in_for", "owners", "shows", "count_in_map", "tickets", "meshy_brief", "priority")
TICKET = re.compile(rf"^(?:{ticket_ids.ID}|[AY]\.\d+)(-\d+)?$")


def functions_of(path: Path) -> set[str]:
    """Every function a GDScript file defines (static or not)."""
    return set(re.findall(r"^(?:static )?func ([A-Za-z_][A-Za-z0-9_]*)\(", path.read_text(), re.M))


class Catalogue(unittest.TestCase):
    def setUp(self):
        self.doc = json.loads(CATALOGUE.read_text())
        self.listed: dict[str, set[str]] = {}
        for entry in self.doc["standins"]:
            for owner in entry["owners"]:
                path, _, name = owner.partition("::")
                self.listed.setdefault(path, set()).add(name)

    def test_entries_are_whole(self):
        ids = [entry["id"] for entry in self.doc["standins"]]
        self.assertEqual(len(ids), len(set(ids)), "ids are unique")
        for entry in self.doc["standins"]:
            for field in FIELDS:
                self.assertIn(field, entry, f"{entry.get('id')}: {field}")
            self.assertIn(entry["priority"], ("P1", "P2", "P3"), entry["id"])
            self.assertTrue(entry["owners"] and entry["stands_in_for"] and entry["meshy_brief"], entry["id"])
            for ticket in entry["tickets"]:
                self.assertRegex(ticket, TICKET, entry["id"])

    def test_every_owner_exists(self):
        for path, names in self.listed.items():
            file = ROOT / path
            self.assertTrue(file.exists(), path)
            missing = names - functions_of(file)
            self.assertFalse(missing, f"{path}: no such function {sorted(missing)}")

    def test_every_builder_of_a_covered_module_is_listed_or_excluded(self):
        for path, module in self.doc["modules"].items():
            file = ROOT / path
            self.assertTrue(file.exists(), path)
            builders = {name for name in functions_of(file) if re.fullmatch(module["builders"], name)}
            self.assertTrue(builders, f"{path}: its pattern finds no builder")
            excluded = set(module["excluded"])
            self.assertFalse(excluded - functions_of(file), f"{path}: excluded but not there {sorted(excluded - functions_of(file))}")
            for name, why in module["excluded"].items():
                self.assertTrue(why.strip(), f"{path}::{name}: excluded without a reason")
            left = builders - self.listed.get(path, set()) - excluded
            self.assertFalse(left, f"{path}: builders neither a stand-in nor excluded: {sorted(left)}")


if __name__ == "__main__":
    unittest.main()
