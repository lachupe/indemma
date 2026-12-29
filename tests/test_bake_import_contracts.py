"""The contracts the bake's executed-code key relies on (tests/import_contracts_support.py), each a ratchet at 0 over the code the release
steps run (their declared files, bake/ and tools/ alike), each pinned on
small sources: no module body mutates another project module at import; no module is read by a computed name; a module value comes only
from an import binding or the module naming itself; every Python process a step starts is step_record.command()'s or asked()'s; no bake module or tools
library opens a project data file at import before bake.shared.code_ran is loaded (run, each module in a fresh process).

    python3 -m unittest tests/test_bake_import_contracts.py
"""
import atexit
import gc
import os
import shutil
import sys
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

import import_contracts_support as support  # noqa: E402
from bake.shared import manifest  # noqa: E402

RUNNER = "bake.shared.reads"
STARTS_OWN_REASON = {
    "bake/step_folders.py": "the runner starting the steps themselves (start_step): each step's command is release.sh's",
    "bake/shared/native_cache.py::compiler_version": "the C compiler (CC, CXX or the one on PATH) asked its version: no Python",
    "bake/shared/native_cache.py::library": "the C compiler (CC, CXX or the one on PATH) building a kernel: no Python",
}
LIBRARY = {"bake/x.py": "TABLE = {}\nREG = []\ndef register(fn):\n    REG.append(fn)\n    return fn\n", "bake/__init__.py": "",
           "bake/shared/__init__.py": "", "bake/shared/reads.py": "SEEN = set()\ndef note(fn):\n    SEEN.add(fn)\n    return fn\n"}
gc.disable()
atexit.register(gc.freeze)
SOURCES = support.load(ROOT, manifest.NO_BYTES)
REACH = support.steps_reach(ROOT, manifest)


def sources(text, rel="bake/y.py"):
    return support.sources_of(dict(LIBRARY, **{rel: text}))


def mutated(text):
    return support.mutations(sources(text), runners=(RUNNER,))


