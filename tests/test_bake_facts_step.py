from __future__ import annotations

import os
import sys
import tempfile
import unittest
from unittest import mock

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [ROOT, os.path.join(ROOT, "tools")]

from bake import recipe  # noqa: E402
from bake.inputs import bake_facts_step  # noqa: E402
from bake.room_rules.room_facts.catalogue import Catalogue  # noqa: E402
from bake.shared import manifest, step_pieces  # noqa: E402
from bake.shared.store import Store  # noqa: E402


def _make_room(rid, name, desc, terrain, coord, exits=None, loadflag=()):
    fields = {"terrain": [terrain], "description": [desc]}
    if loadflag:
        fields["loadflag"] = list(loadflag)
    return {
        "room_id": rid,
        "server_id": rid,
        "name": name,
        "fields": fields,
        "exits": {d: {"outgoing": list(t), "door_name": "", "flags": ["EXIT"], "door_flags": [], "fields": {}, "attributes": {"dir": d}}
                  for d, t in (exits or {}).items()},
        "coord": coord,
        "key": "mume:" + rid,
    }


def _storey_sections():
    return {
        "storeys": {"2": "stacked:1"},
        "dropped": {"3": "word"},
        "squeezed": ["4"],
        "occupied": ["5"],
    }


def _land_sections():
    return {
        "bridges": ["2"],
        "decks": {"3": [["1", "2", 0]]},
        "under": [["6", "2", "1", "3"]],
        "afloat": ["2"],
        "over_by_hand": ["3"],
        "frames": {"1": "space:inn"},
        "spaces": {"space:inn": {"floor": "room", "land": 0.0, "cells": [[0, 0, 0]], "front_room": "1", "miniature": False}},
        "house_floors": ["1"],
        "land": {"1": 0.0, "2": 0.0},
        "way_down_reach": 1.75,
        "way_hole_margin": 0.5,
    }


class StepFourContract(unittest.TestCase):
    def test_step_4_starts_no_godot_and_reads_3l_and_3r_pieces(self):
        code = recipe.RELEASE_STEPS["4"]
        self.assertEqual(code.godot, ())
        self.assertNotIn(recipe.GODOT_RUN, code.files)
        self.assertEqual(code.reads, (("store", "layout_room"), ("store", "layout_storey"), ("store", "layout_land"), ("store", "room_fact")))
        self.assertEqual(code.writes, (("store", "settle_input"), ("store", "census_storyoff")))
        self.assertNotIn("settle", manifest.GODOT_CODE)
        self.assertNotIn("census", manifest.GODOT_CODE)
        self.assertEqual(manifest.STEP_CODE["bake_facts"].godot, ())
        for kind in ("layout_storey", "layout_land"):
            self.assertIn(("store", kind), recipe.RELEASE_STEPS["3l"].writes)


