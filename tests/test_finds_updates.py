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
        rows, _, _ = self.rows(update(1, "mobs", "an orc", {"sources": {"wiki": {"r": "An orc."}}, "model": {"m": 1}}),
                               update(2, "items", "line:b bow", {"description": "A bow."}))
        decisions = self.decisions(rows)
        lines, _ = fu.apply_decisions(decisions, self.root, write=False)
        self.assertEqual(len(lines), 2)
        before = self.snapshot()
        fu.apply_decisions(decisions, self.root, write=False)
        self.assertEqual(self.snapshot(), before)
        fu.apply_decisions(decisions, self.root, write=True)
        mobs = json.loads((self.root / "data/mobs/mobs.json").read_text())["mobs"]["an orc"]
        self.assertEqual(mobs["sources"], {"seen": {"n": 1}, "wiki": {"r": "An orc."}})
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

    def test_lists_are_joined_and_untouched_entries_keep_their_layout(self):
        rows, _, _ = self.rows(update(1, "items", "line:a sword", {"keywords": ["blade"]}))
        fu.apply_decisions(self.decisions(rows), self.root, write=True)
        text = (self.root / "data/items/items.json").read_text()
        data = json.loads(text)
        self.assertEqual(data["items"]["line:a sword"]["keywords"], ["sword", "blade"])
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


HAND = {"mobs": {}, "groups": {}, "rules": [{"words": ["dwarf", "dwarven"], "in_room": True, "race": "dwarf", "side": "free"},
                                          {"words": ["innkeeper"], "race": "man"}]}
KEEPER = {"names": ["An innkeeper"], "race": "man",
          "model": {"archetype": "man_townsman", "at": "2026-12-01", "by": "hand", "height": 1.0},
          "sources": {"seen": [{"names": ["an innkeeper"], "room": ["An innkeeper stands here."], "rooms": ["mume:1"],
                                "first_seen": "2026-11-01"}], "sides": {"race": "name"}}}
JOINED = {"about": "x", "mobs": {"innkeeper": KEEPER, "old butcher": {"names": ["An old butcher"]}}, "schema": 1,
          "aggro_groups": {}, "sources": {}}


def room(n):
    return f"room mume:{n}\nid {n}\nname Room\ncoord {n} 0 0\n"


