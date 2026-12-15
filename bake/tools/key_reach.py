#!/usr/bin/env python3
from __future__ import annotations

import argparse
import ast
import builtins
import collections
import hashlib
import json
import os
import re
import subprocess
import sys
import tempfile

from bake.shared import step_rows

HERE = os.path.dirname(os.path.abspath(__file__))
PROJECT = os.path.dirname(os.path.dirname(HERE))
BODY, MAIN = "<body>", "<main>"
MODULE, NAMESPACE, FILES = "module", "namespace", "files"
BUILTINS = frozenset(dir(builtins)) | {"__file__", "__builtins__", "__class__"}
MODULE_ATTRS = frozenset(("__name__", "__file__", "__doc__", "__path__", "__spec__", "__package__"))
MUTATORS = frozenset(("append", "add", "update", "extend", "setdefault", "insert", "pop", "clear", "remove", "discard", "popitem",
                      "sort", "reverse", "appendleft"))
REFLECT = frozenset(("getattr", "setattr", "delattr", "vars", "dir", "hasattr"))
COMPS = (ast.ListComp, ast.SetComp, ast.DictComp, ast.GeneratorExp)
DEFS = (ast.FunctionDef, ast.AsyncFunctionDef, ast.ClassDef)
ROW_NAMES = frozenset(("NO_BYTES", "GODOT_CODE", "STOP", "BAKE_TOOLS", "TOOL_CODE"))
LITERAL_ROW_NAMES = ROW_NAMES | {"CODE", "CODE_STOP", "_SIDES", "STEP_CODE"}
DOTTED = re.compile(r"^[A-Za-z_]\w*(\.[A-Za-z_]\w*)+(:\w+)?$")
STRICT_ONLY = frozenset(("global_write",))
KEYS = ("file", "A", "A_module", "B", "B_module")
ENTRY_ALIASES = {"bake.tools.verify": "bake.verify"}
_SIDE_MEMO = (("bake.side_pieces.side_keys", "Memo"), ("bake.side_pieces.side_pieces", "candidates"))
_SIDE_CENSUS = (("bake.side_pieces.side_pieces", "open_gaps"), ("bake.side_pieces.side_pieces", "census_view"))
ENTRY_FUNCTIONS = {
    "facts": (("bake.facts.transform_facts", MAIN),),
    "people": (("bake.people.transform_people", MAIN),),
    "edges": (("bake.edges.transform_edges", MAIN),),
    "edge_land": (("bake.edge_land.transform_edge_land", MAIN),),
    "side_bank": (("bake.edge_land.side_banks", MAIN),),
    "planes": (("bake.planes.planes_faces_stage", "run"), ("bake.planes.planes_faces_stage", "in_a_process"), ("bake.planes.planes_faces_stage", MAIN)),
    "paint": (("bake.paint.paint_stage", MAIN),),
    "land": (("bake.world_bake", "land_stage"),),
    "surface": (("bake.world_bake", "fine_field_stage"),),
    "mountain": (("bake.mountain.field", "MountainField"),),
    "side_view": _SIDE_MEMO, "side_first": _SIDE_MEMO, "side_plan": _SIDE_MEMO, "side_laid": _SIDE_MEMO, "side_models": _SIDE_MEMO,
    "frame_land": (("bake.side_pieces.frame_land", "make_all"),), "frame_land_view": (("bake.side_pieces.frame_land", "make_all"),),
    "frame_storeys": (("bake.side_pieces.side_frames", "lay_storeys"),), "frame_storeys_view": (("bake.side_pieces.side_frames", "lay_storeys"),),
    "side_census": _SIDE_CENSUS, "side_census_view": _SIDE_CENSUS,
    "verify": (("bake.tools.verify", MAIN),),
}


def rows_of(project):
    with open(os.path.join(project, "bake", "shared", "manifest.py"), encoding="utf-8") as handle:
        tree = ast.parse(handle.read())
    env = {}

    def value(node):
        if isinstance(node, ast.Constant):
            return node.value
        if isinstance(node, (ast.Tuple, ast.List)):
            return tuple(value(e) for e in node.elts)
        if isinstance(node, ast.Dict):
            return {value(k): value(v) for k, v in zip(node.keys, node.values)}
        if isinstance(node, ast.Name):
            return env[node.id]
        if isinstance(node, ast.Subscript):
            return value(node.value)[value(node.slice)]
        if isinstance(node, ast.BinOp) and isinstance(node.op, ast.Add):
            return value(node.left) + value(node.right)
        if isinstance(node, ast.Call) and isinstance(node.func, ast.Name) and node.func.id == "StepCode":
            row = {"python": (), "stop": env.get("STOP", ())}
            for field, arg in zip(("python", "stop", "godot", "data"), node.args):
                row[field] = value(arg)
            for keyword in node.keywords:
                row[keyword.arg] = value(keyword.value)
            return row
        raise ValueError("manifest row not a literal: line %d" % node.lineno)

    declared = os.path.exists(os.path.join(project, step_rows.FOLDERS))
    names = ROW_NAMES if declared else LITERAL_ROW_NAMES
    if declared:
        env["NO_BYTES"] = step_rows.runner(step_rows.read(project))
        names = names - {"NO_BYTES"}
    for stmt in tree.body:
        if isinstance(stmt, ast.Assign) and len(stmt.targets) == 1 and isinstance(stmt.targets[0], ast.Name) and stmt.targets[0].id in names:
            env[stmt.targets[0].id] = value(stmt.value)
    rows = {}
    tables = [env["TOOL_CODE"]] if declared else [env["STEP_CODE"], env["TOOL_CODE"]]
    for table in tables:
        for name, row in table.items():
            rows[name] = (tuple(row["python"]), tuple(row["stop"]))
    if declared:
        doc = step_rows.read(project)
        codes = step_rows.codes(doc)
        for name, record in step_rows.rows(doc).items():
            python, extra = step_rows.row_of(record, codes)
            rows[name] = (python, tuple(extra) + tuple(env["STOP"]))
    return rows


