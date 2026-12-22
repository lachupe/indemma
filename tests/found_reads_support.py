"""Which bake code reads the found layer, and where a reader turns a missing found.json into a value (ADR 0354). Used by
tests/test_found_layer_sum.py; tests/test_found_reads_support.py pins each case on small sources.

Functions go by their qualified names (`f`, `Class.method`, `outer.inner`), so two of one name never stand for each other. A call is
resolved through the module's imports (an alias, a name imported under another name, a dotted `import a.b.c` call), to a nested
function of the enclosing scope, to a method of the enclosing class (`self.m()`, `cls.m()`), of a named class (`Class.m()`), or of an
object (`obj.m()`) where one class alone of all the modules has a method of that name.

A reader is found_layer.load() or any function that calls a reader, to a fixed point, so a caller at any depth is one.
found_layer.sum_of() is a key, not a reader: "missing" is a key of its own, never data.

Within a reader, a fallback is
- a handler of a try around a reader call that can end without raising, exiting or returning a failing exit code, whatever it
  catches (one branch that returns a value, passes or continues is enough);
- a `with contextlib.suppress(...)` around a reader call;
- a test whether a found path is there (os.path.exists/isfile/lexists of it, or its .exists()/.is_file()) whose branch does not refuse
  and does not ask found_layer.is_found() (which keeps the found layer out of a skip).

A found path is an expression that names the found layer: found_layer.PATH or REL, a module constant made from them, a name assigned
from such an expression or a parameter whose default is one, a path a reader is handed, or a name that says it (found_path, FOUND...).

spelled() finds a path to found.json spelled in a source: a string made of constants alone (a literal, constants added, an f-string of
constants) that ends in "/found.json", or is "found.json" put into a path (joined with os.path.join or `/`, or handed to open() or
Path()). A bare "found.json" elsewhere is a word (a source label), not a path; docstrings and words with spaces are left out."""
from __future__ import annotations

import ast
import os

SEED = ("bake.shared.found_layer", "load")
KEYS = {("bake.shared.found_layer", "sum_of")}
EXISTS = {"exists", "isfile", "lexists", "is_file"}
EXITS = {"exit", "_exit"}
FOUND_FILE = "found.json"


def module_name(rel):
    return rel[:-3].replace("/", ".").removesuffix(".__init__")


def dotted(node):
    """`a.b.c` of a chain of names, or None."""
    parts = []
    while isinstance(node, ast.Attribute):
        parts.append(node.attr)
        node = node.value
    if not isinstance(node, ast.Name):
        return None
    parts.append(node.id)
    return ".".join(reversed(parts))


class Module:
    """One parsed source: its imports ({local name: (module, attr or None)}), its functions ({qualified name: node}), each function's
    scope ({id(node): qualified name}), its classes and the names of its module constants made from the found layer's path."""

    def __init__(self, rel, text, known_modules):
        self.rel = rel
        self.name = module_name(rel)
        self.text = text
        self.tree = ast.parse(text, rel)
        self.known = known_modules
        self.imports = {}
        package = self.name.rpartition(".")[0] if not rel.endswith("__init__.py") else self.name
        for node in ast.walk(self.tree):
            if isinstance(node, ast.Import):
                for alias in node.names:
                    self.imports[alias.asname or alias.name.partition(".")[0]] = (alias.name if alias.asname else alias.name.partition(".")[0], None)
            elif isinstance(node, ast.ImportFrom):
                base = node.module or ""
                if node.level:
                    parts = package.split(".")
                    base = ".".join(parts[:len(parts) - node.level + 1] + ([base] if base else []))
                for alias in node.names:
                    full = base + "." + alias.name
                    self.imports[alias.asname or alias.name] = (full, None) if full in known_modules else (base, alias.name)
        self.functions = {}
        self.classes = set()
        self._walk(self.tree.body, "", None)
        self.constants = set()
        for node in self.tree.body:
            if isinstance(node, ast.Assign) and self.names_found(node.value, self.constants):
                self.constants.update(t.id for t in node.targets if isinstance(t, ast.Name))

    def _walk(self, body, prefix, klass):
        for node in body:
            if isinstance(node, (ast.FunctionDef, ast.AsyncFunctionDef)):
                name = prefix + node.name
                self.functions[name] = node
                node.qualified, node.klass = name, klass
                self._walk(node.body, name + ".", klass)
            elif isinstance(node, ast.ClassDef):
                self.classes.add(prefix + node.name)
                self._walk(node.body, prefix + node.name + ".", prefix + node.name)
            elif isinstance(node, (ast.If, ast.Try, ast.With, ast.For, ast.While)):
                for field in ("body", "orelse", "finalbody", "handlers"):
                    inner = getattr(node, field, None) or []
                    self._walk([n for h in inner for n in (h.body if isinstance(h, ast.ExceptHandler) else [h])], prefix, klass)

    def target(self, call, fn, methods):
        """(module, qualified function) a call made in function `fn` goes to, where it can be told; else None. `methods`: {method
        name: [(module, Class.method)]} of every module."""
        func = call.func
        scope = getattr(fn, "qualified", "")
        if isinstance(func, ast.Name):
            parts = scope.split(".") if scope else []
            for depth in range(len(parts), -1, -1):
                name = ".".join(parts[:depth] + [func.id])
                if name in self.functions and (depth == 0 or name != scope):
                    return self.name, name
            if func.id in self.imports:
                module, attr = self.imports[func.id]
                return (module, attr) if attr else None
            return None
        if not isinstance(func, ast.Attribute):
            return None
        owner = dotted(func.value)
        klass = getattr(fn, "klass", None)
        if owner in ("self", "cls") and klass and klass + "." + func.attr in self.functions:
            return self.name, klass + "." + func.attr
        if owner in self.classes and owner + "." + func.attr in self.functions:
            return self.name, owner + "." + func.attr
        if owner and owner.partition(".")[0] in self.imports:
            head, _dot, rest = owner.partition(".")
            module, attr = self.imports[head]
            path = ".".join(p for p in (module, attr, rest) if p)
            if path in self.known:
                return path, func.attr
            if attr and not rest:
                return module, attr + "." + func.attr
        found = methods.get(func.attr, [])
        return found[0] if len(found) == 1 else None

    def names_found(self, node, names):
        """Whether expression `node` names the found layer's path."""
        for sub in ast.walk(node):
            if isinstance(sub, ast.Attribute) and sub.attr in ("PATH", "REL", "FOUND_LAYER"):
                owner = dotted(sub.value) or ""
                head = owner.partition(".")[0]
                module = self.imports.get(head, (None, None))
                full = ".".join(p for p in (module[0], module[1], owner.partition(".")[2]) if p)
                if full in ("bake.shared.found_layer", "bake.layout_py.overlay_load"):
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
    for rel in sorted(set(rels)):
        with open(os.path.join(root, rel), encoding="utf-8") as handle:
            texts[rel] = handle.read()
    return modules_of(texts)


