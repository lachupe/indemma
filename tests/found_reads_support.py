"""Which bake code reads the found layer, and where a reader turns a missing found.json into a value (ADR 0354). Used by
tests/test_found_layer_sum.py; tests/test_found_reads_support.py pins each case on small sources.

A reader is found_layer.load() or any function that calls a reader, resolved through the module's imports (an alias or a name imported
under another name is the same function) to a fixed point, so a caller one level up or more is a reader too. found_layer.sum_of() is a
key, not a reader: "missing" is a key of its own, never data.

Within a reader, a fallback is
- a handler of a try around a reader call that can catch what a missing file raises and can end without raising, exiting or
  returning a failing exit code (one branch that returns a value, passes or continues is enough);
- a test whether a found path is there (os.path.exists/isfile/lexists of it, or its .exists()/.is_file()) whose branch does not refuse
  and does not ask found_layer.is_found() (which keeps the found layer out of a skip).

A found path is an expression that names the found layer: found_layer.PATH or REL, a module constant made from them, a name assigned
from such an expression or a parameter whose default is one, a path a reader is handed, or a name that says it (found_path, FOUND)."""
from __future__ import annotations

import ast
import os

SEED = ("bake.shared.found_layer", "load")
KEYS = {("bake.shared.found_layer", "sum_of")}
EXISTS = {"exists", "isfile", "lexists", "is_file"}
EXITS = {"exit", "_exit"}
MISSING = {"OSError", "IOError", "FileNotFoundError", "ValueError", "SystemExit", "NotAFoundLayer", "Exception", "BaseException",
           "LookupError", "KeyError"}


def module_name(rel):
    return rel[:-3].replace("/", ".").removesuffix(".__init__")


class Module:
    """One parsed source: its imports ({local name: (module, attr or None)}), its functions ({qualified name: node}) and the names of
    its module constants made from the found layer's path."""

    def __init__(self, rel, text, known_modules):
        self.rel = rel
        self.name = module_name(rel)
        self.tree = ast.parse(text, rel)
        self.imports = {}
        package = self.name.rpartition(".")[0] if not rel.endswith("__init__.py") else self.name
        for node in ast.walk(self.tree):
            if isinstance(node, ast.Import):
                for alias in node.names:
                    if alias.asname:
                        self.imports[alias.asname] = (alias.name, None)
            elif isinstance(node, ast.ImportFrom):
                base = node.module or ""
                if node.level:
                    parts = package.split(".")
                    base = ".".join(parts[:len(parts) - node.level + 1] + ([base] if base else []))
                for alias in node.names:
                    full = base + "." + alias.name
                    self.imports[alias.asname or alias.name] = (full, None) if full in known_modules else (base, alias.name)
        self.functions = {}
        for node in ast.walk(self.tree):
            if isinstance(node, (ast.FunctionDef, ast.AsyncFunctionDef)):
                self.functions.setdefault(node.name, node)
        self.constants = set()
        for node in self.tree.body:
            if isinstance(node, ast.Assign) and self.names_found(node.value, self.constants):
                self.constants.update(t.id for t in node.targets if isinstance(t, ast.Name))

    def target(self, call):
        """(module, function) a call goes to, where the imports or this module say so; else None."""
        func = call.func
        if isinstance(func, ast.Name):
            if func.id in self.imports:
                module, attr = self.imports[func.id]
                return (module, attr) if attr else None
            return (self.name, func.id) if func.id in self.functions else None
        if isinstance(func, ast.Attribute) and isinstance(func.value, ast.Name) and func.value.id in self.imports:
            module, attr = self.imports[func.value.id]
            return (module + "." + attr, func.attr) if attr else (module, func.attr)
        return None

    def names_found(self, node, names):
        """Whether expression `node` names the found layer's path."""
        for sub in ast.walk(node):
            if isinstance(sub, ast.Attribute) and sub.attr in ("PATH", "REL", "FOUND_LAYER") and isinstance(sub.value, ast.Name) \
                    and self.imports.get(sub.value.id, (None, None))[0] in ("bake.shared.found_layer", "bake.layout_py.overlay_load"):
                return True
            if isinstance(sub, ast.Name) and (sub.id in names or sub.id in self.constants or sub.id in ("found_path", "found_file")
                                               or (sub.id.isupper() and sub.id.startswith("FOUND"))):
                return True
        return False


def load_modules(root, folders=("bake",), extra=()):
    rels = []
    for folder in folders:
        for base, _dirs, names in os.walk(os.path.join(root, folder)):
            rels += [os.path.relpath(os.path.join(base, n), root).replace(os.sep, "/") for n in names if n.endswith(".py")]
    rels += list(extra)
    texts = {}
    for rel in sorted(rels):
        with open(os.path.join(root, rel), encoding="utf-8") as handle:
            texts[rel] = handle.read()
    return modules_of(texts)


def modules_of(texts):
    """{rel: Module} of sources {rel: text}."""
    known = {module_name(rel) for rel in texts}
    return {rel: Module(rel, text, known) for rel, text in texts.items()}


def readers(modules):
    """{(module, function)} of every function that reads the found layer, to a fixed point."""
    found = {SEED}
    while True:
        more = set()
        for module in modules.values():
            for name, fn in module.functions.items():
                key = (module.name, name)
                if key in found or key in KEYS:
                    continue
                if any(isinstance(c, ast.Call) and module.target(c) in found for c in ast.walk(fn)):
                    more.add(key)
        if not more:
            return found
        found |= more


