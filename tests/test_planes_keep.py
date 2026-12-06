"""bake/planes_keep.py: every field of the planes context reaches a tile's records, and a record reaches every room it names."""
import dataclasses
import unittest

from bake import planes_keep
from bake.planes_context import PlanesContext


class Keyed(unittest.TestCase):
    def test_every_context_field_is_keyed_or_named_apart(self):
        names = {f.name for f in dataclasses.fields(PlanesContext)}
        self.assertEqual(set(planes_keep.KEYED_APART) - names, set(), "KEYED_APART names a field the context does not have")
        self.assertTrue({"crests", "saddles", "canyons"} <= set(n for n in names if n not in planes_keep.KEYED_APART))

    def test_a_record_reaches_every_room_it_names_at_any_depth(self):
        got = planes_keep.Inputs({"1", "2", "3", "9"}, (4, 4))
        got.add("pc.saddles", [{"top": "1", "crossing": "2", "members": ["3"], "seat": 0.5}])
        self.assertEqual(set(got.fields["pc.saddles"]), {"1", "2", "3"})

    def test_a_record_naming_no_room_is_read_by_every_tile(self):
        got = planes_keep.Inputs({"1"}, (4, 4))
        got.add("pc.crests", [{"line": ["77"], "rooms": {}}])
        self.assertIn("pc.crests", got.ctx)


if __name__ == "__main__":
    unittest.main()