def modules_of(texts):
    """{rel: Module} of sources {rel: text}."""
    known = {module_name(rel) for rel in texts}
    return {rel: Module(rel, text, known) for rel, text in texts.items()}


def method_index(modules):
    out = {}
    for module in modules.values():
        for name, fn in module.functions.items():
            if fn.klass and name == fn.klass + "." + fn.name:
                out.setdefault(fn.name, []).append((module.name, name))
    return out


def calls(module, fn, methods):
    """[(call, target)] of the calls `fn` makes itself (not those of a function nested in it)."""
    out = []
    stack = list(fn.body)
    while stack:
        node = stack.pop()
        if isinstance(node, (ast.FunctionDef, ast.AsyncFunctionDef, ast.ClassDef, ast.Lambda)):
            continue
        if isinstance(node, ast.Call):
            out.append((node, module.target(node, fn, methods)))
        stack.extend(ast.iter_child_nodes(node))
    return out


def readers(modules):
    """{(module, qualified function)} of every function that reads the found layer, to a fixed point."""
    methods = method_index(modules)
    made = {(module.name, name): [t for _c, t in calls(module, fn, methods)] for module in modules.values()
            for name, fn in module.functions.items()}
    found = {SEED}
    while True:
        more = {key for key, targets in made.items() if key not in found and key not in KEYS and any(t in found for t in targets)}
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


def suppresses(node):
    return isinstance(node, ast.With) and any(isinstance(item.context_expr, ast.Call)
                                              and (dotted(item.context_expr.func) or "").rpartition(".")[2] == "suppress"
                                              for item in node.items)


def path_readers(modules, found):
    """{(module, function)} of the readers handed the found layer's path as their first argument: found_layer.load() and each reader
    whose first parameter goes on to one of them, to a fixed point."""
    methods = method_index(modules)
    taking = {SEED}
    while True:
        more = set()
        for module in modules.values():
            for name, fn in module.functions.items():
                key = (module.name, name)
                if key in taking or key not in found or not fn.args.args:
                    continue
                params = [a.arg for a in fn.args.args]
                first = params[1] if fn.klass and params[0] in ("self", "cls") and len(params) > 1 else params[0]
                if any(t in taking and c.args and ast.unparse(c.args[0]) == first for c, t in calls(module, fn, methods)):
                    more.add(key)
        if not more:
            return taking
        taking |= more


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