def failing_code(value):
    """Whether a returned `value` is a failing exit code: a whole number other than 0, or an error's `code`."""
    if isinstance(value, ast.Constant):
        return isinstance(value.value, int) and not isinstance(value.value, bool) and value.value != 0
    return isinstance(value, ast.Call) and getattr(value.func, "id", None) == "getattr" and len(value.args) > 1 \
        and isinstance(value.args[1], ast.Constant) and value.args[1].value == "code"


def ends(statements):
    """Whether `statements` always end by raising, exiting or returning a failing exit code."""
    if not statements:
        return False
    last = statements[-1]
    if isinstance(last, ast.Raise):
        return True
    if isinstance(last, ast.Return) and last.value is not None:
        return failing_code(last.value)
    if isinstance(last, ast.Expr) and isinstance(last.value, ast.Call):
        func = last.value.func
        return (func.attr if isinstance(func, ast.Attribute) else getattr(func, "id", None)) in EXITS
    if isinstance(last, ast.If):
        return ends(last.body) and ends(last.orelse)
    if isinstance(last, (ast.With, ast.Try)):
        return ends(last.body)
    return False


def found_names(module, fn, handed):
    """The names a function binds to a found path: parameters whose default names one, names assigned from one."""
    names = set()
    args = fn.args
    for arg, default in zip(args.args[len(args.args) - len(args.defaults):], args.defaults):
        if module.names_found(default, names):
            names.add(arg.arg)
    for arg, default in zip(args.kwonlyargs, args.kw_defaults):
        if default is not None and module.names_found(default, names):
            names.add(arg.arg)
    names |= {h for h in handed if h.isidentifier()}
    changed = True
    while changed:
        changed = False
        for node in ast.walk(fn):
            if isinstance(node, ast.Assign) and module.names_found(node.value, names):
                for target in node.targets:
                    if isinstance(target, ast.Name) and target.id not in names:
                        names.add(target.id)
                        changed = True
    return names


def asked_path(call):
    """The path an existence test asks about, or None where `call` is none."""
    func = call.func
    if not isinstance(func, ast.Attribute) or func.attr not in EXISTS:
        return None
    if call.args:
        return call.args[0]
    return func.value


def catches_missing(handler):
    """Whether a handler can catch what a missing or unreadable file raises (its type or a tuple naming one; bare: everything)."""
    if handler.type is None:
        return True
    kinds = handler.type.elts if isinstance(handler.type, ast.Tuple) else [handler.type]
    return any((k.attr if isinstance(k, ast.Attribute) else getattr(k, "id", "")) in MISSING for k in kinds)


def path_readers(modules, found):
    """{(module, function)} of the readers handed the found layer's path as their first argument: found_layer.load() and each reader
    whose first parameter goes on to one of them, to a fixed point."""
    taking = {SEED}
    while True:
        more = set()
        for module in modules.values():
            for name, fn in module.functions.items():
                key = (module.name, name)
                if key in taking or key not in found or not fn.args.args:
                    continue
                first = fn.args.args[0].arg
                if any(isinstance(c, ast.Call) and module.target(c) in taking and c.args and ast.unparse(c.args[0]) == first
                       for c in ast.walk(fn)):
                    more.add(key)
        if not more:
            return taking
        taking |= more


def fallbacks(modules, skip=()):
    """["rel:line function: what"] of every fallback in a reader; `skip`: rel, or rel:function, named apart."""
    found = readers(modules)
    taking = path_readers(modules, found)
    out = []
    for module in modules.values():
        if module.name == SEED[0] or module.rel in skip:
            continue
        for name, fn in module.functions.items():
            if (module.name, name) not in found or "%s:%s" % (module.rel, name) in skip:
                continue
            reads = [c for c in ast.walk(fn) if isinstance(c, ast.Call) and module.target(c) in found]
            handed = {ast.unparse(c.args[0]) for c in reads if c.args and module.target(c) in taking}
            names = found_names(module, fn, handed)
            read_ids = {id(c) for c in reads}
            for node in ast.walk(fn):
                if isinstance(node, ast.Try) and any(id(c) in read_ids for s in node.body for c in ast.walk(s)):
                    out += ["%s:%d %s catches the read" % (module.rel, h.lineno, name) for h in node.handlers
                            if catches_missing(h) and not ends(h.body)]
                if isinstance(node, (ast.If, ast.IfExp, ast.While)):
                    test = ast.unparse(node.test)
                    if "is_found" in test:
                        continue
                    refused = isinstance(node, ast.If) and (ends(node.body) or ends(node.orelse))
                    for call in (c for c in ast.walk(node.test) if isinstance(c, ast.Call)):
                        asked = asked_path(call)
                        if asked is not None and not refused and (ast.unparse(asked) in handed or module.names_found(asked, names)):
                            out.append("%s:%d %s asks whether %s is there" % (module.rel, node.lineno, name, ast.unparse(asked)))
    return sorted(out)


def opens(modules, skip=()):
    """["rel:line open(...)"] of every open() handed a found path outside the accessor."""
    out = []
    for module in modules.values():
        if module.name == SEED[0] or module.rel in skip:
            continue
        scopes = [(fn, found_names(module, fn, set())) for fn in module.functions.values()] + [(module.tree, set())]
        seen = set()
        for scope, names in scopes:
            for node in ast.walk(scope):
                if id(node) in seen or not isinstance(node, ast.Call) or not node.args:
                    continue
                func = node.func
                if (func.attr if isinstance(func, ast.Attribute) else getattr(func, "id", None)) != "open":
                    continue
                seen.add(id(node))
                if module.names_found(node.args[0], names):
                    out.append("%s:%d open(%s)" % (module.rel, node.lineno, ast.unparse(node.args[0])))
    return sorted(out)
