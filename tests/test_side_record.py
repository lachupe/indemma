"""The side record (BAKE.5 part 6, bake/side_plan/side_record.py): data/vocab/sides.json is what the module writes, no side-index table
is left in src/ outside src/shared/map/height_story.gd, and the shipped world's side letters, faces and sides agree (check 6).

    python3 -m unittest tests.test_side_record
"""
# reads: world
import json
import os
import re
import sys
import unittest

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
sys.path.insert(0, ROOT)
from bake.planes import face_kinds
from bake.side_plan import side_record  # noqa: E402


class Tables(unittest.TestCase):
    def test_file_is_the_tables(self):
        with open(side_record.SIDES_PATH, encoding="utf-8") as handle:
            self.assertEqual(json.load(handle), side_record.document())

    def test_tables_are_well_formed(self):
        self.assertEqual(sorted(side_record.SIDE_ORDER), sorted("nesw"))
        self.assertEqual(side_record.SIDE_ORDER, "nesw")
        for side, back in side_record.OPPOSITE.items():
            self.assertEqual(side_record.OPPOSITE[back], side)
            self.assertNotEqual(side, back)
        self.assertEqual(len(set(side_record.FAMILY_LETTER.values())), len(side_record.FAMILY_LETTER))

    def test_face_kinds_holds_them(self):
        self.assertIs(face_kinds.FAMILY_LETTER, side_record.FAMILY_LETTER)
        self.assertEqual(face_kinds.faces_word({"w": ("sandstone", 0), "n": ("bank", 2)}), "nB2wS0")


