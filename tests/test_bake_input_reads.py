# tier: fast
from __future__ import annotations

import ast
import atexit
import fnmatch
import functools
import gc
import inspect
import os
import sys
import unittest

PROJECT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, PROJECT)

from bake.shared import manifest  # noqa: E402
from bake import bake_inputs  # noqa: E402


TOP = "*"
ENTRY = "bake.world_bake"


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
    """The top-level statements of a module the bake runs: a def or a class a stage reaches (every def and class of a module in a step's import closure), the rest of the module's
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
        elif not (isinstance(statement, ast.If) and "__name__" in ast.dump(statement.test)) and TOP in reached:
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
    if rel in bake_inputs.INPUTS and rel not in bake_inputs.PATTERN_SUMS:
        return True
    for name in bake_inputs.INPUTS:
        if name.endswith("/") and rel.startswith(name):
            return True
        if "*" in name and name not in bake_inputs.PATTERN_SUMS and fnmatch.fnmatch(rel, name):
            return True
    return any(rel in step.data for table in (manifest.STEP_CODE, manifest.TOOL_CODE) for step in table.values())


def selectors():
    """{file: the names of the functions its part sum reads it through}: each PART_SUMS sum's own imports (bake_inputs._found_sum's found_read,
    _water_readings_sum's waterfalls)."""
    out = {}
    for rel, summed in bake_inputs.PART_SUMS.items():
        tree = ast.parse(inspect.getsource(summed))
        out[rel] = {a.asname or a.name for n in ast.walk(tree) if isinstance(n, ast.ImportFrom) for a in n.names}
    return out


def opens(statement):
    """Whether code opens a file itself: open(), json.load() or a read_json()."""
    return any(isinstance(n, ast.Call) and (getattr(n.func, "id", "") == "open" or getattr(n.func, "attr", "") in ("load", "read_json"))
               for n in ast.walk(statement))


def module_rel(dotted):
    """The project path of a module named `dotted` (bake.inputs.spaces -> bake/inputs/spaces.py), "" where it is none of the project's."""
    found = manifest.module_file(dotted, manifest.ROOTS)
    return os.path.relpath(found, PROJECT).replace(os.sep, "/") if found else ""


def where(summed, name):
    """(module path, name) of a name a part sum imports."""
    for node in ast.walk(ast.parse(inspect.getsource(summed))):
        if isinstance(node, ast.ImportFrom):
            for alias in node.names:
                if (alias.asname or alias.name) == name:
                    return (module_rel(node.module), alias.name)
    return ("", name)


def imported(tree):
    """{local name: (module path, name or None)} of a module's imports, at any depth: a name from a module, or a module itself."""
    out = {}
    for node in ast.walk(tree):
        if isinstance(node, ast.ImportFrom) and node.module and not node.level:
            for alias in node.names:
                whole = module_rel(node.module + "." + alias.name)
                out[alias.asname or alias.name] = (whole, None) if whole else (module_rel(node.module), alias.name)
        elif isinstance(node, ast.Import):
            for alias in node.names:
                out[alias.asname or alias.name.split(".")[0]] = (module_rel(alias.name), None)
    return out


def used(statement, rel_module, local):
    """The (module path, name) a statement names: its own module's names, a name imported from a module, a module's attribute."""
    out = set()
    for node in ast.walk(statement):
        if isinstance(node, ast.Name):
            module, name = local.get(node.id, (rel_module, node.id))
            out.add((module, name or node.id))
        elif isinstance(node, ast.Attribute) and isinstance(node.value, ast.Name) and node.value.id in local:
            module, name = local[node.value.id]
            if name is None:
                out.add((module, node.attr))
    return out


def step_entries():
    """Every entry module a step of the bake runs: world_bake.py's stages and each STEP_CODE row's Python (the piece-store transforms)."""
    entries = [ENTRY]
    for row in manifest.STEP_CODE.values():
        entries += [name for name in row.python if name not in entries]
    return entries


@functools.cache
def tree_of(path):
    with open(path, encoding="utf-8") as handle:
        return ast.parse(handle.read())


