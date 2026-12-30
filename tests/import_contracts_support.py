"""The contracts an executed-code key relies on, read statically from the code the release steps run (tests/test_bake_import_contracts.py):

- mutations(): no module body mutates another project module at import. What a module runs at import (its top level outside functions
  and the `if __name__ == "__main__":` block, and the body of each of its own functions that top level calls, their parameters bound to
  the arguments it hands) assigns, augments or deletes no attribute or item of a project module or of a name bound to one or to one's
  attribute (`table = x.TABLE`, `init(x.TABLE)`), calls no setattr/delattr
  on one, calls no mutating method of one (append, update, register...), and decorates with no function of a project module (which
  runs it at import with the decorated function in hand).
- dynamic_reads(): no module is read by a name computed at run time: no `from X import *`, no globals()/locals()/vars() of a module, no
  getattr/hasattr/setattr/delattr of a module with a computed name, no __import__ or importlib.import_module, no sys.modules lookup but
  of a module naming itself (`__name__`, `type(self).__module__`: its code has run, so its file joins the record) or of a runner module
  named by a constant; and no project module handed on as a value (bound to a name, passed, returned or held), where no reader can tell
  which names are read from it. Functions are matched by what they are, through any alias they are imported as.
- python_starts(): every Python process a step starts is the argv of bake.shared.step_record.command() or asked() itself (named by its identity,
  not its spelling), or the process starting itself again with sys.executable and its own sys.orig_argv (which keeps the launcher): a start
  whose program (an exec's or spawn's path, `executable=`, else argv's head) is sys.executable, a python or .py constant, or a value the
  source does not tell (a parameter, a computed string, a name bound on more than one path or more than once), is reported.

Each is read from the source alone, as far as these rules go; the module's helpers are followed only as named here. One is run, not read:

- import_reads(): no module opens a project data file at import before bake.shared.code_ran is loaded, each module imported in a fresh
  process: the import data recorder (code_ran's audit hook) sees every data file a module's body reads, whichever module a process imports
  first.

The bake's runner modules (manifest.NO_BYTES: the machinery that records, keys and stores) are left out: their tables are the record's
own. Project modules are those under bake/ and tools/ (a tools module imported by its bare name, as the steps' sys.path holds it)."""
from __future__ import annotations

import ast
import json
import os
import subprocess
import sys

STARTS = {"subprocess.run", "subprocess.Popen", "subprocess.call", "subprocess.check_call", "subprocess.check_output", "os.system",
          "os.popen"}
EXECS = {"os." + name for name in ("execv", "execve", "execvp", "execvpe", "execl", "execle", "execlp", "execlpe", "spawnv",
                                   "spawnve", "spawnvp", "spawnvpe")}
MUTATORS = {"append", "extend", "insert", "update", "setdefault", "add", "discard", "remove", "pop", "popitem", "clear", "register",
            "__setitem__", "__delitem__"}
NAMED_READS = {"getattr", "hasattr", "setattr", "delattr"}
MODULE_LOOKUPS = {"sys.modules.get", "sys.modules.pop", "sys.modules.setdefault"}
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


def _indexed(tree):
    """(nodes, parents, scopes) of `tree` in one walk, in ast.walk()'s order: every node with fields, {id(node): its parent} and {id(node): the
    innermost function around it} of those inside one."""
    nodes, parents, scopes = [tree], {}, {}
    for node in nodes:
        inner = node if isinstance(node, (ast.FunctionDef, ast.AsyncFunctionDef)) else scopes.get(id(node))
        for field in node._fields:
            value = getattr(node, field, None)
            for child in value if isinstance(value, list) else (value,):
                if isinstance(child, ast.AST) and child._fields:
                    parents[id(child)] = node
                    if inner is not None:
                        scopes[id(child)] = inner
                    nodes.append(child)
    return nodes, parents, scopes


def _statements(tree):
    """Every statement of `tree`, at any depth."""
    stack = list(tree.body)
    while stack:
        node = stack.pop()
        yield node
        for field in ("body", "orelse", "finalbody", "handlers", "cases"):
            stack += getattr(node, field, ())


def module_name(rel):
    return rel[:-3].replace("/", ".").removesuffix(".__init__")


