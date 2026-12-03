"""No key read outside the bindings owner (FEAT.478; facts row `input.binding`, Fable's plan 1.1 and 1.4).

Which command a key runs, and when, is InputBindings' and KeyPresses' word, and what is held is HeldKeys'. A file that
compares a key code or asks the engine whether a key is down decides a key on its own, beside the bindings, where the
player cannot rebind it ("All keys have to be redefinable", the user, 2026-12-03). The pattern, the owner files and
the copies still standing are the facts row's (docs/contracts/facts.json; tests/test_fact_owners.py holds the files);
this holds the number of lines: the copies only shrink, the ceiling in tests/input_owner_ratchet.json only falls.

    python3 -m unittest tests/test_input_owner.py
"""

from __future__ import annotations

import json
import re
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
FACTS = ROOT / "docs/contracts/facts.json"
RATCHET = ROOT / "tests/input_owner_ratchet.json"
SCANNED = ("src", "bake", "tools")


def forbid() -> dict:
    rows = json.loads(FACTS.read_text(encoding="utf-8"))["rows"]
    row = next(row for row in rows if row["id"] == "input.binding")
    return row["forbid"][0]


def copies() -> dict[str, list[int]]:
    """Every line outside the owner files that reads a key: file -> line numbers."""
    rule = forbid()
    pattern = re.compile(rule["pattern"])
    allowed = set(rule.get("allow", []))
    found: dict[str, list[int]] = {}
    for top in SCANNED:
        for path in sorted((ROOT / top).rglob("*")):
            if path.suffix not in (".gd", ".py") or not path.is_file():
                continue
            rel = path.relative_to(ROOT).as_posix()
            if rel in allowed:
                continue
            lines = [n for n, line in enumerate(path.read_text(encoding="utf-8", errors="replace").splitlines(), 1)
                     if pattern.search(line)]
            if lines:
                found[rel] = lines
    return found


class TheBindingsOwner(unittest.TestCase):
    def test_no_new_file_reads_a_key(self) -> None:
        known = set(forbid().get("known", []))
        new = {rel: lines for rel, lines in copies().items() if rel not in known}
        assert not new, ("a key read outside the bindings owner (bind the key in data/profiles/default/bindings.txt and give "
                         "the command to whoever acts, or read HeldKeys): %s" % new)

    def test_the_copies_only_shrink(self) -> None:
        ceiling = json.loads(RATCHET.read_text(encoding="utf-8"))["ceiling"]
        count = sum(len(lines) for lines in copies().values())
        assert count <= ceiling, ("%d key reads outside the bindings owner, over the ceiling %d (it only falls): %s"
                                  % (count, ceiling, copies()))


if __name__ == "__main__":
    unittest.main()
