"""A name read off an imported module exists in that module. A module that moves or splits (ADR 0314's folders) can leave a caller
reading `alias.name` the module no longer holds; nothing fails until the step that runs that line, often only a release bake
(PERF.91: pf.sc in five planes callers). This reads every bake, tools and tests module and checks each such name against the
names the imported module binds at its top level."""
import ast
import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)

FOLDERS = ("bake", "tools", "tests")
SKIP = ("__pycache__", ".test-scratch", "fixtures")
MODULE_ATTRIBUTES = {"__file__", "__name__", "__doc__", "__dict__", "__spec__", "__path__", "__package__", "__loader__"}


def module_file(module):
    base = os.path.join(ROOT, *module.split("."))
    for path in (base + ".py", os.path.join(base, "__init__.py")):
        if os.path.exists(path):
            return path
    return None


def parsed(path):
    with open(path, encoding="utf-8") as handle:
        return ast.parse(handle.read(), path)


def top_names(tree):
    names = set()

    def bind(target):
        for node in ast.walk(target):
            if isinstance(node, ast.Name):
                names.add(node.id)

    def visit(body):
        for node in body:
            if isinstance(node, (ast.FunctionDef, ast.AsyncFunctionDef, ast.ClassDef)):
                names.add(node.name)
            elif isinstance(node, (ast.Import, ast.ImportFrom)):
                for alias in node.names:
                    names.add((alias.asname or alias.name).split(".")[0])
            elif isinstance(node, (ast.Assign, ast.AnnAssign, ast.AugAssign)):
                for target in getattr(node, "targets", None) or [node.target]:
                    bind(target)
            elif isinstance(node, (ast.For, ast.AsyncFor)):
                bind(node.target)
                visit(node.body)
                visit(node.orelse)
            elif isinstance(node, (ast.With, ast.AsyncWith)):
                for item in node.items:
                    if item.optional_vars is not None:
                        bind(item.optional_vars)
                visit(node.body)
            elif isinstance(node, ast.If):
                visit(node.body)
                visit(node.orelse)
            elif isinstance(node, ast.Try):
                visit(node.body)
                for handler in node.handlers:
                    if handler.name:
                        names.add(handler.name)
                    visit(handler.body)
                visit(node.orelse)
                visit(node.finalbody)
            elif isinstance(node, ast.Expr) and isinstance(node.value, ast.NamedExpr):
                bind(node.value.target)

    visit(tree.body)
    for node in ast.walk(tree):
        if isinstance(node, ast.Global):
            names.update(node.names)
    return names


class Modules:
    def __init__(self):
        self.cache = {}

    def names(self, module):
        if module not in self.cache:
            path = module_file(module)
            found = None
            if path:
                tree = parsed(path)
                star = any(isinstance(n, ast.ImportFrom) and any(a.name == "*" for a in n.names) for n in ast.walk(tree))
                found = None if star else top_names(tree)
                if found is not None and "__getattr__" in found:
                    found = None
            self.cache[module] = found
        return self.cache[module]


def scope_bindings(body_nodes, args=()):
    modules, other = {}, set(args)
    stack = list(body_nodes)
    while stack:
        node = stack.pop()
        if isinstance(node, (ast.FunctionDef, ast.AsyncFunctionDef, ast.ClassDef)):
            other.add(node.name)
            stack.extend(node.decorator_list)
            continue
        if isinstance(node, ast.Lambda):
            continue
        if isinstance(node, ast.Import):
            for alias in node.names:
                if alias.asname:
                    modules.setdefault(alias.asname, set()).add(alias.name)
        elif isinstance(node, ast.ImportFrom) and node.module and node.level == 0:
            for alias in node.names:
                full = node.module + "." + alias.name
                if module_file(full):
                    modules.setdefault(alias.asname or alias.name, set()).add(full)
                else:
                    other.add(alias.asname or alias.name)
        elif isinstance(node, ast.Name) and isinstance(node.ctx, (ast.Store, ast.Del)):
            other.add(node.id)
        elif isinstance(node, ast.ExceptHandler) and node.name:
            other.add(node.name)
        elif isinstance(node, (ast.Global, ast.Nonlocal)):
            other.update(node.names)
        stack.extend(ast.iter_child_nodes(node))
    return modules, other


def function_args(node):
    a = node.args
    return [x.arg for x in a.posonlyargs + a.args + a.kwonlyargs] + [x.arg for x in (a.vararg, a.kwarg) if x]


def reads(tree):
    out = []

    def check(node, scopes):
        if isinstance(node, ast.Attribute) and isinstance(node.value, ast.Name):
            name = node.value.id
            for modules, other in reversed(scopes):
                if name in other:
                    return
                if name in modules:
                    if len(modules[name]) == 1:
                        out.append((node.lineno, name, next(iter(modules[name])), node.attr))
                    return

    def visit(node, scopes):
        if isinstance(node, (ast.FunctionDef, ast.AsyncFunctionDef, ast.Lambda)):
            for part in node.args.defaults + node.args.kw_defaults + getattr(node, "decorator_list", []):
                if part is not None:
                    visit(part, scopes)
            body = node.body if isinstance(node.body, list) else [node.body]
            inner = scopes + [scope_bindings(body, function_args(node))]
            for statement in body:
                visit(statement, inner)
            return
        if isinstance(node, ast.ClassDef):
            for part in node.bases + node.decorator_list:
                visit(part, scopes)
            inner = scopes + [scope_bindings(node.body)]
            for statement in node.body:
                visit(statement, inner)
            return
        check(node, scopes)
        for child in ast.iter_child_nodes(node):
            visit(child, scopes)

    top = [scope_bindings(tree.body)]
    for statement in tree.body:
        visit(statement, top)
    return out


def missing():
    modules = Modules()
    out = []
    for folder in FOLDERS:
        for where, dirs, files in os.walk(os.path.join(ROOT, folder)):
            dirs[:] = [d for d in dirs if d not in SKIP]
            for name in sorted(files):
                if not name.endswith(".py"):
                    continue
                path = os.path.join(where, name)
                for line, alias, module, attr in reads(parsed(path)):
                    held = modules.names(module)
                    if held is None or attr in held or attr in MODULE_ATTRIBUTES or module_file(module + "." + attr):
                        continue
                    out.append("%s:%d %s.%s (%s holds no %s)" % (os.path.relpath(path, ROOT), line, alias, attr, module, attr))
    return sorted(set(out))


class ModuleNames(unittest.TestCase):
    def test_every_name_read_off_a_module_is_in_it(self):
        self.assertEqual(missing(), [], "a name read off an imported module that the module does not hold")

    def test_a_name_the_module_lost_is_caught(self):
        tree = ast.parse("def f(pf):\n    return pf\ndef g(world):\n    from bake.planes import planes_faces as pf\n    return pf.sc.load_fine(world)\n")
        self.assertEqual([(a, m, n) for _l, a, m, n in reads(tree)], [("pf", "bake.planes.planes_faces", "sc")])
        self.assertNotIn("sc", Modules().names("bake.planes.planes_faces"))

    def test_a_local_of_the_same_name_is_not_a_module(self):
        tree = ast.parse("from bake.shared import paths\ndef f(paths):\n    return paths.items()\n")
        self.assertEqual(reads(tree), [])

if __name__ == "__main__":
    unittest.main()
