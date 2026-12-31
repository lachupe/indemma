# reads: world
import json
import os
import sys
import unittest

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [ROOT, os.path.join(ROOT, "tools")]

import hewn_census  # noqa: E402

from bake.side_pieces import side_pieces_file  # noqa: E402
from tests.old_bake_support import needs_bake  # noqa: E402

RECORD = os.path.join(ROOT, "tests", "hewn_pieces_ratchet.json")
WORLD = os.path.join(ROOT, "data", "world")
LOWER = "python3 tests/test_hewn_pieces_ratchet.py --lower-ratchet"


def ceilings():
    with open(RECORD, encoding="utf-8") as handle:
        record = json.load(handle)
    return {measure: record[measure] for measure in hewn_census.MEASURES}


def failure(rose):
    return ("\n".join(rose) + "\nold hewn pieces may only get fewer; the rooms and sides: python3 tools/hewn_census.py --rooms=drawn (or generated). "
            "After a fall lower the ceiling with " + LOWER + "; a ceiling rises only by the user's word.")


class HewnPiecesRatchet(unittest.TestCase):
    @needs_bake
    def test_the_old_hewn_pieces_only_get_fewer(self):
        if not os.path.exists(os.path.join(WORLD, "side_pieces.bin")):
            self.skipTest("no baked world")
        rose = hewn_census.risen(hewn_census.counts(hewn_census.read(WORLD)), ceilings())
        self.assertFalse(rose, failure(rose))


WALL, HALF, CORNER, GATE, OTHER = range(5)
MESHES = ["kit:house_parts/hewn/wall", "kit:house_parts/dwarven/hewn-wall-half:lining", "kit:house_parts/hewn/corner", "kit:house_parts/dwarven/gate-hewn",
          "kit:house_parts/dwarven/cave-wall"]
ROLES = ["kit_wall", "kit_door"]
AS_WALL, AS_DOOR = range(2)
SHELL = {"1": "space:made", "2": "space:made", "5": "space:moria"}


def made(rows, shell_edges=()):
    edges = list(dict.fromkeys(row[1] for row in rows))
    frames = ["", "space:made", "space:moria"]
    tiles, rec = [], np.zeros(len(rows), side_pieces_file.RECORD)
    for at, (mesh, edge, frame, role) in enumerate(rows):
        rec[at]["mesh"], rec[at]["edge"], rec[at]["role"] = mesh, edges.index(edge), role
        tiles.append([0, 0, at, 1, frames.index(frame), 0])
    head = {"meshes": MESHES, "kits": {"meshes": {}}, "edges": edges, "roles": ROLES, "frames": frames, "tiles": tiles, "tile": 128,
            "side_index": {"shell": [int(edge in shell_edges) for edge in edges], "role_flags": [5, 3]}}
    return head, rec


def count(rows, shell=None, shell_edges=()):
    return hewn_census.counts(hewn_census.census(*made(rows, shell_edges), shell or {}))


class HewnPiecesRule(unittest.TestCase):
    def test_kinds_have_their_own_lines_and_other_pieces_do_not_count(self):
        out = count([(WALL, "8:north|9:south", "", AS_WALL), (HALF, "8:north|9:south", "", AS_WALL), (CORNER, "8:east|", "", AS_WALL), (GATE, "8:west|", "", AS_DOOR),
                     (OTHER, "8:south|", "", AS_WALL)])["drawn"]["outside Moria"]
        self.assertEqual({name: count for name, count in out.items() if count}, {"sides with panels": 1, "panels": 2, "corner posts": 1, "arches": 1})

    def test_a_side_given_to_the_cave_shell_is_generated_and_not_drawn(self):
        rows = [(WALL, "1:north|9:south", "space:made", AS_WALL), (GATE, "1:north|9:south", "space:made", AS_DOOR), (WALL, "1:east|9:west", "", AS_WALL)]
        out = count(rows, SHELL, ("1:north|9:south", "1:east|9:west"))
        self.assertEqual((out["drawn"]["outside Moria"]["panels"], out["drawn"]["outside Moria"]["arches"]), (1, 0))
        self.assertEqual((out["generated"]["outside Moria"]["panels"], out["generated"]["outside Moria"]["arches"]), (2, 1))
        self.assertEqual(count(rows, {}, ("1:north|9:south",))["drawn"]["outside Moria"]["panels"], 2)

    def test_a_kit_wall_between_two_cave_rooms_is_not_drawn_but_its_arch_is(self):
        rows = [(WALL, "1:north|2:south", "space:made", AS_WALL), (GATE, "1:north|2:south", "space:made", AS_DOOR), (WALL, "1:east|9:west", "space:made", AS_WALL)]
        out = count(rows, SHELL)["drawn"]["outside Moria"]
        self.assertEqual((out["panels"], out["arches"], out["sides with panels"]), (1, 1, 1))

    def test_moria_stands_apart(self):
        out = count([(WALL, "7:north|", "space:moria", AS_WALL), (WALL, "8:north|", "", AS_WALL), (WALL, "8:north|", "", AS_WALL)])["drawn"]
        self.assertEqual((out["Moria"]["panels"], out["outside Moria"]["panels"]), (1, 2))

    def test_a_post_is_an_orphan_only_where_no_room_of_its_side_has_a_panel(self):
        out = count([(WALL, "8:north|9:south", "", AS_WALL), (CORNER, "9:east|10:west", "", AS_WALL), (CORNER, "11:east|", "", AS_WALL)])["drawn"]["outside Moria"]
        self.assertEqual((out["corner posts"], out["orphan corner posts"]), (2, 1))

    def test_a_rise_is_named_and_a_fall_passes(self):
        one = count([(WALL, "7:north|", "space:moria", AS_WALL)])
        two = count([(WALL, "7:north|", "space:moria", AS_WALL), (WALL, "7:north|", "space:moria", AS_WALL)])
        self.assertEqual(hewn_census.risen(one, hewn_census.ceilings_of(two)), [])
        self.assertEqual(hewn_census.risen(two, hewn_census.ceilings_of(one)),
                         ["drawn panels, Moria: 2, over the ceiling of 1", "generated panels, Moria: 2, over the ceiling of 1"])

    def test_more_orphan_posts_alone_is_no_rise(self):
        before = count([(WALL, "8:north|", "", AS_WALL), (CORNER, "8:east|", "", AS_WALL)])
        after = count([(CORNER, "8:east|", "", AS_WALL)])
        self.assertEqual(after["drawn"]["outside Moria"]["orphan corner posts"], 1)
        self.assertEqual(hewn_census.risen(after, hewn_census.ceilings_of(before)), [])


