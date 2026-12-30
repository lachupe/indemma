"""tools/exits_census.py (FEAT.142 package 0) on a small synthetic map: the classification rules, not the map's counts.
Each case is one exit whose class follows from the two rooms' terrains, the flags, the direction, the space it crosses
into and the reading's exit kind; plus the place-type words by whole word and the census-wide totals."""

import os
import sys
import tempfile
import unittest

sys.path.insert(0, os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "tools"))

import exits_census as census  # noqa: E402
import map_import  # noqa: E402

OPP = census.OPP


class MapFixture:
    """A tiny MMapper XML and the matching exits_today.gd dump."""

    def __init__(self):
        self.rooms = {}
        self.exits = []
        self.today = {"rooms": {}, "spaces": {}}

    def room(self, rid, terrain, name=None, x=0, y=0, z=0, space="", deathtrap=False):
        self.rooms[str(rid)] = (name or "Room %s" % rid, terrain, x, y, z)
        self.today["rooms"][str(rid)] = {"space": space, "deathtrap": deathtrap, "exits": {}, "sides": {}}

    def exit(self, a, d, b, xf=("EXIT",), df=(), name="", back=True, back_df=None):
        self.exits.append((str(a), d, str(b), list(xf), list(df), name))
        if back:
            self.exits.append((str(b), OPP[d], str(a), list(xf), list(df if back_df is None else back_df), name))

    def space(self, sid, name="", kind="", family="space", parent=""):
        self.today["spaces"][sid] = {"name": name, "kind": kind, "family": family, "parent": parent}

    def xml(self):
        out = ['<map>']
        for rid, (name, terrain, x, y, z) in self.rooms.items():
            out.append('<room id="%s" name="%s"><terrain>%s</terrain><area>Test</area><coord x="%d" y="%d" z="%d"/>'
                       % (rid, name, terrain, x, y, z))
            for a, d, b, xf, df, door in self.exits:
                if a != rid:
                    continue
                out.append('<exit dir="%s"%s><to>%s</to>%s%s</exit>' % (
                    d, (' doorname="%s"' % door) if door else "", b,
                    "".join("<exitflag>%s</exitflag>" % f for f in xf),
                    "".join("<doorflag>%s</doorflag>" % f for f in df)))
            out.append('</room>')
        out.append('</map>')
        return "\n".join(out)

    def rows(self, reads=None, ledges=(), steps=None):
        with tempfile.NamedTemporaryFile("w", suffix=".xml", delete=False, encoding="utf-8") as f:
            f.write(self.xml())
            path = f.name
        try:
            seed = map_import.fresh_seed(path)
            rooms = census.load_map(seed)
        finally:
            os.unlink(path)
            import shutil
            shutil.rmtree(seed, ignore_errors=True)
        rows = census.build_rows(rooms, self.today, {}, steps or {}, {frozenset(p) for p in ledges}, reads or {})
        return {(r["from"], r["dir"]): r for r in rows}


