import contextlib
import io
import json
import sys
import tempfile
import unittest
from pathlib import Path
from unittest import mock

ROOT = Path(__file__).resolve().parent.parent
sys.path[:0] = [str(ROOT), str(ROOT / "tools")]
import hand_conflicts  # noqa: E402
import hand_merge  # noqa: E402
import house_waves  # noqa: E402
import place_by_hand  # noqa: E402
import text_check  # noqa: E402

from tests.test_layout_layers import Small  # noqa: E402
from tests.test_room_facts import write_map  # noqa: E402

CASES = json.loads((ROOT / "tests/hand_conflict_cases.json").read_text(encoding="utf-8"))
HAND = hand_conflicts.HAND


def placed(at, was, spec):
    return {"position": {"at": at, "was": was, "origin": "hand", "evidence": "a word (the user) (tools/place_by_hand.py, %s)" % spec}}


def layer(rooms=None, spaces=None):
    return {"schema": 4, "world": "mume", "rooms": rooms or {}, "spaces": spaces or {}}


FOUND_CAVE = {
    91: ["101", "A Street", "Bree", "CITY", (50, 0, 0), {"down": [94]}, {}, "A street."],
    94: ["104", "A Hollow", "Bree", "CAVERN", (20, 90, -1), {"up": [91], "east": [95]}, {}, "A hollow."],
    95: ["105", "Deep in the Hollow", "Bree", "CAVERN", (21, 90, -1), {"west": [94]}, {}, "The hollow ends."],
}
WEST, SOUTH = {"mume:1031": placed([5, 5, 0], [1, -1, 0], "west")}, {"mume:1030": placed([5, 5, 0], [0, -1, 0], "south")}


class MadeUpMap(unittest.TestCase):
    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.small = Small(folder.name)
        self.small.map = str(Path(folder.name, "cases"))
        write_map(self.small.map, FOUND_CAVE | {int(room): [str(1000 + int(room)), "Room " + room, "Bree", given.get("terrain", "FIELD"), tuple(given["cell"]),
                                               {way: [int(to)] for way, to in given["exits"].items()}, {}, "A room."] for room, given in CASES["rooms"].items()})
        for name, value in (("ask", self.ask), ("hits_path", lambda: Path(folder.name, "hits.json"))):
            patched = mock.patch.object(hand_conflicts, name, value)
            patched.start()
            self.addCleanup(patched.stop)
        self.folder = Path(folder.name)

    def ask(self, layers=None, specs=None):
        sources = {}
        for rel, given in (layers or {}).items():
            path = self.folder / ("asked-" + Path(rel).name)
            path.write_text(given if isinstance(given, str) else json.dumps(given), encoding="utf-8")
            sources[rel] = str(path)
        return hand_conflicts.answer(self.small.project, self.small.map, sources, specs)

    def laid(self, given):
        path = self.folder / "laid.json"
        path.write_text(json.dumps(given), encoding="utf-8")
        return hand_conflicts.laid_out(self.small.project, self.small.map, {HAND: str(path)}).layout

    def spec(self, name, room, at, frame=""):
        path = self.folder / (name + ".json")
        path.write_text(json.dumps({"name": name, "who": "the user 2026-01-01",
                                    "rooms": [{"room": "map:%d" % room, "frame": frame, "at": at, "evidence": "a word (the user)"}]}), encoding="utf-8")
        return str(path)


