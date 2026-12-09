"""Checks the cloud room heights' tools (tools/readings_cloud/) on a small made-up map: the word search's
classes, the guard that drops rooms under the sky, a told height tied to the room against one tied to a door or a
statue, the halls, the checker's refusal of a wrong quote and an unknown key, and the proposals' table.

    python3 -m unittest tests/test_room_heights.py
"""
# reads: world
import os
import sys
import tempfile
import unittest

ROOT = os.path.join(os.path.dirname(__file__), "..")
sys.path.insert(0, os.path.join(ROOT, "tools", "readings_cloud"))
import check_heights as ch  # noqa: E402
import find_candidates as fc  # noqa: E402
import propose_heights as ph  # noqa: E402
sys.path.insert(0, os.path.join(ROOT, "tools"))
import map_import  # noqa: E402

ROOMS = [
    (1, "Great Hall", "INDOORS", "The vaulted ceiling is lost in the darkness. This room is at least sixty feet high.", {"east": (2, False)}),
    (2, "Eastern End of the Great Hall", "INDOORS", "Benches stand along the walls here.", {"west": (1, False), "east": (3, True)}),
    (3, "Cellar", "TUNNEL", "A door ten feet high stands in the wall. You must stoop under the low ceiling.", {"west": (2, True), "south": (5, False)}),
    (4, "Mountain Path", "MOUNTAINS", "You must crawl under a low roof of rock, a huge cavern of cloud about sixty feet high.", {}),
    (5, "Gallery", "INDOORS", "A statue twenty feet tall stands here.", {"north": (3, False)}),
    (6, "Kitchen", "INDOORS", "Spiders crawl over the walls. Smoke rises up the chimney above the fire.", {}),
]


def world():
    lines = ['<?xml version="1.0" encoding="UTF-8"?>', '<map type="mmapper2xml" version="1.0.0">']
    for i, name, terrain, text, exits in ROOMS:
        lines.append('<room id="%d" server_id="%d" name="%s"><terrain>%s</terrain><coord x="%d" y="0" z="0"/>' % (i, 100 + i, name, terrain, i))
        for side, (to, door) in exits.items():
            lines.append('<exit dir="%s">%s<to>%d</to></exit>' % (side, '<exitflag>DOOR</exitflag>' if door else '', to))
        lines.append('<description>%s</description></room>' % text)
    lines.append('</map>')
    with tempfile.NamedTemporaryFile('w', suffix='.xml', delete=False, encoding='utf-8') as handle:
        handle.write('\n'.join(lines))
    seed = map_import.fresh_seed(handle.name)
    try:
        return fc.World(seed, readings='', found='')
    finally:
        import shutil
        os.unlink(handle.name)
        shutil.rmtree(seed, ignore_errors=True)


def record(**changes):
    out = {"hall": "h1", "rooms": ["mume:101", "mume:102"], "ceiling": "very_high", "height_m": 18.3,
           "height_words": "at least sixty feet high", "span": "hall", "width": "", "basis": "stated",
           "quotes": [{"room": "mume:101", "text": "This room is at least sixty feet high"}], "doubts": [], "reader": "test"}
    out.update(changes)
    return out


