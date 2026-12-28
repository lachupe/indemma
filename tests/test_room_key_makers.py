import ast
from pathlib import Path
import re
import unittest

from bake.shared import paths


ROOT = Path(paths.ROOT)
OWNER = ROOT / "bake" / "shared" / "keys.py"
TEMPLATE = re.compile(r"\b(?:mume|mm):(?:[%{]|$)")
GDSCRIPT_OWNER = ROOT / "src" / "shared" / "map" / "room_key.gd"
GDSCRIPT_TEMPLATE = re.compile(r'"mume:(?:[%{]|"\s*\+)|\bSERVER_PREFIX\s*\+')
PREFIX_NAMES = {"SERVER_PREFIX", "LINEAGE_PREFIX"}


def handmade_keys(source):
    for node in ast.walk(ast.parse(source)):
        if isinstance(node, ast.Constant) and isinstance(node.value, str) and TEMPLATE.search(node.value):
            yield node.lineno
        elif isinstance(node, (ast.BinOp, ast.JoinedStr)):
            for child in ast.walk(node):
                if isinstance(child, ast.Name) and child.id in PREFIX_NAMES or isinstance(child, ast.Attribute) and child.attr in PREFIX_NAMES:
                    yield node.lineno
                    break


class RoomKeyMakers(unittest.TestCase):
    def test_only_the_key_owner_constructs_portable_keys(self):
        copies = []
        for folder in ("bake", "tools"):
            for path in sorted((ROOT / folder).rglob("*.py")):
                if path == OWNER:
                    continue
                lines = sorted(set(handmade_keys(path.read_text(encoding="utf-8"))))
                copies.extend(f"{path.relative_to(ROOT)}:{line}" for line in lines)
        self.assertEqual(copies, [], "Use bake.shared.keys.room_key, overlay_keys, or the resolver")

    def test_only_room_key_gd_constructs_server_keys(self):
        copies = []
        for folder in ("src", "tools"):
            for path in sorted((ROOT / folder).rglob("*.gd")):
                if path == GDSCRIPT_OWNER:
                    continue
                for number, line in enumerate(path.read_text(encoding="utf-8").splitlines(), 1):
                    if GDSCRIPT_TEMPLATE.search(line):
                        copies.append(f"{path.relative_to(ROOT)}:{number}")
        self.assertEqual(copies, [], "Use RoomKey.server or RoomKey.memory")

    def test_detects_room_key_constructors_without_flagging_complete_keys(self):
        for source in (
            '"mume:" + str(room)', 'f"mm:{room}"', '"mume:%s" % room',
            '"mm:{}".format(room)', 'keys.SERVER_PREFIX + room',
            '"house:mume:{}".format(room)',
        ):
            with self.subTest(source=source):
                self.assertEqual(list(handmade_keys(source)), [1])
        self.assertEqual(list(handmade_keys('{"mume:12": "mm:1"}')), [])