def no_bytes_of(project):
    if os.path.exists(os.path.join(project, step_rows.FOLDERS)):
        return step_rows.runner(step_rows.read(project))
    with open(os.path.join(project, "bake", "shared", "manifest.py"), encoding="utf-8") as handle:
        tree = ast.parse(handle.read())
    for stmt in tree.body:
        if isinstance(stmt, ast.Assign) and isinstance(stmt.targets[0], ast.Name) and stmt.targets[0].id == "NO_BYTES" and isinstance(stmt.value, ast.Tuple):
            return tuple(e.value for e in stmt.value.elts if isinstance(e, ast.Constant))
    return ()


def rows_in(rows, project):
    extra = no_bytes_of(project)
    return {step: (python, stop + tuple(n for n in extra if n not in stop and n not in python and ENTRY_ALIASES.get(python[0]) != n))
            for step, (python, stop) in rows.items()}


def strip_docstrings(tree):
    for node in ast.walk(tree):
        if isinstance(node, (ast.Module,) + DEFS):
            body = node.body
            if body and isinstance(body[0], ast.Expr) and isinstance(body[0].value, ast.Constant) and isinstance(body[0].value.value, str):
                node.body = body[1:] or [ast.Pass()]
    return tree


def is_main_guard(stmt):
    if not isinstance(stmt, ast.If) or not isinstance(stmt.test, ast.Compare) or len(stmt.test.comparators) != 1:
        return False
    sides = (stmt.test.left, stmt.test.comparators[0])
    return any(isinstance(s, ast.Name) and s.id == "__name__" for s in sides) and any(isinstance(s, ast.Constant) and s.value == "__main__" for s in sides)


def simple_targets(stmt):
    targets = stmt.targets if isinstance(stmt, ast.Assign) else [stmt.target]
    names = []
    for target in targets:
        parts = target.elts if isinstance(target, (ast.Tuple, ast.List)) else [target]
        for part in parts:
            if not isinstance(part, ast.Name):
                return None
            names.append(part.id)
    return names


def peel(node):
    chain = []
    while isinstance(node, ast.Attribute):
        chain.append(node.attr)
        node = node.value
    return chain[::-1], node


def argument_names(arguments):
    names = [a.arg for a in arguments.posonlyargs + arguments.args + arguments.kwonlyargs]
    return names + [a.arg for a in (arguments.vararg, arguments.kwarg) if a is not None]


class Module:
    def __init__(self, tree, path):
        self.path = path
        self.rel = os.path.relpath(path, tree.project).replace(os.sep, "/")
        root = tree.root_of(path)
        package = os.path.relpath(os.path.dirname(path), root).replace(os.sep, ".")
        self.package = "" if package == "." else package
        stem = os.path.splitext(os.path.basename(path))[0]
        self.is_package = stem == "__init__"
        self.dotted = self.package if self.is_package else ".".join(p for p in (self.package, stem) if p)
        self.parent = self.dotted.rpartition(".")[0]
        with open(path, "rb") as handle:
            source = handle.read()
        self.ast = strip_docstrings(ast.parse(source, path))
        self.file_hash = hashlib.sha1(ast.dump(self.ast, annotate_fields=False).encode()).hexdigest()
        self.units = {BODY: []}
        self.kinds = {BODY: "body"}
        self.owner = {}
        self.bindings = {}
        self.star = []
        self.file_imports = []
        for node in ast.walk(self.ast):
            if isinstance(node, (ast.Import, ast.ImportFrom)):
                self.file_imports += self.import_names(node)[1]
        for stmt in self.ast.body:
            self.place(stmt)
        self.hashes = {name: hashlib.sha1("\n".join(ast.dump(n, annotate_fields=False) for n in nodes).encode()).hexdigest()
                       for name, nodes in self.units.items()}

    def import_names(self, stmt):
        bound, modules = [], []
        if isinstance(stmt, ast.Import):
            for alias in stmt.names:
                modules.append(alias.name)
                if alias.asname:
                    bound.append((alias.asname, ("module", alias.name)))
                else:
                    bound.append((alias.name.split(".")[0], ("module", alias.name.split(".")[0])))
            return bound, modules
        base = stmt.module or ""
        if stmt.level:
            parts = self.package.split(".") if self.package else []
            if stmt.level > 1:
                parts = parts[:len(parts) - (stmt.level - 1)]
            base = ".".join(parts + ([base] if base else []))
        if base:
            modules.append(base)
        for alias in stmt.names:
            if alias.name == "*":
                bound.append(("*", ("star", base)))
                continue
            modules.append((base + "." if base else "") + alias.name)
            bound.append((alias.asname or alias.name, ("from", base, alias.name)))
        return bound, modules

    def bind(self, name, binder):
        if name == "*":
            self.star.append(binder[1])
            return
        held = self.bindings.setdefault(name, [])
        if binder not in held:
            held.append(binder)

    def unit(self, names, kind, stmt):
        owner = next((self.owner[n] for n in names if n in self.owner), names[0])
        self.units.setdefault(owner, []).append(stmt)
        self.kinds.setdefault(owner, kind)
        for name in names:
            self.owner.setdefault(name, owner)
            self.bind(name, ("unit", self.owner[name]))
            if self.owner[name] != owner:
                self.units[self.owner[name]].append(stmt)

    def place(self, stmt):
        if isinstance(stmt, DEFS):
            self.unit([stmt.name], "class" if isinstance(stmt, ast.ClassDef) else "def", stmt)
        elif isinstance(stmt, (ast.Assign, ast.AnnAssign, ast.AugAssign)) and simple_targets(stmt):
            self.unit(simple_targets(stmt), "assign", stmt)
        elif isinstance(stmt, (ast.Import, ast.ImportFrom)):
            self.units[BODY].append(stmt)
            for name, binder in self.import_names(stmt)[0]:
                self.bind(name, binder)
        elif is_main_guard(stmt):
            self.units.setdefault(MAIN, []).append(stmt)
            self.kinds[MAIN] = "main"
            self.bind_inside(stmt, MAIN)
        else:
            self.units[BODY].append(stmt)
            self.bind_inside(stmt, BODY)

    def bind_inside(self, stmt, owner):
        stack = [stmt]
        while stack:
            node = stack.pop()
            if isinstance(node, DEFS):
                self.bind(node.name, ("unit", owner))
                continue
            if isinstance(node, (ast.Lambda,) + COMPS):
                continue
            if isinstance(node, (ast.Import, ast.ImportFrom)):
                for name, binder in self.import_names(node)[0]:
                    self.bind(name, binder)
                continue
            if isinstance(node, ast.Name) and not isinstance(node.ctx, ast.Load):
                self.bind(node.id, ("unit", owner))
            stack.extend(ast.iter_child_nodes(node))

    def definitions(self):
        return [name for name in self.units if name not in (BODY, MAIN)]


