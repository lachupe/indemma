# tier: fast
from __future__ import annotations

import unittest

from bake.layout_py import tree_trunk
from bake.room_rules import model_pool


def miniature(name, **more):
    return dict({"id": "space:made-up", "display": "miniature", "name": name, "icon_by": "found", "entry": {}}, **more)


class OneTree(unittest.TestCase):
    def test_a_place_named_for_one_tree_is_one(self):
        for name in ("Inside a Fallen Tree", "An Abandoned Ent-home", "A Lonely Mallorn Tree", "Beneath a Tall Pine Tree",
                     "At the Base of a Large Tree", "At a Large Mighty Oak", "In the Stump", "Inside a Trunk"):
            self.assertTrue(tree_trunk.one_tree(name), name)

    def test_a_place_among_trees_or_up_one_is_not(self):
        for name in ("Majestic Trees", "Burnt Trees", "Path in the Mallorn Forest", "Musical Garden", "Cobblestone Street",
                     "Intertwined Paths in the Forest", "High in a Tree", "On the Branches of the Tree", "Tree-top Outpost",
                     "A Flet in the Great Beech", "The Watering Hole"):
            self.assertFalse(tree_trunk.one_tree(name), name)


class Wants(unittest.TestCase):
    def test_a_tree_miniature_entered_on_a_side_wants_its_trunk(self):
        self.assertTrue(tree_trunk.wants(miniature("A Very Tall Tree"), "north"))

    def test_a_way_up_or_down_wants_none(self):
        self.assertFalse(tree_trunk.wants(miniature("A Very Tall Tree"), "up"))
        self.assertFalse(tree_trunk.wants(miniature("A Very Tall Tree"), "down"))

    def test_a_hand_keeps_its_own(self):
        self.assertFalse(tree_trunk.wants(miniature("A Very Tall Tree", entry={"model": "res://a.glb"}), "north"))
        self.assertFalse(tree_trunk.wants(miniature("A Very Tall Tree", icon_by="hand"), "north"))

    def test_only_a_miniature_stands_in_a_trunk(self):
        self.assertFalse(tree_trunk.wants(miniature("A Very Tall Tree", display="portal"), "north"))
        self.assertFalse(tree_trunk.wants(miniature("A Very Tall Tree", display="hidden"), "north"))


class Pieces(unittest.TestCase):
    def test_every_trunk_piece_is_a_tree_with_an_opening_at_its_foot(self):
        recs = model_pool.records()
        pool = model_pool.pieces_of(tree_trunk.LOOK, recs)
        self.assertTrue(pool, "no installed piece draws a trunk")
        for piece in pool:
            entrance = recs[piece].get("entrance") or {}
            self.assertIn("tree", entrance.get("looks") or [], piece)
            self.assertGreater(float(entrance.get("tallest") or 0.0), 0.0, piece)
            self.assertRegex(str(recs[piece].get("what", "")), r"opening", piece)

    def test_the_pick_is_one_of_the_pool_and_stable(self):
        pool = model_pool.pieces_of(tree_trunk.LOOK)
        record = miniature("Inside a Fallen Tree")
        first = tree_trunk.piece_of(record, "north", "21052")
        self.assertIn(first, pool)
        self.assertEqual(first, tree_trunk.piece_of(record, "north", "21052"))
        self.assertEqual(tree_trunk.piece_of(miniature("Musical Garden"), "east", "21052"), "")


class Stand(unittest.TestCase):
    class Layout:
        def __init__(self, record, side):
            self.record, self.side = record, side

    def stood(self, record, side):
        layout = self.Layout(record, side)
        original = tree_trunk.ml.front_way, tree_trunk.space_schema.number_of
        tree_trunk.ml.front_way = lambda _layout, _id: {"dir": layout.side}
        tree_trunk.space_schema.number_of = lambda _layout, _id: 21052
        try:
            return tree_trunk.stand(layout, record)
        finally:
            tree_trunk.ml.front_way, tree_trunk.space_schema.number_of = original

    def test_the_trunk_is_the_space_model_as_a_hand_would_give(self):
        record = miniature("Inside a Fallen Tree")
        piece = self.stood(record, "north")
        recs = model_pool.records()
        self.assertTrue(piece)
        self.assertEqual(record["model"], recs[piece]["path"])
        self.assertTrue(record["model"].startswith("res://"))
        self.assertEqual(record["model_height"], float(recs[piece]["entrance"]["tallest"]))
        self.assertEqual(record["model_by"], tree_trunk.BY)

    def test_no_trunk_leaves_the_record_alone(self):
        record = miniature("Musical Garden")
        self.assertEqual(self.stood(record, "east"), "")
        self.assertNotIn("model", record)
        self.assertNotIn("model_by", record)


if __name__ == "__main__":
    unittest.main()