class TheRule(MadeUpMap):
    def test_each_case_has_the_conflicts_the_game_finds(self):
        for name, case in CASES["cases"].items():
            with self.subTest(name):
                found = self.ask({HAND: layer(case.get("rooms"), case.get("spaces"))})
                self.assertEqual([" ".join(one.ids) for one in found if one.kind == "clash"], case["clashes"], found)
                self.assertEqual([one.ids[0] for one in found if one.kind == "lost"], case["lost"], found)

    def test_a_bridge_its_deck_and_the_room_under_it_share_by_design(self):
        for field, value in (("bridges", {"1": True}), ("decks", {"31": [[], []]}), ("under", {"31": ["1", "", ""]})):
            with self.subTest(field):
                layout = self.laid(layer(WEST | {"mume:1031": placed([0, 0, 0], [1, -1, 0], "west")}))
                self.assertEqual(hand_conflicts.clashing(layout), [("1", "31")])
                getattr(layout.land, field).update(value)
                self.assertEqual(hand_conflicts.clashing(layout), [])

    def test_a_room_of_a_space_stood_on_the_land_is_not_raised_off_another(self):
        from bake.layout_py import map_layout
        case = CASES["cases"]["one of them raised off it"]
        layout = self.laid(layer(case["rooms"], case["spaces"]))
        self.assertEqual(hand_conflicts.clashing(layout), [])
        layout.frames.spaces["space:tunnel"]["entry"]["land"] = "rooms"
        with mock.patch.object(map_layout, "realised", return_value=True):
            self.assertEqual(hand_conflicts.clashing(layout), [("11", "12")])

    def test_a_place_known_to_be_lost_is_not_a_conflict(self):
        rooms = CASES["cases"]["a place whose cell moved"]["rooms"]
        self.assertEqual(len(self.ask({HAND: layer(rooms)})), 1)
        with mock.patch.object(hand_conflicts, "known_lost", return_value={"mume:1031"}):
            self.assertEqual(self.ask({HAND: layer(rooms)}), [])

    def test_a_clash_names_both_rooms_their_cells_and_who_placed_each(self):
        found = self.ask({HAND: layer(WEST | SOUTH)})
        self.assertEqual([one.rooms for one in found], [("mume:1030", "mume:1031")])
        for word in ("Room 30 (30, mume:1030, placed by spec south)", "Room 31 (31, mume:1031, placed by spec west)", "5, 5", "storey 0", "the world"):
            self.assertIn(word, found[0].words)

    def test_only_what_the_change_makes_counts_and_the_writers_own_rooms(self):
        both = layer(WEST | SOUTH)
        moved = layer(WEST | SOUTH | {"mume:1012": placed([9, 9, 0], [3, 1, 0], "far")})
        self.assertEqual(hand_conflicts.made({HAND: both}, {HAND: moved}), [])
        self.assertEqual(len(hand_conflicts.made({HAND: both}, {HAND: moved}, {"31"})), 1)
        self.assertEqual(len(hand_conflicts.made({HAND: layer(WEST)}, {HAND: both})), 1)


