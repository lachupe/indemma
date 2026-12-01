"""The files a Python module walks by glob, read from its AST, for tools/pick_tests.py (FIX.416).

A test that lists files by pattern (Path.glob/rglob, glob.glob/iglob, os.walk, os.listdir/scandir/iterdir, `git ls-files`)
imports none of the files it checks, so no import or written path picks it. `walked(tree, path)` returns the fnmatch
globs over repository paths such a module walks, and the walks it could not resolve:

    Path(ROOT / "src").rglob("*.gd")          -> src/*.gd
    glob.glob(os.path.join(TOOLS, "*.py"))    -> tools/*.py        (TOOLS = ROOT / "tools" anywhere in the module)
    os.walk(os.path.join(ROOT, base))         -> base/*            (base looped over a constant tuple)
    git ls-files docs/tasks                   -> docs/tasks/*

A root is a path expression evaluated without running anything: strings, `/` and os.path.join, dirname, `.parent`,
`.resolve()`, `__file__` (the module's own path), names assigned anywhere in the module (all their values), loop
variables over constant tuples, dict values. A walk of a temporary tree (tempfile) is not the repository's and is left
out. A root that cannot be evaluated (a computed folder, a function argument) is unresolved: the picker keeps the
module's other reach and reports it (`tools/pick_tests.py --unresolved`)."""
from __future__ import annotations

import ast
import posixpath
import re

OUT = "\0outside"      # a path that is not in the repository (a temporary tree)
TEMP = re.compile(r"mkdtemp|TemporaryDirectory|NamedTemporaryFile|tempfile|tmp_path|gettempdir")
GLOBBERS = {"glob", "rglob"}
LISTERS = {"walk", "listdir", "scandir", "iterdir"}
Values = "frozenset[str] | None"


def _join(a: str, b: str) -> str:
    if OUT in (a, b):
        return OUT
    if b.startswith("/"):
        return OUT
    joined = posixpath.normpath(posixpath.join(a, b)) if (a or b) else ""
    if joined == ".":
        return ""
    return OUT if joined.startswith("..") else joined


