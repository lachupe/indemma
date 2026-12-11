"""ADR 0314: the bake's code in folders, one per step or library (bake/folders.json). A step imports another step's code only file by
file, each file declared with its reason (a shared rule kept by its owner, or the owner's interface); anything else needs an allowlist
entry, and the allowlist only shrinks."""
import ast
import json
import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)

from bake.shared import manifest

FOLDERS = os.path.join(ROOT, "bake", "folders.json")
ALLOWLIST = os.path.join(ROOT, "tests", "bake_folders_allowlist.json")
DYNAMIC = "a dynamic import"


def declaration():
    with open(FOLDERS, encoding="utf-8") as handle:
        return json.load(handle)


def units(doc):
    out = {}
    for index, library in enumerate(doc["libraries"]):
        for module in library["modules"]:
            out.setdefault(module, []).append(("library", library["name"], index))
    for name, step in doc["steps"].items():
        for module in step["modules"]:
            out.setdefault(module, []).append(("step", name, None))
    for module in doc["above"]:
        out.setdefault(module, []).append(("above", "above", None))
    return out


def bake_modules():
    found = set()
    top = os.path.join(ROOT, "bake")
    for folder, dirs, files in os.walk(top):
        dirs[:] = [d for d in dirs if d != "__pycache__"]
        for name in files:
            if name.endswith(".py"):
                rel = os.path.relpath(os.path.join(folder, name), ROOT)[:-3].replace(os.sep, ".")
                found.add(rel[:-len(".__init__")] if rel.endswith(".__init__") else rel)
    return found


def module_path(module):
    return manifest.module_file(module, manifest.ROOTS)


def imports(module, declared=()):
    path = module_path(module)
    with open(path, encoding="utf-8") as handle:
        tree = ast.parse(handle.read(), path)
    package = module if path.endswith("__init__.py") else module.rpartition(".")[0]
    names, dynamic = set(), False
    for node in ast.walk(tree):
        if isinstance(node, ast.Import):
            names.update(alias.name for alias in node.names)
            dynamic |= any(alias.name.split(".")[0] == "importlib" for alias in node.names)
        elif isinstance(node, ast.ImportFrom):
            base = node.module or ""
            if node.level:
                parts = package.split(".") if package else []
                parts = parts[:len(parts) - (node.level - 1)]
                base = ".".join(parts + ([base] if base else []))
            dynamic |= base.split(".")[0] == "importlib"
            if any(alias.name == "*" for alias in node.names):
                names.add(base + ".*")
            sub = [base + "." + alias.name for alias in node.names if alias.name != "*"]
            if not sub or any(name not in declared for name in sub):
                names.add(base)
            names.update(sub)
        elif isinstance(node, ast.Name) and node.id == "__import__":
            dynamic = True
    return names, dynamic


def resolve(name, declared):
    while name:
        if name in declared:
            return name
        name = name.rpartition(".")[0]
    return None


def crossings(doc):
    unit = {m: u[0] for m, u in units(doc).items()}
    out, stars = set(), []
    for module, (kind, name, index) in sorted(unit.items()):
        names, is_dynamic = imports(module, unit)
        if kind != "above" and is_dynamic:
            out.add((module, DYNAMIC))
        for imported in names:
            if imported.endswith(".*") and kind != "above":
                stars.append(module)
                continue
            target = resolve(imported, unit)
            if target is None or target == module or target == "bake" or module.startswith(target + "."):
                continue
            t_kind, t_name, t_index = unit[target]
            if kind == "above" or t_name == name:
                continue
            if t_kind == "library" and (kind == "step" or t_index < index):
                continue
            if t_kind == "step" and kind == "step" and target in doc["steps"][name]["imports"]:
                continue
            out.add((module, target))
    return out, stars


class BakeFolders(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.doc = declaration()
        with open(ALLOWLIST, encoding="utf-8") as handle:
            cls.allowed = {(a, b): why for a, b, why in json.load(handle)}

    def test_every_bake_module_is_in_one_folder(self):
        declared = units(self.doc)
        self.assertEqual(sorted(m for m, u in declared.items() if len(u) > 1), [], "a module declared twice")
        self.assertEqual(sorted(bake_modules() - set(declared)), [], "a bake module in no folder: add it to bake/folders.json")
        self.assertEqual(sorted(m for m in declared if module_path(m) is None), [], "bake/folders.json names a module that is gone")

    def test_a_step_declares_each_file_of_another_step_it_imports_with_a_reason(self):
        owner = {m: n for n, step in self.doc["steps"].items() for m in step["modules"]}
        for name, step in self.doc["steps"].items():
            for module, why in step["imports"].items():
                self.assertIn(module, owner, "%s declares %s, which is in no step's folder" % (name, module))
                self.assertNotEqual(owner[module], name, "%s declares its own file %s" % (name, module))
                self.assertTrue(why.strip(), "%s imports %s without a reason" % (name, module))

    def test_no_import_crosses_a_folder_without_an_allowlist_entry(self):
        found, _ = crossings(self.doc)
        self.assertEqual(sorted(found - set(self.allowed)), [], "an import across folders: import a library, or declare the other step's file in bake/folders.json with its reason")

    def test_the_allowlist_only_holds_imports_that_still_cross(self):
        found, _ = crossings(self.doc)
        self.assertEqual(sorted(set(self.allowed) - found), [], "an allowlist entry no longer crosses: remove it")
        for pair, why in self.allowed.items():
            self.assertTrue(why.strip(), pair)

    def test_a_step_package_init_imports_nothing_outside_its_folder(self):
        found, _ = crossings(self.doc)
        inits = {m for step in self.doc["steps"].values() for m in step["modules"] if module_path(m).endswith("__init__.py")}
        self.assertEqual(sorted(pair for pair in found if pair[0] in inits), [], "a step folder's __init__.py imports another folder")

    def test_every_step_row_names_code_that_is_in_its_step_and_files_that_exist(self):
        from bake.shared import step_rows
        for name, step in self.doc["steps"].items():
            allowed = set(step["modules"]) | set(step.get("entry", ()))
            records = list((step.get("code") or {}).items()) + list((step.get("rows") or {}).items())
            for row, record in records:
                if "code" in record:
                    self.assertIn(record["code"], step_rows.codes(self.doc), "%s: row %s names no code" % (name, row))
                    continue
                for module in record["python"]:
                    self.assertIn(module, allowed, "%s: row %s enters %s, which is neither in its folder nor its declared entry" % (name, row, module))
                for module in record.get("stop", ()):
                    self.assertIsNotNone(module_path(module), "%s: row %s stops at %s, which is gone" % (name, row, module))
                for rel in list(record.get("godot", ())) + list(record.get("data", ())) + list(record.get("shader_reach", ())):
                    self.assertTrue(os.path.exists(os.path.join(ROOT, rel)), "%s: row %s names %s, which is gone" % (name, row, rel))
            for module in step.get("entry", ()):
                self.assertIsNotNone(module_path(module), "%s: entry %s is gone" % (name, module))


    def test_no_star_import_in_bake_code(self):
        _, stars = crossings(self.doc)
        self.assertEqual(sorted(set(stars)), [], "a star import in bake code")


if __name__ == "__main__":
    unittest.main()
