# reads: world
import unittest
from pathlib import Path
from unittest import mock

from bake.coarse_plan import plan_world as pw
from bake.room_rules import wall_kits
from bake.side_pieces import side_frames

ROOT = Path(__file__).resolve().parents[1]
EDGES = ROOT / "data" / "world" / "edges.json.gz"
HAVENS = "space:the-grey-havens"
WALL = {"kit": "havens_wall", "face_kit": "havens_wall", "family": "worked", "built": True, "cause": "building", "roofed": False, "palette": "adad9c"}
HOUSE = {**WALL, "kit": "havens_house", "face_kit": "havens_house", "roofed": True}
TOWN = {"face": WALL, "low": {}}


def street(**facts):
    """A wide street met over half its north side by a narrow passage: the other half is the street's own closed remainder."""
    here = {"street": {"rect": (0, 0, 2, 1), "floor": 0.0}, "passage": {"rect": (0, 1, 1, 2), "floor": 0.0}}
    way = {"key": "street:north|passage:south", "kind": "open", "a": "street", "dir_a": "north", "b": "passage", "dir_b": "south", **facts}
    return here, [way]


def rests(here, edges, town):
    return side_frames.rests(here, {rid: room["rect"] for rid, room in here.items()}, edges, 0, frozenset(), town)


class TownReturns(unittest.TestCase):
    def test_a_bare_remainder_wears_the_towns_wall_and_another_town_is_left_alone(self):
        here, edges = street()
        [rest] = rests(here, edges, TOWN)
        self.assertEqual((rest["stretch"], rest["kit_a"], rest["side_kit"]), ([[1, 1], [2, 1]], WALL, "havens_wall"))
        self.assertEqual(side_frames.kit_edge({"rooms": here}, rest), "lay")
        [plain] = rests(here, edges, None)
        self.assertNotIn("kit_a", plain)
        self.assertNotIn("kit_a", edges[0])

    def test_a_named_edge_stays_low(self):
        here, edges = street()
        [rest] = rests(here, edges, {"face": WALL, "low": {"rest:north/street#0": 1.6}})
        self.assertEqual(rest["kit_a"], {**WALL, "low": 1.6})

    def test_a_side_open_for_a_stated_reason_gets_no_wall(self):
        here, edges = street(closure_a={"kind": "none", "open_by": "sea"})
        self.assertNotIn("kit_a", rests(here, edges, TOWN)[0])

    def test_a_house_across_keeps_the_stretch_to_itself(self):
        here = {"street": {"rect": (0, 0, 2, 1), "floor": 0.0}, "passage": {"rect": (0, 1, 1, 2), "floor": 0.0}, "house": {"rect": (1, 1, 3, 2), "floor": 0.0}, "yard": {"rect": (2, 0, 3, 1), "floor": 0.0}}
        edges = [*street()[1], {"key": "yard:north|house:south", "kind": "open", "a": "yard", "dir_a": "north", "b": "house", "dir_b": "south", "kit_b": HOUSE}]
        shared = next(rest for rest in rests(here, edges, TOWN) if rest.get("b"))
        kits = {shared[f]: (shared.get("kit_" + f) or {}).get("face_kit") for f in "ab"}
        self.assertEqual(kits, {"house": "havens_house", "street": None})

    def test_the_towns_wall_is_its_commonest_plain_one(self):
        edges = [{"kind": "closed", "kit_a": face} for face in ({**WALL, "roofed": True}, {**WALL, "palette": "b2b2a1"}, {**WALL, "low": 1.6}, WALL, HOUSE, HOUSE, HOUSE)]
        with mock.patch.object(wall_kits, "return_row", lambda spaces: {"kit": "havens_wall"} if spaces == ["town"] else {}):
            self.assertEqual(side_frames.town_face("town", edges), TOWN)
            self.assertIsNone(side_frames.town_face("other", edges))
            self.assertIsNone(side_frames.town_face("town", edges[-3:]))

    @unittest.skipUnless(EDGES.exists(), "no baked world")
    def test_every_closed_remainder_of_the_grey_havens_has_a_kit(self):
        table = pw.read_edges(str(EDGES))
        rows = table["frames"][HAVENS]["rooms"]
        rows = {rid: row for rid, row in rows.items() if int(row[4]) == 0}
        here = {rid: {"rect": side_frames.rect_of(row), "floor": float(row[5])} for rid, row in rows.items()}
        own = [e for e in table["edges"] if e.get("a") in here or e.get("b") in here]
        found = {rest["key"]: rest for rest in rests(here, own, side_frames.town_face(HAVENS, own))}
        self.assertGreater(len(found), 25)
        self.assertEqual([key for key, rest in found.items() if not (rest.get("kit_a") or rest.get("kit_b"))], [])
        said = wall_kits.return_row([HAVENS])
        self.assertLessEqual(set(said["low"]), set(found))
        faces = {"%s:%s|" % face for e in own for face in side_frames.faces(e) if (e.get("portal") or {}).get("icon") == "ship"}
        self.assertLessEqual(set(said["open"]), faces)


if __name__ == "__main__":
    unittest.main()
