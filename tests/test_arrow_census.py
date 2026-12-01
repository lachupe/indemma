"""tools/arrow_census.py on small fixtures (TODO S-2 / R.4, 2026-10-10): the Dunland village's slot miniature brings
its arrows to 0, a one-room squeeze is moved or squashed, a one-way way is left with its reason, the displaced cut."""

import os
import sys
import unittest

sys.path.insert(0, os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "tools"))

import arrow_census as census  # noqa: E402

OPPOSITE = {"north": "south", "south": "north", "east": "west", "west": "east", "up": "down", "down": "up"}


class Fixture:
    def __init__(self):
        self.rooms = {}

    def room(self, rid, x, y, z=0, area="Test"):
        self.rooms[str(rid)] = {"name": "Room %s" % rid, "key": "mume:%s" % rid, "area": area, "terrain": "FIELD",
                                "mm": [x, y, z], "cell": [x, y, z], "frame": "", "space": "", "maze": False,
                                "ways": []}

    def way(self, a, direction, b, how, back=True, flags=("EXIT",)):
        self.rooms[str(a)]["ways"].append([direction, str(b), how, list(flags)])
        if back:
            self.rooms[str(b)]["ways"].append([OPPOSITE[direction], str(a), how, list(flags)])

    def chain(self, ids, y):
        """A row of rooms west to east at y, joined: the world's body."""
        for n, rid in enumerate(ids):
            self.room(rid, n, y)
            if n:
                self.way(ids[n - 1], "east", rid, "touch")

    def dump(self):
        return {"map": "fixture", "rooms": self.rooms, "spaces": {}, "claims": []}


class VillageTest(unittest.TestCase):
    def test_slot_miniature_brings_arrows_to_zero(self):
        f = Fixture()
        # The world round the slot (320,-202): By the Gate's row north of it, the stream's row south of it, joined
        # at their west end.
        gate = {x: (13784 if x == 320 else 900 + x - 316) for x in range(316, 324)}
        stream = {x: (13774 if x == 320 else 950 + x - 316) for x in range(316, 324)}
        for x in range(316, 324):
            f.room(gate[x], x, -201)
            f.room(stream[x], x, -203)
            if x > 316:
                f.way(gate[x - 1], "east", gate[x], "touch")
                f.way(stream[x - 1], "east", stream[x], "touch")
        f.room(970, 316, -202)
        f.way(gate[316], "south", 970, "touch")
        f.way(970, "south", stream[316], "touch")
        # The village drawn four cells east, joined only by arrows.
        f.room(13789, 324, -204, area="Dunland")
        f.room(13788, 324, -205, area="Dunland")
        f.room(13787, 325, -205, area="Dunland")
        f.way(13789, "south", 13788, "touch")
        f.way(13788, "east", 13787, "touch", flags=("DOOR", "EXIT"))
        f.way(13784, "south", 13789, "arrow", flags=("DOOR", "EXIT"))
        f.way(13774, "north", 13788, "arrow")
        c = census.Census(f.dump())
        self.assertEqual(len(c.arrows()), 4)
        self.assertEqual({c.cause(w) for w in c.arrows()}, {"displaced part"})
        found = c.find()["candidates"]
        village = [x for x in found if {"13789", "13788", "13787"} <= set(x["rooms"])]
        self.assertTrue(village, found)
        best = village[0]
        self.assertEqual(best["class"], "a")
        self.assertEqual(best["cells"]["slot"], [[320, -202, 0]])
        self.assertEqual((best["arrows_before"], best["arrows_after"]), (4, 0))
        self.assertEqual(best["spec"]["spaces"]["space:map:13787"]["display"], "miniature")
        left = census.left_over(c, found)
        self.assertEqual(sum(v["count"] for v in left.values()), 0)
        overlay = census.scratch_overlay(c, found)
        self.assertIn("space:mume:13787", overlay["spaces"])


