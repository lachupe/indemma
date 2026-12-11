"""Every script path the bake hands to a subprocess or to Godot exists on disk. ARCH.22b S2b moved tools/bake/ to bake/ and the Godot
steps to bake/steps/; a path put together from parts (os.path.join(HERE, "bake", "paint", "paint_stage.py") with HERE = tools/) escaped the
move script and failed 13 minutes into a bake. Read statically, so no bake runs:
  - in every tools/*.py and bake/*.py, each os.path.join(...) or `/` chain that evaluates (module-level anchors such as HERE, ROOT,
    PROJECT, TOOLS and __file__) to a .py/.sh/.gd path under the project;
  - the repo paths (tools|bake|src|tests/....py|sh|gd) named in the string literals of the bake's runners (world_bake.py, recipe.py,
    manifest.py, needs.py, planes_faces_stage.py) and in the non-comment lines of the shell scripts that drive the bake;
  - manifest.GODOT_CODE's scripts and manifest.CODE's entry modules."""
import ast
import glob
import os
import re
import sys
import unittest
from pathlib import Path

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake.shared import paths as store_paths  # noqa: E402
SCRIPT = (".py", ".sh", ".gd")
PATH_IN_TEXT = re.compile(r"(?<![\w/.\-])((?:tools|bake|src|tests)/[\w/.\-]*\.(?:py|sh|gd))\b")
RUNNERS = ("tools/world_bake.py", "bake/recipe.py", "bake/shared/manifest.py", "bake/needs.py", "tools/planes_faces_stage.py", "bake/facts/terrain_facts.py")
SHELLS = ("bake/release.sh", "bake/baseline.sh", "tools/props_bake.sh", "tools/found_refresh.sh", "tools/height_quick_world.sh")
NOT_FILES = ("X.py", "NAME.", "X_smoke")   # placeholders in usage lines


def python_files():
    return sorted(glob.glob(os.path.join(ROOT, "tools", "*.py")) + glob.glob(os.path.join(ROOT, "bake", "*.py")))


def rel(path):
    return os.path.relpath(path, ROOT)


def joined_scripts(path):
    """[(line, absolute path)]: every join/`/` chain of the file that evaluates to a script path under the project."""
    with open(path, encoding="utf-8") as handle:
        tree = ast.parse(handle.read())
    space = {"os": os, "sys": sys, "Path": Path, "__file__": os.path.abspath(path)}
    for node in tree.body:
        if isinstance(node, ast.ImportFrom) and node.module == "bake.shared":
            space.update({alias.asname or alias.name: store_paths for alias in node.names if alias.name == "paths"})
        if isinstance(node, ast.Assign) and len(node.targets) == 1 and isinstance(node.targets[0], ast.Name):
            try:
                space[node.targets[0].id] = eval(compile(ast.Expression(node.value), path, "eval"), dict(space))
            except Exception:
                pass
    found = []
    for node in ast.walk(tree):
        chain = (isinstance(node, ast.Call) and isinstance(node.func, ast.Attribute) and node.func.attr == "join") or \
                (isinstance(node, ast.BinOp) and isinstance(node.op, ast.Div))
        if not chain:
            continue
        try:
            value = eval(compile(ast.Expression(node), path, "eval"), dict(space))
        except Exception:
            continue
        value = str(value) if isinstance(value, (str, Path)) else ""
        if value.endswith(SCRIPT) and value.startswith(ROOT + os.sep):
            found.append((node.lineno, value))
    return found


def literal_paths(path, shell):
    """[(line, project-relative path)] named in a runner's string literals, or in a shell script's non-comment lines."""
    with open(path, encoding="utf-8") as handle:
        text = handle.read()
    if shell:
        chunks = [(i, line) for i, line in enumerate(text.splitlines(), 1) if not line.lstrip().startswith("#")]
    else:
        chunks = [(n.lineno, n.value) for n in ast.walk(ast.parse(text)) if isinstance(n, ast.Constant) and isinstance(n.value, str)]
    return [(line, m.group(1)) for line, chunk in chunks for m in PATH_IN_TEXT.finditer(chunk) if not any(p in m.group(1) for p in NOT_FILES)]


class BakeScriptPaths(unittest.TestCase):
    def test_joined_script_paths_exist(self):
        missing = ["%s:%d builds %s" % (rel(f), line, rel(p)) for f in python_files() for line, p in joined_scripts(f) if not os.path.exists(p)]
        self.assertEqual(missing, [], "script paths built from parts that name no file (moved by the folder split?)")

    def test_a_missing_join_is_seen(self):   # the checker itself: today's fault, tools/bake/paint/paint_stage.py, is caught
        scratch = os.path.join(ROOT, "tools", "planes_faces_stage.py")   # its in_a_process() joins its own path
        self.assertTrue(joined_scripts(scratch), "no join in planes_faces_stage.py evaluates to a script: the checker reads nothing")
        self.assertFalse(os.path.exists(os.path.join(ROOT, "tools", "bake", "paint", "paint_stage.py")))
        self.assertTrue(os.path.exists(os.path.join(ROOT, "bake", "paint", "paint_stage.py")))

    def test_literal_script_paths_exist(self):
        missing = []
        for name in RUNNERS + SHELLS:
            for line, p in literal_paths(os.path.join(ROOT, name), name.endswith(".sh")):
                if not os.path.exists(os.path.join(ROOT, p)):
                    missing.append("%s:%d names %s" % (name, line, p))
        self.assertEqual(missing, [], "script paths in the bake's runners that name no file")

    def test_manifest_steps_exist(self):
        from bake.shared import manifest
        missing = [s for scripts in manifest.GODOT_CODE.values() for s in scripts if not os.path.exists(os.path.join(ROOT, s))]
        for step, modules in manifest.CODE.items():
            for module in modules:
                places = [os.path.join(base, module.replace(".", os.sep)) for base in manifest.ROOTS]
                if not any(os.path.exists(place + ".py") or os.path.exists(os.path.join(place, "__init__.py")) for place in places):
                    missing.append("%s: module %s" % (step, module))
        self.assertEqual(missing, [], "manifest steps that name no file")


if __name__ == "__main__":
    unittest.main()