class BakeFactsReshape(unittest.TestCase):
    def test_build_reshapes_3l_and_3r_pieces_into_settle_and_census(self):
        cat = Catalogue({
            "1": _make_room("1", "High Waves", "The sea crashes on the shore.", "WATER", (0, 0, 0)),
            "2": _make_room("2", "Deadly Pit", "A deep chasm yawns below.", "FIELD", (1, 0, 0), loadflag=("DEATHTRAP",)),
            "3": _make_room("3", "Old Wharf", "Wooden planks over the river.", "CITY", (2, 0, 0)),
            "4": _make_room("4", "Mini Room", "Inside a miniature.", "INDOORS", (3, 0, 0)),
        })
        lrooms = {
            "1": {"frame": "", "space": "", "cell": [0, 0, 0], "centre": [0.0, 0.0], "size": [1.0, 1.0], "realised": False, "fall_cell": False},
            "2": {"frame": "", "space": "", "cell": [1, 0, 0], "centre": [1.0, 0.0], "size": [1.0, 1.0], "realised": False, "fall_cell": True},
            "3": {"frame": "", "space": "", "cell": [2, 0, 0], "centre": [2.0, 0.0], "size": [1.0, 1.0], "realised": False, "fall_cell": False},
            "4": {"frame": "", "space": "space:mini", "cell": [3, 0, 0], "centre": [3.0, 0.0], "size": [0.5, 0.5], "realised": True, "fall_cell": False},
        }
        rfacts = {
            "1": {"deathtrap": False, "waded": True, "natural_terrain": "WATER", "waterfront_deck": {"kind": "pier"}},
            "2": {"deathtrap": True, "waded": False, "natural_terrain": ""},
            "3": {"deathtrap": False, "waded": False, "natural_terrain": "", "wharf": True},
            "4": {"deathtrap": False, "waded": False, "natural_terrain": ""},
        }
        storeys = _storey_sections()
        land = _land_sections()
        settle, census = bake_facts_step.build(cat, lrooms, rfacts, storeys, land, "/maps/test.xml")
        self.assertEqual(settle["map"], "test.xml")
        self.assertEqual(settle["surface_ids"], ["1", "2", "3"])
        self.assertEqual(settle["deathtraps"], ["2"])
        self.assertEqual(settle["fall_cells"], ["2"])
        self.assertEqual(settle["waded"], ["1"])
        self.assertEqual(settle["sea_rooms"], ["1"])
        self.assertEqual(settle["natural"], {"1": "WATER"})
        self.assertEqual(settle["deck_fronts"], {"1": "pier", "3": "wharf"})
        self.assertEqual(settle["storeys"], storeys)
        self.assertEqual(settle["bridges"], ["2"])
        self.assertEqual(settle["decks"], land["decks"])
        self.assertEqual(settle["under"], land["under"])
        self.assertEqual(settle["afloat"], ["2"])
        self.assertEqual(settle["over_by_hand"], ["3"])
        self.assertEqual(settle["spaces"], land["spaces"])
        self.assertEqual(settle["house_floors"], ["1"])
        self.assertEqual(settle["way_down_reach"], 1.75)
        self.assertEqual(settle["way_hole_margin"], 0.5)
        self.assertEqual(sum(settle["death_kinds"].values()), 1)
        self.assertEqual(census["map"], "test.xml")
        self.assertEqual(census["rooms"]["4"]["rect"], [2.75, -0.25, 0.5, 0.5])

    def test_missing_sections_or_pieces_raise_loudly(self):
        cat = Catalogue({"1": _make_room("1", "Room", "Plain.", "FIELD", (0, 0, 0))})
        lrooms = {"1": {"frame": "", "space": "", "cell": [0, 0, 0], "centre": [0.0, 0.0], "size": [1.0, 1.0]}}
        rfacts = {"1": {"deathtrap": False, "waded": False}}
        bad_storeys = dict(_storey_sections())
        bad_storeys.pop("occupied")
        with self.assertRaises(LookupError):
            bake_facts_step.build(cat, lrooms, rfacts, bad_storeys, _land_sections(), "/m")
        bad_land = dict(_land_sections())
        bad_land.pop("house_floors")
        with self.assertRaises(LookupError):
            bake_facts_step.build(cat, lrooms, rfacts, _storey_sections(), bad_land, "/m")

    def test_run_requires_meta_storey_land_and_room_fact(self):
        with tempfile.TemporaryDirectory() as tmp:
            path = os.path.join(tmp, "pieces.sqlite")
            store = Store(path)
            try:
                with store.tx() as tx:
                    tx.put("layout_room", "mume:1", {"frame": "", "cell": [0, 0, 0], "centre": [0.0, 0.0], "size": [1.0, 1.0]}, "layout_rooms")
            finally:
                store.close()
            with self.assertRaisesRegex(LookupError, "meta"):
                bake_facts_step.run("/m", path, say=lambda _: None)
            store = Store(path)
            try:
                with store.tx() as tx:
                    tx.put("layout_room", "meta", {"paths_drawn": True, "has_elevation": False}, "layout_rooms")
            finally:
                store.close()
            with self.assertRaisesRegex(LookupError, "layout_storey"):
                bake_facts_step.run("/m", path, say=lambda _: None)


if __name__ == "__main__":
    unittest.main()
