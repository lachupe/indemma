"""The inventory of everything generated (FEAT.746, ADR 0540): tools/thingsdb/core.py describe(), tools/thingsdb/made.py on a
made-up keep/, the installers' refusal, and the gate's check that every released creature body is described.

    python3 -m unittest tests.test_made_things
"""
# guards: data/things/*/*.json data/release/*.txt data/props/meshy_kits/*.json data/asset-provenance.json tools/thingsdb/*.py tools/images/tripo_install.py tools/player_bodies.py
import argparse
import glob
import json
import os
import shutil
import sys
import tempfile
import unittest
from unittest import mock

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [ROOT, os.path.join(ROOT, "tools"), os.path.join(ROOT, "tools", "images")]

import asset_list  # noqa: E402
import made_for  # noqa: E402
import plain_words  # noqa: E402
import player_bodies  # noqa: E402
import tripo_install  # noqa: E402
from thingsdb import core, made  # noqa: E402

FISH = "assets/creatures/tripo/Fish_Tripo.glb"


class Describe(unittest.TestCase):
    def test_the_same_words_twice_change_nothing(self):
        known = {}
        first = core.describe(known, "brown trout, side view", ["Trout", "fish "], source="tripo/fish-p1b", asset=FISH)
        before = json.dumps(first)
        again = core.describe(known, "brown trout, side view", ["trout", "fish"], source="tripo/fish-p1b", asset=FISH)
        self.assertIs(again, first)
        self.assertEqual(json.dumps(again), before)
        self.assertEqual(first["models"][0]["names"], ["trout", "fish"])
        self.assertEqual(core.model_problems(first), [])

    def test_no_words_or_no_name_is_refused(self):
        for shows, names in (("", ["trout"]), ("a trout", []), ("a trout", [" "])):
            with self.assertRaises(ValueError):
                core.describe({}, shows, names, source="tripo/fish-p1b")

    def test_an_earlier_take_lies_in_the_record_of_the_better_one(self):
        known = {}
        good = core.describe(known, "a trout", ["trout"], source="tripo/fish-p1b", asset=FISH)
        take = core.describe(known, "a paler trout", ["trout"], source="tripo/fish-p0", take_of="tripo/fish-p1b")
        self.assertIs(take, good)
        self.assertEqual([m["source"] for m in good["models"]], ["tripo/fish-p1b", "tripo/fish-p0"])

    def test_a_reinstall_from_another_job_keeps_the_old_job_as_an_earlier_take(self):
        known = {}
        core.describe(known, "a trout", ["trout"], source="tripo/fish-p1b", asset=FISH)
        record = core.describe(known, "a better trout", ["trout"], source="tripo/fish-p2", asset=FISH)
        self.assertEqual([(m["source"], m.get("take_of"), core.installed_file(m)) for m in record["models"]],
                         [("tripo/fish-p1b", "tripo/fish-p2", ""), ("tripo/fish-p2", None, FISH)])

    def test_a_row_that_names_only_its_job_was_made_by_that_job(self):
        for source, rows in (("meshy/warden", 1), ("tripo/warden-p2", 2)):
            record = core.new_record("creature:warden", {})
            record["models"] = [{"job": "keep/meshy/warden", "md5": "1", "verdict": "accepted", "installed": {"asset": FISH}}]
            core.describe({"creature:warden": record}, "a warden", ["warden"], source=source, asset=FISH)
            self.assertEqual((len(record["models"]), record["models"][-1].get("md5")), (rows, "1" if rows == 1 else None))

    def test_a_filled_why_is_never_overwritten(self):
        known = {}
        core.describe(known, "a boat", ["boat"], source="meshy/boat", why="the user's words")
        for _ in range(2):
            record = core.describe(known, "a boat", ["boat"], source="meshy/boat", why="seen beside the installed one")
        self.assertEqual((record["models"][0]["why"], record["models"][0]["note"]), ("the user's words", "seen beside the installed one"))

    def test_a_deleted_model_keeps_its_words_and_no_source(self):
        record = core.describe({}, "no fish: a bent sheet", ["fish"], source="tripo/fish-p1", verdict="deleted", deleted="deleted by the user's word")
        row = record["models"][0]
        self.assertEqual((row.get("source"), row["was"]), (None, "tripo/fish-p1"))
        self.assertEqual(core.model_problems(record), [])
        self.assertEqual(core.derived_status(record), "deleted")
        self.assertTrue(core.model_problems({"models": [{**row, "source": "tripo/fish-p1"}]}))


