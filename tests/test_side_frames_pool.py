"""bake/side_pieces/side_frames.py renumber_looks(): a storey laid in a pool worker numbers its kit looks in its own list; the parent moves them into the
process's list in the storey's order of first use, as laying one storey after another would, and leaves other pieces' colours alone."""
import os
import sys
import unittest
from unittest import mock

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

from bake.shared import piece_runner  # noqa: E402
from bake.side_pieces import side_frames as sf, side_kits as sk  # noqa: E402


class P:
    def __init__(self, mesh, tint):
        self.mesh, self.tint = mesh, tint


class RenumberLooks(unittest.TestCase):
    def setUp(self):
        self.saved = list(sk.LOOKS)
        sk.LOOKS[:] = []
        self.a = sk.look_of(["stone", 0.5, "", [1.0, 1.0, 1.0]])

    def tearDown(self):
        sk.LOOKS[:] = self.saved

    def test_the_world_s_storeys_have_a_pool_name_of_their_own(self):
        asked = []

        def ran(_fn, jobs, _workers, step):
            asked.append(step)
            return [(None, {}, {}, {}, {}) for _job in jobs]
        with mock.patch.object(piece_runner, "map_ordered", ran), mock.patch.object(sf, "renumber_looks", return_value=None):
            for frame in ("", "space:cave"):
                sf.lay_storeys({"city_rooms": frozenset()}, {}, [(frame, 0, 0, ["1"]), (frame, 1, 0, ["2"])])
        self.assertEqual(asked, ["world_storeys", "frame_storeys"])

    def test_kit_pieces_move_into_the_process_list(self):
        own = [["moss", 0.2, "", [1.0, 1.0, 1.0]], ["stone", 0.5, "", [1.0, 1.0, 1.0]]]      # the worker's list: moss first, then stone
        shared = P("kit:cavekit/wall", (0 << 8) | 3)
        result = {"pieces": {"k1": [shared, P("kit:cavekit/wall:m", (1 << 8) | 2)], "k2": [P("boulder", 0x6b5a45)]}, "held": {"k3": [shared]}}
        sf.renumber_looks(result, own)
        moss = sk.LOOKS.index(own[0])
        self.assertEqual(moss, 1)                              # new to the process: appended after its looks
        self.assertEqual(shared.tint, (moss << 8) | 3)         # a piece held twice is moved once
        self.assertEqual(result["pieces"]["k1"][1].tint, (self.a << 8) | 2)
        self.assertEqual(result["pieces"]["k2"][0].tint, 0x6b5a45)      # not a kit piece: its rgb

    def test_stored_kit_list_moves_the_same_pieces(self):
        own = [["moss", 0.2, "", [1.0, 1.0, 1.0]], ["stone", 0.5, "", [1.0, 1.0, 1.0]]]
        def result():
            shared = P("kit:cavekit/wall", (0 << 8) | 3)
            return {"pieces": {"k1": [shared, P("kit:cavekit/wall:m", (1 << 8) | 2)], "k2": [P("boulder", 0x6b5a45)]}, "held": {"k3": [shared]}}
        walked, listed = result(), result()
        kits = sf.kit_pieces(listed)
        self.assertEqual(len(kits), 2)
        sf.renumber_looks(walked, own)
        sf.renumber_looks(listed, own, kits)
        tints = lambda r: [p.tint for ps in r["pieces"].values() for p in ps]
        self.assertEqual(tints(walked), tints(listed))


if __name__ == "__main__":
    unittest.main()
