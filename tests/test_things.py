"""Checks the things database (docs/current/assets-and-models.md, "The things database", tools/thingsdb/core.py) and tools/model_writeup.py's store into it:
ids from messy keys, a record written the same way every time, the status derived from the record, a brief added
once however often a run is stored, the check's rules (status drift, machine paths, a game key gone), and a mob
write-up stored end to end from a hand-written answer into a temporary database (nothing sent to any API).

    python3 -m unittest tests/test_things.py
"""
import json
import os
import shutil
import sys
import tempfile
import unittest
from types import SimpleNamespace

ROOT = os.path.join(os.path.dirname(__file__), "..")
sys.path.insert(0, os.path.join(ROOT, "tools"))
from thingsdb import core  # noqa: E402
import model_writeup as mw  # noqa: E402


class Core(unittest.TestCase):
    def setUp(self):
        self.root = tempfile.mkdtemp()

    def tearDown(self):
        shutil.rmtree(self.root)

    def test_slug_of_messy_keys(self):
        self.assertEqual(core.slug("dúnadan ranger"), "dunadan-ranger")
        self.assertEqual(core.slug("dunland orc caves / orkish chieftain"), "dunland-orc-caves-orkish-chieftain")
        self.assertEqual(core.slug("cavern wing [leader]"), "cavern-wing-leader")
        self.assertEqual(core.slug("big john, the chief brigand"), "big-john-the-chief-brigand")

    def test_mint_avoids_taken_ids(self):
        self.assertEqual(core.mint("mob", "Barman", set()), "mob:barman")
        self.assertEqual(core.mint("mob", "barman!", {"mob:barman"}), "mob:barman-2")
        self.assertEqual(core.mint("mob", "barman", {"mob:barman", "mob:barman-2"}), "mob:barman-3")

    def test_save_is_stable_and_status_derived(self):
        record = core.new_record("mob:barman", {"db": "data/mobs/mobs.json", "key": "barman"})
        self.assertTrue(core.save(record, self.root))
        self.assertFalse(core.save(record, self.root), "the same record twice writes nothing")
        self.assertEqual(core.load("mob:barman", self.root)["status"], "wanted")
        core.add_brief(record, {"v": "mw-1", "provenance": {"run": "r", "request": "q", "input_hash": "h"}})
        record["pictures"].append({"id": "men/bree/barman", "sha256": "x"})
        record["models"].append({"verdict": "accepted"})
        core.save(record, self.root)
        self.assertEqual(core.load("mob:barman", self.root)["status"], "accepted")
        record["models"][0]["installed"] = {"provenance_pack": "meshy-bree"}
        self.assertEqual(core.derived_status(record), "installed")
        record["decision"] = "pack-covered"
        self.assertEqual(core.derived_status(record), "pack-covered")

    def test_brief_added_once(self):
        record = core.new_record("mob:barman", {})
        brief = {"v": "mw-1", "provenance": {"run": "mobs-1", "request": "mobs-0001", "input_hash": "abc"}}
        self.assertTrue(core.add_brief(record, dict(brief)))
        self.assertFalse(core.add_brief(record, dict(brief)))
        newer = {"v": "mw-2", "provenance": {"run": "mobs-2", "request": "mobs-0001", "input_hash": "abc"}}
        self.assertTrue(core.add_brief(record, newer))
        self.assertEqual(len(record["briefs"]), 2)
        self.assertEqual(core.active_brief(record)["v"], "mw-2")

    def test_check(self):
        record = core.new_record("mob:barman", {"db": "data/mobs/mobs.json", "key": "barman"})
        record["status"] = core.derived_status(record)
        keys = {"data/mobs/mobs.json": {"barman"}}
        self.assertEqual(core.check(record, "mob:barman", keys), [])
        record["status"] = "installed"
        record["subject"]["key"] = "old barman"
        record["notes"] = "/mnt/store/images/x.png"
        problems = " | ".join(core.check(record, "mob:barman", keys))
        for part in ("status", "has no 'old barman'", "machine path"):
            self.assertIn(part, problems)

    def test_a_silhouette_is_named_by_its_id(self):
        record = core.new_record("mob:hen", {"db": "data/mobs/mobs.json", "key": "hen"})
        record["briefs"] = [{"input": {"now": {"model": "silhouette:fowl"}}}]
        record["status"] = core.derived_status(record)
        self.assertEqual(core.check(record, "mob:hen"), [])
        record["briefs"] = [{"input": {"now": {"model": "silhouettes/fowl.tscn"}}}]
        self.assertIn("silhouette:fowl", " | ".join(core.check(record, "mob:hen")))


