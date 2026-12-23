"""Per edit, the ways step decides again only the rooms whose reads an edit touched, and its pieces are a whole run's (ADR 0328: "all steps
support per-edit processing"; bake/ways/way_trace.py on the store's one per-piece mechanism): for each kind of edit, a run on the
edited inputs after a run on the old ones puts exactly the pieces a fresh store's whole run puts, and wakes a small set of rooms.

    python3 -m unittest tests.test_way_trace
"""
import collections
import contextlib
import copy
import os
import sys
import tempfile
import unittest
from unittest import mock

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake.layout import land_layout  # noqa: E402
from bake.shared.store import Store  # noqa: E402
from bake.tools import room_facts_fixture  # noqa: E402
from bake.ways import land_ways, way_pieces  # noqa: E402

INPUTS = "inputs"


def exit_to(*rooms):
    return {"outgoing": list(rooms), "flags": ["EXIT"]}


def room(name, cell, terrain, **exits):
    return {"name": name, "map_position_enu": list(cell), "fields": {"terrain": terrain}, "exits": {d: exit_to(*to) for d, to in exits.items()}}


def made_up():
    return {
        "rooms": {
            "1": room("A hall", (0, 0, 0), "INDOORS", up=["2"]),
            "2": room("A loft", (0, 0, 1), "INDOORS", down=["1"]),
            "3": room("A field", (4, 0, 0), "FIELD", up=["4"], north=["5"]),
            "4": room("A hill", (6, 0, 0), "HILLS", down=["3"]),
            "5": room("A road", (4, 1, 0), "ROAD", south=["3"]),
        },
        "overlay": {},
        "centres": {},
        "floors": {"4": 2.0},
        "land": {"box": [-2, 12, -2, 2], "rows": [[max(0.0, min(2.0, float(x - 4))) for x in range(-2, 13)] for _ in range(5)]},
    }


def stage_of(given):
    rooms = given["rooms"]
    cells = {}
    for rid, held in rooms.items():
        cells.setdefault(tuple(held["map_position_enu"]), []).append(rid)
    centres = {rid: list(given["centres"].get(rid, held["map_position_enu"][:2])) for rid, held in rooms.items()}
    return {"catalogue": {}, "meta": {}, "room_rows": {},
            "layout": {"grounds": {rid: {"h": held["fields"]["terrain"] != "INDOORS", "f": given["floors"].get(rid, 0.0)} for rid, held in rooms.items()},
                       "rects": {"centres": centres, "sizes": {rid: [1.0, 1.0] for rid in rooms}},
                       "frames": {"frame_of": {}, "cells": {}, "spaces": {}},
                       "_world_cells": {"#": "d", "k": [list(cell) for cell in cells], "v": list(cells.values())},
                       "land": {}, "paths": {}, "paths_drawn": False}}


def store_in(test):
    folder = tempfile.TemporaryDirectory()
    test.addCleanup(folder.cleanup)
    store = Store(os.path.join(folder.name, "pieces.sqlite"))
    test.addCleanup(store.close)
    return store, folder.name


def ingest(store, given):
    entries = {"hand#rooms#" + rid: entry for rid, entry in given["overlay"].get("rooms", {}).items()}
    for space, entry in given["overlay"].get("spaces", {}).items():
        entries["data/overlays/layout_hand.json#spaces#" + space] = entry
    for key, value in given.get("extra_entries", {}).items():
        entries[key] = value
    with store.tx() as tx:
        for kind, held in (("room", given["rooms"]), ("entry", entries), ("layout_room", given.get("layout_rooms", {})),
                           ("layout_space", given.get("layout_spaces", {}))):
            for key, value in held.items():
                tx.put(kind, key, value, INPUTS)
            for key in tx.keys(kind):
                if key not in held:
                    tx.remove(kind, key, INPUTS)


def run(store, folder, given):
    ingest(store, given)
    land_ways.put(store, stage_of(given))
    with store.tx() as tx:
        ways = land_ways.ways_on(tx, room_facts_fixture.world_of(given), land_layout.SampledLand(folder, given["land"]), {})
        return land_ways.decided(tx, ways, say=lambda _m: None)


def on_workers(count):
    patches = contextlib.ExitStack()
    patches.enter_context(mock.patch.dict(os.environ, {"BAKE_PIECE_WORKERS": str(count)}))
    patches.enter_context(mock.patch("bake.shared.piece_runner.MIN_KEYS", 1))
    return patches


class CountedLand(land_layout.SampledLand):
    def __init__(self, *given):
        super().__init__(*given)
        self.asked = collections.Counter()

    def at(self, x, z):
        self.asked[(x, z)] += 1
        return super().at(x, z)


def pieces(store):
    with store.tx() as tx:
        return {kind: tx.all(kind) for kind in way_pieces.KINDS + (way_pieces.READS,)}


