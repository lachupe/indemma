"""The settle input the land stages read (steps 5 and 7, tools/world_bake.py): the settle document reshaped from the layout step's
pieces (3l: `layout_room`, `layout_storey`, `layout_land`) and the room facts (3r: `room_fact`) in the bake's piece store, in the
process that reads it; no step between writes it.

    build(catalogue, lrooms, rfacts, storey_sections, land_sections, map_path)   the document from the pieces, by MMapper id
    document(map_path, store_file=None)                                           the document of the map from the store
    layout_rects(map_path, store_file=None)                                       where 3l draws each room, by MMapper id"""
from __future__ import annotations

import os

import numpy as np

F = np.float32
KINDS = ("layout_room", "layout_storey", "layout_land", "room_fact")
WORLD = ""
STOREY_SECTIONS = ("storeys", "dropped", "squeezed", "occupied")
LAND_SECTIONS = ("bridges", "decks", "under", "afloat", "over_by_hand", "frames", "spaces", "house_floors", "built_floors", "land",
                 "way_down_reach", "way_hole_margin")


class NoSettleInput(LookupError):
    """The store lacks the pieces the settle document is made from: step 3l or 3r has not run."""


def _require_sections(found, expected, kind):
    missing = [name for name in expected if name not in found]
    if missing:
        raise NoSettleInput("settle input: %s pieces missing sections %s (run step 3l)" % (kind, ", ".join(missing)))


def build(catalogue, lrooms, rfacts, storey_sections, land_sections, map_path):
    from bake.room_rules.room_facts import presentation as rpres
    from bake.room_rules.room_facts import death_kind as rdk
    from bake.shared import dry_ground, vocab
    _require_sections(storey_sections, STOREY_SECTIONS, "layout_storey")
    _require_sections(land_sections, LAND_SECTIONS, "layout_land")
    water_terrains = set(vocab.terrain("water"))
    cells_of = {}
    surface_ids = []
    for rid in catalogue.rooms:
        lr = lrooms[rid]
        if lr["frame"] == WORLD and not lr.get("realised", False):
            cells_of[rid] = [int(lr["cell"][0]), int(lr["cell"][1]), int(lr["cell"][2])]
            surface_ids.append(rid)
    deathtraps, fall_cells, sea_rooms, waded = [], [], [], []
    for rid in surface_ids:
        rf = rfacts[rid]
        if rf.get("undrawn"):
            deathtraps.append(rid)
            if lrooms[rid].get("fall_cell"):
                fall_cells.append(rid)
        if rf.get("waded"):
            waded.append(rid)
        if catalogue.field(rid, "terrain", "FIELD") in water_terrains and not rf.get("natural_terrain"):
            if rpres.sea_words(str(catalogue.rooms[rid].get("name", "")), catalogue.field(rid, "description")) > 0:
                sea_rooms.append(rid)
    death_kinds = {kind: 0 for kind in rdk.KINDS + (rdk.OTHER,)}
    for rid in catalogue.rooms:
        if rfacts[rid].get("deathtrap"):
            words = rdk.death_words(str(catalogue.rooms[rid].get("name", "")), catalogue.field(rid, "description"))
            death_kinds[rdk.death_kind(words)] += 1
    natural, dry, deck_fronts = {}, {}, {}
    for rid in catalogue.rooms:
        rf = rfacts[rid]
        ground = dry_ground.ground_of(rf.get("look"))
        terrain = catalogue.field(rid, "terrain", "FIELD")
        if rf.get("natural_terrain"):
            natural[rid] = rf["natural_terrain"]
            if ground in dry_ground.DRY and dry_ground.laid_dry(terrain, natural[rid]):
                dry[rid] = ground
        if dry_ground.laid_wet(ground, terrain):
            dry[rid] = ground
        wf = rf.get("waterfront_deck")
        if wf:
            deck_fronts[rid] = str(wf.get("kind", ""))
        elif rf.get("wharf"):
            deck_fronts[rid] = "wharf"
    return {
        "schema": 1,
        "map": os.path.basename(os.path.normpath(map_path)),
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
        "dry": dry,
        "frames": land_sections["frames"],
        "spaces": land_sections["spaces"],
        "cells": cells_of,
        "house_floors": land_sections["house_floors"],
        "built_floors": land_sections["built_floors"],
        "deck_fronts": deck_fronts,
        "storeys": {section: storey_sections[section] for section in STOREY_SECTIONS},
        "way_down_reach": land_sections["way_down_reach"],
        "way_hole_margin": land_sections["way_hole_margin"],
    }


def _read(tx):
    raw_layout = _layout_rooms(tx)
    storey_sections = tx.all("layout_storey")
    land_sections = tx.all("layout_land")
    if not storey_sections or not land_sections:
        raise NoSettleInput("settle input: the store holds no layout_storey or layout_land pieces (run step 3l)")
    raw_facts = tx.all("room_fact")
    if not raw_facts:
        raise NoSettleInput("settle input: the store holds no room_fact pieces (run step 3r)")
    return raw_layout, storey_sections, land_sections, raw_facts


