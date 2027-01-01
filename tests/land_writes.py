"""The raw writes of the land in the bake, read from the syntax tree (tests/test_land_mask.py Contract, fact land.masked_write).

A value is the land when it goes by one of the land's names (LAND, or an attribute .fine or .land), when it is what a loader of the fine
land returns (LOADERS), when it is a view of the land (a window, a row, ravel(), reshape(), asarray()) under any other name, or when it is
the argument a function of the bake was handed the land as (Bake follows the calls it can resolve). A raw write is anything that changes
such a value in place but the module that owns the write: an assignment to its points, += on it, np.copyto / putmask / place / put, a
ufunc's out= or .at(), and the array's own fill() and put(). No writes of the land: a dict's entries (a land named by key), a private copy
under another name, a file read into the grid.

A function is followed under a name that holds it, through functools.partial and into a lambda called where it is made or by such a name;
the land handed to a function's *args is followed into it.

Not seen: a function or lambda that holds the land's writer and is handed on, returned, kept on an object or named outside the function
that calls it; *args handed on to named parameters, or built up at run time, and **kwargs; the land under a name not in LAND that no call
hands over and no loader returns, a grid kept under a key among them; and the coarse land (surface[...] in bake/land), whose points are
slopes and not needles.
"""
import ast
import os

LAND = ("h", "hb", "fine", "land", "fine_old")
LOADERS = ("load_fine", "read_fine", "read_fine_grid", "decode_fine")
LAND_ATTRIBUTES = ("fine", "land")
VIEW_METHODS = ("ravel", "reshape", "view", "transpose", "swapaxes", "squeeze")
VIEW_ATTRIBUTES = ("T", "flat")
VIEW_CALLS = ("asarray", "asanyarray", "ravel", "reshape", "ascontiguousarray", "atleast_1d", "atleast_2d", "flipud", "fliplr", "transpose", "squeeze",
              "broadcast_to", "swapaxes")
COPY_INDEX = ("ix_", "nonzero", "where", "flatnonzero", "argwhere")
WRITE_CALLS = ("copyto", "putmask", "place", "put", "put_along_axis", "fill_diagonal")
OUT_THIRD = ("maximum", "minimum", "add", "subtract", "multiply", "fmax", "fmin", "divide", "true_divide")
WRITE_METHODS = ("fill", "put", "itemset", "sort", "partition", "__setitem__")
READ_BACK = ("frombuffer", "decode_block")
BITS = (ast.BitXor, ast.BitAnd, ast.BitOr, ast.LShift, ast.RShift)
ARRAY, ROW, DICT, NUMBER, OTHER = "land", "row", "dict", "number", "other"
SEEN = (ARRAY, ROW)


def _call_name(node):
    if isinstance(node, ast.Call):
        return node.func.attr if isinstance(node.func, ast.Attribute) else getattr(node.func, "id", None)
    return None


def _dotted(node):
    if isinstance(node, ast.Name):
        return node.id
    if isinstance(node, ast.Attribute):
        base = _dotted(node.value)
        return base and base + "." + node.attr
    return None


def _by_key(index):
    return isinstance(index, (ast.JoinedStr, ast.Dict)) or (isinstance(index, ast.Constant) and isinstance(index.value, str))


def _copies(index):
    """A mask written out or a list of points: what is read by it is a copy, no view."""
    return isinstance(index, (ast.Compare, ast.List)) or isinstance(getattr(index, "op", None), BITS + (ast.Invert,)) or _call_name(index) in COPY_INDEX


class Module:
    def __init__(self, name, source):
        self.name = name
        self.tree = ast.parse(source)
        self.functions, self.imports = {}, {}
        for node in ast.walk(self.tree):
            if isinstance(node, ast.Import):
                for a in node.names:
                    self.imports[a.asname or a.name] = (a.name, None)
            elif isinstance(node, ast.ImportFrom) and node.module:
                for a in node.names:
                    self.imports[a.asname or a.name] = (node.module, a.name)
        self._collect(self.tree, None)

    def _collect(self, node, owner):
        for child in ast.iter_child_nodes(node):
            if isinstance(child, (ast.FunctionDef, ast.AsyncFunctionDef)):
                self.functions.setdefault((owner, child.name), child)
                self._collect(child, None)
            else:
                self._collect(child, child.name if isinstance(child, ast.ClassDef) else owner)


