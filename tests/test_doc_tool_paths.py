"""The skills, AGENTS.md and the manual name only tools that exist (2026-11-29: land.sh and the docs sent the coordinator to
tools/mmapper_build.sh, which was gone). A file path under tools/ or bake/ with a script or data suffix must be in the tree; a
pattern (NAME, X, *, <...>) or a branch name (no suffix) is not a path.

    python3 -m unittest tests/test_doc_tool_paths.py
"""
import glob
import os
import re
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PATH = re.compile(r"(?<![\w./<-])((?:tools|bake)/[\w/.-]*?\w\.(?:sh|py|gd|json|txt|md|gdshader))(?![\w-])")
PLACEHOLDER = re.compile(r"(?:^|[/_.-])(?:NAME|ID|X|x|FOO|SOMETHING)(?:$|[/_.-])")


def documents():
    names = ["AGENTS.md"] + sorted(glob.glob(".claude/skills/*/SKILL.md", root_dir=ROOT))
    names += sorted(glob.glob("docs/manual/**/*.md", root_dir=ROOT, recursive=True))
    return names


def missing(text):
    """The tools/ and bake/ file paths `text` names that are not in the tree (placeholders apart)."""
    out = []
    for match in PATH.finditer(text):
        path = match.group(1)
        stem = os.path.splitext(path)[0]
        if PLACEHOLDER.search(stem) or os.path.exists(os.path.join(ROOT, path)):
            continue
        out.append(path)
    return out


class DocToolPathsTest(unittest.TestCase):
    def test_every_named_tool_exists(self):
        gone = {}
        for name in documents():
            with open(os.path.join(ROOT, name), encoding="utf-8") as handle:
                for path in missing(handle.read()):
                    gone.setdefault(path, []).append(name)
        self.assertEqual(gone, {}, "tools named in the skills/AGENTS.md/manual that do not exist: fix the name or drop it")

    def test_the_pattern(self):
        self.assertEqual(missing("run tools/no_such_tool_ever.sh, then tools/land.sh"), ["tools/no_such_tool_ever.sh"])
        self.assertEqual(missing("branch tools/meshy-key-file; tools/place_by_hand/cavern-NAME.json; tools/x.py"), [])


if __name__ == "__main__":
    unittest.main()
