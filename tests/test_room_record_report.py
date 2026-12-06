"""tools/room_record_report.py and the `none` routing of tools/discover.py, on made-up records.

    python3 -m unittest tests.test_room_record_report
"""
# reads: world
from __future__ import annotations

import json
import os
import sys
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
sys.path.insert(0, os.path.join(ROOT, "tools"))

import discover  # noqa: E402
import room_record as rr  # noqa: E402
import room_record_report as rep  # noqa: E402


def read(path):
    with open(path) as handle:
        return handle.read()


def item(what, state, quote="", raw=None, group="objects", source="rr-6:props", value=None, conf=0.9):
    out = {"what": what, "source": source, "conf": conf, "quote": quote, "drawn": {"state": state, "by": "props.json.gz", "value": value}}
    if raw:
        out["raw"] = raw
    return out


def room(rid, name, items, notice=None, score=5.0):
    groups = {}
    for group, it in items:
        groups.setdefault(group, []).append(it)
    return {"key": "mume:%d" % rid, "id": rid, "name": name, "area": "made-up", "groups": groups, "notice": notice, "score": score}


def made_up_area():
    return [
        room(1, "Flag Hall", [("objects", item("banner with a black dragon (east)", "generic", "a banner", ["huge banner with black dragon"], value="sign_trade")),
                              ("objects", item("short grass (ground)", "missing", "short", ["short"]))]),
        room(2, "Fence Lane", [("objects", item("a fence (south)", "missing", "a fence", ["fence"])),
                               ("sides", item("sheer_cliff west", "disagree", "cliff west", group="sides", source="sd-2"))]),
        room(3, "Tall Hall", [("objects", item("lamp post (north)", "drawn", "a lamp", ["lamp post"]))], notice={"what": "x", "source": "s", "group": "objects"}, score=40.0),
        room(4, "Lone Tower", [("place", item("tower of white stone with a gem", "missing", "the tower", group="place", source="pr-1"))],
             notice={"what": "tower of white stone with a gem", "source": "pr-1", "group": "place"}, score=35.0),
    ]


