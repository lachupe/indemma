"""T10 on the bake's output (borders design §10, slice P1.1): data/world/edges.json.gz, written by bake/steps/bake_edges.gd, holds every
side of every room as one edge with exactly one kind. Rules any correct map satisfies, not today's counts or rooms: the same
rules EdgeTable.problems() stops the bake on, checked on the file as shipped (tests/edge_kinds_smoke.gd holds the Godot side on a
made-up map).

    python3 -m unittest tests.test_edge_kinds
"""
# reads: world
import gzip
import json
import os
import unittest

ROOT = os.path.join(os.path.dirname(__file__), "..")
PATH = os.path.join(os.environ.get("MUME_WORLD_FINE") or os.path.join(ROOT, "data", "world"), "edges.json.gz")
KINDS = {"closed", "open", "opening", "drawn", "vertical", "void"}
SIDES = ("west", "north", "east", "south")


def load():
    with gzip.open(PATH, "rt", encoding="utf-8") as handle:
        return json.load(handle)


def unmodelled(edge):
    """EdgeWays.unmodelled(): a way on a side into a place whose entrance model is off (its Portal's look "none")."""
    return (edge.get("portal") or {}).get("look") == "none" and edge.get("dir_a") in SIDES


def per_face():
    """Whether the shipped table holds each face's secrecy (FIX.434's edge bake)."""
    if not os.path.exists(PATH):
        return False
    return any("secret_a" in (e.get("discovery") or {}) for e in load()["edges"])


def says_open():
    """Whether the shipped table says why a bare side is open (FIX.530's edge bake: a closure's `open_by`)."""
    if not os.path.exists(PATH):
        return False
    return any((e.get(c) or {}).get("open_by") for e in load()["edges"] for c in ("closure_a", "closure_b"))


def town_face(edge):
    """EdgeTable.town_side_open()'s class test: a face of the edge is a town's room (the class pair's "city")."""
    pair = edge.get("class_pair") or ""
    return pair.startswith("city>") or ">city/" in pair


