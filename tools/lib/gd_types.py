"""What a GDScript expression is by its declared types: enough of the language to find who reads a member of a class.

    project = gd_types.Project.of_tree(ROOT, ("src", "tools", "bake", "tests"))
    project.missing_members({"MapCatalogue"})   every read of a member the class does not have, whatever the holder is called
    project.missing_members({"RoomTable"}, {"RoomTable": ("get",)})   and the engine's own members that class must not be asked for

A type is read from a declaration, a parameter, a typed loop, a function's return type, `as`, or an inferred `:=` / untyped
`=` whose right side is one of these, X.new() or a scene's instantiate() (its root's script). Where the declared type is the
engine's, the assigned value tells. A holder nobody typed or assigned that way stays unknown and is not reported."""
from __future__ import annotations

import os
import re
from dataclasses import dataclass, field

TOKEN = re.compile(r'''
    (?P<comment>\#[^\n]*)
  | (?P<string>[r&^]?(?:"""(?:\\.|[^\\])*?"""|\'\'\'(?:\\.|[^\\])*?\'\'\'|"(?:\\.|[^"\\])*"|'(?:\\.|[^'\\])*'))
  | (?P<newline>\n[ \t]*)
  | (?P<space>[ \t\r]+|\\\r?\n[ \t]*)
  | (?P<number>\d[\w.]*)
  | (?P<name>[A-Za-z_]\w*)
  | (?P<mark>:=|->|==|!=|<=|>=|&&|\|\||\*\*|<<|>>|[-+*/%&|^]=|.)
''', re.X | re.S)
OPEN, CLOSE = {"(": ")", "[": "]", "{": "}"}, {")", "]", "}"}
PADDING = 4
SCENE = re.compile(r'"res://([^"\n]+\.tscn)"')
ENDS = {",", ")", "]", "}", ";", ":", "if", "else"}
OBJECT_MEMBERS = {
    "new", "get_script", "set_script", "get_class", "is_class", "get_instance_id", "free", "queue_free", "notification", "connect",
    "disconnect", "is_connected", "emit_signal", "has_signal", "has_method", "call", "callv", "call_deferred", "set_deferred",
    "set_meta", "get_meta", "has_meta", "remove_meta", "get_property_list", "get_method_list", "reference", "unreference", "get", "set",
    "get_reference_count", "init_ref", "to_string", "script", "set_block_signals", "property_list_changed"}


@dataclass
class Token:
    kind: str
    text: str
    line: int
    indent: int = 0


@dataclass
class Script:
    path: str
    name: str
    tokens: list
    base: list | None = None
    outer: Script | None = None
    members: dict = field(default_factory=dict)
    inner: dict = field(default_factory=dict)
    functions: list = field(default_factory=list)
    given: dict = field(default_factory=dict)


@dataclass
class Member:
    kind: str
    script: Script
    name: str = ""
    declared: list | None = None
    value: int | None = None
    busy: bool = False


def root_script(scene):
    scripts = {}
    for line in re.findall(r"^\[ext_resource [^\n]*\]", scene, re.M):
        path, name = re.search(r'\bpath="res://([^"]+\.gd)"', line), re.search(r'\bid="?([^"\] ]+)', line)
        if path and name:
            scripts[name.group(1)] = path.group(1)
    first = re.search(r"^\[node [^\n]*\]\n((?:(?!\[)[^\n]*\n)*)", scene, re.M)
    used = re.search(r'^script = ExtResource\("?([^")]+)"?\)', first.group(1), re.M) if first else None
    return scripts.get(used.group(1)) if used else None


