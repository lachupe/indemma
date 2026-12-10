"""BAKE.10 C3 P1: the first bake stage that runs each Python module (static, by name reachability over the import graph).

world_bake.py imports every module at the top, and each of those imports in turn, so the import graph alone puts every module in the
first stage. What differs is which function runs where. So the walk is by names: a stage function of world_bake.py reaches the
functions, classes and constants it names (in its own module, through `from m import n` / `m.n`, and through its body's own imports); a
reached one reaches what its body names; a module's top level (its imports, the statements outside a def) runs when the module is
imported, so it reaches what those name, from `read` on. A module belongs to the FIRST stage that reaches one of its functions, classes
or constants; a module only imported (or only its top level run) is the stage that imports it. Over-reaching is the safe error (an
earlier stage): a local variable named like a module's function counts as a use.

Not seen: a dynamic import (importlib, __import__), a method called on an object whose class is not named (a class is reached whole),
a script run by path (RUN_BY_PATH names those). tests/test_code_stages.py fails on a dynamic import that is not allowlisted. A top-level
edit (a constant read in an earlier stage) is the restart rule's, not the tag's: the tag is where the module's code is first used.

    python3 -m bake.code_stages                     the per-stage module counts, then each module and its stage

Not in a bake's key: manifest.NO_BYTES holds this module (it records, it shapes no baked byte)."""
from __future__ import annotations

import ast
import os

from bake.shared import manifest

ENTRY = "world_bake"
FIRST = "read"
TOP = "*"            # a module's top level: what runs when it is imported
STOP = ("bake.needs",) + manifest.NO_BYTES
# Modules the entry runs without importing them: module -> (stage, why). A name no import tells is a gap of this static record.
RUN_BY_PATH = {"bake.paint.paint_stage": ("planes", "paint_after_planes() runs bake/paint/paint_stage.py as a subprocess, from the planes stage")}
_PARSED: dict = {}      # (root, path) -> (signature, info)


def stage_functions(tree):
    """[(stage, function name)] of the `STAGES = (read_stage, ...)` tuple of the entry (snapshots.stage_name: `_stage` dropped)."""
    for node in tree.body:
        if isinstance(node, ast.Assign) and any(isinstance(t, ast.Name) and t.id == "STAGES" for t in node.targets):
            return [(e.id[:-len("_stage")] if e.id.endswith("_stage") else e.id, e.id) for e in node.value.elts]
    return []


def _absolute(node, package):
    base = node.module or ""
    if node.level:
        parts = package.split(".") if package else []
        parts = parts[:len(parts) - (node.level - 1)] if node.level > 1 else parts
        base = ".".join(parts + ([base] if base else []))
    return base


def _bind(node, package, root):
    """{local name: (module, symbol or None)} of one import statement."""
    out = {}
    if isinstance(node, ast.Import):
        for alias in node.names:
            out[alias.asname or alias.name.split(".")[0]] = (alias.name if alias.asname else alias.name.split(".")[0], None)
    elif isinstance(node, ast.ImportFrom):
        base = _absolute(node, package)
        for alias in node.names:
            sub = (base + "." if base else "") + alias.name
            out[alias.asname or alias.name] = (sub, None) if manifest.module_file(sub, root) else (base, alias.name)
    return out


def _stores(node):
    """The names a top-level statement binds."""
    if isinstance(node, (ast.FunctionDef, ast.AsyncFunctionDef, ast.ClassDef)):
        return [node.name]
    targets = node.targets if isinstance(node, ast.Assign) else [node.target] if isinstance(node, (ast.AnnAssign, ast.AugAssign)) else []
    return [n.id for t in targets for n in ast.walk(t) if isinstance(n, ast.Name)]


def _info(path, root):
    """(bindings, symbols {name: [nodes]}, top [nodes outside a def], package, tree) of one module file, cached by (mtime, size)."""
    stat = os.stat(path)
    held = _PARSED.get((root, path))
    if held and held[0] == (stat.st_mtime_ns, stat.st_size):
        return held[1]
    with open(path, "rb") as handle:
        tree = ast.parse(handle.read(), path)
    package = os.path.relpath(os.path.dirname(path), manifest.root_of(path, root)).replace(os.sep, ".")
    package = "" if package == "." else package
    bindings, symbols, top = {}, {}, []
    for node in tree.body:
        if isinstance(node, (ast.Import, ast.ImportFrom)):
            bindings.update(_bind(node, package, root))
            top.append(node)
            continue
        for name in _stores(node):
            symbols.setdefault(name, []).append(node)
        if not isinstance(node, (ast.FunctionDef, ast.AsyncFunctionDef, ast.ClassDef)):
            if isinstance(node, ast.If) and "__main__" in ast.dump(node.test):
                continue
            top.append(node)
    info = (bindings, symbols, top, package, tree)
    _PARSED[(root, path)] = ((stat.st_mtime_ns, stat.st_size), info)
    return info