def fallbacks(modules, skip=()):
    """["rel:line function: what"] of every fallback in a reader; `skip`: rel, or rel:function, named apart."""
    found = readers(modules)
    taking = path_readers(modules, found)
    methods = method_index(modules)
    out = []
    for module in modules.values():
        if module.name == SEED[0] or module.rel in skip:
            continue
        for name, fn in module.functions.items():
            if (module.name, name) not in found or "%s:%s" % (module.rel, name) in skip:
                continue
            made = calls(module, fn, methods)
            reads = [c for c, t in made if t in found]
            handed = {ast.unparse(c.args[0]) for c, t in made if t in taking and c.args}
            names = found_names(module, fn, handed)
            read_ids = {id(c) for c in reads}

            def holds_read(statements):
                return any(id(c) in read_ids for s in statements for c in ast.walk(s))
            for node in ast.walk(fn):
                if isinstance(node, ast.Try) and holds_read(node.body):
                    out += ["%s:%d %s catches the read" % (module.rel, h.lineno, name) for h in node.handlers if not ends(h.body)]
                if suppresses(node) and holds_read(node.body):
                    out.append("%s:%d %s suppresses the read's failure" % (module.rel, node.lineno, name))
                if isinstance(node, (ast.If, ast.IfExp, ast.While)):
                    test = ast.unparse(node.test)
                    if "is_found" in test:
                        continue
                    refused = isinstance(node, ast.If) and (ends(node.body) or ends(node.orelse))
                    for call in (c for c in ast.walk(node.test) if isinstance(c, ast.Call)):
                        asked = asked_path(call)
                        if asked is not None and not refused and (ast.unparse(asked) in handed or module.names_found(asked, names)):
                            out.append("%s:%d %s asks whether %s is there" % (module.rel, node.lineno, name, ast.unparse(asked)))
    return sorted(set(out))


def opens(modules, skip=()):
    """["rel:line open(...)"] of every open() handed a found path outside the accessor."""
    out = []
    for module in modules.values():
        if module.name == SEED[0] or module.rel in skip:
            continue
        if "open" not in module.text:
            continue
        seen = set()
        for scope in [*module.functions.values(), module.tree]:
            asked = [node for node in ast.walk(scope) if isinstance(node, ast.Call) and node.args and id(node) not in seen
                     and (dotted(node.func) or "").rpartition(".")[2] == "open"]
            names = found_names(module, scope, set()) if asked and scope is not module.tree else set()
            for node in asked:
                seen.add(id(node))
                if module.names_found(node.args[0], names) or spells_found(node.args[0]):
                    out.append("%s:%d open(%s)" % (module.rel, node.lineno, ast.unparse(node.args[0])))
    return sorted(out)


def static_text(node):
    """The string an expression makes of constants alone (a literal, constants added, an f-string of constants), else None."""
    if isinstance(node, ast.Constant) and isinstance(node.value, str):
        return node.value
    if isinstance(node, ast.BinOp) and isinstance(node.op, ast.Add):
        left, right = static_text(node.left), static_text(node.right)
        return left + right if left is not None and right is not None else None
    if isinstance(node, ast.JoinedStr):
        parts = [static_text(v) for v in node.values]
        return "".join(parts) if all(p is not None for p in parts) else None
    return None


def names_found_file(text):
    return text is not None and not any(c.isspace() for c in text) and text.endswith("/" + FOUND_FILE)


def path_parts(tree):
    """ids of the expressions a source puts into a path: os.path.join's arguments, both sides of `/`, open()'s and Path()'s first."""
    out = set()
    for node in ast.walk(tree):
        if isinstance(node, ast.Call):
            name = (dotted(node.func) or "").rpartition(".")[2]
            if name == "join" and isinstance(node.func, ast.Attribute) and not isinstance(node.func.value, ast.Constant):
                out.update(id(a) for a in node.args)
            elif name in ("open", "Path", "PurePath") and node.args:
                out.add(id(node.args[0]))
        elif isinstance(node, ast.BinOp) and isinstance(node.op, ast.Div):
            out.update((id(node.left), id(node.right)))
    return out


def spells_found(node):
    """Whether an expression spells a path to found.json (see spelled())."""
    parts = path_parts(node)
    return any(names_found_file(static_text(sub)) or (static_text(sub) == FOUND_FILE and (sub is node or id(sub) in parts))
               for sub in ast.walk(node))


def spelled(modules, skip=()):
    """["rel:line text"] of every path to found.json a source spells outside the accessor."""
    out = []
    for module in modules.values():
        if module.name == SEED[0] or module.rel in skip:
            continue
        nodes = list(ast.walk(module.tree))
        docstrings = {id(node.body[0].value) for node in nodes
                      if isinstance(node, (ast.Module, ast.FunctionDef, ast.AsyncFunctionDef, ast.ClassDef)) and node.body
                      and isinstance(node.body[0], ast.Expr) and isinstance(node.body[0].value, ast.Constant)}
        inner = {id(child) for node in nodes if isinstance(node, (ast.BinOp, ast.JoinedStr)) and static_text(node) is not None
                 for child in ast.walk(node) if child is not node}
        parts = path_parts(module.tree)
        for node in nodes:
            if not isinstance(node, (ast.Constant, ast.BinOp, ast.JoinedStr)) or id(node) in docstrings or id(node) in inner:
                continue
            text = static_text(node)
            if names_found_file(text) or (text == FOUND_FILE and id(node) in parts):
                out.append("%s:%d %r" % (module.rel, node.lineno, text[:60]))
    return sorted(out)