class Evaluator:
    """Evaluates a path expression of one module to the set of repository paths it may be ("" is the root)."""

    def __init__(self, tree: ast.AST, path: str):
        self.path = path
        self.assigned: dict[str, list[ast.AST]] = {}
        self.looped: dict[str, list[ast.AST]] = {}
        self.busy: set = set()
        for node in ast.walk(tree):
            if isinstance(node, ast.Assign):
                for target in node.targets:
                    self._bind(self.assigned, target, node.value)
            elif isinstance(node, (ast.AnnAssign, ast.NamedExpr)) and node.value is not None:
                self._bind(self.assigned, node.target, node.value)
            elif isinstance(node, (ast.For, ast.comprehension)):
                self._bind(self.looped, node.target, node.iter)
        self._bind_parameters(tree)

    def _bind_parameters(self, tree: ast.AST) -> None:
        """A function's parameter is what its default says, and what each call of it in the module passes."""
        defs = {n.name: n for n in ast.walk(tree) if isinstance(n, (ast.FunctionDef, ast.AsyncFunctionDef))}
        for fn in defs.values():
            a = fn.args
            positional = a.posonlyargs + a.args
            for arg, default in zip(positional[len(positional) - len(a.defaults):], a.defaults):
                self.assigned.setdefault(arg.arg, []).append(default)
            for arg, default in zip(a.kwonlyargs, a.kw_defaults):
                if default is not None:
                    self.assigned.setdefault(arg.arg, []).append(default)
        for call in (n for n in ast.walk(tree) if isinstance(n, ast.Call)):
            fn = defs.get(call.func.id if isinstance(call.func, ast.Name) else getattr(call.func, "attr", ""))
            if fn is None:
                continue
            names = [x.arg for x in fn.args.posonlyargs + fn.args.args]
            if names and names[0] in ("self", "cls"):
                names = names[1:]
            for name, value in zip(names, call.args):
                if not isinstance(value, ast.Starred):
                    self.assigned.setdefault(name, []).append(value)
            if fn.args.vararg and len(call.args) > len(names):
                self.assigned.setdefault(fn.args.vararg.arg, []).append(ast.Tuple(elts=call.args[len(names):], ctx=ast.Load()))
            for kw in call.keywords:
                if kw.arg:
                    self.assigned.setdefault(kw.arg, []).append(kw.value)

    @staticmethod
    def _bind(table: dict[str, list[ast.AST]], target: ast.AST, value: ast.AST) -> None:
        name = target.id if isinstance(target, ast.Name) else target.attr if isinstance(target, ast.Attribute) else None
        if name:
            table.setdefault(name, []).append(value)

    def _name(self, name: str) -> "frozenset[str] | None":
        if name in self.busy:
            return frozenset()      # a name passed on to itself (a recursive call) adds nothing
        self.busy.add(name)
        try:
            out: set[str] = set()
            for value in self.assigned.get(name, ()):
                got = self.paths(value)
                if got is None:
                    return None
                out |= got
            for source in self.looped.get(name, ()):
                got = self.elements(source)
                if got is None:
                    return None
                out |= got
            return frozenset(out) if (name in self.assigned or name in self.looped) else None
        finally:
            self.busy.discard(name)

    def resolve(self, node: ast.AST) -> "frozenset[str] | None":
        return self.paths(node) or None

    def elements(self, node: ast.AST) -> "frozenset[str] | None":
        """The path values an iterable holds: a tuple or list of path expressions, a dict's values, sorted(...) of one."""
        if isinstance(node, (ast.Tuple, ast.List, ast.Set)):
            out: set[str] = set()
            for item in node.elts:
                got = self.elements(item) if isinstance(item, (ast.Tuple, ast.List)) else self.paths(item)
                if got is None:
                    return None
                out |= got
            return frozenset(out)
        if isinstance(node, ast.Dict):
            return self.elements(ast.Tuple(elts=list(node.values), ctx=ast.Load()))
        if isinstance(node, ast.Subscript):
            return self.elements(node.value)
        if isinstance(node, ast.Call) and node.args and getattr(node.func, "id", "") in ("sorted", "list", "tuple", "set"):
            return self.elements(node.args[0])
        if isinstance(node, (ast.Name, ast.Attribute)):
            name = node.id if isinstance(node, ast.Name) else node.attr
            if ("e", name) in self.busy:
                return frozenset()
            self.busy.add(("e", name))
            try:
                out = set()
                for value in self.assigned.get(name, ()):
                    got = self.elements(value)
                    if got is None:
                        return None
                    out |= got
                return frozenset(out) if name in self.assigned else None
            finally:
                self.busy.discard(("e", name))
        return None

    def paths(self, node: ast.AST) -> "frozenset[str] | None":
        if isinstance(node, ast.Constant):
            return frozenset({node.value}) if isinstance(node.value, str) and "\n" not in node.value else None
        if isinstance(node, (ast.Name, ast.Attribute)):
            if isinstance(node, ast.Name) and node.id == "__file__":
                return frozenset({self.path})
            name = node.id if isinstance(node, ast.Name) else node.attr
            if name in ("parent", "parents") and isinstance(node, ast.Attribute):
                inner = self.paths(node.value)
                return None if inner is None else frozenset(_join(p, "..") for p in inner)
            if TEMP.search(name):
                return frozenset({OUT})
            if isinstance(node, ast.Attribute) and self.paths(node.value) == frozenset({OUT}):
                return frozenset({OUT})     # self.tmp.name of a temporary directory
            if name == "ROOT" and isinstance(node, ast.Attribute) and isinstance(node.value, ast.Name):
                return frozenset({""})      # store_paths.ROOT, paths.ROOT: the repository root by the project's convention
            got = self._name(name)
            if got is None and isinstance(node, ast.Attribute):
                inner = self.paths(node.value)
                return frozenset({OUT}) if inner == frozenset({OUT}) else None
            return got
        if isinstance(node, ast.Subscript):
            inner = node.value
            if isinstance(inner, ast.Attribute) and inner.attr == "parents" and isinstance(node.slice, ast.Constant):
                base = self.paths(inner.value)
                if base is None:
                    return None
                return frozenset(self._up(p, node.slice.value + 1) for p in base)
            return self.elements(node)
        if isinstance(node, ast.BinOp) and isinstance(node.op, ast.Div):
            return self._combine(node.left, [node.right])
        if isinstance(node, ast.Call):
            func = node.func
            name = func.attr if isinstance(func, ast.Attribute) else getattr(func, "id", "")
            text = ast.unparse(func)
            if TEMP.search(text):
                return frozenset({OUT})
            if name == "join" and node.args:
                return self._combine(node.args[0], node.args[1:])
            if name in ("dirname",) and node.args:
                inner = self.paths(node.args[0])
                return None if inner is None else frozenset(self._up(p, 1) for p in inner)
            if name in ("abspath", "realpath", "normpath", "resolve", "absolute", "expanduser") and (node.args or isinstance(func, ast.Attribute)):
                return self.paths(node.args[0] if node.args else func.value)
            if name in ("Path", "PurePath", "str", "fspath") and node.args:
                return self._combine(node.args[0], node.args[1:])
            if name == "with_name" or name == "joinpath":
                return self._combine(func.value, node.args) if isinstance(func, ast.Attribute) else None
        if isinstance(node, ast.IfExp):
            a, b = self.paths(node.body), self.paths(node.orelse)
            return None if a is None or b is None else a | b
        return None

    @staticmethod
    def _up(p: str, n: int) -> str:
        for _ in range(n):
            if p == OUT:
                return OUT
            p = posixpath.dirname(p)
        return p

    def _combine(self, first: ast.AST, rest: list[ast.AST]) -> "frozenset[str] | None":
        current = self.paths(first)
        for part in rest:
            piece = self.paths(part)
            if current is None or piece is None:
                return None
            current = frozenset(_join(a, b) for a in current for b in piece)
        return current


