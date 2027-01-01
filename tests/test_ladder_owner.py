import unittest

from tests import test_way_placement as placement


class LadderOwner(unittest.TestCase):
    def ways(self, text="In the far northwestern corner of the room, you can just make out a ladder leading up.", **item):
        ways = placement.PairedPlacement().ways(low=text)
        self.item = dict(prop="ladder@northwest", origin="reading", source="prop", n=1, evidence='reading: ladder "make out a ladder"')
        self.item.update(item)
        self.patch = ways.w.resolve("1")
        self.patch["baked_props"] = [self.item]
        return ways

    def test_one_way_owns_the_matched_prop(self):
        ways = self.ways("There is a stepladder-shaped stain. In the northwest corner you can make out a ladder leading up.")
        self.assertEqual(ways.records("1")["up"]["owns_prop"], self.item["prop"])
        self.assertNotIn("owns_prop", ways.records("2")["down"])
        self.assertNotIn("by_place", self.item)

    def test_no_linked_opening_means_no_owner(self):
        ways = self.ways()
        ways.placed_ways("2")["down"]["no_opening"] = True
        self.assertNotIn("owns_prop", ways.records("1")["up"])

    def test_secret_on_either_end(self):
        for rid, direction in (("1", "up"), ("2", "down")):
            ways = self.ways()
            ways.w.catalogue.exits_of(rid)[direction]["door_flags"] = ["HIDDEN"]
            self.assertNotIn("owns_prop", ways.records("1")["up"])

    def test_authored_or_distinct_object(self):
        for key, value in (("origin", "hand"), ("at", [1, 2]), ("prop", "ladder@northeast"), ("n", 2),
                           ("evidence", 'reading: ladder "spare ladder"'), ("evidence", 'reading: ladder "make out a ladder" (portable)')):
            with self.subTest(key=key):
                self.assertNotIn("owns_prop", self.ways(**{key: value}).records("1")["up"])
        ways = self.ways()
        self.patch["place"] = {"baked:ladder@northwest#0": {"at": [-3, 5]}}
        self.assertNotIn("owns_prop", ways.records("1")["up"])

    def test_ambiguous_description_or_props(self):
        ways = self.ways("In the northwest corner you can make out a ladder leading up. A second ladder lies on the floor.")
        self.assertNotIn("owns_prop", ways.records("1")["up"])
        ways = self.ways()
        self.patch["baked_props"].append(dict(self.item))
        self.assertNotIn("owns_prop", ways.records("1")["up"])

    def test_quote_must_cover_the_actual_ladder(self):
        ways = self.ways("In the northwest corner stands a wooden ladder leading up beside a stepladder.", evidence='reading: ladder "stepladder"')
        self.assertNotIn("owns_prop", ways.records("1")["up"])
