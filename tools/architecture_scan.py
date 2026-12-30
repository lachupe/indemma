"""Source checks shared by the architecture smoke and local tooling."""
from __future__ import annotations

import json
import posixpath
import re
import subprocess
import sys
from bisect import bisect_right
from collections import Counter, defaultdict
from functools import cached_property
from pathlib import Path

TOKEN = re.compile(
    r'''(?P<comment>\#[^\n]*)|(?P<quote>"""|'{3}|"|')(?P<body>(?:\\.|(?!(?P=quote))[^\\])*)(?P=quote)''', re.S)
IGNORE = re.compile(r"@warning_ignore(?:_start)?\s*\([^)]*\)")


class Source:
    def __init__(self, text: str):
        self.text = text
        self.literals = {}
        self.comments = {}
        self.spans = []
        self.starts = [0, *(match.end() for match in re.finditer("\n", text))]
        pieces = []
        end = 0
        for match in TOKEN.finditer(text):
            pieces.append(text[end:match.start()])
            if match["comment"]:
                self.comments[match.start()] = match[0][1:].strip()
            else:
                self.literals[match.start()] = match["body"]
                self.spans.append((match.start(), match.end()))
            pieces.append(re.sub(r"[^\n]", " ", match[0]))
            end = match.end()
        pieces.append(text[end:])
        self.code = "".join(pieces).replace("\\\n", " \n")

    def line(self, offset: int) -> int:
        return bisect_right(self.starts, offset)

    @cached_property
    def named(self):
        found = re.search(r"^class_name\s+(\w+)", self.code, re.M)
        return found[1] if found else ""

    def references(self, owners, rel):
        for match in re.finditer(r"\b\w+\b", self.code):
            if match[0] in owners:
                yield owners[match[0]], match[0], self.line(match.start())
        for start, _end in self.spans:
            path = self.literals[start]
            if not path.endswith(".gd") or not LOAD.search(self.code[:start].rstrip()):
                continue
            target = path.removeprefix("res://") if path.startswith("res://") else posixpath.normpath(posixpath.join(posixpath.dirname(rel), path))
            yield target, posixpath.basename(path), self.line(start)

    def private(self):
        for found in PRIVATE.finditer(self.code):
            receiver, member = found.groups()
            if receiver in ("self", "super", self.named):
                continue
            original = self.text[found.start():found.end(2)]
            if re.fullmatch(r"[a-z]\w*\._[a-z]\w*", original):
                continue
            yield self.line(found.start()), receiver + "." + member

    @cached_property
    def logical(self):
        depth, first = 0, 0
        result = []
        for index, line in enumerate(self.code.split("\n")):
            depth += sum(line.count(char) for char in "([{") - sum(line.count(char) for char in ")]}")
            end = self.starts[index] + len(line)
            if (depth > 0 or self.text[self.starts[index]:end].endswith("\\")) and end < len(self.code):
                continue
            result.append((first + 1, self.code[self.starts[first]:end]))
            first = index + 1
        return result

    @cached_property
    def statements(self):
        visible = list(self.code)
        for start, end in self.spans:
            value = self.text[start:end]
            if value.startswith("'"):
                value = '"' + value[1:-1] + '"'
            visible[start:end] = value
        shown = "".join(visible)
        result = []
        for number, line in self.logical:
            start = self.starts[number - 1]
            text = shown[start:start + len(line)]
            if "\n" in line:
                result.append((number, flatten(line.split("\n")), flatten(text.split("\n"))))
            else:
                result.append((number, line, text))
        return result

    def suppressions(self, warnings: set[str]):
        for match in IGNORE.finditer(self.code):
            if not any(match.start() < pos < match.end() and value.lower() in warnings for pos, value in self.literals.items()):
                continue
            row = self.line(match.start())
            last = self.line(match.end())
            reason = any(value and (row <= self.line(pos) <= last or (self.line(pos) == row - 1 and
                         not self.text[self.text.rfind("\n", 0, pos) + 1:pos].strip())) for pos, value in self.comments.items())
            yield row, reason


def top_level(expression):
    depth, kept = 0, []
    for char in expression.strip():
        if char in ")]}":
            depth -= 1
        if not depth:
            kept.append(char)
        if char in "([{":
            depth += 1
    return "".join(kept)


def untyped_choices(source):
    for number, code, _ in source.statements:
        if not (found := TYPED_DECLARATION.search(code)):
            continue
        value = code[found.end():].strip()
        while top_level(value) == "()":
            value = value[1:-1].strip()
        parts = re.split(r"\bif\b|\belse\b", top_level(value))
        if len(parts) > 1 and any(branch.strip() in ("[]", "{}") for branch in parts[::2]):
            yield number