def bound_names(module, nodes, arguments=()):
    names = {a: [None] for a in arguments}
    declared = set()
    stack = list(nodes)
    while stack:
        node = stack.pop()
        if isinstance(node, DEFS):
            names.setdefault(node.name, []).append(None)
            continue
        if isinstance(node, (ast.Lambda,) + COMPS):
            continue
        if isinstance(node, (ast.Global, ast.Nonlocal)):
            declared.update((isinstance(node, ast.Global), name) for name in node.names)
            continue
        if isinstance(node, (ast.Import, ast.ImportFrom)):
            for name, binder in module.import_names(node)[0]:
                names.setdefault(name, []).append(binder)
            continue
        if isinstance(node, ast.Name):
            if not isinstance(node.ctx, ast.Load):
                names.setdefault(node.id, []).append(None)
            continue
        if isinstance(node, ast.ExceptHandler) and node.name:
            names.setdefault(node.name, []).append(None)
        if isinstance(node, (ast.MatchAs, ast.MatchStar)) and node.name:
            names.setdefault(node.name, []).append(None)
        if isinstance(node, ast.MatchMapping) and node.rest:
            names.setdefault(node.rest, []).append(None)
        stack.extend(ast.iter_child_nodes(node))
    for _, name in declared:
        names.pop(name, None)
    return names, {name for is_global, name in declared if is_global}


