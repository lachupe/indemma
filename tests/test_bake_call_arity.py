import ast
import atexit
import gc
import inspect
import os
import textwrap
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SCANNED = ("bake", "tools/world_bake.py")
KEEPS_SIGNATURE = {("bake.shared.code_ran", "memo"), ("bake.shared.code_ran", "for_caller"), ("functools", "lru_cache"),
                   ("functools", "cache"), ("contextlib", "contextmanager"), ("builtins", "staticmethod")}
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

    def is_package(self, module):
        path = self.path(module)
        return bool(path) and path.endswith("__init__.py")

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

    def is_package(self, module):
        return False

    def tree(self, module):
        return self.modules.get(module)


def dotted(node):
    parts = []
    while isinstance(node, ast.Attribute):
        parts.append(node.attr)
        node = node.value
    if not isinstance(node, ast.Name):
        return None
    parts.append(node.id)
    return list(reversed(parts))


def absolute(module, level, package):
    if not level:
        return module or ""
    base = package.split(".")[:len(package.split(".")) - level + 1] if package else []
    return ".".join(base + ([module] if module else []))


def origins(tree, package):
    names = {}
    for node in tree.body:
        if isinstance(node, ast.Import):
            for alias in node.names:
                names[alias.asname or alias.name.split(".")[0]] = ("module", alias.name if alias.asname else alias.name.split(".")[0])
        elif isinstance(node, ast.ImportFrom):
            module = absolute(node.module, node.level, package)
            for alias in node.names:
                names[alias.asname or alias.name] = ("name", module, alias.name)
    return names


def decorator_origin(node, imported, own_module, own_names):
    if isinstance(node, ast.Call):
        node = node.func
    parts = dotted(node)
    if not parts:
        return None
    head = parts[0]
    if len(parts) == 1:
        if head in imported and imported[head][0] == "name":
            return imported[head][1], imported[head][2]
        if head in own_names:
            return own_module, head
        return ("builtins", head) if head not in imported else None
    if head in imported and imported[head][0] == "module":
        return ".".join([imported[head][1]] + parts[1:-1]), parts[-1]
    if head in imported and imported[head][0] == "name":
        return ".".join([imported[head][1], imported[head][2]] + parts[1:-1]), parts[-1]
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
    stack, out = list(body), []
    while stack:
        node = stack.pop()
        out.append(node)
        if not isinstance(node, SCOPES):
            stack.extend(ast.iter_child_nodes(node))
    return out


BINDS = (ast.Import, ast.ImportFrom, ast.FunctionDef, ast.AsyncFunctionDef, ast.ClassDef, ast.Name, ast.Assign)
FUNCTIONS = {}
EFFECTIVE = {}


def module_functions(tree, module, source):
    key = (id(tree), module)
    if key not in FUNCTIONS:
        FUNCTIONS[key] = (tree, module_functions_of(tree, module, source))
    return FUNCTIONS[key][1]


def module_functions_of(tree, module, source):
    package = module if source.is_package(module) else module.rpartition(".")[0]
    imported = origins(tree, package)
    own_names = {node.name for node in tree.body if isinstance(node, (ast.FunctionDef, ast.AsyncFunctionDef, ast.ClassDef))}
    functions, unknown = {}, set()
    for name in own_names:
        node = effective(tree, name)
        if not isinstance(node, (ast.FunctionDef, ast.AsyncFunctionDef)):
            continue
        if all(decorator_origin(d, imported, module, own_names) in KEEPS_SIGNATURE for d in node.decorator_list):
            functions[name] = signature_of(node.args)
        else:
            unknown.add(name)
    return functions, unknown