def typing_report(root: Path, settings: dict) -> dict:
    excluded = [folder for folder, level in settings["rules"].items() if level == 0]
    ceilings = settings["ceilings"]
    problems = []
    limit = ceilings["directory_rules_excluded"]
    if len(excluded) != limit:
        problems.append(f"directory_rules exclude {len(excluded)} folders, expected {limit} (lower the ceiling when converting): {excluded}")
    ignores = []
    for folder in settings["roots"]:
        for path in sorted((root / folder.removeprefix("res://")).rglob("*.gd")):
            if any(part.startswith(".") for part in path.relative_to(root).parts):
                continue
            text = path.read_text(encoding="utf-8")
            if folder == "res://src":
                problems.extend(f"{path.relative_to(root)}:{line}: a typed list cannot take [] or {{}} from a ternary; "
                                "declare it empty and fill it under an if" for line in untyped_choices(Source(text)))
            if "@warning_ignore" not in text:
                continue
            for line, reason in Source(text).suppressions(set(settings["warnings"])):
                at = f"{path.relative_to(root)}:{line}"
                ignores.append(at)
                if not reason:
                    problems.append(f"{at}: strict warning suppression without a reason on it or above")
    limit = ceilings["unsafe_warning_ignores"]
    if len(ignores) > limit:
        problems.append(f"{len(ignores)} strict warning suppressions, at most {limit}: {', '.join(ignores)}")
    problems.extend(deferred_report(root, settings["roots"]))
    return {"excluded": len(excluded), "ignores": len(ignores), "problems": problems}


TYPED_DECLARATION = re.compile(r"\bvar\s+\w+\s*:\s*(?:Array|Dictionary)\[[^=]*=")
DEFERRING = re.compile(r"\b(call_deferred|set_deferred|call_deferred_thread_group|set_deferred_thread_group|call_thread_safe|set_thread_safe|call_group_flags)\s*\(")
TIMER = re.compile(r"\bcreate_timer\s*\(")
TIMEOUT = re.compile(r"\s*\.\s*timeout\s*\.\s*connect\s*\(")
LATER = re.compile(r"\bLater\s*\.\s*(after|deferred)\s*\(")
BIND = re.compile(r"\.\s*bind\s*\(")
FUNC_LINE = re.compile(r"^[ \t]*(?:static[ \t]+)?func[ \t]+\w+", re.M)
VALUE_TYPES = {"bool", "int", "float", "String", "StringName", "NodePath", "Vector2", "Vector2i", "Vector3", "Vector3i", "Vector4",
               "Vector4i", "Rect2", "Rect2i", "Color", "Transform2D", "Transform3D", "Basis", "Quaternion", "AABB", "Plane",
               "Projection", "Callable", "PackedByteArray", "PackedInt32Array", "PackedInt64Array", "PackedFloat32Array",
               "PackedFloat64Array", "PackedStringArray", "PackedVector2Array", "PackedVector3Array", "PackedVector4Array",
               "PackedColorArray"}
LITERAL = re.compile(r"[&^$%]?|-?[\d_.]+(?:e-?\d+)?|0[xb][\da-fA-F_]+|true|false|null|(?:\w+\.)?[A-Z][A-Z0-9_]+")


def arguments(code, opening):
    depth, first = 0, opening + 1
    found = []
    for index in range(opening, len(code)):
        char = code[index]
        if char in "([{":
            depth += 1
        elif char in ")]}":
            depth -= 1
            if not depth:
                found.append((first, index))
                return [(start, end) for start, end in found if code[start:end].strip() or end > start], index
        elif char == "," and depth == 1:
            found.append((first, index))
            first = index + 1
    return [], len(code)


def declared_value(source, name, offset):
    code = source.code
    functions = [found.start() for found in FUNC_LINE.finditer(code)]
    at = bisect_right(functions, offset)
    scope = code[functions[at - 1]:functions[at] if at < len(functions) else len(code)] if at else ""
    local = rf"(?:\b(?:var|for|const)\s+|[(,]\s*){name}\b(?:[ \t]*:[ \t]*([\w.]+(?:\[[\w.]+\])?))?"
    declared = [found[1] for found in re.finditer(local, scope) if found[1] or re.match(r"var|for|const", found[0])]
    if not declared:
        member = rf"^(?:@\w+(?:\([^)\n]*\))?\s+)*(?:static\s+)?(?:var|const)\s+{name}\b(?:[ \t]*:[ \t]*([\w.]+(?:\[[\w.]+\])?))?"
        declared = [found[1] for found in re.finditer(member, code, re.M)]
    values = VALUE_TYPES | set(re.findall(r"^\s*enum\s+(\w+)", code, re.M))
    values |= {f"Array[{kind}]" for kind in values}
    return bool(declared) and all(kind in values for kind in declared)


