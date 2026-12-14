"""The contracts an executed-code key relies on, read statically from bake/ (tests/test_bake_import_contracts.py):

- mutations(): no module body mutates another project module at import. At a module's top level (outside functions and the
  `if __name__ == "__main__":` block) nothing assigns, augments or deletes an attribute or item of a name imported from a project
  module, calls setattr/delattr on one, calls a mutating method of one (append, update, register...), or decorates with a function of
  a project module, which runs it at import with the decorated function in hand.
- dynamic_reads(): no module is read by a name computed at run time: no `from X import *`, no globals()/locals()/vars() of a module, no
  getattr/hasattr/setattr/delattr of a module with a computed name, no __import__ or importlib.import_module, no sys.modules lookup but
  of a module naming itself (`__name__`, `type(self).__module__`: its code has run, so its file joins the record) or of a runner module
  named by a constant.
- python_starts(): every Python process a step starts is step_record.command()'s argv, or the process starting itself again with its own
  sys.orig_argv (which keeps the launcher): a start whose program is sys.executable or a python constant, or whose program the source does
  not tell, is reported.

The bake's runner modules (manifest.NO_BYTES: the machinery that records, keys and stores) are left out: their tables are the record's
own. Project modules are those under bake/ and tools/."""
from __future__ import annotations

import ast
import os

STARTS = {("subprocess", "run"), ("subprocess", "Popen"), ("subprocess", "call"), ("subprocess", "check_call"),
          ("subprocess", "check_output"), ("os", "system"), ("os", "popen")}
EXECS = {"execv", "execve", "execvp", "execvpe", "execl", "execle", "execlp", "execlpe", "spawnv", "spawnve", "spawnvp", "spawnvpe"}
MUTATORS = {"append", "extend", "insert", "update", "setdefault", "add", "discard", "remove", "pop", "popitem", "clear", "register",
            "__setitem__", "__delitem__"}
PROJECT_ROOTS = ("bake", "tools")


def dotted(node):
    parts = []
    while isinstance(node, ast.Attribute):
        parts.append(node.attr)
        node = node.value
    if not isinstance(node, ast.Name):
        return None
    parts.append(node.id)
    return ".".join(reversed(parts))


def module_name(rel):
    return rel[:-3].replace("/", ".").removesuffix(".__init__")


class Source:
    """One parsed source: {local name: (module, attribute or None)} of its imports."""

    def __init__(self, rel, text, known):
        self.rel = rel
        self.name = module_name(rel)
        self.tree = ast.parse(text, rel)
        self.known = known
        self.imports = {}
        package = self.name if rel.endswith("__init__.py") else self.name.rpartition(".")[0]
        for node in ast.walk(self.tree):
            if isinstance(node, ast.Import):
                for alias in node.names:
                    if alias.asname:
                        self.imports[alias.asname] = (alias.name, None)
                    else:
                        self.imports[alias.name.partition(".")[0]] = (alias.name.partition(".")[0], None)
            elif isinstance(node, ast.ImportFrom):
                base = node.module or ""
                if node.level:
                    parts = package.split(".")
                    base = ".".join(parts[:len(parts) - node.level + 1] + ([base] if base else []))
                for alias in node.names:
                    full = base + "." + alias.name
                    self.imports[alias.asname or alias.name] = (full, None) if full in known else (base, alias.name)

    def origin(self, node):
        """The module a name or attribute chain is rooted in by an import, else None."""
        while isinstance(node, (ast.Attribute, ast.Subscript, ast.Call)):
            node = node.func if isinstance(node, ast.Call) else node.value
        if isinstance(node, ast.Name) and node.id in self.imports:
            return self.imports[node.id][0]
        return None

    def is_module(self, node):
        """Whether `node` names a module: an imported module, or an attribute chain on one that is itself a module."""
        name = dotted(node)
        if not name:
            return False
        head, _dot, rest = name.partition(".")
        if head not in self.imports:
            return False
        module, attr = self.imports[head]
        if attr is not None:
            return module + "." + attr + ("." + rest if rest else "") in self.known
        return not rest or module + "." + rest in self.known or module not in self.known


def project(module, runners=()):
    return module is not None and module.partition(".")[0] in PROJECT_ROOTS and module not in runners


def sources_of(texts):
    known = {module_name(rel) for rel in texts}
    return {rel: Source(rel, text, known) for rel, text in texts.items()}


