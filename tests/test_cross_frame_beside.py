import unittest

from bake.edges import records
from bake.side_pieces import city_ring as ring
from tests.test_edges_records import step_of, way


class AcrossMap(unittest.TestCase):
    def edges(self, spaces):
        step = step_of({"1": {"west": way(["2"])}, "2": {"north": way(["1"])}}, spaces=spaces, gap=1)
        held = records.Records(step)
        return {e["key"]: e for e in held.sides()}

    def test_a_one_face_side_on_a_frame_border_names_the_map_neighbour(self):
        edges = self.edges({"1": "a", "2": "b"})
        self.assertEqual(edges["1:east|"].get("across_map"), "2")

    def test_no_map_neighbour_is_named_inside_one_frame(self):
        edges = self.edges({"1": "a", "2": "a"})
        self.assertFalse([e for e in edges.values() if e.get("across_map")])


class AcrossStone(unittest.TestCase):
    TOWNS = {"kind": {"2": ring.STONE}, "town": {"2": "town"}, "frame": {"1": "a", "2": "b"}}

    def walled(self, edge, closure="none", record=None):
        return ring.across_stone(self.TOWNS, edge, "1", edge.get("b") or "", {"kind": closure}, record or {})

    def test_a_fence_facing_a_stone_town_across_the_border_is_walled(self):
        self.assertTrue(self.walled({"b": "", "across_map": "2"}, record={"blocker": "fence"}))
        self.assertTrue(self.walled({"b": "2", "door": {"leaf": "palisade_gate"}}))

    def test_a_side_without_a_fence_or_without_the_stone_town_is_left(self):
        self.assertFalse(self.walled({"b": "", "across_map": "2"}, record={"blocker": "rock"}))
        self.assertFalse(self.walled({"b": ""}, closure="fence"))


if __name__ == "__main__":
    unittest.main()