def is_value(source, start, end):
    expression = source.code[start:end].strip()
    if LITERAL.fullmatch(expression):
        return True
    if re.match(r"[A-Za-z_]", expression) and expression.endswith(")"):
        return True
    return expression.isidentifier() and declared_value(source, expression, start)


def bound(source, start, end):
    for found in BIND.finditer(source.code, start, end):
        yield from arguments(source.code, found.end() - 1)[0]


def carried(source):
    code = source.code
    checked = []
    for found in DEFERRING.finditer(code):
        args, _end = arguments(code, found.end() - 1)
        if found[1] == "call_group_flags":
            args = args[3:] if args and "DEFERRED" in code[args[0][0]:args[0][1]] else []
        checked.extend(args)
        receiver = code[:found.start()].rstrip().removesuffix(".").rstrip()
        depth = 0
        for index in range(len(receiver) - 1, -1, -1):
            depth += (receiver[index] in ")]}") - (receiver[index] in "([{")
            if not depth and receiver[index] in "\n=:":
                break
        else:
            index = -1
        checked.extend(bound(source, index + 1, len(receiver)))
    for found in TIMER.finditer(code):
        _args, end = arguments(code, found.end() - 1)
        if connect := TIMEOUT.match(code, end + 1):
            for start, stop in arguments(code, connect.end() - 1)[0]:
                checked.extend(bound(source, start, stop))
    for found in LATER.finditer(code):
        args, _end = arguments(code, found.end() - 1)
        at = 2 if found[1] == "after" else 0
        if len(args) <= at:
            continue
        owner = code[args[0][0]:args[0][1]].strip() if found[1] == "after" else None
        checked.extend((start, stop) for start, stop in bound(source, *args[at]) if code[start:stop].strip() != owner)
    for start, end in sorted(set(checked)):
        if source.text[start:end].strip() and not is_value(source, start, end):
            yield source.line(start + len(code[start:end]) - len(code[start:end].lstrip())), " ".join(source.text[start:end].split())


def deferred_report(root, folders):
    problems = []
    for folder in folders:
        if folder != "res://src":
            continue
        for path in sorted((root / "src").rglob("*.gd")):
            text = path.read_text(encoding="utf-8")
            problems.extend(f"{path.relative_to(root).as_posix()}:{line}: a later call carries `{name}`, not provably a value; "
                            "defer it on a node with Later.deferred" for line, name in carried(Source(text)))
    return problems


LOAD = re.compile(r"\b(?:(?:pre)?load\s*\(|extends)$")
PRIVATE = re.compile(r"(?=(\b\w+|\)|\])\s*\.\s*(_[a-z]\w*))")
CLASS = re.compile(r"\s*class\s+(\w+)")
FUNCTION = re.compile(r"\s*(?:static\s+)?func\s+(\w+)\s*\(")
CALL = re.compile(r"(?<![.\w])(?:self\s*\.\s*)?(\w+)\s*\(")
HANDLERS = {"output_received", "heard", "hear_text", "on_terminal_output", "on_output", "take_line", "match_line"}
MORE_HANDLERS = {"terminal_output", "feed_terminal", "hear_output"}
REGISTER = re.compile(r"\b(?:on_terminal|terminal_output\s*\.\s*connect)\s*\(\s*")
READS = re.compile(r"\.\s*(?:contains|begins_with|ends_with|match|matchn)\s*\(|\bRegEx\s*\.")
LITERAL_KINDS = {"protocol", "mmapper_map_identity", "hud_colour_literal", "tests_from_tools", "tools_from_src"}


def flatten(lines):
    return re.sub(r" ?\. ?(?=[A-Za-z_])", ".", " ".join(line.strip() for line in lines))


def mume_reads(source, extra=True):
    spans, roots, classes = {}, set(), []
    active = None
    for number, line in source.logical:
        if not line.strip():
            continue
        indent = len(line) - len(line.lstrip())
        while classes and indent <= classes[-1][0]:
            classes.pop()
        if active and indent <= active[0]:
            active = None
        if found := CLASS.match(line):
            classes.append((indent, found[1]))
        scope = tuple(name for _, name in classes)
        if found := FUNCTION.match(line):
            name = found[1]
            active = indent, (scope, name)
            spans[active[1]] = []
            if name in HANDLERS or (extra and name in MORE_HANDLERS):
                roots.add(active[1])
        if active:
            spans[active[1]].append((number, line))
        if "on_terminal" not in line and "terminal_output" not in line:
            continue
        for match in REGISTER.finditer(line):
            pos = source.starts[number - 1] + match.end()
            arg = line[match.end():]
            if arg.startswith("func"):
                depth = 1
                for end, char in enumerate(arg):
                    depth += (char == "(") - (char == ")")
                    if depth == 0:
                        key = (scope, pos)
                        spans[key] = [(source.line(pos), arg[:end])]
                        roots.add(key)
                        break
            else:
                target = re.match(r"Callable\s*\(\s*self\s*,\s*['\"](\w+)['\"]", source.text[pos:].lstrip())
                if not target:
                    target = re.match(r"(?:\w+\s*\.\s*)*(\w+)", re.sub(r"\.bind\s*\(", "(", arg))
                if target:
                    roots.add((scope, target[1]))
    seen, hits = set(), set()
    while roots:
        key = roots.pop()
        if key in seen:
            continue
        seen.add(key)
        for number, line in spans.get(key, []):
            for match in READS.finditer(line):
                hits.add(number + line.count("\n", 0, match.start()))
            for match in CALL.finditer(line):
                roots.add((key[0], match[1]))
    return sorted(hits)


