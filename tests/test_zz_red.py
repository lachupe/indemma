import sys
import unittest

from tests import zz_proof


class Proof(unittest.TestCase):
    def test_proof(self):
        sys.stdout.reconfigure(line_buffering=True)
        print("== new tests with the mouths off", flush=True)
        from bake.cave_shell import rooms as R
        from tests import test_cave_hill
        keep = R.natural_mouth
        R.natural_mouth = lambda *a: False
        try:
            unittest.TextTestRunner(stream=sys.stdout, verbosity=2, descriptions=False).run(unittest.defaultTestLoader.loadTestsFromTestCase(test_cave_hill.NaturalMouth))
        finally:
            R.natural_mouth = keep
        print("== identity against the base code", flush=True)
        zz_proof.identity()
