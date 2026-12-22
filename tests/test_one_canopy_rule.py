"""One rule says who draws the leaves round a room up a tree (FIX.411): RoomFacts.canopy_of() (tools/found_gd/rooms/room_facts.gd).
The found export (tools/found_gd/steps/bake_answer.gd, found.json `bake.aloft`) and the client (SidePieces.drawer_of()) both read it.

The bug it removes: the export listed the tree rooms whose *space* was the world (`space_of()`), the client drew by the
*frame* (`frame_of()`), so the realised tree rooms (held by a space, drawn on the land: In a Tree-top 762) were up a tree
for the client and not for the bake, and their sides stayed client-drawn. These checks forbid a second decider:

- no GDScript line outside room_facts.gd asks whether a room is up a tree (stands_aloft()/up_a_tree()) and where it is
  drawn (space_of()/frame_of()/place_of()/MapLayout.WORLD) together;
- the bake's Godot steps never ask stands_aloft() themselves: what the bake lays is canopy_of()'s CANOPY_BAKE;
- no Python file of the bake reads the overlay's `up_a_tree` but the one tree rule, bake/room_rules/room_facts/trees.py (RoomFacts.up_a_tree's
  port, which the layout and the room rules ask through World.up_a_tree), and the overlay's schema. The surface reads only the raw reading verdict before inference; bake/side_pieces/side_canopy.py reads
  found.json `bake.aloft`; bake/ways/way_receipts.py names the field to compare the line with the tree rule's answer (`aloft`), and decides none.

    python3 -m unittest tests.test_one_canopy_rule
"""
import re
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
FIELD = "bake/inputs/tree_flag.py"
TREE_READERS = {"bake/room_rules/room_facts/trees.py", "bake/layout_py/overlay_check.py"}
RAW_VERDICT_READERS = {"bake/surface/land_heights.py", "bake/surface/land_hills.py"}
RECEIPT_LINES = {("bake/ways/way_receipts.py", "from bake.inputs.tree_flag import UP_A_TREE"), ("bake/ways/way_receipts.py", "UP_A_TREE: up_a_tree,")}
OWNER = ROOT / "tools" / "found_gd" / "rooms" / "room_facts.gd"
TREE = re.compile(r"\b(?:stands_aloft|up_a_tree)\(")
PLACE = re.compile(r"\b(?:space_of|frame_of|place_of)\(|\bMapLayout\.WORLD\b")


def code_lines(path):
    for number, line in enumerate(path.read_text(encoding="utf-8").splitlines(), 1):
        code = line.split("#", 1)[0]
        if code.strip():
            yield number, code


def gd_files(*folders):
    for folder in folders:
        yield from sorted((ROOT / folder).rglob("*.gd"))


class OneCanopyRule(unittest.TestCase):
    def test_no_second_place_test_for_a_tree_room(self):
        found = []
        for path in gd_files("src", "bake", "tools"):
            if path == OWNER:
                continue
            for number, code in code_lines(path):
                if TREE.search(code) and PLACE.search(code):
                    found.append("%s:%d" % (path.relative_to(ROOT), number))
        self.assertEqual(found, [], "a tree room's place is decided outside RoomFacts.canopy_of()")

    def test_the_bake_asks_canopy_of(self):
        found = []
        for path in gd_files("bake/steps"):
            for number, code in code_lines(path):
                if re.search(r"\bstands_aloft\(", code):
                    found.append("%s:%d" % (path.relative_to(ROOT), number))
        self.assertEqual(found, [], "the bake's steps ask RoomFacts.canopy_of(), not stands_aloft()")

    def test_tree_flag_names_a_reading_verdict(self):
        from bake.inputs.tree_flag import UP_A_TREE
        from bake.inputs.room_reading import VERDICTS
        self.assertIn(UP_A_TREE, VERDICTS)

    def test_the_bake_python_has_one_tree_rule(self):
        found = []
        for path in sorted((ROOT / "bake").rglob("*.py")):
            for number, line in enumerate(path.read_text(encoding="utf-8").splitlines(), 1):
                code = line.split("#", 1)[0]
                rel = str(path.relative_to(ROOT))
                if re.search(r"""['"](?:up_a_tree|aloft_tree)['"]""", code) and rel not in (FIELD, "bake/inputs/room_reading.py") \
                        and not (rel == "bake/inputs/hand_receipts.py" and code.strip() == '"up_a_tree")},'):
                    found.append("%s:%d" % (rel, number))
                if re.search(r"\bUP_A_TREE\b", code) and rel not in TREE_READERS and rel != FIELD:
                    if (rel, code.strip()) in RECEIPT_LINES:
                        continue
                    if rel in RAW_VERDICT_READERS and (code.strip() == "from bake.inputs.tree_flag import UP_A_TREE"
                                                      or "verdict(room, UP_A_TREE)" in code):
                        continue
                    found.append("%s:%d" % (path.relative_to(ROOT), number))
        self.assertEqual(found, [], "a bake Python file decides a tree room itself; ask trees.up_a_tree()")


if __name__ == "__main__":
    unittest.main()