class Scope:
    """One function (or a module's own lines) read from the top down: what each name holds, and the raw writes."""

    def __init__(self, bake, module, owner, node, names):
        self.bake, self.module, self.owner = bake, module, owner
        self.names = dict(names)
        self.aliases, self.literals, self.inside = {}, {}, set()
        self.writes, self.returns = set(), set()
        self.block(node.body)

    def kind(self, node):
        if isinstance(node, (ast.Dict, ast.DictComp)):
            return DICT
        if (isinstance(node, ast.Constant) and isinstance(node.value, (int, float))) or (isinstance(node, ast.BinOp) and isinstance(node.op, BITS)):
            return NUMBER
        if isinstance(node, ast.Name):
            return self.names.get(node.id, ARRAY if node.id in LAND else OTHER)
        if isinstance(node, ast.Attribute):
            if node.attr in VIEW_ATTRIBUTES:
                return self.kind(node.value)
            known = self.bake.known("attribute", (self.module.name, self.owner, _dotted(node)))
            return known or (ARRAY if node.attr in LAND_ATTRIBUTES else OTHER)
        if isinstance(node, ast.Subscript):
            if self.kind(node.value) not in SEEN or _by_key(node.slice) or _copies(node.slice):
                return OTHER
            return ROW if self.kind(node.slice) == NUMBER else ARRAY
        if isinstance(node, ast.IfExp):
            return self.either(node.body, node.orelse)
        if isinstance(node, ast.BoolOp):
            return self.either(*node.values)
        if isinstance(node, (ast.NamedExpr, ast.Starred)):
            return self.kind(node.value)
        if isinstance(node, ast.Call):
            return self.called(node)
        return OTHER

    def either(self, *nodes):
        kinds = {self.kind(n) for n in nodes}
        return next((k for k in (ARRAY, ROW, DICT) if k in kinds), OTHER)

    def called(self, node):
        name = _call_name(node)
        if name == "dict":
            return DICT
        if name in LOADERS:
            return ARRAY
        if isinstance(node.func, ast.Attribute):
            if name in VIEW_METHODS and self.kind(node.func.value) in SEEN:
                return ARRAY
            if name == "astype" and any(k.arg == "copy" for k in node.keywords) and self.kind(node.func.value) in SEEN:
                return ARRAY
            if name in VIEW_CALLS and node.args and self.kind(node.args[0]) in SEEN:
                return ARRAY
        target = self.bake.resolve(self.module, self.owner, node.func)
        return self.bake.known("returned", target) or OTHER if target else OTHER

    def block(self, body):
        for node in body:
            self.statement(node)

    def statement(self, node):
        if isinstance(node, (ast.FunctionDef, ast.AsyncFunctionDef)):
            self.bake.learn("closure", id(node), dict(self.names))
            return
        if isinstance(node, ast.ClassDef):
            return
        for part in self.expressions(node):
            self.look(part)
        if isinstance(node, ast.Assign):
            for target in node.targets:
                self.bind(target, node.value)
        elif isinstance(node, ast.AnnAssign) and node.value is not None:
            self.bind(node.target, node.value)
        elif isinstance(node, ast.AugAssign):
            self.changed(node)
        elif isinstance(node, ast.Return) and node.value is not None:
            self.returns.add(self.kind(node.value))
            for place, one in enumerate(node.value.elts if isinstance(node.value, ast.Tuple) else ()):
                if self.kind(one) in SEEN:
                    self.bake.learn("returned part", (*self.bake.reading, place), ARRAY)
        elif isinstance(node, ast.If):
            self.branches([node.body, node.orelse])
        elif isinstance(node, (ast.For, ast.AsyncFor)):
            self.each(node.target, node.iter)
            self.again(node.body)
            self.block(node.orelse)
        elif isinstance(node, ast.While):
            self.again(node.body)
            self.block(node.orelse)
        elif isinstance(node, (ast.With, ast.AsyncWith)):
            for item in node.items:
                if isinstance(item.optional_vars, ast.Name):
                    self.names[item.optional_vars.id] = OTHER
            self.block(node.body)
        elif isinstance(node, ast.Match):
            self.branches([[]] + [case.body for case in node.cases])
        elif isinstance(node, ast.Try):
            self.block(node.body)
            self.branches([[]] + [h.body for h in node.handlers])
            self.block(node.orelse + node.finalbody)

    def branches(self, bodies):
        before, after = self.names, {}
        for body in bodies:
            self.names = dict(before)
            self.block(body)
            for name, kind in self.names.items():
                if after.get(name) != ARRAY:
                    after[name] = kind
        self.names = after

    def again(self, body):
        """A loop's body: read once more when a name it binds to the land further down is one it reads further up."""
        before = {n for n, kind in self.names.items() if kind == ARRAY}
        self.branches([body, []])
        if {n for n, kind in self.names.items() if kind == ARRAY} - before:
            self.branches([body, []])

    def expressions(self, node):
        for field, value in ast.iter_fields(node):
            if field in ("body", "orelse", "finalbody", "handlers", "cases"):
                continue
            for item in value if isinstance(value, list) else [value]:
                if isinstance(item, ast.withitem):
                    yield item.context_expr
                elif isinstance(item, ast.expr):
                    yield item

    def each(self, target, source):
        if _call_name(source) == "enumerate" and isinstance(target, ast.Tuple) and len(target.elts) == 2 and source.args:
            self.name(target.elts[0], OTHER)
            return self.each(target.elts[1], source.args[0])
        if _call_name(source) == "zip" and isinstance(target, ast.Tuple) and len(target.elts) == len(source.args):
            for one, its in zip(target.elts, source.args, strict=False):
                self.each(one, its)
            return None
        if isinstance(source, (ast.Tuple, ast.List)) and source.elts and isinstance(target, ast.Name):
            return self.name(target, self.either(*source.elts))
        return self.name(target, ARRAY if self.kind(source) in SEEN else OTHER)

    def name(self, target, kind):
        if isinstance(target, (ast.Tuple, ast.List)):
            for one in target.elts:
                self.name(one, kind)
        elif isinstance(target, ast.Starred):
            self.name(target.value, kind)
        elif isinstance(target, ast.Name):
            self.aliases.pop(target.id, None)
            self.literals.pop(target.id, None)
            self.names[target.id] = ARRAY if target.id in LAND and kind == OTHER else kind
        elif isinstance(target, ast.Attribute):
            key = (self.module.name, self.owner, _dotted(target))
            if kind in SEEN or (kind == DICT and self.bake.known("attribute", key) is None):
                self.bake.learn("attribute", key, ARRAY if kind == ROW else kind)

    def bind(self, target, value):
        if isinstance(target, (ast.Tuple, ast.List)):
            if isinstance(value, (ast.Tuple, ast.List)) and len(value.elts) == len(target.elts):
                for one, its in zip(target.elts, value.elts, strict=False):
                    self.bind(one, its)
            else:
                whole = self.bake.resolve(self.module, self.owner, value.func) if isinstance(value, ast.Call) else None
                for place, one in enumerate(target.elts):
                    known = self.bake.known("returned part", (*whole, place)) if whole else None
                    if known in SEEN and isinstance(one, ast.Name):
                        self.names[one.id] = known
                    else:
                        self.bind(one, ast.Constant(None))
        elif isinstance(target, ast.Subscript):
            if self.kind(target.value) in SEEN and not _by_key(target.slice) and not self.read_back(value):
                self.writes.add(target.lineno)
        elif isinstance(target, ast.Name):
            held = self.held(value)
            self.name(target, self.kind(value))
            if held:
                self.aliases[target.id] = held
            elif isinstance(value, (ast.Tuple, ast.List)):
                self.literals[target.id] = value.elts
        else:
            self.name(target, self.kind(value))

    def held(self, node):
        """The function a value holds, with the arguments already bound to it: (function, positional, keywords), or None."""
        if _call_name(node) == "partial" and node.args:
            func, args, keywords = self.held(node.args[0]) or (node.args[0], [], [])
            return func, args + node.args[1:], keywords + node.keywords
        if isinstance(node, ast.Name) and node.id in self.aliases:
            return self.aliases[node.id]
        if isinstance(node, ast.Lambda):
            return node, [], []
        if isinstance(node, (ast.Name, ast.Attribute)):
            name = node.id if isinstance(node, ast.Name) else node.attr
            writer = name in WRITE_CALLS or (isinstance(node, ast.Attribute) and name in WRITE_METHODS)
            if writer or self.bake.resolve(self.module, self.owner, node):
                return node, [], []
        return None

    def spread(self, args):
        """The arguments with each starred tuple or list that is written out put in its place."""
        for a in args:
            value = a.value if isinstance(a, ast.Starred) else None
            if isinstance(value, (ast.Tuple, ast.List)):
                yield from self.spread(value.elts)
            elif isinstance(value, ast.Name) and value.id in self.literals:
                yield from self.spread(self.literals[value.id])
            else:
                yield a

    def read_back(self, value):
        return any(_call_name(n) in READ_BACK for n in ast.walk(value))

    def changed(self, node):
        target = node.target
        if isinstance(target, ast.Subscript):
            if self.kind(target.value) in SEEN and not _by_key(target.slice):
                self.writes.add(node.lineno)
        elif self.kind(target) == ARRAY and not isinstance(node.op, BITS):
            self.writes.add(node.lineno)

    def look(self, root):
        parts = self.bake.parts.get(id(root))
        if parts is None:
            parts = self.bake.parts[id(root)] = [n for n in ast.walk(root) if isinstance(n, (ast.NamedExpr, ast.comprehension, ast.Call))]
        for node in parts:
            if isinstance(node, ast.NamedExpr):
                self.bind(node.target, node.value)
            elif isinstance(node, ast.comprehension):
                self.each(node.target, node.iter)
        for node in parts:
            if isinstance(node, ast.Call):
                self.call(node)

    def call(self, node):
        held = self.held(node) if _call_name(node) == "partial" else None
        if held:
            self.invoke(node.lineno, *held)
        elif isinstance(node.func, ast.Name) and node.func.id in self.aliases:
            func, args, keywords = self.aliases[node.func.id]
            self.invoke(node.lineno, func, args + node.args, keywords + node.keywords)
        else:
            self.invoke(node.lineno, node.func, node.args, node.keywords)

    def invoke(self, line, func, args, keywords):
        args = list(self.spread(args))
        if isinstance(func, ast.Lambda):
            self.into(func, args, keywords)
            return
        name = func.attr if isinstance(func, ast.Attribute) else getattr(func, "id", None)
        first = args[0] if args else None
        attribute = isinstance(func, ast.Attribute)
        target = self.bake.resolve(self.module, self.owner, func)
        hit = name in WRITE_CALLS and not target and first is not None and self.kind(first) in SEEN
        hit = hit or (attribute and name == "at" and isinstance(func.value, ast.Attribute) and first is not None and self.kind(first) in SEEN)
        hit = hit or (attribute and name in WRITE_METHODS and self.kind(func.value) in SEEN)
        hit = hit or (attribute and name in OUT_THIRD and len(args) == 3 and self.kind(args[2]) in SEEN)
        for k in keywords:
            if k.arg == "out":
                hit = hit or self.either(*(k.value.elts if isinstance(k.value, ast.Tuple) else [k.value])) in SEEN
        if hit:
            self.writes.add(line)
        if target:
            self.bake.hand_over(target, [self.kind(a) for a in args if not isinstance(a, ast.Starred)],
                                {k.arg: self.kind(k.value) for k in keywords if k.arg},
                                any(isinstance(a, ast.Starred) and self.kind(a) in SEEN for a in args))

    def into(self, made, args, keywords):
        """A lambda's body, read with its parameters holding what this call gives them."""
        if id(made) in self.inside:
            return
        params = [a.arg for a in made.args.posonlyargs + made.args.args]
        given = dict(zip(params, (self.kind(a) for a in args), strict=False))
        given.update({k.arg: self.kind(k.value) for k in keywords if k.arg})
        before = self.names
        self.names = dict(before)
        for param in params + [a.arg for a in made.args.kwonlyargs]:
            kind = given.get(param)
            self.names[param] = kind if kind in SEEN or kind == DICT else ARRAY if param in LAND else OTHER
        self.inside.add(id(made))
        self.look(made.body)
        self.inside.discard(id(made))
        self.names = before


