import ast
import os
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SCANNED = ("bake", "tools/world_bake.py")


def python_files():
    for entry in SCANNED:
        path = os.path.join(ROOT, entry)
        if os.path.isfile(path):
            yield path
            continue
        for folder, _dirs, files in os.walk(path):
            for name in files:
                if name.endswith(".py"):
                    yield os.path.join(folder, name)


def module_file(module):
    base = os.path.join(ROOT, *module.split("."))
    for path in (base + ".py", os.path.join(base, "__init__.py")):
        if os.path.isfile(path):
            return path
    return None


TREES = {}


def tree_of(path):
    if path not in TREES:
        with open(path, encoding="utf-8") as handle:
            TREES[path] = ast.parse(handle.read(), path)
    return TREES[path]


def signatures(path):
    defs, rebound = {}, set()
    for node in tree_of(path).body:
        if isinstance(node, (ast.FunctionDef, ast.AsyncFunctionDef)):
            if node.name in defs or node.decorator_list:
                rebound.add(node.name)
            defs[node.name] = node.args
        elif isinstance(node, (ast.Assign, ast.AnnAssign, ast.AugAssign)):
            targets = node.targets if isinstance(node, ast.Assign) else [node.target]
            for target in targets:
                for name in ast.walk(target):
                    if isinstance(name, ast.Name):
                        rebound.add(name.id)
        elif isinstance(node, (ast.Import, ast.ImportFrom, ast.ClassDef)):
            names = [node.name] if isinstance(node, ast.ClassDef) else [alias.asname or alias.name for alias in node.names]
            rebound.update(names)
    return {name: args for name, args in defs.items() if name not in rebound}


def own_nodes(scope):
    stack = list(scope.body) if not isinstance(scope, ast.Module) else list(scope.body)
    while stack:
        node = stack.pop()
        yield node
        if isinstance(node, (ast.FunctionDef, ast.AsyncFunctionDef, ast.Lambda, ast.ClassDef)):
            continue
        stack.extend(ast.iter_child_nodes(node))


def imports_in(scope, modules, functions):
    modules, functions = dict(modules), dict(functions)
    for node in own_nodes(scope):
        if isinstance(node, ast.Import):
            for alias in node.names:
                local = alias.asname or alias.name.split(".")[0]
                modules.pop(local, None)
                functions.pop(local, None)
                if alias.name.startswith("bake.") and alias.asname and module_file(alias.name):
                    modules[alias.asname] = alias.name
        elif isinstance(node, ast.ImportFrom):
            for alias in node.names:
                local = alias.asname or alias.name
                modules.pop(local, None)
                functions.pop(local, None)
                if node.level or not (node.module or "").startswith("bake"):
                    continue
                whole = "%s.%s" % (node.module, alias.name)
                if module_file(whole):
                    modules[local] = whole
                elif module_file(node.module):
                    functions[local] = (node.module, alias.name)
    shadowed = set()
    if isinstance(scope, (ast.FunctionDef, ast.AsyncFunctionDef)):
        every = scope.args.posonlyargs + scope.args.args + scope.args.kwonlyargs + [a for a in (scope.args.vararg, scope.args.kwarg) if a]
        shadowed.update(a.arg for a in every)
    for node in own_nodes(scope):
        if isinstance(node, ast.Name) and isinstance(node.ctx, ast.Store):
            shadowed.add(node.id)
        elif isinstance(node, (ast.FunctionDef, ast.AsyncFunctionDef, ast.ClassDef)) and not isinstance(scope, ast.Module):
            shadowed.add(node.name)
    for name in shadowed:
        modules.pop(name, None)
        functions.pop(name, None)
    return modules, functions


def scopes(node, modules, functions):
    modules, functions = imports_in(node, modules, functions)
    yield node, modules, functions
    for child in own_nodes(node):
        if isinstance(child, (ast.FunctionDef, ast.AsyncFunctionDef)):
            yield from scopes(child, modules, functions)
        elif isinstance(child, ast.ClassDef):
            for item in child.body:
                if isinstance(item, (ast.FunctionDef, ast.AsyncFunctionDef)):
                    yield from scopes(item, modules, functions)


def problem(args, call):
    positional = args.posonlyargs + args.args
    given = len(call.args)
    named = {keyword.arg for keyword in call.keywords}
    if given > len(positional) and not args.vararg:
        return "%d positional arguments, takes at most %d" % (given, len(positional))
    required = positional[:len(positional) - len(args.defaults)]
    missing = [a.arg for a in required[given:] if a.arg not in named]
    if missing:
        return "missing %s" % ", ".join(missing)
    accepted = {a.arg for a in positional[len(args.posonlyargs):]} | {a.arg for a in args.kwonlyargs}
    unknown = sorted(name for name in named if name not in accepted)
    if unknown and not args.kwarg:
        return "unknown keyword %s" % ", ".join(unknown)
    lacking = [a.arg for a, default in zip(args.kwonlyargs, args.kw_defaults) if default is None and a.arg not in named]
    if lacking:
        return "missing keyword %s" % ", ".join(lacking)
    return None


class BakeCallArity(unittest.TestCase):
    def test_every_call_into_a_bake_module_fits_its_signature(self):
        found = []
        for path in python_files():
            for scope, modules, functions in scopes(tree_of(path), {}, {}):
                for node in own_nodes(scope):
                    if not isinstance(node, ast.Call):
                        continue
                    if any(isinstance(a, ast.Starred) for a in node.args) or any(k.arg is None for k in node.keywords):
                        continue
                    target = None
                    if isinstance(node.func, ast.Attribute) and isinstance(node.func.value, ast.Name) and node.func.value.id in modules:
                        target = (modules[node.func.value.id], node.func.attr)
                    elif isinstance(node.func, ast.Name) and node.func.id in functions:
                        target = functions[node.func.id]
                    if target is None:
                        continue
                    where = module_file(target[0])
                    args = signatures(where).get(target[1]) if where else None
                    if args is None:
                        continue
                    wrong = problem(args, node)
                    if wrong:
                        found.append("%s:%d %s.%s: %s" % (os.path.relpath(path, ROOT), node.lineno, target[0], target[1], wrong))
        self.assertEqual(found, [])


if __name__ == "__main__":
    unittest.main()
