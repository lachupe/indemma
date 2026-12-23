"""T10 on the bake's output (borders design §10, slice P1.1): edges.json.gz holds every side of every room as one edge with exactly one kind.
The edge step refuses a table that breaks its rules (bake/edges/checks.py problems(): one kind, one key, a way never closed, no way never open but
by hand, a way into a place drawn, a town's side closed or saying why, no archway on open floor, every side an edge); step 6e then puts the land's
answers over records of it. The verify's check `edge_table` (step 7y) asks the same function of the shipped table, whose rows leave their defaults
out, and holds the rules no step refuses: a way in whose model is off, each face's secrecy, one place's one piece. Here on made-up tables.

    python3 -m unittest tests.test_edge_kinds
"""
import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake.verification import world_rules  # noqa: E402

OPPOSITE = {"west": "east", "north": "south", "east": "west", "south": "north", "up": "down"}


def edge(kind, side="east", b="2", **more):
    row = {"key": "1:%s|%s:%s" % (side, b, OPPOSITE[side]) if b else "1:%s|" % side, "kind": kind, "a": "1", "dir_a": side, "class_pair": "land>land/level",
           "kind_by": "a rule", "closure_a": {"kind": "stone"}, "closure_b": {"kind": "stone"}}
    if b:
        row.update(b=b, dir_b=OPPOSITE[side])
    return dict(row, **more)


class EdgeKinds(unittest.TestCase):
    def faults(self, *edges, rooms=(), counts=None):
        return world_rules.edge_faults({"edges": list(edges), "counts": counts or {"all": len(edges)}}, rooms)

    def check_red(self, words, *edges, **more):
        found = self.faults(*edges, **more)
        self.assertEqual(len(found), 1, found)
        self.assertIn(words, found[0])

    def test_a_sound_table(self):
        self.assertEqual(self.faults(edge("closed"), edge("opening", "north", exit_a=True, passage="level"),
                                     edge("vertical", "up", exit_a=True, passage="vertical")), [])

    def test_one_kind_one_key_and_its_counts(self):
        self.check_red("none of the kinds", edge("ajar"))
        self.check_red("two edges with one key", edge("closed"), edge("closed"))
        self.check_red("counts of 5", edge("closed"), counts={"closed": 5})

    def test_a_way_across_is_never_closed_and_no_way_is_closed(self):
        self.check_red("a way crosses the side", edge("closed", exit_b=True))
        self.check_red("a through-way is closed", edge("closed", through=True))
        self.check_red("open with no hand layer", edge("open"))
        self.assertEqual(self.faults(edge("open", kind_by="hand: open")), [])

    def test_vertical_and_drawn(self):
        self.check_red("a way up or down is open", edge("open", "up", exit_a=True, passage="vertical"))
        self.check_red("a way into a space is open", edge("open", exit_a=True, passage="into-space"))

    def test_a_towns_side_with_no_exit_is_closed_or_says_why(self):
        bare = {"closure_a": {"kind": "none"}, "closure_b": {}, "class_pair": "city>land/level"}
        self.check_red("closed by nothing", edge("closed", **bare))
        self.assertEqual(self.faults(edge("closed", **dict(bare, closure_a={"kind": "none", "open_by": "the sea"}))), [])
        self.assertEqual(self.faults(edge("closed", **dict(bare, class_pair="land>land/level"))), [])

    def test_no_archway_stands_on_open_floor(self):
        self.check_red("an archway stands", edge("open", exit_a=True, passage="level", doorway_prop={"file": "arch"}))
        self.assertEqual(self.faults(edge("open", exit_a=True, passage="level", doorway_prop={"file": "arch", "dropped": True})), [])

    def test_every_side_of_every_room_has_an_edge(self):
        self.assertEqual(self.faults(edge("closed"), rooms=["1"]), ["1:%s: a side with no edge" % side for side in ("west", "north", "south")])

    def test_a_way_in_whose_model_is_off_is_the_rooms_own_way(self):
        off = {"portal": {"look": "none"}, "exit_a": True}
        self.assertEqual(world_rules.off_model_faults([edge("opening", passage="level", **off)]), [])
        for more in ({"kind": "drawn"}, {"way_kind": "portal"}, {"passage": "into-space"}):
            self.assertEqual(world_rules.off_model_faults([dict(edge("opening", **off), **more)]), ["1:east|2:west"], more)

    def test_each_face_of_a_door_is_a_secret_by_its_own_exit(self):
        way = edge("opening", exit_a=True, door={"face": "a"}, discovery={"secret_a": True, "secret_b": False})
        doors = {"1:east": {"secret": True}, "2:west": {"secret": False}}
        self.assertEqual(world_rules.secret_door_faults([way], doors), [])
        self.assertEqual(world_rules.secret_door_faults([way], dict(doors, **{"2:west": {"secret": True}})), ["2:west"])
        self.assertEqual(world_rules.secret_door_faults([way], dict(doors, **{"1:east": {}})), ["1:east"])

    def test_one_place_one_piece(self):
        """FEAT.224 package 3: a way up or down into a place from a room where the same place already stands a piece is that piece's door."""
        into = edge("drawn", portal={"look": "model", "space": "space:a", "face": "a"})
        up = edge("vertical", "up", b="3", passage="vertical", portal={"look": "hatch", "space": "space:a", "face": "a"})
        self.assertEqual(world_rules.second_piece_faults([into, up]), ["1:up|3:down"])
        self.assertEqual(world_rules.second_piece_faults([into, dict(up, portal=dict(up["portal"], in_piece=True))]), [])
        self.assertEqual(world_rules.second_piece_faults([into, dict(up, portal=dict(up["portal"], space="space:b"))]), [])


if __name__ == "__main__":
    unittest.main()
