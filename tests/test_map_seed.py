from __future__ import annotations

import json
import os
import shutil
import sys
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [ROOT, os.path.join(ROOT, "tools")]
from bake.shared import map_seed, mapxml, paths  # noqa: E402
from bake.shared.map_seed import Exit, Room, Seed, SeedError  # noqa: E402
import map_import  # noqa: E402

FIXTURE = os.path.join(ROOT, "tests", "fixtures", "parity", "map_seed")
EXPECTED = os.path.join(ROOT, "tests", "fixtures", "parity", "map_seed.json")


def files_of(folder):
    out = {}
    for rel in map_seed.files(folder):
        with open(os.path.join(folder, rel), encoding="utf-8", newline="") as handle:
            out[rel] = handle.read()
    return out


class Parity(unittest.TestCase):
    def test_the_fixture_reads_as_the_parity_file_says(self):
        with open(EXPECTED, encoding="utf-8") as handle:
            want = json.load(handle)
        got = map_seed.neutral(map_seed.read(FIXTURE))
        self.assertEqual(got["rooms"], want["rooms"])
        self.assertEqual(got["markers"], want["markers"])

    def test_the_bake_views_read_the_seed(self):
        rooms = {r.id: r for r in mapxml.rooms_of(FIXTURE)}
        self.assertEqual((rooms["3"].server, rooms["3"].terrain, rooms["3"].mobflags), ("8494939", "CITY", ("SHOP", "QUEST_MOB")))
        self.assertEqual([(e.dir, e.to, e.flags) for e in rooms["3"].exits][:2],
                         [("north", ("4",), ("DOOR", "DAMAGE")), ("east", ("1004", "4"), ())])
        raw, exits = mapxml.raw_rooms(FIXTURE)
        self.assertEqual(raw[3]["@fingerprint"], "e714b6ccaf4e")
        self.assertEqual(raw[4]["more"], {"sundeath": ["NO_SUNDEATH"]})
        self.assertEqual(exits[3][0]["door_name"], "stone panel")


class ByteStable(unittest.TestCase):
    def assert_stable(self, folder):
        before = files_of(folder)
        self.assertEqual(map_seed.texts(map_seed.read(folder)), before)

    def test_the_fixture(self):
        self.assert_stable(FIXTURE)

    def test_the_checkouts_seed(self):
        if not map_seed.is_seed(paths.seed_dir()):
            self.skipTest("no data/map in this checkout")
        self.assert_stable(paths.seed_dir())


class Export(unittest.TestCase):
    def test_a_seed_through_mmappers_xml_is_the_same_seed_and_the_xml_the_same_bytes(self):
        seed = map_seed.read(FIXTURE)
        with tempfile.TemporaryDirectory() as folder:
            xml = os.path.join(folder, "map.xml")
            with open(xml, "wb") as handle:
                handle.write(map_seed.export_xml(seed))
            again = map_import.read_export(xml)
            self.assertEqual(map_seed.texts(Seed([i for i in seed.info if not i[0].startswith("base")], seed.rooms, seed.markers)),
                             map_seed.texts(again))
            with open(xml, "rb") as handle:
                self.assertEqual(map_seed.export_xml(again), handle.read())

    def test_the_digest_of_a_seed_is_the_seed(self):
        import shutil
        with tempfile.TemporaryDirectory() as folder:
            copy = os.path.join(folder, "map")
            shutil.copytree(FIXTURE, copy)
            self.assertEqual(map_seed.file_digest(copy, "sha1"), map_seed.file_digest(FIXTURE, "sha1"))
            room = os.path.join(copy, map_seed.files(copy)[-1])
            with open(room, "a") as handle:
                handle.write("\n")
            self.assertNotEqual(map_seed.file_digest(copy, "sha1"), map_seed.file_digest(FIXTURE, "sha1"))


class Refusals(unittest.TestCase):
    GOOD = "room mm:5\nid 5\nname A\ncoord 0 0 0\nexit north\n  to 6\n"

    def refused(self, text):
        with self.assertRaises(SeedError):
            map_seed.parse_rooms(text)

    def test_the_good_one_reads(self):
        self.assertEqual(map_seed.format_rooms(map_seed.parse_rooms(self.GOOD)), self.GOOD)

    def test_what_the_writer_would_not_write(self):
        self.refused(self.GOOD[:-1])
        self.refused(self.GOOD + "room mm:6\nid 6\ncoord 0 0 0\n")
        self.refused(self.GOOD.replace("name A\n", "name A\n|x\n|y\n"))
        self.refused(self.GOOD.replace("name A\n", "name\n|one\n"))
        self.refused(self.GOOD.replace("name A\n", "name \n"))
        self.refused(self.GOOD.replace("id 5\n", ""))
        self.refused(self.GOOD.replace("room mm:5", "room mm:7"))
        self.refused(self.GOOD.replace("coord 0 0 0\n", ""))
        self.refused(self.GOOD.replace("  to 6\n", "  bogus 6\n"))
        self.refused(self.GOOD.replace("room mm:5", "room mume:x5"))

    def test_a_room_in_another_rooms_file_is_refused(self):
        with tempfile.TemporaryDirectory() as folder:
            shutil.copytree(FIXTURE, os.path.join(folder, "seed"))
            seed = os.path.join(folder, "seed")
            os.rename(os.path.join(seed, "rooms", "001.txt"), os.path.join(seed, "rooms", "002.txt"))
            with self.assertRaises(SeedError):
                map_seed.read(seed)


