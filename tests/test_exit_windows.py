"""FIX.833 hole 2, the drawn check of exit.record (docs/contracts/facts.json): no piece that closes its side stands across the window of a face
with a flagged exit (tools/place_walls_census.py exit_windows(), across_ways()), on made rooms and made pieces, then on the shipped bake
(data/world/side_pieces.bin and edges.json.gz). A bent way whose line another room's closed face holds (the header's `over_wall`, Fable's
call A) is reported, never a failure.

    python3 -m unittest tests.test_exit_windows
"""
import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, "tools"))
sys.path.insert(0, ROOT)
import place_walls_census as census  # noqa: E402

WORLD = os.path.join(ROOT, "data", "world")
FOUND = os.path.join(ROOT, "data", "overlays", "found.json")
ROLES = ["core", "hero", "cover", "small", "enclosure"]


def head(pieces, over_wall=None):
    """A side_pieces.bin header and records holding `pieces` [(x, y, d, h, closes, mesh, key)] in the world frame (one tile of 64 units)."""
    import numpy as np
    meshes = sorted({p[5] for p in pieces}) or ["thicket"]
    keys = sorted({p[6] for p in pieces})
    from bake.side_pieces_file import RECORD
    rec = np.zeros(len(pieces), RECORD)
    for i, (x, y, d, h, closes, mesh, key) in enumerate(pieces):
        rec[i]["x"], rec[i]["y"] = round(x / 64.0 * 65535), round(y / 64.0 * 65535)
        rec[i]["w"], rec[i]["h"] = round(d * 100), round(h * 100)
        rec[i]["mesh"], rec[i]["edge"] = meshes.index(mesh), keys.index(key)
        rec[i]["role"] = ROLES.index("enclosure") | (0x80 if closes else 0)
    return ({"tile": 64.0, "tiles": [[0, 0, 0, len(pieces), 0, 0]], "meshes": meshes, "edges": keys, "frames": [""],
             "roles": ROLES, "entrances": {}, "held": {}, "over_wall": over_wall or {}}, rec)


class Rule(unittest.TestCase):
    """Room h (cell 0.5, 0.5: units 0..16) with a way north to room n (cell 0.5, 1.5); the window is the middle two units (7..9)."""
    CELLS = {"h": (0.5, 0.5), "n": (0.5, 1.5)}

    def table(self, exit_a=True, kind="open"):
        return {"edges": [{"a": "h", "b": "n", "dir_a": "north", "dir_b": "south", "kind": kind, "key": "h:north|n:south", "exit_a": exit_a,
                           "exit_b": exit_a}], "frames": {}, "world": {}}

    def run_on(self, pieces, over_wall=None, **table):
        h, rec = head(pieces, over_wall)
        rows, count = census.exit_windows(self.table(**table), {}, h, rec, {k: (v[0], v[1]) for k, v in self.CELLS.items()})
        return rows, census.exit_window_failures(rows), count

    def test_a_closing_piece_across_an_exits_window_fails(self):
        rows, fails, count = self.run_on([(8.0, 16.0, 4.0, 2.0, True, "rock", "x:east|")])
        self.assertEqual(count["faces"], 2)                         # h's north and n's south
        self.assertEqual({(r["room"], r["dir"]) for r in fails}, {("h", "north"), ("n", "south")})
        self.assertEqual(fails[0]["across"], ["x:east|"])

    def test_pieces_beside_the_window_or_under_its_clear_height_pass(self):
        beside = [(x, 16.0, 3.0, 2.0, True, "rock", "h:north|n:south") for x in (1.5, 4.5, 11.5, 14.5)]
        self.assertEqual(self.run_on(beside)[1], [])
        self.assertEqual(self.run_on([(8.0, 16.0, 1.0, 0.3, False, "tuft", "h:north|n:south")])[1], [])        # under CLEAR_H: walked over

    def test_a_side_with_no_flagged_exit_is_not_asked(self):
        rows, fails, count = self.run_on([(8.0, 16.0, 4.0, 2.0, True, "rock", "h:north|n:south")], exit_a=False, kind="closed")
        self.assertEqual((rows, count.get("faces", 0)), ([], 0))

    def test_a_way_under_another_rooms_wall_is_reported_not_failed(self):
        # Fable's call A: the bent way's side lies under another room's closed face; the wall stands whole, the way is its marker
        wall = [(8.0, 16.0, 4.0, 2.0, True, "rock", "w:south|")]
        rows, fails, _ = self.run_on(wall, over_wall={"h:north|n:south": "w:south|"})
        self.assertEqual([r["held"] for r in rows], ["over_wall", "over_wall"])
        self.assertEqual(fails, [])


@unittest.skipUnless(os.path.exists(os.path.join(WORLD, "side_pieces.bin")) and os.path.exists(os.path.join(WORLD, "edges.json.gz")),
                     "no shipped side_pieces.bin / edges.json.gz")
class Shipped(unittest.TestCase):
    def test_no_closing_piece_across_a_flagged_exits_window(self):
        rows, count = census.run_exit_windows(WORLD, FOUND)
        fails = census.exit_window_failures(rows)
        self.assertGreater(count.get("faces", 0), 0)
        self.assertEqual(len(fails), 0, "%d of %d sides with a flagged exit carry a closing piece across the window (over_wall reported: %d); first: %s" % (
            len(fails), count["faces"], len(rows) - len(fails), "; ".join("%s %s %s by %s [%s]" % (r["room"], r["dir"], r["key"], ",".join(r["across"]), r["held"] or "-")
                                                                         for r in fails[:12])))


if __name__ == "__main__":
    unittest.main()