class Walker:
    def __init__(self, tree, module):
        self.tree, self.module = tree, module
        self.scopes = []
        self.edges = set()
        self.imports = set()
        self.fallbacks = []
        self.notes = []
        self.writes = set()
        self.decorated = False
        self.reflect = None

    def run(self, nodes):
        for node in nodes:
            self.visit(node)
        return self

    def visit(self, node):
        method = getattr(self, "on_" + type(node).__name__, None)
        if method is not None:
            method(node)
        else:
            self.children(node)

    def children(self, node):
        for child in ast.iter_child_nodes(node):
            self.visit(child)

    def fallback(self, kind, module, node):
        self.fallbacks.append((kind, module.rel, self.module.rel, getattr(node, "lineno", 0)))

    def note(self, kind, node):
        self.notes.append((kind, self.module.rel, getattr(node, "lineno", 0)))

    def lookup(self, name):
        for scope in reversed(self.scopes):
            kind, names, declared = scope
            if kind == "class" and scope is not self.scopes[-1]:
                continue
            if name in declared:
                return None
            if name in names:
                return names[name]
        return None

    def declared_global(self, name):
        for kind, names, declared in reversed(self.scopes):
            if kind == "class":
                continue
            if name in declared:
                return True
            if name in names:
                return False
        return False

    def scoped(self, kind, names, declared, nodes):
        self.scopes.append((kind, names, declared))
        for node in nodes:
            self.visit(node)
        self.scopes.pop()

    def head(self, node):
        before = len(self.edges)
        for decorator in node.decorator_list:
            self.visit(decorator)
        if not self.scopes and len(self.edges) > before:
            self.decorated = True

    def on_FunctionDef(self, node):
        self.head(node)
        self.defaults(node.args)
        if node.returns is not None:
            self.visit(node.returns)
        names, declared = bound_names(self.module, node.body, argument_names(node.args))
        self.scoped("function", names, declared, node.body)

    on_AsyncFunctionDef = on_FunctionDef

    def defaults(self, arguments):
        for default in arguments.defaults + [d for d in arguments.kw_defaults if d is not None]:
            self.visit(default)
        for argument in arguments.posonlyargs + arguments.args + arguments.kwonlyargs + [a for a in (arguments.vararg, arguments.kwarg) if a]:
            if argument.annotation is not None:
                self.visit(argument.annotation)

    def on_Lambda(self, node):
        self.defaults(node.args)
        self.scoped("function", {a: [None] for a in argument_names(node.args)}, set(), [node.body])

    def on_ClassDef(self, node):
        self.head(node)
        for base in node.bases + [k.value for k in node.keywords]:
            self.visit(base)
        names, declared = bound_names(self.module, node.body)
        self.scoped("class", names, declared, node.body)

    def comprehension(self, node, results):
        self.visit(node.generators[0].iter)
        names = {n.id: [None] for g in node.generators for n in ast.walk(g.target) if isinstance(n, ast.Name)}
        rest = [g.iter for g in node.generators[1:]] + [c for g in node.generators for c in g.ifs]
        self.scoped("function", names, set(), rest + results)

    def on_ListComp(self, node):
        self.comprehension(node, [node.elt])

    on_SetComp = on_GeneratorExp = on_ListComp

    def on_DictComp(self, node):
        self.comprehension(node, [node.key, node.value])

    def on_Import(self, node):
        bound, modules = self.module.import_names(node)
        for name in modules:
            module = self.tree.module(name)
            if module is not None:
                self.imports.add(module.rel)
        for name, binder in bound:
            if name == "*":
                module = self.tree.module(binder[1])
                if module is not None:
                    self.fallback("star_import", module, node)

    on_ImportFrom = on_Import

    def on_Name(self, node):
        if isinstance(node.ctx, ast.Load):
            self.use(node.id, [], node)
        elif self.declared_global(node.id):
            self.note("global_write", node)
            for binder in self.module.bindings.get(node.id, ()):
                if binder[0] == "unit":
                    self.edges.add((self.module.rel, binder[1]))
                    self.writes.add((self.module.rel, binder[1]))
            self.fallback("global_write", self.module, node)

    def on_Attribute(self, node):
        chain, root = peel(node)
        if isinstance(root, ast.Name) and isinstance(root.ctx, ast.Load):
            if root.id == "sys" and chain[:1] == ["modules"] and self.lookup("sys") is None:
                self.note("sys_modules_unbounded", node)
                self.fallback("sys_modules", self.module, node)
            self.use(root.id, chain, node, store=not isinstance(node.ctx, ast.Load))
        else:
            self.visit(root)

    def on_Subscript(self, node):
        value = node.value
        if isinstance(value, ast.Attribute) and value.attr == "modules" and isinstance(value.value, ast.Name) and value.value.id == "sys":
            key = node.slice
            if isinstance(key, ast.Name) and key.id == "__name__":
                self.fallback("sys_modules", self.module, node)
            elif isinstance(key, ast.Constant) and isinstance(key.value, str):
                module = self.tree.module(key.value)
                if module is not None:
                    self.fallback("sys_modules", module, node)
            else:
                self.note("sys_modules_unbounded", node)
                self.fallback("sys_modules", self.module, node)
                self.visit(key)
            return
        if isinstance(node.ctx, ast.Load):
            self.visit(value)
        else:
            self.mutated(value)
        self.visit(node.slice)

    def mutated(self, node, method=None):
        while isinstance(node, ast.Subscript):
            self.visit(node.slice)
            node = node.value
            method = None
        chain, root = peel(node)
        if isinstance(root, ast.Name):
            self.use(root.id, chain, node, mutate=True, method=method)
        else:
            self.visit(node)

    def plain_builtin(self, name):
        return name is not None and self.lookup(name) is None and name not in self.module.bindings and name in BUILTINS

    def on_Call(self, node):
        func = node.func
        name = func.id if isinstance(func, ast.Name) else None
        attr = func.attr if isinstance(func, ast.Attribute) else None
        if self.plain_builtin(name):
            if name in REFLECT:
                if node.args:
                    self.reflect = "getattr"
                    self.visit(node.args[0])
                    self.reflect = None
                    literal = len(node.args) > 1 and isinstance(node.args[1], ast.Constant)
                    if name in ("getattr", "setattr", "delattr") and not literal:
                        self.note("getattr_dynamic_name", node)
                    for arg in node.args[1:]:
                        self.visit(arg)
                elif name in ("vars", "dir"):
                    self.fallback("globals", self.module, node)
                for keyword in node.keywords:
                    self.visit(keyword.value)
                return
            if name == "globals":
                self.fallback("globals", self.module, node)
            if name in ("eval", "exec", "compile"):
                self.fallback("eval_exec", self.module, node)
            if name == "__import__":
                self.dynamic_import(node)
        if attr == "import_module" or name == "import_module":
            self.dynamic_import(node)
        if attr in ("load", "loads") and isinstance(func.value, ast.Name) and func.value.id in ("pickle", "marshal", "cPickle"):
            self.note("pickle_load", node)
        if attr == "__subclasses__":
            self.note("subclasses", node)
        if attr in MUTATORS:
            self.mutated(func.value, attr)
            for arg in node.args + [k.value for k in node.keywords]:
                self.visit(arg)
            return
        self.children(node)

    def dynamic_import(self, node):
        first = node.args[0] if node.args else None
        if isinstance(first, ast.Constant) and isinstance(first.value, str):
            module = self.tree.module(first.value)
            if module is not None:
                self.fallback("dynamic_import", module, node)
        else:
            self.note("dynamic_import_unbounded", node)
            self.fallback("dynamic_import", self.module, node)

    def on_Constant(self, node):
        text = node.value
        if not isinstance(text, str) or not 3 < len(text) < 160 or " " in text:
            return
        module = None
        if text.endswith(".py"):
            for base in ("", "tools", "bake"):
                path = os.path.join(self.tree.project, base, text)
                if os.path.isfile(path):
                    module = self.tree.module_at(path)
                    break
        elif DOTTED.match(text):
            module = self.tree.module(text.split(":")[0])
        if module is self.module:
            self.note("own_file_named", node)
            if MAIN in module.units:
                self.edges.add((module.rel, MAIN))
        elif module is not None:
            self.fallback("string_reference", module, node)

    def use(self, name, chain, node, store=False, mutate=False, method=None):
        entry = self.lookup(name)
        if entry is not None:
            binders = [b for b in entry if b is not None]
            targets = [t for b in binders for t in self.tree.target(self.module, b, frozenset())]
            mixed = len(binders) < len(entry)
        else:
            if name not in self.module.bindings:
                if name in BUILTINS or name in MODULE_ATTRS:
                    return
                if self.module.star:
                    for star in self.module.star:
                        module = self.tree.module(star)
                        if module is not None:
                            self.fallback("star_import", module, node)
                    return
                self.note("unresolved_name", node)
                return
            targets = self.tree.resolve(self.module, name, frozenset())
            mixed = len({b[0] == "unit" for b in self.module.bindings[name]}) > 1
        for target in targets:
            if mixed and target[0] == "module":
                self.fallback("rebound_import", target[1], node)
            self.follow(target, chain, node, store, mutate, method)

    def follow(self, target, chain, node, store, mutate, method=None):
        kind = target[0]
        if kind == "unit":
            self.edges.add(target[1])
            if mutate or (store and chain):
                self.writes.add(target[1])
            return
        module = target[1]
        if kind == "missing":
            self.fallback("unresolved_attribute", module, node)
            return
        if kind == "star":
            self.fallback("star_import", module, node)
            return
        self.imports.add(module.rel)
        if not chain and method is not None:
            chain, mutate = [method], False
        if not chain:
            self.fallback(self.reflect or "module_object_escapes", module, node)
            return
        head, rest = chain[0], chain[1:]
        if head in MODULE_ATTRS:
            return
        if head == "__dict__":
            self.fallback("getattr", module, node)
            return
        if store and not rest:
            self.fallback("monkeypatch", module, node)
            return
        for following in self.tree.resolve(module, head, frozenset()):
            self.follow(following, rest, node, store, mutate, method)


