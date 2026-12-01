"""Every tools/ script (and the bake/ ones a shell runs) that reaches the package `bake` (itself or through a tools/ module it imports) finds it when run
as a script from the project root: the script's own folder is the only sys.path entry it gets for free, and the package sits
beside tools/. Import-only (runpy with a name other than __main__): no bake, no outside API runs."""
import ast
import glob
import os
import subprocess
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TOOLS = os.path.join(ROOT, "tools")
BAKE_SCRIPTS = ("compare", "manifest", "recipe", "stale")  # the bake/ files a shell script or the gate runs as scripts
SKIP = {"bpy", "bmesh", "mathutils"}  # Blender-only scripts


def read(path):
    with open(path, encoding="utf-8") as f:
        return f.read()


def imports_of(path):
    out = set()
    for n in ast.walk(ast.parse(read(path))):
        if isinstance(n, ast.Import):
            out.update(a.name.split(".")[0] for a in n.names)
        elif isinstance(n, ast.ImportFrom) and n.level == 0 and n.module:
            out.add(n.module.split(".")[0])
    return out


def reaching_bake():
    tops = {os.path.basename(p)[:-3]: p for p in glob.glob(os.path.join(TOOLS, "*.py"))}
    reach, known = {}, {}
    def reaches(path, seen=()):
        if path in known:
            return known[path]
        mods = imports_of(path)
        hit = "bake" in mods or any(m in tops and tops[m] not in seen and tops[m] != path
                                    and reaches(tops[m], seen + (path,)) for m in mods)
        known[path] = hit
        return hit
    found = []
    every = glob.glob(os.path.join(TOOLS, "**", "*.py"), recursive=True) + [os.path.join(ROOT, "bake", n + ".py") for n in BAKE_SCRIPTS]
    for path in sorted(every):
        text = read(path)
        if "__main__" in text and not (imports_of(path) & SKIP) and reaches(path):
            found.append(path)
    return found


RUN = ("import runpy, sys; p = sys.argv[1]; sys.argv = [p]; "
       "runpy.run_path(p, run_name='tools_reach_check')")


class ToolsReachBake(unittest.TestCase):
    def test_entry_points_find_bake(self):
        scripts = reaching_bake()
        self.assertGreater(len(scripts), 20)
        bad = []
        for path in scripts:
            # what `python3 path` gives: the script's folder first on sys.path, no PYTHONPATH, cwd the project root
            code = ("import sys; sys.path[:] = [p for p in sys.path if p not in ('', %r)]; sys.path.insert(0, %r); "
                    % (ROOT, os.path.dirname(path))) + RUN
            env = {k: v for k, v in os.environ.items() if k != "PYTHONPATH"}
            r = subprocess.run([sys.executable, "-c", code, path], cwd=ROOT, env=env, capture_output=True,
                               text=True, timeout=120)
            if "ModuleNotFoundError: No module named 'bake" in r.stderr:
                bad.append(os.path.relpath(path, ROOT))
        self.assertEqual(bad, [], "cannot import the package bake when run as a script")

    def test_planes_stage_help(self):
        r = subprocess.run([sys.executable, os.path.join("tools", "planes_faces_stage.py"), "--help"], cwd=ROOT,
                           capture_output=True, text=True, timeout=120)
        self.assertNotIn("ModuleNotFoundError", r.stderr)


if __name__ == "__main__":
    unittest.main()