class RealData(unittest.TestCase):
    """The real check over the real data/things records, not fixtures: a dead check (one that crashes on a record) cannot stay green. The records may
    still have findings today; this asserts the check runs over every record and returns them as lists, never that there are none."""

    def test_the_check_runs_over_every_real_record(self):
        import things
        keys = things.game_keys()
        n, findings = 0, []
        for tid, record in core.records(None).items():
            n += 1
            expected = os.path.splitext(os.path.basename(core.path_of(tid)))[0]
            problems = core.check(record, "%s:%s" % (record["family"], expected), keys)
            self.assertIsInstance(problems, list, tid)
            findings += problems
            if not isinstance(record.get("subject") or {}, dict):
                self.assertTrue([p for p in problems if p.startswith("subject is a")], tid)
        self.assertGreater(n, 2000)
        self.assertIsInstance(findings, list)

    def test_a_string_subject_is_a_finding_not_a_crash(self):
        record = core.new_record("building:x", "a sentence about a house")
        record["status"] = core.derived_status(record)
        self.assertTrue(any(p.startswith("subject is a str") for p in core.check(record, "building:x", {})))


class Quote(unittest.TestCase):
    """A brief's quote is verbatim in the thing's own text; an ellipsis may leave words out between verbatim parts."""

    def test_ellipsis_and_made_up(self):
        records = {"snake": ({}, "This long tan snake slides by. The black diamond pattern along its back shines.")}
        row = {"key": "snake", "fit": "new", "route": "tripo", "build": "lean", "age": "adult", "basis": "stated",
               "archetype": "snake", "look": "x", "why": "y", "prompt": "p", "height_m": 0.2}
        extra = {"archetype": {"snake"}}
        ok = dict(row, quote="This long tan snake... The black diamond pattern along its back")
        self.assertEqual(mw.check_line("mobs", ok, records, extra), [])
        bad = dict(row, quote="This long tan snake... a red diamond")
        self.assertTrue(any("quote" in p for p in mw.check_line("mobs", bad, records, extra)))


class Store(unittest.TestCase):
    """model_writeup.py store: a hand-written answer for one real mob becomes a brief of its thing."""

    def setUp(self):
        self.tmp = tempfile.mkdtemp()
        self.things = os.path.join(self.tmp, "things")
        self.saved = core.THINGS
        core.THINGS = self.things
        records = mw.mob_records(None)
        self.key = "barliman butterbur" if "barliman butterbur" in records else sorted(records)[0]
        self.record, self.text = records[self.key]
        run = os.path.join(self.tmp, "run")
        os.makedirs(os.path.join(run, "out"))
        with open(os.path.join(run, "manifest.json"), "w", encoding="utf-8") as handle:
            json.dump({"kind": "mobs", "prompt": "mw-1", "inputs": {self.key: self.record},
                       "requests": {"mobs-0001": {"keys": [self.key, "nobody at all"], "context": [{"zone": "Bree"}]}}}, handle)
        with open(os.path.join(run, "job.json"), "w", encoding="utf-8") as handle:
            json.dump({"model": "claude-opus-5-5", "effort": "medium"}, handle)
        quote = (self.record["room"] or self.record["names"])[0][:20]
        answer = {"key": self.key, "fit": "new", "archetype": "man", "route": "meshy", "look": "A stout innkeeper.",
                  "build": "heavy", "height_m": 1.7, "age": "adult", "culture": "bree-land", "colours": ["brown"],
                  "carries": [], "clips": [], "prompt": "a stout innkeeper in an apron", "why": "the room line",
                  "basis": "stated", "quote": quote, "doubts": []}
        with open(os.path.join(run, "out", "mobs-0001.txt"), "w", encoding="utf-8") as handle:
            handle.write("```\n" + json.dumps(answer) + "\n```\n")
        self.args = SimpleNamespace(run=run, map=None)

    def tearDown(self):
        core.THINGS = self.saved
        shutil.rmtree(self.tmp)

    def test_store_into_things(self):
        mw.cmd_store(self.args)
        records = core.records("mob")
        self.assertEqual(len(records), 1)
        record = next(iter(records.values()))
        self.assertEqual(record["subject"], {"db": "data/mobs/mobs.json", "key": self.key})
        brief = core.active_brief(record)
        self.assertEqual(brief["v"], "mw-1")
        self.assertEqual(brief["brief"], "a stout innkeeper in an apron")
        self.assertEqual(brief["input"], self.record)
        self.assertEqual(brief["provenance"]["input_hash"], mw.input_hash(self.record))
        self.assertEqual(record["status"], "briefed")
        self.assertEqual(core.check(record, record["id"]), [])
        with open(os.path.join(self.args.run, "again.txt"), encoding="utf-8") as handle:
            self.assertEqual(handle.read(), "nobody at all\n")
        mw.cmd_store(self.args)
        self.assertEqual(len(core.load(record["id"])["briefs"]), 1, "a second store adds nothing")
        self.assertIn(self.key, mw.stored("mobs"))


if __name__ == "__main__":
    unittest.main()
