"""Every bake/ module with a `__main__` block is a script (`python3 bake/X.py`, as release.sh, land.sh and
height_quick_world.sh call manifest.py, stale.py and recipe.py): run so, it has only bake/ on its path and must put
the project there itself before its first `from bake import ...`. A guard that does so only inside `if __name__ == "__main__"`
or main() comes after the module's own imports (manifest.py `commits` failed so after 68b5f2150, and release.sh's
"commit by name" line, land.sh's stale-bake warning and height_quick_world's stamp read nothing). A module that says it
runs as `python3 -m bake.X` (side_record) is run so, from the project, instead."""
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
