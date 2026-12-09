import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, 'tools'))
import readings_contradictions as rc  # noqa: E402


def room(name, exits=None, doors=()):
    return {'name': name, 'area': 'the Downs', 'exs': exits or {}, 'door': {d: 'door' for d in doors}}


def rel(a, kind, b, conf=0.9):
    return {'a': 'k%d' % a, 'rel': kind, 'b': 'k%d' % b, 'conf': conf, 'quote': 'words', 'size': None}


class Heights(unittest.TestCase):
    def setUp(self):
        self.mm = {i: room('Room %d' % i) for i in range(1, 8)}
        self.index = {'k%d' % i: i for i in self.mm}
        self.layout = {'1': ['', '', '', 0, '', False], '2': ['', '', '', 0, '', False], '3': ['', '', '', 1, '', False],
                       '4': ['space:x', '', '', 0, '', False], '5': ['space:x', '', '', 0, '', False],
                       '6': ['', '', '', 0, '', False]}
        self.h_rel = {'1': 10.0, '2': 12.0, '3': 10.0, '6': 10.2}

    def judge(self, *relations):
        rows, counts = rc.height_rows([{'id': 'g', 'relations': list(relations)}], self.mm, self.index, self.layout, self.h_rel)
        return {(row['high'], row['low']): row['verdict'] for row in rows}, counts

    def test_outdoor_rooms_on_one_storey_are_judged_by_the_solved_heights(self):
        rows, counts = self.judge(rel(1, 'above', 2), rel(2, 'above', 1), rel(6, 'below', 1))
        self.assertEqual(rows, {(1, 2): 'reversed', (1, 6): 'flat'})
        self.assertEqual(counts['agrees'], 1)

    def test_storeys_decide_before_heights(self):
        rows, _ = self.judge(rel(1, 'above', 3), rel(3, 'above', 2))
        self.assertEqual(rows, {(1, 3): 'reversed'})

    def test_what_cannot_be_judged_is_counted_not_reported(self):
        rows, counts = self.judge(rel(4, 'above', 5), rel(1, 'above', 4), rel(1, 'above', 7), rel(1, 'above', 2, conf=0.4))
        self.assertEqual(rows, {})
        self.assertEqual((counts['one storey'], counts['two frames'], counts['not drawn']), (1, 1, 1))

    def test_a_wall_in_the_words_is_listed_only_over_an_open_exit(self):
        self.mm[1] = room('Room 1', {'n': [2], 'e': [3]}, doors=('e',))
        groups = [{'id': 'g', 'relations': [rel(1, 'wall_between', 2), rel(1, 'wall_between', 3), rel(1, 'wall_between', 6)]}]
        self.assertEqual([(row['a'], row['b'], row['ways']) for row in rc.wall_rows(groups, self.mm, self.index)], [(1, 2, ['n'])])


if __name__ == '__main__':
    unittest.main()
