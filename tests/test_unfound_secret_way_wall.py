"""A secret way not yet found shows the plain wall of its face: no doorway and no cut cover (FIX.1211, House kit's decision, as FIX.1514 does
for elven houses). The bake's half of it, over every secrecy a way's two faces can have: a face is either covered (its record names the wall
it takes, and it stands no door) or shows its doorway (no cover), never both; a way described openly has no covered face.

    python3 -m unittest tests.test_unfound_secret_way_wall
"""
import itertools
import unittest

from bake.side_pieces import side_portals as portals

DOOR = {"secret": True, "found_leaf": "kit", "found_material": "stone", "flags": ["HIDDEN", "DOOR"]}
DOORS = {"1:east": dict(DOOR), "2:west": dict(DOOR)}


def way(hidden, covered):
    return {"key": "1:east|2:west", "a": "1", "b": "2", "dir_a": "east", "dir_b": "west", "kind": "opening", "door": dict(DOOR),
            "kit_a": {"kit": "elven_house"}, "kit_b": {"kit": "elven_house"},
            "discovery": {"secret": any(hidden), "hidden": any(hidden), "secret_a": hidden[0], "secret_b": hidden[1],
                          "covered_a": covered[0], "covered_b": covered[1]}}


class Wall(unittest.TestCase):
    def test_a_covered_face_takes_a_wall_and_a_shown_face_takes_none(self):
        for hidden, covered in itertools.product(itertools.product((False, True), repeat=2), repeat=2):
            if any(c and not h for c, h in zip(covered, hidden, strict=True)) or not any(hidden):
                continue
            laid = portals.shared(way(hidden, covered), DOORS)
            faces = laid.get("secret_faces")
            if faces is None:
                continue
            for name, shown, k in (("1:east", not covered[0], 0), ("2:west", not covered[1], 1)):
                held = faces[name]
                self.assertEqual(bool(held["cover"]), not shown, (hidden, covered, name))
                self.assertEqual(held["secret"], hidden[k], (hidden, covered, name))

    def test_a_way_described_openly_has_no_covered_face(self):
        for hidden, covered in itertools.product(itertools.product((False, True), repeat=2), repeat=2):
            if not any(hidden):
                continue
            door = portals.described(way(hidden, covered))["door"]
            self.assertEqual(bool(door.get("described")), not any(covered), (hidden, covered))

    def test_the_face_that_shows_the_door_is_never_covered(self):
        for hidden in ((True, False), (False, True)):
            covered = hidden
            laid = portals.shared(way(hidden, covered), DOORS)
            self.assertFalse(laid["discovery"]["secret"])
            seen = "2:west" if hidden[0] else "1:east"
            self.assertEqual(laid["secret_faces"][seen]["cover"], "")


if __name__ == "__main__":
    unittest.main()
