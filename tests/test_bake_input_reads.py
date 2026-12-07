# tier: fast
from __future__ import annotations

import ast
import fnmatch
import os
import sys
import unittest

PROJECT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, PROJECT)

from bake import code_stages, manifest  # noqa: E402


def named_paths(statements):
    """The project paths code names: a string literal "data/..." and os.path.join(..., "data", "a", "b") of literals."""
    out = set()
    nodes = [n for statement in statements for n in ast.walk(statement)]
    prose = {id(n.value) for n in nodes if isinstance(n, ast.Expr) and isinstance(n.value, ast.Constant)}
    for node in nodes:
        if id(node) in prose:
            continue
        if isinstance(node, ast.Constant) and isinstance(node.value, str) and node.value.startswith("data/"):
            out.add(node.value)
        if isinstance(node, ast.Call) and getattr(node.func, "attr", "") == "join":
            parts = [a.value for a in node.args if isinstance(a, ast.Constant) and isinstance(a.value, str)]
            if "data" in parts:
                out.add("/".join(parts[parts.index("data"):]))
    return out


def reached_statements(tree, reached):
    """The top-level statements of a module the bake runs: a def or a class a stage reaches (code_stages' walk), the rest of the module's
    top level where it is imported (never its main guard), and a named value those use."""
    values, out = {}, []
    for statement in tree.body:
        if isinstance(statement, (ast.FunctionDef, ast.AsyncFunctionDef, ast.ClassDef)):
            if statement.name in reached:
                out.append(statement)
        elif isinstance(statement, (ast.Assign, ast.AnnAssign)):
            targets = statement.targets if isinstance(statement, ast.Assign) else [statement.target]
            for name in (n.id for t in targets for n in ast.walk(t) if isinstance(n, ast.Name)):
                values.setdefault(name, []).append(statement)
        elif not (isinstance(statement, ast.If) and "__name__" in ast.dump(statement.test)) and code_stages.TOP in reached:
            out.append(statement)
    used = set()
    queue = list(out)
    while queue:
        for node in ast.walk(queue.pop()):
            if isinstance(node, ast.Name) and isinstance(node.ctx, ast.Load) and node.id in values and node.id not in used:
                used.add(node.id)
                queue += values[node.id]
                out += values[node.id]
    return out


def keyed(rel):
    """Whether the bake's key holds the bytes of project file `rel`: an input by its own name, under an input folder, by a pattern summed
    whole, or a step's data."""
    if rel in manifest.INPUTS and rel not in manifest.PATTERN_SUMS:
        return True
    for name in manifest.INPUTS:
        if name.endswith("/") and rel.startswith(name):
            return True
        if "*" in name and name not in manifest.PATTERN_SUMS and fnmatch.fnmatch(rel, name):
            return True
    return any(rel in step.data for table in (manifest.STEP_CODE, manifest.TOOL_CODE) for step in table.values())


class BakeInputReads(unittest.TestCase):
    def test_a_stage_whose_code_opens_a_data_file_lists_it(self):
        loose = []
        stages, symbols = code_stages._walked()
        for path, stage in sorted(stages.items()):
            if not path.endswith(".py"):
                continue
            rel_module = os.path.relpath(path, PROJECT).replace(os.sep, "/")
            with open(path, encoding="utf-8") as handle:
                names = named_paths(reached_statements(ast.parse(handle.read()), symbols.get(path, {})))
            for rel in sorted(names):
                if rel.startswith("data/world/") or "*" in rel or os.path.isdir(os.path.join(PROJECT, rel)):
                    continue
                if os.path.isfile(os.path.join(PROJECT, rel)) and not keyed(rel):
                    loose.append("%s (%s, stage %s)" % (rel, rel_module, stage))
        self.assertEqual(loose, [], "files a bake stage reads that no input of the bake's key holds")


if __name__ == "__main__":
    unittest.main()
