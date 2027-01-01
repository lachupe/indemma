"""The one code rule (bake/shared/code_ran.py, PERF.91 B1): which code a result ran, recorded at run time, and the contract that no
memo hides code from a record."""
import ast
import importlib
import itertools
import json
import os
import subprocess
import sys
import tempfile
import textwrap
import threading
import unittest
import unittest.mock
import uuid

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)

from bake.shared import code_ran, store  # noqa: E402

SECONDS = itertools.count(1)


def timed(path):
    second = next(SECONDS)
    os.utime(path, (second, second))


def write(path, text):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w") as handle:
        handle.write(textwrap.dedent(text))
    timed(path)
    importlib.invalidate_caches()


class Fixture(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.root = os.path.realpath(self.tmp.name)
        scratch = unittest.mock.patch.dict(os.environ, {"SCRATCH": os.path.join(self.root, "scratch")})
        scratch.start()
        self.addCleanup(scratch.stop)
        self.pkg = "crfix_" + uuid.uuid4().hex[:8]
        base = os.path.join(self.root, self.pkg)
        write(os.path.join(base, "__init__.py"), "")
        write(os.path.join(base, "tables.py"), "TABLE = {'up': 2.0}\n")
        write(os.path.join(base, "steps.py"), "def step(x):\n    return x + 1\n")
        write(os.path.join(base, "surface.py"), "def solve(x):\n    return x * 2\n")
        write(os.path.join(base, "deep.py"), "def deep(x):\n    return x - 1\n")
        write(os.path.join(base, "late.py"), "from . import deep\n\nVALUE = 3\n\n\nclass Late:\n    attr = deep.deep(4)\n")
        write(os.path.join(base, "memo.py"), """\
            from bake.shared import code_ran
            from . import steps


            @code_ran.memo()
            def filled(x):
                return steps.step(x)
            """)
        write(os.path.join(base, "story.py"), """\
            from . import surface
            from .steps import step
            from .tables import TABLE


            def run(x):
                if x < 0:
                    return surface.solve(x)
                return step(x) * TABLE['up']
            """)
        sys.path.insert(0, self.root)
        self.addCleanup(self.drop)
        self.story = __import__(self.pkg + ".story", fromlist=["run"])

    def drop(self):
        sys.path.remove(self.root)
        for name in [n for n in sys.modules if n.startswith(self.pkg)]:
            del sys.modules[name]
        self.tmp.cleanup()

    def path(self, name):
        return os.path.join(self.root, self.pkg, name + ".py")

    def step(self):
        return code_ran.step("fixture", self.root)

    def names(self, record):
        return sorted(os.path.basename(p) for p in record.files)

    def rewrite(self, name, old, new):
        with open(self.path(name)) as handle:
            text = handle.read()
        with open(self.path(name), "w") as handle:
            handle.write(text.replace(old, new))
        timed(self.path(name))


class Record(Fixture):
    def test_restart_skips_parsing_only_for_identical_source(self):
        from bake.shared import manifest
        path = self.path("steps")
        with code_ran.source_cache(self.root):
            recorded = code_ran.sums([path], self.root)
        with unittest.mock.patch.dict(code_ran._FILE_SUMS, {}, clear=True), code_ran.source_cache(self.root):
            with unittest.mock.patch.object(manifest, "source_bytes", side_effect=AssertionError):
                self.assertTrue(code_ran.unchanged(recorded, self.root))
            write(path, '"""Documentation"""\ndef step(x):\n    return x + 1\n')
            self.assertTrue(code_ran.unchanged(recorded, self.root))
            stamp = os.stat(path)
            write(path, '"""Documentation"""\ndef step(x):\n    return x + 2\n')
            os.utime(path, ns=(stamp.st_atime_ns, stamp.st_mtime_ns))
            while os.stat(path).st_ctime_ns == stamp.st_ctime_ns:
                os.utime(path, ns=(stamp.st_atime_ns, stamp.st_mtime_ns))
            self.assertFalse(code_ran.unchanged(recorded, self.root))
        os.unlink(os.path.join(self.root, "source-sums.json"))
        with unittest.mock.patch.dict(code_ran._FILE_SUMS, {}, clear=True), code_ran.source_cache(self.root):
            self.assertFalse(code_ran.unchanged(recorded, self.root))

    def test_equal_functions_in_different_files_keep_both_files_and_their_imports(self):
        for name, value in (("left", 1), ("right", 2)):
            write(self.path(name + "_data"), "VALUE = %d\n" % value)
            write(self.path(name), "from .%s_data import VALUE\n\ndef get():\n    return VALUE\n" % name)
        left = __import__(self.pkg + ".left", fromlist=["get"]).get
        right = __import__(self.pkg + ".right", fromlist=["get"]).get
        self.assertEqual(left.__code__, right.__code__)
        files = {self.path("left"), self.path("right")}
        for get, source in ((left, "left_data"), (right, "right_data")):
            self.assertEqual(code_ran.close(files, self.root, [get.__code__]), files | {self.path(source)})
        with self.step() as record:
            self.assertEqual((left(), right()), (1, 2))
            held = record.code()
        self.assertEqual(self.names(record), ["left.py", "right.py"])
        self.assertEqual(sorted(os.path.basename(path) for path in held), ["left.py", "left_data.py", "right.py", "right_data.py"])
        self.rewrite("right", "return VALUE", "return VALUE + 1")
        self.assertFalse(code_ran.unchanged(held, self.root))

    def test_a_file_saved_between_its_import_and_its_first_run_is_changed_in_the_record(self):
        self.rewrite("steps", "x + 1", "x + 5")
        with self.step() as record:
            self.assertEqual(self.story.run(1), 4.0)
            held = record.code()
        self.assertEqual(held[self.pkg + "/steps.py"], code_ran.CHANGED)
        self.assertNotEqual(held[self.pkg + "/story.py"], code_ran.CHANGED)
        self.assertFalse(code_ran.unchanged(held, self.root))

    def test_a_function_run_inside_the_record_is_held_and_a_module_only_imported_is_not(self):
        with self.step() as record:
            self.story.run(1)
        self.assertEqual(self.names(record), ["steps.py", "story.py"])
        self.assertNotIn("surface.py", self.names(record))

    def test_an_import_inside_a_record_is_import_time_and_counts_nothing_by_itself(self):
        with self.step() as record:
            late = __import__(self.pkg + ".late", fromlist=["VALUE"])
        self.assertEqual(self.names(record), [])
        self.assertEqual(late.VALUE, 3)

    def test_a_set_is_the_same_whichever_record_imported_a_module_first(self):
        write(self.path("uses_late"), "from . import late\n\n\ndef value():\n    return late.Late.attr\n")
        with self.step():
            uses = __import__(self.pkg + ".uses_late", fromlist=["value"])
            self.assertEqual(uses.value(), 3)
            first = code_ran.code()
        with self.step():
            uses.value()
            again = code_ran.code()
        self.assertEqual(first, again)
        self.assertEqual(sorted(first), [self.pkg + "/deep.py", self.pkg + "/late.py", self.pkg + "/uses_late.py"])

    def built(self, holder):
        write(self.path("part"), "def part():\n    return 1\n")
        write(self.path("build"), "from .part import part\n\n\ndef build_table():\n    return {'a': part() + 1}\n")
        write(self.path("holder"), holder)
        write(self.path("reader"), "from . import holder\n\n\ndef read():\n    return %s\n" % (
            "holder.Holder.TABLE['a']" if "class" in holder else "holder.TABLE['a']"))

    def check_built(self, holder):
        self.built(holder)
        with self.step():
            reader = __import__(self.pkg + ".reader", fromlist=["read"])
            self.assertEqual(reader.read(), 2)
            first = code_ran.code()
        with self.step():
            reader.read()
            again = code_ran.code()
        self.assertEqual(first, again)
        for name in ("build", "part", "holder", "reader"):
            self.assertIn(self.pkg + "/%s.py" % name, first, name)
        self.rewrite("part", "return 1", "return 5")
        self.assertFalse(code_ran.unchanged(again, self.root))

    def test_a_value_a_module_body_builds_counts_the_code_that_built_it_in_every_record(self):
        self.check_built("from .build import build_table\n\nTABLE = build_table()\n")

    def test_a_value_a_class_body_builds_counts_the_code_that_built_it_in_every_record(self):
        self.check_built("from .build import build_table\n\n\nclass Holder:\n    TABLE = build_table()\n")

    def test_a_name_read_by_a_function_that_did_not_run_counts_nothing(self):
        write(self.path("two"), "from .tables import TABLE\n\n\ndef used():\n    return 1\n\n\ndef unused():\n    return TABLE['up']\n")
        two = __import__(self.pkg + ".two", fromlist=["used"])
        with self.step():
            two.used()
            held = code_ran.code()
        self.assertEqual(sorted(held), [self.pkg + "/two.py"])

    def test_a_modules_main_guard_is_no_import_time(self):
        write(self.path("entry"), "from .tables import TABLE\n\n\ndef used():\n    return 1\n\n\ndef main():\n    return TABLE['up']\n\n\n"
              "if __name__ == \"__main__\":\n    main()\n")
        entry = __import__(self.pkg + ".entry", fromlist=["used"])
        with self.step():
            entry.used()
            held = code_ran.code()
        self.assertEqual(sorted(held), [self.pkg + "/entry.py"])

    def test_a_main_guards_else_is_import_time(self):
        write(self.path("guarded"), "from .tables import TABLE\n\n\ndef used():\n    return SCALE\n\n\n"
              "if __name__ == \"__main__\":\n    pass\nelse:\n    SCALE = TABLE['up']\n")
        guarded = __import__(self.pkg + ".guarded", fromlist=["used"])
        with self.step():
            guarded.used()
            held = code_ran.code()
        self.assertEqual(sorted(held), [self.pkg + "/guarded.py", self.pkg + "/tables.py"])

    def test_a_local_import_of_a_function_that_did_not_run_does_not_hide_the_one_that_ran(self):
        write(self.path("a_vals"), "LIMIT = 1\n")
        write(self.path("b_vals"), "LIMIT = 2\n")
        write(self.path("local"), "def used():\n    from .a_vals import LIMIT\n    return LIMIT\n\n\n"
              "def idle():\n    from .b_vals import LIMIT\n    return LIMIT\n")
        __import__(self.pkg + ".b_vals")
        local = __import__(self.pkg + ".local", fromlist=["used"])
        with self.step():
            self.assertEqual(local.used(), 1)
            held = code_ran.code()
        self.assertEqual(sorted(held), [self.pkg + "/a_vals.py", self.pkg + "/local.py"])
        self.rewrite("a_vals", "LIMIT = 1", "LIMIT = 11")
        self.assertFalse(code_ran.unchanged(held, self.root))

    def test_a_function_called_through_a_re_export_holds_every_module_that_selects_it(self):
        write(self.path("impl"), "def f():\n    return 1\n")
        write(self.path("other_impl"), "def f():\n    return 2\n")
        write(self.path("relay"), "from .impl import f\n")
        write(self.path("caller"), "from .relay import f\n\n\ndef run():\n    return f()\n")
        __import__(self.pkg + ".other_impl")
        caller = __import__(self.pkg + ".caller", fromlist=["run"])
        with self.step():
            self.assertEqual(caller.run(), 1)
            held = code_ran.code()
        self.assertEqual(sorted(held), [self.pkg + "/caller.py", self.pkg + "/impl.py", self.pkg + "/relay.py"])
        self.rewrite("relay", "from .impl import f", "from .other_impl import f")
        self.assertFalse(code_ran.unchanged(held, self.root))

    def test_a_module_a_relay_re_exports_holds_the_relay(self):
        write(self.path("implementation"), "def f():\n    return 1\n")
        write(self.path("relay"), "from . import implementation as backend\n")
        write(self.path("via"), "from . import relay\n\n\ndef run():\n    return relay.backend.f()\n")
        via = __import__(self.pkg + ".via", fromlist=["run"])
        with self.step():
            self.assertEqual(via.run(), 1)
            held = code_ran.code()
        self.assertIn(self.pkg + "/relay.py", held)
        self.assertIn(self.pkg + "/implementation.py", held)
        self.assertNotIn(self.pkg + "/__init__.py", held)
        write(self.path("split"), "from . import relay\n\n\ndef run():\n    backend = relay.backend\n    return backend.f()\n")
        split = __import__(self.pkg + ".split", fromlist=["run"])
        with self.step():
            self.assertEqual(split.run(), 1)
            held = code_ran.code()
        self.assertIn(self.pkg + "/relay.py", held)
        self.assertNotIn(self.pkg + "/__init__.py", held)

    def contract_reports(self, reader):
        sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
        import import_contracts_support as support
        texts = {"bake/__init__.py": "", "bake/impl_vals.py": "LIMIT = 3\n", "bake/reader.py": reader}
        return support.module_values(support.sources_of(texts))

    def test_a_constant_read_through_a_module_alias_is_reported_by_the_import_contracts(self):
        """`backend = impl_vals; backend.LIMIT`: a module held in a local name, which the record cannot follow; rule (d) of the import
        contracts (tests/test_bake_import_contracts.py) reports the form, so the bake holds none."""
        said = self.contract_reports("from bake import impl_vals\n\n\ndef run():\n    backend = impl_vals\n    return backend.LIMIT\n")
        self.assertEqual(len(said), 1, said)

    def test_a_constant_read_through_a_module_returning_helper_is_reported_by_the_import_contracts(self):
        """`_backend().LIMIT`: a module returned by a function, which the record cannot follow; rule (d) reports the form."""
        said = self.contract_reports("from bake import impl_vals\n\n\ndef _backend():\n    return impl_vals\n\n\n"
                                     "def run():\n    return _backend().LIMIT\n")
        self.assertEqual(len(said), 1, said)

    def test_a_literal_getattr_or_hasattr_reads_the_value_as_the_dotted_name_does(self):
        for name, body in (("by_getattr", "return getattr(tables, 'TABLE')['up']"), ("by_hasattr", "return hasattr(tables, 'TABLE')")):
            write(self.path(name), "from . import tables\n\n\ndef read():\n    %s\n" % body)
            read = __import__(self.pkg + "." + name, fromlist=["read"]).read
            with self.step():
                read()
                held = code_ran.code()
            self.assertIn(self.pkg + "/tables.py", held, name)
            with open(self.path("tables")) as handle:
                was = handle.read()
            self.rewrite("tables", "2.0", "3.0")
            self.assertFalse(code_ran.unchanged(held, self.root), name)
            write(self.path("tables"), was)

    def test_a_module_a_ran_function_names_counts_however_it_is_used(self):
        write(self.path("helper"), "def read(module):\n    return module.TABLE['up']\n")
        forms = (("missing_getattr", "from . import tables\n\n\ndef read():\n    return getattr(tables, 'NOPE', 0)\n"),
                 ("missing_hasattr", "from . import tables\n\n\ndef read():\n    return hasattr(tables, 'NOPE')\n"),
                 ("aliased_getattr", "from builtins import getattr as get\nfrom . import tables\n\n\ndef read():\n    return get(tables, 'TABLE')\n"),
                 ("handed", "from . import helper, tables\n\n\ndef read():\n    return helper.read(tables)\n"))
        for name, text in forms:
            write(self.path(name), text)
            read = __import__(self.pkg + "." + name, fromlist=["read"]).read
            with self.step():
                read()
                held = code_ran.code()
            self.assertIn(self.pkg + "/tables.py", held, name)
            with open(self.path("tables")) as handle:
                was = handle.read()
            self.rewrite("tables", "2.0", "3.0")
            self.assertFalse(code_ran.unchanged(held, self.root), name)
            write(self.path("tables"), was)

    def test_a_module_handed_on_brings_the_modules_it_re_exports_from(self):
        write(self.path("helper"), "def read(module):\n    return module.TABLE['up']\n")
        write(self.path("relay_table"), "from .tables import TABLE\n")
        write(self.path("hands"), "from . import helper, relay_table\n\n\ndef read():\n    return helper.read(relay_table)\n")
        read = __import__(self.pkg + ".hands", fromlist=["read"]).read
        with self.step():
            self.assertEqual(read(), 2.0)
            held = code_ran.code()
        self.assertIn(self.pkg + "/tables.py", held)
        self.rewrite("tables", "2.0", "3.0")
        self.assertFalse(code_ran.unchanged(held, self.root))

    def test_an_import_of_a_name_declared_global_binds_in_the_module(self):
        write(self.path("late_global"), "tables = None\n\n\ndef initialize():\n    global tables\n    from . import tables\n\n\n"
              "def read():\n    return tables.TABLE['up']\n")
        late = __import__(self.pkg + ".late_global", fromlist=["read"])
        late.initialize()
        with self.step():
            self.assertEqual(late.read(), 2.0)
            held = code_ran.code()
        self.assertIn(self.pkg + "/tables.py", held)

    def test_a_lazy_import_that_did_not_run_counts_not_its_package(self):
        write(self.path("lazy_pkg"), "def run(flag):\n    if flag:\n        from . import never\n        return never.VALUE\n    return 0\n")
        lazy = __import__(self.pkg + ".lazy_pkg", fromlist=["run"])
        with self.step():
            lazy.run(False)
            held = code_ran.code()
        self.assertEqual(sorted(held), [self.pkg + "/lazy_pkg.py"])

    def test_land_faces_reach_the_geometry_without_the_dry_layout_producer(self):
        from bake.edge_land import transform_edge_land
        from bake.layout_py import land_input
        with unittest.mock.patch.object(land_input, "of_step", side_effect=LookupError("reached the land reader")):
            with code_ran.step("consumer"):
                with self.assertRaisesRegex(LookupError, "reached the land reader"):
                    transform_edge_land.faces_of(["face"], "map", None, {}, {}, {})
                used = code_ran.code()
        self.assertIn("bake/layout_rooms/solve.py", used)
        self.assertNotIn("bake/layout_rooms/transform_layout_rooms.py", used)

    def test_a_piece_reader_records_the_contract_without_the_producer(self):
        from bake.layout_rooms import stair_pieces
        from bake.people import people_pieces
        reader = unittest.mock.Mock()
        reader.step.return_value = {"code": "current"}
        reader.all.return_value = {}
        reader.field.return_value = {"mm:1": 1}
        with code_ran.step("consumer"):
            people_pieces.rows_of(reader)
            stair_pieces.ids_of(reader)
            used = code_ran.code()
        self.assertIn("bake/people/people_pieces.py", used)
        self.assertIn("bake/layout_rooms/kinds.py", used)
        self.assertNotIn("bake/layout_rooms/transform_layout_rooms.py", used)
        self.assertNotIn("bake/people/transform_people.py", used)
        self.assertNotIn("bake/inputs/ingest.py", used)

    def test_the_dispatcher_does_not_hide_the_calculation(self):
        from bake.inputs import transform
        from types import SimpleNamespace
        self.assertIn(os.path.realpath(transform.__file__), code_ran.runner_files())
        with self.step():
            transform.compute(SimpleNamespace(compute=lambda calls, tx, got: self.story.run(1)), {1}, None, None)
            used = code_ran.code()
        self.assertIn(self.pkg + "/story.py", used)
        self.assertIn(self.pkg + "/steps.py", used)
        self.assertNotIn("bake/inputs/transform.py", used)

    def test_the_runner_and_the_code_it_calls_count_in_no_set(self):
        write(self.path("machine"), "from . import steps\n\n\ndef serve(x):\n    return steps.step(x)\n")
        machine = __import__(self.pkg + ".machine", fromlist=["serve"])
        with unittest.mock.patch.object(code_ran, "_RUNNER", [frozenset({self.path("machine")})]):
            with self.step():
                machine.serve(1)
                served = code_ran.code()
            with self.step():
                machine.serve(1)
                self.story.run(1)
                ran = code_ran.code()
        self.assertEqual(served, {})
        self.assertEqual(sorted(ran), [self.pkg + "/steps.py", self.pkg + "/story.py", self.pkg + "/surface.py", self.pkg + "/tables.py"])

    def test_a_function_the_runner_calls_first_and_the_step_calls_later_still_counts(self):
        write(self.path("outer"), "from . import deep\n\n\ndef outer(x):\n    return deep.deep(x)\n")
        write(self.path("machine"), "from . import outer\n\n\ndef serve(x):\n    return outer.outer(x)\n\n\ndef both(x, it):\n    outer.outer(x)\n    return next(it)\n")
        machine = __import__(self.pkg + ".machine", fromlist=["serve"])
        outer = __import__(self.pkg + ".outer", fromlist=["outer"])
        with unittest.mock.patch.object(code_ran, "_RUNNER", [frozenset({self.path("machine")})]):
            with self.step():
                for _ in range(3):
                    machine.serve(1)
                served = code_ran.code()
                outer.outer(1)
                machine.serve(1)
                ran = code_ran.code()
        self.assertEqual(served, {})
        self.assertEqual(sorted(ran), [self.pkg + "/deep.py", self.pkg + "/outer.py"])

    def test_a_function_a_failing_runner_call_ran_first_and_the_step_calls_later_still_counts(self):
        write(self.path("outer"), "from . import deep\n\n\ndef outer(x):\n    return deep.deep(x)\n")
        write(self.path("machine"), "from . import outer\n\n\ndef fail(x):\n    outer.outer(x)\n    raise ValueError(x)\n")
        machine = __import__(self.pkg + ".machine", fromlist=["fail"])
        outer = __import__(self.pkg + ".outer", fromlist=["outer"])
        with unittest.mock.patch.object(code_ran, "_RUNNER", [frozenset({self.path("machine")})]):
            with self.step():
                with self.assertRaises(ValueError):
                    machine.fail(1)
                outer.outer(1)
                ran = code_ran.code()
        self.assertEqual(sorted(ran), [self.pkg + "/deep.py", self.pkg + "/outer.py"])

    def test_a_function_an_import_runs_first_and_the_step_calls_later_still_counts(self):
        deep = __import__(self.pkg + ".deep", fromlist=["deep"])
        with self.step():
            __import__(self.pkg + ".late", fromlist=["VALUE"])
            imported = code_ran.code()
            deep.deep(1)
            ran = code_ran.code()
        self.assertEqual(imported, {})
        self.assertEqual(sorted(ran), [self.pkg + "/deep.py"])

    def test_a_generator_holding_a_record_resumed_under_the_runner_counts_what_it_calls(self):
        write(self.path("outer"), "from . import deep\n\n\ndef outer(x):\n    return deep.deep(x)\n")
        write(self.path("machine"), "from . import outer\n\n\ndef both(x, it):\n    outer.outer(x)\n    return next(it)\n")
        write(self.path("held"), """\
            from bake.shared import code_ran
            from . import outer


            def held(root):
                with code_ran.step("held", root) as run:
                    yield run
                    yield outer.outer(1)
            """)
        machine = __import__(self.pkg + ".machine", fromlist=["both"])
        held = __import__(self.pkg + ".held", fromlist=["held"])
        with unittest.mock.patch.object(code_ran, "_RUNNER", [frozenset({self.path("machine")})]):
            records = held.held(self.root)
            record = next(records)
            machine.both(1, records)
            files = self.names(record)
            records.close()
        self.assertEqual(files, ["deep.py", "held.py", "outer.py"])

    def test_restart_events_lets_a_second_record_see_code_the_first_ran(self):
        with self.step() as first:
            self.story.run(1)
        with self.step() as second:
            self.story.run(1)
        self.assertEqual(self.names(first), self.names(second))
        self.assertEqual(len(second.files), 2)

    def test_a_span_inside_a_record_joins_every_outer_one(self):
        with self.step() as outer:
            with code_ran.span("pass", self.root) as inner:
                self.story.run(1)
        self.assertEqual(self.names(inner), ["steps.py", "story.py"])
        self.assertEqual(self.names(outer), self.names(inner))

    def test_an_inner_steps_files_stay_out_of_the_outer_steps_set(self):
        surface = __import__(self.pkg + ".surface", fromlist=["solve"])
        with self.step() as outer:
            self.story.run(1)
            with self.step() as inner:
                surface.solve(1)
        self.assertEqual(self.names(inner), ["surface.py"])
        self.assertEqual(self.names(outer), ["steps.py", "story.py"])

    def test_a_non_step_record_outside_a_step_still_takes_the_inner_steps_files(self):
        surface = __import__(self.pkg + ".surface", fromlist=["solve"])
        with code_ran.span("process", self.root) as process:
            with self.step() as outer:
                with self.step() as inner:
                    surface.solve(1)
        self.assertEqual(self.names(process), ["surface.py"])
        self.assertEqual(self.names(inner), ["surface.py"])
        self.assertEqual(self.names(outer), [])

    def test_a_cache_hit_inside_an_inner_step_stays_out_of_the_outer_step(self):
        with self.step() as outer:
            with self.step() as inner:
                code_ran.saw([self.path("steps")])
        self.assertEqual(self.names(inner), ["steps.py"])
        self.assertEqual(self.names(outer), [])

    def test_a_forked_worker_in_an_inner_step_hands_nothing_to_the_outer_step(self):
        surface = __import__(self.pkg + ".surface", fromlist=["solve"])
        with self.step() as outer:
            with self.step() as inner:
                child = os.fork()
                if child == 0:
                    try:
                        surface.solve(1)
                    finally:
                        os._exit(0)
                os.waitpid(child, 0)
                code_ran.code()
        self.assertEqual(self.names(inner), ["surface.py"])
        self.assertEqual(self.names(outer), [])

    def test_a_forked_workers_code_reaches_its_parents_record(self):
        surface = __import__(self.pkg + ".surface", fromlist=["solve"])
        with self.step() as record:
            self.story.run(1)
            child = os.fork()
            if child == 0:
                try:
                    surface.solve(1)
                finally:
                    os._exit(0)
            os.waitpid(child, 0)
            held = code_ran.code()
        self.assertEqual(self.names(record), ["steps.py", "story.py", "surface.py"])
        self.assertEqual(sorted(held), [self.pkg + "/steps.py", self.pkg + "/story.py", self.pkg + "/surface.py", self.pkg + "/tables.py"])

    def test_a_workers_own_set_is_closed_in_the_worker(self):
        with self.step() as record:
            child = os.fork()
            if child == 0:
                try:
                    self.story.run(1)
                    code_ran.settle()
                finally:
                    os._exit(0)
            os.waitpid(child, 0)
            held = code_ran.code()
        self.assertIn(self.path("steps"), record.files)
        self.assertIn(self.pkg + "/tables.py", held)

    def test_a_memo_hit_hands_over_its_fills_code(self):
        memo = __import__(self.pkg + ".memo", fromlist=["filled"])
        with self.step() as first:
            self.assertEqual(memo.filled(1), 2)
        self.assertIn("steps.py", self.names(first))
        with self.step() as second:
            self.assertEqual(memo.filled(1), 2)
        self.assertEqual(self.names(second), self.names(first))

    def test_a_memo_hit_hands_over_its_fill_not_the_callers_of_its_first_fill(self):
        memo = __import__(self.pkg + ".memo", fromlist=["filled"])
        write(self.path("first_caller"), "def call(memo):\n    return memo.filled(1)\n")
        first_caller = __import__(self.pkg + ".first_caller", fromlist=["call"])
        with self.step():
            first_caller.call(memo)
        with self.step():
            memo.filled(1)
            held = code_ran.code()
        self.assertEqual(sorted(held), [self.pkg + "/memo.py", self.pkg + "/steps.py"])

    def test_a_memo_hit_hands_on_what_its_fill_did_not_find_and_the_folders_it_listed(self):
        from bake.shared import reads, surface_resume
        write(os.path.join(self.root, self.pkg, "look.py"), """\
            import os
            from bake.shared import code_ran


            @code_ran.memo()
            def there(path):
                return os.path.exists(path)


            @code_ran.memo()
            def read(path):
                try:
                    with open(path) as handle:
                        return handle.read()
                except OSError:
                    return None


            @code_ran.memo()
            def listed(path):
                return sorted(os.listdir(path))
            """)
        look = __import__(self.pkg + ".look", fromlist=["there"])
        folder = os.path.join(self.root, "folder")
        os.mkdir(folder)
        asked, opened, new = (os.path.join(folder, name) for name in ("asked", "opened", "new"))
        calls = ((look.there, asked, asked), (look.read, opened, opened), (look.listed, folder, new))
        made = []
        for memo, argument, appears in calls:
            memo(argument)
            with surface_resume.making("fixture", callers=False) as (recording, _record):
                memo(argument)
            made.append((memo.__name__, recording.fingerprint(), appears))
        for name, fingerprint, appears in made:
            with self.subTest(name):
                self.assertTrue(reads.unchanged(fingerprint))
                with open(appears, "w") as handle:
                    handle.write("x")
                self.assertFalse(reads.unchanged(fingerprint))
                os.remove(appears)

    def test_a_memo_hit_in_a_forked_worker_reaches_the_parent(self):
        memo = __import__(self.pkg + ".memo", fromlist=["filled"])
        with self.step():
            memo.filled(1)
        with self.step() as record:
            child = os.fork()
            if child == 0:
                try:
                    memo.filled(1)
                finally:
                    os._exit(0)
            os.waitpid(child, 0)
            code_ran.code()
        self.assertIn("steps.py", self.names(record))

    def test_a_module_level_constant_used_counts(self):
        write(os.path.join(self.root, self.pkg, "uses.py"), "from .tables import TABLE\n\n\ndef rate():\n    return TABLE['up']\n")
        uses = __import__(self.pkg + ".uses", fromlist=["rate"])
        with self.step() as record:
            uses.rate()
            held = code_ran.code()
        self.assertEqual(self.names(record), ["uses.py"])
        self.assertIn(self.pkg + "/tables.py", held)

    def test_a_class_read_only_for_its_values_holds_its_module(self):
        write(self.path("kinds"), "import dataclasses\n\n\n@dataclasses.dataclass\nclass Limits:\n    top: int = 5\n")
        write(self.path("reads"), "from . import kinds\n\n\ndef top():\n    return kinds.Limits().top\n")
        reads = __import__(self.pkg + ".reads", fromlist=["top"])
        with self.step():
            reads.top()
            held = code_ran.code()
        self.assertIn(self.pkg + "/kinds.py", held)
        self.rewrite("kinds", "top: int = 5", "top: int = 6")
        self.assertFalse(code_ran.unchanged(held, self.root))

    def test_a_value_a_module_re_exports_holds_the_module_that_made_it(self):
        write(self.path("relay"), "from .tables import TABLE\n")
        write(self.path("reader"), "from . import relay\n\n\ndef rate():\n    return relay.TABLE['up']\n")
        reader = __import__(self.pkg + ".reader", fromlist=["rate"])
        with self.step():
            reader.rate()
            held = code_ran.code()
        self.assertIn(self.pkg + "/tables.py", held)
        self.rewrite("tables", "2.0", "3.0")
        self.assertFalse(code_ran.unchanged(held, self.root))

    def test_a_function_a_module_level_makers_call_runs_at_import_holds_what_it_calls(self):
        write(self.path("fourth"), "def deep():\n    return {'up': 1}\n")
        write(self.path("third"), "from . import fourth\n\n\ndef inner():\n    return fourth.deep()\n\n\ndef make():\n    return inner()\n")
        write(self.path("user"), "from . import third\n\nBUILT = third.make()\n")
        write(self.path("consumer"), "from . import user\n\n\ndef rate():\n    return user.BUILT['up']\n")
        consumer = __import__(self.pkg + ".consumer", fromlist=["rate"])
        with self.step():
            consumer.rate()
            held = code_ran.code()
        self.assertIn(self.pkg + "/fourth.py", held)
        self.rewrite("fourth", "'up': 1", "'up': 2")
        self.assertFalse(code_ran.unchanged(held, self.root))

    def test_a_close_kept_from_before_an_import_sees_the_new_module(self):
        write(self.path("lazy"), "def rate():\n    from . import later\n    return later.TABLE['up']\n")
        write(self.path("later"), "TABLE = {'up': 1.0}\n")
        lazy = __import__(self.pkg + ".lazy", fromlist=["rate"])
        ran = [lazy.rate.__code__]
        first = code_ran.close([self.path("lazy")], self.root, ran)
        self.assertEqual(first, set(code_ran._close([self.path("lazy")], self.root, ran)))
        self.assertNotIn(self.path("later"), first)
        del sys.modules[self.pkg + ".surface"]
        __import__(self.pkg + ".later")
        again = code_ran.close([self.path("lazy")], self.root, ran)
        self.assertEqual(again, set(code_ran._close([self.path("lazy")], self.root, ran)))
        self.assertIn(self.path("later"), again)

    def test_a_kernel_is_code_by_its_source(self):
        source = os.path.join(self.root, "kernel.c")
        write(source, "int one(void) { return 1; }\n")
        with self.step() as record:
            code_ran.kernel(source)
            held = code_ran.code()
        self.assertEqual(sorted(held), ["kernel.c"])

    def test_a_result_read_back_hands_its_files(self):
        with self.step() as record:
            code_ran.saw([self.path("surface")])
        self.assertEqual(self.names(record), ["surface.py"])
        self.assertIsNone(code_ran.files_now())

    def test_the_outer_step_sees_code_an_inner_step_ran_first(self):
        surface = __import__(self.pkg + ".surface", fromlist=["solve"])
        with self.step() as outer:
            with self.step() as inner:
                surface.solve(1)
            surface.solve(2)
        self.assertEqual(self.names(inner), ["surface.py"])
        self.assertEqual(self.names(outer), ["surface.py"])

    def test_an_explicit_calculation_keeps_its_rules_and_constants_but_not_its_launcher(self):
        write(self.path("launch"), "def go(calculation, root):\n    return calculation(root, 2)\n")
        write(self.path("calculate"), """\
            from bake.shared import code_ran
            from .steps import step
            from .tables import TABLE


            def compute(root, number):
                with code_ran.step("blocks", root, calculation=__file__) as run:
                    step(number + TABLE["up"])
                return run
            """)
        compute = __import__(self.pkg + ".calculate", fromlist=["compute"]).compute
        go = __import__(self.pkg + ".launch", fromlist=["go"]).go
        with code_ran.span("release", self.root) as release:
            run = go(compute, self.root)
        self.assertEqual(sorted(os.path.basename(f) for f in run.code()), ["calculate.py", "steps.py", "tables.py"])
        self.assertIn("launch.py", self.names(release))
        held = run.code()
        self.rewrite("launch", "root, 2", "root, 3")
        self.assertEqual(code_ran.changed_files(held, self.root), [])
        for name, old, new in (("calculate", "number +", "number -"), ("steps", "+ 1", "+ 2"), ("tables", "2.0", "3.0")):
            with self.subTest(name=name):
                self.rewrite(name, old, new)
                self.assertIn(self.pkg + "/" + name + ".py", code_ran.changed_files(held, self.root))

    def test_an_unknown_calculation_cannot_silently_hide_the_callers(self):
        with self.assertRaises(ValueError):
            with code_ran.step("absent", self.root, calculation=self.path("absent")):
                pass

    def test_the_functions_on_the_stack_when_a_record_begins_are_held(self):
        write(self.path("inline"), """\
            from bake.shared import code_ran


            def inline(root):
                with code_ran.step("inline", root) as run:
                    x = 1
                return run
            """)
        inline = __import__(self.pkg + ".inline", fromlist=["inline"])
        self.assertEqual(self.names(inline.inline(self.root)), ["inline.py"])

    def test_a_generator_begun_before_the_record_and_resumed_inside_it_is_held(self):
        write(self.path("gen"), "def numbers():\n    yield 1\n    yield 2\n")
        gen = __import__(self.pkg + ".gen", fromlist=["numbers"])
        numbers = gen.numbers()
        next(numbers)
        with self.step() as record:
            next(numbers)
        self.assertEqual(self.names(record), ["gen.py"])


class Sums(Fixture):
    def held(self):
        with self.step():
            self.story.run(1)
            return code_ran.code()

    def test_a_comment_edit_keeps_the_sum_and_a_body_edit_changes_it(self):
        held = self.held()
        self.rewrite("steps", "def step(x):\n", "def step(x):\n    # said otherwise\n")
        self.assertTrue(code_ran.unchanged(held, self.root))
        self.rewrite("steps", "return x + 1", "return x + 2")
        self.assertFalse(code_ran.unchanged(held, self.root))

    def test_a_docstring_edit_keeps_the_sum(self):
        held = self.held()
        self.rewrite("steps", "def step(x):\n", 'def step(x):\n    """Said."""\n')
        self.assertTrue(code_ran.unchanged(held, self.root))

    def test_a_gone_file_counts_as_changed(self):
        held = self.held()
        os.remove(self.path("steps"))
        self.assertFalse(code_ran.unchanged(held, self.root))

    def test_a_file_edited_while_the_record_runs_keeps_no_sum_of_the_new_text(self):
        with self.step() as record:
            self.story.run(1)
            self.rewrite("steps", "return x + 1", "return x + 3")
            held = code_ran.code()
        self.assertTrue(record.files)
        self.assertFalse(code_ran.unchanged(held, self.root))


class Sets(Fixture):
    def test_a_code_set_is_kept_once_by_its_hash_and_read_back(self):
        with self.step():
            self.story.run(1)
            held = code_ran.code()
        with tempfile.TemporaryDirectory() as folder:
            db = store.Store(os.path.join(folder, "store.db"))
            with db.tx() as tx:
                key = code_ran.keep(tx, "paint", held)
                again = code_ran.keep(tx, "paint", held)
            self.assertEqual(key, again)
            self.assertEqual(code_ran.set_key(held), key)
            with db.tx() as tx:
                self.assertEqual(code_ran.load(tx, "paint", key), held)
                self.assertEqual(tx.keys("paint.code"), [key])
            db.close()


BARE = {"lru_cache", "cache"}
CONTAINERS = ("Dict", "List", "Set")
MUTATORS = {"setdefault", "append", "update", "add", "extend", "clear", "pop", "popitem", "insert", "remove", "discard"}
STATE_NOT_MEMOS = {
    ("bake/land/arda_cache.py", "_MEMORY"): "the Arda cache's pickled entries, each with the code set of its making, checked on a hit (arda_cache._fetch)",
    ("bake/room_rules/room_facts/reads.py", "_STACK"): "the stack of the room whose facts are read",
    ("bake/surface/cover_field.py", "SOLVING"): "the window handed to the tile jobs",
    ("bake/side_pieces/side_kits.py", "LOOKS"): "the look rows of one run",
    ("bake/side_pieces/side_kits.py", "TABLE"): "the kit table of the edge file in hand",
    ("bake/layout_py/map_layout.py", "WATER_TERRAIN"): "the names of the water terrains; the module's body reads the same table at import, so every record holds it",
    ("bake/floor_pictures/produce.py", "_PICTURES"): "the drawer of the floor pictures; filled only in a worker forked for step 8u, so its record holds all it read",
    ("bake/side_pieces/side_kits.py", "_BOXES"): "the boxes this run read, for side_keys.Memo.finish(); no reader answers from it",
    ("bake/side_pieces/side_kits.py", "_SHORT"): "the shortfalls this run read, for side_keys.Memo.finish(); no reader answers from it",
    ("bake/planes/building_size.py", "BOUNDS"): "the sizes this run read, for side_keys.Memo.finish(); no reader answers from it",
    ("bake/side_pieces/side_pieces.py", "PLACES"): "the places of the world in hand (side_fallen fills it)",
}


def folder_modules():
    with open(os.path.join(ROOT, "bake", "folders.json"), encoding="utf-8") as handle:
        doc = json.load(handle)
    held = {m for step in doc["steps"].values() for m in step["modules"]}
    held.update(m for library in doc["libraries"] if library["name"] != "shared" for m in library["modules"])
    return held


def module_of(path):
    rel = os.path.relpath(path, ROOT)[:-3].replace(os.sep, ".")
    return rel[:-len(".__init__")] if rel.endswith(".__init__") else rel


def bake_files():
    for folder, dirs, files in os.walk(os.path.join(ROOT, "bake")):
        dirs[:] = [d for d in dirs if d != "__pycache__"]
        for name in sorted(files):
            if name.endswith(".py"):
                yield os.path.join(folder, name)


def memo_sites(path):
    with open(path, encoding="utf-8") as handle:
        tree = ast.parse(handle.read(), path)
    found = []
    named = {}
    unset = {}
    for node in tree.body:
        if isinstance(node, (ast.Assign, ast.AnnAssign)):
            target = node.targets[0] if isinstance(node, ast.Assign) else node.target
            value = node.value
            empty = isinstance(value, (ast.Dict, ast.List, ast.Set)) and not (getattr(value, "keys", None) or getattr(value, "elts", None))
            empty = empty or (isinstance(value, ast.Call) and getattr(value.func, "id", "") in ("dict", "list", "set") and not value.args)
            if isinstance(target, ast.Name) and empty:
                named[target.id] = node.lineno
            if isinstance(target, ast.Name) and isinstance(value, ast.Constant) and value.value is None:
                unset[target.id] = node.lineno
    for function in ast.walk(tree):
        if isinstance(function, (ast.FunctionDef, ast.AsyncFunctionDef)):
            for decorator in function.decorator_list:
                call = decorator.func if isinstance(decorator, ast.Call) else decorator
                name = call.attr if isinstance(call, ast.Attribute) else getattr(call, "id", "")
                if name in BARE:
                    found.append((function.lineno, function.name + " is decorated by " + name))
            for node in ast.walk(function):
                held = None
                if isinstance(node, ast.Subscript) and isinstance(node.ctx, ast.Store) and isinstance(node.value, ast.Name):
                    held = node.value.id
                elif isinstance(node, ast.Call) and isinstance(node.func, ast.Attribute) and node.func.attr in MUTATORS \
                        and isinstance(node.func.value, ast.Name):
                    held = node.func.value.id
                elif isinstance(node, ast.Global):
                    for global_name in node.names:
                        if global_name in named or global_name in unset:
                            found.append(({**unset, **named}[global_name], global_name))
                if held in named:
                    found.append((named[held], held))
                if isinstance(node, ast.Call):
                    for given in [*node.args, *(keyword.value for keyword in node.keywords)]:
                        if isinstance(given, ast.Name) and given.id in named:
                            found.append((named[given.id], given.id))
    return sorted(set(found))


class Memos(unittest.TestCase):
    def found_in(self, source):
        with tempfile.TemporaryDirectory() as folder:
            path = os.path.join(folder, "held.py")
            write(path, source)
            return [what for _, what in memo_sites(path)]

    def test_a_value_kept_in_a_global_that_starts_as_none_is_a_memo(self):
        self.assertEqual(self.found_in("""\
            KEPT = None
            TYPED: list | None = None
            FIXED = None


            def kept():
                global KEPT, TYPED
                if KEPT is None:
                    KEPT, TYPED = 1, []
                return KEPT


            def fixed():
                return FIXED
            """), ["KEPT", "TYPED"])

    def test_a_module_table_handed_to_a_call_is_a_memo(self):
        self.assertEqual(self.found_in("""\
            BY_PLACE: dict = {}
            BY_NAME = {}
            FULL = {"a": 1}


            def placed(path, measure):
                return measure(path, BY_PLACE)


            def named(path, measure):
                return measure(path, cache=BY_NAME)


            def full(path, measure):
                return measure(path, FULL)
            """), ["BY_PLACE", "BY_NAME"])

    def test_no_bare_lru_cache_and_no_module_level_memo_in_the_bake(self):
        rule = []
        folders = folder_modules()
        for path in bake_files():
            rel = os.path.relpath(path, ROOT)
            if rel == os.path.join("bake", "shared", "code_ran.py"):
                continue
            in_folder = module_of(path) in folders
            for line, what in memo_sites(path):
                name = what.split()[0]
                if " is decorated by " not in what and not in_folder:
                    continue
                if (rel, name) in STATE_NOT_MEMOS:
                    continue
                rule.append("%s:%d %s" % (rel, line, what))
        self.assertEqual(rule, [], "a memo outside code_ran.memo hides the code its fill ran from the record of a later piece")

    def test_the_state_list_only_holds_names_that_still_are_state(self):
        seen = set()
        folders = folder_modules()
        for path in bake_files():
            rel = os.path.relpath(path, ROOT)
            if module_of(path) not in folders:
                continue
            seen.update((rel, what.split()[0]) for _, what in memo_sites(path))
        self.assertEqual(sorted(set(STATE_NOT_MEMOS) - seen), [])


class ImportData(Fixture):
    """A value a module's body made from a data file at import is an input of the code that reads it: the data file joins the record, read
    directly at import or through a memo filled before the import. A data change leaves code current and invalidates the data channel."""

    def test_import_data_changes_the_data_channel_only(self):
        table = os.path.join(self.root, self.pkg, "table.json")
        write(table, '{"v": 1}')
        write(self.path("loader"), """\
            import json
            import os
            from bake.shared import code_ran


            @code_ran.memo()
            def load():
                with open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "table.json")) as handle:
                    return json.load(handle)
            """)
        write(self.path("direct"), """\
            import json
            import os

            with open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "table.json")) as handle:
                TABLE = json.load(handle)


            def get():
                return TABLE["v"]
            """)
        write(self.path("through"), """\
            from .loader import load

            TABLE = load()


            def get():
                return TABLE["v"]
            """)
        __import__(self.pkg + ".loader", fromlist=["load"]).load()
        recorded = {}
        for name in ("direct", "through"):
            module = __import__(self.pkg + "." + name, fromlist=["get"])
            with self.step() as run:
                self.assertEqual(module.get(), 1)
            recorded[name] = run.code(), run.data_sums()
            self.assertNotIn(self.pkg + "/table.json", recorded[name][0])
            self.assertIn(table, recorded[name][1])
            self.assertTrue(code_ran.unchanged(recorded[name][0], self.root))
        write(table, '{"v": 2}')
        for name in ("direct", "through"):
            from bake.shared import call_cache
            code, data = recorded[name]
            self.assertTrue(code_ran.unchanged(code, self.root), name)
            self.assertFalse(all(call_cache.holds(path, sha) for path, sha in data.items()), name)

    def write_loader(self):
        write(os.path.join(self.root, self.pkg, "table.json"), '{"v": 1}')
        write(self.path("loader"), """\
            import json
            import os
            from bake.shared import code_ran


            @code_ran.memo()
            def load():
                with open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "table.json")) as handle:
                    return json.load(handle)
            """)
        return __import__(self.pkg + ".loader", fromlist=["load"])

    def test_a_memo_filled_before_a_record_and_hit_inside_it_hands_the_record_its_data(self):
        loader = self.write_loader()
        loader.load()
        with self.step() as run:
            self.assertEqual(loader.load(), {"v": 1})
        self.assertNotIn(self.pkg + "/table.json", run.code())
        self.assertIn(os.path.join(self.root, self.pkg, "table.json"), run.data_sums())

    def test_unused_import_time_memos_add_nothing_in_either_import_order(self):
        for order in ("before", "during"):
            for filling in (False, True):
                for warm in (False, True):
                    with self.subTest(order=order, filling=filling, warm=warm):
                        loader = self.write_loader()
                        loader.load.cache_clear()
                        if warm:
                            loader.load()
                        name = "unused_%s_%s_%s" % (order, filling, warm)
                        write(self.path(name), "from .loader import load\nVALUE = load()\n")
                        if order == "before":
                            __import__(self.pkg + "." + name)
                        with code_ran.Run("unused", self.root, callers=False, data=filling) as run:
                            if order == "during":
                                __import__(self.pkg + "." + name)
                        self.assertEqual(run.code(), {})
                        self.assertEqual(run.data_sums(), {})

    def test_a_memo_carries_its_read_time_sum_when_the_table_changes_before_close(self):
        from bake.shared import call_cache
        loader = self.write_loader()
        table = os.path.join(self.root, self.pkg, "table.json")
        with code_ran.Run("changed", self.root, callers=False) as run:
            self.assertEqual(loader.load(), {"v": 1})
            seen = run.data[table]
            write(table, '{"v": 2}')
        self.assertNotEqual(seen, call_cache.read_sha(table))
        self.assertEqual(run.data[table], seen)
        self.assertEqual(run.data_sums()[table], code_ran.CHANGED)
        self.assertEqual(run.tables()[self.pkg + "/table.json"], code_ran.CHANGED)

    def test_a_changed_table_cannot_keep_a_reusable_step_state(self):
        loader = self.write_loader()
        table = os.path.join(self.root, self.pkg, "table.json")
        with self.step() as run:
            loader.load()
            write(table, '{"v": 2}')
        pieces = store.Store(os.path.join(self.root, "pieces.sqlite"))
        self.addCleanup(pieces.close)
        with pieces.tx() as tx:
            with unittest.mock.patch("builtins.print") as said:
                state = code_ran.Kept(tx, "changed", None).settle(tx, run)
            self.assertEqual(state.partition("|")[0], "")
            self.assertEqual(tx.keys("changed.code"), [])
        line, = (call.args[0] for call in said.call_args_list)
        self.assertIn("changed: NO CODE SET KEPT", line)
        self.assertIn("table.json", line)

    def test_fork_handoff_preserves_the_read_time_sum(self):
        loader = self.write_loader()
        table = os.path.join(self.root, self.pkg, "table.json")
        with code_ran.Run("fork", self.root, callers=False) as run:
            pid = os.fork()
            if pid == 0:
                loader.load()
                code_ran.settle()
                os._exit(0)
            self.assertEqual(os.waitpid(pid, 0)[1], 0)
            write(table, '{"v": 2}')
        self.assertEqual(run.data_sums()[table], code_ran.CHANGED)

    def test_a_runner_read_during_an_import_is_no_import_data(self):
        write(os.path.join(self.root, self.pkg, "table.json"), '{"v": 1}')
        write(self.path("both"), """\
            import os
            from bake.shared import code_ran, step_rows

            FOLDERS = step_rows.read(code_ran.PROJECT)
            with open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "table.json")) as handle:
                TABLE = handle.read()
            """)
        __import__(self.pkg + ".both")
        held = code_ran.IMPORT_DATA[self.path("both")]
        self.assertIn(os.path.join(self.root, self.pkg, "table.json"), held)
        self.assertNotIn(os.path.join(code_ran.PROJECT, "bake", "folders.json"), held)

    def test_the_entrys_body_is_import_time_and_its_main_guard_is_not(self):
        for name in ("table", "other"):
            write(os.path.join(self.root, self.pkg, name + ".json"), '{"v": 1}')
        entry = self.path("entry")
        write(entry, """\
            import os

            HERE = os.path.dirname(os.path.abspath(__file__))
            with open(os.path.join(HERE, "table.json")) as handle:
                TABLE = handle.read()

            if __name__ == "__main__":
                with open(os.path.join(HERE, "other.json")) as handle:
                    OTHER = handle.read()
            """)
        self.addCleanup(self.forget_main, entry)
        code_ran.run_main(entry)
        with open(entry) as handle:
            exec(compile(handle.read(), entry, "exec"), {"__name__": "__main__", "__file__": entry})
        held = code_ran.IMPORT_DATA[entry]
        self.assertIn(os.path.join(self.root, self.pkg, "table.json"), held)
        self.assertNotIn(os.path.join(self.root, self.pkg, "other.json"), held)

    def forget_main(self, entry):
        code_ran._MAIN.discard(entry)
        code_ran._BODIES.pop(entry, None)
        code_ran._FOUND.pop(entry, None)

    def test_a_tools_script_run_before_the_recorder_is_held_unknown_and_the_libraries_by_the_contract(self):
        probe = textwrap.dedent("""\
            import json, os, sys
            sys.path[:0] = [%r, os.path.join(%r, "tools")]
            sys.modules["__main__"].__file__ = os.path.join(%r, "tools", "store_paths.py")
            import service_addresses
            from bake.shared import words
            from bake.shared import code_ran
            files = [os.path.realpath(path) for path in (sys.modules["__main__"].__file__, service_addresses.__file__, words.__file__)]
            out = []
            for path in files:
                with code_ran.Run("entry", spooled=False, callers=False) as run:
                    run.take(code_ran.sums({path}))
                out.append(run.data_sums())
            from bake.shared import call_cache
            print(json.dumps(out + [all(call_cache.holds(path, sha) for path, sha in out[0].items())]))
            """) % (ROOT, ROOT, ROOT)
        done = subprocess.run([sys.executable, "-c", probe], cwd=ROOT, check=True, capture_output=True, text=True)
        script, library, bake, kept = json.loads(done.stdout)
        self.assertIn(os.path.join(os.path.realpath(ROOT), "tools", "store_paths.py") + code_ran.UNKNOWN, script)
        self.assertEqual([path for path in list(library) + list(bake) if path.endswith(code_ran.UNKNOWN)], [])
        self.assertFalse(kept)

if __name__ == "__main__":
    unittest.main()


class ToolRace(unittest.TestCase):
    """A callback deferring a frame on one thread while another thread ends the last record and frees the tool."""

    def setUp(self):
        self.assertEqual(code_ran._TOOL, [])
        code_ran._use_tool()
        self.addCleanup(code_ran._release_tool)

    def race(self, owner, name):
        inside, released, errors = threading.Event(), threading.Event(), []
        real = getattr(owner, name)

        def planted(*args):
            if threading.current_thread().name == "deferrer" and code_ran._PENDING:
                inside.set()
                released.wait(0.5)
            return real(*args)

        def defer():
            try:
                code_ran._defer(sys._getframe())
            except Exception as error:
                errors.append(error)

        def release():
            inside.wait(5)
            code_ran._release_tool()
            released.set()

        with unittest.mock.patch.object(owner, name, planted):
            threads = [threading.Thread(target=defer, name="deferrer"), threading.Thread(target=release)]
            for thread in threads:
                thread.start()
            for thread in threads:
                thread.join(10)
        self.assertEqual(errors, [])
        self.assertEqual(code_ran._TOOL, [])
        self.assertEqual(code_ran._PENDING, set())

    def test_defer_never_reads_a_released_tool(self):
        self.race(code_ran, "_code_key")

    def test_defer_after_release_does_nothing(self):
        code_ran._release_tool()
        code_ran._defer(sys._getframe())
        self.assertEqual(code_ran._PENDING, set())


class ReleaseRace(Fixture):
    def test_a_record_begun_during_the_last_exit_keeps_its_tool(self):
        inside, begun, done, seen = threading.Event(), threading.Event(), threading.Event(), []
        real = code_ran._release_tool

        def planted():
            if threading.current_thread().name == "closer":
                inside.set()
                begun.wait(0.5)
            real()
            done.set()

        def close(first):
            first.__exit__(None, None, None)

        def begin():
            inside.wait(5)
            with self.step() as second:
                begun.set()
                done.wait(5)
                self.story.run(1)
            seen.extend(self.names(second))

        first = self.step()
        first.__enter__()
        with unittest.mock.patch.object(code_ran, "_release_tool", planted):
            threads = [threading.Thread(target=close, args=(first,), name="closer"), threading.Thread(target=begin)]
            for thread in threads:
                thread.start()
            for thread in threads:
                thread.join(10)
        self.assertIn("story.py", seen)
        self.assertEqual(code_ran._TOOL, [])


class Pools(unittest.TestCase):
    """A forked worker's code reaches its step's record only when the worker settles it (code_ran.settle()): bake/shared/piece_runner.py does for
    every part, the cave shell's own pool through call_cache.recorded(), and the planes' tile and window processes themselves
    (tests/test_planes_tiles.py TileCode). No other pool or fork in the bake."""

    OWN = {"bake/shared/beside.py", "bake/shared/piece_runner.py", "bake/cave_shell/step.py", "bake/planes/planes_faces_stage.py"}

    def test_no_fork_pool_outside_the_piece_runner(self):
        found = []
        for base in (os.path.join(ROOT, "bake"), os.path.join(ROOT, "tools")):
            for folder, dirs, files in os.walk(base):
                dirs[:] = [d for d in dirs if d != "__pycache__"]
                for name in files:
                    path = os.path.join(folder, name)
                    rel = os.path.relpath(path, ROOT)
                    if not name.endswith(".py") or rel in self.OWN or not (rel.startswith("bake/") or rel == "bake/world_bake.py"):
                        continue
                    with open(path, encoding="utf-8") as handle:
                        tree = ast.parse(handle.read())
                    for node in ast.walk(tree):
                        if isinstance(node, ast.Call):
                            called = node.func.attr if isinstance(node.func, ast.Attribute) else getattr(node.func, "id", "")
                            if called in ("Pool", "ProcessPoolExecutor", "Thread", "ThreadPoolExecutor", "ThreadPool", "Process", "fork"):
                                found.append("%s:%d" % (rel, node.lineno))
        self.assertEqual(found, [], "run the pieces through bake/shared/piece_runner.py imap()")


class Spool(Fixture):
    def append(self, run, data):
        with open(run.spool, "ab") as handle:
            handle.write(data)

    def test_hand_up_joins_whole_lines_and_leaves_a_half_written_line(self):
        first = ("data\t" + json.dumps({self.path("tables"): "a" * 40}) + "\n").encode()
        second = ("data\t" + json.dumps({self.path("deep"): "b" * 40}) + "\n").encode()
        with code_ran.Run("spool", self.root, callers=False) as run:
            self.append(run, first + second[:56])
            run.hand_up()
            self.assertEqual(run.data, {self.path("tables"): "a" * 40})
            self.append(run, second[56:])
            with unittest.mock.patch.object(code_ran, "_merge_data", wraps=code_ran._merge_data) as merged:
                run.hand_up()
            self.assertEqual([call.args[1] for call in merged.call_args_list], [{self.path("deep"): "b" * 40}])
            self.assertEqual(run.data, {self.path("tables"): "a" * 40, self.path("deep"): "b" * 40})

    def test_a_hand_layer_in_the_data_is_named_as_a_layer_and_no_table(self):
        from bake.shared import manifest
        layer = "data/overlays/regions.json"
        with code_ran.Run("spool", manifest.PROJECT, callers=False) as run:
            for name in (layer, "data/props/side_families.json"):
                self.append(run, ("data\t" + json.dumps({os.path.join(manifest.PROJECT, name): "a" * 40}) + "\n").encode())
            self.assertEqual(run.layers(), [layer])
            self.assertNotIn(layer, run.tables())

    def test_a_partial_line_left_at_exit_raises(self):
        run = code_ran.Run("spool", self.root, callers=False)
        with self.assertRaisesRegex(ValueError, "partial line"):
            with run:
                self.append(run, (self.path("deep") + "\n").encode() + self.path("steps")[:12].encode())

    def test_a_short_write_raises(self):
        with code_ran.Run("spool", self.root, callers=False) as run:
            with unittest.mock.patch.object(code_ran.os, "write", return_value=3):
                with self.assertRaisesRegex(OSError, "short write"):
                    code_ran._spool(run.spool, self.path("deep"))

    def in_a_worker(self, work):
        pid = os.fork()
        if pid == 0:
            code = 1
            try:
                work()
                code_ran.settle()
                code = 0
            finally:
                os._exit(code)
        self.assertEqual(os.waitpid(pid, 0)[1], 0)

    def test_a_file_a_worker_imports_first_and_that_is_saved_then_is_changed_in_the_record(self):
        write(self.path("lazy"), "def go():\n    return 1\n")

        def work():
            lazy = __import__(self.pkg + ".lazy", fromlist=["go"])
            write(self.path("lazy"), "def go():\n    return 22222\n")
            assert lazy.go() == 1
        with self.step() as record:
            self.in_a_worker(work)
            held = record.code()
        self.assertEqual(held, {self.pkg + "/lazy.py": code_ran.CHANGED})

    def test_two_workers_stamps_of_one_file_leave_it_changed_whichever_comes_first(self):
        path = self.path("steps")
        now = code_ran.source_stamp(path)
        old = (*now[:3], now[3] - 1, now[4])
        for stamps, same in (((now, now), True), ((now, old), False), ((old, now), False), ((now, None), False)):
            with self.subTest(stamps=stamps), self.step() as record:
                for stamp in stamps:
                    code_ran._spool_file(record, path, stamp)
                self.assertEqual(record.code()[self.pkg + "/steps.py"] != code_ran.CHANGED, same)

    def test_forked_writers_under_a_looping_hand_up_join_each_line_once(self):
        writers, lines = 4, 300
        with code_ran.Run("spool", self.root, callers=False) as run:
            pids = []
            for writer in range(writers):
                pid = os.fork()
                if pid == 0:
                    for n in range(lines):
                        code_ran._spool(run.spool, "data\t" + json.dumps({"w%d/%d" % (writer, n): "%040d" % n + "x" * 3000}))
                    os._exit(0)
                pids.append(pid)
            with unittest.mock.patch.object(code_ran, "_merge_data", wraps=code_ran._merge_data) as merged:
                live = set(pids)
                while live:
                    run.hand_up()
                    live = {pid for pid in live if os.waitpid(pid, os.WNOHANG)[0] == 0}
                run.hand_up()
            joined = [key for call in merged.call_args_list for key in call.args[1] if key.startswith("w")]
        self.assertEqual(len(joined), writers * lines)
        self.assertEqual(len(set(joined)), writers * lines)
