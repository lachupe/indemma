# guards: docs/contracts/bake-rules.md bake/recipe.py bake/folders.json bake/*.py tests/*.py
import ast
import os
import re
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [ROOT, os.path.join(ROOT, "tools")]

import ticket_ids  # noqa: E402

from bake import recipe, step_folders  # noqa: E402
from bake.tools import step_contract  # noqa: E402

PAGE = os.path.join(ROOT, "docs", "contracts", "bake-rules.md")
RULE = re.compile(r"^\*\*(\d+)\.(\d+) ")
NAMED = re.compile(r"`(test_\w+)((?:\.\w+)*)`")

WORKS_ON_FINISHED_FILES = ("bake.bake_inputs", "bake.tools.verify")
FILES_FROM_OTHER_STEPS = {"7p": 3, "7c": 2, "7s": 14, "8s": 21, "8": 55, "8o": 4, "8i": 4, "8g": 25, "8f": 26, "8t": 28, "8r": 27}

HAND_KEPT = {
    ("bake/inputs/layout_members.py", "tokens.index_version"),
    ("bake/land/arda_cache.py", "VERSION"),
    ("bake/shared/bc3.py", "VERSION"),
    ("bake/shared/call_cache.py", "VERSION"),
    ("bake/shared/manifest.py", "VERSION"),
    ("bake/shared/surface_resume.py", "VERSION"),
}
FILE_FORMATS = {
    ("bake/far/far_levels_file.py", "VERSION"): "far_levels.N.bin",
    ("bake/far/land_place_file.py", "VERSION"): "land_place.N.bin",
    ("bake/land_inputs/land_inputs.py", "VERSION"): "land_inputs.bin",
    ("bake/layout_py/overlay_bake.py", "VERSION"): "overlay.var",
    ("bake/layout_py/world_surface.py", "ROWS_VERSION"): "the row files",
    ("bake/rooms/map_table.py", "VERSION"): "map.var",
    ("bake/shared/game_file.py", "ROWS_VERSION"): "the row files",
    ("bake/shared/glb.py", "VERSION"): "GLB models",
    ("bake/side_chunks/export.py", "VERSION"): "side_chunks.bin",
    ("bake/side_pieces/side_frames.py", "WAYS_VERSION"): "side_ways.json.gz",
    ("bake/surface/cover_field.py", "VERSION"): "ground_field.bin",
    ("bake/tiles/pack.py", "ROOMS_VERSION"): "the tile packs",
}
RAISED = re.compile(r"version|epoch|revision|generation", re.I)
OWN_PROCESSES = {"bake/planes/planes_faces_stage.py", "bake/shared/beside.py", "bake/shared/piece_runner.py"}
STARTS = ("Process", "fork", "forkpty", "Pool", "ThreadPool", "ProcessPoolExecutor", "ThreadPoolExecutor", "Thread")
MAKING = "bake/shared/surface_resume.py"
RUNNER = "bake/step_folders.py"
MEMO_FILL = "bake/shared/code_ran.py"
CODE_ALONE = {
    "bake/floor_pictures/produce.py run": "the record of step 8u itself: each picture is kept by its stamp",
    "bake/shared/step_record.py begin": "the record of a whole release step, whose files the runner compares",
    "bake/surface/surface_bake.py solve_all": "the code of the tiles joins the records running: a tile is kept by its digest",
}
NAMES_A_DAY = {
    "bake/inputs/room_reading.py": "who read a room, and when",
    "bake/layout_py/found_review.py": "when a person looked at a place",
    "bake/look_ahead.py": "the name of a trial",
    "bake/shared/paths.py": "the record of a source file",
    "bake/shared/snapshots.py": "the name of a run",
    "bake/step_folders.py": "the name of a run",
}
DAY = re.compile(r"\b(date|datetime)\.(today|now|utcnow|fromtimestamp)$|\.(strftime|localtime|gmtime|ctime|asctime)$")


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


def bake_modules():
    for folder, dirs, files in os.walk(os.path.join(ROOT, "bake")):
        dirs[:] = sorted(name for name in dirs if name != "__pycache__")
        for name in sorted(files):
            if name.endswith(".py"):
                path = os.path.join(folder, name)
                with open(path, encoding="utf-8") as handle:
                    yield os.path.relpath(path, ROOT).replace(os.sep, "/"), ast.parse(handle.read())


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
                if not re.search(r"\*Held (?:in part )?by\* \S", text) or not re.search(r"\*From\* .*\b\d{4}\b", text)]
        self.assertEqual(bare, [])

    def test_every_test_it_names_exists(self):
        gone = sorted({module + rest for module, rest in NAMED.findall(page()) if not holds(module, [name for name in rest.split(".") if name])})
        self.assertEqual(gone, [], "docs/contracts/bake-rules.md names a test that is gone: name the one that holds the rule now, or say review")

    def test_what_is_not_true_yet_names_a_rule_and_the_ticket_that_ends_it(self):
        known = {"%d.%d" % key for key in rules(page())}
        for numbers, _, ticket in table(page(), 10):
            self.assertLessEqual(set(numbers.split()), known, numbers)
            self.assertTrue(ticket_ids.TICKET.fullmatch(ticket), ticket)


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


def constant(node):
    if isinstance(node, ast.Tuple):
        return bool(node.elts) and all(constant(part) for part in node.elts)
    return isinstance(node, ast.Constant) and isinstance(node.value, (int, float, str, bytes)) and not isinstance(node.value, bool)


def raised_by_hand(tree):
    out = set()
    for node in tree.body:
        targets = node.targets if isinstance(node, ast.Assign) else [node.target] if isinstance(node, ast.AnnAssign) and node.value else []
        out |= {ast.unparse(target) for target in targets if isinstance(target, (ast.Name, ast.Attribute))
                and RAISED.search(ast.unparse(target)) and constant(node.value)}
    return out


