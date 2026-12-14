"""The contracts the bake's executed-code key relies on (tests/import_contracts_support.py), each a ratchet at 0 over bake/, each pinned on
small sources: no module body mutates another project module at import; no module is read by a computed name; every Python process a
step starts is step_record.command()'s.

    python3 -m unittest tests/test_bake_import_contracts.py
"""
import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

import import_contracts_support as support  # noqa: E402
from bake.shared import manifest  # noqa: E402

RUNNER = "bake.shared.reads"
STEP_RUNNER = {"bake/step_folders.py": "the runner starting the steps themselves (start_step): each step's command is release.sh's"}
LIBRARY = {"bake/x.py": "TABLE = {}\nREG = []\ndef register(fn):\n    REG.append(fn)\n    return fn\n", "bake/__init__.py": "",
           "bake/shared/__init__.py": "", "bake/shared/reads.py": "SEEN = set()\ndef note(fn):\n    SEEN.add(fn)\n    return fn\n"}


def sources(text, rel="bake/y.py"):
    return support.sources_of(dict(LIBRARY, **{rel: text}))


def mutated(text):
    return support.mutations(sources(text), runners=(RUNNER,))


def dynamic(text):
    return support.dynamic_reads(sources(text), runners=(RUNNER,))


def started(text):
    return support.python_starts(sources(text))


class Mutations(unittest.TestCase):
    def test_an_item_of_an_imported_table(self):
        self.assertEqual(len(mutated("from bake.x import TABLE\nTABLE['k'] = 1\n")), 1)

    def test_a_registry_filled_through_a_method(self):
        self.assertEqual(len(mutated("import bake.x as x\nx.REG.append(len)\n")), 1)

    def test_setattr_on_a_module(self):
        self.assertEqual(len(mutated("from bake import x\nsetattr(x, 'A', 1)\n")), 1)

    def test_a_decorator_of_a_project_module(self):
        self.assertEqual(len(mutated("from bake import x\n@x.register\ndef f():\n    pass\n")), 1)

    def test_inside_a_function_or_the_main_block_is_no_import(self):
        self.assertEqual(mutated("from bake.x import TABLE\ndef f():\n    TABLE['k'] = 1\nif __name__ == '__main__':\n    TABLE['k'] = 2\n"), [])

    def test_the_runner_machinery_keeps_its_own_tables(self):
        self.assertEqual(mutated("from bake.shared import reads\n@reads.note\ndef f():\n    pass\n"), [])

    def test_bake_has_none(self):
        self.assertEqual(support.mutations(support.load(ROOT, manifest.NO_BYTES), runners=manifest.NO_BYTES), [])


class DynamicReads(unittest.TestCase):
    def test_import_star(self):
        self.assertEqual(len(dynamic("from bake.x import *\n")), 1)

    def test_getattr_of_a_module_by_a_computed_name(self):
        self.assertEqual(len(dynamic("from bake import x\ndef f(name):\n    return getattr(x, name)\n")), 1)

    def test_getattr_of_a_module_by_a_constant_or_of_an_object_is_no_dynamic_read(self):
        self.assertEqual(dynamic("from bake import x\ndef f(obj, name):\n    return getattr(x, 'TABLE'), getattr(obj, name)\n"), [])

    def test_globals_vars_and_locals(self):
        self.assertEqual(len(dynamic("from bake import x\ndef f(n):\n    return globals()[n], vars(x), locals()\n")), 3)

    def test_imports_by_name(self):
        self.assertEqual(len(dynamic("import importlib\ndef f(n):\n    return importlib.import_module(n), __import__('re')\n")), 2)

    def test_sys_modules_but_a_runner_by_its_constant_name(self):
        said = dynamic("import sys\ndef f(n):\n    return sys.modules[n], sys.modules.get('bake.shared.reads')\n")
        self.assertEqual(len(said), 1, said)

    def test_a_module_naming_itself_is_no_dynamic_read(self):
        self.assertEqual(dynamic("import sys\nclass A:\n    def f(self):\n        return sys.modules[__name__], sys.modules[type(self).__module__]\n"), [])

    def test_bake_has_none(self):
        self.assertEqual(support.dynamic_reads(support.load(ROOT, manifest.NO_BYTES), runners=manifest.NO_BYTES), [])


class PythonStarts(unittest.TestCase):
    def test_python_by_sys_executable(self):
        self.assertEqual(len(started("import subprocess, sys\ndef f():\n    subprocess.run([sys.executable, '-m', 'bake.x'])\n")), 1)

    def test_python_through_a_name(self):
        said = started("import subprocess, sys\ndef f():\n    argv = [sys.executable, 'tools/x.py']\n    subprocess.Popen(argv)\n")
        self.assertEqual(len(said), 1, said)

    def test_a_program_the_source_does_not_tell(self):
        self.assertEqual(len(started("import subprocess\ndef f(command):\n    subprocess.call(command)\n")), 1)

    def test_a_restart_that_drops_the_launcher(self):
        self.assertEqual(len(started("import os, sys\ndef f():\n    os.execv(sys.executable, [sys.executable] + sys.argv)\n")), 1)

    def test_the_launcher_another_program_and_an_own_restart_are_no_start(self):
        said = started("import os, subprocess, sys\nfrom bake.shared import step_record\n"
                       "def f(out):\n    subprocess.run(step_record.command('bake.x', out))\n    subprocess.run(['git', 'rev-parse'])\n"
                       "    os.execv(sys.executable, [sys.executable] + sys.orig_argv[1:])\n"
                       "def g():\n    command = ['tools/godot_slot.sh', './run.sh']\n    subprocess.call(command)\n")
        self.assertEqual(said, [])

    def test_bake_has_none(self):
        self.assertEqual(support.python_starts(support.load(ROOT, manifest.NO_BYTES), skip=STEP_RUNNER), [])


if __name__ == "__main__":
    unittest.main()