class Source:
    """One parsed source: {local name: (module, attribute or None)} of its imports, a tools module by its full name."""

    def __init__(self, rel, text, known, packages):
        self.rel = rel
        self.name = module_name(rel)
        self.tree = ast.parse(text, rel)
        self.nodes, self.parents, self.scopes = _indexed(self.tree)
        self.known = known
        self.packages = packages
        self.imports = {}
        self.aliases = {}
        package = self.name if rel.endswith("__init__.py") else self.name.rpartition(".")[0]
        for node in self.nodes:
            if isinstance(node, ast.Import):
                for alias in node.names:
                    full = self.full(alias.name)
                    if alias.asname:
                        self.imports[alias.asname] = (full, None)
                    else:
                        head = alias.name.partition(".")[0]
                        self.imports[head] = (self.full(head), None)
            elif isinstance(node, ast.ImportFrom):
                base = node.module or ""
                if node.level:
                    parts = package.split(".")
                    base = ".".join(parts[:len(parts) - node.level + 1] + ([base] if base else []))
                base = self.full(base)
                for alias in node.names:
                    full = base + "." + alias.name
                    self.imports[alias.asname or alias.name] = (full, None) if full in known else (base, alias.name)

    def full(self, name):
        """A module's full name: a tools module imported by its bare name (the steps put tools/ on sys.path) is tools.<name>."""
        head = name.partition(".")[0]
        if head and head not in PROJECT_ROOTS and name not in self.packages and "tools." + name in self.packages:
            return "tools." + name
        return name

    def canonical(self, node):
        """The dotted name `node` is, its head taken through the imports (`s.modules` of `import sys as s` is sys.modules, `load` of
        `from importlib import import_module as load` is importlib.import_module); a builtin keeps its bare name; else None."""
        name = dotted(node)
        if not name:
            return None
        head, _dot, rest = name.partition(".")
        if head not in self.imports:
            return name
        module, attr = self.imports[head]
        full = ".".join(p for p in (module, attr, rest) if p)
        return full.removeprefix("builtins.")

    def origin(self, node):
        """The module a name or attribute chain is rooted in by an import or by an alias of one's attribute, else None."""
        while isinstance(node, (ast.Attribute, ast.Subscript, ast.Call)):
            node = node.func if isinstance(node, ast.Call) else node.value
        if isinstance(node, ast.Name):
            if node.id in self.imports:
                return self.imports[node.id][0]
            held = self.aliases.get(node.id)
            return min(held) if held else None
        return None

    def is_module(self, name):
        """Whether the dotted `name` is a module: an imported module, or an attribute chain on one that is itself a module."""
        head, _dot, rest = name.partition(".")
        if head not in self.imports:
            return False
        module, attr = self.imports[head]
        if attr is not None:
            return module + "." + attr + ("." + rest if rest else "") in self.known
        return not rest or module + "." + rest in self.known or module not in self.known

    def module_of(self, name):
        """The full name of the module the dotted `name` is (is_module()), else None."""
        if not self.is_module(name):
            return None
        head, _dot, rest = name.partition(".")
        module, attr = self.imports[head]
        return ".".join(p for p in (module, attr, rest) if p)


def project(module, runners=()):
    return module is not None and module.partition(".")[0] in PROJECT_ROOTS and module not in runners


def sources_of(texts):
    known = {module_name(rel) for rel in texts}
    packages = {".".join(parts[:end]) for parts in (name.split(".") for name in known) for end in range(1, len(parts) + 1)}
    return {rel: Source(rel, text, known, packages) for rel, text in texts.items()}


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


IMPORT_READS_DRIVER = r"""
import collections, gc, importlib, importlib.util, json, os, pickle, sys
root = os.path.realpath(sys.argv[1])
jobs = int(sys.argv[2])
asked = json.loads(sys.stdin.read())
names = asked["names"]
sys.path[:0] = [root, os.path.join(root, "tools")]
answer = os.dup(1)
os.dup2(os.open(os.devnull, os.O_WRONLY), 1)
for outside in asked["outside"]:
    try:
        top = outside.partition(".")[0]
        spec = importlib.util.find_spec(top)
        where = os.path.realpath(spec.origin or next(iter(spec.submodule_search_locations or []), "")) if spec is not None else root
        installed = top in sys.stdlib_module_names or any(part in ("site-packages", "dist-packages") for part in where.split(os.sep))
        if installed and not where.startswith(root + os.sep):
            importlib.import_module(outside)
    except BaseException:
        pass
sys.stdout.flush()
os.dup2(answer, 1)
seen = []
parsed = {}
gave = []


class Plain(pickle.Pickler):
    def reducer_override(self, value):
        return (dict, (dict(value),)) if type(value) is collections.defaultdict else NotImplemented


def hook(event, args):
    if event != "open":
        return
    if "bake.shared.code_ran" in sys.modules:
        table = getattr(sys.modules["bake.shared.code_ran"], "_PARSED", None)
        if table is not None and not gave:
            gave.append(table)
            table.update(parsed)
        return
    if not isinstance(args[0], (str, bytes)):
        return
    mode, flags = args[1], args[2]
    if any(c in mode for c in "wax+") if isinstance(mode, str) else flags & (os.O_WRONLY | os.O_RDWR):
        return
    path = os.path.realpath(os.fsdecode(args[0]))
    if path.startswith(root + os.sep) and not path.endswith((".py", ".pyc", ".pyi", ".so")) and os.path.isfile(path):
        seen.append(os.path.relpath(path, root).replace(os.sep, "/"))


sys.addaudithook(hook)
gc.disable()
found, running, todo = {}, {}, sorted(names, reverse=True)
while todo or running:
    while todo and len(running) < jobs:
        name = todo.pop()
        read, write = os.pipe()
        pid = os.fork()
        if pid == 0:
            os.close(read)
            quiet = os.open(os.devnull, os.O_WRONLY)
            os.dup2(quiet, 1)
            os.dup2(quiet, 2)
            try:
                importlib.import_module(name)
                failed = None
            except BaseException as error:
                failed = "%s: %s" % (type(error).__name__, error)
            made = {path: held for table in gave for path, held in table.items() if path not in parsed}
            with os.fdopen(write, "wb") as handle:
                Plain(handle).dump([sorted(set(seen)), failed, made])
            os._exit(0)
        os.close(write)
        running[pid] = (name, read)
    pid, (name, read) = next(iter(running.items()))
    del running[pid]
    with os.fdopen(read, "rb") as handle:
        data = handle.read()
    os.waitpid(pid, 0)
    read_before, failed, made = pickle.loads(data) if data else ([], "no answer", {})
    parsed.update(made)
    if read_before or failed:
        found[name] = {"read": read_before, "failed": failed}
print(json.dumps(found, sort_keys=True))
"""