class SqueezeTest(unittest.TestCase):
    def build(self, middle_taken: bool):
        f = Fixture()
        f.chain([str(i) for i in range(1, 7)], -1)
        f.room(100, 0, 0)
        f.way(1, "north", 100, "touch")
        if middle_taken:
            f.room(101, 1, 0)
            f.way(2, "north", 101, "touch")
        f.room(102, 2, 0)
        f.way(100, "east", 102, "arrow")
        return census.Census(f.dump())

    def test_one_room_jump_over_a_room_is_squashed(self):
        c = self.build(True)
        self.assertEqual({c.cause(w) for w in c.arrows()}, {"squeeze"})
        found = c.find()["candidates"]
        self.assertTrue(found)
        best = found[0]
        self.assertIn(best["class"], ("c", "d"))
        self.assertEqual(best["class"], "c")
        self.assertEqual(best["rooms"], ["102"])
        self.assertEqual(best["shares_with"], "101")
        self.assertEqual(best["arrows_after"], 0)
        sizes = [m["size"] for m in best["spec"]["rooms"]]
        self.assertEqual(sizes, [[0.5, 1.0], [0.5, 1.0]])

    def test_one_room_jump_over_a_free_cell_is_a_move(self):
        c = self.build(False)
        best = c.find()["candidates"][0]
        self.assertEqual(best["class"], "d")
        self.assertEqual(best["rooms"], ["102"])
        self.assertEqual(best["cells"], {"102": [1, 0, 0]})
        self.assertEqual(best["arrows_after"], 0)


class ApplyTest(unittest.TestCase):
    """The apply step (S-2 step 2, the user: "Ship the fix, skip the doubtful for now"): a candidate the client
    confirms goes into the hand spec with its id, arrows and undo; a doubtful one (a one-room jump) and a held one
    stay out; a published candidate is kept only while it still holds."""

    def build(self, middle_taken: bool):
        f = Fixture()
        f.chain([str(i) for i in range(1, 7)], -1)
        f.room(100, 0, 0)
        f.way(1, "north", 100, "touch")
        if middle_taken:
            f.room(101, 1, 0)
            f.way(2, "north", 101, "touch")
        f.room(102, 2, 0)
        f.way(100, "east", 102, "arrow")
        return f

    def after(self, f, cell):
        """The client's dump with the candidate applied: 102 at `cell`, the arrows gone."""
        import copy
        later = copy.deepcopy(f.dump())
        later["rooms"]["102"]["cell"] = list(cell)
        for r in later["rooms"].values():
            r["ways"] = [[d, t, "touch" if how == "arrow" else how, fl] for d, t, how, fl in r["ways"]]
        return later

    def test_a_confirmed_move_is_written_with_its_evidence(self):
        f = self.build(False)
        c = census.Census(f.dump())
        found = c.find()["candidates"]
        best = found[0]
        best["id"] = "A001"
        later = self.after(f, [1, 0, 0])
        census.check(c, [best], later)
        self.assertEqual(best["client_after"]["verdict"], "as proposed")
        self.assertEqual(census.still_holds(c, best), "")
        out = census.apply_spec(c, [best], later)
        self.assertEqual([a["id"] for a in out["accepted"]], ["A001"])
        (line,) = out["spec"]["rooms"]
        self.assertEqual(line["room"], "map:102")
        self.assertIn("arrow:A001", line["evidence"])
        self.assertIn("100 east->102", line["evidence"])
        self.assertIn("undo:", line["evidence"])
        held = census.apply_spec(c, [best], later, {"A001": "wants a look"})
        self.assertEqual(held["spec"]["rooms"], [])
        self.assertIn("wants a look", held["held"][0]["reason"])

    def test_a_one_room_jump_is_doubtful_and_held(self):
        f = self.build(True)
        c = census.Census(f.dump())
        best = c.find()["candidates"][0]
        best["id"] = "A001"
        later = self.after(f, [2, 0, 0])
        census.check(c, [best], later)
        out = census.apply_spec(c, [best], later)
        self.assertEqual(out["accepted"], [])
        self.assertIn("doubtful", out["held"][0]["reason"])

    def test_a_candidate_whose_room_moved_no_longer_holds(self):
        f = self.build(False)
        best = census.Census(f.dump()).find()["candidates"][0]
        f.rooms["102"]["cell"] = [3, 0, 0]
        self.assertIn("stands at", census.still_holds(census.Census(f.dump()), best))

    def test_a_move_that_parts_a_special_way_breaks_it(self):
        f = self.build(False)
        f.room(103, 2, 1)
        f.way(102, "north", 103, "odd", flags=("SPECIAL", "EXIT"))
        c = census.Census(f.dump())
        best = [x for x in c.find()["candidates"] if x["rooms"] == ["102"]][0]
        self.assertEqual([(w[0], w[2]) for w in census.breaks(c, best)], [("102", "103"), ("103", "102")])