class TheWaysIn(MadeUpMap):
    def test_a_spec_that_moves_a_room_of_no_line_of_its_own_onto_another_is_refused(self):
        tunnel = {"space:tunnel": {"rooms": ["mume:1010", "mume:1011", "mume:1012"], "front": "mume:1002 north", "display": "instance", "origin": "hand"}}
        before = layer({"mume:1031": placed([2, 1, 0], [1, -1, 0], "west")}, tunnel)
        after = layer(before["rooms"], {"space:tunnel": {"state": "rejected"}})
        with mock.patch.object(place_by_hand, "separated_by", return_value=[]):
            said = place_by_hand.guard({"name": "flat", "rooms": [], "spaces": {"space:tunnel": {"state": "rejected"}}}, before, after)
        self.assertEqual(len(said), 1, said)
        self.assertIn("placed by spec west", said[0])
        self.assertIn("(11, mume:1011, placed by the map)", said[0])

    def test_where_the_map_cannot_be_laid_out_the_games_layout_answers_for_the_specs_rooms(self):
        def unanswered(layers=None):
            raise hand_conflicts.NotAnswered("found.json is older")
        rooms = {"rooms": {"31": {"lost": [], "clashes": ["A and B at 1, 2, 0"], "key": "mume:1031"}}}
        err = io.StringIO()
        with mock.patch.object(hand_conflicts, "ask", unanswered), mock.patch.object(place_by_hand, "probe", return_value=rooms), \
                mock.patch.object(place_by_hand, "separated_by", return_value=[]), contextlib.redirect_stderr(err):
            said = place_by_hand.guard({"name": "one", "rooms": [{"room": "map:31"}]}, layer(), layer(WEST))
        self.assertEqual(said, ["clash: A and B at 1, 2, 0"])
        self.assertIn("the rest of the map is not", err.getvalue())

    def test_a_tool_that_writes_lines_itself_writes_nothing_on_a_conflict(self):
        path = self.folder / "layout_hand.json"
        path.write_text(json.dumps(layer(WEST)), encoding="utf-8")
        before = path.read_bytes()
        with mock.patch.object(place_by_hand, "LAYER", str(path)):
            with self.assertRaises(SystemExit) as stop:
                place_by_hand.write_asked({HAND: layer(WEST)}, {HAND: layer(WEST | SOUTH)})
            self.assertEqual(path.read_bytes(), before)
            self.assertIn("nothing is written", str(stop.exception))
            place_by_hand.write_asked({HAND: layer(WEST)}, {HAND: layer(WEST | {"mume:1030": placed([6, 5, 0], [0, -1, 0], "south")})})
        self.assertIn("mume:1030", path.read_text(encoding="utf-8"))

    def test_two_branches_each_fine_are_refused_joined(self):
        base, ours, theirs = (json.dumps(one, indent=1) for one in (layer(), layer(WEST), layer(SOUTH)))
        self.assertEqual([self.ask({HAND: one}) for one in (ours, theirs)], [[], []])
        clashes = hand_merge.placed_twice(HAND, base, ours, theirs, hand_merge.merge_text(base, ours, theirs))
        self.assertEqual(len(clashes), 1)
        self.assertIn("mume:1030: line changed by theirs; mume:1031: line changed by ours", clashes[0])
        path, err, stages = self.folder / "merged.json", io.StringIO(), {1: base, 2: ours, 3: theirs}
        with mock.patch.object(hand_merge, "_stage", lambda n, _path: stages[n]), mock.patch.object(hand_merge, "LAYOUT", str(path)), \
                mock.patch.object(hand_conflicts, "joined", return_value=clashes), contextlib.redirect_stderr(err):
            self.assertEqual(hand_merge.main([str(path)]), 1)
        self.assertFalse(path.exists())
        self.assertIn("refused, nothing is written", err.getvalue())

    def test_a_line_written_by_hand_is_a_fault_of_the_branch(self):
        now = text_check.Change("HEAD", {HAND: HAND}, set())
        for before, faults, skips in ((layer(WEST), 1, 0), (layer(WEST | SOUTH), 0, 1)):
            with mock.patch.object(hand_conflicts, "sources_at", return_value={HAND: before}), \
                    mock.patch.object(hand_conflicts, "left_standing", return_value=[]):
                self.small.write(HAND, layer(WEST | SOUTH))
                result = text_check.check_places(now)
            self.assertEqual((len(result.faults), len(result.skips), result.ran), (faults, skips, True), result)
        self.assertEqual(text_check.check_places(text_check.Change("HEAD", {"README.md": "README.md"}, set())), text_check.Result())

    def test_a_spec_not_applied_is_asked_as_if_it_were(self):
        self.small.write(HAND, layer(WEST))
        layer_path = Path(self.small.project, HAND)
        before = layer_path.read_bytes()
        spec = self.spec("made_up_south", 30, [5, 5, 0])
        with mock.patch.object(place_by_hand, "probe", side_effect=AssertionError("no game")), \
                mock.patch.object(hand_conflicts, "specs_of", return_value=[spec]):
            new, _held = hand_conflicts.since("HEAD", ["tools/place_by_hand/made_up_south.json"])
        self.assertEqual([(one.kind, one.rooms, one.placed_by) for one in new],
                         [("clash", ("mume:1030", "mume:1031"), ("spec made_up_south", "spec west"))])
        self.assertEqual(layer_path.read_bytes(), before)
        self.assertEqual(self.ask(specs=[self.spec("made_up_far", 30, [9, 9, 0])]), [])

    def test_a_spec_that_cannot_be_applied_is_said(self):
        self.small.write(HAND, layer())
        found = self.ask(specs=[self.spec("made_up_nowhere", 999, [9, 9, 0])])
        self.assertEqual([(one.kind, one.rooms) for one in found], [("spec", ("made_up_nowhere.json",))])
        self.assertIn("No room 999", found[0].words)

    def test_a_change_of_the_map_itself_is_asked_and_blamed(self):
        self.small.write(HAND, layer(WEST | SOUTH))
        new, held = hand_conflicts.since("HEAD", ["data/map/rooms/a.txt"])
        self.assertEqual((len(new), held), (1, []))


HOUSE_ROOMS = {"744": {"name": "Above a Mine", "server": "9", "x": "0", "y": "0", "z": "0"},
               "745": {"name": "A Slope", "server": "8", "x": "1", "y": "0", "z": "0"},
               "746": {"name": "Far", "server": "7", "x": "9", "y": "0", "z": "0"}}
BESIDE_THE_HOUSE = {key: {"hand": [{"prop": "boulder", "at": [1, 2]}]} for key in ("mume:8", "mume:7")}


class WhatStoodOnABuildingsGround(unittest.TestCase):
    def said(self, before, after):
        census = {HAND: layer(BESIDE_THE_HOUSE), house_waves.CENSUS_REL: layer(before)}, {HAND: layer(BESIDE_THE_HOUSE), house_waves.CENSUS_REL: layer(after)}
        return hand_conflicts.left_standing(*census, rooms=HOUSE_ROOMS)

    def test_a_removed_building_names_what_a_hand_stood_beside_it(self):
        house = {"mume:9": {"house_model": "a.glb"}}
        said = self.said(house, {})
        self.assertEqual(len(said), 1)
        self.assertIn("Above a Mine (744)", said[0])
        self.assertIn("A Slope (745) still stands on the land: 1 boulder", said[0])
        self.assertEqual(self.said(house, house), [])
        self.assertEqual(self.said({}, house), [])


