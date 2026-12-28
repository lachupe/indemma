"""FIX.833 hole 2c, the drawn check of exit.record (docs/contracts/facts.json): no piece stands in a corridor the side stage wrote beside
side_pieces.bin (side_ways.json.gz `ways`: side_pieces.exit_way()'s rectangle and the keys T3 lets stand in it), asked with T3's own test
(bake/tools/place_walls_census.py exit_windows(), across_ways(), way_hits()), on made pieces, then on the shipped bake (data/world/side_pieces.bin
and edges.json.gz). Every side with a flagged exit is counted by what the file holds for it: a corridor, a way drawn as another room's face's
marker (`over_wall`, Fable's call A, reported) or none (a failure).

    python3 -m unittest tests.test_exit_windows
"""
# reads: world
import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake.tools import place_walls_census as census  # noqa: E402
from tests.old_bake_support import needs_bake  # noqa: E402

WORLD = os.path.join(ROOT, "data", "world")
FOUND = os.path.join(ROOT, "data", "overlays", "found.json")
ROLES = ["core", "hero", "cover", "small", "enclosure", "kit_door"]
WAY = ["h:north|n:south", 0, 0, 0, 8.0, 16.0, 0.0, 1.0, 1.3, 4.0, 0.4]       # the corridor of h's way north: across the line y = 16 at x = 8, 2.6 wide


def head(pieces, over_wall=None):
    """A side_pieces.bin header and records holding `pieces` [(x, y, d, h, role, mesh, key)] in the world frame (one tile of 64 units)."""
    import numpy as np
    meshes = sorted({p[5] for p in pieces}) or ["thicket"]
    keys = sorted({p[6] for p in pieces})
    from bake.side_pieces.side_pieces_file import RECORD
    rec = np.zeros(len(pieces), RECORD)
    for i, (x, y, d, h, role, mesh, key) in enumerate(pieces):
        rec[i]["x"], rec[i]["y"] = round(x / 64.0 * 65535), round(y / 64.0 * 65535)
        rec[i]["w"], rec[i]["h"] = round(d * 100), round(h * 100)
        rec[i]["mesh"], rec[i]["edge"] = meshes.index(mesh), keys.index(key)
        rec[i]["role"] = ROLES.index(role) | 0x80
    return ({"tile": 64.0, "tiles": [[0, 0, 0, len(pieces), 0, 0]], "meshes": meshes, "edges": keys, "frames": [""], "roles": ROLES,
             "entrances": {}, "held": {}, "over_wall": over_wall or {}}, rec)


def ways_file(ways):
    """The corridors file beside it (bake/side_pieces/side_frames.py ways_doc()): `ways` rows as the stage writes them ([key, frame, storey, deck] +
    side_pieces.way_row(): cx, cy, ax, ay, hw, hl, h, lets)."""
    return {"frames": [""], "ways": [list(w) for w in ways], "decks": {}}


class Rule(unittest.TestCase):
    """Room h (cell 0.5, 0.5: units 0..16) with a way north to room n (cell 0.5, 1.5)."""
    CELLS = {"h": (0.5, 0.5), "n": (0.5, 1.5)}

    def table(self, exit_a=True, kind="open"):
        return {"edges": [{"a": "h", "b": "n", "dir_a": "north", "dir_b": "south", "kind": kind, "key": "h:north|n:south", "exit_a": exit_a,
                           "exit_b": exit_a}], "frames": {}, "world": {}}

    def run_on(self, pieces, ways=(WAY + [[]],), over_wall=None, **table):
        h, rec = head(pieces, over_wall)
        rows, count = census.exit_windows(self.table(**table), {}, h, rec, self.CELLS, ways_file(ways))
        return rows, census.exit_window_failures(rows), count

    def test_a_piece_in_a_corridor_the_stage_wrote_fails(self):
        rows, fails, count = self.run_on([(8.0, 16.0, 4.0, 2.0, "enclosure", "rock", "x:east|")])
        self.assertEqual((count["faces"], count["windowed"]), (2, 2))         # h's north and n's south, one corridor
        self.assertEqual([(r["room"], r["dir"], r["across"]) for r in fails], [("h", "north", ["x:east|"])])

    def test_pieces_beside_it_under_its_clear_height_or_the_ways_own_pass(self):
        beside = [(x, 16.0, 3.0, 2.0, "enclosure", "rock", "h:north|n:south") for x in (1.5, 4.5, 11.5, 14.5)]
        self.assertEqual(self.run_on(beside)[1], [])
        self.assertEqual(self.run_on([(8.0, 16.0, 1.0, 0.3, "small", "tuft", "x:east|")])[1], [])          # under the clear height: walked over
        self.assertEqual(self.run_on([(8.0, 16.0, 2.0, 2.5, "kit_door", "kit:x/door", "h:north|n:south")])[1], [])      # its own doorway

    def test_a_key_the_stage_lets_stand_passes_and_only_in_its_way(self):
        lintel = [(8.0, 16.0, 4.0, 2.0, "enclosure", "rock", "x:east|")]
        self.assertEqual(self.run_on(lintel, ways=(WAY + [["x:east|"]],))[1], [])
        other = ["o:north|", 0, 0, 0, 8.0, 16.5, 0.0, 1.0, 1.3, 4.0, 0.4, []]       # another way over the same spot lets nothing stand
        self.assertEqual(len(self.run_on(lintel, ways=(WAY + [["x:east|"]], other))[1]), 1)

    def test_a_flagged_side_with_no_corridor_fails_one_under_a_wall_is_reported(self):
        rows, fails, count = self.run_on([(8.0, 16.0, 4.0, 2.0, "enclosure", "rock", "w:south|")], ways=())
        self.assertEqual((len(fails), count["no_window"]), (2, 2))          # FIX.833 acceptance 3: no silent hole
        rows, fails, count = self.run_on([(8.0, 16.0, 4.0, 2.0, "enclosure", "rock", "w:south|")], ways=(), over_wall={"h:north|n:south": "w:south|"})
        self.assertEqual(({r["class"] for r in rows}, fails, count["over_wall"]), ({"over_wall"}, [], 2))

    def test_a_side_with_no_flagged_exit_is_not_counted(self):
        rows, fails, count = self.run_on([], ways=(), exit_a=False, kind="closed")
        self.assertEqual((rows, count.get("faces", 0)), ([], 0))