def library(**texts):
    return support.sources_of(dict(LIBRARY, **texts))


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

    def test_a_helper_the_import_calls(self):
        said = mutated("from bake import x\ndef init():\n    x.TABLE['k'] = 1\ninit()\n")
        self.assertEqual(len(said), 1, said)

    def test_a_name_bound_to_an_imported_table(self):
        self.assertEqual(len(mutated("from bake import x\ntable = x.TABLE\ntable['k'] = 1\n")), 1)

    def test_an_aliased_setattr(self):
        self.assertEqual(len(mutated("from bake import x\nfrom builtins import setattr as put\nput(x, 'A', 1)\n")), 1)

    def test_a_helper_handed_an_imported_table(self):
        said = mutated("from bake import x\ndef init(table):\n    table['k'] = 1\ninit(x.TABLE)\n")
        self.assertEqual(len(said), 1, said)

    def test_a_name_bound_again_to_another_table_ends_and_is_said(self):
        library_texts = {"bake/z.py": "OTHER = {}\n", "bake/y.py": "from bake import x, z\nt = x.TABLE\nt = z.OTHER\nt = x.TABLE\nt['k'] = 1\n"}
        said = support.mutations(library(**library_texts), runners=(RUNNER,))
        self.assertEqual(len(said), 1, said)

    def test_a_helper_the_import_does_not_call_and_a_copy_are_no_import(self):
        self.assertEqual(mutated("from bake import x\ndef init():\n    x.TABLE['k'] = 1\ntable = dict(x.TABLE)\ntable['k'] = 1\n"), [])

    def test_the_runner_machinery_keeps_its_own_tables(self):
        self.assertEqual(mutated("from bake.shared import reads\n@reads.note\ndef f():\n    pass\n"), [])

    def test_bake_has_none(self):
        self.assertEqual(support.mutations(SOURCES, runners=manifest.NO_BYTES, scope=REACH), [])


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

    def test_sys_and_importlib_through_aliases(self):
        said = dynamic("import sys as s\nfrom importlib import import_module as load\ndef f(n):\n    return s.modules[n], load(n)\n")
        self.assertEqual(len(said), 2, said)

    def test_a_module_bound_to_a_name(self):
        said = dynamic("from bake import x\ndef f(name):\n    m = x\n    return getattr(m, name)\n")
        self.assertEqual(len(said), 1, said)

    def test_a_module_handed_to_a_function(self):
        said = support.dynamic_reads(library(**{
            "bake/y.py": "from bake import x, z\ndef f():\n    return z.read(x, 'TABLE')\n",
            "bake/z.py": "def read(module, name):\n    return getattr(module, name)\n"}), runners=(RUNNER,))
        self.assertEqual(len(said), 1, said)

    def test_a_module_a_function_returns(self):
        said = dynamic("def grid():\n    from bake import x\n    return x\ndef f(name):\n    return getattr(grid(), name)\n")
        self.assertEqual(len(said), 1, said)

    def test_a_module_bound_at_module_scope_read_in_a_function(self):
        said = dynamic("from bake import x\nm = x\ndef f(name):\n    return getattr(m, name)\n")
        self.assertEqual(len(said), 1, said)

    def test_a_module_returned_through_an_imported_getter(self):
        said = support.dynamic_reads(library(**{
            "bake/y.py": "from bake.z import grid\ndef f(name):\n    return getattr(grid(), name)\n",
            "bake/z.py": "from bake import x\ndef grid():\n    return x\n"}), runners=(RUNNER,))
        self.assertEqual(len(said), 1, said)

    def test_a_module_naming_itself_handed_on(self):
        said = support.dynamic_reads(library(**{
            "bake/y.py": "import sys\nfrom bake import z\ndef f():\n    return z.read(sys.modules[__name__], 'A')\n",
            "bake/z.py": "def read(module, name):\n    return vars(module)[name]\n"}), runners=(RUNNER,))
        self.assertEqual(len(said), 1, said)

    def test_a_module_handed_on_and_read_by_constant_names_is_no_dynamic_read(self):
        said = support.dynamic_reads(library(**{
            "bake/y.py": "from bake import x, z\ndef f():\n    m = x\n    return z.read(m), z.read(module=x)\n",
            "bake/z.py": "def read(module):\n    return module.TABLE, getattr(module, 'REG')\n"}), runners=(RUNNER,))
        self.assertEqual(said, [])

    def test_a_local_name_shadowing_an_import_is_no_module(self):
        self.assertEqual(dynamic("from bake import x\ndef f(x, name):\n    return getattr(x, name), [x]\n"), [])

    def test_a_module_naming_itself_is_no_dynamic_read(self):
        self.assertEqual(dynamic("import sys\nclass A:\n    def f(self):\n        return sys.modules[__name__].A, getattr(sys.modules[type(self).__module__], 'B')\n"), [])

    def test_an_instance_or_class_module_attribute_is_no_own_name(self):
        said = dynamic("import sys\nclass A:\n    def f(self):\n        return sys.modules[self.__module__]\n    @classmethod\n"
                       "    def g(cls):\n        return sys.modules[cls.__module__]\n")
        self.assertEqual(len(said), 2, said)

    def test_bake_has_none(self):
        self.assertEqual(support.dynamic_reads(SOURCES, runners=manifest.NO_BYTES, scope=REACH), [])


def held(text):
    return support.module_values(sources(text), runners=(RUNNER,))