class Tree:
    def __init__(self, project):
        self.project = os.path.abspath(project)
        self.roots = (os.path.join(self.project, "tools"), self.project)
        self.files = {}
        self.by_path = {}
        self.by_rel = {}
        self.walks = {}
        self.wholes = {}
        self.closures = {}

    def root_of(self, path):
        held = [base for base in self.roots if os.path.commonpath([os.path.abspath(path), base]) == base]
        return max(held, key=len) if held else self.roots[0]

    def module_file(self, name):
        if name not in self.files:
            found = None
            if name and all(part.isidentifier() for part in name.split(".")):
                for base in self.roots:
                    path = os.path.join(base, *name.split("."))
                    for candidate in (path + ".py", os.path.join(path, "__init__.py")):
                        if found is None and os.path.isfile(candidate):
                            found = candidate
            self.files[name] = found
        return self.files[name]

    def module_at(self, path):
        path = os.path.abspath(path)
        if path not in self.by_path:
            module = Module(self, path)
            self.by_path[path] = module
            self.by_rel[module.rel] = module
        return self.by_path[path]

    def module(self, name):
        path = self.module_file(name)
        return self.module_at(path) if path else None

    def resolve(self, module, attr, seen):
        binders = module.bindings.get(attr)
        if binders is None:
            sub = self.module(module.dotted + "." + attr) if module.is_package else None
            if sub is not None:
                return [("module", sub)]
            stars = [self.module(s) for s in module.star]
            if any(stars):
                return [("star", s) for s in stars if s is not None]
            return [("missing", module)]
        seen = seen | {(module.rel, attr)}
        return [t for binder in binders for t in self.target(module, binder, seen)]

    def target(self, module, binder, seen):
        if binder[0] == "unit":
            return [("unit", (module.rel, binder[1]))]
        if binder[0] == "module":
            found = self.module(binder[1])
            return [("module", found)] if found is not None else []
        base, name = binder[1], binder[2]
        sub = self.module((base + "." if base else "") + name)
        if sub is not None:
            return [("module", sub)]
        found = self.module(base)
        if found is None or (found.rel, name) in seen:
            return []
        return self.resolve(found, name, seen)

    def walk(self, uid):
        if uid not in self.walks:
            module = self.by_rel[uid[0]]
            self.walks[uid] = Walker(self, module).run(module.units[uid[1]])
        return self.walks[uid]

    def closure(self, names, stop=frozenset()):
        key = (tuple(names), stop)
        if key not in self.closures:
            seen = {}
            stack = list(names)
            while stack:
                name = stack.pop()
                module = self.module(name)
                if module is None or module.rel in seen or module.rel in stop:
                    continue
                seen[module.rel] = module
                if module.parent:
                    stack.append(module.parent)
                stack += module.file_imports
            self.closures[key] = seen
        return self.closures[key]

    def stop_set(self, names):
        return frozenset(m.rel for m in (self.module(n) for n in names) if m is not None)

    def namespace(self, module, stop):
        seen = {module.rel: module}
        stack = [module]
        names = set()
        while stack:
            member = stack.pop()
            for binders in member.bindings.values():
                for binder in binders:
                    if binder[0] == "unit":
                        continue
                    for target in self.target(member, binder, frozenset()):
                        if target[0] == "unit":
                            names.add(target[1])
                        elif target[0] == "module" and target[1].rel not in seen and target[1].rel not in stop:
                            seen[target[1].rel] = target[1]
                            stack.append(target[1])
        return seen, names

    def whole(self, rel, mode, main, stop):
        key = (rel, mode, main, stop)
        if key not in self.wholes:
            module = self.by_rel[rel]
            out = set()
            if mode == FILES:
                members = self.closure([module.dotted], stop).values()
            elif mode == NAMESPACE:
                found, names = self.namespace(module, stop)
                members = found.values()
                out |= names
            else:
                members = [module]
                for binders in module.bindings.values():
                    for binder in binders:
                        if binder[0] == "from":
                            out.update(t[1] for t in self.target(module, binder, frozenset()) if t[0] == "unit")
            for member in members:
                out.update((member.rel, name) for name in member.units if name != MAIN)
            if main and MAIN in module.units:
                out.add((rel, MAIN))
            self.wholes[key] = out
        return self.wholes[key]

    def edges(self, uid, mode=NAMESPACE, body_out=True, fallbacks=True, stop=frozenset()):
        rel, name = uid
        module = self.by_rel[rel]
        if name == BODY and not body_out:
            return set()
        walk = self.walk(uid)
        out = set(walk.edges)
        out.update((m, BODY) for m in walk.imports)
        out.add((rel, BODY))
        if name == BODY:
            parent = self.module(module.parent) if module.parent else None
            if parent is not None:
                out.add((parent.rel, BODY))
            for other in module.definitions():
                kind = module.kinds[other]
                if kind in ("def", "class") and self.walk((rel, other)).decorated:
                    out.add((rel, other))
                elif mode == FILES and kind == "assign" and self.import_time_call((rel, other)):
                    out.add((rel, other))
        if fallbacks:
            for kind, target, _, _ in walk.fallbacks:
                if kind in STRICT_ONLY and mode != FILES:
                    continue
                out |= self.whole(target, mode, kind == "string_reference", stop)
        return out

    def import_time_call(self, uid):
        module = self.by_rel[uid[0]]
        if not any(isinstance(n, ast.Call) for stmt in module.units[uid[1]] for n in ast.walk(stmt)):
            return False
        return any(self.by_rel[r].kinds.get(n) in ("def", "class") for r, n in self.walk(uid).edges)

    def reach(self, entries, stop=frozenset(), mode=NAMESPACE, body_out=True, fallbacks=True):
        seen = set()
        stack = list(entries)
        while stack:
            uid = stack.pop()
            if uid in seen or uid[0] in stop:
                continue
            module = self.by_rel.get(uid[0])
            if module is None or uid[1] not in module.units:
                continue
            seen.add(uid)
            stack.extend(self.edges(uid, mode, body_out, fallbacks, stop))
        return seen

    def entries(self, row, step=None, exact=False):
        python, _ = row
        if exact and step in ENTRY_FUNCTIONS:
            found = []
            for dotted, name in ENTRY_FUNCTIONS[step]:
                module = self.module(dotted) or self.module(ENTRY_ALIASES.get(dotted, ""))
                if module is None or name not in module.units:
                    found = None
                    break
                found.append((module.rel, name))
            if found:
                return found, True
        out = []
        for dotted in python:
            module = self.module(dotted) or self.module(ENTRY_ALIASES.get(dotted, ""))
            if module is not None:
                out += [(module.rel, name) for name in module.units]
        return out, False

    def row_files(self, row):
        python, stop = row
        names = [n if self.module(n) is not None else ENTRY_ALIASES.get(n, n) for n in python]
        return self.closure(names, self.stop_set(stop))

    def file_key(self, row):
        files = self.row_files(row)
        return hashlib.sha1("".join("%s %s\n" % (rel, files[rel].file_hash) for rel in sorted(files)).encode()).hexdigest()

    def key_of(self, reached):
        lines = sorted("%s::%s %s" % (rel, name, self.by_rel[rel].hashes[name]) for rel, name in reached)
        return hashlib.sha1("\n".join(lines).encode()).hexdigest()

    def universe(self, rows):
        out = {}
        for row in rows.values():
            out.update(self.row_files(row))
        return out