class StageFile(unittest.TestCase):
    """FIX.833 acceptance 3 at the writer (bake/side_pieces/side_frames.py ways_doc()): every corridor T3 held is in the file, a frame that lays nothing
    included (its ways' corridors, no piece in them), and a yard's face onto a house drawn inside its cell (side_portals.split()'s `through`)
    carries the house's face's corridor, which the census then counts as its window."""

    def test_a_frame_laying_nothing_and_a_yards_face_keep_their_corridors(self):
        from bake.side_pieces import side_frames as sf
        row = [8.0, 16.0, 0.0, 1.0, 1.3, 4.0, 0.4, []]
        land = {"pieces": {"x:east|": [object()]}, "way_checks": {"n:south|": row}, "way_through": {"h:north|": "n:south|"}}
        tree = {"pieces": {}, "way_checks": {"t:west|u:east": row}}
        doc = sf.ways_doc(land, [{"frame": "space:tree", "storey": 1, "deck": 0, "result": tree}])
        self.assertEqual(doc["frames"], ["", "space:tree"])
        self.assertEqual(sorted((w[0], doc["frames"][w[1]]) for w in doc["ways"]), [("h:north|", ""), ("n:south|", ""), ("t:west|u:east", "space:tree")])
        table = {"edges": [{"a": "h", "b": "n", "dir_a": "north", "dir_b": "south", "kind": "drawn", "key": "h:north|n:south", "exit_a": True,
                            "exit_b": True}], "frames": {}, "world": {}}
        h, rec = head([])
        rows, count = census.exit_windows(table, {}, h, rec, Rule.CELLS, doc)
        self.assertEqual((count["windowed"], count.get("no_window", 0), census.exit_window_failures(rows)), (2, 0, []))


@unittest.skipUnless(os.path.exists(os.path.join(WORLD, "side_pieces.bin")) and os.path.exists(os.path.join(WORLD, "edges.json.gz")),
                     "no shipped side_pieces.bin / edges.json.gz")
class Shipped(unittest.TestCase):
    @needs_bake
    def test_no_piece_in_a_corridor_the_stage_wrote(self):
        from bake.side_pieces import side_frames as sf
        if (census.read_ways(WORLD) or {}).get("version", 1) < sf.WAYS_VERSION:
            self.skipTest("the world was baked before side_ways.json.gz version %d (FIX.833 d: every flagged way's corridor; NEEDS BAKE)" % sf.WAYS_VERSION)
        rows, count = census.run_exit_windows(WORLD, FOUND)
        fails = census.exit_window_failures(rows)
        self.assertGreater(count.get("ways", 0), 0)
        self.assertEqual(len(fails), 0, "%d of %d corridors carry a piece T3 does not let stand, or a flagged exit has none; first: %s" % (
            len(fails), count["ways"], "; ".join("%s %s %s by %s [%s]" % (r["room"], r["dir"], r["key"], ",".join(r["across"]), r["held"] or "-") for r in fails[:12])))


if __name__ == "__main__":
    unittest.main()