def modules_under(root, folder="bake"):
    """The dotted names of every module under `folder` of `root`."""
    out = []
    for base, _dirs, names in os.walk(os.path.join(root, folder)):
        for name in names:
            if name.endswith(".py"):
                out.append(module_name(os.path.relpath(os.path.join(base, name), root).replace(os.sep, "/")))
    return sorted(out)


def tools_libraries(root, sources=None):
    """The dotted names (as the steps' sys.path finds them: tools/ on it) of the tools modules a module of bake/, tools/ or tests/ imports by
    name: the tools libraries. A tools file no source imports is a script, run as __main__. `sources`: those already
    parsed ({rel: Source})."""
    tools = set(modules_under(os.path.join(root, "tools"), "."))
    found = set()
    for folder in ("bake", "tools", "tests"):
        for base, _dirs, names in os.walk(os.path.join(root, folder)):
            for name in names:
                if not name.endswith(".py"):
                    continue
                path = os.path.join(base, name)
                parsed = (sources or {}).get(os.path.relpath(path, root).replace(os.sep, "/"))
                if parsed is None:
                    with open(path, encoding="utf-8") as handle:
                        try:
                            tree = ast.parse(handle.read())
                        except SyntaxError:
                            continue
                for node in _statements(parsed.tree if parsed is not None else tree):
                    if isinstance(node, ast.Import):
                        said = [alias.name for alias in node.names]
                    elif isinstance(node, ast.ImportFrom) and not node.level and node.module:
                        said = [node.module] + [node.module + "." + alias.name for alias in node.names]
                    else:
                        continue
                    found.update(name.removeprefix("tools.") for name in said if name.removeprefix("tools.") in tools)
    return sorted(found)


def outside_imports(sources):
    """The modules `sources` ({rel: Source}) import by absolute name but the project's own: the standard library and third-party ones."""
    return sorted({module for source in sources.values() for module, _attr in source.imports.values()
                   if module and module.partition(".")[0] not in PROJECT_ROOTS})


def import_reads(root, names, outside=(), jobs=4):
    """{module: {"read": [the project data files (under `root`, no code) it opened before bake.shared.code_ran was loaded], "failed": why its
    import failed, or None}} of the modules `names`, each imported in a process forked from one that imported nothing of the project (only
    the modules `outside` that are the standard library's or installed packages', loaded once before the forks: outside_imports()); a module that read none and
    imported is left out. code_ran's own parses of the project's files go on to the later forks: each holds its file's stamp, and it asks again
    where that moved."""
    asked = {"names": sorted(names), "outside": sorted(outside)}
    done = subprocess.run([sys.executable, "-c", IMPORT_READS_DRIVER, root, str(jobs)], input=json.dumps(asked), cwd=root, check=True,
                          capture_output=True, text=True, env=dict(os.environ, OMP_NUM_THREADS="1", OPENBLAS_NUM_THREADS="1"))
    return json.loads(done.stdout)


def steps_reach(root, manifest):
    """The project-relative Python files a release step's run can import: the declared files of every STEP_CODE row."""
    files = set()
    for name in manifest.STEP_CODE:
        for path in manifest.declared_files(name):
            if path.endswith(".py"):
                files.add(os.path.relpath(path, root).replace(os.sep, "/"))
    return files


def _in(rel, scope):
    return scope is None or rel in scope


def _top_functions(tree):
    return {node.name: node for node in tree.body if isinstance(node, (ast.FunctionDef, ast.AsyncFunctionDef))}


def _body_nodes(function):
    """The nodes a call of `function` runs: its body, but nested functions and lambdas."""
    stack = list(function.body)
    while stack:
        node = stack.pop()
        if isinstance(node, (ast.FunctionDef, ast.AsyncFunctionDef)):
            stack += node.decorator_list + [d for d in node.args.defaults + node.args.kw_defaults if d is not None]
            continue
        if isinstance(node, ast.Lambda):
            continue
        yield node
        stack += list(ast.iter_child_nodes(node))


def import_time(tree):
    """The nodes a module runs at import: its body but function bodies, class method bodies and the main block, and the body of each
    of its own top-level functions that runs at import, called from there by its name."""
    stack = list(tree.body)
    out = []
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
        out.append(node)
        stack += list(ast.iter_child_nodes(node))
    functions = _top_functions(tree)
    called = set()
    queue = list(out)
    while queue:
        node = queue.pop()
        if isinstance(node, ast.Call) and isinstance(node.func, ast.Name) and node.func.id in functions and node.func.id not in called:
            called.add(node.func.id)
            body = list(_body_nodes(functions[node.func.id]))
            out += body
            queue += body
    return out


