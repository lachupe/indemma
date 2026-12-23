import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [ROOT]
from bake.edges import doorway_openings, kit_face  # noqa: E402
from bake.room_rules import wall_kits  # noqa: E402
from bake.side_pieces import side_kits as sk  # noqa: E402


def hall(kit, **more):
    return {"cause": "building", "family": "worked", "hewn": False, "built": True, "kit": kit, "look": "", **more}


def towards_rock(face, **more):
    return {"key": "1:east|", "a": "1", "dir_a": "east", "kind": "open", "doorway_prop": {"kind": "archway"}, "kit_a": face, **more}


def own_files(kit):
    pieces = ("gate", "gate_hewn", "gate_open")
    made = [wall_kits.path_of(kit, piece) for piece in pieces if wall_kits.has_piece(kit, piece)]
    made += [wall_kits.kit_path(own) for piece in pieces for own in wall_kits.variants_of(kit, piece)]
    return [kit_face.model_file(path) for path in made]


def built_kits():
    return [kit for kit in wall_kits.kits() if wall_kits.base(kit) == "worked" and wall_kits.has_piece(kit, "gate")
            and all(doorway_openings.of(file) for file in own_files(kit))]


class AGateInABuiltWallIsItsWalls(unittest.TestCase):
    def test_towards_rock_the_wall_keeps_its_own_gate_as_wide_as_the_rocks_or_wider(self):
        own = 0
        for kit in built_kits():
            with self.subTest(kit=kit):
                record = towards_rock(hall(kit, across="natural"))
                widest = max((kit_face.doorway_in(record, family) for family in ("worked", "natural")), key=kit_face.width_of)
                got = kit_face.doorway(record)
                self.assertGreaterEqual(kit_face.width_of(got), kit_face.width_of(widest))
                enough = [s for s in kit_face.wall_gates(record, record["kit_a"])
                          if doorway_openings.of(kit_face.worn_file(record, s))["width"] >= kit_face.width_of(widest)]
                if enough:
                    self.assertIn(got["file"], own_files(kit))
                    own += 1
                else:
                    self.assertEqual(got["file"], widest["file"])
        self.assertGreater(own, 0)

    def test_a_wall_of_rock_keeps_its_rock_arch(self):
        rock = hall("dwarven_cut", family="natural", cause="cave", built=False)
        record = towards_rock(rock)
        self.assertEqual(kit_face.doorway(record), kit_face.doorway_in(record, "natural"))

    def test_the_gate_is_that_of_the_wall_that_stands_in_the_side(self):
        rock = hall("dwarven_cut", family="natural", cause="cave", built=False)
        cut = hall("dwarven", cause="cave", inner=True)
        for faces, takes_own in (((cut, rock), True), ((rock, cut), False)):
            record = towards_rock(faces[0], b="2", dir_b="west", kit_b=faces[1], narrows=True, owned_by={"room": "1" if faces[0] is rock else "2", "by": "cave"})
            with self.subTest(standing=faces[0]["kit"]):
                got = kit_face.doorway(record)
                self.assertEqual(got["file"] in own_files("dwarven"), takes_own, got["file"])
                self.assertGreaterEqual(kit_face.width_of(got), kit_face.width_of(kit_face.doorway_in(record, "natural")))

    def test_no_gate_a_wall_can_name_leaves_its_gap_or_its_height_open(self):
        for kit in built_kits():
            for file in own_files(kit):
                with self.subTest(kit=kit, file=file):
                    lo, hi = sk.box(file)
                    self.assertGreaterEqual(hi[0] - lo[0], sk.WAY_GAP)
                    self.assertGreaterEqual(round(hi[1], 3), round(sk.bounds("wallkits/dwarven/wall")[1], 3))


if __name__ == "__main__":
    unittest.main()
