"""FEAT.427 (ADR 0188): the core's Godot wrapper is mumecore_godot (native/mumecore_godot/, libmumecore_godot,
class MumeCoreGodot), so the name mumecore means the core library alone. The wrapper's old names are gone from the
code, the tools, the tests and the current docs (ratchet 0); mmapper::MumeCore, the core's own class in indemma-libs
(core/MumeCore.h), keeps its name. CHANGELOG.md, tasks and ADRs are dated records and are not read.

    python3 -m unittest tests.test_core_wrapper_names
"""
# guards: src/*.gd tools/*.py tools/*.sh tools/release/* tests/*.gd tests/*.py tests/tiers.txt native/* run*.sh docs/current/* docs/manual/* docs/specs/*
import re
import subprocess
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
# The old library, folder and entry names, and the GDScript-side class (not mmapper::MumeCore, not its header).
FORBIDDEN = re.compile(r"\bmume_core(?:_init|_node)?\b|libmume_core|(?<!mmapper::)\bMumeCore\b(?!\.h)")
SUFFIXES = (".gd", ".py", ".sh", ".cpp", ".h", ".txt", ".json", ".gdextension", ".md", ".cfg", ".tscn")
# tools/native_libs.py names the old library once, to remove it from a checkout's native/bin; the wrapper's header
# declares mmapper::MumeCore ahead.
ALLOWED = ("OLD_LIBS = ", "the core's own class, mmapper::MumeCore")


class CoreWrapperNames(unittest.TestCase):
    def test_no_old_wrapper_names(self):
        files = subprocess.run(["git", "ls-files", "src", "bake", "tools", "tests", "native", "docs/current",
                                "docs/manual", "docs/specs", "run.sh", "run_core.sh", "export_presets.cfg"],
                               cwd=ROOT, capture_output=True, text=True, check=True).stdout.split()
        found = []
        for path in files:
            if not path.endswith(SUFFIXES) or path == "tests/test_core_wrapper_names.py":
                continue
            text = (ROOT / path).read_text(encoding="utf-8", errors="replace")
            for number, line in enumerate(text.splitlines(), 1):
                if FORBIDDEN.search(line) and not any(mark in line for mark in ALLOWED):
                    found.append(f"{path}:{number}: {line.strip()[:100]}")
        self.assertEqual(found, [], "the wrapper is mumecore_godot / MumeCoreGodot now (FEAT.427)")


if __name__ == "__main__":
    unittest.main()
