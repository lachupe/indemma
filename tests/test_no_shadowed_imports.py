"""No Python module rebinds a name it imported at module level (FEAT.227).

mouth_land imported abrupt_face's LIP (a canyon part, 3) and then set its own LIP = 1.0 (a height): the canyon points beside each
mouth were written under the wrong part and --verify crashed reading them. A module-level name is one thing; give the other a new name.
"""

import ast
import os
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FOLDERS = ("bake", "src", "tools", "tests")


def shadowed(tree):
    """[(line, name)]: module-level assignments, functions or classes that rebind a name imported above them."""
    imported, out = {}, []
    for node in tree.body:
        if isinstance(node, (ast.Import, ast.ImportFrom)):
            for alias in node.names:
                imported.setdefault((alias.asname or alias.name).split(".")[0], node.lineno)
    for node in tree.body:
        names = []
        if isinstance(node, (ast.FunctionDef, ast.AsyncFunctionDef, ast.ClassDef)):
            names = [node.name]
        else:
            targets = node.targets if isinstance(node, ast.Assign) else [node.target] if isinstance(node, (ast.AnnAssign, ast.AugAssign)) else []
            for target in targets:
                elts = [target] if isinstance(target, ast.Name) else list(getattr(target, "elts", []))
                names += [e.id for e in elts if isinstance(e, ast.Name)]
        out += [(node.lineno, n) for n in names if imported.get(n, node.lineno) < node.lineno]
    return out


class NoShadowedImports(unittest.TestCase):
    def test_rule_catches_a_shadow(self):
        self.assertEqual(shadowed(ast.parse("from m import LIP\nLIP = 1.0\n")), [(2, "LIP")])
        self.assertEqual(shadowed(ast.parse("import sys\nsys.path = []\nLIP = 1\n")), [])

    def test_no_module_shadows_an_import(self):
        bad = []
        for folder in FOLDERS:
            for base, _dirs, files in os.walk(os.path.join(ROOT, folder)):
                for name in files:
                    if name.endswith(".py"):
                        path = os.path.join(base, name)
                        with open(path, encoding="utf-8") as handle:
                            bad += ["%s:%d %s" % (os.path.relpath(path, ROOT), line, n) for line, n in shadowed(ast.parse(handle.read()))]
        self.assertEqual(bad, [], "a module-level name rebinds an import; rename one of them")


if __name__ == "__main__":
    unittest.main()