class Joined(unittest.TestCase):
    """Several installs' updates of one thing: what each learned is kept beside what main has."""

    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.root = Path(self.tmp.name)
        items = {"items": {"line:a barrel is here": {"description": "Oak.", "rooms": ["mume:1"]}}}
        exits = {"exits": {}}
        for name, data in (("items/items.json", items), ("world/exits.json", exits), ("mobs/mobs.json", JOINED),
                           ("mobs/sides_hand.json", HAND)):
            path = self.root / "data" / name
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_text(fu.dump(data))
        seed = self.root / "data/map"
        (seed / "rooms").mkdir(parents=True)
        (seed / "map.txt").write_text((ROOT / "data/map/map.txt").read_text())
        (seed / "markers.txt").write_text("")
        (seed / "rooms/000.txt").write_text("\n".join(room(n) for n in (1, 2, 3)))
        map_seed.write(seed, map_seed.read(seed))

    def seen(self, n, install, record, **extra):
        return update(n, "mobs", "innkeeper", {"sources": {"seen": [record]}, **extra}, install=install)

    def apply(self, *records, players=()):
        named = {"players": players} if players else {}
        rows, same, _ = fu.build_rows(list(records), self.root, **named)
        results = [{**{k: r[k] for k in ("id", "store", "key", "entry")}, "verdict": "take"} for r in rows]
        lines, taken = fu.apply_decisions({"results": results}, self.root, True, **named)
        return rows, lines, [r["id"] for r in taken]

    def keeper(self):
        return json.loads((self.root / "data/mobs/mobs.json").read_text())["mobs"]["innkeeper"]

    def test_two_installs_with_different_rooms_for_one_thing_both_stay(self):
        barrel = lambda n, room_id, install: update(n, "items", "line:a barrel is here", {
            "description": "Oak.", "rooms": [room_id]}, install=install)
        rows, _, taken = self.apply(barrel(1, "mume:2", "aa"), barrel(2, "mume:3", "bb"))
        self.assertEqual(([r["state"] for r in rows], len(taken)), (["changed", "changed"], 2))
        items = json.loads((self.root / "data/items/items.json").read_text())["items"]
        self.assertEqual(items["line:a barrel is here"]["rooms"], ["mume:1", "mume:2", "mume:3"])

    def test_keepers_of_two_installs_join_the_one_seen_record(self):
        first = {"rooms": ["mume:2"], "keeper": {"roles": {"mume:2": ["innkeeper"]}}}
        second = {"names": ["a keeper"], "keeper": {"roles": {"mume:3": ["innkeeper"]}}}
        before = self.keeper()["sources"]["seen"][0]
        rows, _, _ = self.apply(self.seen(1, "aa", first), self.seen(2, "bb", second))
        self.assertEqual([(r["state"], r["conflicts"]) for r in rows], [("changed", [])] * 2)
        [seen] = self.keeper()["sources"]["seen"]
        self.assertEqual(sorted(seen.pop("keeper")["roles"]), ["mume:2", "mume:3"])
        self.assertEqual(seen, before)

    def test_a_shipped_model_that_comes_back_is_ignored_and_a_newer_choice_is_taken_whole(self):
        shipped = {"archetype": "man_farmer", "at": "2026-10-01", "by": "hand"}
        rows, same, _ = fu.build_rows([update(1, "mobs", "innkeeper", {"model": shipped})], self.root)
        self.assertEqual((rows, same), ([], [f"{1:032x}"]))
        chosen = {"archetype": "man_smith", "at": "2026-12-20", "by": "hand"}
        self.apply(update(2, "mobs", "innkeeper", {"model": chosen}))
        self.assertEqual(self.keeper()["model"], chosen)

    def test_what_is_off_the_map_or_a_players_stays_out(self):
        record = {"keeper": {"roles": {"mume:9": ["innkeeper"]}}}
        look = {"description": "He nods at Zzyzx.\nAn innkeeper is in an excellent condition.", "at": "2026-12-20"}
        self.apply(update(1, "mobs", "innkeeper", {"sources": {"seen": [record], "examined": [look]}}), players=("zzyzx",))
        sources = self.keeper().get("sources", {})
        self.assertNotIn("keeper", sources.get("seen", [{}])[0])
        self.assertNotIn("description", sources.get("examined", [{}])[0])

    def test_an_exit_of_a_room_off_the_map_is_not_written(self):
        _, lines, taken = self.apply(update(1, "exits", "mume:9", {"west": {"door": "gate"}}))
        self.assertEqual(taken, [])
        self.assertIn("NOT WRITTEN", lines[0])

    def test_a_creature_whose_race_would_change_is_shown_and_not_written(self):
        before = self.keeper()
        _, lines, taken = self.apply(update(1, "mobs", "innkeeper", {"room": ["A dwarven innkeeper stands here."]}),
                                     update(2, "mobs", "old butcher", {"model": {"archetype": "man_smith", "at": "2026-12-20"}}))
        self.assertEqual(taken, [f"{2:032x}"])
        self.assertIn("HELD", " ".join(lines))
        self.assertIn("race man -> dwarf", " ".join(lines))
        self.assertEqual(self.keeper(), before)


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