def load(root, runners=()):
    """{rel: Source} of every module under bake/ and tools/ (its project modules) but the runner modules `runners` (dotted names)."""
    texts = {}
    for folder in PROJECT_ROOTS:
        for base, _dirs, names in os.walk(os.path.join(root, folder)):
            for name in names:
                if name.endswith(".py"):
                    rel = os.path.relpath(os.path.join(base, name), root).replace(os.sep, "/")
                    with open(os.path.join(root, rel), encoding="utf-8") as handle:
                        texts[rel] = handle.read()
    every = sources_of(texts)
    return {rel: source for rel, source in every.items() if source.name not in runners}


def import_time(tree):
    """The statements and expressions a module runs at import: its body but function bodies, class method bodies and the main block."""
    stack = list(tree.body)
    while stack:
        node = stack.pop()
        if isinstance(node, (ast.FunctionDef, ast.AsyncFunctionDef)):
            stack += node.decorator_list + [d for d in node.args.defaults + node.args.kw_defaults if d is not None]
            continue
        if isinstance(node, ast.Lambda):
            continue
        if isinstance(node, ast.If) and ast.unparse(node.test).replace("'", '"') == '__name__ == "__main__"':
            stack += node.orelse
            continue
        yield node
        stack += list(ast.iter_child_nodes(node))


def mutations(sources, runners=(), scope="bake/"):
    out = []
    for rel, source in sources.items():
        if not rel.startswith(scope):
            continue
        decorators = set()
        for node in ast.walk(source.tree):
            if isinstance(node, (ast.FunctionDef, ast.AsyncFunctionDef, ast.ClassDef)):
                decorators |= {id(d) for d in node.decorator_list}
        for node in import_time(source.tree):
            said = None
            if isinstance(node, (ast.Assign, ast.AugAssign, ast.AnnAssign, ast.Delete)):
                targets = node.targets if isinstance(node, (ast.Assign, ast.Delete)) else [node.target]
                for target in targets:
                    if isinstance(target, (ast.Attribute, ast.Subscript)) and project(source.origin(target), runners):
                        said = ast.unparse(target)
            elif isinstance(node, ast.Call):
                func = node.func
                if isinstance(func, ast.Name) and func.id in ("setattr", "delattr") and node.args and project(source.origin(node.args[0]), runners):
                    said = ast.unparse(node)
                elif isinstance(func, ast.Attribute) and func.attr in MUTATORS and project(source.origin(func.value), runners):
                    said = ast.unparse(node)
            if id(node) in decorators and project(source.origin(node), runners):
                said = "@" + ast.unparse(node)
            if said:
                out.append("%s:%d %s" % (rel, node.lineno, said[:80]))
    return sorted(set(out))


def dynamic_reads(sources, runners=(), scope="bake/"):
    out = []
    for rel, source in sources.items():
        if not rel.startswith(scope):
            continue
        for node in ast.walk(source.tree):
            said = None
            if isinstance(node, ast.ImportFrom) and any(alias.name == "*" for alias in node.names):
                said = "from %s import *" % node.module
            elif isinstance(node, ast.Call):
                name = dotted(node.func) or ""
                args = node.args
                if name in ("globals", "locals") or (name == "vars" and (not args or source.is_module(args[0]))):
                    said = ast.unparse(node)
                elif name in ("getattr", "hasattr", "setattr", "delattr") and len(args) > 1 and source.is_module(args[0]) \
                        and not isinstance(args[1], ast.Constant):
                    said = ast.unparse(node)
                elif name == "__import__" or name.endswith("import_module"):
                    said = ast.unparse(node)
                elif name in ("sys.modules.get", "sys.modules.pop", "sys.modules.setdefault") and not runner_constant(args, runners):
                    said = ast.unparse(node)
            elif isinstance(node, ast.Subscript) and dotted(node.value) == "sys.modules" \
                    and not runner_constant([node.slice], runners) and not own_module(node.slice):
                said = ast.unparse(node)
            elif isinstance(node, ast.Attribute) and node.attr == "__dict__" and source.is_module(node.value):
                said = ast.unparse(node)
            if said:
                out.append("%s:%d %s" % (rel, node.lineno, said[:80]))
    return sorted(set(out))