def _store_pieces(store_file, read):
    from bake.shared.store import Store, store_path
    store = Store(store_file or store_path(), create=False)
    try:
        return read(store.reader())
    finally:
        store.close()


def document(map_path, store_file=None):
    """build() of the map at `map_path` from the store's pieces (`store_file`, else the checkout's)."""
    from bake.room_rules.room_facts.catalogue import Catalogue
    map_path = os.path.abspath(map_path)
    raw_layout, storey_sections, land_sections, raw_facts = _store_pieces(store_file, _read)
    catalogue = Catalogue.read(map_path)
    ids = catalogue.ids
    lrooms = {ids[k]: v for k, v in raw_layout.items() if k in ids}
    rfacts = {ids[k]: v for k, v in raw_facts.items() if k in ids}
    if any(rid not in lrooms for rid in catalogue.rooms):
        raise NoSettleInput("settle input: layout_room pieces miss %d map rooms (run step 3l)" % sum(rid not in lrooms for rid in catalogue.rooms))
    if any(rid not in rfacts for rid in catalogue.rooms):
        raise NoSettleInput("settle input: room_fact pieces miss %d map rooms (run step 3r)" % sum(rid not in rfacts for rid in catalogue.rooms))
    return build(catalogue, lrooms, rfacts, storey_sections, land_sections, map_path)


def layout_rect(lr):
    """[west, south, width, height] in cells of a layout_room piece: its centre less half its size, in float32 as 3l lays out."""
    cx, cy = F(lr["centre"][0]), F(lr["centre"][1])
    w, h = F(lr["size"][0]), F(lr["size"][1])
    return [float(F(cx - F(w * F(0.5)))), float(F(cy - F(h * F(0.5)))), float(lr["size"][0]), float(lr["size"][1])]


def _layout_rooms(tx):
    raw_layout = tx.all("layout_room")
    if "meta" not in raw_layout:
        raise NoSettleInput("settle input: the store holds no layout_room pieces with their meta (run step 3l)")
    raw_layout.pop("meta")
    return raw_layout


def layout_rects(map_path, store_file=None):
    """{MMapper id: {"frame", "cell", "rect"}} of 3l's layout_room pieces: the frame and cell 3l lays each room in, and
    the rectangle it draws it over (layout_rect())."""
    from bake.room_rules.room_facts.catalogue import Catalogue
    raw_layout = _store_pieces(store_file, _layout_rooms)
    ids = Catalogue.read(os.path.abspath(map_path)).ids
    return land_rects({ids[k]: lr for k, lr in raw_layout.items() if k in ids})


def land_rects(layout):
    """Use the verified 3l portal as the land rectangle where the playable room has its own frame."""
    from bake.shared import grid, outer_crowns
    result = {rid: {"frame": str(lr["frame"]), "cell": [int(c) for c in lr["cell"][:3]], "rect": layout_rect(lr)}
              for rid, lr in layout.items()}
    for key, site in outer_crowns.land_plots().items():
        room, front = site["room"], site["front"]
        if room not in result:
            continue
        field = result.get(front)
        if result[room]["frame"] != key or not field or field["frame"] != WORLD or field["cell"][2] != 0:
            raise NoSettleInput(f"{key}: changed 3l house or field frame")
        doors = [p for p in layout[front].get("portals", []) if p["space"] == key]
        if len(doors) != 1 or doors[0]["dir"] != site["way"] or doors[0]["look"] != "model" or doors[0]["by"] != "front":
            raise NoSettleInput(f"{key}: expected one 3l {site['way']} portal from {front}")
        into = doors[0]["into"]
        if into["members"] != [room] or into["front"] != {"room": front, "dir": site["way"], "to": room} or into["display"] != "portal":
            raise NoSettleInput(f"{key}: changed 3l portal destination")
        if len(into.get("at", [])) != 2 or len(into.get("fit", [])) != 2 or into.get("facing") != outer_crowns.FACING[site["way"]]:
            raise NoSettleInput(f"{key}: missing or turned 3l portal footprint")
        wide, deep = (v / grid.CELL_UNITS for v in into["fit"])
        rect = [into["at"][0] - wide / 2, into["at"][1] - deep / 2, wide, deep]
        if rect + [0] != site["plot"] or field["rect"][2:] != [1, 1] or not outer_crowns.plot_on_side(site, field["rect"]):
            raise NoSettleInput(f"{key}: changed 3l portal bounds {rect} on field {field['rect']}")
        result[room] = {"frame": WORLD, "cell": list(field["cell"]), "rect": rect}
    return result