class ExitsRule(unittest.TestCase):
    """The exits rule on made-up rows (S3 step 1): a side with a walked exit is never closed, a climb exit gives the climb letter, no
    exit leaves the land's letter."""

    def test_walked_exit_is_never_closed(self):
        for flags in ([], ["ROAD"], ["DOOR"], ["FLOW"], ["RANDOM"]):
            row = {"sides": "CCCC"}
            side_record.apply_exits(row, [("north", ["7"], flags)])
            self.assertNotEqual(side_record.letter(row, "n"), side_record.CLIFF_LETTER)
            self.assertNotEqual(side_record.letter(row, "n"), side_record.CLIMB_LETTER)
            self.assertEqual(row["sides"][1:], "CCC")

    def test_a_walked_exit_keeps_an_open_letter(self):
        row = {"sides": "FSTS"}
        side_record.apply_exits(row, [("north", ["7"], []), ("east", ["8"], []), ("south", ["9"], [])])
        self.assertEqual(row["sides"], "FSTS")

    def test_climb_exit_gives_the_climb_letter(self):
        for start in ("CCCC", "FFFF", "STSF"):
            row = {"sides": start}
            side_record.apply_exits(row, [("east", ["7"], ["CLIMB"])])
            self.assertEqual(side_record.letter(row, "e"), side_record.CLIMB_LETTER)
            self.assertEqual(row["sides"][0] + row["sides"][2:], start[0] + start[2:])

    def test_a_walk_and_a_climb_on_one_side_is_a_walk(self):
        row = {"sides": "CFFF"}
        side_record.apply_exits(row, [("north", ["7"], ["CLIMB"]), ("north", ["8"], [])])
        self.assertNotIn(row["sides"][0], (side_record.CLIFF_LETTER, side_record.CLIMB_LETTER))

    def test_no_exit_leaves_the_letters(self):
        for start in ("CCCC", "FSTC", "LFFS"):
            row = {"sides": start}
            side_record.apply_exits(row, [])
            self.assertEqual(row["sides"], start)

    def test_not_an_exit(self):
        """No target and NO_EXIT are no exit, a vertical way is none of the four sides."""
        for exits in ([("north", [], ["UNMAPPED"])], [("north", ["7"], ["NO_EXIT"])],
                      [("up", ["7"], [])], [("south", ["7"], [])]):
            row = {"sides": "CCCC"}
            side_record.apply_exits(row, exits)
            self.assertEqual(row["sides"][0], "C", exits)

    def test_a_no_match_exit_is_an_exit(self):
        """FIX.925: NO_MATCH (MUME's exits line leaves the way out) is a walked exit, as the client draws it."""
        row = {"sides": "CCCC"}
        side_record.apply_exits(row, [("north", ["7"], ["NO_MATCH"])])
        self.assertEqual(row["sides"][0], side_record.OPEN_FROM_CLOSED)

    def test_a_hidden_door_is_no_exit(self):
        row = {"sides": "CCCC"}
        side_record.apply_exits(row, [("east", ["7"], ["EXIT", "DOOR"], ["HIDDEN"])])
        self.assertEqual(row["sides"], "CCCC")

    def test_a_door_into_an_enclosed_room_is_no_exit(self):
        for terrain in sorted(side_record.ENCLOSED):
            row = {"sides": "CCCC"}
            side_record.apply_exits(row, [("east", ["7"], ["EXIT", "DOOR"], [])], terrain_of={"7": terrain})
            self.assertEqual(row["sides"], "CCCC", terrain)

    def test_an_open_door_into_open_land_is_a_walk(self):
        row = {"sides": "CCCC"}
        side_record.apply_exits(row, [("east", ["7"], ["EXIT", "DOOR"], ["NO_BLOCK"])], terrain_of={"7": "FIELD"})
        self.assertEqual(side_record.letter(row, "e"), side_record.OPEN_FROM_CLOSED)

    def test_a_plain_exit_into_an_enclosed_room_is_a_walk(self):
        row = {"sides": "CCCC"}
        side_record.apply_exits(row, [("east", ["7"], ["EXIT"], [])], terrain_of={"7": sorted(side_record.ENCLOSED)[0]})
        self.assertEqual(side_record.letter(row, "e"), side_record.OPEN_FROM_CLOSED)

    def test_a_hidden_door_beside_a_walk_leaves_the_walk(self):
        row = {"sides": "CCCC"}
        side_record.apply_exits(row, [("north", ["7"], ["DOOR"], ["HIDDEN"]), ("north", ["8"], [], [])])
        self.assertEqual(side_record.letter(row, "n"), side_record.OPEN_FROM_CLOSED)

    def test_road_and_flow_open_to_a_slope(self):
        for flags in (["ROAD"], ["FLOW"], ["EXIT", "FLOW", "ROAD"]):
            row = {"sides": "CCCC", "floor": 1.0}
            side_record.apply_exits(row, [("north", ["7"], flags, [])], floors={"7": 1.0 + side_record.STEEP_MIN / 2})
            self.assertEqual(side_record.letter(row, "n"), side_record.OPEN_EASY, flags)
            self.assertEqual(row["sides"][1:], "CCC")

    def test_road_with_a_steep_gap_is_steep(self):
        for gap in (side_record.STEEP_MIN + 0.1, -side_record.STEEP_MIN - 0.1):
            row = {"sides": "CCCC", "floor": 1.0}
            side_record.apply_exits(row, [("north", ["7"], ["ROAD"], [])], floors={"7": 1.0 + gap})
            self.assertEqual(side_record.letter(row, "n"), side_record.OPEN_FROM_CLOSED)

    def test_road_with_no_known_floor_is_a_slope(self):
        row = {"sides": "CCCC"}
        side_record.apply_exits(row, [("north", ["7"], ["ROAD"], [])])
        self.assertEqual(side_record.letter(row, "n"), side_record.OPEN_EASY)

    def test_a_road_beside_a_plain_walk_is_a_walk(self):
        row = {"sides": "CCCC", "floor": 1.0}
        side_record.apply_exits(row, [("north", ["7"], ["ROAD"], []), ("north", ["8"], [], [])], floors={"7": 1.0, "8": 1.0})
        self.assertEqual(side_record.letter(row, "n"), side_record.OPEN_FROM_CLOSED)

    def test_road_keeps_an_open_letter(self):
        row = {"sides": "FSTS", "floor": 1.0}
        side_record.apply_exits(row, [("north", ["7"], ["ROAD"], []), ("east", ["7"], ["FLOW"], []), ("south", ["7"], ["ROAD"], [])],
                                floors={"7": 1.0})
        self.assertEqual(row["sides"], "FSTS")

    def test_the_letters_are_distinct_and_in_the_file(self):
        self.assertNotEqual(side_record.CLIMB_LETTER, side_record.CLIFF_LETTER)
        self.assertNotIn(side_record.OPEN_FROM_CLOSED, (side_record.CLIFF_LETTER, side_record.CLIMB_LETTER))
        with open(side_record.SIDES_PATH, encoding="utf-8") as handle:
            doc = json.load(handle)
        self.assertEqual((doc["cliff_letter"], doc["climb_letter"]), (side_record.CLIFF_LETTER, side_record.CLIMB_LETTER))