def _glob(root: str, pattern: str, recursive: bool) -> str:
    pattern = re.sub(r"\*\*/?", "*", pattern)
    if recursive:
        pattern = "*" + pattern.lstrip("*")
    return f"{root}/{pattern}" if root else pattern


def _dir(root: str) -> str:
    return f"{root}/*" if root else "*"


def _is(node: ast.Call, *names: str) -> bool:
    func = node.func
    return (func.attr if isinstance(func, ast.Attribute) else getattr(func, "id", "")) in names


def _ls_files(call: ast.Call, ev: Evaluator) -> "tuple[list[str], str]":
    """`git ls-files` in a call whose arguments hold the word: its pathspecs as globs; or why it cannot be said."""
    args = call.args[0].elts if call.args and isinstance(call.args[0], (ast.List, ast.Tuple)) and not any(
        isinstance(a, ast.Constant) and a.value == "ls-files" for a in call.args) else call.args
    words = [a.value if isinstance(a, ast.Constant) and isinstance(a.value, str) else None for a in args]
    if "ls-files" not in words:
        return [], ""
    at = words.index("ls-files")
    before = [a for a, w in zip(args[:at], words[:at]) if w is None]
    cwd = next((k.value for k in call.keywords if k.arg == "cwd"), None)
    where = {""} if cwd is None else ev.resolve(cwd)
    if cwd is None:
        return [], "git ls-files in the current folder (a tree the caller picks)"
    if where is None:
        return [], "git ls-files with a computed cwd"
    if where == {OUT}:
        return [], ""
    specs = [w for w in words[at + 1:] if w and not w.startswith("-")]
    globs: list[str] = []
    if where and "" in where and not [w for w in words[at + 1:] if w and not w.startswith("-")]:
        return [], "git ls-files over the whole tree"
    for base in sorted(where):
        for spec in specs or ["."]:
            joined = _join(base, spec)
            globs += [_dir(joined)] if not re.search(r"[*?\[]", joined) else [joined]
            if not re.search(r"[*?\[]", joined) and joined:
                globs.append(joined)
    return globs, ""


def walked(tree: ast.AST, path: str) -> "tuple[list[str], list[tuple[int, str]]]":
    """The fnmatch globs over repository paths that a module's own code walks, and the (line, source) of each walk whose
    root or pattern could not be resolved."""
    ev = Evaluator(tree, path)
    globs: list[str] = []
    unresolved: list[tuple[int, str]] = []
    for node in ast.walk(tree):
        if not isinstance(node, ast.Call):
            continue
        func = node.func
        owner = ast.unparse(func.value) if isinstance(func, ast.Attribute) else ""
        what = ""
        got: "list[str] | None" = None
        if _is(node, "glob", "iglob", "rglob") and node.args and (owner in ("glob", "") or isinstance(func, ast.Attribute)):
            if owner == "glob" or not isinstance(func, ast.Attribute):          # glob.glob(PATTERN)
                patterns = ev.resolve(node.args[0])
                got = None if patterns is None else [
                    _glob("", p, False) for p in patterns if p != OUT and not p.startswith(OUT)]
                if patterns and all(OUT in p for p in patterns):
                    continue
            else:                                                               # ROOT.glob("pat") / .rglob("pat")
                roots, patterns = ev.resolve(func.value), ev.resolve(node.args[0])
                if roots == {OUT}:
                    continue
                got = None if roots is None or patterns is None else [
                    _glob(r, p, func.attr == "rglob") for r in roots if r != OUT for p in patterns]
            what = ast.unparse(node)
        elif _is(node, "walk", "listdir", "scandir") and owner == "os" and node.args:
            roots = ev.resolve(node.args[0])
            if roots == {OUT}:
                continue
            got = None if roots is None else [_dir(r) for r in roots if r != OUT]
            what = ast.unparse(node)
        elif _is(node, "iterdir") and isinstance(func, ast.Attribute):
            roots = ev.resolve(func.value)
            if roots == {OUT}:
                continue
            got = None if roots is None else [_dir(r) for r in roots if r != OUT]
            what = ast.unparse(node)
        else:
            found, why = _ls_files(node, ev)
            if why:
                unresolved.append((node.lineno, why))
            globs += found
            continue
        if got is None:
            unresolved.append((node.lineno, what))
        else:
            globs += [g for g in got if g != "*"]
            if "*" in got:      # the whole tree: every change would pick the module; its owner guards what it means
                unresolved.append((node.lineno, f"walks the whole tree: {what}"))
    return sorted(set(globs)), unresolved