class ClassifyRules(unittest.TestCase):
    def test_doors_by_the_ground_either_side(self):
        m = MapFixture()
        m.room(1, "CITY"); m.room(2, "INDOORS"); m.room(3, "FIELD"); m.room(4, "INDOORS")
        m.room(5, "HILLS"); m.room(6, "TUNNEL"); m.room(7, "CITY")
        m.exit(1, "north", 2, xf=("EXIT", "DOOR"), name="door")
        m.exit(3, "north", 4, xf=("EXIT", "DOOR"), name="door")
        m.exit(5, "north", 6, xf=("EXIT", "DOOR"), name="boulder")
        m.exit(1, "east", 7, xf=("EXIT", "DOOR"), name="gate")
        rows = m.rows()
        self.assertEqual(rows[("1", "north")]["class"], "door-street-to-building")
        self.assertEqual(rows[("2", "south")]["class"], "door-street-to-building")
        self.assertEqual(rows[("3", "north")]["class"], "door-land-to-house-or-hut")
        self.assertEqual(rows[("5", "north")]["class"], "door-cave-mouth")
        self.assertEqual(rows[("1", "east")]["class"], "gate-in-town")

    def test_secret_goes_by_the_hidden_flag(self):
        m = MapFixture()
        m.room(1, "TUNNEL"); m.room(2, "TUNNEL"); m.room(3, "FOREST"); m.room(4, "FIELD")
        m.exit(1, "north", 2, xf=("EXIT", "DOOR"), df=("HIDDEN",), name="rock")
        m.exit(3, "north", 4, xf=("EXIT", "DOOR"), df=("HIDDEN",), name="bushes")
        m.exit(1, "up", 3, xf=("EXIT", "DOOR"), df=("HIDDEN",), name="trapdoor")
        rows = m.rows()
        self.assertEqual(rows[("1", "north")]["secret"], "yes")
        self.assertEqual(rows[("1", "north")]["class"], "secret-underground")
        self.assertEqual(rows[("3", "north")]["class"], "secret-thicket")
        self.assertEqual(rows[("1", "up")]["class"], "secret-hatch-or-shaft")

    def test_hidden_without_door_flag_is_secret_and_counted(self):
        m = MapFixture()
        m.room(1, "FIELD"); m.room(2, "FIELD")
        m.exit(1, "north", 2, xf=("EXIT",), df=("HIDDEN",))
        rows = m.rows()
        row = rows[("1", "north")]
        self.assertEqual(row["secret"], "yes")
        self.assertTrue(census.hidden_no_door(row))
        self.assertEqual(census.totals(list(rows.values()))["hidden_no_door_flag"], 2)

    def test_one_way_and_deathtrap_and_stub(self):
        m = MapFixture()
        m.room(1, "FIELD"); m.room(2, "FIELD"); m.room(3, "FIELD", deathtrap=True)
        m.exit(1, "north", 2, back=False)
        m.exit(1, "east", 3)
        rows = m.rows()
        self.assertEqual(rows[("1", "north")]["one_way"], "yes")
        self.assertEqual(rows[("1", "east")]["one_way"], "")
        self.assertEqual(rows[("1", "east")]["class"], "into-deathtrap")
        self.assertEqual(census.totals(list(rows.values()))["one_way"], 1)

    def test_vertical_ways_by_reading_and_ground(self):
        m = MapFixture()
        m.room(1, "FIELD"); m.room(2, "TUNNEL", z=-1); m.room(3, "WATER"); m.room(4, "UNDERWATER", z=-1)
        m.room(5, "INDOORS"); m.room(6, "INDOORS", z=1)
        m.exit(1, "down", 2)
        m.exit(3, "down", 4)
        m.exit(5, "up", 6)
        m.exit(1, "east", 5, xf=("EXIT", "CLIMB"))
        rows = m.rows(reads={"5": {"up": {"kind": "stairs"}}})
        self.assertEqual(rows[("1", "down")]["class"], "cave-mouth-vertical")
        self.assertEqual(rows[("1", "down")]["dz"], "-1")
        self.assertEqual(rows[("3", "down")]["class"], "dive-water-to-underwater")
        self.assertEqual(rows[("5", "up")]["class"], "stairs-indoors")
        self.assertEqual(rows[("1", "east")]["class"], "climb-across-outdoors")

    def test_crossing_into_a_space_is_an_instance_by_its_rooms_place_type(self):
        m = MapFixture()
        m.space("s1", name="The tower", kind="house")
        m.room(1, "FIELD"); m.room(2, "INDOORS", name="A small barn", space="s1")
        m.room(3, "INDOORS", name="The hayloft of a barn", space="s1")
        m.exit(1, "north", 2, xf=("EXIT", "DOOR"), name="door")
        m.exit(2, "up", 3)
        rows = m.rows()
        self.assertEqual(rows[("1", "north")]["crosses"], "in")
        self.assertEqual(rows[("2", "south")]["crosses"], "out")
        # The rooms say barn, the space's name says tower: the rooms decide.
        self.assertEqual(rows[("1", "north")]["class"], "instance-outbuilding")
        self.assertEqual(rows[("2", "up")]["crosses"], "")


class PlaceWords(unittest.TestCase):
    def test_whole_words_only(self):
        self.assertEqual(census.name_place(["A well-kept farmhouse"]), "")
        self.assertEqual(census.name_place(["A towering forest path"]), "")
        self.assertEqual(census.name_place(["The old well"]), "well-sewer")
        self.assertEqual(census.name_place(["Inside the tower"]), "tower")

    def test_most_rooms_decide(self):
        names = ["The Hall of Heroes", "A side hall", "Inside the temple", "The temple's altar", "The inn's cellar"]
        self.assertEqual(census.name_place(names), "temple")

    def test_one_name_among_many_is_no_place(self):
        names = ["The Old Forest"] * 9 + ["A drain under the hedge"]
        self.assertEqual(census.name_place(names), "")

    def test_space_name_only_when_rooms_say_nothing(self):
        spaces = {"s": {"name": "The tower of the hill", "kind": "house", "family": "space"}}
        self.assertEqual(census.place_type("s", spaces, {}, {"s": ["A kitchen", "A hallway"]}), "tower")
        self.assertEqual(census.place_type("s", spaces, {}, {"s": ["A cosy smial", "A hallway"]}), "hobbit-hole")


if __name__ == "__main__":
    unittest.main()