def _aliases(source, nodes, runners):
    """{name: modules} of the names bound, among `nodes`, to a project module or an attribute or item of one (`table = x.TABLE`), and
    of the parameters of the module's own helpers that the import calls with one (`init(x.TABLE)`). The sets only grow, so the
    reading ends however often a name is bound again."""
    found = {}
    functions = _top_functions(source.tree)
    source.aliases = found

    def bind(name, value):
        if not isinstance(value, (ast.Name, ast.Attribute, ast.Subscript)):
            return False
        module = source.origin(value)
        if not project(module, runners):
            return False
        held = found.setdefault(name, set())
        if module in held:
            return False
        held.add(module)
        return True
    changed = True
    while changed:
        changed = False
        for node in nodes:
            if isinstance(node, (ast.Assign, ast.AnnAssign)) and node.value is not None:
                targets = node.targets if isinstance(node, ast.Assign) else [node.target]
                for target in targets:
                    if isinstance(target, ast.Name):
                        changed |= bind(target.id, node.value)
            elif isinstance(node, ast.Call) and isinstance(node.func, ast.Name) and node.func.id in functions \
                    and node.func.id not in source.imports:
                function = functions[node.func.id]
                params = function.args.posonlyargs + function.args.args
                for param, value in zip(params, node.args):
                    if isinstance(value, ast.Starred):
                        break
                    changed |= bind(param.arg, value)
                for keyword in node.keywords:
                    if keyword.arg in _parameters(function):
                        changed |= bind(keyword.arg, keyword.value)
    return found


def mutations(sources, runners=(), scope=None):
    out = []
    for rel, source in sources.items():
        if not _in(rel, scope):
            continue
        decorators = set()
        for node in source.nodes:
            if isinstance(node, (ast.FunctionDef, ast.AsyncFunctionDef, ast.ClassDef)):
                decorators |= {id(d) for d in node.decorator_list}
        nodes = import_time(source.tree)
        _aliases(source, nodes, runners)
        for node in nodes:
            said = None
            if isinstance(node, (ast.Assign, ast.AugAssign, ast.AnnAssign, ast.Delete)):
                targets = node.targets if isinstance(node, (ast.Assign, ast.Delete)) else [node.target]
                for target in targets:
                    if isinstance(target, (ast.Attribute, ast.Subscript)) and project(source.origin(target), runners):
                        said = ast.unparse(target)
            elif isinstance(node, ast.Call):
                func = node.func
                name = source.canonical(func)
                if name in ("setattr", "delattr") and node.args and project(source.origin(node.args[0]), runners):
                    said = ast.unparse(node)
                elif isinstance(func, ast.Attribute) and func.attr in MUTATORS and project(source.origin(func.value), runners):
                    said = ast.unparse(node)
            if id(node) in decorators and project(source.origin(node), runners):
                said = "@" + ast.unparse(node)
            if said:
                out.append("%s:%d %s" % (rel, node.lineno, said[:80]))
        source.aliases = {}
    return sorted(set(out))


VALUES = (ast.Name, ast.Attribute, ast.Subscript, ast.Call)


SCOPES = (ast.FunctionDef, ast.AsyncFunctionDef, ast.Lambda, ast.ListComp, ast.SetComp, ast.DictComp, ast.GeneratorExp)


def _bound_here(scope):
    """The names a function, lambda or comprehension binds itself (parameters, stores, loop targets), not by an import; read once a
    scope."""
    held = getattr(scope, "bound_names", None)
    if held is None:
        held = scope.bound_names = _bound_names(scope)
    return held


def _bound_names(scope):
    names = set()
    if isinstance(scope, (ast.FunctionDef, ast.AsyncFunctionDef, ast.Lambda)):
        args = scope.args
        names |= {a.arg for a in args.posonlyargs + args.args + args.kwonlyargs + [a for a in (args.vararg, args.kwarg) if a is not None]}
    for sub in ast.walk(scope):
        if isinstance(sub, ast.Name) and isinstance(sub.ctx, ast.Store):
            names.add(sub.id)
    return names


def _shadowed(node, parents):
    """Whether the head name of `node` is bound, in a function or comprehension around it, by something but an import."""
    while isinstance(node, ast.Attribute):
        node = node.value
    head = node.id
    up = parents.get(id(node))
    while up is not None:
        if isinstance(up, SCOPES) and head in _bound_here(up):
            return True
        up = parents.get(id(up))
    return False


