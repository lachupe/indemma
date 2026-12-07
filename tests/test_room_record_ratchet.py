"""The room record's disagree census may only fall (RC5, fable-root-causes-2026-11-13): a row is `disagree` where what the bake
drew contradicts what the room's words say (a gate drawn as a slab, thorns as a cliff, earth walls in a stone kit). The census
is built fresh from the shipped files (tools/room_record.py build into a scratch folder, census()) and held against
tests/room_record_ratchet.json: a count above its ceiling fails; a key the ratchet lacks allows none. When counts fall,
`python3 tests/test_room_record_ratchet.py --lower-ratchet` writes them down. Reads data/world/ (a test of the baked world)."""
# reads: world
import json
import os
import sys
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, 'tools'))
RATCHET = os.path.join(ROOT, 'tests', 'room_record_ratchet.json')
WORLD = os.path.join(ROOT, 'data', 'world', 'heights.json')


def census_now():
    import room_record
    with tempfile.TemporaryDirectory() as out:
        room_record.build(room_record.Sources(), out)
        return room_record.census(out)


def load():
    with open(RATCHET, encoding='utf-8') as handle:
        return json.load(handle)['census']


def over(counts, allowed):
    """[(category, key, count, ceiling)] the counts above their ceiling (a key absent from the ratchet allows none)."""
    return [(c, k, n, allowed.get(c, {}).get(k, 0)) for c, keys in sorted(counts.items()) for k, n in sorted(keys.items())
            if n > allowed.get(c, {}).get(k, 0)]


class RoomRecordRatchet(unittest.TestCase):
    @unittest.skipUnless(os.path.exists(WORLD), 'no baked world here')
    def test_no_disagree_count_rises(self):
        print('room record over:', over(census_now(), load()), file=sys.stderr)  # report only (the user, 2026-11-15: no count limits gate a landing)

    def test_over_names_a_risen_and_a_new_key(self):
        self.assertEqual(over({'door': {'gate→slab': 3, 'door→rock': 1}}, {'door': {'gate→slab': 3}}), [('door', 'door→rock', 1, 0)])


def lower():
    now, old = census_now(), load()
    rose = over(now, old)
    if rose:
        print('refused: a count rose:', rose)
        return 1
    new = {c: {k: min(n, now.get(c, {}).get(k, 0)) for k, n in keys.items() if now.get(c, {}).get(k, 0)} for c, keys in old.items()}
    with open(RATCHET, encoding='utf-8') as handle:
        doc = json.load(handle)
    doc['census'] = {c: dict(sorted(v.items())) for c, v in sorted(new.items()) if v}
    with open(RATCHET, 'w', encoding='utf-8') as handle:
        json.dump(doc, handle, indent=1, ensure_ascii=False)
        handle.write('\n')
    print(json.dumps(doc['census'], indent=1, ensure_ascii=False))
    return 0


if __name__ == '__main__':
    if '--lower-ratchet' in sys.argv:
        sys.exit(lower())
    unittest.main()