def bind_imports(body, env, source, package, module=None):
    modules, functions = dict(env[0]), dict(env[1])
    own = [node for node in own_statements(body) if isinstance(node, BINDS)]
    for node in own:
        if isinstance(node, ast.Import):
            for alias in node.names:
                local = alias.asname or alias.name.split(".")[0]
                modules.pop(local, None)
                functions.pop(local, None)
                bound = alias.name if alias.asname else alias.name.split(".")[0]
                modules[local] = bound
        elif isinstance(node, ast.ImportFrom):
            base = absolute(node.module, node.level, package)
            for alias in node.names:
                local = alias.asname or alias.name
                modules.pop(local, None)
                functions.pop(local, None)
                whole = "%s.%s" % (base, alias.name) if base else alias.name
                if source.is_module(whole):
                    modules[local] = whole
                elif source.is_module(base):
                    functions[local] = (base, [alias.name])
    for node in own:
        if isinstance(node, (ast.FunctionDef, ast.AsyncFunctionDef, ast.ClassDef)):
            modules.pop(node.name, None)
            functions.pop(node.name, None)
        elif isinstance(node, ast.Name) and isinstance(node.ctx, ast.Store):
            modules.pop(node.id, None)
            functions.pop(node.id, None)
    stores = {}
    for node in own:
        if isinstance(node, ast.Name) and isinstance(node.ctx, ast.Store):
            stores[node.id] = stores.get(node.id, 0) + 1
        elif isinstance(node, (ast.FunctionDef, ast.AsyncFunctionDef, ast.ClassDef)):
            stores[node.name] = stores.get(node.name, 0) + 1
        elif isinstance(node, (ast.Import, ast.ImportFrom)):
            for alias in node.names:
                local = alias.asname or alias.name.split(".")[0]
                stores[local] = stores.get(local, 0) + 1
    if module:
        final = effective_map(ast.Module(body=body, type_ignores=[]))
        for node in body:
            if isinstance(node, (ast.FunctionDef, ast.AsyncFunctionDef)) and final.get(node.name) is not None:
                functions[node.name] = (module, [node.name])
    for node in own:
        if not (isinstance(node, ast.Assign) and len(node.targets) == 1 and isinstance(node.targets[0], ast.Name)):
            continue
        name, parts = node.targets[0].id, dotted(node.value)
        if stores.get(name) != 1 or not parts or parts[0] == name:
            continue
        if parts[0] in modules:
            functions[name] = (modules[parts[0]], parts[1:])
        elif parts[0] in functions:
            functions[name] = (functions[parts[0]][0], functions[parts[0]][1] + parts[1:])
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
    if len(plain) > len(positional) and not has_var:
        return "at least %d positional arguments, takes at most %d" % (len(plain), len(positional))
    by_name = {p.name for p in params if p.kind in (p.POSITIONAL_OR_KEYWORD, p.KEYWORD_ONLY)}
    for name in named:
        if name not in by_name and not has_kw:
            return "unknown keyword %s" % name
    taken = {p.name for p in positional[:len(plain)] if p.kind == p.POSITIONAL_OR_KEYWORD}
    for name in named:
        if name in taken:
            return "%s given by position and by keyword" % name
    return None


def alias_of(tree, name):
    values = [node.value for node in tree.body if isinstance(node, ast.Assign)
              and any(isinstance(target, ast.Name) and target.id == name for target in node.targets)]
    if len(values) != 1:
        return None
    parts = dotted(values[0])
    return parts if parts and parts[0] != name else None


def follow(module, names, source, depth=0):
    if depth > 12 or not source.is_module(module):
        return None
    if len(names) > 1:
        deeper = module + "." + names[0]
        if source.is_module(deeper):
            return follow(deeper, names[1:], source, depth + 1)
    tree = source.tree(module)
    functions, unknown = module_functions(tree, module, source)
    package = module if source.is_package(module) else module.rpartition(".")[0]
    name = names[0]
    binding = effective(tree, name)
    if binding is None:
        return None
    if isinstance(binding, (ast.FunctionDef, ast.AsyncFunctionDef)):
        if len(names) > 1:
            return None
        if name in unknown:
            return ("unknown", module, name)
        return ("signature", signature_of(binding.args), module, name) if name in functions else None
    if isinstance(binding, ast.Assign):
        parts = dotted(binding.value)
        return follow(module, parts + names[1:], source, depth + 1) if parts and parts[0] != name else None
    if isinstance(binding, ast.Import):
        entry = ("module", next(a.name if a.asname else a.name.split(".")[0] for a in binding.names if (a.asname or a.name.split(".")[0]) == name))
    else:
        base = absolute(binding.module, binding.level, package)
        alias = next(a for a in binding.names if (a.asname or a.name) == name)
        entry = ("name", base, alias.name)
    if entry[0] == "module":
        return follow(entry[1], names[1:], source, depth + 1) if len(names) > 1 else None
    whole = "%s.%s" % (entry[1], entry[2])
    if source.is_module(whole):
        return follow(whole, names[1:], source, depth + 1) if len(names) > 1 else None
    return follow(entry[1], [entry[2]] + names[1:], source, depth + 1)


def effective(tree, name):
    if id(tree) not in EFFECTIVE:
        EFFECTIVE[id(tree)] = (tree, effective_map(tree))
    return EFFECTIVE[id(tree)][1].get(name)