class HandKeptNumbers(unittest.TestCase):
    def test_no_new_number_that_somebody_must_raise(self):
        found = {(rel, name) for rel, tree in bake_modules() for name in raised_by_hand(tree)}
        self.assertEqual(sorted(found - HAND_KEPT - set(FILE_FORMATS)), [],
                         "rule 4.3: a key holds the code and data that ran. Only the format of a file is a number: name the file in FILE_FORMATS")
        self.assertEqual(sorted((HAND_KEPT | set(FILE_FORMATS)) - found), [], "gone: take it out of the list")

    def test_a_number_is_seen_in_every_form(self):
        for line in ("VERSION = 3", "VERSION = 'surface-6'", "VERSION = b'x 2'", "VERSION: int = 3", "FIELD_VERSION = (1, 'a')", "f.index_version = 2",
                     "EPOCH = 1.5"):
            self.assertEqual(len(raised_by_hand(ast.parse(line))), 1, line)
        for line in ("VERSION = file_version()", "SCHEMA = 3", "VERSIONS = []", "def f():\n    version = 3"):
            self.assertEqual(raised_by_hand(ast.parse(line)), set(), line)


def starts_a_process(tree):
    return any(isinstance(node, ast.Call) and (node.func.attr if isinstance(node.func, ast.Attribute) else getattr(node.func, "id", "")) in STARTS
               for node in ast.walk(tree))


class OwnProcesses(unittest.TestCase):
    def test_only_the_pool_and_the_plane_tiles_start_processes(self):
        found = {rel for rel, tree in bake_modules() if starts_a_process(tree)}
        self.assertEqual(sorted(found - OWN_PROCESSES), [], "rule 3.5: hand the units to bake/shared/piece_runner.py")
        self.assertEqual(sorted(OWN_PROCESSES - found), [], "gone: take it out of OWN_PROCESSES")

    def test_a_start_is_seen_in_every_form(self):
        for line in ("os.fork()", "ctx.Process(target=f).start()", "Thread(target=f)", "mp.Pool(4)", "futures.ThreadPoolExecutor(2)"):
            self.assertTrue(starts_a_process(ast.parse(line)), line)
        self.assertFalse(starts_a_process(ast.parse("piece_runner.imap(f, items)")))


def called(tree, name):
    return any(isinstance(node, ast.Call) and ast.unparse(node.func) == name for node in ast.walk(tree))


def functions(tree):
    return [node for node in ast.walk(tree) if isinstance(node, (ast.FunctionDef, ast.AsyncFunctionDef))]


class KeptResults(unittest.TestCase):
    def test_the_making_of_a_kept_result_is_recorded_one_way(self):
        found = sorted(rel for rel, tree in bake_modules() if called(tree, "reads.recording"))
        self.assertEqual(found, sorted([MAKING, MEMO_FILL]), "rule 4.9: record it with surface_resume.making(), which also names the files that came from memory")

    def test_no_kept_result_is_recorded_by_its_code_alone(self):
        alone = {"%s %s" % (rel, node.name) for rel, tree in bake_modules() if rel != MAKING for node in functions(tree)
                 if called(node, "code_ran.span") and ".data_sums()" not in ast.unparse(node)}
        self.assertEqual(sorted(alone - set(CODE_ALONE)), [], "rule 4.9: a kept result is recorded with surface_resume.making(), which names its files too")
        self.assertEqual(sorted(set(CODE_ALONE) - alone), [], "gone: take it out of CODE_ALONE")

    def test_a_result_read_back_hands_its_files_on(self):
        silent = sorted("%s %s" % (rel, node.name) for rel, tree in bake_modules() if rel != RUNNER for node in functions(tree)
                        if called(node, "reads.unchanged") and not called(node, "reads.hand_on"))
        self.assertEqual(silent, [], "rule 4.9: a result made with this one inside it must name its files too")


def asks_the_day(tree):
    return any(isinstance(node, ast.Call) and DAY.search(ast.unparse(node.func)) for node in ast.walk(tree))


class Days(unittest.TestCase):
    def test_no_result_names_the_day_it_was_made(self):
        found = {rel for rel, tree in bake_modules() if asks_the_day(tree)}
        self.assertEqual(sorted(found - set(NAMES_A_DAY)), [], "rule 2.5: the same input gives the same bytes on another day, or every later step runs again")
        self.assertEqual(sorted(set(NAMES_A_DAY) - found), [], "gone: take it out of NAMES_A_DAY")

    def test_a_day_is_seen_in_every_form(self):
        for line in ("datetime.date.today()", "date.today().isoformat()", "datetime.datetime.now()", "time.strftime('%Y')", "time.localtime()"):
            self.assertTrue(asks_the_day(ast.parse(line)), line)
        for line in ("time.monotonic()", "time.perf_counter()", "needs.now(1)"):
            self.assertFalse(asks_the_day(ast.parse(line)), line)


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
            for name in step_folders.static_data(tag):
                self.assertIn(name, words, "%s: %s" % (tag, name))

    def test_a_file_that_another_step_writes_too_is_named_with_that_step(self):
        for tag in step_folders.order():
            said = step_contract.text(tag)
            for name, others in step_contract.other_writers(tag).items():
                self.assertIn(name, said.split("step %s writes too" % " ".join(others))[-1].split(), "%s: %s" % (tag, name))

    def test_a_step_outside_the_rules_says_so_and_no_other_does(self):
        said = [tag for tag in step_folders.order() if "outside the rules" in step_contract.text(tag)]
        self.assertEqual(said, list(step_folders.OUTSIDE))


if __name__ == "__main__":
    unittest.main()