@unittest.skipUnless(os.path.exists(PATH), "no data/world/edges.json.gz (bake/steps/bake_edges.gd)")
class EdgeKinds(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.table = load()
        cls.edges = cls.table["edges"]

    def test_one_kind_one_key(self):
        keys = set()
        for edge in self.edges:
            self.assertIn(edge.get("kind"), KINDS, edge["key"])
            self.assertNotIn(edge["key"], keys, "two edges with one key")
            keys.add(edge["key"])
        self.assertEqual(sum(self.table["counts"].values()), len(self.edges))

    def test_through_ways_are_never_closed(self):
        for edge in self.edges:
            if edge.get("through"):
                self.assertNotEqual(edge["kind"], "closed", edge["key"])

    def test_a_way_across_is_never_closed_and_no_way_is_closed(self):
        for edge in self.edges:
            exit_across = edge.get("exit_a") or edge.get("exit_b")
            if exit_across:
                self.assertNotEqual(edge["kind"], "closed", edge["key"])
            elif edge["kind"] == "open":
                self.assertTrue(edge.get("kind_by", "").startswith("hand"), "open with no way and no hand layer: " + edge["key"])

    def test_vertical_and_drawn(self):
        for edge in self.edges:
            if edge.get("passage") == "vertical":
                self.assertIn(edge["kind"], ("vertical", "void"), edge["key"])
            if unmodelled(edge):
                continue
            if edge.get("passage") == "into-space" or (edge.get("portal") and edge.get("passage") != "vertical"):     # a way up or down keeps its kind
                self.assertTrue(edge["kind"] == "drawn" or edge.get("kind_by", "").startswith("hand"), edge["key"])

    @unittest.skipUnless(per_face(), "the table predates FIX.434 (no per-face secrecy): the next edge bake writes it")
    def test_a_way_in_whose_model_is_off_is_the_rooms_own_way(self):
        # FIX.434 (the user, 2026-11-10): a way into a place whose entrance model a hand turned off (its Portal's look "none", MAPEDIT.426 at
        # 11532 north) is no Portal's way in with nothing drawn at it: the room's own door or opening, laid like any way.
        for edge in self.edges:
            if unmodelled(edge):
                self.assertNotEqual(edge["kind"], "drawn", edge["key"])
                self.assertNotEqual(edge.get("way_kind"), "portal", edge["key"])
                self.assertNotEqual(edge.get("passage"), "into-space", edge["key"])

    @unittest.skipUnless(per_face(), "the table predates FIX.434 (no per-face secrecy): the next edge bake writes it")
    def test_each_face_of_a_door_is_a_secret_by_its_own_exit(self):
        # FIX.434, D4: one answer per face. The face's door look (`doors`, what the room hangs and the side bake frames) is a secret exactly
        # where the edge says that face is (discovery `secret_a`/`secret_b`).
        doors = self.table["doors"]
        for edge in self.edges:
            disc = edge.get("discovery") or {}
            if not edge.get("b") or edge.get("dir_a") not in SIDES or "secret_a" not in disc:
                continue
            for k in ("a", "b"):
                face = "%s:%s" % (edge[k], edge["dir_" + k])
                if face in doors and edge.get("door"):
                    self.assertEqual(bool(doors[face].get("secret")), bool(disc["secret_" + k]), face)

    @unittest.skipUnless(says_open(), "the table predates FIX.530 (no closure says why it is open): the next edge bake writes it")
    def test_a_towns_side_with_no_exit_is_closed_or_says_why(self):
        # FIX.530 (decided by Fable, 2026-11-15; the user at Tharbad's streets: "where is northern wall???", "why is there no wall???"): a built
        # place closes its own sides. A side with no way out of a town's room is closed by a face, or a face says why nothing closes it
        # (`open_by`: a waterfront's room, a bridge's deck, a hand's none, the sea, a bank, a palisade's ring). Never open by nobody: 0.
        bare = [e["key"] for e in self.edges if e["kind"] == "closed" and town_face(e)
                and all((e.get(c) or {}).get("kind", "none") == "none" and not (e.get(c) or {}).get("open_by")
                        for c in (("closure_a", "closure_b") if e.get("b") else ("closure_a",)))]
        self.assertEqual(bare[:5], [], "%d town sides with no exit, closed by nothing, with no reason" % len(bare))

    @unittest.skipUnless(says_open(), "the table predates FIX.530: the next edge bake writes it")
    def test_no_archway_stands_on_open_floor(self):
        # FIX.530 (the user, 2026-11-08: "Archway whenever named, wall ADDED if freestanding"; 2026-11-15: "why is there an archway without
        # walls"): a level way with a doorway of its own (an archway, a portcullis, not one a place's model draws) is an opening with its
        # wall, never open floor: 0.
        loose = [e["key"] for e in self.edges if e["kind"] == "open" and e.get("doorway_prop") and not e["doorway_prop"].get("dropped")
                 and not e.get("door") and e.get("passage") == "level" and not e.get("portal")]
        self.assertEqual(loose[:5], [], "%d archways on a way that is open floor" % len(loose))

    def test_every_side_of_every_room_has_an_edge(self):
        faces = set()
        rooms = set()
        for edge in self.edges:
            for room, direction in ((edge["a"], edge.get("dir_a")), (edge.get("b"), edge.get("dir_b"))):
                if room:
                    faces.add((room, direction))
                    rooms.add(room)
        self.assertGreaterEqual(len(rooms), self.table["rooms"] * 0.99)
        missing = [(room, side) for room in rooms for side in SIDES if (room, side) not in faces]
        self.assertEqual(missing[:5], [])

    def test_one_place_one_piece(self):
        """FEAT.224 package 3: a way up or down into a place from a room where the same place already stands a piece (another way in from
        that room drawn as a model) is that piece's door, `in_piece`; the game draws no second hatch or stair head beside it. A count,
        held at 0; a table baked before package 3 (no vertical way carries `piece`) is not asked."""
        vertical = [e for e in self.edges if e.get("passage") == "vertical" and e.get("portal")]
        if not any("piece" in e["portal"] for e in vertical):
            self.skipTest("the table predates the vertical ways' piece (FEAT.224 package 2)")
        modelled = set()
        for edge in self.edges:
            portal = edge.get("portal") or {}
            if edge.get("dir_a") in SIDES and portal.get("look") == "model":
                room = edge["a"] if portal.get("face", "a") == "a" else edge.get("b", "")
                modelled.add((room, portal.get("space", "")))
        doubled = 0
        for edge in vertical:
            portal = edge["portal"]
            room = edge["a"] if portal.get("face", "a") == "a" else edge.get("b", "")
            if (room, portal.get("space", "")) in modelled and not portal.get("in_piece"):
                doubled += 1
        self.assertEqual(doubled, 0, "ways up or down beside their own place's piece, drawn twice")


if __name__ == "__main__":
    unittest.main()
