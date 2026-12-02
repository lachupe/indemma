"""A GDScript function that awaits closes every file it opened (FIX.760).

A file opened in a function that awaits stays open until the paused function's frame is freed, which is later than its
return. Windows refuses to rename or delete an open file, so the launcher's rename of a file it had just hashed over
several frames failed under Wine (every large download "could not be kept"), while Linux renamed it. The rule: such a
function calls `.close()` on each FileAccess it opens. Functions that never await free the file on return and are not
checked.
"""
import re
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
FUNC = re.compile(r"\n(?=(?:static )?func )")
NAME = re.compile(r"(?:static )?func (\w+)")
OPEN = re.compile(r"\b(?:var )?(\w+)(?:\s*:\s*\w+)?\s*=\s*FileAccess\.open")


def unclosed(text):
    """(function, variable) pairs of files opened in an awaiting function and never closed in it."""
    found = []
    for body in FUNC.split(text):
        name = NAME.match(body)
        if not name or not re.search(r"\bawait\b", body):
            continue
        for var in OPEN.findall(body):
            if f"{var}.close()" not in body:
                found.append((name.group(1), var))
    return found


class AwaitedFilesClosed(unittest.TestCase):
    def test_rule_reads_both_ways(self):
        self.assertEqual(unclosed("func a() -> void:\n\tvar f = FileAccess.open(p, 1)\n\tawait x\n"), [("a", "f")])
        self.assertEqual(unclosed("func a() -> void:\n\tvar f = FileAccess.open(p, 1)\n\tawait x\n\tf.close()\n"), [])
        self.assertEqual(unclosed("func a() -> void:\n\tvar f = FileAccess.open(p, 1)\n"), [])

    def test_no_awaiting_function_leaves_a_file_open(self):
        bad = []
        for path in sorted((ROOT / "src").rglob("*.gd")):
            for func, var in unclosed(path.read_text(encoding="utf-8")):
                bad.append(f"{path.relative_to(ROOT)}: {func}() opens {var} and awaits but never closes it")
        self.assertEqual(bad, [], "\n".join(bad))


if __name__ == "__main__":
    unittest.main()