class Walk:
    """The reach of names from seeds, stage by stage: nodes are (module, name) with name TOP for a module's top level."""

    def __init__(self, root, stop, entry, stage_fns):
        self.root, self.stop, self.entry = root, stop, entry
        self.stage_fns = {fn for _s, fn in stage_fns}
        self.reached = {}           # node -> stage

    def info(self, module):
        path = None if module in self.stop else manifest.module_file(module, self.root)
        return (path, _info(path, self.root)) if path else (None, None)

    def resolve(self, module, name, depth=0):
        """The node a `module.name` use reaches (a re-export followed), or the module's TOP when the module defines no such name."""
        path, info = self.info(module)
        if path is None:
            return None
        if name in info[1]:
            return (module, name)
        if name in info[0] and depth < 5:
            target, symbol = info[0][name]
            return self.resolve(target, symbol, depth + 1) if symbol else (target, TOP)
        return (module, TOP)

    def edges(self, node):
        """The nodes reached by running `node`."""
        module, name = node
        path, info = self.info(module)
        if path is None:
            return []
        bindings, symbols, top, package, _tree = info
        statements = top if name == TOP else symbols.get(name, [])
        out = []
        if name == TOP:
            parent = module.rpartition(".")[0]
            if parent:
                out.append((parent, TOP))
        local = dict(bindings)
        for statement in statements:
            for sub in ast.walk(statement):
                if isinstance(sub, (ast.Import, ast.ImportFrom)):
                    bound = _bind(sub, package, self.root)
                    local.update(bound)
                    for target, symbol in bound.values():
                        out.append((target, TOP))          # an import runs the module's top level, it names no symbol of it
                    if isinstance(sub, ast.ImportFrom):
                        out.append((_absolute(sub, package), TOP))
        for statement in statements:
            skip = set()
            for sub in ast.walk(statement):
                if isinstance(sub, ast.Attribute) and isinstance(sub.value, ast.Name) and sub.value.id in local \
                        and local[sub.value.id][1] is None:
                    skip.add(id(sub.value))
                    out.append(self.resolve(local[sub.value.id][0], sub.attr))
                elif isinstance(sub, ast.Name) and id(sub) not in skip:
                    if module == self.entry and sub.id in self.stage_fns:
                        continue
                    if sub.id in symbols and not (module == self.entry and sub.id in self.stage_fns):
                        out.append((module, sub.id))
                    if sub.id in local:
                        target, symbol = local[sub.id]
                        out.append(self.resolve(target, symbol) if symbol else (target, TOP))
        return [n for n in out if n and n[0] not in self.stop]

    def run(self, stage, seeds):
        queue = list(seeds)
        while queue:
            node = queue.pop()
            if node in self.reached or self.info(node[0])[0] is None:
                continue
            self.reached[node] = stage
            queue += self.edges(node)


# One walk per unchanged code (FIX.814): plan() asks for the stages several times per run and the walk parses every module of the
# bake. The result is kept with the size and change time of every file it read and given again while none of them changed.
_WALKS = {}


def _stat(path):
    try:
        st = os.stat(path)
    except OSError:
        return None
    return (st.st_mtime_ns, st.st_size)


def module_stages(entry=ENTRY, root=manifest.ROOTS, stop=STOP, run_by_path=None):
    """{file under root: first stage that runs it}: the walk from the entry's top level and main() at `read` (and every function of the
    entry no one names), then each stage function in order. A kernel (.c/.cpp) beside native.py has native.py's stage."""
    return dict(_walked(entry, root, stop, run_by_path)[0])


def symbol_stages(entry=ENTRY, root=manifest.ROOTS, stop=STOP, run_by_path=None):
    return {file: dict(names) for file, names in _walked(entry, root, stop, run_by_path)[1].items()}


def _walked(entry=ENTRY, root=manifest.ROOTS, stop=STOP, run_by_path=None):
    """(module_stages()'s {file: stage}, {file: {symbol or TOP: stage}}), one walk kept while no file it read changed."""
    key = repr((entry, root, sorted(stop), sorted((RUN_BY_PATH if run_by_path is None else run_by_path).items())))
    kept = _WALKS.get(key)
    if kept is not None and all(_stat(f) == s for f, s in kept[0].items()):
        return kept[1]
    result = _walk_stages(entry, root, stop, run_by_path)
    read = set(result[0]) | {manifest.module_file(entry, root)}
    _WALKS[key] = ({f: _stat(f) for f in read if f}, result)
    return result