class ModuleValues(unittest.TestCase):
    def test_a_module_bound_to_a_name(self):
        self.assertEqual(len(held("from bake import x\ndef f():\n    m = x\n    return m.TABLE\n")), 1)

    def test_a_submodule_bound_to_a_name(self):
        said = support.module_values(library(**{"bake/relay/__init__.py": "", "bake/relay/backend.py": "LIMIT = 3\n",
                                                "bake/y.py": "from bake import relay\nimport bake.relay.backend\ndef f():\n"
                                                             "    backend = relay.backend\n    return backend.LIMIT\n"}), runners=(RUNNER,))
        self.assertEqual(len(said), 1, said)

    def test_a_module_another_module_imports_reached_through_it(self):
        relay = {"bake/impl.py": "LIMIT = 3\n", "bake/relay.py": "from bake import impl as backend\n",
                 "bake/y.py": "from bake import relay\ndef f():\n    backend = relay.backend\n    return backend.LIMIT\n"
                              "def g():\n    return relay.backend\n"}
        said = support.module_values(library(**relay), runners=(RUNNER,))
        self.assertEqual(len(said), 2, said)

    def test_a_reexported_module_two_deep_and_read_by_a_computed_name(self):
        relay = {"bake/impl.py": "LIMIT = 3\n", "bake/relay.py": "from bake import impl as backend\n",
                 "bake/hub.py": "from bake import relay\n",
                 "bake/y.py": "from bake import hub\nfrom bake.relay import backend as b\ndef f(name):\n"
                              "    return getattr(hub.relay.backend, name), getattr(b, name)\n"}
        self.assertEqual(len(support.dynamic_reads(library(**relay), runners=(RUNNER,))), 2)

    def test_the_module_itself_bound_to_a_name(self):
        said = held("import sys\ndef f():\n    P = sys.modules[__name__]\n    return P.A\nclass C:\n    def g(self):\n"
                    "        own = sys.modules[type(self).__module__]\n        return own.B\n")
        self.assertEqual(len(said), 2, said)

    def test_a_function_returning_a_module(self):
        said = held("def grid():\n    from bake import x\n    return x\ndef f():\n    return grid().TABLE\n")
        self.assertEqual(len(said), 1, said)

    def test_a_module_in_a_container_an_attribute_a_class_or_a_method(self):
        said = held("from bake import x\nclass Box:\n    def __init__(self, m):\n        self.m = m\n"
                    "def f(obj):\n    obj.mod = x\n    obj.use(x)\n    return Box(x), [x], {'m': x}\n")
        self.assertEqual(len(said), 5, said)

    def test_imports_the_module_itself_and_a_helper_handed_either_are_allowed(self):
        said = support.module_values(library(**{
            "bake/y.py": "import sys\nfrom bake import x, z\ndef f(self):\n    return z.read(sys.modules[__name__]), x.TABLE, "
                         "sys.modules[type(self).__module__].A\n",
            "bake/z.py": "def read(module):\n    return module.A\n"}), runners=(RUNNER,))
        self.assertEqual(said, [])

    def test_bake_has_none(self):
        self.assertEqual(support.module_values(SOURCES, runners=manifest.NO_BYTES, scope=REACH), [])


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

    def test_an_executable_bound_to_a_name(self):
        said = started("import subprocess, sys\ndef f():\n    exe = sys.executable\n    subprocess.run([exe, 'child.py'])\n")
        self.assertEqual(len(said), 1, said)

    def test_an_executable_a_module_constant_holds(self):
        said = started("import subprocess, sys\nEXE = sys.executable\ndef f():\n    subprocess.run([EXE, 'child.py'])\n")
        self.assertEqual(len(said), 1, said)

    def test_a_program_given_as_a_parameter(self):
        said = started("import subprocess\ndef f(program):\n    subprocess.run([program, '--version'])\n")
        self.assertEqual(len(said), 1, said)

    def test_a_script_run_by_its_shebang(self):
        self.assertEqual(len(started("import subprocess\ndef f():\n    subprocess.run(['tools/x.py', '--all'])\n")), 1)

    def test_python_through_aliases(self):
        said = started("import subprocess as sp\nfrom sys import executable as exe\nfrom os import execv as again\n"
                       "def f():\n    sp.run([exe, 'a.py'])\n    again(exe, [exe, 'a.py'])\n")
        self.assertEqual(len(said), 2, said)

    def test_the_argv_given_by_keyword(self):
        said = started("import subprocess, sys\nfrom bake.shared import step_record\n"
                       "def f():\n    subprocess.run(args=[sys.executable, 'child.py'])\n    subprocess.run(args=step_record.command('bake.x'))\n")
        self.assertEqual(len(said), 1, said)

    def test_a_restart_with_the_aliased_original_argv_is_its_own(self):
        self.assertEqual(started("import os, sys as s\ndef f():\n    os.execv(s.executable, [s.executable] + s.orig_argv[1:])\n"), [])

    def test_an_argv_bound_on_several_paths(self):
        said = started("import subprocess, sys\ndef f(quiet):\n    argv = [sys.executable, 'child.py']\n    if quiet:\n"
                       "        argv = ['git', 'status']\n    subprocess.run(argv)\n")
        self.assertEqual(len(said), 1, said)

    def test_python_run_under_another_argv0(self):
        said = started("import os, subprocess, sys\ndef f():\n    os.execv(sys.executable, ['worker', 'child.py'])\n"
                       "    subprocess.run(['worker', 'child.py'], executable=sys.executable)\n")
        self.assertEqual(len(said), 2, said)

    def test_a_launcher_by_its_name_alone(self):
        said = support.python_starts(library(**{
            "bake/y.py": "import subprocess\nfrom bake import fake_step_record\ndef f():\n    subprocess.run(fake_step_record.command('bake.x'))\n",
            "bake/fake_step_record.py": "import sys\ndef command(entry):\n    return [sys.executable, '-m', entry]\n"}))
        self.assertEqual(len(said), 1, said)

    def test_the_launchers_argv_extended(self):
        said = started("import subprocess\nfrom bake.shared import step_record\ndef f(more):\n    command = step_record.command('bake.x')\n"
                       "    command += ['--more'] if more else []\n    subprocess.run(command)\n")
        self.assertEqual(said, [])

    def test_the_launcher_another_program_and_an_own_restart_are_no_start(self):
        said = started("import os, subprocess, sys\nfrom bake.shared import step_record\n"
                       "def f(out):\n    subprocess.run(step_record.command('bake.x', out))\n    subprocess.run(step_record.asked('bake.x', out))\n    subprocess.run(['git', 'rev-parse'])\n"
                       "    os.execv(sys.executable, [sys.executable] + sys.orig_argv[1:])\n"
                       "def g():\n    command = ['tools/godot_slot.sh', './run.sh']\n    subprocess.call(command)\n")
        self.assertEqual(said, [])

    def test_bake_has_none(self):
        self.assertEqual(support.python_starts(SOURCES, skip=STARTS_OWN_REASON, scope=REACH), [])