def room(rid, server, items):
    return Room(map_seed.room_key(rid, server), [("id", str(rid))] + items)


class Merge(unittest.TestCase):

    def seed(self, *rooms):
        return Seed([("type", "mmapper2xml"), ("version", "1.0.0")], list(rooms), [])

    def base_room(self, **over):
        items = {"name": "Hall", "coord": "0 0 0", "terrain": "CITY"}
        items.update(over)
        exits = [("exit", Exit("north", [("to", "2")])), ("exit", Exit("south", [("to", "3")]))]
        return room(1, "9", [(k, v) for k, v in items.items() if v is not None] + exits)

    def test_a_field_only_mmapper_changed_is_taken_only_ours_kept_both_a_conflict(self):
        base = self.seed(self.base_room())
        ours = self.seed(self.base_room(name="Great Hall", terrain="INDOORS"))
        theirs = self.seed(self.base_room(coord="5 0 0", terrain="FIELD"))
        merged, conflicts, _ = map_import.merge(base, ours, theirs)
        got = merged.rooms[0]
        self.assertEqual((got.first("name"), got.first("coord"), got.first("terrain")), ("Great Hall", "5 0 0", "INDOORS"))
        self.assertEqual(len(conflicts), 1)
        self.assertIn("terrain", conflicts[0])

    def test_an_exit_is_merged_by_its_direction(self):
        base = self.seed(self.base_room())
        dropped = self.base_room()
        dropped.items = [i for i in dropped.items if not (i[0] == "exit" and i[1].dir == "north")]
        theirs = self.base_room()
        theirs.items = [i if not (i[0] == "exit" and i[1].dir == "south") else ("exit", Exit("south", [("to", "4")])) for i in theirs.items]
        merged, conflicts, _ = map_import.merge(base, self.seed(dropped), self.seed(theirs))
        self.assertEqual(conflicts, [])
        self.assertEqual([(e.dir, e.to) for e in merged.rooms[0].exits], [("south", ["4"])])

    def test_an_edited_exit_mmapper_changed_too_is_a_conflict_and_stays_ours(self):
        base = self.seed(self.base_room())
        ours = self.base_room()
        ours.items = [i for i in ours.items if not (i[0] == "exit" and i[1].dir == "north")]
        theirs = self.base_room()
        theirs.items = [i if not (i[0] == "exit" and i[1].dir == "north") else ("exit", Exit("north", [("to", "7")])) for i in theirs.items]
        merged, conflicts, _ = map_import.merge(base, self.seed(ours), self.seed(theirs))
        self.assertEqual(len(conflicts), 1)
        self.assertNotIn("north", [e.dir for e in merged.rooms[0].exits])

    def test_rooms_added_and_removed(self):
        base = self.seed(self.base_room(), room(5, "", [("coord", "1 1 0")]))
        ours = self.seed(self.base_room(name="Edited"), room(5, "", [("coord", "1 1 0")]), room(8, "", [("coord", "2 2 0")]))
        theirs = self.seed(room(6, "", [("coord", "3 3 0")]))
        merged, conflicts, counts = map_import.merge(base, ours, theirs)
        self.assertEqual([r.id for r in merged.rooms], [1, 6, 8])
        self.assertEqual(len(conflicts), 1)
        self.assertEqual(counts["removed"], 1)

    def test_a_reimport_of_the_same_export_changes_nothing(self):
        with tempfile.TemporaryDirectory() as folder:
            xml = os.path.join(folder, "map.xml")
            with open(xml, "wb") as handle:
                handle.write(map_seed.export_xml(map_seed.read(FIXTURE)))
            seed = os.path.join(folder, "seed")
            map_import.run(xml, seed, say=lambda *_: None)
            before = files_of(seed)
            edited = map_seed.read(seed)
            four = edited.by_id()[4]
            four.items[[t for t, _ in four.items].index("name")] = ("name", "Edited")
            map_seed.write(seed, edited)
            conflicts, _, _ = map_import.run(xml, seed, base=xml, say=lambda *_: None)
            self.assertEqual(conflicts, [])
            after = files_of(seed)
            self.assertNotEqual(after["rooms/000.txt"], before["rooms/000.txt"])
            self.assertIn("name Edited\n", after["rooms/000.txt"])