class RoomHeights(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.world = world()
        cls.rows, cls.stats = fc.build(cls.world)
        cls.by_room = {int(r['room']): r for r in cls.rows}

    def test_classes(self):
        self.assertEqual(self.by_room[1]['classes'], 'HIGH MEASURED')
        self.assertEqual(self.by_room[3]['classes'], 'LOW MEASURED')
        self.assertEqual(self.by_room[5]['classes'], 'MEASURED')
        kept, _ = fc.matches_of('', 'This vast cavern echoes. Above you a shaft leads up. The hall is open to the sky.')
        self.assertEqual({m['class'] for m in kept}, {'VAST', 'SHAFT', 'OPEN_SKY'})
        kept, _ = fc.matches_of('', 'The walls are low but the ceiling rises into a dome.')
        self.assertNotIn('LOW', {m['class'] for m in kept})

    def test_guards(self):
        self.assertNotIn(4, self.by_room)                       # under the sky: counted, dropped
        self.assertEqual(self.stats['dropped_outdoor']['LOW'], 1)
        self.assertEqual(self.stats['dropped_outdoor']['MEASURED'], 1)
        self.assertNotIn(6, self.by_room)                       # spiders crawl, a hearth's chimney
        self.assertTrue(any('crawls' in k for k in self.stats['guarded']))
        self.assertTrue(any('chimney' in k for k in self.stats['guarded']))

    def test_what_a_height_is_tied_to(self):
        self.assertEqual(self.by_room[1]['noun'], 'room:room')
        self.assertEqual(self.by_room[3]['noun'], 'thing:door')
        self.assertEqual(self.by_room[5]['noun'], 'thing:statue')
        self.assertEqual(self.by_room[5]['tier'], 4)            # a thing's height alone is no tall room

    def test_halls(self):
        halls = self.stats['halls']
        self.assertEqual(halls['h1'], [1, 2])                   # one name less its "eastern end of"
        self.assertEqual(halls['h3'], [3])                      # a door, and another name
        self.assertEqual(self.by_room[1]['order'], 1)
        text = fc.json.dumps(fc.bundle(self.world, 'h1', halls['h1'], self.stats['found']))
        self.assertIn('Benches stand along the walls', text)
        self.assertIn('Cellar', text)                           # the neighbour, in full

    def test_check(self):
        halls = self.stats['halls']
        self.assertEqual(ch.check(self.world, halls, record()), [])
        wrong = ch.check(self.world, halls, record(quotes=[{"room": "mume:101", "text": "This room is sixty feet high"}]))
        self.assertTrue(any('is not in the text' in p for p in wrong), wrong)
        unknown = ch.check(self.world, halls, record(quotes=[{"room": "mume:999", "text": "This room is at least"}]))
        self.assertTrue(any('not a room of the map' in p for p in unknown), unknown)
        self.assertTrue(ch.check(self.world, halls, record(rooms=["mume:101"])))
        self.assertTrue(ch.check(self.world, halls, record(hall="h77")))
        name_only = ch.check(self.world, halls, record(height_m=None, height_words="", quotes=[{"room": "mume:102", "text": "the Great Hall"}]))
        self.assertTrue(any('name alone' in p for p in name_only), name_only)
        self.assertTrue(any('is not high' in p for p in ch.check(self.world, halls, record(ceiling="high"))))
        split = record(span="room", at=["mume:101"], doubts=["The east end says nothing."], others=[
            {"rooms": ["mume:102"], "ceiling": "ordinary", "basis": "none", "why": "benches", "quotes": []}])
        self.assertEqual(ch.check(self.world, halls, split), [])
        self.assertTrue(ch.check(self.world, halls, dict(split, doubts=[])))

    def test_proposals(self):
        self.assertEqual(ph.rise_of('very_high', 18.3), (14.0, True))       # a told height, clamped under the camera
        self.assertEqual(ph.rise_of('high', 6.1), (3.0, False))
        self.assertEqual(ph.rise_of('high', None), (ph.RISE['high'], False))
        self.assertEqual(ph.rise_of('crawl', 1.2), (None, False))           # lower than the default: no number
        rooms = ph.proposals(self.world, [record()])
        self.assertEqual(rooms['mume:101']['ceiling_rise'], 14.0)
        self.assertEqual(rooms['mume:102']['ceiling_rise'], 14.0)           # a hall takes one value
        self.assertEqual(rooms['mume:101']['ceiling']['told_m'], 18.3)
        low = {"hall": "h3", "rooms": ["mume:103"], "ceiling": "low", "height_m": None, "height_words": "", "span": "hall",
               "width": "", "basis": "stated", "quotes": [{"room": "mume:103", "text": "stoop under the low ceiling"}],
               "doubts": [], "reader": "test"}
        self.assertEqual(ch.check(self.world, self.stats['halls'], low), [])
        rooms = ph.proposals(self.world, [low])
        self.assertNotIn('ceiling_rise', rooms['mume:103'])
        self.assertIs(rooms['mume:103']['ceiling']['drawable'], False)
        self.assertIn('not drawable yet', ph.summary(self.world, [record(), low], rooms, self.stats['found']))
        for value in ph.RISE.values():
            self.assertTrue(value is None or ph.RISE_KNOB[0] <= value <= ph.RISE_KNOB[1])


if __name__ == "__main__":
    unittest.main()