class Modules:
    """Where a project module is held as a value, followed through the code: a name bound to one (`m = x`, a parameter a call hands one
    to, `sys.modules[__name__]`), a top-level function returning one, each with the modules it may be. A module handed anywhere else (a
    container, an attribute, a class, a method, a starred argument) is a hand-off no reader can follow. Followed over every source, so a
    module handed from outside the reach is followed into it."""

    def __init__(self, sources, runners):
        self.sources = sources
        self.runners = runners
        self.parents = {rel: source.parents for rel, source in sources.items()}
        self.scopes = {rel: source.scopes for rel, source in sources.items()}
        self.tops = {rel: _top_functions(source.tree) for rel, source in sources.items()}
        self.by_id = {(rel, id(node)): node for rel, tops in self.tops.items() for node in tops.values()}
        self.by_module = {source.name: rel for rel, source in sources.items()}
        self.heads = {rel: {name for name, (module, _attr) in source.imports.items() if project(module)} for rel, source in sources.items()}
        self.returning = set()
        values = {rel: self._candidates(source) for rel, source in sources.items()}
        self.names = {}
        self.returners = {}
        self.lost = {}
        self.held_by = {}
        changed = True
        while changed:
            changed = False
            self.lost = {}
            self.held_by = {}
            for rel, nodes in values.items():
                heads = self.heads[rel]
                for node, head, called in nodes:
                    if head not in heads if called is None else called not in self.returning:
                        continue
                    held = self.modules(rel, node)
                    if held:
                        changed |= self._follow(rel, node, held)

    def _candidates(self, source):
        """[(node, head, called)] of the nodes that may hold a module: a name or chain once its `head` is a project import or a followed name
        (self.heads), a call once a function named `called` returns one (self.returning), and `sys.modules[__name__]`."""
        out = []
        for node in source.nodes:
            if isinstance(node, (ast.Name, ast.Attribute)):
                name = dotted(node) if isinstance(node.ctx, ast.Load) else None
                if name:
                    out.append((node, name.partition(".")[0], None))
            elif isinstance(node, ast.Call):
                if isinstance(node.func, (ast.Name, ast.Attribute)):
                    out.append((node, None, (source.canonical(node.func) or node.func.attr).rpartition(".")[2]))
            elif isinstance(node, ast.Subscript) and source.canonical(node.value) == "sys.modules" and own_module(node.slice):
                self.heads[source.rel].add(node)
                out.append((node, node, None))
        return out

    def enclosing(self, rel, node):
        return self.scopes[rel].get(id(node))

    def held(self, rel, node, name):
        """The modules the name `name` read at `node` may hold: its function's binding, else (where its function binds no such name)
        the module's own."""
        held = self.names.get(self._key(rel, node, name))
        if held:
            return held
        scope = self.enclosing(rel, node)
        if scope is not None and _binds(scope, name):
            return set()
        return self.names.get((rel, None, name), set())

    def _key(self, rel, node, name):
        scope = self.enclosing(rel, node)
        return rel, id(scope) if scope is not None else None, name

    def _walk(self, module, parts):
        """The module that `module`.`parts` names, through that module's own imports, else None."""
        for part in parts:
            known = self.sources[self.by_module[module]].known if module in self.by_module else ()
            if module + "." + part in known:
                module = module + "." + part
                continue
            source = self.sources.get(self.by_module.get(module))
            bound = source.imports.get(part) if source is not None else None
            if bound is None:
                return None
            full = ".".join(p for p in bound if p)
            if full not in self.by_module:
                return None
            module = full
        return module

    def imported(self, source, name):
        """The module the dotted name `name` reaches from an import binding of `source`, through the modules' own imports at any depth
        (`relay.backend`, where relay holds `from bake import impl as backend`), else None. An outside module keeps its own name."""
        head, _dot, rest = name.partition(".")
        if head not in source.imports:
            return None
        module, attr = source.imports[head]
        parts = ([attr] if attr is not None else []) + (rest.split(".") if rest else [])
        if module not in self.by_module:
            return source.module_of(name)
        return self._walk(module, parts)

    def modules(self, rel, node):
        """The project modules `node` (read, not stored) may hold, as a value; empty when it holds none."""
        source = self.sources[rel]
        if isinstance(node, (ast.Name, ast.Attribute)) and not isinstance(getattr(node, "ctx", None), ast.Load):
            return set()
        if isinstance(node, (ast.Name, ast.Attribute)):
            parent = self.parents[rel].get(id(node))
            if isinstance(parent, ast.Attribute) and parent.value is node and self.modules(rel, parent):
                return set()
            name = dotted(node)
            if name:
                head, _dot, rest = name.partition(".")
                held = self.held(rel, node, head)
                if held:
                    found = {self._walk(m, rest.split(".") if rest else []) for m in held}
                    return {m for m in found if m is not None}
            module = self.imported(source, name) if name else None
            if project(module, self.runners) and not _shadowed(node, self.parents[rel]):
                return {module}
            return set()
        if isinstance(node, ast.Subscript):
            if source.canonical(node.value) == "sys.modules" and own_module(node.slice) and project(source.name, self.runners):
                return {source.name}
            return set()
        if isinstance(node, ast.Call):
            return set(self.returners.get(self._callee(rel, node.func), ()))
        return set()

    def _callee(self, rel, func):
        """(rel, function id) of the project function a call names, else None: a top-level function of its own source, of an imported
        module, or of a module a held name holds."""
        source = self.sources[rel]
        if isinstance(func, ast.Name) and func.id not in source.imports:
            found = self.tops[rel].get(func.id)
            return (rel, id(found)) if found is not None else None
        name = dotted(func)
        if not name:
            return None
        if "." not in name:
            module, _dot, function = (source.canonical(func) or "").rpartition(".")
            other = self.by_module.get(module)
            found = self.tops[other].get(function) if other is not None else None
            return (other, id(found)) if found is not None else None
        head, _dot, rest = name.partition(".")
        held = self.held(rel, func, head)
        if held:
            module_path, _dot, function = rest.rpartition(".")
            for module in sorted(held):
                owner = self._walk(module, module_path.split(".") if module_path else [])
                found = self.tops[self.by_module[owner]].get(function) if owner in self.by_module else None
                if found is not None:
                    return self.by_module[owner], id(found)
            return None
        module, _dot, function = (source.canonical(func) or "").rpartition(".")
        other = self.by_module.get(module)
        if other is None:
            return None
        found = self.tops[other].get(function)
        return (other, id(found)) if found is not None else None

    def _function(self, key):
        return self.by_id.get(key)

    def _add(self, table, key, held):
        if table is self.names:
            self.heads[key[0]].add(key[2])
        else:
            self.returning.add(self.by_id[key].name)
        before = table.setdefault(key, set())
        if held <= before:
            return False
        before |= held
        return True

    def _follow(self, rel, node, held):
        """Records what holding the modules `held` in `node` binds; a hand-off it cannot follow goes to `lost`."""
        parent = self.parents[rel].get(id(node))
        source = self.sources[rel]
        if isinstance(parent, ast.Attribute) and parent.value is node:
            return False
        if isinstance(parent, ast.Call) and parent.func is node:
            return False
        if isinstance(parent, ast.Call) and parent.args and parent.args[0] is node \
                and source.canonical(parent.func) in NAMED_READS | {"vars", "dir"}:
            return False
        if isinstance(parent, (ast.Assign, ast.AnnAssign)) and parent.value is node:
            targets = parent.targets if isinstance(parent, ast.Assign) else [parent.target]
            if all(isinstance(t, ast.Name) for t in targets):
                self.held_by[(rel, node.lineno, node.col_offset)] = "a module bound to a name: " + ast.unparse(parent)
                return any([self._add(self.names, self._key(rel, parent, t.id), held) for t in targets])
        if isinstance(parent, ast.Return):
            scope = self.enclosing(rel, parent)
            if scope is not None and scope in source.tree.body:
                self.held_by[(rel, node.lineno, node.col_offset)] = "a function returning a module: " + ast.unparse(parent)
                return self._add(self.returners, (rel, id(scope)), held)
        if isinstance(parent, ast.keyword) and parent.arg is not None:
            call = self.parents[rel].get(id(parent))
            callee = self._callee(rel, call.func) if isinstance(call, ast.Call) else None
            function = self._function(callee) if callee else None
            if function is not None and parent.arg in _parameters(function):
                return self._add(self.names, (callee[0], id(function), parent.arg), held)
        if isinstance(parent, ast.Call) and node in parent.args:
            callee = self._callee(rel, parent.func)
            function = self._function(callee) if callee else None
            index = parent.args.index(node)
            params = function.args.posonlyargs + function.args.args if function is not None else []
            if function is not None and index < len(params) and not any(isinstance(a, ast.Starred) for a in parent.args[:index + 1]):
                return self._add(self.names, (callee[0], id(function), params[index].arg), held)
        self.lost[(rel, node.lineno, node.col_offset)] = "a module handed on where its reads cannot be followed: " + ast.unparse(parent or node)
        return False

    def is_module(self, rel, node):
        return bool(self.modules(rel, node))


