"""No key table: every key and menu entry is a binding to a command (FEAT.365; docs/tasks/client-language/spec.md, rule 1;
the user, 2026-11-27: "Why do we need this?" of `#do` and ids like `door.open.west`). The bindings live only in the bind
files (data/profiles/default/bindings.txt, data/profiles/presets/, the player's profiles) and InputBindings resolves them.
This lint keeps the old way from coming back in the game, its tools and its shipped files: no `KeyMap`, no `#do`
handler or line, no `add_action`, no key-table presets in code, no `KeyMigration`. A ratchet at 0.
`data/ui/action_rules.json` keeps its own rule ids (`move.*`, `slot.*`): they name the action model's rules, not keys.

    python3 -m unittest tests.test_no_key_table
"""
import glob
import os
import re
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CODE = ("src", "tools", "scenes")
SHIPPED = (os.path.join("data", "profiles"),)

# names of the key table; none may appear in code (a comment included, so the old way is not described as live)
GONE = (r"\bKeyMap\b", r"\bKeyMigration\b", r"\bOrderKeys\b", r"\badd_action\(", r"\bapply_layers\(", r"\bpad_action\(",
        r'add\("do"', r"#do\b", r"\bInputBindings\.DEFAULTS\b", r"\bkeys\.matches\(")


def files(folders, pattern):
    for folder in folders:
        for path in sorted(glob.glob(os.path.join(ROOT, folder, "**", pattern), recursive=True)):
            with open(path, encoding="utf-8", errors="replace") as handle:
                yield os.path.relpath(path, ROOT), handle.read()


# the one pass that rewrites the player's old `#do` lines names what it rewrites
MIGRATION = os.path.join("src", "runtime", "hud", "rules_migration.gd")


def found_in(sources):
    return [f"{path}: {name}" for path, text in sources for name in GONE if re.search(name, text) and path != MIGRATION]


class NoKeyTable(unittest.TestCase):
    def test_the_key_table_stays_deleted(self):
        self.assertEqual(found_in(files(CODE, "*.gd")), [])

    def test_shipped_files_hold_no_do(self):
        found = [f"{path}: {line.strip()}" for path, text in files(SHIPPED, "*.txt") for line in text.splitlines()
                 if re.search(r"#do\b", line) and not line.lstrip().startswith("# ")]
        self.assertEqual(found, [])

    def test_the_shipped_bindings_are_bind_lines(self):
        with open(os.path.join(ROOT, "data", "profiles", "default", "bindings.txt"), encoding="utf-8") as handle:
            lines = [line.strip() for line in handle if line.strip() and not line.startswith("# ") and line.strip() != "#"]
        self.assertTrue(lines)
        # `#list` lines are the bindings language too (FEAT.478: the options a `#cycle` key steps through).
        self.assertEqual([line for line in lines if not line.startswith(("#bind ", "#list "))], [])

    def test_the_lint_sees_the_old_way(self):
        self.assertTrue(found_in([("x.gd", "var keys: KeyMap = KeyMap.new()")]))
        self.assertTrue(found_in([("x.gd", 'engine.run("#do large_map")')]))
        self.assertFalse(found_in([("x.gd", 'engine.run("#window map")')]))


if __name__ == "__main__":
    unittest.main()