def effective_map(tree):
    last, unclear = {}, set()
    for node in tree.body:
        if isinstance(node, (ast.FunctionDef, ast.AsyncFunctionDef, ast.ClassDef)):
            last[node.name] = node
        elif isinstance(node, (ast.Import, ast.ImportFrom)):
            for alias in node.names:
                last[alias.asname or alias.name.split(".")[0]] = node
        elif isinstance(node, ast.Assign) and len(node.targets) == 1 and isinstance(node.targets[0], ast.Name):
            last[node.targets[0].id] = node
        else:
            for item in own_statements([node]):
                if isinstance(item, ast.Name) and isinstance(item.ctx, ast.Store):
                    unclear.add(item.id)
                elif isinstance(item, (ast.FunctionDef, ast.AsyncFunctionDef, ast.ClassDef)):
                    unclear.add(item.name)
                elif isinstance(item, (ast.Import, ast.ImportFrom)):
                    unclear.update(alias.asname or alias.name.split(".")[0] for alias in item.names)
    return {name: (None if isinstance(node, ast.ClassDef) else node) for name, node in last.items() if name not in unclear}


def problems_in(tree, label, source, package="", module=None):
    found, unresolved = [], []

    def check(call, env):
        target = None
        parts = dotted(call.func)
        if parts and len(parts) > 1 and parts[0] in env[0]:
            target = follow(env[0][parts[0]], parts[1:], source)
        elif parts and len(parts) == 1 and parts[0] in env[1]:
            target = follow(env[1][parts[0]][0], env[1][parts[0]][1], source)
        if target is None or target[0] == "unknown":
            if target is not None:
                unresolved.append("%s:%d %s.%s" % (label, call.lineno, target[1], target[2]))
            return
        sig = target[1]
        wrong = binding_problem(sig, call)
        if wrong:
            found.append("%s:%d %s.%s: %s" % (label, call.lineno, target[2], target[3], wrong))

    def header(node, env):
        items = node.decorator_list + node.args.defaults + [d for d in node.args.kw_defaults if d]
        every = node.args.posonlyargs + node.args.args + node.args.kwonlyargs + [a for a in (node.args.vararg, node.args.kwarg) if a]
        items += [a.annotation for a in every if a.annotation] + ([node.returns] if node.returns else [])
        for item in items:
            visit(item, env)

    def body(node, env):
        inner = bind_imports(node.body, without(env, argument_names(node.args)), source, package)
        for statement in node.body:
            visit(statement, inner)

    def visit(node, env):
        if isinstance(node, (ast.FunctionDef, ast.AsyncFunctionDef)):
            header(node, env)
            body(node, env)
            return
        if isinstance(node, ast.Lambda):
            for item in node.args.defaults + [d for d in node.args.kw_defaults if d]:
                visit(item, env)
            visit(node.body, without(env, argument_names(node.args)))
            return
        if isinstance(node, ast.ClassDef):
            for item in node.decorator_list + node.bases + [k.value for k in node.keywords]:
                visit(item, env)
            inner = bind_imports(node.body, env, source, package)
            for statement in node.body:
                if isinstance(statement, (ast.FunctionDef, ast.AsyncFunctionDef)):
                    header(statement, inner)
                    body(statement, env)
                else:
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

    module_env = bind_imports(tree.body, ({}, {}), source, package, module)
    for statement in tree.body:
        visit(statement, module_env)
    return found, unresolved


class BakeCallArity(unittest.TestCase):
    def test_every_call_of_a_bake_module_function_fits_its_signature(self):
        gc.disable()
        atexit.register(gc.freeze)
        repo, found, unresolved = Repo(), [], []
        for path in python_files():
            with open(path, encoding="utf-8") as handle:
                tree = ast.parse(handle.read(), path)
            relative = os.path.relpath(path, ROOT)
            module = relative[:-3].replace(os.sep, ".")
            package = module[:-len(".__init__")] if module.endswith(".__init__") else module.rpartition(".")[0]
            wrong, unknown = problems_in(tree, relative, repo, package, module)
            found += wrong
            unresolved += unknown
        self.assertEqual(found, [])
        self.assertEqual(unresolved, [], "calls into functions behind a decorator whose signature is not known")


