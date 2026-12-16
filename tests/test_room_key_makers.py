import ast
from pathlib import Path
import re
import unittest

from bake.shared import paths


ROOT = Path(paths.ROOT)
OWNER = ROOT / "bake" / "shared" / "keys.py"
TEMPLATE = re.compile(r"\b(?:mume|mm):(?:[%{]|$)")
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

    def test_detects_room_key_constructors_without_flagging_complete_keys(self):
        for source in (
            '"mume:" + str(room)', 'f"mm:{room}"', '"mume:%s" % room',
            '"mm:{}".format(room)', 'keys.SERVER_PREFIX + room',
            '"house:mume:{}".format(room)',
        ):
            with self.subTest(source=source):
                self.assertEqual(list(handmade_keys(source)), [1])
        self.assertEqual(list(handmade_keys('{"mume:12": "mm:1"}')), [])
