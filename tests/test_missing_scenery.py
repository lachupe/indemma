import unittest

from tools import missing_scenery as scenery


class MissingScenery(unittest.TestCase):
    def test_room_counts_ignore_drawn_and_parked_items_and_flag_disagreements(self):
        rows = scenery.census({"a": {"m": ["slope east", "north slope drawn as flat (DISAGREE)"],
                                      "d": ["rock"], "r": ["pillar"]},
                               "b": {"m": ["slope (sides flat)", "carved rocks"]}})
        self.assertEqual(rows, [("slope", {"a", "b"}, {"a"}), ("rock", {"b"}, set())])

    def test_distinguish_compounds_and_filter_placeholder_and_atmosphere_labels(self):
        self.assertEqual(scenery.nouns("iron railing and pier pillars south"), {"railing", "pier pillar"})
        self.assertEqual(scenery.nouns("cliff top (no face)"), {"cliff top"})
        self.assertEqual(scenery.nouns("other north"), set())
        self.assertEqual(scenery.nouns("dust light everywhere"), set())

    def test_entrance_disagreement_counts_the_requested_kind(self):
        self.assertEqual(scenery.nouns("door→slab south: double doors wood (DISAGREE)"), {"door"})
        self.assertEqual(scenery.nouns("gate→stonedoor east: hidden iron door (DISAGREE)"), {"gate"})

    def test_local_fixed_props_are_separate_from_card_noun_matches(self):
        kinds = {"post": {"decision": "none", "queue": "models"}}
        post = {"kind": "post", "fixed": "fixed", "place": "east", "verdict": "right"}
        items = {"a": {"p0": post, "p1": post}, "b": {"p0": dict(post, place="far")},
                 "c": {"p0": dict(post, fixed="loose")}, "d": {"p0": dict(post, verdict="mismap")}}
        self.assertEqual(scenery.model_candidates(items, kinds, dict.fromkeys(items)), [("post", {"a"})])
        self.assertEqual(scenery.nouns("iron railing tangled in branches"), {"railing"})
        self.assertEqual(scenery.nouns("stone pillars of a pier"), {"pier pillar"})

    def test_registry_lookup_preserves_system_and_model_routes(self):
        kinds = {"bar": {"decision": "alias", "to": "rail"}, "rail": {"decision": "system"},
                 "stone": {"decision": "none", "queue": "models"}}
        self.assertEqual(scenery.registry_status("bar", kinds), "system")
        self.assertEqual(scenery.registry_status("stone", kinds), "none / models")
        self.assertEqual(scenery.registry_status("rock", kinds), "unmatched")

    def test_top_fifty_and_water_overlap_use_distinct_room_keys(self):
        notes = {"made": "test", "rooms": {"first": {"m": ["river"] + ["item" + chr(i) + chr(j)
                                                                               for i in range(97, 103) for j in range(97, 107)]},
                                           "second": {"m": ["river", "river"]}}}
        lines = list(scenery.report(notes, {"first": "1", "second": "2"}, {}, ["1"], {"1": 7}, {}))
        self.assertIn("| river | 2 | 1 |", lines)
        self.assertEqual(sum("unmatched" in line for line in lines if line.startswith("|")), 50)