class Checker(unittest.TestCase):
    LIBRARY = {"lib": """
        from bake.shared.code_ran import memo
        def roots(*, map_path=None, out_dir=None):
            return {}
        def pair(a, b=1):
            return a
        def spread(*values, **options):
            return values
        def only(a, /, **options):
            return a
        @memo(maxsize=4)
        def remembered(x):
            return x
        @strange
        def wrapped(x):
            return x
        """, "again": """
        from lib import pair
        import lib as inner
        twin = inner.pair
        def pair(a, b, c):
            return a
        pair = inner.pair
        """, "fake": """
        def memo(maxsize=None):
            return lambda fn: (lambda: fn(1))
        @memo()
        def faked(x):
            return x
        """}

    def problems(self, text):
        source = Sources(dict(self.LIBRARY, user=text))
        return problems_in(source.tree("user"), "user", source, "", "user")

    def wrong(self, text):
        return len(self.problems(text)[0])

    def test_a_wrong_call_is_found(self):
        self.assertEqual(self.wrong("import lib as l\nl.roots(1, 2)\n"), 1)

    def test_a_right_call_passes(self):
        self.assertEqual(self.problems("import lib as l\nl.roots(map_path=1)\nl.pair(1)\nl.spread(1, 2, x=3)\nl.only(1, a=2, **o)\n"), ([], []))

    def test_every_import_form_is_followed(self):
        self.assertEqual(self.wrong("import lib\nlib.pair()\n"), 1)
        self.assertEqual(self.wrong("from lib import pair\npair()\n"), 1)
        self.assertEqual(self.wrong("from . import lib\nlib.pair()\n"), 1)

    def test_a_call_in_every_kind_of_scope_is_checked(self):
        text = ("import lib as l\nf = lambda: l.pair()\ndef g(x=l.pair()) -> l.pair():\n    return x\n"
                "def h(y: l.pair()):\n    return y\nclass C:\n    y = l.pair()\n")
        self.assertEqual(self.wrong(text), 5)

    def test_a_reexported_function_or_module_is_followed(self):
        self.assertEqual(self.wrong("import again as a\na.pair()\n"), 1)
        self.assertEqual(self.wrong("import again as a\na.inner.pair()\n"), 1)
        self.assertEqual(self.wrong("from again import pair\npair()\n"), 1)
        self.assertEqual(self.wrong("import again as a\na.twin()\n"), 1)
        self.assertEqual(self.wrong("import again as a\na.pair(1)\n"), 0)
        self.assertEqual(self.wrong("import again as a\na.pair()\n"), 1)

    def test_an_alias_and_an_own_function_are_checked_where_they_are_called(self):
        self.assertEqual(self.wrong("import lib as l\np = l.pair\np()\n"), 1)
        self.assertEqual(self.wrong("import lib as l\ndef f():\n    q = l.pair\n    return q()\n"), 1)
        self.assertEqual(self.wrong("def own(a):\n    return a\nown()\n"), 1)
        self.assertEqual(self.wrong("def again(a):\n    return a\ndef f():\n    return again(1, 2)\ndef again(a, b=None):\n    return a\n"), 0)
        self.assertEqual(self.wrong("def again(a, b):\n    return a\ndef f():\n    return again()\ndef again(a, b=None):\n    return a\n"), 1)

    def test_a_method_does_not_see_its_class_names(self):
        self.assertEqual(self.wrong("import lib as l\nclass C:\n    l = None\n    def m(self):\n        return l.pair()\n"), 1)

    def test_a_value_given_twice_is_found(self):
        self.assertEqual(self.wrong("import lib as l\nl.pair(1, a=2)\n"), 1)
        self.assertEqual(self.wrong("import lib as l\nl.pair(*v, 1, a=2)\n"), 1)

    def test_a_spread_call_keeps_what_it_proves(self):
        self.assertEqual(self.wrong("import lib as l\nl.roots('x', **o)\n"), 1)
        self.assertEqual(self.wrong("import lib as l\nl.roots(1, *v)\n"), 1)
        self.assertEqual(self.wrong("import lib as l\nl.pair(1, 2, 3, *v)\n"), 1)
        self.assertEqual(self.problems("import lib as l\nl.pair(*v)\nl.pair(**o)\n"), ([], []))

    def test_a_local_name_hides_the_import(self):
        self.assertEqual(self.problems("from lib import roots\ndef roots(value):\n    return value\nroots(1)\n"), ([], []))
        self.assertEqual(self.wrong("import lib as l\n[l for l in range(3)]\nl.pair()\n"), 1)

    def test_a_decorator_is_trusted_by_where_it_comes_from(self):
        self.assertEqual(self.wrong("import lib as l\nl.remembered()\n"), 1)
        self.assertEqual(len(self.problems("import lib as l\nl.wrapped(1)\n")[1]), 1)
        self.assertEqual(len(self.problems("import fake as f\nf.faked(1)\n")[1]), 1)


if __name__ == "__main__":
    unittest.main()
