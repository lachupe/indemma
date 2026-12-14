import ast
import inspect
import os
import textwrap
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SCANNED = ("bake", "tools/world_bake.py")
KEEPS_SIGNATURE = {"memo", "for_caller", "lru_cache", "cache", "staticmethod", "contextmanager"}
SCOPES = (ast.FunctionDef, ast.AsyncFunctionDef, ast.Lambda, ast.ClassDef, ast.ListComp, ast.SetComp, ast.DictComp, ast.GeneratorExp)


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


class Repo:
    def __init__(self):
        self.trees = {}

    def path(self, module):
        base = os.path.join(ROOT, *module.split("."))
        for path in (base + ".py", os.path.join(base, "__init__.py")):
            if os.path.isfile(path):
                return path
        return None

    def is_module(self, module):
        return bool(module) and self.path(module) is not None

    def tree(self, module):
        path = self.path(module)
        if path is None:
            return None
        if path not in self.trees:
            with open(path, encoding="utf-8") as handle:
                self.trees[path] = ast.parse(handle.read(), path)
        return self.trees[path]


class Sources:
    def __init__(self, modules):
        self.modules = {name: ast.parse(textwrap.dedent(text)) for name, text in modules.items()}

    def is_module(self, module):
        return module in self.modules

    def tree(self, module):
        return self.modules.get(module)


def decorator_name(node):
    if isinstance(node, ast.Call):
        node = node.func
    if isinstance(node, ast.Attribute):
        return node.attr
    if isinstance(node, ast.Name):
        return node.id
    return None


def signature_of(args):
    parameters = []
    plain = args.posonlyargs + args.args
    first_default = len(plain) - len(args.defaults)
    for index, arg in enumerate(plain):
        kind = inspect.Parameter.POSITIONAL_ONLY if index < len(args.posonlyargs) else inspect.Parameter.POSITIONAL_OR_KEYWORD
        default = None if index >= first_default else inspect.Parameter.empty
        parameters.append(inspect.Parameter(arg.arg, kind, default=default))
    if args.vararg:
        parameters.append(inspect.Parameter(args.vararg.arg, inspect.Parameter.VAR_POSITIONAL))
    for arg, default in zip(args.kwonlyargs, args.kw_defaults):
        parameters.append(inspect.Parameter(arg.arg, inspect.Parameter.KEYWORD_ONLY,
                                            default=inspect.Parameter.empty if default is None else None))
    if args.kwarg:
        parameters.append(inspect.Parameter(args.kwarg.arg, inspect.Parameter.VAR_KEYWORD))
    return inspect.Signature(parameters)


def stored_names(node):
    names = []
    stack = [node]
    while stack:
        item = stack.pop()
        if isinstance(item, ast.Name) and isinstance(item.ctx, ast.Store):
            names.append(item.id)
        if item is node or not isinstance(item, SCOPES):
            stack.extend(ast.iter_child_nodes(item))
    return names


def own_statements(body):
    stack = list(body)
    while stack:
        node = stack.pop()
        yield node
        if not isinstance(node, SCOPES):
            stack.extend(ast.iter_child_nodes(node))


def module_functions(tree):
    functions, unknown, seen, rebound = {}, set(), set(), set()
    for node in own_statements(tree.body):
        if isinstance(node, (ast.FunctionDef, ast.AsyncFunctionDef)) and node in tree.body:
            if node.name in seen:
                rebound.add(node.name)
            seen.add(node.name)
            if {decorator_name(d) for d in node.decorator_list} <= KEEPS_SIGNATURE:
                functions[node.name] = signature_of(node.args)
            else:
                unknown.add(node.name)
        elif isinstance(node, (ast.FunctionDef, ast.AsyncFunctionDef, ast.ClassDef)):
            rebound.add(node.name)
        elif isinstance(node, (ast.Import, ast.ImportFrom)):
            rebound.update(alias.asname or alias.name.split(".")[0] for alias in node.names)
        elif isinstance(node, ast.Name) and isinstance(node.ctx, ast.Store):
            rebound.add(node.id)
    return {name: sig for name, sig in functions.items() if name not in rebound}, unknown - rebound


