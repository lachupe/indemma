# guards: docs/contracts/bake-rules.md bake/recipe.py bake/folders.json bake/*.py tests/*.py
import ast
import os
import re
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)

from bake import recipe, step_folders  # noqa: E402
from bake.tools import step_contract  # noqa: E402

PAGE = os.path.join(ROOT, "docs", "contracts", "bake-rules.md")
RULE = re.compile(r"^\*\*(\d+)\.(\d+) ")
NAMED = re.compile(r"`(test_\w+)((?:\.\w+)*)`")
TICKET = re.compile(r"^(FIX|FEAT|PERF|BAKE|ARCH)\.\d+$")

WORKS_ON_FINISHED_FILES = ("bake.bake_inputs", "bake.tools.verify")
FILES_FROM_OTHER_STEPS = {"7p": 3, "7c": 2, "7s": 14, "8s": 25, "8": 64, "8o": 4, "8i": 4, "8g": 27, "8f": 28, "8t": 29}

HAND_KEPT = {
    ("bake/land/arda_cache.py", "VERSION"),
    ("bake/shared/call_cache.py", "VERSION"),
    ("bake/shared/manifest.py", "VERSION"),
    ("bake/shared/surface_resume.py", "VERSION"),
    ("bake/surface/surface_tile.py", "VERSION"),
    ("bake/water/water_pieces.py", "VERSION"),
}


def page():
    with open(PAGE, encoding="utf-8") as handle:
        return handle.read()


def section(text, number):
    found = re.search(r"^## %d\. .*?(?=^## |\Z)" % number, text, re.M | re.S)
    return found.group(0) if found else ""


def table(text, number):
    rows = [[cell.strip() for cell in line.strip().strip("|").split("|")] for line in section(text, number).splitlines() if line.startswith("|")]
    return rows[2:]


def rules(text):
    out, key = {}, None
    for line in text.splitlines():
        found = RULE.match(line)
        if found:
            key = (int(found.group(1)), int(found.group(2)))
            if key in out:
                raise AssertionError("rule %d.%d stands twice" % key)
            out[key] = []
        elif line.startswith("## "):
            key = None
        if key:
            out[key].append(line)
    return {key: "\n".join(lines) for key, lines in out.items()}


def parsed(module):
    path = os.path.join(ROOT, "tests", module + ".py")
    if not os.path.isfile(path):
        return None
    with open(path, encoding="utf-8") as handle:
        return ast.parse(handle.read())


def holds(module, names):
    tree = parsed(module)
    if tree is None:
        return False
    node = tree
    for name in names:
        node = next((n for n in node.body if isinstance(n, (ast.ClassDef, ast.FunctionDef)) and n.name == name), None)
        if node is None:
            return False
    return True


class Page(unittest.TestCase):
    def test_the_rules_are_numbered_without_a_gap(self):
        numbers = list(rules(page()))
        parts = sorted({part for part, _ in numbers})
        self.assertEqual(parts, list(range(1, len(parts) + 1)))
        self.assertEqual(numbers, [(part, n) for part in parts for n in range(1, sum(p == part for p, _ in numbers) + 1)])

    def test_every_rule_says_what_holds_it_and_where_it_comes_from(self):
        bare = ["%d.%d" % key for key, text in rules(page()).items()
                if not re.search(r"\*Held by\* \S", text) or not re.search(r"\*From\* .*\b\d{4}\b", text)]
        self.assertEqual(bare, [])

    def test_every_test_it_names_exists(self):
        gone = sorted({module + rest for module, rest in NAMED.findall(page()) if not holds(module, [name for name in rest.split(".") if name])})
        self.assertEqual(gone, [], "docs/contracts/bake-rules.md names a test that is gone: name the one that holds the rule now, or say review")

    def test_what_is_not_true_yet_names_a_rule_and_the_ticket_that_ends_it(self):
        known = {"%d.%d" % key for key in rules(page())}
        for numbers, _, ticket in table(page(), 10):
            self.assertLessEqual(set(numbers.split()), known, numbers)
            self.assertRegex(ticket, TICKET)