def _walk_stages(entry, root, stop, run_by_path):
    path = manifest.module_file(entry, root)
    info = _info(path, root)
    order = stage_functions(info[4])
    walk = Walk(root, stop, entry, order)
    called = set()
    for statement in [s for ns in info[1].values() for s in ns]:
        called.update(n.id for n in ast.walk(statement) if isinstance(n, ast.Name))
    walk.run(FIRST, [(entry, TOP)] + [(entry, n) for n in info[1] if n not in walk.stage_fns and (n == "main" or n not in called)])
    for stage, fn in order:
        walk.run(stage, [walk.resolve(entry, fn)])
    for module, (stage, _why) in (RUN_BY_PATH if run_by_path is None else run_by_path).items():
        file = manifest.module_file(module, root)
        if file:
            walk.run(stage, [(module, TOP)] + [(module, n) for n in _info(file, root)[1]])
    names = [FIRST] + [s for s, _f in order]
    ranked, symbols = {}, {}
    for (module, name), stage in walk.reached.items():
        file = manifest.module_file(module, root)
        symbols.setdefault(file, {})[name] = stage
        rank = (names.index(stage) + (1000 if name == TOP else 0), stage)      # a module only imported is the stage that imports it
        if file not in ranked or rank < ranked[file]:
            ranked[file] = rank
    result = {f: rank[1] for f, rank in ranked.items()}
    for kernel in manifest.kernels(list(result)):
        result[kernel] = result[os.path.join(os.path.dirname(kernel), "native.py")]
    return result, symbols


def stages(root=manifest.ROOTS, project=manifest.PROJECT):
    """{path under the project: stage} of the world bake's graph (bake_inputs.write(): `code_stages`)."""
    files = module_stages(ENTRY, root)
    return {os.path.relpath(f, project).replace(os.sep, "/"): s for f, s in sorted(files.items())}


def _bindings(text):
    """{name: normal dump of the statements binding it} and the module's other top level (imports, statements binding no name, the
    `__main__` block) as one dump under TOP, of a Python source (docstrings dropped, as the code key holds it)."""
    tree = manifest._strip_docstrings(ast.parse(text))
    out, top = {}, []
    for node in tree.body:
        names = [] if isinstance(node, (ast.Import, ast.ImportFrom)) else _stores(node)
        dump = ast.dump(node, annotate_fields=False)
        if not names:
            top.append(dump)
        for name in names:
            out[name] = out.get(name, "") + dump
    out[TOP] = "\n".join(top)
    return out


def changed_stage(rel, old_text, project=manifest.PROJECT, root=manifest.ROOTS):
    """FIX.880: the first stage that runs what changed in module `rel` (a path under the project) since `old_text`, by symbol: the
    earliest stage the walk reaches a changed function, class or constant in (a constant is reached by the module's top level, so at
    `read`). None (count the whole file, stages()) when the module's other top level changed, a changed name is one the walk never
    reaches (removed, dead, or called in a way the walk does not see), or nothing named changed. A verify() fix of the side stage
    starts at planes, not at the read stage the module's constants put the whole file in."""
    path = os.path.join(project, rel)
    try:
        with open(path) as handle:
            old, new = _bindings(old_text), _bindings(handle.read())
    except (OSError, SyntaxError, ValueError):
        return None
    if old.get(TOP) != new.get(TOP):
        return None
    names = [n for n in set(old) | set(new) if old.get(n) != new.get(n)]
    reached = _walked(ENTRY, root)[1].get(os.path.realpath(path)) or _walked(ENTRY, root)[1].get(path) or {}
    stages = [reached.get(n) for n in names]
    if not stages or None in stages:
        return None
    order = [FIRST] + [s for s, _f in stage_functions(_info(manifest.module_file(ENTRY, root), root)[4])]
    return min(stages, key=order.index)


def counts(mapping=None):
    """{stage: number of modules} in stage order."""
    mapping = mapping or stages()
    order = [FIRST] + [s for s, _f in stage_functions(_info(manifest.module_file(ENTRY), manifest.ROOTS)[4])]
    return {s: sum(1 for v in mapping.values() if v == s) for s in order}


if __name__ == "__main__":
    found = stages()
    print("modules per stage:", ", ".join("%s %d" % kv for kv in counts(found).items()))
    for path, stage in sorted(found.items(), key=lambda kv: (kv[1], kv[0])):
        print("%-11s %s" % (stage, path))