def bind_imports(body, env, source):
    modules, functions = dict(env[0]), dict(env[1])
    for node in own_statements(body):
        if isinstance(node, ast.Import):
            for alias in node.names:
                local = alias.asname or alias.name.split(".")[0]
                modules.pop(local, None)
                functions.pop(local, None)
                if alias.asname and source.is_module(alias.name):
                    modules[local] = alias.name
        elif isinstance(node, ast.ImportFrom):
            for alias in node.names:
                local = alias.asname or alias.name
                modules.pop(local, None)
                functions.pop(local, None)
                if node.level:
                    continue
                whole = "%s.%s" % (node.module, alias.name)
                if source.is_module(whole):
                    modules[local] = whole
                elif source.is_module(node.module or ""):
                    functions[local] = (node.module, alias.name)
    for node in own_statements(body):
        if isinstance(node, (ast.FunctionDef, ast.AsyncFunctionDef, ast.ClassDef)):
            modules.pop(node.name, None)
            functions.pop(node.name, None)
        elif isinstance(node, ast.Name) and isinstance(node.ctx, ast.Store):
            modules.pop(node.id, None)
            functions.pop(node.id, None)
    return modules, functions


def without(env, names):
    return ({k: v for k, v in env[0].items() if k not in names}, {k: v for k, v in env[1].items() if k not in names})


def argument_names(args):
    every = args.posonlyargs + args.args + args.kwonlyargs + [a for a in (args.vararg, args.kwarg) if a]
    return {a.arg for a in every}


def binding_problem(sig, call):
    starred = any(isinstance(a, ast.Starred) for a in call.args)
    spread = any(k.arg is None for k in call.keywords)
    plain = [a for a in call.args if not isinstance(a, ast.Starred)]
    named = [k.arg for k in call.keywords if k.arg is not None]
    if len(named) != len(set(named)):
        return "a keyword given twice"
    if not starred and not spread:
        try:
            sig.bind(*range(len(plain)), **{name: 0 for name in named})
        except TypeError as error:
            return str(error)
        return None
    params = list(sig.parameters.values())
    positional = [p for p in params if p.kind in (p.POSITIONAL_ONLY, p.POSITIONAL_OR_KEYWORD)]
    has_var = any(p.kind == p.VAR_POSITIONAL for p in params)
    has_kw = any(p.kind == p.VAR_KEYWORD for p in params)
    leading = 0
    for argument in call.args:
        if isinstance(argument, ast.Starred):
            break
        leading += 1
    if not starred and len(plain) > len(positional) and not has_var:
        return "%d positional arguments, takes at most %d" % (len(plain), len(positional))
    by_name = {p.name for p in params if p.kind in (p.POSITIONAL_OR_KEYWORD, p.KEYWORD_ONLY)}
    for name in named:
        if name not in by_name and not has_kw:
            return "unknown keyword %s" % name
    taken = {p.name for p in positional[:leading]}
    for name in named:
        if name in taken:
            return "%s given by position and by keyword" % name
    return None


