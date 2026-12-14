"""overlay_layer: the schema number is the game's, the written text is the canonical one, the write is atomic."""
from pathlib import Path
import json
import os
import sys
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT))
from bake.inputs import overlay_layer


class OverlayLayerTest(unittest.TestCase):
    def test_layout_is_the_golden_the_gdscript_writer_is_tested_against(self):
        """ARCH.30: tests/found_tool_smoke.gd lays the same fixture out with OverlayIO.layout() and compares it to the same text."""
        fixtures = ROOT / "tests" / "fixtures"
        data = json.loads((fixtures / "layer_layout_input.txt").read_text(encoding="utf-8"))
        self.assertEqual(overlay_layer.layout(data), (fixtures / "layer_layout.txt").read_text(encoding="utf-8"))

    def test_envelope_has_every_section(self):
        data = overlay_layer.layer(["a", "b"], rooms={"1": {"x": 1}})
        self.assertEqual(data["schema"], overlay_layer.SCHEMA)
        self.assertEqual(data["world"], "mume")
        self.assertEqual(data["rooms"], {"1": {"x": 1}})
        for name in ("terrain", "regions", "areas", "spaces"):
            self.assertEqual(data[name], {})
        self.assertEqual(data["_comment"], ["a", "b"])

    def test_extra_section_and_spaces(self):
        data = overlay_layer.layer("c", spaces={"s": {}}, pandora={"p": 1})
        self.assertEqual(data["spaces"], {"s": {}})
        self.assertEqual(data["pandora"], {"p": 1})
        self.assertEqual(data["rooms"], {})

    def test_text_is_canonical(self):
        data = overlay_layer.layer("é", rooms={"b": 1, "a": 2})
        expected = json.dumps(data, ensure_ascii=False, indent=1, sort_keys=True) + "\n"
        self.assertEqual(overlay_layer.text(data), expected)
        self.assertIn("é", expected)

    def test_write_is_atomic_and_leaves_no_temporary(self):
        with tempfile.TemporaryDirectory() as folder:
            path = os.path.join(folder, "layer.json")
            overlay_layer.write_layer(path, overlay_layer.layer("one"))
            overlay_layer.write_layer(path, overlay_layer.layer("two"))
            self.assertEqual(os.listdir(folder), ["layer.json"])
            with open(path, encoding="utf-8") as handle:
                self.assertEqual(json.load(handle)["_comment"], "two")


CODE = '"""What it does."""\n\n\ndef rule(x):\n    return x + 1\n'


class InputsDigest(unittest.TestCase):
    """inputs_digest() sums each input by manifest.code_sha: a docstring-only edit leaves it, a code or data edit moves it."""
    def digest(self, root):
        return overlay_layer.inputs_digest(["rule.py", "table.json"], root=root)["digest"]

    def write(self, root, name, text):
        with open(os.path.join(root, name), "w", encoding="utf-8") as handle:
            handle.write(text)

    def test_a_docstring_edit_leaves_the_digest_and_a_code_or_data_edit_moves_it(self):
        with tempfile.TemporaryDirectory() as root:
            self.write(root, "rule.py", CODE)
            self.write(root, "table.json", '{"a": 1}\n')
            first = self.digest(root)
            self.write(root, "rule.py", CODE.replace("What it does.", "What it does, said again."))
            self.assertEqual(self.digest(root), first)
            self.write(root, "rule.py", CODE.replace("x + 1", "x + 2"))
            code_moved = self.digest(root)
            self.assertNotEqual(code_moved, first)
            self.write(root, "table.json", '{"a": 2}\n')
            self.assertNotEqual(self.digest(root), code_moved)


if __name__ == "__main__":
    unittest.main()