_FOLLOWED = {}


def modules_of(sources, runners=()):
    """The one Modules of `sources` and `runners`, built once a process: dynamic_reads() and module_values() read the same."""
    key = id(sources), tuple(runners)
    if key not in _FOLLOWED:
        _FOLLOWED[key] = sources, Modules(sources, runners)
    return _FOLLOWED[key][1]


def _binds(function, name):
    """Whether a function binds `name` itself (a parameter or a store not declared global), shadowing the module's."""
    declared = getattr(function, "global_names", None)
    if declared is None:
        declared = function.global_names = {name for n in _statements(function) if isinstance(n, ast.Global) for name in n.names}
    return name not in declared and name in _bound_here(function)


def _parameters(function):
    args = function.args
    return {a.arg for a in args.posonlyargs + args.args + args.kwonlyargs}


def dynamic_reads(sources, runners=(), scope=None):
    out = []
    held = modules_of(sources, runners)
    for rel, source in sources.items():
        if not _in(rel, scope):
            continue
        for node in source.nodes:
            said = None
            if isinstance(node, ast.ImportFrom) and any(alias.name == "*" for alias in node.names):
                said = "from %s import *" % node.module
            elif isinstance(node, ast.Call):
                name = source.canonical(node.func) or ""
                args = node.args
                if name in ("globals", "locals") or (name == "vars" and (not args or held.is_module(rel, args[0]))):
                    said = ast.unparse(node)
                elif name in NAMED_READS and len(args) > 1 and held.is_module(rel, args[0]) and not isinstance(args[1], ast.Constant):
                    said = ast.unparse(node)
                elif name in ("__import__", "importlib.import_module", "importlib.__import__"):
                    said = ast.unparse(node)
                elif name in MODULE_LOOKUPS and not runner_constant(args, runners):
                    said = ast.unparse(node)
            elif isinstance(node, ast.Subscript) and source.canonical(node.value) == "sys.modules" \
                    and not runner_constant([node.slice], runners) and not own_module(node.slice):
                said = ast.unparse(node)
            elif isinstance(node, ast.Attribute) and node.attr == "__dict__" and held.is_module(rel, node.value):
                said = ast.unparse(node)
            if said:
                out.append("%s:%d %s" % (rel, node.lineno, said[:80]))
    return sorted(set(out))