def definitions(reached):
    return {uid for uid in reached if uid[1] not in (BODY, MAIN)}


def step_report(tree, rows):
    table = []
    groups = collections.OrderedDict()
    for step, row in rows.items():
        groups.setdefault((row, ENTRY_FUNCTIONS.get(step)), []).append(step)
    for (row, _), steps in groups.items():
        stop = tree.stop_set(row[1])
        files = tree.row_files(row)
        today = sum(len(m.definitions()) for m in files.values())
        line = {"steps": steps, "entry": list(row[0]), "files": len(files), "definitions": today}
        for label, exact in (("A", False), ("B", True)):
            entries, pinned = tree.entries(row, steps[0], exact)
            for mode in (MODULE, NAMESPACE, FILES):
                full = tree.reach(entries, stop, mode)
                no_fallback = tree.reach(entries, stop, mode, fallbacks=False)
                no_body = tree.reach(entries, stop, mode, body_out=False)
                reached = definitions(full)
                line[label + "_" + mode] = {
                    "pinned": pinned,
                    "definitions": len(reached),
                    "files": len({rel for rel, _ in reached}),
                    "bodies": len({rel for rel, name in full if name == BODY}),
                    "from_fallbacks": round(1 - len(definitions(no_fallback)) / max(1, len(reached)), 3),
                    "only_through_bodies": round(1 - len(definitions(no_body)) / max(1, len(reached)), 3),
                    "outside_file_key": sorted({rel for rel, _ in full} - set(files)),
                }
        table.append(line)
    return table


def all_units(tree, rows):
    return [(rel, name) for rel, module in sorted(tree.universe(rows).items()) for name in module.units]


def fallback_report(tree, rows):
    counts = collections.Counter()
    places = collections.defaultdict(list)
    notes = collections.Counter()
    note_places = collections.defaultdict(list)
    tables = 0
    decorated = []
    import_calls = 0
    for uid in all_units(tree, rows):
        walk = tree.walk(uid)
        module = tree.by_rel[uid[0]]
        kind = module.kinds[uid[1]]
        if kind == "assign" and sum(1 for r, n in walk.edges if tree.by_rel[r].kinds.get(n) == "def") >= 2:
            tables += 1
        if kind in ("def", "class") and walk.decorated:
            decorated.append("%s %s" % uid)
        if kind == "assign" and tree.import_time_call(uid):
            import_calls += 1
        for name, target, source, line in walk.fallbacks:
            counts[name] += 1
            places[name].append("%s:%d -> %s" % (source, line, target))
        for name, source, line in walk.notes:
            notes[name] += 1
            note_places[name].append("%s:%d" % (source, line))
    main_guards = sorted(rel for rel, module in tree.universe(rows).items() if MAIN in module.units)
    return {"fallbacks": dict(counts), "examples": {k: v[:6] for k, v in places.items()}, "all_places": places,
            "notes": dict(notes), "note_examples": {k: v[:6] for k, v in note_places.items()},
            "function_tables": tables, "import_time_registrations": decorated, "import_time_calls": import_calls,
            "main_guards": len(main_guards)}


def offenders(tree, rows, top=10):
    scores = collections.Counter()
    sites = collections.defaultdict(set)
    groups = collections.OrderedDict()
    for step, row in rows.items():
        groups.setdefault((row, ENTRY_FUNCTIONS.get(step)), step)
    per_step = collections.defaultdict(dict)
    for (row, _), step in groups.items():
        stop = tree.stop_set(row[1])
        entries, _ = tree.entries(row, step, True)
        full = tree.reach(entries, stop)
        used = set()
        for uid in full:
            for kind, target, source, line in tree.walk(uid).fallbacks:
                if kind not in STRICT_ONLY:
                    used.add((kind, target))
                    sites[(kind, target)].add("%s:%d" % (source, line))
        base = len(definitions(full))
        for record in used:
            lost = base - len(definitions(reach_without(tree, entries, stop, record)))
            scores[record] += lost
            per_step[record][step] = lost
    return [{"kind": r[0], "pulls": r[1], "sites": len(sites[r]), "at": sorted(sites[r])[:4], "definitions_over_step_groups": n,
             "by_step": per_step[r]} for r, n in scores.most_common(top)]


def reach_without(tree, entries, stop, record):
    seen = set()
    stack = list(entries)
    while stack:
        uid = stack.pop()
        if uid in seen or uid[0] in stop:
            continue
        module = tree.by_rel.get(uid[0])
        if module is None or uid[1] not in module.units:
            continue
        seen.add(uid)
        out = tree.edges(uid, fallbacks=False, stop=stop)
        for other in tree.walk(uid).fallbacks:
            if other[0] in STRICT_ONLY or (other[0], other[1]) == (record[0], record[1]):
                continue
            out |= tree.whole(other[1], NAMESPACE, other[0] == "string_reference", stop)
        stack.extend(out)
    return seen