class OneWayTest(unittest.TestCase):
    def test_one_way_is_left_with_its_reason(self):
        f = Fixture()
        f.chain([str(i) for i in range(1, 9)], 0)
        f.room(200, 7, 1)
        f.way(8, "north", 200, "touch")
        f.room(201, 7, 2)
        f.way(200, "north", 201, "touch")
        # A one-way way from the row's west end to the far room: no way back.
        f.way(1, "north", 201, "arrow", back=False)
        c = census.Census(f.dump())
        (arrow,) = c.arrows()
        self.assertEqual(c.cause(arrow), "one-way")
        found = c.find()["candidates"]
        self.assertFalse(found)
        left = census.left_over(c, found)
        self.assertEqual(left["one-way"]["count"], 1)
        self.assertIn("one-way", left["one-way"]["reason"])


class FlattenedStoreyTest(unittest.TestCase):
    """The user, 2026-10-11: "If direction says up, it is up". A house whose upper floor MMapper drew beside its
    ground floor on one storey: the way up is a flattened_storey, and the stack proposal moves the upper floor onto the
    ground floor's footprint one storey up."""

    def house(self, how):
        f = Fixture()
        for rid, x in (("1", 0), ("2", 1)):
            f.room(rid, x, 0)
            f.rooms[rid]["terrain"] = "INDOORS"
        for rid, x in (("3", 4), ("4", 5)):
            f.room(rid, x, 0)
            f.rooms[rid]["terrain"] = "INDOORS"
        f.way("1", "east", "2", "touch")
        f.way("3", "east", "4", "touch")
        f.way("1", "up", "3", how)
        return f

    def test_flattened_storey_is_found_and_stacked(self):
        c = census.Census(self.house("arrow").dump())
        (up, down) = [w for w in c.arrows()]
        self.assertEqual(c.cause(up), "flattened_storey")
        self.assertEqual(c.cause(down), "flattened_storey")
        (stack,) = c.stack_proposals()
        self.assertEqual((stack["lower"], stack["upper"], stack["kind"], stack["indoor"]), ("1", "3", "stack", True))
        self.assertEqual(stack["rooms"]["3"]["at"], [0, 0, 1])
        self.assertEqual(stack["rooms"]["4"]["at"], [1, 0, 1])
        self.assertEqual(stack["clashes"], {})
        self.assertEqual(stack["mirrored"], ["4"])

    def test_up_drawn_beside_without_an_arrow_is_a_defect(self):
        f = self.house("touch")
        c = census.Census(f.dump())
        table = census.census_table(c)
        self.assertEqual(table["arrows"], 0)
        self.assertEqual(table["vertical_beside"], {"step_reach": 2})
        self.assertEqual(table["vertical_beside_by_cause"], {"flattened_storey": 2})
        self.assertEqual(table["defects"], 2)

    def test_a_stair_over_its_room_is_no_defect(self):
        f = Fixture()
        f.room("1", 0, 0)
        f.room("3", 0, 0, z=1)
        f.way("1", "up", "3", "touch")
        c = census.Census(f.dump())
        self.assertEqual(census.census_table(c)["vertical_beside"], {})
        self.assertEqual(c.stack_proposals(), [])


class DisplacedTest(unittest.TestCase):
    def test_cut_two_catches_a_one_cell_gap(self):
        f = Fixture()
        f.chain(["1", "2", "3", "4"], 0)
        f.room("5", 6, 0)
        f.room("6", 7, 0)
        f.way("4", "east", "5", "arrow")
        f.way("5", "east", "6", "touch")
        ten = census.displaced(f.rooms, 10)
        two = census.displaced(f.rooms, 2)
        self.assertEqual(ten["patches"], [])
        self.assertEqual(len(two["patches"]), 1)
        patch = two["patches"][0]
        self.assertEqual((patch["rooms"], patch["depth"]), (2, 1))


if __name__ == "__main__":
    unittest.main()