def pattern_hits(source, patterns):
    hits = defaultdict(list)
    if not patterns:
        return hits
    plain = "\n".join(code.rstrip() for _, code, _ in source.statements if code.strip())
    shown = "\n".join(visible.rstrip() for _, _, visible in source.statements if visible.strip())
    for kind, pattern in patterns.items():
        literal = '"' in pattern.pattern or kind in LITERAL_KINDS
        if not pattern.search(shown if literal else plain):
            continue
        for number, code, visible in source.statements:
            line = visible if literal else code
            for match in pattern.finditer(line):
                if literal and kind not in LITERAL_KINDS and line[match.start()] != '"' and not code[match.start():match.end()].strip():
                    continue
                hits[kind].append(number)
    return hits


def new_reaches(current, previous):
    budget = Counter(name for _, name in previous)
    for number, name in current:
        if budget[name]:
            budget[name] -= 1
        else:
            yield number, name


def extra_reads(source):
    reads = set(mume_reads(source)) - set(mume_reads(source, extra=False))
    lines = source.code.split("\n")
    return [(number, lines[number - 1].strip()) for number in sorted(reads)]


def additional_hits(rel, source, before):
    current = {"private_reach": list(source.private())}
    if rel.startswith("src/"):
        current["mume_text"] = extra_reads(source)
    if not any(current.values()):
        return {}
    previous = Source(before())
    old = {"private_reach": list(previous.private()), "mume_text": extra_reads(previous)}
    return {kind: list(new_reaches(found, old[kind])) for kind, found in current.items()}


def architecture(root, settings):
    from text_check import Rules

    rules = Rules((root / "tests/architecture_smoke.gd").read_text())
    patterns = {kind: re.compile(value, re.M) for kind, value in (rules.kinds | settings["dynamic"]).items() if value}
    files = {}
    owners = {}
    references = defaultdict(list)
    hits = defaultdict(dict)
    extra = []
    for folder in dict.fromkeys([*rules.roots, *(folder for folder, _ in rules.families)]):
        for path in (root / folder.removeprefix("res://")).rglob("*"):
            rel = path.relative_to(root).as_posix()
            if rules.scanned(rel) and path.is_file() and not any(part.startswith(".") for part in Path(rel).parts):
                files[rel] = path
                if rel.endswith(".gd") and not rel.startswith("tests/"):
                    name = Source(path.read_text()).named
                    if name:
                        owners[name] = rel
    base = subprocess.run(["git", "rev-parse", "--verify", "origin/main"], cwd=root, capture_output=True, text=True, check=True).stdout.strip()

    def before(rel):
        done = subprocess.run(["git", "show", f"{base}:{rel}"], cwd=root, capture_output=True, text=True)
        return done.stdout if done.returncode == 0 else ""

    for rel, path in sorted(files.items()):
        source = Source(path.read_text())
        found = pattern_hits(source, {k: v for k, v in patterns.items() if rules.applies(k, rel)})
        if rel.startswith("src/") and rel.endswith(".gd"):
            found["mume_text"] = mume_reads(source, extra=False)
        if rel.endswith(".gd"):
            for kind, changes in additional_hits(rel, source, lambda rel=rel: before(rel)).items():
                extra.extend(f"{rel}:{number}: new {kind}: {name}" for number, name in changes)
            if not rel.startswith("tests/"):
                for target, name, number in source.references(owners, rel):
                    if target != rel:
                        references["res://" + rel].append(("res://" + target, name, number))
        for kind, numbers in found.items():
            if numbers:
                hits[kind]["res://" + rel] = numbers
    return {"hits": hits, "references": references, "extra": extra}


if __name__ == "__main__":
    config = json.loads(bytes.fromhex(sys.argv[2]))
    scan = architecture if "dynamic" in config else typing_report
    print(json.dumps(scan(Path(sys.argv[1]), config)))