class OnlyEqualsWhole(unittest.TestCase):
    def edited(self, edit):
        store, folder = store_in(self)
        given = made_up()
        first = run(store, folder, given)
        self.assertEqual(first.woken, set(given["rooms"]))
        after = copy.deepcopy(given)
        edit(after)
        woken = run(store, folder, after).woken
        fresh, fresh_folder = store_in(self)
        run(fresh, fresh_folder, after)
        self.assertEqual(pieces(store), pieces(fresh))
        return woken

    def test_one_and_several_workers_put_equal_pieces(self):
        held = []
        for count in (1, 3):
            store, folder = store_in(self)
            with on_workers(count):
                self.assertEqual(run(store, folder, made_up()).woken, set(made_up()["rooms"]))
            held.append(pieces(store))
        self.assertTrue(held[0][way_pieces.END])
        self.assertEqual(*held)

    def test_a_run_asks_the_land_once_at_each_point_and_an_unchanged_run_too(self):
        store, folder = store_in(self)
        given = made_up()
        asked = []
        for _ in range(2):
            ingest(store, given)
            land_ways.put(store, stage_of(given))
            land = CountedLand(folder, given["land"])
            with store.tx() as tx:
                ways = land_ways.ways_on(tx, room_facts_fixture.world_of(given), land, {})
                asked.append((land_ways.decided(tx, ways, say=lambda _m: None).woken, land.asked))
        self.assertEqual([woken for woken, _asked in asked], [set(given["rooms"]), set()])
        for _woken, points in asked:
            self.assertEqual(set(points.values()), {1})

    def test_a_run_with_nothing_edited_decides_no_room(self):
        self.assertEqual(self.edited(lambda given: None), set())

    def test_a_rooms_words_wake_the_room_and_its_partner_only(self):
        def edit(given):
            given["rooms"]["2"]["name"] = "A dusty loft"
        self.assertEqual(self.edited(edit), {"1", "2"})

    def test_a_hand_placement_wakes_the_pair_only(self):
        def edit(given):
            given["overlay"] = {"rooms": {"1": {"place": {"exit:up": {"at": [3.0, -2.0]}}}}}
        self.assertEqual(self.edited(edit), {"1", "2"})

    def test_a_layout_move_wakes_the_rooms_that_read_the_moved_room(self):
        def edit(given):
            given["centres"]["4"] = [6.3, 0.2]
        self.assertEqual(self.edited(edit), {"3", "4"})

    def test_the_land_under_a_ground_way_wakes_its_pair_only(self):
        def edit(given):
            given["land"]["rows"] = [[max(0.0, min(2.0, float(x - 4) * 1.5)) for x in range(-2, 13)] for _ in range(5)]
        self.assertEqual(self.edited(edit), {"3", "4"})

    def test_a_far_floor_moved_heightens_its_partner(self):
        def edit(given):
            given["floors"]["4"] = 2.5
        self.assertEqual(self.edited(edit), {"3", "4"})

    def test_a_room_gone_takes_its_pieces_and_wakes_its_neighbours_only(self):
        def edit(given):
            del given["rooms"]["5"]
            del given["rooms"]["3"]["exits"]["north"]
        woken = self.edited(edit)
        self.assertTrue(woken.isdisjoint({"1", "2"}))

    def test_a_found_fact_wakes_no_room_in_ways(self):
        def edit(given):
            given["extra_entries"] = {"data/overlays/found.json#facts#chamber#1": True}
        self.assertEqual(self.edited(edit), set())

    def test_a_space_edit_does_not_request_the_whole_layout(self):
        from types import SimpleNamespace
        from unittest import mock
        from bake.ways import way_trace
        from bake.layout import baked_layout
        store, _ = store_in(self)
        given = made_up()
        given["overlay"] = {"spaces": {"space:hall": {"rooms": ["1"]}}}
        given["layout_rooms"] = {"1": {"space": "space:hall"}, "2": {"space": "elsewhere"}}
        ingest(store, given)
        change = ("entry", "data/overlays/layout_hand.json#spaces#space:hall")
        catalogue = SimpleNamespace(ids={"1": "1"}, keys={"1": "1"}, room_of_key=str)
        with store.tx() as tx, mock.patch.object(tx, "all", side_effect=AssertionError):
            tokens = way_trace.tokens_of([change], catalogue, baked_layout.LAND, tx)
            self.assertIn("1", tokens)
            self.assertIn(way_trace.SPACE + "space:hall", tokens)
            self.assertNotIn("2", tokens)

    def test_a_room_leaving_a_space_wakes_only_the_space_and_equals_the_cold_run(self):
        store, folder = store_in(self)
        given = made_up()
        given["overlay"] = {"spaces": {"space:hall": {"rooms": ["1", "2"]}}}
        given["layout_rooms"] = {"1": {"space": "space:hall"}, "2": {"space": "space:hall"}}
        given["layout_spaces"] = {"space:hall": {"display": "instance"}}
        first = run(store, folder, given)
        self.assertEqual(first.woken, set(given["rooms"]))
        after = copy.deepcopy(given)
        after["overlay"]["spaces"]["space:hall"]["rooms"] = ["1"]
        after["layout_rooms"]["2"] = {"space": ""}
        woken = run(store, folder, after).woken
        fresh, fresh_folder = store_in(self)
        run(fresh, fresh_folder, after)
        self.assertEqual(woken, {"1", "2"})
        self.assertEqual(pieces(store), pieces(fresh))


class FarEnds(unittest.TestCase):
    def test_a_rooms_heights_read_its_far_end(self):
        store, folder = store_in(self)
        run(store, folder, made_up())
        reads = pieces(store)[way_pieces.READS]
        self.assertIn("end:2", reads["1"]["read"])

    def test_a_room_whose_far_end_was_decided_other_is_decided_again(self):
        store, folder = store_in(self)
        given = made_up()
        run(store, folder, given)
        with store.tx() as tx:
            held = tx.get(way_pieces.READS, "1")
            tx.put(way_pieces.READS, "1", dict(held, read=["end:2"], checked={}), way_pieces.BY)
        given["rooms"]["2"]["name"] = "A dusty loft"
        self.assertEqual(run(store, folder, given).woken, {"1", "2"})


if __name__ == "__main__":
    unittest.main()
