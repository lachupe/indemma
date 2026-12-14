"""tests/found_reads_support.py finds each way a reader can turn a missing found.json into a value (ADR 0354), on small sources: a reader
imported under another name, a caller one level up, an existence test of a default path or of a Path, a handler that raises on one
branch only, an open() of a name bound to the found layer's path, a method reached through self, its class or an object, a dotted
`import a.b.c` call, a handler of any exception type, contextlib.suppress(), two functions of one name, and a path spelled by adding
strings or with a Path `/`; and it leaves a refusal and a source label alone.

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


def spelt(rel, text):
    return support.spelled(support.modules_of({ACCESSOR: ACCESSOR_TEXT, "bake/shared/__init__.py": "", rel: text}))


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

    def test_a_method_reached_through_self(self):
        said = found("bake/j.py", '''
from bake.shared import found_layer
class Store:
    def part(self, path):
        return found_layer.load(path)["spaces"]
    def spaces(self, path):
        try:
            return self.part(path)
        except OSError:
            return {}
''')
        self.assertEqual([line.split()[1] for line in said], ["Store.spaces"], said)

    def test_a_method_reached_through_its_class(self):
        said = found("bake/k.py", '''
from bake.shared import found_layer
class Store:
    @staticmethod
    def part(path):
        return found_layer.load(path)
def spaces(path):
    try:
        return Store.part(path)
    except OSError:
        return {}
''')
        self.assertEqual([line.split()[1] for line in said], ["spaces"], said)

    def test_a_method_reached_through_an_object(self):
        said = found("bake/l.py", '''
from bake.shared import found_layer
class Store:
    def found_part(self, path):
        return found_layer.load(path)
def spaces(store, path):
    try:
        return store.found_part(path)
    except OSError:
        return {}
''')
        self.assertEqual([line.split()[1] for line in said], ["spaces"], said)

    def test_a_dotted_import(self):
        said = found("bake/m.py", '''
import bake.shared.found_layer
def spaces(path):
    try:
        return bake.shared.found_layer.load(path)
    except OSError:
        return {}
''')
        self.assertEqual(len(said), 1, said)

    def test_a_handler_of_any_exception_type(self):
        said = found("bake/n.py", '''
from bake.shared import found_layer
class NoRecord(Exception):
    pass
def spaces(path):
    try:
        return found_layer.load(path)
    except NoRecord:
        return {}
''')
        self.assertEqual(len(said), 1, said)

    def test_contextlib_suppress(self):
        said = found("bake/o.py", '''
import contextlib
from bake.shared import found_layer
def spaces(path):
    with contextlib.suppress(OSError):
        return found_layer.load(path)
    return {}
''')
        self.assertEqual(len(said), 1, said)

    def test_two_functions_of_one_name_stay_apart(self):
        said = found("bake/p.py", '''
from bake.shared import found_layer
def spaces(path):
    def helper(where):
        return found_layer.load(where)
    return helper(path)
def words(path):
    def helper(where):
        return {}
    try:
        return helper(path)
    except OSError:
        return {}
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


class Spelled(unittest.TestCase):
    def test_strings_added(self):
        self.assertEqual(len(spelt("tools/q.py", '''
WHERE = "data/overlays/" + "found" + ".json"
''')), 1)

    def test_a_path_divided(self):
        self.assertEqual(len(spelt("tools/r.py", '''
from pathlib import Path
def where(root):
    return Path(root) / "data" / "overlays" / "found.json"
''')), 1)

    def test_a_source_label_is_no_path(self):
        self.assertEqual(spelt("tools/s.py", '''
def label():
    return {"source": "found.json"}
'''), [])


if __name__ == "__main__":
    unittest.main()