class Report(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.readings = os.path.join(self.tmp.name, "readings")
        os.makedirs(self.readings)
        strings = {discover.normalise("huge banner with black dragon"): "banner", "short": "_look", "fence": "fence",
                   "lamp post": "lamp"}
        with open(os.path.join(self.readings, "discovered_strings.json.gz"), "wb") as raw:
            import gzip
            raw.write(gzip.compress(json.dumps(strings).encode()))
        with open(os.path.join(self.readings, "discovered_kinds.json"), "w") as handle:
            json.dump({"banner": {"count": 4}, "fence": {"count": 2}}, handle)
        self.records = os.path.join(self.tmp.name, "records")
        rr.dump(os.path.join(self.records, "made-up.jsonl.gz"), made_up_area())

    def test_culture_rows_are_not_missing_and_ties_go_to_the_common_kind(self):
        recs = [room(5, "Old Mill", [("culture", item("provenance.built_by: natural", "missing", "carved by water", group="culture", source="rr-6:provenance"))]),
                room(8, "Westernesse Hall", [("culture", item("provenance.built_by: numenorean", "missing", "built by the Men of Westernesse", group="culture", source="rr-6:provenance"))]),
                room(6, "B Lane", [("objects", item("a fence (south)", "missing", "a fence", ["fence"]))]),
                room(7, "A Lane", [("objects", item("a lamp (south)", "missing", "a lamp", ["lamp post"]))])]
        index = rep.load_index(self.readings)
        tables = rep.tables_of(recs, index, {}, {"fence": 9, "lamp": 1})
        self.assertNotIn("Old Mill", [r["name"] for r in tables["missing"]])           # a natural cave has no builder to draw
        self.assertIn("Old Mill", [r["name"] for r in tables["quiet"]])                # ... but the row is kept, in its own table
        self.assertIn("Westernesse Hall", [r["name"] for r in tables["builder"]])      # Numenorean walls drawn with a plain kit
        same = [r["name"] for r in tables["missing"] if r["score"] == tables["missing"][0]["score"]]
        if len(same) == 2:
            self.assertEqual(same, ["B Lane", "A Lane"])     # the fence is the commoner kind, not the alphabet

    def run_report(self, name):
        out = os.path.join(self.tmp.name, name)
        counts = rep.report(self.records, self.readings, os.path.join(self.tmp.name, "none.json"), out, "2026-01-01")
        return out, counts

    def test_four_tables(self):
        _out, counts = self.run_report("a")
        self.assertEqual(counts["made-up"], {"generic": 1, "missing": 3, "disagree": 1, "standout": 1, "builder": 0, "quiet": 0, "parked": 0, "rooms": 4})
        tables = rep.tables_of(made_up_area(), rep.load_index(self.readings), {})
        self.assertEqual(tables["standout"][0]["name"], "Lone Tower")   # room 3 draws a unique piece
        self.assertEqual(tables["disagree"][0]["name"], "Fence Lane")
        self.assertEqual([r["decision"] for r in tables["generic"]], ["undecided"])

    def test_look_strings_stay_visible_and_amounts_are_not_kinds(self):
        tables = rep.tables_of(made_up_area(), rep.load_index(self.readings), {})
        generic = tables["generic"][0]
        self.assertEqual(generic["kinds"], ["banner"])
        self.assertIn("huge banner with black dragon", rep.what_text(generic))
        short = [r for r in tables["missing"] if r["name"] == "Flag Hall"][0]
        self.assertEqual((short["kinds"], short["look"]), ([], ["short"]))
        out, _counts = self.run_report("b")
        with open(os.path.join(out, "kinds.md")) as handle:
            text = handle.read()
        self.assertIn("| banner |", text)
        self.assertNotIn("_look", text)

    def test_decisions_and_determinism(self):
        decisions = os.path.join(self.tmp.name, "kd.json")
        with open(decisions, "w") as handle:
            json.dump({"kinds": {"banner": {"state": "parked"}}}, handle)
        pages = []
        for name in ("c", "d"):
            out = os.path.join(self.tmp.name, name)
            rep.report(self.records, self.readings, decisions, out, "2026-01-01")
            pages.append({f: read(os.path.join(out, f)) for f in sorted(os.listdir(out))})
        self.assertEqual(pages[0], pages[1])
        self.assertIn("| parked |", pages[0]["made-up.md"])

    def test_cap_says_how_many_more(self):
        rows = [room(i, "R%d" % i, [("objects", item("thing %d" % i, "missing", "q"))]) for i in range(rep.ROW_CAP + 5)]
        text = rep.area_page("x", rows, rep.tables_of(rows, {}, {}))
        self.assertIn("5 more not shown.", text)


class NoneRouting(unittest.TestCase):
    def test_placement_rule(self):
        for text, want in (("few", "amount"), ("two feet high", "amount"), ("waist high", "look"), ("lush green", "look"),
                           ("short", "look"), ("forest to north", None), ("earth", None)):
            self.assertEqual(discover.placement(discover.normalise(text)), want, text)

    def test_merge_never_makes_a_none_kind(self):
        collected = {"strings": {"few": {"count": 2, "areas": {"a": 2}, "area_rooms": {}, "rooms": []},
                                 "oak": {"count": 1, "areas": {"a": 1}, "area_rooms": {}, "rooms": []},
                                 "earth": {"count": 1, "areas": {"a": 1}, "area_rooms": {}, "rooms": []}}}
        kinds = discover.merge(collected, {"d001": ["few", "oak", "earth"]}, {"d001": "1\tnone\n2\ttree\n3\tnone\n"}, [])
        self.assertNotIn("none", kinds)
        self.assertEqual(discover.string_index(kinds), {"few": "_amount", "oak": "tree", "earth": "_unplaced"})


if __name__ == "__main__":
    unittest.main()
