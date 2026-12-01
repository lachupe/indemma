"""The file-size ratchet (AGT.8): a split file cannot grow back unnoticed. tests/size_allowlist.json lists every
src/**/*.gd, bake/**/*.py, tools/**/*.py and tests/**/*.gd over 800 lines with its count; a listed file may not grow, an entry above
the file's real size must be lowered (so the list only shrinks), an unlisted file may not pass 1200 lines. Since 2026-11-25
these print as warnings in the repository check (the user); the rule tests below still hold the logic. It reads the
committed list and today's line counts, nothing else. Lower entries with `tools/file_sizes.py --lower`."""
# The size check lists the tree with `git ls-files` and filters by prefix and suffix in code, which the picker cannot read.
# guards: src/*.gd bake/*.py tools/*.py tests/*.gd
import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))

import file_sizes  # noqa: E402


def violations(allowed: dict[str, int], counts: dict[str, int]) -> list[str]:
    problems = []
    for path, limit in allowed.items():
        if path not in counts:
            problems.append(f"{path}: listed in tests/size_allowlist.json but not a tracked file (remove the entry)")
        elif counts[path] > limit:
            problems.append(f"{path}: {counts[path]} lines, allowed {limit}: split it, do not grow it")
        elif counts[path] < limit:
            problems.append(f"{path}: {counts[path]} lines, entry {limit}: lower it (tools/file_sizes.py --lower)")
    for path, n in counts.items():
        if path not in allowed and n > file_sizes.LIMIT:
            problems.append(f"{path}: {n} lines, over {file_sizes.LIMIT} and not listed: split it")
    return problems


class RepositorySizes(unittest.TestCase):
    def test_no_file_grew_and_no_entry_is_stale(self):
        # A warning, not a failure (the user, 2026-11-25: a file a few lines over its entry is a split to schedule, not a
        # reason to stop a landing). The list is still the ratchet: split the file or raise nothing, lower with --lower.
        for problem in violations(file_sizes.load(), file_sizes.line_counts()):
            print("WARNING test_file_sizes: " + problem, file=sys.stderr)

    def test_list_holds_only_files_over_the_floor(self):
        for path, n in file_sizes.load().items():
            self.assertGreater(n, file_sizes.FLOOR, f"{path}: entries are files over {file_sizes.FLOOR} lines")


class Rule(unittest.TestCase):
    def test_one_line_over_its_entry_fails_naming_the_file(self):
        found = violations({"src/a.gd": 900}, {"src/a.gd": 901})
        self.assertEqual(len(found), 1)
        self.assertIn("src/a.gd", found[0])

    def test_entry_above_the_file_fails_lower_it(self):
        found = violations({"src/a.gd": 900}, {"src/a.gd": 850})
        self.assertIn("lower it", found[0])

    def test_equal_passes(self):
        self.assertEqual(violations({"src/a.gd": 900}, {"src/a.gd": 900, "src/b.gd": 1200}), [])

    def test_new_file_over_the_limit_fails(self):
        self.assertIn("src/b.gd", violations({}, {"src/b.gd": 1201})[0])

    def test_unlisted_file_between_floor_and_limit_passes(self):
        self.assertEqual(violations({}, {"src/b.gd": 1100}), [])


if __name__ == "__main__":
    unittest.main()
