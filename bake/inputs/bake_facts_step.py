"""Release step 4 (FEAT.600): story-off settle input and rectangle census in Python, no Godot, from step 3l's layout pieces,
step 3r's room facts, people, props and the shipped overlay layers; writes kinds `settle_input` and `census_storyoff`.

    python3 -m bake.inputs.bake_facts_step --map=M [--store=P]"""
from __future__ import annotations

import argparse
import json
import math
import os
import sys

import numpy as np

from bake.layout_py import storey_rule
from bake.props import pieces as prop_pieces
from bake.room_rules.room_facts import death_kind as rdk
from bake.room_rules.room_facts import presentation as rpres
from bake.room_rules.room_facts.catalogue import Catalogue
from bake.room_rules.room_facts.layout import Layout, WORLD
from bake.room_rules.room_facts.overlay import Overlay
from bake.room_rules.room_facts.people import People
from bake.room_rules.room_facts.world import World, is_span, kind_of
from bake.shared import paths, plate_rim, step_pieces, vocab
from bake.ways import plate_fit

NAME = "bake_facts"
HORIZONTAL = ("west", "north", "east", "south")
VERTICAL = ("up", "down")


def _f32(value):
    return float(np.float32(value))


def _rect_of(view):
    cx, cy = view["centre"]
    w, h = view["size"]
    return [
        _f32(_f32(cx) - _f32(w) * np.float32(0.5)),
        _f32(_f32(cy) - _f32(h) * np.float32(0.5)),
        float(w),
        float(h),
    ]


def _pos_entry(entries, rid):
    entry = entries.get(rid)
    if not isinstance(entry, dict):
        return {}
    pos = entry.get("position")
    return pos if isinstance(pos, dict) else {}


def _moved_by_hand(catalogue, entries, lrooms, rid):
    if lrooms[rid]["frame"] != WORLD:
        return False
    pos = _pos_entry(entries, rid)
    if not pos or bool(pos.get("keep")):
        return False
    at = pos.get("at")
    if not isinstance(at, list) or len(at) != 3:
        return False
    room = catalogue.rooms[rid]
    base = room.get("map_position_enu") or room["coord"]
    return not all(abs(float(at[k]) - float(base[k])) <= 1e-5 for k in range(3))


def _bridges_among(catalogue, overlay, world):
    found = []
    entries = overlay.rooms()
    for rid, room in catalogue.rooms.items():
        may = "bridge" in str(room.get("name", "")).lower() or "bridge" in catalogue.field(rid, "description").lower()
        stated = entries.get(rid)
        if not may and isinstance(stated, dict):
            for field in ("add", "props", "hand"):
                values = stated.get(field)
                if not isinstance(values, list):
                    continue
                for value in values:
                    named = str(value.get("prop", "")) if isinstance(value, dict) else str(value)
                    if is_span(kind_of(named)):
                        may = True
        if not may:
            continue
        for prop in world.room_props(rid):
            if is_span(kind_of(prop)):
                found.append(rid)
                break
    return found


def _decks_among(catalogue, world, water_terrains):
    def land_across(rid, direction):
        for other in catalogue.targets(rid, direction):
            if other != rid and catalogue.field(other, "terrain", "FIELD") not in water_terrains and not catalogue.deathtrap(other):
                return other
        return ""

    decks = {}
    for rid, room in catalogue.rooms.items():
        if catalogue.field(rid, "terrain", "FIELD") not in water_terrains or catalogue.deathtrap(rid):
            continue
        pairs = []
        for side in (0, 1):
            one = land_across(rid, HORIZONTAL[side])
            other = land_across(rid, HORIZONTAL[side + 2])
            if not one or not other:
                continue
            roads = sum(
                1 for direction in (HORIZONTAL[side], HORIZONTAL[side + 2])
                if "ROAD" in (room["exits"].get(direction) or {}).get("flags", ())
            )
            pairs.append([one, other, roads])
        if pairs and any(is_span(kind_of(prop)) for prop in world.room_props(rid)):
            decks[rid] = pairs
    return decks