class NoIndexTable(unittest.TestCase):
    PATTERNS = (r'\[\s*"w"\s*,\s*"n"\s*,\s*"e"\s*,\s*"s"\s*\]', r'\[\s*"n"\s*,\s*"e"\s*,\s*"s"\s*,\s*"w"\s*\]',
                r'\[\s*3\s*,\s*0\s*,\s*1\s*,\s*2\s*\]', r'"wnes"', r'"nesw"')

    def test_only_height_story_holds_a_side_index(self):
        found = []
        for base, _, names in os.walk(os.path.join(ROOT, "src")):
            for name in names:
                path = os.path.join(base, name)
                if not name.endswith(".gd") or path.endswith(os.path.join("map", "height_story.gd")):
                    continue
                with open(path, encoding="utf-8") as handle:
                    text = handle.read()
                for pattern in self.PATTERNS:
                    if re.search(pattern, text):
                        found.append(os.path.relpath(path, ROOT) + " " + pattern)
        self.assertEqual(found, [], "a side-index table outside HeightStory: use HeightStory.side()/letter_of()")


class OneWriter(unittest.TestCase):
    """side_record.set_letter is the one writer of a heights.json room's `sides`. Each case below is a former hand-made splice; the
    old text is kept here as `old_*` so the new call is held to the exact string it made."""

    @staticmethod
    def old_planes_faces(sides, changes):
        letters = list(sides)
        for l, ch in changes:
            letters["nesw".index(l)] = ch
        return "".join(letters)

    @staticmethod
    def old_water_verdict(room, closed):
        letters = list(room.get("sides") or "FFFF")
        for side in closed:
            letters[("north", "east", "south", "west").index(side)] = "C"
        return "".join(letters)

    def test_planes_faces(self):
        for start, changes in (("FFFF", [("n", "C"), ("w", "T")]), ("SFSC", [("e", "S"), ("e", "F"), ("s", "T")]), ("CCCC", [("n", "F")])):
            row = {"sides": start}
            for l, ch in changes:
                side_record.set_letter(row, l, ch)
            self.assertEqual(row["sides"], self.old_planes_faces(start, changes))
            self.assertEqual(side_record.letter(row, "n"), row["sides"][0])

    def test_water_verdict_default(self):
        for room in ({}, {"sides": ""}, {"sides": None}, {"sides": "FSFT"}):
            for closed in (("north",), ("east", "west"), ("south", "north", "east", "west")):
                want = self.old_water_verdict(room, closed)
                got = dict(room)
                for side in closed:
                    side_record.set_letter(got, side[0], side_record.CLIFF_LETTER, default="FFFF")
                self.assertEqual(got["sides"], want)

    def test_massifs_and_word_cliffs(self):
        opposite = side_record.OPPOSITE
        for start in ("FFFF", "SFTS"):
            row = {"sides": start}
            old = list(start)
            for L in "nw":
                old["nesw".index(L)] = "C"
                old["nesw".index(opposite[L])] = "C"
                side_record.set_letter(row, L, "C")
                side_record.set_letter(row, opposite[L], side_record.CLIFF_LETTER)
            self.assertEqual(row["sides"], "".join(old))

    def test_missing_sides_without_default_is_an_error(self):
        with self.assertRaises(KeyError):
            side_record.set_letter({}, "n", "C")

    ALLOWED = {("tools/mob_sides.py", 'mob.setdefault("sources"'), ("tools/mob_sides.py", 'data.setdefault("sources"'),
               ("tools/place_envelopes.py", "envelope['sides']"), ("tools/relief_read.py", 'inputs["hand"]["sides"]'),
               ("bake/planes/massifs.py", 'rep["sides"]'), ("bake/planes/planes_region.py", 'timing["sides"]'), ("bake/edge_land/transform_edge_land.py", 'out["sides"]')}

    def test_no_other_writer_in_tools(self):
        """A ratchet: no tools/ file assigns a `["sides"]` outside side_record.py (plain reads are fine). The allowed lines write
        something else that happens to be called sides; the set only shrinks."""
        pattern = re.compile(r"""\[["']sides["']\]\s*(?:[-+|&]|//)?=(?!=)""")
        found = []
        for base, _, names in (w for top in ("tools", "bake") for w in os.walk(os.path.join(ROOT, top))):
            for name in names:
                path = os.path.join(base, name)
                rel = os.path.relpath(path, ROOT).replace(os.sep, "/")
                if not name.endswith(".py") or rel == "bake/side_plan/side_record.py":
                    continue
                with open(path, encoding="utf-8") as handle:
                    for number, line in enumerate(handle, 1):
                        if pattern.search(line) and not any(rel == r and line.strip().startswith(t) for r, t in self.ALLOWED):
                            found.append("%s:%d %s" % (rel, number, line.strip()))
        self.assertEqual(found, [], "a room's `sides` is written by side_record.set_letter only")


