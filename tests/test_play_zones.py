"""The play zone record (FEAT.268, bake/play_zones.py): what any record satisfies, from the hand's rows and the cave hook alike."""
import json
import os
import sys
import tempfile
import unittest
from unittest import mock

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)

from bake.shared import keys
from bake import play_zones
from bake.inputs import hand_layers  # noqa: E402

ROW = {"id": "PZ.t", "scale": 0.4, "reason": "test", "author": "test", "made": "2026-11-24"}


class Record(unittest.TestCase):
    def test_each_form_gives_an_outline_round_its_stand_point(self):
        for zone in ({"disc": {"at": [3.0, -2.0]}}, {"rect": {"at": [0.0, 0.0], "size": [5.0, 0.8], "turn": 30}},
                     {"polygon": [[-2, -2], [-2, 2], [2, 2], [2, -2]]},
                     {"mask": {"origin": [-2.0, -2.0], "cell": 1.0, "rows": ["0110", "1111", "1111", "0110"]}}):
            rec = play_zones.record(0.4, zone)
            self.assertEqual(play_zones.fault(rec), "", zone)
            self.assertGreater(play_zones.area2(play_zones._points(rec["zone"])), 0, zone)
            self.assertTrue(play_zones.inside(play_zones._points(rec["zone"]), rec["stand"]), zone)

    def test_a_disc_is_the_active_area_at_the_figure_size(self):
        rec = play_zones.record(0.5, {"disc": {"at": [0.0, 0.0]}})
        self.assertAlmostEqual(max(abs(x) for x, _ in rec["zone"]), play_zones.DISC_RADIUS * 0.5, places=3)

    def test_a_mask_keeps_its_largest_piece_and_follows_its_floor(self):
        pts = play_zones.mask_outline({"origin": [0, 0], "cell": 1, "rows": ["1100", "1100", "0001"]})
        self.assertEqual(sorted(pts), sorted([(0, 0), (2, 0), (2, 2), (0, 2)]))
        notch = play_zones.mask_outline({"rows": ["111", "100", "111"]})
        self.assertGreater(len(notch), 4)          # not a square: it follows the floor

    def test_the_checks_refuse_what_cannot_stand(self):
        bad = {
            "scale": play_zones.record(0.2, {"disc": {"at": [0, 0], "radius": 1}}),
            "out": play_zones.record(0.5, {"disc": {"at": [7.5, 0], "radius": 1}}),
            "stand": play_zones.record(0.5, {"disc": {"at": [0, 0]}}, stand=[5, 5]),
            "cross": play_zones.record(0.5, {"polygon": [[0, 0], [2, 2], [2, 0], [0, 2]]}, stand=[1, 0.5]),
            "narrow": play_zones.record(1.0, {"rect": {"at": [0, 0], "size": [4, 0.2]}}),
        }
        for name, rec in bad.items():
            self.assertNotEqual(play_zones.fault(rec), "", name)


class Sources(unittest.TestCase):
    def test_a_room_takes_its_own_zone_else_the_row_and_its_own_scale(self):
        row = dict(ROW, zone={"disc": {"at": [0, 0]}}, rooms={"mume:101": {}, "mm:2": {"zone": {"disc": {"at": [4, 0]}}, "scale": 0.6}})
        rooms = play_zones.hand_records([row])
        self.assertEqual(rooms["mume:101"]["stand"], [0.0, 0.0])
        self.assertEqual((rooms["mm:2"]["stand"], rooms["mm:2"]["scale"]), ([4.0, 0.0], 0.6))

    def test_the_dressing_is_scaled_unless_the_row_or_room_says_none(self):
        row = dict(ROW, zone={"disc": {"at": [0, 0]}}, rooms={"mume:101": {}, "mm:2": {"dressing": "none"}})
        rooms = play_zones.hand_records([row])
        self.assertEqual((rooms["mume:101"]["dressing"], rooms["mm:2"]["dressing"]), ("scaled", "none"))
        with self.assertRaises(hand_layers.HandLayerError):
            play_zones.hand_records([dict(row, dressing="tiny")])

    def test_a_bad_hand_row_stops_the_bake(self):
        for row in (dict(ROW, rooms={"mume:101": {}}),
                    dict(ROW, reason="", rooms={"mume:101": {"zone": {"disc": {"at": [0, 0]}}}}),
                    dict(ROW, scale=0.1, rooms={"mume:101": {"zone": {"disc": {"at": [0, 0]}}}})):
            with self.assertRaises(hand_layers.HandLayerError):
                play_zones.hand_records([row])

    def test_the_hand_wins_over_the_cave_and_a_bad_cave_row_is_listed_not_fatal(self):
        with tempfile.TemporaryDirectory() as out:
            with open(os.path.join(out, play_zones.CAVE_FILE), "w") as handle:
                json.dump({"rooms": {"1": play_zones.cave_row(0.5, {"disc": {"at": [0, 0]}}),
                                     "2": play_zones.cave_row(0.7, {"mask": {"origin": [-3, -3], "cell": 1, "rows": ["111111"] * 6}}),
                                     "3": play_zones.cave_row(0.1, {"disc": {"at": [0, 0]}})}}, handle)
            resolve = keys.resolver({1: {"server": "101"}, 2: {}}, own=True)
            row = dict(ROW, rooms={"mume:101": {"zone": {"disc": {"at": [2, 0]}}}})
            doc = play_zones.build([row], out, resolve=resolve)
        self.assertEqual(doc["rooms"]["1"]["source"], "hand")
        self.assertEqual(doc["rooms"]["2"]["source"], "cave")
        self.assertEqual([r["room"] for r in doc["refused"]], ["3"])
        self.assertEqual(doc["shadowed"], [{"room": "1", "source": "cave", "by": "hand"}])

    def test_a_room_that_stands_on_a_piece_keeps_its_zone_on_the_pieces_floor(self):
        floor = {"line": [[0, 1, 0], [2, 1, 0], [4, 0, 0], [6, 0, 0], [8, -1, 0]], "half": 1.0, "stand": [2, 3]}
        on = {"polygon": [[4, -1], [6, -1], [6, 1], [4, 1]]}
        for zone, piece, holds in ((on, "a_stair", True), ({"polygon": [[4, -1], [6, -1], [6, 2], [4, 1]]}, "a_stair", False),
                                   ({"polygon": [[0, -1], [6, -1], [6, 1], [0, 1]]}, "a_stair", False), (on, "a_chair", False)):
            row = dict(ROW, scale=1.0, rooms={"mume:101": {"zone": zone, "piece": piece}})
            with mock.patch.object(play_zones, "floor_of", {"a_stair": floor}.get):
                if holds:
                    self.assertEqual(play_zones.hand_records([row])["mume:101"]["piece"], piece)
                else:
                    with self.assertRaises(hand_layers.HandLayerError):
                        play_zones.hand_records([row])

    def test_the_shipped_rows_all_compile(self):
        rows = hand_layers.read("play_zones").get("play_zones") or []
        for room, rec in play_zones.hand_records(rows).items():
            self.assertEqual(play_zones.fault(rec), "", room)
            self.assertTrue(keys.is_room_key(room), room)


if __name__ == "__main__":
    unittest.main()
