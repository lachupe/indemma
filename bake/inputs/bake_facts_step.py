from __future__ import annotations

import argparse
import os
import sys

import numpy as np

from bake.room_rules.room_facts import death_kind as rdk, presentation as rpres
from bake.room_rules.room_facts.catalogue import Catalogue
from bake.shared import paths, step_pieces, vocab

NAME = "bake_facts"
WORLD = ""
F = np.float32
STOREY_SECTIONS = ("storeys", "dropped", "squeezed", "occupied")
LAND_SECTIONS = ("bridges", "decks", "under", "afloat", "over_by_hand", "frames", "spaces", "house_floors", "land",
                 "way_down_reach", "way_hole_margin")


def _rect_of(lr):
    cx, cy = F(lr["centre"][0]), F(lr["centre"][1])
    w, h = F(lr["size"][0]), F(lr["size"][1])
    return [float(F(cx - F(w * F(0.5)))), float(F(cy - F(h * F(0.5)))), float(lr["size"][0]), float(lr["size"][1])]


def _require_sections(found, expected, kind):
    missing = [name for name in expected if name not in found]
    if missing:
        raise LookupError("bake_facts: %s pieces missing sections %s (run step 3l)" % (kind, ", ".join(missing)))


def build(catalogue, lrooms, rfacts, storey_sections, land_sections, map_path):
    _require_sections(storey_sections, STOREY_SECTIONS, "layout_storey")
    _require_sections(land_sections, LAND_SECTIONS, "layout_land")
    water_terrains = set(vocab.terrain("water"))
    map_name = os.path.basename(os.path.normpath(map_path))

    census_rooms = {}
    cells_of = {}
    surface_ids = []
    for rid in catalogue.rooms:
        lr = lrooms[rid]
        cell = [int(lr["cell"][0]), int(lr["cell"][1]), int(lr["cell"][2])]
        cells_of[rid] = cell
        census_rooms[rid] = {"frame": str(lr["frame"]), "cell": cell, "rect": _rect_of(lr)}
        if lr["frame"] == WORLD and not lr.get("realised", False):
            surface_ids.append(rid)

    deathtraps = []
    fall_cells = []
    sea_rooms = []
    waded = []
    for rid in surface_ids:
        rf = rfacts[rid]
        if rf.get("deathtrap"):
            deathtraps.append(rid)
            if lrooms[rid].get("fall_cell"):
                fall_cells.append(rid)
        if rf.get("waded"):
            waded.append(rid)
        if catalogue.field(rid, "terrain", "FIELD") in water_terrains:
            if rpres.sea_words(str(catalogue.rooms[rid].get("name", "")), catalogue.field(rid, "description")) > 0:
                sea_rooms.append(rid)

    death_kinds = {kind: 0 for kind in rdk.KINDS + (rdk.OTHER,)}
    for rid in catalogue.rooms:
        if rfacts[rid].get("deathtrap"):
            words = rdk.death_words(str(catalogue.rooms[rid].get("name", "")), catalogue.field(rid, "description"))
            death_kinds[rdk.death_kind(words)] += 1

    natural = {}
    deck_fronts = {}
    for rid in catalogue.rooms:
        rf = rfacts[rid]
        nat = rf.get("natural_terrain")
        if nat:
            natural[rid] = nat
        wf = rf.get("waterfront_deck")
        if wf:
            deck_fronts[rid] = str(wf.get("kind", ""))
        elif rf.get("wharf"):
            deck_fronts[rid] = "wharf"

    settle_doc = {
        "schema": 1,
        "map": map_name,
        "surface_ids": surface_ids,
        "land": land_sections["land"],
        "under": land_sections["under"],
        "decks": land_sections["decks"],
        "bridges": land_sections["bridges"],
        "afloat": land_sections["afloat"],
        "over_by_hand": land_sections["over_by_hand"],
        "deathtraps": deathtraps,
        "fall_cells": fall_cells,
        "death_kinds": death_kinds,
        "sea_rooms": sea_rooms,
        "waded": waded,
        "natural": natural,
        "frames": land_sections["frames"],
        "spaces": land_sections["spaces"],
        "cells": cells_of,
        "house_floors": land_sections["house_floors"],
        "deck_fronts": deck_fronts,
        "storeys": {section: storey_sections[section] for section in STOREY_SECTIONS},
        "way_down_reach": land_sections["way_down_reach"],
        "way_hole_margin": land_sections["way_hole_margin"],
    }
    census_doc = {"map": map_name, "rooms": census_rooms}
    return settle_doc, census_doc


def run(map_path, store_file=None, say=print, project=None):
    from bake.shared.store import Store, store_path

    map_path = os.path.abspath(map_path)
    store = Store(store_file or store_path())
    try:
        tx = store.reader()
        raw_layout = tx.all("layout_room")
        if not raw_layout:
            raise LookupError("bake_facts: the store holds no layout_room pieces (run step 3l)")
        if "meta" not in raw_layout:
            raise LookupError("bake_facts: layout_room pieces missing meta (run step 3l)")
        raw_layout.pop("meta")
        storey_sections = tx.all("layout_storey")
        if not storey_sections:
            raise LookupError("bake_facts: the store holds no layout_storey pieces (run step 3l)")
        land_sections = tx.all("layout_land")
        if not land_sections:
            raise LookupError("bake_facts: the store holds no layout_land pieces (run step 3l)")
        raw_facts = tx.all("room_fact")
        if not raw_facts:
            raise LookupError("bake_facts: the store holds no room_fact pieces (run step 3r)")
    finally:
        store.close()

    catalogue = Catalogue.read(map_path)
    ids = catalogue.ids
    lrooms = {ids[k]: v for k, v in raw_layout.items() if k in ids}
    rfacts = {ids[k]: v for k, v in raw_facts.items() if k in ids}
    missing_layout = [rid for rid in catalogue.rooms if rid not in lrooms]
    if missing_layout:
        raise LookupError("bake_facts: layout_room pieces missing %d map rooms (run step 3l)" % len(missing_layout))
    missing_facts = [rid for rid in catalogue.rooms if rid not in rfacts]
    if missing_facts:
        raise LookupError("bake_facts: room_fact pieces missing %d map rooms (run step 3r)" % len(missing_facts))

    settle_doc, census_doc = build(catalogue, lrooms, rfacts, storey_sections, land_sections, map_path)
    store = Store(store_file or store_path())
    try:
        with store.tx() as wtx:
            settle_changed = step_pieces.put_sections(wtx, step_pieces.SETTLE, settle_doc, NAME)
            census_changed = step_pieces.put_sections(wtx, step_pieces.CENSUS, census_doc, NAME)
    finally:
        store.close()
    say("bake facts: settle_input %d sections (%d changed), census_storyoff %d sections (%d changed)" % (
        len(settle_doc), settle_changed, len(census_doc), census_changed))
    return settle_changed, census_changed


def main(argv=None):
    parser = argparse.ArgumentParser(description="Write settle_input and census_storyoff pieces from layout and room_fact pieces.")
    parser.add_argument("--map", default=None)
    parser.add_argument("--store", default=None)
    args = parser.parse_args(argv)
    run(args.map or paths.map_path(), args.store)
    return 0


if __name__ == "__main__":
    sys.exit(main())
