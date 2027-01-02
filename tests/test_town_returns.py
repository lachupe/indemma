# reads: world
import unittest
from pathlib import Path
from unittest import mock

from bake.coarse_plan import plan_world as pw
from bake.room_rules import wall_kits
from bake.room_rules.room_facts.catalogue import Catalogue
from bake.side_pieces import hold_proofs, side_compose, side_frames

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


def portal_keys(edges):
    portals = [e for e in edges if e.get("portal")]
    return {e["key"] for e in portals} | {"%s:%s|" % face for e in portals for face in side_frames.faces(e)}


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
        quay = {"kind": "none", "open_by": "waterfront"}
        for facts in ({"closure_a": quay}, {"runs_a": {"": {"still": quay}}}, {"runs_a": {"": {"way": quay}}},
                      {"runs_a": {"": {"way": {"kind": "none", "opening": True}, "still": quay}}}):
            [rest] = rests(*street(**facts), TOWN)
            self.assertNotIn("kit_a", rest)
            self.assertEqual(rest["closure_a"], quay)

    def shared(self, street_room, quay_room, town=TOWN, **facts):
        here = {"street": {"rect": (0, 0, 2, 1), "floor": 0.0, **street_room}, "passage": {"rect": (0, 1, 1, 2), "floor": 0.0},
                "quay": {"rect": (1, 1, 3, 2), "floor": 0.0, **quay_room}, "yard": {"rect": (2, 0, 3, 1), "floor": 0.0}}
        edges = [*street()[1], {"key": "yard:north|quay:south", "kind": "open", "a": "yard", "dir_a": "north", "b": "quay", "dir_b": "south", **facts}]
        return next(rest for rest in rests(here, edges, town) if rest.get("b"))

    def test_the_stretch_two_rooms_of_one_square_leave_over_is_open_ground(self):
        square, west = {"name": "Market Square"}, {"name": "West Side of Market Square"}
        for town in (TOWN, None):
            for pair in ((square, square), (square, west)):
                rest = self.shared(*pair, town)
                self.assertEqual(hold_proofs.open_by(rest), side_frames.ONE_PLACE)
                self.assertNotIn("kit_a", rest)
        for other in ({"name": "Fountain Square"}, {"name": "Market Street"}, {}):
            self.assertEqual(self.shared(square, other)["kit_a"], WALL)
        self.assertEqual(self.shared({"name": "The Square"}, {"name": "The Square"})["kit_a"], WALL)
        self.assertFalse(hold_proofs.open_by(self.shared(square, square, kit_b=HOUSE)))

    def test_a_quay_and_the_street_that_sees_it_are_one_open_place(self):
        quay = {"name": "Long Quay"}
        rest = self.shared({"name": "Street", "text": "To the west you can see the edge of the city quay."}, quay)
        self.assertEqual(hold_proofs.open_by(rest), side_frames.ONE_PLACE)
        self.assertEqual(self.shared({"name": "Street", "text": "The quay is far away."}, quay)["kit_a"], WALL)

    def test_a_park_and_a_palisade_keep_their_own_course_from_the_towns_wall(self):
        for name in ("Green Park", "Along the Palisade"):
            rest = self.shared({"name": "Street"}, {"name": name})
            self.assertFalse(rest.get("kit_a") or rest.get("kit_b") or hold_proofs.open_by(rest), name)

    def test_only_the_stretchs_own_statement_opens_it(self):
        quay = {"kind": "none", "open_by": "waterfront"}
        [rest] = rests(*street(runs_a={"passage": {"way": quay}}), TOWN)
        self.assertEqual(rest["kit_a"], WALL)

    def test_a_stretch_two_streets_share_is_opened_by_either_ones_statement_about_the_other(self):
        here = {"street": {"rect": (0, 0, 2, 1), "floor": 0.0}, "passage": {"rect": (0, 1, 1, 2), "floor": 0.0}, "quay": {"rect": (1, 1, 3, 2), "floor": 0.0}, "yard": {"rect": (2, 0, 3, 1), "floor": 0.0}}
        water = {"still": {"kind": "none", "open_by": "waterfront"}}

        def shared(of_street, of_quay):
            edges = [*street(runs_a=of_street)[1], {"key": "yard:north|quay:south", "kind": "open", "a": "yard", "dir_a": "north", "b": "quay", "dir_b": "south", "runs_b": of_quay}]
            return next(rest for rest in rests(here, edges, TOWN) if rest.get("b"))
        for facts in (({"quay": water}, {}), ({}, {"street": water})):
            self.assertNotIn("havens_wall", {(shared(*facts).get("kit_" + f) or {}).get("kit") for f in "ab"})
        self.assertEqual(shared({"": water, "passage": water}, {"": water, "yard": water})["kit_a"], WALL)

    def test_the_laid_storey_closes_the_street_and_keeps_the_piers_end_open(self):
        rooms, edges = {}, []
        for rid, (x, y, w, h) in {"street": (0, 0, 2, 1), "passage": (0, 1, 1, 1), "quay": (2, 0, 1, 1)}.items():
            rooms[rid] = [x, y, w, h, 0, 0.0, 1.0, "----"]
        edges.append(street()[1][0])
        edges.append({"key": "street:east|quay:west", "kind": "open", "a": "street", "dir_a": "east", "b": "quay", "dir_b": "west"})
        edges.append({"key": "quay:north|", "kind": "drawn", "a": "quay", "dir_a": "north", "b": "", "dir_b": "", "across": "ship", "portal": {"icon": "ship"}})
        edges += [{"key": "%s:%s|" % face, "kind": "closed", "a": face[0], "dir_a": face[1], "b": "", "dir_b": "", "kit_a": WALL}
                  for face in (("street", "south"), ("street", "west"), ("passage", "north"), ("passage", "west"), ("passage", "east"))]
        facts = {rid: {"x": int(row[0]), "y": int(row[1]), "z": 0, "terrain": "CITY", "region": "r", "name": rid, "text": "", "sky": "open"} for rid, row in rooms.items()}
        windows = {"quay:north|": {"faces": {"a": {"room": "quay", "dir": "north", "window": {"width": 6.0, "height": 6.0}}}}}
        shared = {"base": dict(pw.make_world(facts), gem_walls={}, way_sides=windows), "rooms": {"town": rooms}, "edges_of": {}, "city": frozenset(), "models": {"town": ()}}
        for e in edges:
            for rid in (e["a"], e["b"]):
                if rid:
                    shared["edges_of"].setdefault(rid, []).append(e)
        def laid(row):
            with mock.patch.object(wall_kits, "return_row", lambda spaces: row if spaces == ["town"] else {}):
                return side_frames._storey_job(shared, ("town", 0, 0, sorted(rooms)))

        def meshes(result, key):
            return {piece.mesh for piece in result["pieces"].get(key, ())}
        rest, pier = "rest:north/street#0", "quay:north|"
        bare, walled, left = laid({}), laid({"kit": "havens_wall"}), laid({"kit": "havens_wall", "open": [pier]})
        self.assertTrue(meshes(bare, rest) and meshes(bare, pier))
        self.assertFalse(any(str(mesh).startswith("kit:") for mesh in meshes(bare, rest)))
        for result in (walled, left):
            self.assertTrue(meshes(result, rest))
            self.assertTrue(all(str(mesh).startswith("kit:") for mesh in meshes(result, rest)))
            self.assertEqual(meshes(result, "street:south|"), meshes(bare, "street:south|"))
        self.assertEqual(meshes(walled, pier), meshes(bare, pier))
        self.assertEqual(meshes(left, pier), set())
        self.assertEqual(left["open_ways"][pier], "open")
        edges[0]["runs_a"] = {"": {"still": {"kind": "none", "open_by": "waterfront"}}}
        quayside = laid({"kit": "havens_wall"})
        self.assertEqual((meshes(quayside, rest), quayside["held"][rest], quayside["open_by"]), (set(), "unstated", {rest: "waterfront"}))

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
    def test_every_closed_remainder_of_the_grey_havens_has_a_kit_or_says_why_it_is_open(self):
        table, rooms = pw.read_edges(str(EDGES)), Catalogue.read(str(ROOT / "data/map"))
        rows = table["frames"][HAVENS]["rooms"]
        rows = {rid: row for rid, row in rows.items() if int(row[4]) == 0}
        here = {rid: {"name": rooms.name(rid), "text": rooms.field(rid, "description"), "rect": side_frames.rect_of(row), "floor": float(row[5])} for rid, row in rows.items()}
        own = [e for e in table["edges"] if e.get("a") in here or e.get("b") in here]
        found = {rest["key"]: rest for rest in rests(here, own, side_frames.town_face(HAVENS, own))}
        bare = [rest for rest in found.values() if not (rest.get("kit_a") or rest.get("kit_b"))]
        self.assertEqual([rest["key"] for rest in bare if not (hold_proofs.open_by(rest) or any(side_compose.named_front(here[rest[f]]) for f in "ab" if rest.get(f)))], [])
        said = wall_kits.return_row([HAVENS])
        self.assertLessEqual(set(said.get("low", ())), set(found))
        self.assertLessEqual(set(said["open"]), portal_keys(own))

    @unittest.skipUnless(EDGES.exists(), "no baked world")
    def test_every_way_left_open_is_a_portals_and_every_gangway_is_open_on_deck(self):
        table = pw.read_edges(str(EDGES))
        for place, said in wall_kits.part("returns").items():
            own = [e for e in table["edges"] if {e.get("a"), e.get("b")} & set(table["frames"][place]["rooms"])]
            self.assertLessEqual(set(said.get("open", ())), portal_keys(own), place)
        decks = {rid: place for place, frame in table["frames"].items() if frame.get("vessel") for rid, row in frame["rooms"].items() if row[8] == "open"}
        gangways = {(decks[room], "%s:%s|" % (room, side)) for e in table["edges"] if (e.get("portal") or {}).get("look") == "model" and e["portal"].get("icon") == "ship"
                    for room, side in side_frames.faces(e) if room in decks}
        self.assertTrue(gangways)
        self.assertEqual([key for place, key in sorted(gangways) if key not in wall_kits.return_row([place]).get("open", ())], [])


if __name__ == "__main__":
    unittest.main()
