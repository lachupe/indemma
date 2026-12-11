import ast
import gzip
import json
import unittest
from pathlib import Path
from tempfile import TemporaryDirectory

from bake.shared.gzip_io import gzip_writer


ROOT = Path(__file__).resolve().parents[1]
OWNER = ROOT / "bake/shared/gzip_io.py"
GZIP_FUNCTIONS = {"open", "GzipFile", "compress"}


def gzip_calls(tree):
    modules = set()
    aliases = {}
    nodes = list(ast.walk(tree))
    for node in nodes:
        if isinstance(node, ast.Import):
            modules.update(name.asname or name.name for name in node.names if name.name == "gzip")
        if isinstance(node, ast.ImportFrom) and node.module == "gzip":
            aliases.update((name.asname or name.name, name.name) for name in node.names if name.name in GZIP_FUNCTIONS)

    def function(node):
        if isinstance(node, ast.Attribute) and isinstance(node.value, ast.Name) and node.value.id in modules:
            return node.attr if node.attr in GZIP_FUNCTIONS else None
        if isinstance(node, ast.Name):
            return aliases.get(node.id)
        if isinstance(node, ast.IfExp):
            return function(node.body) or function(node.orelse)

    for node in nodes:
        if isinstance(node, ast.Assign) and (name := function(node.value)):
            aliases.update((target.id, name) for target in node.targets if isinstance(target, ast.Name))

    for node in nodes:
        if isinstance(node, ast.Call) and (name := function(node.func)):
            yield node, name


def writes_gzip(call, name):
    if name == "compress":
        return True
    mode = call.args[1] if len(call.args) > 1 else next(
        (keyword.value for keyword in call.keywords if keyword.arg == "mode"), None
    )
    if mode is None:
        return name == "GzipFile" or any(keyword.arg is None for keyword in call.keywords)
    return not isinstance(mode, ast.Constant) or mode.value not in ("r", "rb", "rt")


class WorldGzip(unittest.TestCase):
    def test_same_document_has_identical_gzip_bytes(self):
        document = {"name": "Dúnadan", "rooms": [3, 5]}
        payload = json.dumps(document, ensure_ascii=False).encode("utf-8")
        with TemporaryDirectory() as folder:
            first = Path(folder) / "first.json.gz"
            second = Path(folder) / "second.json.gz"
            with gzip_writer(first, "wt") as handle:
                json.dump(document, handle, ensure_ascii=False)
            with gzip_writer(second) as handle:
                handle.write(payload)
            packed = first.read_bytes()
            self.assertEqual(packed, second.read_bytes())
        self.assertEqual(packed[4:8], bytes(4))
        self.assertEqual(packed[3] & 8, 0)
        self.assertEqual(gzip.decompress(packed), payload)

    def test_python_gzip_writes_go_through_the_shared_writer(self):
        bypasses = []
        for folder in ("bake", "tools"):
            for path in sorted((ROOT / folder).rglob("*.py")):
                if path == OWNER:
                    continue
                tree = ast.parse(path.read_bytes(), filename=str(path.relative_to(ROOT)))
                bypasses.extend(
                    f"{path.relative_to(ROOT)}:{call.lineno} writes with gzip.{name}"
                    for call, name in gzip_calls(tree)
                    if writes_gzip(call, name)
                )
        self.assertEqual(bypasses, [], "Use bake.shared.gzip_io.gzip_writer")


if __name__ == "__main__":
    unittest.main()