def tokens_of(text):
    out, line, depth, header, bodies = [Token("newline", "", 1, 0)], 1, 0, None, []
    for match in TOKEN.finditer(text):
        kind, found = match.lastgroup, match.group()
        if kind == "newline":
            if header == depth and out[-1].text == ":":
                bodies.append(depth)
                header = None
            if depth == 0 or (bodies and bodies[-1] == depth):
                out.append(Token("newline", "", line + 1, len(found) - 1))
        elif kind not in ("space", "comment"):
            if found in OPEN:
                depth += 1
            elif found in CLOSE:
                depth = max(0, depth - 1)
                while bodies and bodies[-1] > depth:
                    bodies.pop()
            elif found == "func" and depth:
                header = depth
            out.append(Token(kind, found, line))
        line += found.count("\n")
    lines = [token for at, token in enumerate(out) if token.kind != "newline" or (at + 1 < len(out) and out[at + 1].kind != "newline")]
    return lines + [Token("newline", "", line, 0)] * PADDING


def closing(tokens, at):
    depth = 0
    for index in range(at, len(tokens)):
        if tokens[index].kind == "mark":
            if tokens[index].text in OPEN:
                depth += 1
            elif tokens[index].text in CLOSE:
                depth -= 1
                if depth == 0:
                    return index
    return len(tokens) - 1


def type_at(tokens, at):
    if tokens[at].kind != "name":
        return None, at
    words = [tokens[at].text]
    at += 1
    while tokens[at].text == "." and tokens[at + 1].kind == "name":
        words.append(tokens[at + 1].text)
        at += 2
    held = []
    if tokens[at].text == "[":
        end = closing(tokens, at)
        at += 1
        while at < end:
            part, at = type_at(tokens, at)
            held.append(part)
            at += 1
        at = end + 1
    return [".".join(words), held], at


