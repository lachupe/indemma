import re
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
OWNER = ROOT / "bake" / "layout_py" / "rule_settings.py"
DIRECT = re.compile(r"\blayout\.settings\b|getattr\(\s*[\w.]*layout\s*,\s*[\"']settings[\"']")


class LayoutSettingsOneReader(unittest.TestCase):
    def test_settings_read_through_rule_settings_of(self) -> None:
        bad = []
        for path in sorted((ROOT / "bake").rglob("*.py")):
            if path == OWNER:
                continue
            for number, line in enumerate(path.read_text(encoding="utf-8").split("\n"), 1):
                if DIRECT.search(line):
                    bad.append(f"{path.relative_to(ROOT)}:{number}")
        self.assertEqual(bad, [], "read the layout's rule settings with rule_settings.of(layout), which fills them from the catalogue")


if __name__ == "__main__":
    unittest.main()