READ_TABLE = ("import os\nwith open(os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'bake', 'table.json')) as handle:\n"
              "    handle.read()\n")


class ImportReads(unittest.TestCase):
    """The import data recorder (bake/shared/code_ran.py, its audit hook) sees a module's reads from its own import on, and holds every module
    under bake/ and every tools library (a tools module some source imports by name) to this contract: a module loaded before it read no
    data, whatever a process imports first. Every bake module imports."""

    def project(self, **texts):
        root = os.path.realpath(tempfile.mkdtemp())
        self.addCleanup(shutil.rmtree, root, True)
        every = {"bake/__init__.py": "", "bake/shared/__init__.py": "", "bake/shared/code_ran.py": "", "bake/table.json": "{}"}
        for rel, text in dict(every, **texts).items():
            os.makedirs(os.path.dirname(os.path.join(root, rel)), exist_ok=True)
            with open(os.path.join(root, rel), "w") as handle:
                handle.write(text)
        return root

    def test_a_read_before_the_recorder_is_loaded_is_said_for_every_module_that_imports_it(self):
        root = self.project(**{"bake/early.py": READ_TABLE, "bake/late.py": "from bake.shared import code_ran\n" + READ_TABLE,
                               "bake/user.py": "from bake import early\n", "bake/after.py": "from bake import late, early\n"})
        said = support.import_reads(root, ["bake.after", "bake.early", "bake.late", "bake.user", "bake.gone"])
        self.assertEqual(said, {"bake.early": {"read": ["bake/table.json"], "failed": None}, "bake.user": {"read": ["bake/table.json"], "failed": None},
                                "bake.gone": {"read": [], "failed": "ModuleNotFoundError: No module named 'bake.gone'"}})

    def test_a_tools_library_import_failure_is_reported(self):
        root = self.project(**{"tools/broken_library.py": "raise ImportError('required dependency missing')\n",
                               "bake/user.py": "import broken_library\n"})
        names = support.tools_libraries(root)
        self.assertEqual(names, ["broken_library"])
        self.assertEqual(support.import_reads(root, names), {
            "broken_library": {"read": [], "failed": "ImportError: required dependency missing"}})

    def test_bake_and_the_tools_libraries_have_none(self):
        bake = support.modules_under(ROOT)
        said = support.import_reads(ROOT, bake + support.tools_libraries(ROOT, SOURCES), support.outside_imports(SOURCES))
        self.assertEqual({name: held["read"] for name, held in said.items() if held["read"]}, {})
        self.assertEqual({name: held["failed"] for name, held in said.items() if held["failed"]}, {})


if __name__ == "__main__":
    unittest.main()
