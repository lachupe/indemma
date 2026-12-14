"""tests/found_reads_support.py finds each way a reader can turn a missing found.json into a value (ADR 0354), on small sources: a reader
imported under another name, a caller one level up, an existence test of a default path or of a Path, a handler that raises on one
branch only, an open() of a name bound to the found layer's path; and it leaves a refusal alone.

    python3 -m unittest tests/test_found_reads_support.py
"""
import os
import sys
import unittest

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

import found_reads_support as support  # noqa: E402

ACCESSOR = "bake/shared/found_layer.py"
ACCESSOR_TEXT = '''
PATH = "x"
REL = "y"
def load(path=None, part=None):
    return {}
def sum_of(path=None):
    return load(path)
'''


def found(rel, text):
    return support.fallbacks(support.modules_of({ACCESSOR: ACCESSOR_TEXT, "bake/shared/__init__.py": "", rel: text}))


def opened(rel, text):
    return support.opens(support.modules_of({ACCESSOR: ACCESSOR_TEXT, "bake/shared/__init__.py": "", rel: text}))


class Fallbacks(unittest.TestCase):
    def test_a_reader_imported_under_another_name(self):
        said = found("bake/a.py", '''
from bake.shared.found_layer import load as read_it
def streets(path):
    try:
        return read_it(path)["bake"]
    except OSError:
        return {}
''')
        self.assertEqual(len(said), 1, said)

    def test_a_caller_one_level_up(self):
        said = found("bake/b.py", '''
from bake.shared import found_layer
def part(path):
    return found_layer.load(path)["spaces"]
def spaces(path):
    try:
        return part(path)
    except (OSError, ValueError):
        return {}
''')
        self.assertEqual([line.split()[1] for line in said], ["spaces"], said)

    def test_an_existence_test_of_a_default_path(self):
        said = found("bake/c.py", '''
from bake.shared import found_layer
def facts(path=found_layer.PATH):
    if not __import__("os").path.exists(path):
        return {}
    return found_layer.load(path)["facts"]
''')
        self.assertEqual(len(said), 1, said)

    def test_an_existence_test_of_a_path_object(self):
        said = found("bake/d.py", '''
import pathlib
from bake.shared import found_layer
def facts():
    where = pathlib.Path(found_layer.PATH)
    return found_layer.load(str(where)) if where.exists() else {}
''')
        self.assertEqual(len(said), 1, said)

    def test_a_handler_that_raises_on_one_branch_only(self):
        said = found("bake/e.py", '''
from bake.shared import found_layer
def facts(path, strict):
    try:
        return found_layer.load(path)
    except OSError:
        if strict:
            raise
        return {}
''')
        self.assertEqual(len(said), 1, said)

    def test_a_refusal_is_no_fallback(self):
        said = found("bake/f.py", '''
import os, sys
from bake.shared import found_layer
def facts(path):
    if not os.path.exists(path):
        raise SystemExit("missing")
    try:
        return found_layer.load(path)
    except ValueError as error:
        sys.exit("does not read: %s" % error)
def main():
    try:
        facts("p")
    except OSError:
        return 1
    return 0
''')
        self.assertEqual(said, [])

    def test_a_key_is_no_reader(self):
        said = found("bake/g.py", '''
import os
from bake.shared import found_layer
def key(path):
    return found_layer.sum_of(path) if os.path.isfile(path) else "missing"
''')
        self.assertEqual(said, [])


class Opens(unittest.TestCase):
    def test_an_open_of_a_name_bound_to_the_found_path(self):
        said = opened("bake/h.py", '''
import os
from bake.shared import found_layer
def read(root):
    where = os.path.join(root, found_layer.REL)
    with open(where) as handle:
        return handle.read()
''')
        self.assertEqual(len(said), 1, said)

    def test_an_open_of_another_file_that_says_found_in_its_name(self):
        said = opened("bake/i.py", '''
def read(root):
    with open(root + "/unfound_words.txt") as handle:
        return handle.read()
''')
        self.assertEqual(said, [])


if __name__ == "__main__":
    unittest.main()