def components(nodes, edges_of):
    index, low, on_stack, order, out = {}, {}, set(), [], []
    for start in nodes:
        if start in index:
            continue
        work = [(start, iter(edges_of(start)))]
        index[start] = low[start] = len(index)
        order.append(start)
        on_stack.add(start)
        while work:
            node, following = work[-1]
            advanced = False
            for other in following:
                if other not in index:
                    index[other] = low[other] = len(index)
                    order.append(other)
                    on_stack.add(other)
                    work.append((other, iter(edges_of(other))))
                    advanced = True
                    break
                if other in on_stack:
                    low[node] = min(low[node], index[other])
            if advanced:
                continue
            work.pop()
            if work:
                low[work[-1][0]] = min(low[work[-1][0]], low[node])
            if low[node] == index[node]:
                group = []
                while True:
                    member = order.pop()
                    on_stack.discard(member)
                    group.append(member)
                    if member == node:
                        break
                out.append(group)
    return out


def ring_report(tree, rows, candidates=120):
    nodes = [uid for uid in all_units(tree, rows) if uid[1] != MAIN]
    valid = set(nodes)
    out = {}
    graphs = {}
    for label, options in (("full", {}), ("no_fallbacks", {"fallbacks": False}), ("no_body_edges", {"body_out": False}),
                           ("no_fallbacks_no_body_edges", {"fallbacks": False, "body_out": False}), ("fallback_module", {"mode": MODULE}),
                           ("fallback_files", {"mode": FILES})):
        graph = {uid: [o for o in tree.edges(uid, **options) if o in valid and o != uid] for uid in nodes}
        graphs[label] = graph
        groups = sorted(components(nodes, graph.__getitem__), key=len, reverse=True)
        largest = groups[0]
        out[label] = {"largest": len(largest), "definitions": len(definitions(largest)), "bodies": sum(1 for u in largest if u[1] == BODY),
                      "files": len({rel for rel, _ in largest}), "next": [len(g) for g in groups[1:6]]}
    file_graph = {rel: [m.rel for m in (tree.module(n) for n in module.file_imports + [module.parent]) if m is not None and m.rel in tree.universe(rows)]
                  for rel, module in tree.universe(rows).items()}
    out["file_level"] = {"largest": max(len(g) for g in components(list(file_graph), file_graph.__getitem__))}
    for label in ("full", "no_fallbacks"):
        graph = graphs[label]
        largest = set(max(components(nodes, graph.__getitem__), key=len))
        inside = {u: [o for o in graph[u] if o in largest] for u in largest}
        indegree = collections.Counter(o for u in inside for o in inside[u])
        ranked = sorted(largest, key=lambda u: indegree[u] * len(inside[u]), reverse=True)[:candidates]
        holders = []
        for uid in ranked:
            rest = [u for u in largest if u != uid]
            left = max((len(g) for g in components(rest, lambda u, uid=uid: [o for o in inside[u] if o != uid])), default=0)
            holders.append({"unit": "%s %s" % uid, "in": indegree[uid], "out": len(inside[uid]), "largest_without": left})
        holders.sort(key=lambda h: h["largest_without"])
        out[label]["holders"] = holders[:15]
        by_file = collections.Counter(rel for rel, _ in largest)
        out[label]["by_file"] = by_file.most_common(15)
    return out


def git(project, *arguments):
    return subprocess.run(("git", "-C", project) + arguments, check=True, capture_output=True, text=True).stdout


def checkout(project, sha, scratch):
    folder = os.path.join(scratch, sha[:12])
    if not os.path.isdir(folder):
        os.makedirs(folder)
        archive = subprocess.Popen(("git", "-C", project, "archive", sha, "bake", "tools"), stdout=subprocess.PIPE)
        subprocess.run(("tar", "-x", "-C", folder), stdin=archive.stdout, check=True)
        archive.wait()
    return folder


def step_keys(tree, rows):
    out = {}
    held = {}
    for step, row in rows.items():
        if not any(tree.module(n) or tree.module(ENTRY_ALIASES.get(n, "")) for n in row[0]):
            continue
        group = (row, ENTRY_FUNCTIONS.get(step))
        if group not in held:
            stop = tree.stop_set(row[1])
            whole, _ = tree.entries(row)
            exact, pinned = tree.entries(row, step, True)
            held[group] = {"file": tree.file_key(row), "A": tree.key_of(tree.reach(whole, stop)), "A_module": tree.key_of(tree.reach(whole, stop, MODULE)),
                           "B": tree.key_of(tree.reach(exact, stop)), "B_module": tree.key_of(tree.reach(exact, stop, MODULE)), "pinned": pinned}
        out[step] = held[group]
    return out


def changed_units(before, after):
    out = []
    for rel in sorted(set(before) | set(after)):
        a, b = before.get(rel, {}), after.get(rel, {})
        out += ["%s %s" % (rel, name) for name in sorted(set(a) | set(b)) if a.get(name) != b.get(name)]
    return out