class CheckSix(unittest.TestCase):
    """BAKE.5's check (6), redefined after S3 (the bake alone decides closed sides, the client draws its letter). As drafted (a C side has
    a face family, a family sits on a closed side) it was false: a face is a land cut and cuts sit on open sides too (5,727 of them on F).
    The rule now, over the shipped data/world and the map: (a) every face is well formed (a side of `nesw`, a FAMILY_LETTER family, a
    variant digit); (b) the exits rule holds on the final letters: no walked or ROAD/FLOW exit crosses a C or L side, a side with a climb
    exit is L (and no walked exit), and an L side has a climb exit. That is what the letter owes the client, which no longer re-decides it.
    The reasons for C (land face, words, water, no-land room, cave across) are tests/test_closed_sides.py's on made-up land; the client
    following the letter is tests/cliff_side_agreement_smoke.gd's."""

    def rooms(self):
        path = os.path.join(ROOT, "data", "world", "heights.json")
        if not os.path.exists(path):
            self.skipTest("no heights.json (tools/store.sh pull)")
        with open(path, encoding="utf-8") as handle:
            return json.load(handle)["rooms"]

    def test_faces_are_well_formed(self):
        letters = set(side_record.FAMILY_LETTER.values())
        for rid, row in self.rooms().items():
            word = row.get("faces", "")
            self.assertEqual(len(word) % 3, 0, rid)
            for at in range(0, len(word), 3):
                self.assertIn(word[at], side_record.SIDE_ORDER, rid)
                self.assertIn(word[at + 1], letters, rid)
                self.assertTrue(word[at + 2].isdigit(), rid)

    def test_letters_keep_the_exits_rule(self):
        from bake.shared import mapxml, paths
        rows = self.rooms()
        map_path = paths.map_path()
        if not os.path.exists(map_path):
            self.skipTest("no map (tools/store.sh pull)")
        all_rooms = list(mapxml.rooms_of(map_path))
        terrain_of = {room.id: room.terrain for room in all_rooms}
        found = []
        for room in all_rooms:
            row = rows.get(room.id)
            if row is None or len(row.get("sides") or "") != len(side_record.SIDE_ORDER):
                continue
            exits = [(e.dir, list(e.to), list(e.flags), list(e.doorflags)) for e in room.exits]
            for side in side_record.SIDE_ORDER:
                kind = side_record.exit_kind(exits, side, terrain_of)
                letter = side_record.letter(row, side)
                if kind in ("walk", "easy") and letter in (side_record.CLIFF_LETTER, side_record.CLIMB_LETTER):
                    found.append("%s %s: a walked exit crosses a %s side" % (room.id, side, letter))
                elif kind == "climb" and letter != side_record.CLIMB_LETTER:
                    found.append("%s %s: a climb exit on a %s side" % (room.id, side, letter))
                elif kind is None and letter == side_record.CLIMB_LETTER:
                    found.append("%s %s: a climb side with no exit" % (room.id, side))
        self.assertEqual(found[:10], [], "%d sides break the exits rule" % len(found))


if __name__ == "__main__":
    unittest.main()
