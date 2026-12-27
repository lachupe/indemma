from __future__ import annotations

import gzip
import json
import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)

from bake.layout_py import overlay_check
from bake.room_rules import model_doors
from bake.room_rules.side_records import kit_house
from bake.verification import place_checks

CONVERTED = (
    ("104543", "mume:12087566", "cottage-stone-old-0.0.front.json", "east", "hut"),
    ("104736", "mume:15523237", "hut-plank-kept-0.0.front.json", "east", "hut"),
    ("104817", "mume:14224467", "cabin-plank-kept-0.0.front.json", "north", "hut"),
    ("105513", "mume:1354132", "hut-plank-old-0.0.front.json", "south", "hut"),
    ("110305", "mume:9871123", "cottage-limewash-kept-0.0.front.json", "south", "hut"),
    ("110503", "mume:15236627", "cabin-plank-kept-0.0.front.json", "west", "hut"),
    ("116125", "mume:5353528", "hut-plank-old-0.0.front.json", "north", "hut"),
    ("116897", "mume:9249556", "shed-plank-kept-0.0.front.json", "east", "house"),
    ("117162", "mume:16285561", "hut-plank-ramshackle-0.0.front.json", "east", "hut"),
    ("117248", "mume:2077514", "hut-plank-kept-0.0.front.json", "east", "house"),
    ("118007", "mume:4934551", "cabin-plank-kept-0.0.front.json", "south", "hut"),
    ("118154", "mume:1540837", "shed-plank-kept-0.0.front.json", "east", "house"),
    ("118627", "mume:5815823", "cabin-plank-ramshackle-0.0.front.json", "east", "hut"),
    ("17199", "mume:8377938", "cabin-plank-kept-0.0.front.json", "east", "hut"),
    ("2227", "mume:3560314", "cottage-limewash-ramshackle-0.0.front.json", "north", "hut"),
    ("7298", "mume:312477", "cabin-plank-kept-0.0.front.json", "north", "hut"),
    ("97574", "mume:11646226", "cabin-plank-kept-0.0.front.json", "south", "hut"),
    ("98464", "mume:10286269", "hut-plank-old-0.0.front.json", "west", "hut"),
)


def _read_json(path: str) -> dict:
    with open(path, encoding="utf-8") as handle:
        return json.load(handle)


def _surface_path() -> str:
    local = os.path.join(ROOT, "data", "world", "surface.json")
    return local if os.path.exists(local) else ""


class OutlyingMiniHuts(unittest.TestCase):
    def test_census_entries_are_valid_plain_houses_and_keep_in_place_flag(self) -> None:
        census = _read_json(os.path.join(ROOT, "data", "overlays", "house_census.json"))
        hand = _read_json(os.path.join(ROOT, "data", "overlays", "layout_hand.json"))
        census_rooms = census["rooms"]
        hand_rooms = hand.get("rooms") or {}
        for rid, key, design, _side, icon in CONVERTED:
            with self.subTest(room=rid, key=key):
                self.assertIn(key, census_rooms)
                entry = census_rooms[key]
                self.assertEqual(overlay_check.patch_error(entry), "")
                model_path = kit_house.FOLDER + design
                self.assertEqual(entry.get("house_model"), model_path)
                self.assertEqual(entry.get("house_in_place"), {"icon": icon, "with": key})
                note = str(entry.get("note") or "")
                self.assertIn("FEAT.633", note)
                self.assertNotIn("the user", note.lower())
                self.assertNotIn("hidden", note.lower())
                self.assertNotIn("secret", note.lower())
                self.assertNotIn("house_model", hand_rooms.get(key) or {})
                plan_file = os.path.join(ROOT, "data", "house_kit", "plain", design)
                self.assertTrue(os.path.isfile(plan_file))
                plan = _read_json(plan_file)
                self.assertEqual(plan.get("schema"), "plain-house-1")
                self.assertEqual(plan.get("doorways"), ["front"])
                self.assertTrue((plan.get("faces") or {}).get("front", {}).get("leaves"))
                self.assertEqual(
                    model_doors.standing_house(model_path),
                    {k: plan[k] for k in ("size", "faces", "doorways")},
                )

    def test_plain_models_are_declared_in_bake_folders(self) -> None:
        folders = _read_json(os.path.join(ROOT, "bake", "folders.json"))
        declared = set(folders["steps"]["layout_rooms"]["rows"]["layout_rooms"]["data"])
        for _rid, _key, design, _side, _icon in CONVERTED:
            with self.subTest(design=design):
                self.assertIn((kit_house.FOLDER + design).removeprefix("res://"), declared)

    def test_standing_house_faults_and_edges_agree(self) -> None:
        edges_path = os.path.join(ROOT, "data", "world", "edges.json.gz")
        with gzip.open(edges_path, "rt", encoding="utf-8") as handle:
            edges = json.load(handle)["edges"]
        by_room: dict[str, list[dict]] = {}
        for edge in edges:
            if edge.get("kind") in ("drawn", "opening"):
                by_room.setdefault(str(edge.get("a")), []).append(edge)
                by_room.setdefault(str(edge.get("b")), []).append(edge)

        houses: dict[str, str] = {}
        ways: dict[str, dict] = {}
        for rid, _key, design, side, _icon in CONVERTED:
            with self.subTest(room=rid, side=side):
                matches = [
                    edge for edge in by_room.get(rid, ())
                    if (str(edge.get("a")) == rid and edge.get("dir_a") == side)
                    or (str(edge.get("b")) == rid and edge.get("dir_b") == side)
                ]
                self.assertEqual(len(matches), 1)
                edge = matches[0]
                closure = edge.get("closure_a") if str(edge.get("a")) == rid else edge.get("closure_b")
                self.assertTrue((closure or {}).get("door"))
                model_path = kit_house.FOLDER + design
                houses[rid] = model_path
                opening = model_doors.standing_house(model_path)["faces"]["front"]["opening"]
                cut = {"width": opening["width"], "height": opening["height"]}
                ways[edge["key"]] = {
                    "faces": {
                        "a": {"model": {"file": model_path, "face": "front"}, "window": cut},
                        "b": None,
                    },
                    "opening": cut,
                    "leaf": {"opening": cut},
                }

        surface_path = _surface_path()
        if not surface_path:
            self.skipTest("surface.json not available")
        surface = _read_json(surface_path)
        plates = surface["plates"]
        pads = (surface.get("house_pads") or {}).get("list") or ()
        rows = (surface.get("sockets") or {}).get("list") or ()
        for rid in houses:
            self.assertIn(rid, plates)
        self.assertEqual(place_checks.standing_house_faults(houses, plates, pads, ways, {}, rows), [])


if __name__ == "__main__":
    unittest.main()
