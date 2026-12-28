"""The released props (release step props, as overlay.var holds them) draw a heap as stone rubble only where its own words allow it (FIX.1472;
the registry row prop.heap, bake/props/decide.py heap_matter): a heap whose words name refuse and no stone is bones or nothing, never a stone
rubble heap. The words are the item's own quote and what, as its evidence records them. Red until the props bake after FIX.1472."""
# reads: world
import os
import re
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, 'tools'))
sys.path.insert(0, ROOT)
from bake.props import decide as pb  # noqa: E402
from bake.props import released  # noqa: E402
from bake.props.pieces import NoProps  # noqa: E402

EVIDENCE = re.compile(r'^reading: [^"]*"([^"]*)"(?: \((.*)\))?')


def own_words(item):
    found = EVIDENCE.match(str(item.get('evidence', '')))
    if not found:
        return None
    quote, detail = found.group(1), found.group(2) or ''
    where = str(item.get('where', '') or '')
    if where and detail.endswith(where):
        detail = detail[:-len(where)].rstrip('; ')
    return {'what': detail, 'e': quote}


class HeapLayer(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        try:
            cls.rooms = released.rooms()
        except (OSError, NoProps) as error:
            raise unittest.SkipTest('no map here') from error

    def test_a_mess_of_refuse_is_no_stone_heap_in_any_room(self):
        wrong = []
        for key, room in self.rooms.items():
            for item in room['baked_props']:
                if item.get('origin') != 'reading' or pb.kind_of(item['prop']) != 'rubble':
                    continue
                words = own_words(item)
                if words and pb.heap_matter(words):
                    wrong.append((key, words['what']))
        rooms = sorted({key for key, _ in wrong})
        self.assertEqual(wrong, [], 'heaps of refuse drawn as stone rubble in %d rooms (NEEDS BAKE): %s' % (len(rooms), rooms[:12]))


if __name__ == '__main__':
    unittest.main()
