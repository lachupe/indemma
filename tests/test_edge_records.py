"""bake/edges/edge_records.py: a way record's two rooms, a one-face record's (FIX.833) included."""
import os
import sys
import unittest

sys.path.insert(0, os.path.join(os.path.dirname(__file__), '..'))
from bake.planes import instance_rules
from bake.edges import edge_records  # noqa: E402


class RoomsOf(unittest.TestCase):
    def test_a_pair_and_a_one_face_record(self):
        self.assertEqual(edge_records.rooms_of({'a': '1', 'b': '2'}), ('1', '2'))
        self.assertEqual(edge_records.rooms_of({'a': '1', 'far': '2', 'bent': True}), ('1', '2'))
        self.assertIsNone(edge_records.rooms_of({'a': '1'}))

    def test_a_bent_exit_into_a_space_is_a_way_in(self):
        edge = {'a': '1', 'far': '2', 'bent': True, 'exit_a': True, 'dir_a': 'east', 'key': '1:east|',
                'portal': {'space': 'space:x', 'face': 'a'}}
        ways = instance_rules.space_ways({'edges': [edge]}, {'space:x': {2}})
        self.assertEqual([(w[2], w[3], w[4]) for w in ways['space:x']], [(1, 2, 'e')])


if __name__ == '__main__':
    unittest.main()