class Inventory(unittest.TestCase):
    """The states, worked out from a small keep/ and a small project."""

    def setUp(self):
        self.root = tempfile.mkdtemp()
        self.addCleanup(shutil.rmtree, self.root)
        self.keep = os.path.join(self.root, "keep")
        for job in ("tripo/fish-p1b", "tripo/fish-p0", "tripo/owl-p1", "meshy/fox", "meshy/unknown", "meshy/ugly"):
            self.put("keep/%s/model.glb" % job, "glb")
        self.put("keep/tripo-studio/b1/pictures/P2-wolf-cub-front.png", "one")
        self.put("keep/tripo-studio/b1/pictures/P2-wolf-cub-back.png", "two")
        self.put("keep/tripo-studio/b1/pictures/P3-heron-front.png", "three")
        self.put("keep/tripo-studio/b1/pictures/P3-heron-back.png", "four")
        self.put("keep/tripo-studio/b2/finished/P2.glb", "glb")
        for name in ("sword.glb", "sword_preview.glb", "finished-leaf.glb"):
            self.put("keep/meshy/" + name, "glb")
        self.put("keep/meshy/briar/model.glb", "glb")
        for name in ("b2-P2.zip", "b2-P7-kraken.zip", "tc9-C31.zip", "tc9-C31b.zip"):
            self.put("keep/tripo-studio/b2/_inbox/" + name.replace("b2-", "tc9-"), "zip")
        self.put("keep/tripo-studio/b2/finished/C31-dog.glb", "glb")
        self.put("keep/tripo-studio/bodies/installed-1223/a.glb", "glb")
        self.put("data/props/meshy_kits/bushes.json", json.dumps({"kit": "bushes", "dest": "assets/props/bushes", "items": {"1": {
            "name": "Briar", "skip": True, "target": {"none": "retired by the user"}, "source_file": {"path": "briar/model.glb"}}}}))
        known = {}
        core.describe(known, "a trout", ["trout"], source="tripo/fish-p1b", asset=FISH)
        core.describe(known, "a paler trout", ["trout"], source="tripo/fish-p0", take_of="tripo/fish-p1b")
        core.describe(known, "an owl", ["owl"], source="tripo/owl-p1", asset="assets/creatures/tripo/Owl_Tripo.glb")
        core.describe(known, "a fox", ["fox"], source="meshy/fox")
        core.describe(known, "a lump", ["lump"], source="meshy/ugly", verdict="rejected")
        core.describe(known, "a bent sheet", ["fish"], source="tripo/fish-gone", verdict="deleted", deleted="by the user's word")
        for record in known.values():
            core.save(record, os.path.join(self.root, "data", "things"))
        self.put("data/mobs/mobs.json", json.dumps({"mobs": {"brook trout": {}}}))
        self.put("data/mobs/made_for.json", json.dumps({"bindings": [{"model": "res://" + FISH, "mobs": ["brook trout"]}]}))
        self.entries, _note = made.inventory(self.root, self.keep, {FISH: ("used", ""), "assets/creatures/tripo/Owl_Tripo.glb": ("library", "")})

    def put(self, rel, text):
        full = os.path.join(self.root, rel)
        os.makedirs(os.path.dirname(full), exist_ok=True)
        with open(full, "w") as handle:
            handle.write(text)

    def test_each_thing_has_its_one_state(self):
        self.assertEqual({e["source"]: e["state"] for e in self.entries},
                         {"tripo/fish-p1b": "used", "tripo/fish-p0": "earlier", "tripo/owl-p1": "installed", "meshy/fox": "kept",
                          "meshy/unknown": "unrecorded", "meshy/ugly": "rejected", "tripo/fish-gone": "deleted",
                          "meshy/sword.glb": "unrecorded", "meshy/briar": "rejected",
                          "tripo-studio/b2/finished/P2.glb": "unrecorded", "tripo-studio/b2/finished/C31-dog.glb": "unrecorded",
                          "tripo-studio/b2/_inbox/tc9-C31.zip": "unrecorded", "tripo-studio/b2/_inbox/tc9-P7-kraken.zip": "unrecorded", "tripo-studio/b1/pictures/P3-heron-back.png": "picture"})
        self.assertEqual(sum(sum(row.values()) for row in made.totals(self.entries).values()), len(self.entries))

    def test_a_plain_word_finds_the_body_and_the_mob_that_uses_it(self):
        hits = made.search(self.entries, ["trout"])
        self.assertEqual((hits[0]["source"], hits[0]["files"], hits[0]["mobs"]), ("tripo/fish-p1b", [FISH], ["brook trout"]))
        self.assertEqual([e["source"] for e in made.search(self.entries, ["owls"])], ["tripo/owl-p1"])
        self.assertEqual([e["source"] for e in made.search(self.entries, ["owl"])], ["tripo/owl-p1"])

    def test_a_retired_piece_says_whose_word_took_it_out(self):
        self.assertEqual([e["why"] for e in self.entries if e["source"] == "meshy/briar"], ["retired by the user"])

    def test_the_rows_without_a_record_or_words_are_counted_in_every_state(self):
        found = made.lacking([{"record": "", "shows": ""}, {"record": "kit:x", "shows": ""}, {"record": "a", "shows": "b"}])
        self.assertEqual(found, {"no record": 1, "no words": 2})

    def test_a_file_belongs_to_one_entry(self):
        second = core.new_record("creature:copy", {})
        second["models"] = [{"source": "meshy/fox", "shows": "a fox", "names": ["fox"], "verdict": "candidate", "installed": {"asset": FISH}}]
        core.save(second, os.path.join(self.root, "data", "things"))
        entries, _note = made.inventory(self.root, self.keep, {FISH: ("used", "")})
        self.assertEqual(sum(FISH in e["files"] for e in entries), 1)

    def test_without_a_census_nothing_is_called_undrawn(self):
        entries, _note = made.inventory(self.root, self.keep, {})
        lines = [made.lines_of(e)[0] for e in entries if e["state"] == "installed"]
        self.assertTrue(lines)
        self.assertEqual([line for line in lines if "not known" not in line], [])

    def test_a_list_of_models_is_no_use_of_one(self):
        rows = {"a": {"status": "named", "named_by": sorted(asset_list.CATALOGUE_ONLY)}, "b": {"status": "named", "named_by": ["baked edges"]},
                "gone": {"status": "may"}}
        self.assertEqual(list(made.current_list({"pieces": rows}, {"a": {}, "b": {}})["pieces"]), ["b"])

    def test_a_folder_name_speaks_only_for_what_has_no_words(self):
        entry = {**made.entry_of("meshy/golem-sheet", "meshy"), "shows": "an axe", "names": ["axe"], "mobs": [], "pool": "", "pool_mobs": [],
                 "pieces": [], "state": "kept"}
        self.assertEqual((made.search([entry], ["golem"]), made.search([entry], ["golem"], deep=True)), ([], [entry]))
        self.assertEqual(len(made.search([{**entry, "shows": "", "names": []}], ["golem"])), 1)

    def test_a_word_matches_whole(self):
        self.assertEqual(made.search(self.entries, ["ow"]), [])

    def test_the_sheet_says_which_hits_have_no_picture(self):
        from PIL import Image
        picture = os.path.join(self.root, "p.png")
        Image.new("RGB", (8, 8), "red").save(picture)
        out = os.path.join(self.root, "sheet.jpg")
        self.assertEqual(made.contact_sheet([("a", "used", picture), ("b", "kept", "")], out), 1)
        self.assertTrue(os.path.getsize(out))


