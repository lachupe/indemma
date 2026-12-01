"""ARCH.11 item 2 ratchet: bake/ is a library. No module in it imports a module of tools/ top level (a CLI),
and none edits sys.path or sys.modules. Imports of a CLI: none. The path-hack ceilings are what is left per file; they only go down, target 0."""
import ast
import glob
import os
import unittest

HERE = os.path.dirname(os.path.abspath(__file__))
TOOLS = os.path.join(HERE, "..", "tools")
BAKE = os.path.join(HERE, "..", "bake")

# file -> allowed count of path hacks (remove an entry when it reaches 0). bake/ imports no tools/ module at all: no ceiling.
HACK_CEILING = {'compare.py': 1, 'face_kinds.py': 1, 'held_over_drops.py': 1, 'influence.py': 1, 'landmarks.py': 1, 'manifest.py': 1, 'paint_stage.py': 1, 'pits.py': 1, 'stage_bisect.py': 1, 'stale.py': 1, 'straight_faces.py': 1, 'touched.py': 1, 'water_verdict.py': 1}


def tops():
    return {os.path.basename(p)[:-3] for p in glob.glob(os.path.join(TOOLS, "*.py"))}


def scan(path, top):
    imports, hacks = 0, 0
    tree = ast.parse(open(path, encoding="utf-8").read())
    for n in ast.walk(tree):
        if isinstance(n, ast.Import):
            imports += sum(a.name.split(".")[0] in top for a in n.names)
        elif isinstance(n, ast.ImportFrom) and n.level == 0 and n.module:
            imports += n.module.split(".")[0] in top
        elif isinstance(n, ast.Call) and isinstance(n.func, ast.Attribute):
            text = ast.unparse(n.func)
            if text in ("sys.path.insert", "sys.modules.setdefault"):
                hacks += 1
    return imports, hacks


class BakeLayering(unittest.TestCase):
    def test_bake_imports_no_cli(self):
        top = tops() - {"bake"}
        for path in sorted(glob.glob(os.path.join(BAKE, "*.py"))):
            name = os.path.basename(path)
            imports, hacks = scan(path, top)
            self.assertEqual(imports, 0, f"{name} imports a tools/ top-level module")
            self.assertLessEqual(hacks, HACK_CEILING.get(name, 0), f"{name} edits sys.path / sys.modules")


if __name__ == "__main__":
    unittest.main()