def problems_in(tree, label, source):
    found, unresolved = [], []

    def check(call, env):
        target = None
        if isinstance(call.func, ast.Attribute) and isinstance(call.func.value, ast.Name) and call.func.value.id in env[0]:
            target = (env[0][call.func.value.id], call.func.attr)
        elif isinstance(call.func, ast.Name) and call.func.id in env[1]:
            target = env[1][call.func.id]
        if target is None:
            return
        module_tree = source.tree(target[0])
        if module_tree is None:
            return
        functions, unknown = module_functions(module_tree)
        if target[1] in unknown:
            unresolved.append("%s:%d %s.%s" % (label, call.lineno, target[0], target[1]))
            return
        sig = functions.get(target[1])
        if sig is None:
            return
        wrong = binding_problem(sig, call)
        if wrong:
            found.append("%s:%d %s.%s: %s" % (label, call.lineno, target[0], target[1], wrong))

    def visit(node, env):
        if isinstance(node, (ast.FunctionDef, ast.AsyncFunctionDef)):
            for item in node.decorator_list + node.args.defaults + [d for d in node.args.kw_defaults if d]:
                visit(item, env)
            inner = bind_imports(node.body, without(env, argument_names(node.args)), source)
            for statement in node.body:
                visit(statement, inner)
            return
        if isinstance(node, ast.Lambda):
            for item in node.args.defaults + [d for d in node.args.kw_defaults if d]:
                visit(item, env)
            visit(node.body, without(env, argument_names(node.args)))
            return
        if isinstance(node, ast.ClassDef):
            for item in node.decorator_list + node.bases + [k.value for k in node.keywords]:
                visit(item, env)
            inner = bind_imports(node.body, env, source)
            for statement in node.body:
                visit(statement, inner)
            return
        if isinstance(node, (ast.ListComp, ast.SetComp, ast.DictComp, ast.GeneratorExp)):
            visit(node.generators[0].iter, env)
            targets = set()
            for generator in node.generators:
                targets.update(stored_names(generator.target))
            inner = without(env, targets)
            for index, generator in enumerate(node.generators):
                if index:
                    visit(generator.iter, inner)
                for condition in generator.ifs:
                    visit(condition, inner)
            for part in ([node.key, node.value] if isinstance(node, ast.DictComp) else [node.elt]):
                visit(part, inner)
            return
        if isinstance(node, ast.Call):
            check(node, env)
        for child in ast.iter_child_nodes(node):
            visit(child, env)

    module_env = bind_imports(tree.body, ({}, {}), source)
    for statement in tree.body:
        visit(statement, module_env)
    return found, unresolved


class BakeCallArity(unittest.TestCase):
    def test_every_call_into_a_bake_module_fits_its_signature(self):
        repo, found, unresolved = Repo(), [], []
        for path in python_files():
            with open(path, encoding="utf-8") as handle:
                tree = ast.parse(handle.read(), path)
            wrong, unknown = problems_in(tree, os.path.relpath(path, ROOT), repo)
            found += wrong
            unresolved += unknown
        self.assertEqual(found, [])
        self.assertEqual(unresolved, [], "calls into functions behind a decorator whose signature is not known")


class Checker(unittest.TestCase):
    LIBRARY = {"lib": """
        def roots(*, map_path=None, out_dir=None):
            return {}
        def pair(a, b=1):
            return a
        def spread(*values, **options):
            return values
        @memo(maxsize=4)
        def remembered(x):
            return x
        @strange
        def wrapped(x):
            return x
        """}

    def problems(self, text):
        source = Sources(dict(self.LIBRARY, user=text))
        return problems_in(source.tree("user"), "user", source)

    def test_a_wrong_call_is_found(self):
        self.assertEqual(len(self.problems("import lib as l\nl.roots(1, 2)\n")[0]), 1)

    def test_a_right_call_passes(self):
        self.assertEqual(self.problems("import lib as l\nl.roots(map_path=1)\nl.pair(1)\nl.spread(1, 2, x=3)\n"), ([], []))

    def test_a_call_in_a_lambda_a_default_and_a_class_is_checked(self):
        text = "import lib as l\nf = lambda: l.pair()\ndef g(x=l.pair()):\n    return x\nclass C:\n    y = l.pair()\n"
        self.assertEqual(len(self.problems(text)[0]), 3)

    def test_a_value_given_twice_is_found(self):
        self.assertEqual(len(self.problems("import lib as l\nl.pair(1, a=2)\n")[0]), 1)

    def test_a_spread_call_keeps_what_it_proves(self):
        self.assertEqual(len(self.problems("import lib as l\nl.roots('x', **o)\n")[0]), 1)
        self.assertEqual(self.problems("import lib as l\nl.pair(*v)\nl.pair(**o)\n"), ([], []))

    def test_a_local_name_hides_the_import(self):
        text = "from lib import roots\ndef roots(value):\n    return value\nroots(1)\n"
        self.assertEqual(self.problems(text), ([], []))
        text = "import lib as l\n[l for l in range(3)]\nl.pair()\n"
        self.assertEqual(len(self.problems(text)[0]), 1)

    def test_a_known_decorator_is_seen_through_and_an_unknown_one_reported(self):
        self.assertEqual(len(self.problems("import lib as l\nl.remembered()\n")[0]), 1)
        self.assertEqual(len(self.problems("import lib as l\nl.wrapped(1)\n")[1]), 1)


if __name__ == "__main__":
    unittest.main()
