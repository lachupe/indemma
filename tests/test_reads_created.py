"""A file a run writes before it reads it is its own output, not an input (bake/shared/reads.py, PERF.91 B4): reading it back is not a read."""
import importlib
import os
import sys
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)

from bake.shared import reads  # noqa: E402


class Created(unittest.TestCase):
    def test_an_output_read_back_is_no_read_and_an_input_rewritten_is(self):
        with tempfile.TemporaryDirectory() as folder:
            folder = os.path.realpath(folder)
            held = os.path.join(folder, "held.txt")
            made = os.path.join(folder, "made.txt")
            atomic = os.path.join(folder, "atomic.txt")
            with open(held, "w") as handle:
                handle.write("1")
            with reads.recording() as rec:
                with open(held) as handle:
                    handle.read()
                with open(made, "w") as handle:
                    handle.write("x")
                with open(made) as handle:
                    handle.read()
                with open(atomic + ".part", "w") as handle:
                    handle.write("y")
                os.replace(atomic + ".part", atomic)
                with open(atomic) as handle:
                    handle.read()
            names = {row[1] for row in rec.fingerprint({folder: "d"})}
        self.assertIn("d/held.txt", names)
        self.assertNotIn("d/made.txt", names)
        self.assertNotIn("d/atomic.txt", names)


if __name__ == "__main__":
    unittest.main()


class ImportListings(unittest.TestCase):
    def test_the_listing_of_a_namespace_packages_folder_is_no_read(self):
        with tempfile.TemporaryDirectory() as root:
            root = os.path.realpath(root)
            name = "nsfix_%d" % os.getpid()
            os.makedirs(os.path.join(root, name))
            with open(os.path.join(root, name, "leaf.py"), "w") as handle:
                handle.write("VALUE = 1\n")
            sys.path.insert(0, root)
            self.addCleanup(sys.path.remove, root)
            self.addCleanup(lambda: [sys.modules.pop(n) for n in list(sys.modules) if n.startswith(name)])
            importlib.import_module(name + ".leaf")
            self.assertTrue(reads.ignored(os.path.join(root, name), "l"))
            self.assertFalse(reads.ignored(os.path.join(root, name), "f"))