class Creatures(unittest.TestCase):
    ROWS = json.loads((ROOT / "tests/fixtures/examine_replies.json").read_text())
    INNKEEPER = ("He keeps the inn.\nThe innkeeper is in an excellent condition.\nThe innkeeper is using:\n"
                 "<worn on body>       a plain shirt")

    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.root = Path(self.tmp.name)
        (self.root / "data/mobs").mkdir(parents=True)
        mobs = {"mobs": {"man": {"names": ["A man"]}, "innkeeper": {"names": ["An innkeeper"]}}}
        (self.root / "data/mobs/mobs.json").write_text(fu.dump(mobs))

    def merged(self, key, sources):
        rows, same, _ = fu.build_rows([update(1, "mobs", key, {"sources": sources})], self.root)
        if not rows:
            return None
        known = fu.Known(self.root)
        current = json.loads((self.root / "data/mobs/mobs.json").read_text())["mobs"].get(key, fu.MISSING)
        return fu.merge_entry(known, "mobs", key, current, rows[0]["entry"])

    def test_the_splitter_is_the_clients(self):
        for row in self.ROWS["replies"]:
            parts = fu.split_reply(row["reply"])
            self.assertEqual({k: parts[k] for k in ("description", "condition", "owner", "equipment")},
                             {k: row[k] for k in ("description", "condition", "owner", "equipment")}, row["label"])
        for row in self.ROWS["owners"]:
            if not row["another"]:
                self.assertEqual(fu.names_owner(row["owner"], set(row["names"])), row["same"], row)

    def test_an_older_clients_sightings_are_dropped_except_the_keeper(self):
        seen = {"names": ["a man"], "rooms": ["mume:1"], "room": ["A man is here."], "flags": ["hidden"]}
        self.assertIsNone(self.merged("man", {"seen": [seen]}))
        self.assertIsNone(self.merged("a new creature", {"seen": [seen]}))
        keeper = {"provenance": "answered"}
        self.assertEqual(self.merged("man", {"seen": [{**seen, "keeper": keeper}]})["sources"]["seen"], [{"keeper": keeper}])

    def test_an_older_clients_whole_reply_is_split(self):
        made = self.merged("innkeeper", {"examined": [{"description": self.INNKEEPER, "looked_at": 1}]})
        self.assertEqual(made["sources"]["examined"],
                         [{"description": "He keeps the inn.", "equipment": ["<worn on body>       a plain shirt"]}])

    def test_another_creatures_reply_and_one_without_a_condition_are_dropped(self):
        self.assertIsNone(self.merged("man", {"examined": [{"description": self.INNKEEPER}]}))
        self.assertIsNone(self.merged("man", {"examined": [{"description": "You are hungry."}]}))

    def test_equipment_main_has_is_not_replaced_and_the_first_is_taken(self):
        known = fu.Known(self.root)
        entry = {"sources": {"examined": [{"description": "A man.", "equipment": ["<held>  a cup (used)"]}]}}
        for have, kept in ((["<held>  a mug"], ["<held>  a mug"]), ([], ["<held>  a cup"])):
            current = {"sources": {"examined": [{"description": "A man.", "equipment": have}]}}
            merged = fu.merge_entry(known, "mobs", "man", current, entry)
            self.assertEqual(merged["sources"]["examined"][0]["equipment"], kept)

    def test_line_breaks_clothes_and_the_command_are_already_in_main(self):
        current = {"description": "A man stands tall.", "equipment": ["<held>  a mug"], "with": "examine man", "at": "2026-01-01"}
        path = self.root / "data/mobs/mobs.json"
        path.write_text(fu.dump({"mobs": {"man": {"sources": {"examined": [current]}}}}))
        record = {"description": "A man\nstands  tall.", "equipment": ["<held>  a cup"], "with": "examine 1.man", "at": "2026-02-02"}
        self.assertIsNone(self.merged("man", {"examined": [record]}))

    def test_two_installs_with_other_line_breaks_do_not_conflict(self):
        records = [update(n, "mobs", "cook", {"sources": {"examined": [{"description": text, "equipment": []}]}}, install=str(n) * 8)
                   for n, text in ((1, "A cook at work."), (2, "A cook at\nwork."))]
        rows, _, _ = fu.build_rows(records, self.root)
        self.assertEqual([row["conflicts"] for row in rows], [[], []])

    def test_a_split_record_is_not_split_again(self):
        record = {"description": "A man.\nThe man looks pretty hurt.", "equipment": []}
        self.assertEqual(self.merged("man", {"examined": [record]})["sources"]["examined"], [record])

    def test_a_renamed_creature_keeps_the_reply_that_calls_it_by_its_plain_name(self):
        path = self.root / "data/mobs/mobs.json"
        path.write_text(fu.dump({"mobs": {"horse": {}}}))
        made = self.merged("docile horse", {"examined": [{"description": "A tame beast.\nA horse is in an excellent condition."}]})
        self.assertEqual(made["sources"]["examined"][0]["description"], "A tame beast.")

    def test_the_wear_words_are_the_clients_and_none_is_shipped(self):
        self.assertEqual(list(fu.WEAR), self.ROWS["wear"])
        data = json.loads((ROOT / "data/mobs/mobs.json").read_text())
        for key, mob in data["mobs"].items():
            for record in mob.get("sources", {}).get("examined", []):
                self.assertEqual(record.get("equipment", []), fu.unworn(record.get("equipment", [])), key)

    def test_a_table_with_mugs_on_it_is_no_description(self):
        self.assertEqual(fu.thing_words("line:a table", "On the oak table (here):\na mug"), "")
        self.assertEqual(fu.thing_words("line:a cup", "It is full of a clear liquid."), "")
        self.assertEqual(fu.thing_words("line:a cup", "A cup.\nIt is half full of a brown liquid."), "A cup.")

    def test_no_shipped_description_holds_a_condition_or_equipment(self):
        data = json.loads((ROOT / "data/mobs/mobs.json").read_text())
        for key, mob in data["mobs"].items():
            for record in mob.get("sources", {}).get("examined", []):
                lines = record.get("description", "").split("\n")
                self.assertFalse([x for x in lines if fu.CONDITION.fullmatch(x) or x.startswith("<") or x.endswith(fu.USING)], key)

if __name__ == "__main__":
    unittest.main()