KITS = frozenset({"old"})
ROOMS = {"1": {"kit": "old"}, "2": {"kit": "new"}, "3": {"kit": "new"}}


def face(room, frame="", **more):
    return {"room": room, "frame": frame, "wall": "kit", **more}


def way(leaf, faces, states=("closed",)):
    return {"leaf": leaf, "faces": faces, "states": list(states)}


def slab_count(rows, rooms=ROOMS):
    return hewn_census.counts(hewn_census.slabs(rows, rooms, KITS))


def numbers(out, measure="drawn", scope="outside Moria"):
    held = out[measure][scope]
    return tuple(held[name] for name in ("moving slabs", "ways with moving slabs", "named moving slabs", "ways with named moving slabs"))


class MovingSlabsRule(unittest.TestCase):
    def test_each_face_that_names_an_old_wall_counts_and_moria_stands_apart(self):
        leaf = {"kind": "slab", "hinge": "a", "per_face": {"a": {"slab": {"kit": "old"}}, "b": {"slab": {"kit": "old"}}}}
        out = slab_count({"x": way(leaf, {"a": face("2"), "b": face("3")}), "y": way(leaf, {"a": face("2", "space:moria")})})
        self.assertEqual(numbers(out), (2, 1, 2, 1))
        self.assertEqual(numbers(out, scope="Moria"), (1, 1, 1, 1))

    def test_a_leaf_that_names_no_wall_takes_the_wall_of_its_side(self):
        leaf = {"kind": "slab", "hinge": "a"}
        sides = {"a": face("2"), "b": face("3")}
        self.assertEqual(numbers(slab_count({"x": way(leaf, sides)})), (0, 0, 0, 0))
        older = {**ROOMS, "2": {"kit": "old"}, "3": {"kit": "old"}}
        self.assertEqual(numbers(slab_count({"x": way(leaf, sides)}, older)), (2, 1, 0, 0))
        self.assertEqual(numbers(slab_count({"x": way({"kind": "slab"}, {"a": face("1", wall="none")})})), (0, 0, 0, 0))

    def test_furniture_takes_the_wall_of_its_side_and_other_leaves_do_not_count(self):
        rows = {"x": way({"kind": "furniture", "slab": {"kit": "new"}}, {"a": face("1")}), "y": way({"kind": "plank"}, {"a": face("1")})}
        self.assertEqual(numbers(slab_count(rows)), (1, 1, 0, 0))

    def test_a_way_that_never_shuts_is_generated_and_not_drawn(self):
        out = slab_count({"x": way({"kind": "slab", "slab": {"kit": "old"}}, {"a": face("2")}, states=("open",))})
        self.assertEqual(numbers(out), (0, 0, 0, 0))
        self.assertEqual(numbers(out, "generated"), (1, 1, 1, 1))

    def test_a_face_piece_of_an_old_wall_counts_among_the_moving_slabs(self):
        out = slab_count({"x": way({"kind": "none"}, {"a": face("2", cover={"of": "kit", "kit": "old"}), "b": face("3")})})
        self.assertEqual(numbers(out), (1, 1, 0, 0))

    def test_a_rise_in_moving_slabs_is_named(self):
        one = slab_count({"x": way({"kind": "slab", "slab": {"kit": "old"}}, {"a": face("2")})})
        rose = hewn_census.risen(one, hewn_census.ceilings_of(slab_count({})))
        self.assertIn("drawn moving slabs, outside Moria: 1, over the ceiling of 0", rose)

    def test_the_old_wall_kits_are_read_from_the_kit_table(self):
        kits = hewn_census.hewn_kits()
        self.assertIn("cut_rock", kits)
        self.assertNotIn("dwarven_cavern", kits)


def lower():
    now = hewn_census.counts(hewn_census.read(WORLD))
    rose = hewn_census.risen(now, ceilings())
    if rose:
        raise SystemExit(failure(rose))
    with open(RECORD, encoding="utf-8") as handle:
        record = json.load(handle)
    record.update(hewn_census.ceilings_of(now))
    with open(RECORD, "w", encoding="utf-8") as handle:
        handle.write(json.dumps(record, indent=1) + "\n")


if __name__ == "__main__":
    if "--lower-ratchet" in sys.argv:
        lower()
    else:
        unittest.main()
