"""No Python file of the bake or the tools loads a name that nothing binds (2026-11-09: a merge took one side's import lines in
tools/planes_faces_stage.py, `is_deck` was no longer imported, and the package bake died 9 minutes in with a NameError).

A stdlib-ast check, deliberately simple so it never cries wolf: a name loaded anywhere in a file counts as defined if the file binds
that name anywhere, in any scope (an import, a def or class, an assignment or augmented assignment, a for/with/except/walrus/
comprehension/match target, a parameter, a global or nonlocal statement), or it is a builtin. A file with a star import is skipped
(what it brings in is not in the file). So it catches the lost import or the deleted helper, the class of bug that broke the bake,
not every scoping mistake.

    python3 -m unittest tests.test_undefined_names
"""
import ast
import builtins
import os
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FOLDERS = ("bake", "tools", "src")
KNOWN = set(dir(builtins)) | {"__file__", "__name__", "__doc__", "__builtins__", "__spec__", "__loader__", "__package__",
                              "__path__", "__annotations__", "__dict__", "__class__"}


def python_files(root=ROOT):
    out = []
    for folder in FOLDERS:
        for base, dirs, files in os.walk(os.path.join(root, folder)):
            dirs[:] = [d for d in dirs if d not in ("__pycache__", ".godot")]
            out += [os.path.join(base, f) for f in files if f.endswith(".py")]
    return sorted(out)


def _targets(node, into):
    """Every name a binding target binds (tuples, lists, starred)."""
    if isinstance(node, ast.Name):
        into.add(node.id)
    elif isinstance(node, (ast.Tuple, ast.List)):
        for item in node.elts:
            _targets(item, into)
    elif isinstance(node, ast.Starred):
        _targets(node.value, into)


def bound_and_loaded(tree):
    """(names the file binds anywhere, {name: first line it is loaded}), or None when a star import makes it unknowable."""
    bound, loaded = set(), {}
    for node in ast.walk(tree):
        if isinstance(node, (ast.Import, ast.ImportFrom)):
            for alias in node.names:
                if alias.name == "*":
                    return None
                bound.add((alias.asname or alias.name).split(".")[0])
        elif isinstance(node, (ast.FunctionDef, ast.AsyncFunctionDef, ast.ClassDef)):
            bound.add(node.name)
        elif isinstance(node, ast.arg):
            bound.add(node.arg)
        elif isinstance(node, (ast.Global, ast.Nonlocal)):
            bound.update(node.names)
        elif isinstance(node, ast.ExceptHandler) and node.name:
            bound.add(node.name)
        elif isinstance(node, ast.Name):
            if isinstance(node.ctx, (ast.Store, ast.Del)):
                bound.add(node.id)
            elif node.id not in loaded:
                loaded[node.id] = node.lineno
        elif isinstance(node, ast.alias):
            pass
        elif hasattr(ast, "MatchAs") and isinstance(node, (ast.MatchAs, ast.MatchStar)) and node.name:
            bound.add(node.name)
        elif hasattr(ast, "MatchMapping") and isinstance(node, ast.MatchMapping) and node.rest:
            bound.add(node.rest)
        elif hasattr(ast, "TypeVar") and isinstance(node, ast.TypeVar):
            bound.add(node.name)
    return bound, loaded


def undefined(path):
    """[(line, name)] loaded in `path` and bound nowhere in it."""
    with open(path, encoding="utf-8") as handle:
        source = handle.read()
    try:
        tree = ast.parse(source, path)
    except SyntaxError as error:
        return [(error.lineno or 0, "<syntax error: %s>" % error.msg)]
    found = bound_and_loaded(tree)
    if found is None:
        return []
    bound, loaded = found
    return sorted((line, name) for name, line in loaded.items() if name not in bound and name not in KNOWN)


class UndefinedNames(unittest.TestCase):
    def test_no_file_loads_a_name_nothing_binds(self):
        problems = []
        for path in python_files():
            for line, name in undefined(path):
                problems.append("%s:%d %s" % (os.path.relpath(path, ROOT), line, name))
        self.assertEqual(problems, [], "names loaded but bound nowhere in their file (a lost import?)")

    def test_the_check_sees_a_lost_import(self):
        tree = ast.parse("from x import a\n\ndef f(p):\n    q = [i for i in p]\n    return a(q) + is_deck(p)\n")
        bound, loaded = bound_and_loaded(tree)
        self.assertEqual(sorted(n for n in loaded if n not in bound and n not in KNOWN), ["is_deck"])

    def test_bindings_of_every_kind_count(self):
        source = ("import os.path as op\nfrom m import (b as c)\nglobal g\nfor i, (j, *k) in []: pass\n"
                  "with open('f') as h: pass\ntry:\n    pass\nexcept Exception as e:\n    pass\n"
                  "if (w := 1): pass\nclass K: pass\nasync def af(x, *a, y=1, **kw): pass\nlambda z: z\n"
                  "print(op, c, g, i, j, k, h, e, w, K, af)\n")
        bound, loaded = bound_and_loaded(ast.parse(source))
        self.assertEqual([n for n in loaded if n not in bound and n not in KNOWN], [])

    def test_a_star_import_skips_the_file(self):
        self.assertIsNone(bound_and_loaded(ast.parse("from m import *\nprint(anything)\n")))


if __name__ == "__main__":
    unittest.main()
