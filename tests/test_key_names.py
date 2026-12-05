"""The client names and reads keys one way: InputBindings.key_name() and keycode_named() (FIX.912).

Godot names the modifier keys per platform (on macOS Alt is "Option" and Meta "Command", on Windows Meta is
"Windows"), so OS.get_keycode_string() / OS.find_keycode_from_string() called anywhere else in the game would read or
write a binding that differs by system: the shipped `Alt=#peek reveal` was "not a key" on macOS. Only
src/runtime/hud/input_bindings.gd, which wraps them, may call them.

    python3 -m unittest tests/test_key_names.py
"""

from __future__ import annotations

import re
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
OWNER = Path("src/runtime/hud/input_bindings.gd")
CALL = re.compile(r"\bOS\.(get_keycode_string|find_keycode_from_string)\s*\(")


class KeyNamesTest(unittest.TestCase):
    def test_only_the_bindings_name_keys(self) -> None:
        found: list[str] = []
        for path in sorted((ROOT / "src").rglob("*.gd")):
            relative = path.relative_to(ROOT)
            if relative == OWNER:
                continue
            for number, line in enumerate(path.read_text(encoding="utf-8").splitlines(), 1):
                if CALL.search(line.split("#", 1)[0]):
                    found.append(f"{relative}:{number}: {line.strip()}")
        self.assertEqual(found, [], "name or read keys through InputBindings.key_name()/keycode_named()")


if __name__ == "__main__":
    unittest.main()