class Steps(unittest.TestCase):
    def test_the_table_names_every_step_in_the_order_they_run(self):
        self.assertEqual([row[0].strip("`") for row in table(page(), 9)], step_folders.order(),
                         "docs/contracts/bake-rules.md part 9: a step has no line, or a line has no step")

    def test_every_step_has_a_job_and_a_unit(self):
        self.assertEqual([row for row in table(page(), 9) if len(row) != 3 or not all(row)], [])

    def test_godot_starts_only_where_the_page_says(self):
        said = [row[0].strip("`") for row in table(page(), 9) if "Godot" in row[1]]
        self.assertEqual([tag for tag, code in recipe.RELEASE_STEPS.items() if step_folders.uses_godot(code, ())], said,
                         "rule 1.6: one more step that starts Godot needs the user's word")


class FilesBetweenSteps(unittest.TestCase):
    def test_no_step_reads_more_files_of_other_steps_than_it_did(self):
        now = {}
        for tag in step_folders.order():
            free = tag in step_folders.OUTSIDE or recipe.RELEASE_STEPS[tag].entry in WORKS_ON_FINISHED_FILES
            count = sum(len(names) for names in step_contract.files_read(tag).values())
            if count and not free:
                now[tag] = count
        more = {tag: count for tag, count in now.items() if count > FILES_FROM_OTHER_STEPS.get(tag, 0)}
        self.assertEqual(more, {}, "rule 2.6: hand the result over as pieces of the store, not as a file")
        fewer = {tag: now.get(tag, 0) for tag, held in FILES_FROM_OTHER_STEPS.items() if now.get(tag, 0) < held}
        self.assertEqual(fewer, {}, "fewer than before: lower the number in FILES_FROM_OTHER_STEPS")


class HandKeptNumbers(unittest.TestCase):
    def test_no_new_text_with_a_version_raised_by_hand(self):
        found = set()
        for folder, dirs, files in os.walk(os.path.join(ROOT, "bake")):
            dirs[:] = [name for name in dirs if name != "__pycache__"]
            for name in files:
                if name.endswith(".py"):
                    found |= self.texts(os.path.join(folder, name))
        self.assertEqual(sorted(found - HAND_KEPT), [], "rule 4.3: a key holds the code and data that ran, never a number somebody must raise")
        self.assertEqual(sorted(HAND_KEPT - found), [], "gone: take it out of HAND_KEPT")

    def texts(self, path):
        with open(path, encoding="utf-8") as handle:
            tree = ast.parse(handle.read())
        rel = os.path.relpath(path, ROOT).replace(os.sep, "/")
        return {(rel, target.id) for node in tree.body if isinstance(node, ast.Assign) for target in node.targets
                if isinstance(target, ast.Name) and re.search(r"VERSION|EPOCH|REVISION|GENERATION", target.id)
                and isinstance(node.value, ast.Constant) and isinstance(node.value.value, (str, bytes)) and re.search(rb"\d" if isinstance(node.value.value, bytes) else r"\d", node.value.value)}


class Contract(unittest.TestCase):
    def test_a_printed_contract_holds_every_declared_read_and_write_once(self):
        for tag in step_folders.order():
            words = step_contract.text(tag).split()
            for name in list(step_folders.links(tag)) + list(step_folders.file_writes(tag)):
                source = step_folders.links(tag).get(name)
                if source != step_folders.DATA and not name.startswith(step_folders.DONE_LINKS + "/"):
                    self.assertIn(name, words, "%s: %s" % (tag, name))
            for kind in set(step_folders.kind_reads(tag)) | set(step_folders.kind_writes(tag)):
                self.assertIn(kind, words, "%s: %s" % (tag, kind))


if __name__ == "__main__":
    unittest.main()