@functools.cache
def walked():
    """The bake's code as its steps' import closures hold it: ({file: the entry that holds it}, {file: {symbol: True}}) with every def and class of a module
    reached but its command line main()."""
    gc.disable()
    atexit.register(gc.freeze)
    stages, symbols = {}, {}
    for entry in step_entries():
        for path in manifest.code_files(entry, stop=manifest.STOP):
            if path in stages or not path.endswith(".py"):
                continue
            stages[path] = entry
            names = {node.name: True for node in tree_of(path).body if isinstance(node, (ast.FunctionDef, ast.AsyncFunctionDef, ast.ClassDef)) and node.name != "main"}
            symbols[path] = dict(names, **{TOP: True})
    return stages, symbols


class BakeInputReads(unittest.TestCase):
    def test_a_stage_whose_code_opens_a_data_file_lists_it(self):
        loose = []
        stages, symbols = walked()
        for path, stage in sorted(stages.items()):
            if not path.endswith(".py"):
                continue
            rel_module = os.path.relpath(path, PROJECT).replace(os.sep, "/")
            names = named_paths(reached_statements(tree_of(path), symbols.get(path, {})))
            for rel in sorted(names):
                if rel.startswith("data/world/") or "*" in rel or os.path.isdir(os.path.join(PROJECT, rel)):
                    continue
                if os.path.isfile(os.path.join(PROJECT, rel)) and not keyed(rel):
                    loose.append("%s (%s, stage %s)" % (rel, rel_module, stage))
        self.assertEqual(loose, [], "files a bake stage reads that no input of the bake's key holds")

    def test_a_stage_reads_a_part_summed_file_through_its_selector(self):
        chosen = {rel: {where(bake_inputs.PART_SUMS[rel], name) for name in names} for rel, names in selectors().items()}
        stages, symbols = walked()
        defs = []
        for path in sorted(stages):
            if not path.endswith(".py"):
                continue
            rel_module = os.path.relpath(path, PROJECT).replace(os.sep, "/")
            tree = tree_of(path)
            values = [s for s in tree.body if isinstance(s, (ast.Assign, ast.AnnAssign))]
            local = imported(tree)
            for statement in tree.body:
                if isinstance(statement, (ast.FunctionDef, ast.AsyncFunctionDef, ast.ClassDef)) and statement.name in symbols.get(path, {}):
                    own = ast.Module(body=[statement] + values, type_ignores=[])
                    defs.append(((rel_module, statement.name), statement, used(statement, rel_module, local),
                                 named_paths(reached_statements(own, {statement.name: True})) & set(chosen)))
        through = {rel: set(names) for rel, names in chosen.items()}
        opening = {name for name, statement, _uses, _files in defs if opens(statement)}
        grown = True
        while grown:
            grown = False
            for name, _statement, uses, _files in defs:
                if name not in opening and uses & opening:
                    opening.add(name)
                    grown = True
                for rel in chosen:
                    if name not in through[rel] and uses & through[rel]:
                        through[rel].add(name)
                        grown = True
        loose = []
        for name, _statement, _uses, files in defs:
            for rel in sorted(files):
                if name in opening and name not in through[rel]:
                    loose.append("%s in %s.%s, not through %s" % (rel, name[0], name[1], " or ".join(sorted(n for _m, n in chosen[rel]))))
        self.assertEqual(loose, [], "a part-summed file read past the part its key holds")


class StepsDeclareWhatTheySplit(unittest.TestCase):
    def test_every_step_that_lays_the_sides_declares_the_walked_roofs(self):
        from bake import recipe
        from bake.room_rules.side_records import split_way
        laying = []
        for tag, row in recipe.RELEASE_STEPS.items():
            if not row.entry or row.entry == "bake.tools.verify":
                continue
            if any(path.endswith("side_pieces/side_portals.py") for path in manifest.code_files(row.entry, stop=manifest.STOP)):
                laying.append(tag)
        self.assertEqual(sorted(laying), ["5", "7", "7s"])
        for tag in laying:
            self.assertIn(split_way.ROOF_WALKS, recipe.RELEASE_STEPS[tag].data, tag)

    def test_the_walked_roofs_are_keyed_from_the_stage_that_first_reads_them(self):
        from bake.room_rules.side_records import split_way
        self.assertEqual(bake_inputs.INPUTS[split_way.ROOF_WALKS], "fine_field")


if __name__ == "__main__":
    unittest.main()
