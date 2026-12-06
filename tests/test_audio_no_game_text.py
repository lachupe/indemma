import re
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
AUDIO = ROOT / "src" / "runtime" / "audio"
PATTERNS = re.compile(r"\bRegEx\b|\bWordLists\b|\.match\(|\.search\(")
STRING = re.compile(r'"((?:[^"\\]|\\.)*)"')
SENTENCE = re.compile(r"[A-Za-z']+ [A-Za-z']+")


class AudioHasNoGameText(unittest.TestCase):
    def test_no_patterns_or_sentences(self) -> None:
        bad = []
        for path in sorted(AUDIO.rglob("*.gd")):
            for number, line in enumerate(path.read_text(encoding="utf-8").split("\n"), 1):
                where = f"{path.relative_to(ROOT)}:{number}"
                if PATTERNS.search(line):
                    bad.append(f"{where}: a pattern")
                for text in STRING.findall(line):
                    if SENTENCE.search(text):
                        bad.append(f"{where}: words {text!r}")
        self.assertEqual(bad, [], "sounds start from typed events, never from game text (ADR 0272 decision 3)")


if __name__ == "__main__":
    unittest.main()
