"""FIX.1229: a lambda connected to a signal inside a static func has no owner node (FIX.846 class).

The census of the lambda connects still in static funcs is the allowlist below, each held by a node whose
lifetime owns the signal source and the captured nodes (or a one-shot timer with weak references). A new
one is red, and a removal lowers the count.

    python3 -m unittest tests.test_static_lambda_connect
"""
import re
import unittest
from collections import Counter
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SRC = ROOT / "src"
SAFE = {
    "src/runtime/app/explorer_root.gd": 5,
    "src/runtime/core/later.gd": 1,
    "src/runtime/editor/props/editor_panel.gd": 1,
    "src/runtime/hud/collector_pill.gd": 1,
    "src/runtime/hud/dialog_stack.gd": 1,
    "src/runtime/hud/hud_style.gd": 3,
    "src/runtime/hud/settings_window.gd": 3,
    "src/runtime/hud/ui_scale.gd": 1,
    "src/runtime/hud/window_frame.gd": 5,
    "src/runtime/world/combat_group.gd": 1,
    "src/runtime/world/room_occupants_departure.gd": 3,
}
STATIC_FUNC = re.compile(r"^static\s+func\s")
FUNC = re.compile(r"^(?:static\s+)?func\s")
LAMBDA_VAR = re.compile(r"\b(?:var\s+)?(\w+)\s*(?::[^=\n]+)?\s*(?::=|=)(?!=)\s*func\b")
CONNECT = re.compile(r"\.connect\s*\(")


def strip_comment(line: str) -> str:
    out = []
    quote = None
    escaped = False
    for ch in line:
        if quote is not None:
            out.append(ch)
            if escaped:
                escaped = False
            elif ch == "\\":
                escaped = True
            elif ch == quote:
                quote = None
        elif ch in "\"'":
            quote = ch
            out.append(ch)
        elif ch == "#":
            break
        else:
            out.append(ch)
    return "".join(out)


def ranges(lines: list[str]) -> list[tuple[int, int]]:
    found: list[tuple[int, int]] = []
    start = 0
    indent_at = None
    for index, raw in enumerate(lines):
        stripped = raw.strip()
        if not stripped or stripped.startswith("#"):
            continue
        indent = len(raw) - len(raw.lstrip(" \t"))
        if FUNC.match(stripped):
            if indent_at is not None and indent <= indent_at:
                found.append((start, index - 1))
                indent_at = None
            if STATIC_FUNC.match(stripped):
                indent_at = indent
                start = index
        elif indent_at is not None and indent <= indent_at:
            found.append((start, index - 1))
            indent_at = None
    if indent_at is not None:
        found.append((start, len(lines) - 1))
    return found


def argument(text: str, at: int) -> str:
    count = 1
    out = []
    quote = None
    escaped = False
    while at < len(text):
        ch = text[at]
        if quote is not None:
            out.append(ch)
            if escaped:
                escaped = False
            elif ch == "\\":
                escaped = True
            elif ch == quote:
                quote = None
        elif ch in "\"'":
            quote = ch
            out.append(ch)
        elif ch in "([{":
            count += 1
            out.append(ch)
        elif ch in ")]}":
            count -= 1
            if count == 0:
                break
            out.append(ch)
        elif ch == "," and count == 1:
            break
        else:
            out.append(ch)
        at += 1
    return "".join(out).strip()


def lambda_connects(text: str) -> list[tuple[int, str]]:
    lines = text.splitlines()
    found: list[tuple[int, str]] = []
    for start, end in ranges(lines):
        lambdas = set()
        for index in range(start, end + 1):
            for match in LAMBDA_VAR.finditer(strip_comment(lines[index])):
                lambdas.add(match.group(1))
        body = ""
        starts = []
        for index in range(start, end + 1):
            starts.append((len(body), index))
            body += strip_comment(lines[index]) + "\n"
        for match in CONNECT.finditer(body):
            line = max(index for offset, index in starts if offset <= match.start()) + 1
            made = argument(body, match.end())
            lead = re.sub(r"^[\s(]+", "", made)
            first = re.match(r"(\w+)", lead)
            if re.match(r"func\b", lead) or (first is not None and first.group(1) in lambdas):
                found.append((line, made))
    return found


class StaticLambdaConnect(unittest.TestCase):
    def test_no_lambda_connect_inside_a_static_func_outside_the_census(self):
        found = Counter()
        hits: list[str] = []
        for path in sorted(SRC.rglob("*.gd")):
            rel = path.relative_to(ROOT).as_posix()
            for line, made in lambda_connects(path.read_text(encoding="utf-8")):
                found[rel] += 1
                hits.append("%s:%d: %s" % (rel, line, made.splitlines()[0]))
        self.assertEqual(dict(found), SAFE,
                         "a lambda connect inside a static func has no owner node (FIX.1229); use an owner node "
                         "connected on enter and disconnected on exit, as hand_settle.gd does; when a listed one is gone, lower its "
                         "count in SAFE:\n" + "\n".join(hits))

    def test_the_rule_sees_the_shapes_it_forbids(self):
        direct = "static func wire(node: Node) -> void:\n\tnode.pressed.connect(func() -> void: pass)\n"
        self.assertEqual([line for line, _ in lambda_connects(direct)], [2])
        multiline = "static func wire(node: Node) -> void:\n\tnode.pressed.connect(func() -> void:\n\t\tpass)\n"
        self.assertEqual([line for line, _ in lambda_connects(multiline)], [2])
        local = "static func wire(node: Node) -> void:\n\tvar made := func() -> void:\n\t\tpass\n\tnode.pressed.connect(made)\n"
        self.assertEqual([line for line, _ in lambda_connects(local)], [4])
        bound = "static func wire(node: Node) -> void:\n\tvar made: Callable\n\tmade = func() -> void: pass\n\tnode.pressed.connect(made.bind(node))\n"
        self.assertEqual([line for line, _ in lambda_connects(bound)], [4])
        green = (
            "func wire(node: Node) -> void:\n\tnode.pressed.connect(func() -> void: pass)\n"
            "static func other(node: Node) -> void:\n\tnode.pressed.connect(node.ready)\n"
            "\tvar items: Array = [1]\n\titems.sort_custom(func(a: int, b: int) -> bool: return a < b)\n"
            "\t# node.pressed.connect(func() -> void: pass)\n"
        )
        self.assertEqual(lambda_connects(green), [])


if __name__ == "__main__":
    unittest.main()