def _under_bridges(catalogue, lrooms, entries, water_terrains):
    def is_water(rid):
        return catalogue.field(rid, "terrain", "FIELD") in water_terrains

    def waters_of(rid):
        found = []
        for direction in HORIZONTAL + VERTICAL:
            for other in catalogue.targets(rid, direction):
                if other != rid and other not in found and lrooms[other]["frame"] == WORLD and is_water(other):
                    found.append(other)
        return found

    def dist2(a, b):
        dx, dy, dz = a[0] - b[0], a[1] - b[1], a[2] - b[2]
        return dx * dx + dy * dy + dz * dz

    under = []
    for rid in catalogue.rooms:
        bridge = str(lrooms[rid].get("under_bridge", ""))
        if not bridge:
            continue
        cell = tuple(lrooms[bridge]["cell"])
        river = is_water(rid)
        waters = waters_of(rid)
        pair = None
        for a in waters:
            for b in waters:
                if a >= b or pair is not None:
                    continue
                fa, tb = lrooms[a]["cell"], lrooms[b]["cell"]
                sx, sy, sz = tb[0] - fa[0], tb[1] - fa[1], tb[2] - fa[2]
                if sz != 0 or not ((abs(sx) == 2 and sy == 0) or (abs(sy) == 2 and sx == 0)):
                    continue
                if (fa[0] + sx // 2, fa[1] + sy // 2, fa[2]) == cell:
                    pair = (a, b)
        if pair is None and not river:
            sides = []
            for direction in HORIZONTAL:
                for other in catalogue.targets(rid, direction):
                    if other != bridge and other != rid and lrooms[other]["frame"] == WORLD and dist2(lrooms[other]["cell"], cell) == 1 and other not in sides:
                        sides.append(other)
            for a in sides:
                for b in sides:
                    if pair is None and a < b and tuple(lrooms[a]["cell"][k] + lrooms[b]["cell"][k] for k in range(3)) == (cell[0] * 2, cell[1] * 2, cell[2] * 2):
                        pair = (a, b)
        if pair is None and river:
            for a in waters:
                for b in waters:
                    if pair is None and a < b and dist2(lrooms[a]["cell"], cell) == 1 and tuple(lrooms[a]["cell"][k] + lrooms[b]["cell"][k] for k in range(3)) == (cell[0] * 2, cell[1] * 2, cell[2] * 2):
                        pair = (a, b)
        if pair is None and river:
            adj = [
                other for direction in HORIZONTAL for other in catalogue.targets(rid, direction)
                if other != rid and lrooms[other]["frame"] == WORLD and is_water(other) and dist2(lrooms[other]["cell"], cell) == 1
            ]
            uniq = list(dict.fromkeys(adj))
            if uniq:
                pair = (uniq[0], uniq[1] if len(uniq) > 1 else uniq[0])
        if pair is None:
            raise ValueError("under_bridge room %s under %s has no bank pair" % (rid, bridge))
        under.append([rid, bridge, pair[0], pair[1]])
    return under


def _pre_storey_frame(catalogue, lrooms, entries, storey_given):
    hand_forced = {
        str(row["rooms"][0])
        for row in storey_given.statements
        if isinstance(row, dict) and row.get("kind") in ("storey", "above") and isinstance(row.get("rooms"), list) and row["rooms"]
    }
    world = set()
    z = {}
    rect = {}
    space_of = {}
    space_front = {}
    for rid in catalogue.rooms:
        lr = lrooms[rid]
        space = str(lr.get("space", WORLD))
        if space != WORLD:
            space_of[rid] = space
            if space not in space_front:
                front = str((lr.get("own_space") or {}).get("front", ""))
                if front:
                    space_front[space] = front
        if lr["frame"] != WORLD or lr.get("realised", False):
            continue
        world.add(rid)
        if lr.get("under_bridge"):
            z[rid] = int(lrooms[lr["under_bridge"]]["cell"][2])
        elif lr["cell"][2] != 0 and rid not in hand_forced:
            z[rid] = int(lr["cell"][2])
        elif _moved_by_hand(catalogue, entries, lrooms, rid):
            z[rid] = int(round(float(_pos_entry(entries, rid)["at"][2])))
        else:
            room = catalogue.rooms[rid]
            coord = room.get("map_position_enu") or room["coord"]
            z[rid] = int(coord[2])
        entry = entries.get(rid)
        size_entry = entry.get("size") if isinstance(entry, dict) else None
        cells_size = size_entry.get("cells") if isinstance(size_entry, dict) else None
        scale_entry = entry.get("scale") if isinstance(entry, dict) else None
        if isinstance(cells_size, list) and len(cells_size) == 2:
            sw, sh = _f32(cells_size[0]), _f32(cells_size[1])
        elif isinstance(scale_entry, (int, float)) and not isinstance(scale_entry, bool) and scale_entry > 0:
            sw = sh = _f32(scale_entry)
        else:
            sw = sh = 1.0
        if _moved_by_hand(catalogue, entries, lrooms, rid):
            at = _pos_entry(entries, rid)["at"]
            cx, cy = _f32(at[0]), _f32(at[1])
        else:
            cell = lr["cell"]
            cx, cy = _f32(cell[0]), _f32(cell[1])
        rect[rid] = [_f32(cx - _f32(sw) * np.float32(0.5)), _f32(cy - _f32(sh) * np.float32(0.5)), sw, sh]
    return storey_rule.Frame(catalogue.rooms, world, z, rect, space_of, space_front)


DIR_OFFSETS = {"west": (-1, 0), "north": (0, 1), "east": (1, 0), "south": (0, -1)}


def _nested_footprint(space, parent, front_room, lrooms, lspaces):
    parent_cells = {tuple(int(v) for v in cell) for cell in (lspaces.get(parent) or {}).get("footprints") or ()}
    if not parent_cells or front_room not in lrooms:
        return []
    front_lr = lrooms[front_room]
    fx, fy, fz = (int(v) for v in front_lr["cell"])
    portal = next((p for p in (front_lr.get("portals") or ()) if str(p.get("space", "")) == space), None)
    direction = str((portal or {}).get("dir", ""))
    if direction not in DIR_OFFSETS:
        return []
    ox, oy = DIR_OFFSETS[direction]
    start = (fx + ox, fy + oy, fz)
    if start not in parent_cells:
        return []
    seen = {start}
    queue = [start]
    while queue:
        cx, cy, cz = queue.pop(0)
        for dx, dy in DIR_OFFSETS.values():
            nxt = (cx + dx, cy + dy, cz)
            if nxt in parent_cells and nxt not in seen:
                seen.add(nxt)
                queue.append(nxt)
    return [list(c) for c in sorted(seen, key=lambda c: (c[2], c[1], c[0]))]


def _space_info(space, lrooms, lspaces, found_spaces, members_by_space):
    members = members_by_space.get(space, ())
    sample = lrooms[members[0]]
    own = sample.get("own_space") or {}
    fw = sample.get("front_way") or {}
    parents = sample.get("parents") or ()
    parent = parents[0] if parents else WORLD
    miniature = str(own.get("display", "")) == "miniature" and bool(fw.get("room")) and str(fw.get("dir", "")) not in VERTICAL
    front_room = str(own.get("front", ""))
    if space in found_spaces:
        baked = found_spaces[space]
        cells = [list(c) for c in baked.get("footprint", ())]
        floor_by = str(baked.get("floor_by", ""))
    elif miniature:
        xs, ys, zs = [], [], []
        for m in members:
            lr = lrooms[m]
            cx, cy = lr["centre"]
            w, h = lr["size"]
            xs.extend((math.floor(cx - w * 0.5 + 0.5 + 1e-4), math.floor(cx + w * 0.5 - 1e-4 + 0.5)))
            ys.extend((math.floor(cy - h * 0.5 + 0.5 + 1e-4), math.floor(cy + h * 0.5 - 1e-4 + 0.5)))
            zs.append(int(lr["cell"][2]))
        z0 = min(zs)
        cells = [[x, y, z0] for y in range(min(ys), max(ys) + 1) for x in range(min(xs), max(xs) + 1)]
        floor_by = "cells" if parent == WORLD else "none"
    else:
        cells = _nested_footprint(space, parent, front_room, lrooms, lspaces) if parent != WORLD else []
        floor_by = ("room" if parent == WORLD else "none") if fw.get("room") else ""
    return {"floor": floor_by, "land": 0.0, "cells": cells, "front_room": front_room, "miniature": miniature}


def build(catalogue, overlay, world, lrooms, rfacts, map_path, project=None, found_spaces=None, storey_given=None, lspaces=None):
    root = project or paths.ROOT
    entries = overlay.rooms()
    water_terrains = set(vocab.terrain("water"))
    map_name = os.path.basename(os.path.normpath(map_path))

    census_rooms = {}
    cells_of = {}
    surface_ids = []
    land = {}
    members_by_space = {}
    for rid in catalogue.rooms:
        lr = lrooms[rid]
        cell = [int(lr["cell"][0]), int(lr["cell"][1]), int(lr["cell"][2])]
        cells_of[rid] = cell
        census_rooms[rid] = {"frame": str(lr["frame"]), "cell": cell, "rect": _rect_of(lr)}
        sp = str(lr.get("space", WORLD))
        if sp != WORLD:
            members_by_space.setdefault(sp, []).append(rid)
        if lr["frame"] == WORLD and not lr.get("realised", False):
            surface_ids.append(rid)
            land[rid] = 0.0

    under = _under_bridges(catalogue, lrooms, entries, water_terrains)
    decks = _decks_among(catalogue, world, water_terrains)
    bridges = _bridges_among(catalogue, overlay, world)

    asked = {}
    for rid in bridges:
        asked[rid] = True
    for rid in decks:
        asked[rid] = True
    for row in under:
        asked[row[1]] = True

    afloat = []
    over_by_hand = []
    for rid in asked:
        if catalogue.field(rid, "terrain", "FIELD") in water_terrains or not _moved_by_hand(catalogue, entries, lrooms, rid):
            continue
        pos = _pos_entry(entries, rid)
        if bool(pos.get("afloat")):
            afloat.append(rid)
        if not catalogue.deathtrap(rid) and bool(pos.get("over")):
            over_by_hand.append(rid)

    deathtraps = []
    fall_cells = []
    sea_rooms = []
    waded = []
    house_floors = []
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
        if lrooms[rid]["cell"][2] == 0:
            entry = entries.get(rid)
            if isinstance(entry, dict):
                hm = entry.get("house_model", "")
                if (isinstance(hm, str) and hm.startswith("res://") and os.path.exists(os.path.join(root, hm[6:]))) or "house_in_place" in entry:
                    house_floors.append(rid)

    death_kinds = {kind: 0 for kind in rdk.KINDS + (rdk.OTHER,)}
    for rid in catalogue.rooms:
        if catalogue.deathtrap(rid):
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

    if found_spaces is None:
        found_path = os.path.join(root, "data", "overlays", "found.json")
        if os.path.exists(found_path):
            with open(found_path, encoding="utf-8") as handle:
                found_spaces = (json.load(handle).get("bake") or {}).get("spaces") or {}
        else:
            found_spaces = {}

    frames = {}
    spaces = {}
    for bridge in asked:
        if bridge not in catalogue.rooms:
            continue
        for direction in HORIZONTAL:
            for bank in catalogue.targets(bridge, direction):
                if lrooms[bank]["frame"] == WORLD and not lrooms[bank].get("realised", False):
                    continue
                space = str(lrooms[bank]["space"])
                frames[bank] = space
                if space not in spaces:
                    spaces[space] = _space_info(space, lrooms, lspaces or {}, found_spaces, members_by_space)

    given = storey_given if storey_given is not None else storey_rule.given(root)
    storeys = storey_rule.decide(_pre_storey_frame(catalogue, lrooms, entries, given), given)

    settle_doc = {
        "schema": 1,
        "map": map_name,
        "surface_ids": surface_ids,
        "land": land,
        "under": under,
        "decks": decks,
        "bridges": bridges,
        "afloat": afloat,
        "over_by_hand": over_by_hand,
        "deathtraps": deathtraps,
        "fall_cells": fall_cells,
        "death_kinds": death_kinds,
        "sea_rooms": sea_rooms,
        "waded": waded,
        "natural": natural,
        "frames": frames,
        "spaces": spaces,
        "cells": cells_of,
        "house_floors": house_floors,
        "deck_fronts": deck_fronts,
        "storeys": storeys,
        "way_down_reach": plate_fit.small_plate_reach(),
        "way_hole_margin": plate_rim.HOLE_MARGIN,
    }
    census_doc = {"map": map_name, "rooms": census_rooms}
    return settle_doc, census_doc


def run(map_path, store_file=None, say=print, project=None):
    from bake.shared.store import Store, store_path

    root = project or paths.ROOT
    map_path = os.path.abspath(map_path)
    store = Store(store_file or store_path())
    try:
        tx = store.reader()
        raw_layout = tx.all("layout_room")
        if not raw_layout:
            raise LookupError("bake_facts: the store holds no layout_room pieces (run step 3l)")
        raw_facts = tx.all("room_fact")
        if not raw_facts:
            raise LookupError("bake_facts: the store holds no room_fact pieces (run step 3r)")
        raw_people = tx.all("people")
        if not raw_people:
            raise LookupError("bake_facts: the store holds no people pieces (run step 2p)")
        props_rooms = prop_pieces.rooms_of(tx)
        catalogue = Catalogue.read(map_path)
        ids = catalogue.ids
        meta = raw_layout.pop("meta", {}) or {}
        lrooms = {ids[k]: v for k, v in raw_layout.items() if k in ids}
        rfacts = {ids[k]: v for k, v in raw_facts.items() if k in ids}
        lspaces = tx.all("layout_space")
        layout = Layout(lrooms, bool(meta.get("paths_drawn", True)), bool(meta.get("has_elevation", False)), lspaces)
        people = People({ids[k]: [str(v.get("people", "")), str(v.get("by", ""))] for k, v in raw_people.items() if k in ids})
        overlay = Overlay.load(catalogue, root, props=props_rooms)
        world = World(catalogue, overlay, people, layout)
        settle_doc, census_doc = build(catalogue, overlay, world, lrooms, rfacts, map_path, project=root, lspaces=lspaces)
        with store.tx() as wtx:
            settle_changed = step_pieces.put_sections(wtx, step_pieces.SETTLE, settle_doc, NAME)
            census_changed = step_pieces.put_sections(wtx, step_pieces.CENSUS, census_doc, NAME)
    finally:
        store.close()
    say("bake facts: settle_input %d sections (%d changed), census_storyoff %d sections (%d changed)" % (
        len(settle_doc), settle_changed, len(census_doc), census_changed))
    return settle_changed, census_changed


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    parser.add_argument("--map", required=True)
    parser.add_argument("--store", default=None)
    args = parser.parse_args(argv)
    run(args.map, args.store)
    return 0


if __name__ == "__main__":
    sys.exit(main())
