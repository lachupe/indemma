"""tools/finds_updates.py (FEAT.417): the review of play updates against the repo's data, and their apply.

Temp copies of small fixture files stand in for data/items, data/world and data/mobs; no Worker, no network.
"""
import json
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT))
sys.path.insert(0, str(ROOT / "tools"))
import finds
import finds_updates as fu

from bake.shared import map_seed

ITEMS = {"about": "x", "items": {"line:a sword": {"at": "2025-01-01", "description": "A sword.", "keywords": ["sword"]},
                                   "line:z lamp": {"description": "A lamp."}}, "schema": 1}
EXITS = {"about": "x", "exits": {"mume:1": {"west": {"at": "2026-10-03", "door": "oakendoor"}}}, "schema": 1}
MOBS = {"about": "x", "mobs": {"an orc": {"names": ["An orc"], "sources": {"seen": {"n": 1}}}}, "schema": 1,
        "sources": {"examined": {"note": "é"}}}


def update(n, store, key, entry, install="aa", at="2026-11-29T10:00:00Z"):
    return {"id": f"{n:032x}", "kind": "update", "install_id": install * 16, "created_at": at, "client_version": "0.9.0",
            "payload": {"store": store, "key": key, "entry": entry}}


class Updates(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.root = Path(self.tmp.name) / "repo"
        for name, data in (("items/items.json", ITEMS), ("world/exits.json", EXITS), ("mobs/mobs.json", MOBS)):
            path = self.root / "data" / name
            path.parent.mkdir(parents=True)
            path.write_text(fu.dump(data))
        self.out = Path(self.tmp.name) / "keep"

    def rows(self, *records):
        return fu.build_rows(list(records), self.root)

    def test_a_new_key_is_new_and_a_changed_field_shows_old_and_new(self):
        rows, same, _ = self.rows(update(1, "items", "line:a shield", {"description": "A shield."}),
                                  update(2, "items", "line:a sword", {"description": "A fine sword.", "keywords": ["sword"]}))
        by_key = {r["key"]: r for r in rows}
        self.assertEqual(by_key["line:a shield"]["state"], "new key")
        self.assertEqual(by_key["line:a shield"]["diff"][0]["added"], True)
        changed = by_key["line:a sword"]
        self.assertEqual((changed["state"], [(d["field"], d["old"], d["new"]) for d in changed["diff"]]),
                         ("changed", [("description", "A sword.", "A fine sword.")]))
        self.assertEqual(same, [])

    def test_an_entry_main_already_has_is_skipped(self):
        rows, same, _ = self.rows(update(1, "exits", "mume:1", {"west": {"door": "oakendoor"}}))
        self.assertEqual((rows, same), ([], [f"{1:032x}"]))

    def test_an_entry_that_differs_only_in_its_day_stamps_is_already_in_main(self):
        rows, same, _ = self.rows(update(1, "exits", "mume:1", {"west": {"door": "oakendoor", "at": "2026-11-29"}}),
                                  update(2, "items", "line:a sword", {"description": "A sword.", "at": "2026-11-29"}))
        self.assertEqual((rows, sorted(same)), ([], [f"{1:032x}", f"{2:032x}"]))

    def test_two_installs_giving_different_values_are_a_conflict_shown_on_both(self):
        rows, _, _ = self.rows(update(1, "mobs", "an orc", {"model": {"model": "a.glb"}}, install="aa"),
                               update(2, "mobs", "an orc", {"model": {"model": "b.glb"}}, install="bb"))
        self.assertEqual([r["state"] for r in rows], ["conflict", "conflict"])
        self.assertEqual(rows[0]["conflicts"][0]["value"], "b.glb")
        agree, _, _ = self.rows(update(1, "mobs", "an orc", {"model": {"model": "a.glb"}}, install="aa"),
                                update(2, "mobs", "an orc", {"model": {"model": "a.glb"}}, install="bb"))
        self.assertEqual([r["state"] for r in agree], ["changed"] * 2)

    def test_other_players_words_and_a_chests_contents_never_reach_the_review(self):
        rows, same, older = self.rows(
            update(1, "items", "line:somebody is here (linkless)", {"description": "Tall."}),
            update(2, "items", "line:the corpse of somebody is lying here", {"description": "Pale."}),
            update(3, "items", "line:a board is here", {"description": "General board - 2 messages (out of 3)\n7#: News (Somebody)"}),
            update(4, "items", "line:a guard is here", {"description": "Tall.\nA guard is in an excellent condition."}),
            update(5, "items", "line:a chest is here", {"description": "Oak.\nIn a chest (here):\na ring"}),
            update(6, "items", "line:a well is here", {"description": "Deep."}),
            update(7, "items", "line:an elf stands here", {"description": "Fair.\nAn elf has a few scratches.\nAn elf is using:\n<wielded> a longsword"}),
            update(8, "items", "line:an orc stands here", {"description": "Foul.\nAn orc is in very bad shape."}))
        self.assertEqual(([r["key"] for r in rows], same, older), (["line:a well is here"], [], []))

    def test_the_shipped_items_hold_no_other_players_words(self):
        shipped = json.loads((ROOT / "data/items/items.json").read_text())["items"]
        self.assertEqual([k for k, e in shipped.items() if fu.private({"store": "items", "key": k, "entry": e})], [])

    def test_the_newest_record_per_install_wins(self):
        old = update(1, "items", "line:a shield", {"description": "old"}, at="2026-11-01T00:00:00Z")
        new = update(2, "items", "line:a shield", {"description": "new"}, at="2026-11-02T00:00:00Z")
        rows, _, older = self.rows(new, old)
        self.assertEqual([r["entry"]["description"] for r in rows], ["new"])
        self.assertEqual(older, [old["id"]])

    def decisions(self, rows, verdict="take"):
        return {"results": [{"id": r["id"], "store": r["store"], "key": r["key"], "entry": r["entry"], "verdict": verdict}
                            for r in rows]}

    def snapshot(self):
        return {p.name: p.read_text() for p in (self.root / "data").rglob("*.json")}

    def test_apply_merges_deeply_adds_sorted_and_a_repeat_is_a_no_op(self):
        rows, _, _ = self.rows(update(1, "mobs", "an orc", {"sources": {"examined": {"r": "An orc."}}, "model": {"m": 1}}),
                               update(2, "items", "line:b bow", {"description": "A bow."}))
        decisions = self.decisions(rows)
        lines, _ = fu.apply_decisions(decisions, self.root, write=False)
        self.assertEqual(len(lines), 2)
        before = self.snapshot()
        fu.apply_decisions(decisions, self.root, write=False)
        self.assertEqual(self.snapshot(), before)
        fu.apply_decisions(decisions, self.root, write=True)
        mobs = json.loads((self.root / "data/mobs/mobs.json").read_text())["mobs"]["an orc"]
        self.assertEqual(mobs["sources"], {"seen": {"n": 1}, "examined": {"r": "An orc."}})
        self.assertEqual(mobs["names"], ["An orc"])
        items = json.loads((self.root / "data/items/items.json").read_text())["items"]
        self.assertEqual(list(items), sorted(items))
        after = self.snapshot()
        self.assertNotEqual(after, before)
        again, _ = fu.apply_decisions(decisions, self.root, write=True)
        self.assertEqual((again, self.snapshot()), ([], after))

    def test_a_null_removes_the_field_and_is_no_error_when_absent(self):
        self.assertEqual(fu.deep_merge({"a": 1, "m": {"x": 1}}, {"m": None, "gone": None}), {"a": 1})
        self.assertEqual(fu.deep_merge({}, {"m": {"x": None, "y": 2}}), {"m": {"y": 2}})
        rows, same, _ = self.rows(update(1, "mobs", "an orc", {"names": None, "model": None}))
        self.assertEqual([(d["field"], d["removed"]) for d in rows[0]["diff"]], [("names", True)])
        self.assertEqual(self.rows(update(2, "mobs", "an orc", {"model": None}))[1], [f"{2:032x}"])
        fu.apply_decisions(self.decisions(rows), self.root, write=True)
        orc = json.loads((self.root / "data/mobs/mobs.json").read_text())["mobs"]["an orc"]
        self.assertNotIn("names", orc)
        self.assertIn("sources", orc)

    def test_lists_are_replaced_and_untouched_entries_keep_their_layout(self):
        rows, _, _ = self.rows(update(1, "items", "line:a sword", {"keywords": ["blade"]}))
        fu.apply_decisions(self.decisions(rows), self.root, write=True)
        text = (self.root / "data/items/items.json").read_text()
        data = json.loads(text)
        self.assertEqual(data["items"]["line:a sword"]["keywords"], ["blade"])
        self.assertEqual(data["items"]["line:z lamp"], {"description": "A lamp."})
        self.assertEqual(text, fu.dump(data))
        self.assertEqual((self.root / "data/mobs/mobs.json").read_text(), fu.dump(MOBS))
        self.assertIn("é", (self.root / "data/mobs/mobs.json").read_text())

    def test_marking_decides_records_so_the_next_review_is_empty(self):
        records = [update(1, "items", "line:a bow", {"description": "A bow."}), update(2, "items", "line:b", {"description": "B."})]
        finds.log(self.out, records, "stored")
        stored = fu.stored_updates(self.out)
        self.assertEqual(len(stored), 2)
        rows, same, older = fu.build_rows(stored, self.root)
        decisions = {**self.decisions(rows[:1]), "already_in_main": same, "superseded": older}
        decisions["results"].append({**self.decisions(rows[1:])["results"][0], "verdict": "drop", "comment": "wrong"})
        done = fu.mark(self.out, decisions, {rows[0]["id"]}, stored)
        self.assertEqual(sorted(done), sorted(r["id"] for r in records))
        self.assertEqual(fu.stored_updates(self.out), [])
        lines = [json.loads(line) for f in (self.out / "records").glob("*.jsonl") for line in f.read_text().splitlines()]
        self.assertEqual(sorted((r["verdict"], r.get("reason", "")) for r in lines if r["verdict"] != "stored"),
                         [("dropped", "wrong"), ("taken", "")])


ROOM = """room mume:77
id 1
name Kizdin Crafts
fingerprint 2ba7e8170ee3
area the Blue Mountains
terrain CITY
coord 26 -35 0
exit north
  to 1
description
|The lowest level of the city begins here,
|where the houses give way to business.
|
"""


class Rooms(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.root = Path(self.tmp.name)
        self.seed = self.root / "data/map"
        (self.seed / "rooms").mkdir(parents=True)
        for name in ("map.txt", "markers.txt"):
            (self.seed / name).write_text((ROOT / "data/map" / name).read_text() if name == "map.txt" else "")
        (self.seed / "rooms/000.txt").write_text(ROOM)
        map_seed.write(self.seed, map_seed.read(self.seed))

    def take(self, *records, write=True):
        rows, same, _ = fu.build_rows(list(records), self.root)
        results = [{**{k: r[k] for k in ("id", "store", "key", "entry")}, "verdict": "take"} for r in rows]
        return rows, same, *fu.apply_decisions({"results": results}, self.root, write)

    def test_a_changed_room_is_written_into_the_seed_and_nothing_else_moves(self):
        rows, _, lines, taken = self.take(update(1, "rooms", "mume:77", {"name": "A Burnt Yard", "description": "Ash.\nMore ash."}))
        self.assertEqual((rows[0]["diff"][0]["field"], rows[0]["diff"][0]["old"]), ("name", "Kizdin Crafts"))
        self.assertEqual((lines, len(taken)), (["rooms mume:77: changed name, description"], 1))
        want = ROOM.replace("Kizdin Crafts", "A Burnt Yard").replace(
            "|The lowest level of the city begins here,\n|where the houses give way to business.\n", "|Ash.\n|More ash.\n")
        self.assertEqual((self.seed / "rooms/000.txt").read_text(), want)

    def test_the_same_text_in_other_lines_is_already_in_the_map(self):
        rows, same, _, _ = self.take(update(1, "rooms", "mume:77", {
            "description": "The lowest level of the city begins here, where the houses give way to business."}))
        self.assertEqual((rows, same), ([], [f"{1:032x}"]))

    def test_a_line_the_room_lacks_is_added_in_its_place(self):
        bare = ROOM.replace("area the Blue Mountains\n", "").replace("terrain CITY\n", "").replace("name Kizdin Crafts\n", "")
        bare = bare[:bare.index("description")]
        (self.seed / "rooms/000.txt").write_text(bare)
        _, _, _, taken = self.take(update(1, "rooms", "mume:77", {
            "name": "Kizdin Crafts", "area": "the Blue Mountains", "terrain": "CITY", "exits": {},
            "description": "The lowest level of the city begins here,\nwhere the houses give way to business."}))
        self.assertEqual(((self.seed / "rooms/000.txt").read_text(), len(taken)), (ROOM, 1))

    def test_a_room_the_map_lacks_is_shown_and_never_written(self):
        rows, _, lines, taken = self.take(update(1, "rooms", "mume:9", {"name": "New", "exits": {"n": 77}}))
        self.assertEqual((rows[0]["state"], rows[0]["entry"]["exits"], taken), ("new key", {"n": 77}, []))
        self.assertIn("NOT WRITTEN", lines[0])
        self.assertEqual((self.seed / "rooms/000.txt").read_text(), ROOM)


if __name__ == "__main__":
    unittest.main()
