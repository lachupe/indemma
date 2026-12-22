# guards: bake/*.py tools/*.py
import ast
import os
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

TOOL_IMPORTS_LEFT = {
    ("bake/surface/land_compile.py", "tools.land_calib"),
    ("bake/surface/land_compile.py", "tools.land_report"),
    ("bake/verification/checks.py", "tools.pieces_hang"),
}
PATH_EDITS_LEFT = {
    "bake/held_over_drops.py",
    "bake/paint/paint_stage.py",
    "bake/shared/touched.py",
    "bake/straight_faces.py",
    "bake/water/water_verdict.py",
}
STARTS_A_FILE_AS_PYTHON_DOES = "bake/shared/step_record.py"


def bake_files():
    for folder, dirs, files in os.walk(os.path.join(ROOT, "bake")):
        dirs[:] = sorted(name for name in dirs if name != "__pycache__")
        for name in sorted(files):
            if name.endswith(".py"):
                yield os.path.join(folder, name)


def tool_modules():
    return {name[:-3] for name in os.listdir(os.path.join(ROOT, "tools")) if name.endswith(".py")} - {"bake", "__init__"}


def scan(source, tools):
    imports, edits = set(), 0
    for node in ast.walk(ast.parse(source)):
        if isinstance(node, ast.Import):
            named = [alias.name for alias in node.names]
        elif isinstance(node, ast.ImportFrom) and node.level == 0 and node.module:
            named = [node.module + "." + alias.name for alias in node.names]
        else:
            named = []
            edits += isinstance(node, ast.Call) and ast.unparse(node.func) in ("sys.path.insert", "sys.path.append", "sys.path.extend", "sys.modules.setdefault")
            edits += isinstance(node, (ast.Assign, ast.AugAssign)) and ast.unparse(node).startswith(("sys.path =", "sys.path +=", "sys.path[", "sys.modules["))
        imports.update(name for name in named if name.split(".")[0] == "tools" or name.split(".")[0] in tools)
    return imports, edits


class BakeLayering(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        tools = tool_modules()
        cls.found = {}
        for path in bake_files():
            with open(path, encoding="utf-8") as handle:
                cls.found[os.path.relpath(path, ROOT).replace(os.sep, "/")] = scan(handle.read(), tools)

    def test_it_reads_the_code_of_every_step(self):
        folders = {rel.split("/")[1] for rel in self.found if rel.count("/") > 1}
        self.assertLessEqual({"edges", "planes", "shared", "side_pieces", "surface", "ways"}, folders)

    def test_bake_code_imports_no_tool(self):
        found = {(rel, name) for rel, (imports, _) in self.found.items() for name in imports}
        self.assertEqual(sorted(found - TOOL_IMPORTS_LEFT), [], "rule 5.3: move what the bake needs into bake/")
        self.assertEqual(sorted(TOOL_IMPORTS_LEFT - found), [], "gone: take it out of TOOL_IMPORTS_LEFT")

    def test_bake_code_leaves_the_search_path_alone(self):
        found = {rel for rel, (_, edits) in self.found.items() if edits} - {STARTS_A_FILE_AS_PYTHON_DOES}
        self.assertEqual(sorted(found - PATH_EDITS_LEFT), [], "rule 5.4: start it with python3 -m, so that nothing has to edit sys.path")
        self.assertEqual(sorted(PATH_EDITS_LEFT - found), [], "gone: take it out of PATH_EDITS_LEFT")

    def test_the_scan_sees_each_way_to_import_a_tool_or_edit_the_path(self):
        tools = {"facts"}
        self.assertEqual(scan("from tools import facts, land", tools)[0], {"tools.facts", "tools.land"})
        self.assertEqual(scan("def f():\n    import facts", tools)[0], {"facts"})
        self.assertEqual(scan("from tools.facts import who", tools)[0], {"tools.facts.who"})
        self.assertEqual(scan("from bake import facts", tools)[0], set())
        for line in ("sys.path.insert(0, 'x')", "sys.path.append('x')", "sys.path += ['x']", "sys.path[0:0] = ['x']", "sys.modules['x'] = y"):
            self.assertEqual(scan("import sys\n" + line, tools)[1], 1, line)


if __name__ == "__main__":
    unittest.main()
