"""Check imports for every top-level bake module with a `__main__` block.

Modules that document `python3 -m bake.X` use the project root on their import path.
Direct scripts (`python3 bake/X.py`) use only bake/ on their import path before their first import.
"""
import glob
import os
import subprocess
import sys
import tempfile
import unittest

HERE = os.path.dirname(os.path.abspath(__file__))
BAKE = os.path.normpath(os.path.join(HERE, "..", "bake"))
PROJECT = os.path.dirname(BAKE)


def scripts():
    """[(name, as_module)]: every bake module with a __main__ block, and whether it says it runs as `-m bake.X`."""
    out = []
    for path in sorted(glob.glob(os.path.join(BAKE, "*.py"))):
        name = os.path.basename(path)[:-3]
        with open(path, encoding="utf-8") as handle:
            text = handle.read()
        if '\nif __name__ == "__main__"' in text:
            out.append((name, "-m bake.%s" % name in text))
    return out


class BakeScripts(unittest.TestCase):
    def test_every_script_imports_as_a_script(self):
        names = scripts()
        self.assertTrue(names)
        failed = []
        with tempfile.TemporaryDirectory() as cwd:
            for name, as_module in names:
                if as_module:      # `python3 -m bake.X` from the project: the project is the path
                    code, where = "import sys; sys.path[0] = %r; import bake.%s" % (PROJECT, name), PROJECT
                else:              # `python3 bake/X.py`: only bake/ is the path
                    code, where = "import sys; sys.path[0] = %r; import %s" % (BAKE, name), cwd
                run = subprocess.run([sys.executable, "-c", code], cwd=where, capture_output=True, text=True, timeout=120)
                if run.returncode:
                    failed.append("%s: %s" % (name, (run.stderr.strip().splitlines() or ["exit %d" % run.returncode])[-1]))
        self.assertEqual(failed, [], "bake scripts that fail as `python3 bake/X.py`")


if __name__ == "__main__":
    unittest.main()
