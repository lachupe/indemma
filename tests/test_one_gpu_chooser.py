"""FIX.958: the GPU and the display of an off-screen run are chosen in tools/headless_gpu_run.sh (--gpu=auto) and
nowhere else, so a timing cannot run under Xvfb on a machine that has cage because one caller chose for itself.

    python3 -m unittest tests.test_one_gpu_chooser
"""
import re
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
OWNER = ROOT / "tools" / "headless_gpu_run.sh"
OWNER_TEST = ROOT / "tests" / "test_headless_gpu_run.py"
CHOICE = re.compile(r"(nvidia|intel|radeon)_icd\.json|10_nvidia\.json|50_mesa\.json|--display=(xvfb|cage)")


class OneGpuChooser(unittest.TestCase):
    def test_no_other_file_picks_the_gpu_or_the_display(self) -> None:
        found = []
        for folder in ("tools", "tests", "bake", "src"):
            for path in sorted((ROOT / folder).rglob("*")):
                if path == OWNER or path == Path(__file__).resolve() or path.suffix not in (".sh", ".py", ".gd"):
                    continue
                for number, line in enumerate(path.read_text(errors="replace").splitlines(), 1):
                    if path == OWNER_TEST and re.search(r'"--display=(xvfb|cage)"', line):
                        line = re.sub(r'"--display=(xvfb|cage)"', "", line)
                    if CHOICE.search(line):
                        found.append("%s:%d" % (path.relative_to(ROOT), number))
        self.assertEqual(found, [], "pass --gpu=auto to tools/headless_gpu_run.sh instead")


if __name__ == "__main__":
    unittest.main()
