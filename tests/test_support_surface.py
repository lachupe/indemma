# guards: bake/side_pieces/support.py, bake/side_plan/side_stand.py, bake/side_pieces/piece_footing.py, bake/side_pieces/side_pieces.py, bake/tools/verify.py
"""One support surface (FIX.792, contract test 3 and step 5): nothing in bake/ stands a piece on a level as a free number, and the release verify
(bake/tools/verify.py) holds every bake folder to "nothing hangs". A check that FORBIDS the old way across the tree (AGENTS.md principle 2),
ratchet at 0: Stood, stand(), lifted() and high_over() laid a course at the higher room's floor NUMBER and T1 checked it against that same
number (45,000 side pieces hung in the shipped world while every land.log said "T1 failures: 0")."""
import ast
import inspect
import os
import sys
import unittest
from unittest import mock

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)

from bake.side_pieces import piece_footing
from bake.side_pieces import side_pieces
from bake.side_plan import side_stand  # noqa: E402
from bake.tools import verify  # noqa: E402

BAKE = os.path.join(ROOT, "bake")
LEVEL_NAMES = {"FLOOR", "floor", "floors", "level", "LEVEL"}


def constant_grounds():
    """(file, line) of every method `at` in bake/ whose returns are all np.full(...): a ground that answers one level wherever it is asked."""
    found = []
    for name in sorted(os.listdir(BAKE)):
        if not name.endswith(".py") or name == "support.py":
            continue
        with open(os.path.join(BAKE, name), encoding="utf-8") as handle:
            tree = ast.parse(handle.read())
        for node in ast.walk(tree):
            if isinstance(node, ast.FunctionDef) and node.name == "at":
                returns = [n.value for n in ast.walk(node) if isinstance(n, ast.Return) and n.value is not None]
                if returns and all(isinstance(r, ast.Call) and isinstance(r.func, ast.Attribute) and r.func.attr in ("full", "full_like")
                                   for r in returns):
                    found.append("%s:%d" % (name, node.lineno))
    return found


class NoLevelIsAGround(unittest.TestCase):
    def test_no_bake_ground_answers_a_constant(self):
        self.assertEqual(constant_grounds(), [])

    def test_the_old_level_paths_are_gone(self):
        for module, names in ((side_stand, ("Stood", "stand", "lifted", "high_over", "courses", "floors_of", "courses_of")),
                              (side_pieces, ("floored", "floors_of", "small_floors"))):
            for name in names:
                self.assertFalse(hasattr(module, name), "%s.%s" % (module.__name__, name))

    def test_footing_check_takes_no_level(self):
        # T1 reads the support built from the folder's files (support.of_folder()), never the level the laying chose
        params = set(inspect.signature(piece_footing.check_footing).parameters)
        self.assertFalse(params & LEVEL_NAMES, params & LEVEL_NAMES)

    def test_nothing_reads_rooms_flat(self):
        # Ground.rooms_flat flattened each room's floor under its rectangle for side_stand.stand(); nothing may read it again
        readers = []
        for name in sorted(os.listdir(BAKE)):
            if name.endswith(".py"):
                with open(os.path.join(BAKE, name), encoding="utf-8") as handle:
                    tree = ast.parse(handle.read())
                for node in ast.walk(tree):
                    if isinstance(node, ast.Attribute) and node.attr == "rooms_flat" and isinstance(node.ctx, ast.Load):
                        readers.append("%s:%d" % (name, node.lineno))
                    if isinstance(node, ast.Call) and getattr(node.func, "id", None) == "getattr" and len(node.args) > 1 \
                            and isinstance(node.args[1], ast.Constant) and node.args[1].value == "rooms_flat":
                        readers.append("%s:%d" % (name, node.lineno))
        self.assertEqual(readers, [])


class PackCheck(unittest.TestCase):
    """verify.pieces_on_support(): the release verify's rule over side_pieces.bin (tools/pieces_hang.py), on made-up answers."""

    def answer(self, air):
        air = np.asarray(air, float)
        c = {"edge": np.arange(len(air)), "x": np.zeros(len(air)), "y": np.zeros(len(air))}
        return len(air), np.nonzero(air > 0.05)[0], c, air

    def check(self, air):
        from tools import pieces_hang
        with mock.patch.object(verify.os.path, "exists", return_value=True), \
                mock.patch.object(pieces_hang, "hanging", return_value=self.answer(air)), mock.patch("builtins.print"):
            return verify.pieces_on_support("folder")

    def test_a_hanging_piece_fails_the_verify(self):
        row = self.check([0.0, 0.02, 3.5])
        self.assertFalse(row["ok"])
        self.assertEqual(row["count"], 1)

    def test_pieces_on_their_support_pass(self):
        row = self.check([0.0, 0.02, -0.3])
        self.assertTrue(row["ok"])
        self.assertEqual(row["count"], 0)

    def test_a_folder_without_side_pieces_is_noted_not_failed(self):
        with mock.patch("builtins.print"):
            row = verify.pieces_on_support(os.path.join(ROOT, "no-such-folder"))
        self.assertTrue(row["ok"])
        self.assertIsNone(row["count"])


if __name__ == "__main__":
    unittest.main()