def module_values(sources, runners=(), scope=None):
    """Where a project module is held as a value but by an import binding or the module naming itself (sys.modules[__name__],
    type(self).__module__): a name bound to one (`m = x`, `P = sys.modules[__name__]`), a function returning one, one stored in a
    container or an attribute or handed to a class or a method. A module handed straight to a project function stays allowed: its
    parameter is followed (Modules)."""
    held = modules_of(sources, runners)
    out = []
    for table in (held.held_by, held.lost):
        for (rel, line, _column), said in table.items():
            if _in(rel, scope):
                out.append("%s:%d %s" % (rel, line, said[:90]))
    return sorted(set(out))


def own_module(node):
    """`__name__` or `type(self).__module__`: a module naming itself, whose code has run."""
    return ast.unparse(node) in ("__name__", "type(self).__module__")


def runner_constant(args, runners):
    return bool(args) and isinstance(args[0], ast.Constant) and args[0].value in runners


LAUNCHERS = ("bake.shared.step_record.command", "bake.shared.step_record.asked")
SEVERAL = object()


def _start_call(source, call):
    """(argv node, program node or None, may be the launcher's, may be an own restart) of a call that starts a process, else None. The
    program is what runs: an exec's or spawn's path, a subprocess call's `executable=`; None where argv's first element is it."""
    name = source.canonical(call.func)
    keyword = {k.arg: k.value for k in call.keywords if k.arg}
    if name in STARTS:
        argv = call.args[0] if call.args else keyword.get("args")
        return argv, keyword.get("executable"), "executable" not in keyword, False
    if name in EXECS:
        at = 1 if name.startswith("os.spawn") else 0
        path = call.args[at] if len(call.args) > at else keyword.get("path") or keyword.get("file")
        listed = name.rstrip("e").endswith(("v", "vp"))
        argv = (call.args[at + 1] if len(call.args) > at + 1 else keyword.get("args")) if listed else None
        return argv, path, False, listed and at == 0
    return None


def _bindings(name, scope):
    """The nodes that bind `name` in `scope` (not inside its nested functions): assignments of every kind, loop and with targets."""
    nodes = _body_nodes(scope) if isinstance(scope, (ast.FunctionDef, ast.AsyncFunctionDef)) else _module_nodes(scope)
    out = []
    for sub in nodes:
        if isinstance(sub, (ast.Assign, ast.AugAssign, ast.AnnAssign, ast.For, ast.AsyncFor, ast.With, ast.AsyncWith, ast.NamedExpr,
                            ast.comprehension, ast.ExceptHandler, ast.Delete)):
            if isinstance(sub, ast.ExceptHandler):
                hit = sub.name == name
            else:
                hit = any(isinstance(n, ast.Name) and n.id == name for target in _targets(sub) for n in ast.walk(target))
            if hit:
                out.append(sub)
        elif isinstance(sub, (ast.Import, ast.ImportFrom)) and any((a.asname or a.name.partition(".")[0]) == name for a in sub.names):
            out.append(sub)
    return out


def _targets(node):
    """The target expressions a binding statement stores into (not the statements in its body)."""
    if isinstance(node, (ast.Assign, ast.Delete)):
        return node.targets
    if isinstance(node, (ast.AugAssign, ast.AnnAssign, ast.For, ast.AsyncFor, ast.NamedExpr, ast.comprehension)):
        return [node.target]
    if isinstance(node, (ast.With, ast.AsyncWith)):
        return [item.optional_vars for item in node.items if item.optional_vars is not None]
    return []


def _module_nodes(tree):
    stack = list(tree.body)
    while stack:
        node = stack.pop()
        if isinstance(node, (ast.FunctionDef, ast.AsyncFunctionDef, ast.ClassDef, ast.Lambda)):
            continue
        yield node
        stack += list(ast.iter_child_nodes(node))


def _assigned(name, scope):
    """The value `name` holds in `scope` when the scope binds it once, by a plain assignment (a list or a call's list it only extends
    with `+=` keeps its head); SEVERAL where it binds it otherwise or more than once, on whatever path; None where it does not bind it."""
    found = _bindings(name, scope)
    if not found:
        return None
    plain = [b for b in found if isinstance(b, ast.Assign) and len(b.targets) == 1 and isinstance(b.targets[0], ast.Name)]
    grown = [b for b in found if isinstance(b, ast.AugAssign) and isinstance(b.op, ast.Add)]
    if len(plain) != 1 or len(plain) + len(grown) != len(found):
        return SEVERAL
    value = plain[0].value
    if grown and not (isinstance(value, (ast.List, ast.Tuple)) and value.elts or isinstance(value, ast.Call)):
        return SEVERAL
    return value