class SeedRooms(unittest.TestCase):

    def seed(self, *rooms):
        return Seed([("type", "mmapper2xml"), ("version", "1.0.0")], list(rooms), [])

    def ours(self):
        return self.seed(room(1, "100", [("name", "Square"), ("coord", "10 10 0")]),
                         room(2, "101", [("name", "Road"), ("coord", "11 10 0")]))

    def reference(self):
        return self.seed(room(50, "100", [("name", "Square"), ("coord", "0 0 0")]),
                         room(51, "101", [("name", "Road"), ("coord", "1 0 0")]),
                         room(60, "900", [("name", "Death Hall"), ("coord", "3 0 0")]),
                         room(70, "901", [("name", "Cell"), ("coord", "1 0 0"),
                                          ("exit", Exit("north", [("to", "71")]))]),
                         room(71, "902", [("name", "Yard"), ("coord", "1 1 0"),
                                          ("exit", Exit("south", [("to", "70")])),
                                          ("exit", Exit("east", [("to", "50")]))]))

    def test_mmappers_seed_list_is_read_from_its_source(self):
        with tempfile.TemporaryDirectory() as folder:
            cpp = os.path.join(folder, "World-BaseMap.cpp")
            with open(cpp, "w", encoding="utf-8") as handle:
                handle.write("static const std::unordered_set<ServerRoomId> seeds = {\n"
                             "    ServerRoomId{900}, // a\n    ServerRoomId{901},\n};\nServerRoomId{5};\n")
            self.assertEqual(map_import.mmapper_seeds(cpp), ["mume:900", "mume:901"])

    def test_a_seed_room_the_map_lacks_comes_from_the_reference_with_the_rooms_it_reaches(self):
        merged, added = map_import.add_seed_rooms(self.ours(), self.reference(), ["mume:100", "mume:900", "mume:901"])
        self.assertEqual([r.key for r in added], ["mume:900", "mume:901", "mume:902"])
        by_key = merged.by_key()
        self.assertEqual([by_key[k].id for k in ("mume:900", "mume:901", "mume:902")], [3, 4, 5])
        self.assertEqual(by_key["mume:900"].coord(), (13, 10, 0))
        self.assertEqual([(e.dir, e.to) for e in by_key["mume:902"].exits], [("south", ["4"]), ("east", ["1"])])
        coords = [r.coord() for r in merged.rooms]
        self.assertEqual(len(coords), len(set(coords)))
        self.assertNotEqual(by_key["mume:901"].coord(), by_key["mume:101"].coord())

    def test_nothing_is_added_when_every_seed_room_is_there(self):
        merged, added = map_import.add_seed_rooms(self.ours(), self.reference(), ["mume:100"])
        self.assertEqual(added, [])
        self.assertEqual(len(merged.rooms), 2)

    def test_a_seed_room_no_map_holds_is_refused(self):
        with self.assertRaises(SeedError):
            map_import.add_seed_rooms(self.ours(), self.reference(), ["mume:999"])

    def test_an_import_lacking_a_seed_room_without_a_reference_is_refused(self):
        with tempfile.TemporaryDirectory() as folder:
            xml = os.path.join(folder, "map.xml")
            with open(xml, "wb") as handle:
                handle.write(map_seed.export_xml(map_seed.read(FIXTURE)))
            with self.assertRaises(SeedError):
                map_import.run(xml, os.path.join(folder, "seed"), say=lambda *_: None, seeds=["mume:424242"])

    def test_the_checkouts_map_holds_every_room_mmapper_seeds(self):
        source = map_import.mmapper_source()
        if not map_seed.is_seed(paths.seed_dir()) or not os.path.isfile(source):
            self.skipTest("no data/map or no MMapper checkout beside this one")
        self.assertEqual(map_import.missing_seeds(map_seed.read(paths.seed_dir()), map_import.mmapper_seeds(source)), [])


class Markers(unittest.TestCase):
    def test_numbers_are_read_as_godots_is_valid_float(self):
        for good in ("90", "-12.5", "+.5", "5.", "1e3", "1.e-2"):
            self.assertTrue(map_seed.is_valid_float(good), good)
        for bad in ("", "-", ".", "nan", "inf", "-inf", "1_0", " 1", "1 ", "1E3", "e3", "0x10", "\u0661"):
            self.assertFalse(map_seed.is_valid_float(bad), bad)

    def test_a_marker_is_placed_in_cells_and_turned(self):
        marker = map_seed.marker([("type", "TEXT"), ("angle", "45"), ("pos1", "250 -100 3"), ("text", " Bree ")])
        self.assertEqual(marker, {"type": "TEXT", "class": "", "text": "Bree", "angle": 45.0, "at": [2.5, -1.0, 3.0]})

    def test_a_bad_angle_or_position_stops_the_read(self):
        for items in ([("angle", "nan")], [("angle", "1_0")], [("pos1", "1 2")], [("pos2", "1 inf 0")]):
            with self.assertRaises(SeedError, msg=items):
                map_seed.marker(items)


if __name__ == "__main__":
    unittest.main()
