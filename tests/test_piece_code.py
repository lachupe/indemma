"""A changed code record of a step clears every piece kind the step keeps (bake/shared/dirty.py Dirty.kept_bytes(), ADR 0314, ADR 0324): a
primed store never hands back a piece made by old code, and an unrelated code change costs no piece. The producer is made up.

    python3 -m unittest tests.test_piece_code
"""
import importlib
import os
import shutil
import sys
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake.land.land_pieces import StepPieces  # noqa: E402
from bake.shared import surface_pieces  # noqa: E402
from bake.shared.store import Store  # noqa: E402
from tests import scratch_tree  # noqa: E402

INPUTS = {"a": 1, "b": 2, "c": 3}
SURFACE_KINDS = (surface_pieces.TILE, surface_pieces.BORDER, surface_pieces.CRAG, surface_pieces.BLADE, surface_pieces.RIVER,
                 surface_pieces.DRAIN, "water_window", "water_sheet")


class PieceCode(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.folder = scratch_tree.folder("piece_code_")
        self.addCleanup(shutil.rmtree, self.folder)
        self.names = {name: "piece_code_%s_%d" % (name, os.getpid()) for name in ("producer", "helper", "unrelated")}
        self.write("helper", "def shape(x):\n    return x * 10\n")
        self.write("unrelated", "def other(x):\n    return x\n")
        self.write("producer", "import %(helper)s as helper\nimport %(unrelated)s as unrelated\n\n\ndef make(x):\n    return b'%%d' %% helper.shape(x)\n" % self.names)
        sys.path.insert(0, self.folder)
        self.addCleanup(sys.path.remove, self.folder)
        self.addCleanup(self.forget)

    def forget(self):
        for name in self.names.values():
            sys.modules.pop(name, None)
        importlib.invalidate_caches()

    def write(self, name, text):
        with open(os.path.join(self.folder, self.names[name] + ".py"), "w") as handle:
            handle.write(text)

    def store(self, name):
        store = Store(os.path.join(self.tmp.name, name + ".sqlite"))
        self.addCleanup(store.close)
        return store

    def bake(self, store, pieces_of, kinds):
        self.forget()
        pieces = pieces_of(store)
        producer = importlib.import_module(self.names["producer"])
        made, out = 0, {}
        for kind in kinds:
            kept = pieces.kept(kind)
            for key, value in INPUTS.items():
                hasher = surface_pieces.Hasher(kind, value)
                digest = hasher.hexdigest()
                got = surface_pieces.unwrap(kept.get(key), digest)
                if got is None:
                    made += 1
                    got = producer.make(value)
                pieces.put(kind, key, surface_pieces.wrap(digest, got))
                out[kind, key] = got
        pieces.done()
        return made, out

    def check(self, pieces_of, kinds):
        primed, whole = self.store("primed"), len(kinds) * len(INPUTS)
        first, old = self.bake(primed, pieces_of, kinds)
        self.assertEqual(first, whole)
        self.assertEqual(self.bake(primed, pieces_of, kinds), (0, old))
        self.write("unrelated", "def other(x):\n    return x + 1\n")
        self.assertEqual(self.bake(primed, pieces_of, kinds), (0, old))
        self.write("helper", "def shape(x):\n    return x * 1100\n")
        made, new = self.bake(primed, pieces_of, kinds)
        self.assertEqual(made, whole)
        self.assertNotEqual(new, old)
        self.assertEqual(new, self.bake(self.store("empty"), pieces_of, kinds)[1])
        self.assertEqual(self.bake(primed, pieces_of, kinds), (0, new))

    def test_the_surface_step(self):
        self.check(surface_pieces.Pieces, SURFACE_KINDS)

    def test_a_step_of_the_land(self):
        step = "planes.land.join_sheet"
        self.check(lambda store: StepPieces(step, store), (step + ".sheet",))


if __name__ == "__main__":
    unittest.main()