class PlainWords(unittest.TestCase):
    def test_singular_and_plural_find_each_other(self):
        for asked, text in (("horses", "a brown horse"), ("wolves", "Grey_Wolf.glb"), ("wolf", "two wolves"), ("spiders", "spider"),
                            ("trouts", "trout"), ("swords", "Sword2.glb"), ("berry", "red berries"), ("dwarves", "dwarf"), ("torches", "torch"),
                            ("man", "two horsemen"), ("horsemen", "a horseman"), ("wolf cubs", "wolf cub")):
            self.assertEqual(plain_words.says(text, [asked]), asked != "man", (asked, text))

    def test_a_plural_ranks_the_thing_of_that_name_first(self):
        gate, beast = ({**made.entry_of("meshy/" + n, "meshy"), "names": [n], "shows": s, "state": "used", "mobs": [], "pieces": [], "pool": "", "pool_mobs": []}
                       for n, s in (("wolf's gate", "a gate in the rock, the wolf's gate"), ("wolf", "grey wolf")))
        self.assertEqual([e["names"] for e in made.search([gate, beast], ["wolves"])], [["wolf"], ["wolf's gate"]])

    def test_a_part_of_a_word_is_no_match(self):
        for asked, text in (("cat", "location"), ("rat", "generated"), ("glass", "a glas"), ("ass", "a glass")):
            self.assertFalse(plain_words.says(text, [asked]), (asked, text))