def history_report(project, rows, ref, wanted, scratch, scan=400, offset=0):
    states = {}
    kept = os.path.join(scratch, "commits.json")
    done = {}
    if os.path.isfile(kept):
        with open(kept, encoding="utf-8") as handle:
            done = json.load(handle)

    def state_of(sha):
        if sha not in states:
            tree = Tree(checkout(project, sha, scratch))
            own = rows_in(rows, tree.project)
            hashes = {rel: module.hashes for rel, module in tree.universe(own).items()}
            states[sha] = [hashes, None, tree, own]
        return states[sha]

    commits = []
    for sha in git(project, "log", "--no-merges", "--format=%H", "-%d" % scan, ref, "--", "bake", "tools").split()[offset:]:
        touched = [p for p in git(project, "diff-tree", "--no-commit-id", "--name-only", "-r", sha).split("\n") if p.endswith(".py") and p.split("/")[0] in ("bake", "tools")]
        if not touched:
            continue
        if sha not in done:
            parent = git(project, "rev-parse", sha + "^").strip()
            old, new = state_of(parent), state_of(sha)
            inside = set(old[0]) | set(new[0])
            if not inside & set(touched):
                done[sha] = None
            else:
                for name, state in ((parent, old), (sha, new)):
                    if state[1] is None:
                        state[1] = step_keys(state[2] or Tree(checkout(project, name, scratch)), state[3])
                before, after = old[1], new[1]
                steps = sorted(set(before) & set(after))
                woken = {kind: [s for s in steps if before[s][kind] != after[s][kind]] for kind in KEYS}
                done[sha] = {"sha": sha[:10], "subject": git(project, "log", "-1", "--format=%s", sha).strip(), "steps": len(steps),
                             "touched": sorted(inside & set(touched)), "changed": changed_units(old[0], new[0]), "woken": woken}
            for state in states.values():
                state[2] = None
            with open(kept, "w", encoding="utf-8") as handle:
                json.dump(done, handle)
        if done[sha] is None:
            continue
        commits.append(done[sha])
        if len(commits) >= wanted:
            break
    totals = {kind: sum(len(c["woken"][kind]) for c in commits) for kind in KEYS}
    return {"ref": ref, "commits": commits, "pairs": sum(c["steps"] for c in commits), "woken_pairs": totals}


def markdown(report):
    lines = ["| steps | files today | defs today | A defs (files) | A fallbacks | A bodies | B defs (files) | B fallbacks | B bodies | A, B if a fallback is one module | A if a fallback is the file graph |",
             "|---|---|---|---|---|---|---|---|---|---|---|"]
    for row in report["steps"]:
        a, b = row["A_namespace"], row["B_namespace"]
        lines.append("| %s | %d | %d | %d (%d) | %.0f%% | %.0f%% | %d (%d)%s | %.0f%% | %.0f%% | %d, %d | %d (%d) |" % (
            ", ".join(row["steps"]), row["files"], row["definitions"], a["definitions"], a["files"], 100 * a["from_fallbacks"],
            100 * a["only_through_bodies"], b["definitions"], b["files"], "" if b["pinned"] else " =A", 100 * b["from_fallbacks"],
            100 * b["only_through_bodies"], row["A_module"]["definitions"], row["B_module"]["definitions"],
            row["A_files"]["definitions"], row["A_files"]["files"]))
    return "\n".join(lines)


def main(argv=None):
    parser = argparse.ArgumentParser(description="What a bake step's code key would hold if it were keyed by definition: from the step's entry, "
                                     "the top-level definitions its code names (ast only; nothing of the bake is imported or run).")
    parser.add_argument("command", choices=("steps", "fallbacks", "ring", "offenders", "history", "unit"))
    parser.add_argument("--root", default=PROJECT, help="the tree to read (default: this checkout)")
    parser.add_argument("--ref", default="origin/main")
    parser.add_argument("--commits", type=int, default=40)
    parser.add_argument("--offset", type=int, default=0, help="for `history`: leave out the newest N commits of the log (to share the work between runs)")
    parser.add_argument("--scratch", default=None, help="where history trees are unpacked (default: a temporary folder)")
    parser.add_argument("--json", default=None, help="write the full result here")
    parser.add_argument("--unit", default=None, help="for `unit`: FILE:NAME, its edges and fallbacks")
    args = parser.parse_args(argv)
    rows = rows_of(PROJECT)
    tree = Tree(args.root)
    if args.command == "steps":
        result = {"steps": step_report(tree, rows)}
        print(markdown(result))
    elif args.command == "fallbacks":
        result = fallback_report(tree, rows)
        for kind, count in sorted(result["fallbacks"].items(), key=lambda kv: -kv[1]):
            print("%5d %s   %s" % (count, kind, "; ".join(result["examples"][kind][:3])))
        for kind, count in sorted(result["notes"].items(), key=lambda kv: -kv[1]):
            print("%5d (note) %s   %s" % (count, kind, "; ".join(result["note_examples"][kind][:3])))
        print("%5d function tables; %d import-time registrations; %d import-time calls; %d main guards" % (
            result["function_tables"], len(result["import_time_registrations"]), result["import_time_calls"], result["main_guards"]))
    elif args.command == "offenders":
        result = offenders(tree, rows)
        for row in result:
            print("%6d %s -> %s (%d sites: %s) %s" % (row["definitions_over_step_groups"], row["kind"], row["pulls"], row["sites"],
                                                      ", ".join(row["at"]), row["by_step"]))
    elif args.command == "ring":
        result = ring_report(tree, rows)
        for label, row in result.items():
            print(label, {k: v for k, v in row.items() if k not in ("holders", "by_file")})
            for holder in row.get("holders", ()):
                print("    %(largest_without)5d without %(unit)s (in %(in)d, out %(out)d)" % holder)
    elif args.command == "history":
        scratch = args.scratch or tempfile.mkdtemp(prefix="key_reach_")
        result = history_report(PROJECT, rows, args.ref, args.commits, scratch, offset=args.offset)
        print("%d commits, %d (commit, step) pairs; woken: %s" % (len(result["commits"]), result["pairs"], result["woken_pairs"]))
        for commit in result["commits"]:
            print("%s file %2d  A %2d  B %2d  %s" % (commit["sha"], len(commit["woken"]["file"]), len(commit["woken"]["A"]),
                                                    len(commit["woken"]["B"]), commit["subject"][:90]))
    else:
        rel, _, name = args.unit.partition(":")
        tree.universe(rows)
        tree.module_at(os.path.join(tree.project, rel))
        walk = tree.walk((rel, name))
        result = {"edges": sorted("%s %s" % e for e in walk.edges), "imports": sorted(walk.imports), "fallbacks": walk.fallbacks, "notes": walk.notes}
        print(json.dumps(result, indent=1))
    if args.json:
        with open(args.json, "w", encoding="utf-8") as handle:
            json.dump(result, handle, indent=1, default=list)
    return 0


if __name__ == "__main__":
    sys.exit(main())