class Project:
    def __init__(self, texts, autoloads=None, scenes=None):
        self.scripts, self.classes, self.scenes = {}, {}, scenes or {}
        for path, text in texts.items():
            script = Script(path, path, tokens_of(text))
            self.scripts[path] = script
            self._declare(script, script.tokens, 0, len(script.tokens) - PADDING, 0)
            self._note_given(script)
        self.autoloads = {name: self.scripts[path] for name, path in (autoloads or {}).items() if path in self.scripts}

    @staticmethod
    def _note_given(script):
        tokens = script.tokens
        for at in range(1, len(tokens) - PADDING):
            if tokens[at + 1].text == "=" and tokens[at].kind == "name" and tokens[at - 1].kind == "newline":
                script.given.setdefault(tokens[at].text, []).append(at + 2)

    @classmethod
    def of_tree(cls, root, folders):
        texts = {}
        for folder in folders:
            for where, inside, names in os.walk(os.path.join(root, folder)):
                inside[:] = sorted(name for name in inside if not name.startswith("."))
                for name in sorted(names):
                    if name.endswith(".gd"):
                        path = os.path.join(where, name)
                        with open(path, encoding="utf-8") as handle:
                            texts[os.path.relpath(path, root).replace(os.sep, "/")] = handle.read()
        with open(os.path.join(root, "project.godot"), encoding="utf-8") as handle:
            autoloads = dict(re.findall(r'^(\w+)="\*?res://([^"]+\.gd)"', handle.read(), re.M))
        scenes = {}
        for text in list(texts.values()):
            for path in SCENE.findall(text):
                if path not in scenes and os.path.isfile(os.path.join(root, path)):
                    with open(os.path.join(root, path), encoding="utf-8") as handle:
                        scenes[path] = root_script(handle.read())
        return cls(texts, autoloads, scenes)

    def _declare(self, script, tokens, start, end, indent):
        at = start
        while at < end:
            token = tokens[at]
            if token.kind != "newline" or token.indent != indent:
                at += 1
                continue
            at += 1
            while tokens[at].text == "@":
                at += 2
                if tokens[at].text == "(":
                    at = closing(tokens, at) + 1
                if tokens[at].kind == "newline":
                    at += 1
            while tokens[at].text == "static":
                at += 1
            word, name = tokens[at].text, tokens[at + 1].text if at + 1 < end else ""
            if word == "class_name":
                script.name = name
                self.classes[name] = script
                if tokens[at + 2].text == "extends":
                    script.base = self._base(tokens, at + 3)
            elif word == "extends":
                script.base = self._base(tokens, at + 1)
            elif word in ("var", "const"):
                declared, value = self._declaration(tokens, at + 2)
                script.members[name] = Member("value", script, name, declared, value)
                if tokens[at + 2].text == ":" or value is not None:
                    self._accessors(script, tokens, at, end, indent)
            elif word in ("signal", "enum"):
                script.members[name] = Member("other", script)
                if word == "enum" and tokens[at + 1].text == "{":
                    for inside in range(at + 2, closing(tokens, at + 1)):
                        if tokens[inside].kind == "name":
                            script.members[tokens[inside].text] = Member("other", script)
            elif word == "func":
                shut = closing(tokens, at + 2)
                returned = type_at(tokens, shut + 2)[0] if tokens[shut + 1].text == "->" else None
                script.members[name] = Member("function", script, name, returned)
                script.functions.append((at, self._block_end(tokens, at, end, indent)))
            elif word == "class":
                stop = self._block_end(tokens, at, end, indent)
                inner = Script(script.path, script.name + "." + name, tokens, outer=script)
                script.inner[name] = inner
                if tokens[at + 2].text == "extends":
                    inner.base = self._base(tokens, at + 3)
                body = next((i for i in range(at, stop) if tokens[i].kind == "newline"), stop)
                if body < stop:
                    self._declare(inner, tokens, body, stop, tokens[body].indent)
                at = stop
        return at

    def _accessors(self, script, tokens, at, end, indent):
        stop = self._block_end(tokens, at, end, indent)
        if any(tokens[index].kind == "newline" for index in range(at, stop)):
            script.functions.append((at, stop))

    @staticmethod
    def _block_end(tokens, at, end, indent):
        for index in range(at, end):
            if tokens[index].kind == "newline" and tokens[index].indent <= indent:
                return index
        return end

    @staticmethod
    def _base(tokens, at):
        if tokens[at].kind == "string":
            return ["path", tokens[at].text]
        return type_at(tokens, at)[0]

    @staticmethod
    def _declaration(tokens, at):
        declared = None
        if tokens[at].text == ":=":
            return None, at + 1
        if tokens[at].text == ":":
            declared, at = type_at(tokens, at + 1)
        return declared, at + 1 if tokens[at].text == "=" else None

    def _loaded(self, script, text):
        scene = text.strip("\"'").removeprefix("res://")
        if scene in self.scenes:
            held = self.scripts.get(self.scenes[scene])
            return ("scene", held) if held else None
        held = self._script_at(script, text)
        return ("class", held) if held else None

    def _script_at(self, script, text):
        path = text.strip("\"'")
        if path.startswith("res://"):
            return self.scripts.get(path[len("res://"):])
        return self.scripts.get(os.path.normpath(os.path.join(os.path.dirname(script.path), path)).replace(os.sep, "/"))

    def base_of(self, script):
        if not script.base:
            return None
        if script.base[0] == "path":
            return self._script_at(script, script.base[1])
        found = self.named(script, script.base)
        return found[1] if found and found[0] == "object" and found[1] is not script else None

    def lineage(self, script):
        seen = []
        while script is not None and script not in seen:
            seen.append(script)
            script = self.base_of(script)
        return seen

    def member(self, script, name):
        for one in self.lineage(script):
            if name in one.members:
                return one.members[name]
            if name in one.inner:
                return one.inner[name]
        return None

    def named(self, script, declared):
        if not declared:
            return None
        words, held = declared
        if words in ("Array", "Dictionary"):
            return ("many", self.named(script, held[-1])) if held else None
        parts = words.split(".")
        found = self._class_named(script, parts[0])
        for part in parts[1:]:
            found = self._step_class(found, part)
        return ("object", found) if found is not None else None

    def _step_class(self, script, name):
        found = self.member(script, name) if script is not None else None
        if isinstance(found, Script):
            return found
        held = self.type_of_member(found) if isinstance(found, Member) and found.kind == "value" else None
        return held[1] if held and held[0] == "class" else None

    def _class_named(self, script, name):
        around = script
        while around is not None:
            if name in around.inner:
                return around.inner[name]
            around = around.outer
        if name in self.classes:
            return self.classes[name]
        around = script
        while around is not None:
            if name in around.members:
                return self._step_class(around, name)
            for one in ([] if around.base is None or around.base[0] != "path" else self.lineage(around)[1:]):
                if name in one.members or name in one.inner:
                    return self._step_class(one, name)
            around = around.outer
        return None

    def type_of_member(self, member):
        found = self.named(member.script, member.declared)
        if found or member.busy:
            return found
        member.busy = True
        try:
            for value in ([member.value] if member.value is not None else []) + member.script.given.get(member.name, []):
                found = found or self.value_type(member.script, member.script.tokens, value, {})
            return found
        finally:
            member.busy = False

    def value_type(self, script, tokens, at, scope):
        found, end = self.chain(script, tokens, at, scope)
        while tokens[end].text == "as":
            declared, end = type_at(tokens, end + 1)
            found = self.named(script, declared) or found
        return found if tokens[end].kind == "newline" or tokens[end].text in ENDS else None

    def chain(self, script, tokens, at, scope, report=None):
        while tokens[at].text == "await":
            at += 1
        token = tokens[at]
        found = None
        if token.text == "(":
            end = closing(tokens, at)
            found = self.value_type(script, tokens, at + 1, scope)
            at = end + 1
        elif token.text == "[" or token.text == "{":
            at = closing(tokens, at) + 1
        elif token.text in ("preload", "load") and tokens[at + 1].text == "(":
            end = closing(tokens, at + 1)
            if tokens[at + 2].kind == "string" and end == at + 3:
                found = self._loaded(script, tokens[at + 2].text)
            at = end + 1
        elif token.kind == "name":
            found = self._first(script, token.text, scope)
            at += 1
        elif token.kind in ("string", "number"):
            at += 1
        else:
            return None, at + 1
        while True:
            mark = tokens[at]
            if mark.text == "." and mark.kind == "mark" and tokens[at + 1].kind == "name":
                name = tokens[at + 1].text
                if report:
                    report(found, name, tokens[at + 1])
                found = self._step(found, name)
                at += 2
            elif mark.text == "(":
                found = found[1] if found and found[0] == "function" else None
                at = closing(tokens, at) + 1
            elif mark.text == "[":
                if report:
                    report(found, "[]", mark)
                found = found[1] if found and found[0] == "many" else None
                at = closing(tokens, at) + 1
            else:
                return found, at

    def _first(self, script, name, scope):
        if name in scope:
            return scope[name]
        if name == "self":
            return ("object", script)
        around = script
        while around is not None:
            held = self.member(around, name)
            if held is not None:
                return self._as_type(held)
            around = around.outer
        if name in self.classes:
            return ("class", self.classes[name])
        return ("object", self.autoloads[name]) if name in self.autoloads else None

    def _as_type(self, held):
        if isinstance(held, Script):
            return ("class", held)
        if held.kind == "function":
            return ("function", self.named(held.script, held.declared))
        return self.type_of_member(held)

    def _step(self, found, name):
        if not found:
            return None
        if found[0] == "many":
            if name in ("get", "front", "back", "pop_front", "pop_back", "pick_random"):
                return ("function", found[1])
            return ("function", found) if name in ("duplicate", "values", "slice", "filter") else None
        if found[0] == "scene":
            return ("function", ("object", found[1])) if name == "instantiate" else None
        if found[0] not in ("object", "class"):
            return None
        if name == "new" and found[0] == "class":
            return ("function", ("object", found[1]))
        held = self.member(found[1], name)
        return self._as_type(held) if held is not None else None

    def missing_members(self, watched, refused=None):
        found, refused = set(), refused or {}
        for script in self.scripts.values():
            for one in self._with_inner(script):
                self._walk(one, watched, refused, found)
        return sorted(found)

    def _with_inner(self, script):
        yield script
        for inner in script.inner.values():
            yield from self._with_inner(inner)

    def _walk(self, script, watched, refused, out):
        def report(found, name, token):
            if not found or found[0] not in ("object", "class"):
                return
            for one in self.lineage(found[1]):
                if one.name in watched:
                    if (name not in OBJECT_MEMBERS or name in refused.get(one.name, ())) and self.member(found[1], name) is None:
                        out.add((script.path, token.line, one.name, name))
                    return

        tokens = script.tokens
        for member in list(script.members.values()):
            if member.value is not None:
                self._read(script, tokens, member.value, self._statement_end(tokens, member.value), {}, report)
        for start, end in script.functions:
            self._read(script, tokens, start, end, {}, report)

    @staticmethod
    def _statement_end(tokens, at):
        while tokens[at].kind != "newline":
            at += 1
        return at

    def _read(self, script, tokens, start, end, scope, report):
        later = {}
        for at in range(start, end):
            if at in later:
                name, found = later.pop(at)
                scope[name] = found
            token, before = tokens[at], tokens[at - 1] if at else None
            if token.text == "func" and token.kind == "name":
                self._parameters(script, tokens, at, scope)
            elif token.text in ("var", "const") and token.kind == "name" and tokens[at + 1].kind == "name":
                declared, value = self._declaration(tokens, at + 2)
                found = self.named(script, declared) or (self.value_type(script, tokens, value, scope) if value else None)
                later[self._after(tokens, at, end)] = (tokens[at + 1].text, found)
            elif token.text == "for" and token.kind == "name" and tokens[at + 1].kind == "name":
                self._loop(script, tokens, at, scope)
            elif token.kind in ("name", "string") or token.text == "(":
                if before is not None and before.text == "." and before.kind == "mark":
                    continue
                if token.text == "(" and before is not None and ((before.kind == "name" and before.text not in WORDS) or before.text in CLOSE):
                    continue
                self.chain(script, tokens, at, scope, report)
                if before is not None and before.kind == "newline" and tokens[at + 1].text == "=" and scope.get(token.text, True) is None:
                    later[self._after(tokens, at, end)] = (token.text, self.value_type(script, tokens, at + 2, scope))

    @staticmethod
    def _after(tokens, at, end):
        depth = 0
        for index in range(at, end):
            token = tokens[index]
            if token.kind == "newline" or token.text == ";":
                return index
            if token.kind == "mark" and token.text in OPEN:
                depth += 1
            elif token.kind == "mark" and token.text in CLOSE:
                depth -= 1
                if depth < 0:
                    return index
        return end

    def _parameters(self, script, tokens, at, scope):
        at += 1 if tokens[at + 1].text == "(" else 2
        end = closing(tokens, at)
        at += 1
        while at < end:
            name = tokens[at].text
            declared, value = self._declaration(tokens, at + 1)
            scope[name] = self.named(script, declared) or (self.value_type(script, tokens, value, scope) if value else None)
            while at < end and tokens[at].text != ",":
                at = closing(tokens, at) + 1 if tokens[at].text in OPEN else at + 1
            at += 1

    def _loop(self, script, tokens, at, scope):
        name = tokens[at + 1].text
        if tokens[at + 2].text == ":":
            scope[name] = self.named(script, type_at(tokens, at + 3)[0])
        else:
            many = self.value_type(script, tokens, at + 3, scope)
            scope[name] = many[1] if many and many[0] == "many" else None


WORDS = {"if", "elif", "else", "while", "for", "in", "and", "or", "not", "return", "await", "match", "as", "is", "when", "assert"}
