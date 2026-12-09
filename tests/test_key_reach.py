import os
import shutil
import sys
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, "bake", "tools"))
import key_reach  # noqa: E402

FIXTURE = os.path.join(ROOT, "tests", "fixtures", "key_reach")
BODY, MAIN = key_reach.BODY, key_reach.MAIN


def reach_of(tree, module, names, mode=key_reach.NAMESPACE, stop=()):
    rel = tree.module(module).rel
    return tree.reach([(rel, name) for name in names], tree.stop_set(stop), mode)


class Reach(unittest.TestCase):
    def setUp(self):
        self.tree = key_reach.Tree(FIXTURE)

    def test_a_function_reaches_what_it_names_and_no_more(self):
        reached = reach_of(self.tree, "entry", ["run"])
        self.assertIn(("bake/shapes.py", "area"), reached)
        self.assertIn(("tools/entry.py", "LIMIT"), reached)
        self.assertNotIn(("bake/shapes.py", "perimeter"), reached)
        self.assertNotIn(("bake/shapes.py", "SIDES"), reached)
        self.assertNotIn(("tools/entry.py", "unused"), reached)

    def test_reaching_a_definition_reaches_its_module_body(self):
        reached = reach_of(self.tree, "entry", ["run"])
        self.assertIn(("bake/shapes.py", BODY), reached)
        self.assertIn(("tools/entry.py", BODY), reached)
        self.assertIn(("bake/__init__.py", BODY), reached)

    def test_an_import_inside_a_function_counts_for_that_function_only(self):
        self.assertIn(("bake/lazy.py", "late_sum"), reach_of(self.tree, "entry", ["late"]))
        self.assertIn(("bake/lazy.py", "SEEN"), reach_of(self.tree, "entry", ["late"]))
        self.assertNotIn(("bake/lazy.py", BODY), reach_of(self.tree, "entry", ["run"]))
        self.assertNotIn(("bake/lazy.py", "other"), reach_of(self.tree, "entry", ["late"]))

    def test_a_table_of_functions_reaches_every_function_it_names(self):
        reached = reach_of(self.tree, "entry", ["dispatch"])
        self.assertIn(("bake/tables.py", "double"), reached)
        self.assertIn(("bake/tables.py", "halve"), reached)
        self.assertNotIn(("bake/tables.py", "spare"), reached)

    def test_a_module_passed_as_a_value_is_reached_whole(self):
        reached = reach_of(self.tree, "entry", ["passes_module"])
        self.assertIn(("bake/tables.py", "spare"), reached)
        kinds = {kind for kind, _, _, _ in self.tree.walk(("tools/entry.py", "passes_module")).fallbacks}
        self.assertEqual(kinds, {"module_object_escapes"})

    def test_a_decorator_that_registers_at_import_is_reached_with_the_module(self):
        reached = reach_of(self.tree, "bake.beta", ["second"])
        self.assertIn(("bake/beta.py", "first"), reached)
        self.assertIn(("bake/registry.py", "register"), reached)
        self.assertNotIn(("bake/beta.py", "by_name"), reached)

    def test_the_dynamic_constructs_are_fallbacks_by_kind(self):
        self.assertIn(("bake/beta.py", "helper"), reach_of(self.tree, "bake.beta", ["by_name"]))
        kinds = {kind for kind, _, _, _ in self.tree.walk(("bake/beta.py", "by_name")).fallbacks}
        self.assertEqual(kinds, {"sys_modules"})
        self.assertIn("global_write", {kind for kind, _, _, _ in self.tree.walk(("bake/beta.py", "writes")).fallbacks})

    def test_the_main_guard_is_reached_only_as_an_entry(self):
        rows = key_reach.rows_of(FIXTURE)
        whole, pinned = self.tree.entries(rows["alpha"])
        self.assertFalse(pinned)
        self.assertIn(("tools/entry.py", MAIN), whole)
        self.assertNotIn(("tools/entry.py", MAIN), reach_of(self.tree, "entry", ["passes_module"]))

    def test_a_stopped_module_is_not_entered(self):
        self.assertIn(("bake/needs.py", "answer"), reach_of(self.tree, "bake.lazy", ["other"]))
        self.assertNotIn(("bake/needs.py", "answer"), reach_of(self.tree, "bake.lazy", ["other"], stop=("bake.needs",)))

    def test_the_file_graph_is_the_manifests(self):
        rows = key_reach.rows_of(FIXTURE)
        self.assertEqual(sorted(self.tree.row_files(rows["alpha"])),
                         ["bake/__init__.py", "bake/lazy.py", "bake/shapes.py", "bake/tables.py", "tools/entry.py"])


class Key(unittest.TestCase):
    def keys(self, edit):
        folder = tempfile.mkdtemp()
        self.addCleanup(shutil.rmtree, folder)
        copy = os.path.join(folder, "tree")
        shutil.copytree(FIXTURE, copy)
        path = os.path.join(copy, "bake", "shapes.py")
        with open(path, encoding="utf-8") as handle:
            text = handle.read()
        self.assertIn(edit[0], text)
        with open(path, "w", encoding="utf-8") as handle:
            handle.write(text.replace(edit[0], edit[1]))
        out = []
        for root in (FIXTURE, copy):
            tree = key_reach.Tree(root)
            row = key_reach.rows_of(root)["alpha"]
            out.append((tree.key_of(reach_of(tree, "entry", ["run"])), tree.file_key(row)))
        return out

    def test_an_edit_of_an_unreached_definition_moves_the_file_key_only(self):
        (before, file_before), (after, file_after) = self.keys(("return row * SIDES", "return row * SIDES * 2"))
        self.assertEqual(before, after)
        self.assertNotEqual(file_before, file_after)

    def test_an_edit_of_a_reached_definition_moves_the_key(self):
        (before, _), (after, _) = self.keys(("return row * row", "return row * row * 2"))
        self.assertNotEqual(before, after)

    def test_a_new_statement_in_a_reached_module_body_moves_the_key(self):
        (before, _), (after, _) = self.keys(("UNREAD = 9", "UNREAD = 9\nprint(UNREAD)"))
        self.assertNotEqual(before, after)


if __name__ == "__main__":
    unittest.main()