class Bake:
    """Every module's raw writes of the land. `sources` is {module path under bake/: its text}; `owner` the one module that may write.

    What one function learns (the land handed to another, returned, kept on self) is read by others: a function is read again until nothing
    it read has changed."""

    def __init__(self, sources, owner=None):
        self.modules = {name: Module(name, text) for name, text in sources.items()}
        self.owner = owner
        self.facts, self.readers, self.parts = {}, {}, {}
        self.reading, self.found = None, {}
        self.waiting = {(name, None, None) for name in self.modules}
        self.waiting |= {(name, *key) for name, module in self.modules.items() for key in module.functions}
        while self.waiting:
            now, self.waiting = self.waiting, set()
            for self.reading in sorted(now, key=str):
                self.found[self.reading] = self.read(*self.reading)
        self.writes = {}
        for (name, _owner, _function), lines in self.found.items():
            if lines and name != owner:
                self.writes[name] = sorted(set(self.writes.get(name, ())) | lines)
        self.writes = dict(sorted(self.writes.items()))

    def known(self, what, key):
        self.readers.setdefault((what, key), set()).add(self.reading)
        return self.facts.get((what, key))

    def learn(self, what, key, value):
        if self.facts.get((what, key)) != value:
            self.facts[(what, key)] = value
            self.waiting |= self.readers.get((what, key), set())

    def read(self, module, owner, function):
        module = self.modules[module]
        if function is None:
            return Scope(self, module, None, module.tree, {}).writes
        node = module.functions[(owner, function)]
        names = dict(self.known("closure", id(node)) or {})
        args = node.args
        for a in args.posonlyargs + args.args + args.kwonlyargs:
            given = self.known("handed", (module.name, owner, function, a.arg))
            names[a.arg] = given if given in SEEN or given == DICT else ARRAY if a.arg in LAND else OTHER
        if args.vararg:
            given = self.known("handed", (module.name, owner, function, args.vararg.arg))
            names[args.vararg.arg] = given if given in SEEN else OTHER
        scope = Scope(self, module, owner, node, names)
        if scope.returns:
            self.learn("returned", (module.name, owner, function),
                       ARRAY if scope.returns & set(SEEN) else DICT if scope.returns == {DICT} else OTHER)
        return scope.writes

    def resolve(self, module, owner, func):
        if isinstance(func, ast.Name):
            key = (module.name, None, func.id)
            if (None, func.id) in module.functions:
                return key
            if (func.id, "__init__") in module.functions:
                return (module.name, func.id, "__init__")
            source, name = module.imports.get(func.id, (None, None))
            return self.defined(source, None, name) if name else None
        if isinstance(func, ast.Attribute) and isinstance(func.value, ast.Name):
            if func.value.id == "self" and (owner, func.attr) in module.functions:
                return (module.name, owner, func.attr)
            source, name = module.imports.get(func.value.id, (None, None))
            return self.defined(source + "." + name if name else source, None, func.attr) if source else None
        return None

    def defined(self, source, owner, name):
        path = source.split(".")
        for cut in (1, 0):
            for end in (".py", "/__init__.py"):
                module = self.modules.get("/".join(path[cut:]) + end)
                for key in ((owner, name), (name, "__init__")) if module else ():
                    if key in module.functions:
                        return (module.name, *key)
        return None

    def hand_over(self, target, positional, named, starred=False):
        if target[0] == self.owner:
            return
        args = self.modules[target[0]].functions[(target[1], target[2])].args
        order = [a.arg for a in args.posonlyargs + args.args]
        if target[1] is not None and order[:1] == ["self"]:
            order = order[1:]
        spare = []
        if args.vararg and (starred or any(kind in SEEN for kind in positional[len(order):])):
            spare = [(args.vararg.arg, ARRAY)]
        for name, kind in list(zip(order, positional, strict=False)) + list(named.items()) + spare:
            had = self.facts.get(("handed", (*target, name)))
            if (kind, had) in ((ARRAY, None), (ARRAY, ROW), (ARRAY, DICT), (ROW, None), (ROW, DICT), (DICT, None)):
                self.learn("handed", (*target, name), kind)


def bake_sources(bake, skip=()):
    out = {}
    for folder, dirs, files in os.walk(bake):
        dirs[:] = sorted(d for d in dirs if d != "__pycache__")
        for file in sorted(files):
            name = os.path.relpath(os.path.join(folder, file), bake).replace(os.sep, "/")
            if file.endswith(".py") and name not in skip:
                with open(os.path.join(folder, file), encoding="utf-8") as handle:
                    out[name] = handle.read()
    return out
