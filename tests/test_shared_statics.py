"""Each static var tests/shared_runner.gd puts back between tests (its STATICS) is one its script still declares
(FEAT.181): SpaceRulesLoad.cache_dir moved out of space_rules.gd and the runner went on naming the old file, so it put
back nothing, silently."""
import re
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent


class SharedRunnerStatics(unittest.TestCase):
    def test_every_static_named_is_declared(self):
        text = (ROOT / "tests/shared_runner.gd").read_text(encoding="utf-8")
        block = re.search(r"const STATICS: Dictionary = \{(.*?)\n\}", text, re.S)
        self.assertIsNotNone(block, "STATICS not found in tests/shared_runner.gd")
        entries = re.findall(r'"res://([^"]+)":\s*\[([^\]]*)\]', block.group(1))
        self.assertTrue(entries)
        missing = []
        for path, names in entries:
            source = ROOT / path
            if not source.is_file():
                missing.append(f"{path}: no such script")
                continue
            declared = set(re.findall(r"^static var (\w+)", source.read_text(encoding="utf-8"), re.M))
            for name in re.findall(r'"(\w+)"', names):
                if name not in declared:
                    missing.append(f"{path}: no static var {name}")
        self.assertEqual(missing, [])

    def test_every_way_rules_static_is_put_back(self):
        script = "tools/found_gd/ways/way_rules.gd"
        text = (ROOT / "tests/shared_runner.gd").read_text(encoding="utf-8")
        entry = re.search(rf'"res://{re.escape(script)}":\s*\[([^\]]*)\]', text)
        listed = set(re.findall(r'"(\w+)"', entry.group(1))) if entry else set()
        source = (ROOT / script).read_text(encoding="utf-8")
        declared = set(re.findall(r"^(?:@\w+\s+)*static var (\w+)", source, re.M))
        self.assertTrue(declared)
        self.assertEqual(sorted(declared - listed), [], f"static vars of {script} missing from STATICS")


if __name__ == "__main__":
    unittest.main()