class Installers(unittest.TestCase):
    """A body goes in only with its plain words; nothing is converted, copied or bound before that is known."""

    def refused(self, call):
        with mock.patch.object(made_for, "bind") as bind, mock.patch.object(tripo_install, "blender") as blender, \
                self.assertRaises(SystemExit) as stop:
            call()
        self.assertFalse(bind.called or blender.called)
        return str(stop.exception)

    def test_tripo_install_refuses_a_body_without_words(self):
        mob = next(iter(made_for.load(ROOT, made_for.MOBS)["mobs"]))
        told = argparse.Namespace(name="Zz_New", slug="x", batch="b", glb="", source="b/finished/x.glb", mobs=[mob], notables=[], shows="", names="",
                                  pool=False, recolour=["1:2=3"], proportions=None, request="", said="", pack="")
        for command in (tripo_install.body, tripo_install.beast, tripo_install.variant):
            self.assertIn("--shows", self.refused(lambda command=command: command(told)))

    def test_player_bodies_refuses_a_body_without_words(self):
        code = player_bodies.read(player_bodies.PLAN)["bodies"][0]["code"]
        self.assertIn("--shows", self.refused(lambda: player_bodies.install(code, "X", [], "")))

    def test_a_mob_gives_its_name_and_a_room_line_does_not(self):
        self.assertEqual(core.body_names("a trout", ["Trout"], ["brook trout", "line:a fish swims here"]), ["trout", "brook trout"])
        with self.assertRaises(ValueError):
            core.body_names("a trout", [], ["line:a fish swims here"])

    def test_a_pool_word_stays_out_of_the_file_name_and_the_message_says_where_it_goes(self):
        word = sorted(tripo_install.pool_words())[0]
        with self.assertRaises(SystemExit) as stop:
            tripo_install.refuse_pool_words("Big_" + word.capitalize())
        self.assertIn("--names", str(stop.exception))

    def test_an_installed_body_is_recorded_with_its_mob(self):
        root = tempfile.mkdtemp()
        self.addCleanup(shutil.rmtree, root)
        core.save(core.new_record("mob:brook-trout", {"db": "data/mobs/mobs.json", "key": "brook trout"}), root)
        tid = core.record_body("res://" + FISH, "a trout", ["trout"], source="tripo-studio/b/x", mobs=["brook trout"], root=root)
        record = core.load(tid, root)
        self.assertEqual((tid, core.installed_file(record["models"][0]), record["status"]), ("mob:brook-trout", FISH, "installed"))


class ShippedBodies(unittest.TestCase):
    """The gate's check on the real records."""

    def test_every_released_creature_body_says_what_it_shows(self):
        lacking = made.undescribed_bodies(ROOT, made_for.released_files(ROOT))
        self.assertEqual(lacking, [], "no record says what these bodies show: tools/things.py shown FILE.jsonl\n" + "\n".join(lacking[:40]))

    def test_the_facts_about_made_models_are_well_formed(self):
        problems = ["%s: %s" % (tid, p) for tid, record in core.records().items() for p in core.model_problems(record)]
        self.assertEqual(problems, [], "\n".join(problems[:40]))

    def test_nothing_is_made_from_a_deleted_folder(self):
        records = core.records()
        gone = {row["was"] for r in records.values() for row in r.get("models", []) if row.get("was")}
        named = [(tid, row.get(key, "")) for tid, r in records.items() for row in r.get("models", []) for key in ("source", "take_of", "picture")]
        for path in glob.glob(os.path.join(ROOT, made.KITS)):
            kit = made.read("", path)
            for item in [kit, *(kit.get("items") or {}).values()]:
                where = item.get("source_file") or ""
                named.append((os.path.basename(path), "meshy/" + str(where.get("path", "") if isinstance(where, dict) else where)))
        for pack in made.read(ROOT, made.PROVENANCE)["packs"]:
            named += [(pack["id"], str(row.get("source", "")).removeprefix("storage/").removeprefix("keep/")) for row in pack.get("files", [])]
        dead = [(who, what) for who, what in named if any(what == g or what.startswith(g + "/") for g in gone)]
        self.assertEqual(dead, [])


if __name__ == "__main__":
    unittest.main()