def own_module(node):
    """`__name__` or `type(self).__module__`: a module naming itself, whose code has run."""
    return ast.unparse(node) in ("__name__", "type(self).__module__", "self.__module__", "cls.__module__")


def runner_constant(args, runners):
    return bool(args) and isinstance(args[0], ast.Constant) and args[0].value in runners


def _start_call(source, call):
    """(kind, argv node) of a call that starts a process, else None. kind: "start" (subprocess, os.system/popen) or "exec"."""
    name = dotted(call.func)
    if not name:
        return None
    head, _dot, last = name.rpartition(".")
    module = source.imports.get(head.partition(".")[0], (head, None))
    owner = ".".join(p for p in (module[0], module[1]) if p) if head else None
    if head == "" and name in source.imports:
        owner, last = source.imports[name][0], source.imports[name][1] or ""
    if (owner, last) in STARTS:
        return "start", call.args[0] if call.args else next((k.value for k in call.keywords if k.keyword == "args"), None)
    if owner == "os" and last in EXECS:
        return "exec", call.args[1] if len(call.args) > 1 else None
    return None


def _resolved(node, scope, source, depth=0):
    """The argv expression `node` stands for: a name's last assignment in its function, a call of a module function its return."""
    if depth > 4 or node is None:
        return node
    if isinstance(node, ast.Name):
        found = None
        for sub in ast.walk(scope):
            if isinstance(sub, ast.Assign) and any(isinstance(t, ast.Name) and t.id == node.id for t in sub.targets):
                if sub.lineno <= node.lineno and (found is None or sub.lineno > found.lineno):
                    found = sub
        return _resolved(found.value, scope, source, depth + 1) if found is not None else node
    if isinstance(node, ast.Call) and isinstance(node.func, ast.Name):
        for top in source.tree.body:
            if isinstance(top, ast.FunctionDef) and top.name == node.func.id:
                returns = [r.value for r in ast.walk(top) if isinstance(r, ast.Return) and r.value is not None]
                if len(returns) == 1:
                    return _resolved(returns[0], top, source, depth + 1)
    return node


def _program(argv):
    """The first element of a resolved argv: a list or tuple's first item, a `+` chain's left end; else None (not told)."""
    while isinstance(argv, ast.BinOp) and isinstance(argv.op, ast.Add):
        argv = argv.left
    if isinstance(argv, (ast.List, ast.Tuple)) and argv.elts:
        return argv.elts[0]
    if isinstance(argv, ast.Constant) and isinstance(argv.value, str):
        return argv
    return None


def python_like(node):
    text = ast.unparse(node)
    return "sys.executable" in text or (isinstance(node, ast.Constant) and isinstance(node.value, str) and "python" in node.value)


def own_restart(argv):
    """`[sys.executable] + sys.orig_argv[1:]`: the process starting itself again as it was started, launcher included."""
    return isinstance(argv, ast.BinOp) and isinstance(argv.op, ast.Add) and ast.unparse(argv.right) == "sys.orig_argv[1:]" \
        and ast.unparse(argv.left) == "[sys.executable]"


def python_starts(sources, skip=(), scope="bake/"):
    out = []
    for rel, source in sources.items():
        if not rel.startswith(scope) or rel in skip:
            continue
        scopes = [n for n in ast.walk(source.tree) if isinstance(n, (ast.FunctionDef, ast.AsyncFunctionDef))] + [source.tree]
        seen = set()
        for scope_node in scopes:
            for call in ast.walk(scope_node):
                if id(call) in seen or not isinstance(call, ast.Call):
                    continue
                started = _start_call(source, call)
                if started is None:
                    continue
                seen.add(id(call))
                argv = _resolved(started[1], scope_node, source)
                if argv is not None and isinstance(argv, ast.Call) and (dotted(argv.func) or "").endswith("step_record.command"):
                    continue
                if own_restart(argv):
                    continue
                program = _program(argv) if argv is not None else None
                if program is None or python_like(program) or (isinstance(program, ast.Constant) and "python" in str(program.value)):
                    out.append("%s:%d %s" % (rel, call.lineno, ast.unparse(call)[:90]))
                elif isinstance(argv, ast.Constant) and "python" in argv.value:
                    out.append("%s:%d %s" % (rel, call.lineno, ast.unparse(call)[:90]))
    return sorted(set(out))