class TheNet(MadeUpMap):
    def setUp(self):
        super().setUp()
        patched = mock.patch.object(hand_conflicts, "late_branch", return_value="land/made-up")
        self.late_branch = patched.start()
        self.addCleanup(patched.stop)

    def test_one_clash_amended_again_is_one_hit(self):
        conflicts = self.ask({HAND: layer(WEST | SOUTH)})
        for commit in ("abc1234", "def5678", "0a1b2c3"):
            with mock.patch.object(hand_conflicts, "written_in", return_value=commit):
                hand_conflicts.record(conflicts, "a late check")
        hits = hand_conflicts.read_hits()
        self.assertEqual([(hit["written_in"], hit["branch"]) for hit in hits], [(["abc1234", "abc1234"], "land/made-up")])
        self.assertIn("placing hits open: 1: clash mume:1030 and mume:1031 on land/made-up", hand_conflicts.hits_line(hits))
        self.assertEqual(hand_conflicts.hits_line([]), "")

    def test_the_same_rooms_placed_on_each_other_again_are_a_new_hit(self):
        conflicts = self.ask({HAND: layer(WEST | SOUTH)})
        for branch, commit in (("land/one", "abc1234"), ("main", "abc1234"), ("land/two", "def5678"), ("main", "def5678"), ("main", "0a1b2c3"), ("main", "0a1b2c3")):
            self.late_branch.return_value = branch
            with mock.patch.object(hand_conflicts, "written_in", return_value=commit):
                hand_conflicts.record(conflicts, "a late check")
        self.assertEqual([hit["branch"] for hit in hand_conflicts.read_hits()], ["land/one", "land/two", "main"])

    def test_a_clash_on_an_authors_branch_is_said_and_not_counted(self):
        conflicts = self.ask({HAND: layer(WEST | SOUTH)})
        self.late_branch.return_value = ""
        said = hand_conflicts.late("a late check", conflicts)
        self.assertEqual(hand_conflicts.read_hits(), [])
        self.assertIn("clash: ", said)
        self.assertIn("these are not counted", said)

    def test_a_crash_is_not_said_as_a_conflict(self):
        with mock.patch.object(hand_conflicts, "read_hits", side_effect=KeyError("hits")), contextlib.redirect_stderr(io.StringIO()) as said:
            self.assertEqual(hand_conflicts.main(["hits"]), hand_conflicts.CRASHED)
        self.assertIn("no conflict is claimed", said.getvalue())

    def test_the_asking_process_takes_the_specs(self):
        with mock.patch.object(hand_conflicts, "answer", return_value=[]) as answer, contextlib.redirect_stdout(io.StringIO()):
            self.assertEqual(hand_conflicts.main(["answer", "--spec=a.json", "--spec=b.json"]), 0)
        self.assertEqual(answer.call_args.kwargs["specs"], ["a.json", "b.json"])

    def test_a_hit_is_listed_once_with_who_placed_the_rooms(self):
        conflicts = self.ask({HAND: layer(WEST | SOUTH)})
        with mock.patch.object(hand_conflicts, "written_in", return_value="abc1234"):
            said = hand_conflicts.late("a late check", conflicts)
            hand_conflicts.late("another late check", conflicts)
        hits = hand_conflicts.read_hits()
        self.assertEqual(len(hits), 1)
        self.assertEqual((hits[0]["rooms"], hits[0]["placed_by"], hits[0]["written_in"], hits[0]["found_by"]),
                         (["mume:1030", "mume:1031"], ["spec south", "spec west"], ["abc1234", "abc1234"], "a late check"))
        self.assertIn("slipped past the tools: 1", said)
        self.assertIn("names the way in", said)

    def test_the_smokes_words_are_read(self):
        found = hand_conflicts.named_hits(["clash:mume:1,mume:2", "lost:mume:3"], layer({"mume:3": placed([0, 0, 0], [0, 0, 0], "west")})["rooms"])
        self.assertEqual([(one.kind, one.rooms, one.placed_by) for one in found],
                         [("clash", ("mume:1", "mume:2"), ("the map", "the map")), ("lost", ("mume:3",), ("spec west",))])
        with self.assertRaises(SystemExit):
            hand_conflicts.named_hits(["clash:mume:1"], {})


if __name__ == "__main__":
    unittest.main()