def _resolved(node, scope, source, depth=0):
    """The expression `node` stands for: a name's last assignment in its function, else in its module, else what a project module
    binds it to; a call of a module function its one return. A name the source binds nowhere (a parameter) stays a name."""
    if depth > 6 or node is None:
        return node
    if isinstance(node, ast.Name):
        if scope is not source.tree:
            value = _assigned(node.id, scope)
            if value is SEVERAL:
                return None
            if value is not None:
                return _resolved(value, scope, source, depth + 1)
            if _is_parameter(node.id, scope):
                return node
        value = _assigned(node.id, source.tree)
        if value is SEVERAL:
            return None
        return _resolved(value, source.tree, source, depth + 1) if value is not None else node
    if isinstance(node, ast.Call) and isinstance(node.func, ast.Name):
        function = _top_functions(source.tree).get(node.func.id)
        if function is not None:
            returns = [r.value for r in ast.walk(function) if isinstance(r, ast.Return) and r.value is not None]
            if len(returns) == 1:
                return _resolved(returns[0], function, source, depth + 1)
    return node


def _is_parameter(name, scope):
    if not isinstance(scope, (ast.FunctionDef, ast.AsyncFunctionDef)):
        return False
    args = scope.args
    every = args.posonlyargs + args.args + args.kwonlyargs + [a for a in (args.vararg, args.kwarg) if a is not None]
    return any(a.arg == name for a in every)


def _program(argv):
    """The first element of a resolved argv: a list or tuple's first item, a `+` chain's left end, a command string; else None."""
    while isinstance(argv, ast.BinOp) and isinstance(argv.op, ast.Add):
        argv = argv.left
    if isinstance(argv, (ast.List, ast.Tuple)) and argv.elts:
        return argv.elts[0]
    if isinstance(argv, ast.Constant) and isinstance(argv.value, str):
        return argv
    return None


def python_program(text):
    """Whether a program or command string starts Python: a python interpreter, or a .py script run by its shebang."""
    words = text.split()
    first = words[0] if words else ""
    return "python" in os.path.basename(first) or first.endswith(".py")


def told_program(source, program, scope):
    """"python", "other" or "untold" for the program element of an argv: a string constant tells, sys.executable is python, anything
    the source does not resolve to a constant (a parameter, a computed string, a starred list) is untold."""
    if program is None or isinstance(program, ast.Starred):
        return "untold"
    program = _resolved(program, scope, source)
    if source.canonical(program) == "sys.executable":
        return "python"
    if isinstance(program, ast.Constant) and isinstance(program.value, str):
        return "python" if python_program(program.value) else "other"
    return "untold"


def own_restart(source, argv):
    """`[sys.executable] + sys.orig_argv[1:]`: the process starting itself again as it was started, launcher included."""
    if not (isinstance(argv, ast.BinOp) and isinstance(argv.op, ast.Add)):
        return False
    left, right = argv.left, argv.right
    return isinstance(left, ast.List) and len(left.elts) == 1 and source.canonical(left.elts[0]) == "sys.executable" \
        and isinstance(right, ast.Subscript) and source.canonical(right.value) == "sys.orig_argv" and ast.unparse(right.slice) == "1:"


def python_starts(sources, skip=(), scope=None):
    """The starts of `sources` in `scope` whose program is Python or untold; `skip` holds files ("bake/x.py") and functions
    ("bake/x.py::name") whose starts are judged by their own reason."""
    out = []
    for rel, source in sources.items():
        if not _in(rel, scope) or rel in skip:
            continue
        if not any(isinstance(node, ast.Call) and _start_call(source, node) for node in source.nodes):
            continue
        scopes = [n for n in source.nodes if isinstance(n, (ast.FunctionDef, ast.AsyncFunctionDef))] + [source.tree]
        seen = set()
        for scope_node in scopes:
            if "%s::%s" % (rel, getattr(scope_node, "name", "")) in skip:
                seen |= {id(call) for call in ast.walk(scope_node)}
                continue
            for call in ast.walk(scope_node):
                if id(call) in seen or not isinstance(call, ast.Call):
                    continue
                started = _start_call(source, call)
                if started is None:
                    continue
                seen.add(id(call))
                argv_node, program, launcher_ok, restart_ok = started
                argv = _resolved(argv_node, scope_node, source)
                if launcher_ok and isinstance(argv, ast.Call) and source.canonical(argv.func) in LAUNCHERS:
                    continue
                if restart_ok and own_restart(source, argv) and told_program(source, program, scope_node) == "python" \
                        and source.canonical(_resolved(program, scope_node, source)) == "sys.executable":
                    continue
                if program is None:
                    program = _program(argv) if argv is not None else None
                if told_program(source, program, scope_node) != "other":
                    out.append("%s:%d %s" % (rel, call.lineno, ast.unparse(call)[:90]))
    return sorted(set(out))
