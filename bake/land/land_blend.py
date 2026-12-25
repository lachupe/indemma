"""The land stage's reads of Arda: the blend of the rooms' heights into the heightmap (blend, clear_footprint_classes), the coast standing
back from the dry rooms (stand_back) and the hand's coast (wander, carve_coast).

Moved verbatim out of bake/land/arda.py (BAKE.21), which holds the read kernels (what the Arda cache is keyed by) alone: tuning the
coast carve no longer invalidates the warp."""
from __future__ import annotations

import math

from PIL import Image

from bake.inputs.rect_points import rect_of
from bake.land.sea import sea_mask
from bake.shared import land_codecs
from bake.shared.common import WATERY
from bake.shared.grid import cell_texels, east_cells, north_cells, rect_texels
from bake.side_plan.open_sides import side_offsets

STAND_BACK = {"radius": 0.45, "wander": 0.25, "soft": 0.3}
OPEN_FRINGE = (255 - land_codecs.WATER_SEA_READ) / 255.0
OPEN_FADE = 1.0
OPEN_WANDER_SPACING = 0.7


def blend(prior, rooms_height, width, height, rings, keep=0.7, near=0, near_keep=1.0):
    """Heights over the whole box: the rooms' own where they stand, the heightmap elsewhere, and in
    between the rooms' difference from the heightmap fading out over `rings` texels, keeping `keep`
    of it at each -- and `near_keep` over the first `near`, so the land right beside the rooms follows
    them and the mountains rise beyond: a pass lies in a notch, not between fins of land standing up
    among its rooms."""
    result = list(prior)
    difference = {}
    for index, value in rooms_height.items():
        difference[index] = value - prior[index]
        result[index] = value
    # Near the rooms what spreads is their height, which the land comes most of the way to; further
    # out, their difference from the heightmap, fading. A difference carried to a cell where the
    # heightmap lies far lower than under the room took the land far below the room itself.
    frontier = dict(rooms_height)
    near_target = near > 0
    for ring in range(rings):
        reached = {}
        for index in frontier:
            x, y = index % width, index // width
            for nx, ny in ((x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1)):
                if 0 <= nx < width and 0 <= ny < height:
                    other = ny * width + nx
                    if other not in difference:
                        reached.setdefault(other, []).append(frontier[index])
        if ring < near:
            targets = {index: sum(values) / len(values) for index, values in reached.items()}
            for index, target in targets.items():
                difference[index] = near_keep ** (ring + 1) * (target - prior[index])
                result[index] = prior[index] + difference[index]
            frontier = targets if ring + 1 < near else {index: difference[index] for index in targets}
            continue
        if near_target and ring == 0:
            frontier = {index: difference[index] for index in frontier}
        frontier = {index: keep * sum(values) / len(values) for index, values in reached.items()}
        for index, value in frontier.items():
            difference[index] = value
            result[index] = prior[index] + value
    return result


def clear_footprint_classes(masks, spaces, rooms, box, per_room):
    """Clears the forest (masks[0]) and the water (masks[2]) under the spaces' footprints on level 0, but where the
    space's own rooms are of that kind (forest or brush; water, shallows or rapids). A miniature standing on the land
    draws the land over the part of its footprint its rooms leave open, and the bake's forest under a village of fields
    (Inside the Gate, 13789, A015) and water under dry rooms showed between them (the user, 2026-10-11); the client lays
    them with the miniature's own ground since (SettledLand.drawn_classes()), and this is the same for the next bake. A
    portal's footprint is cut, so its classes are not seen. The water is cleared before the rivers are carved, so no
    river is cut into a footprint. Returns {"forest", "water"}: the texels cleared of each."""
    forest, water = masks[0].load(), masks[2].load()
    size = masks[0].size
    cleared = {"forest": 0, "water": 0}
    for space in spaces.values():
        kinds = {rooms[r]["terrain"] for r in space["rooms"] if r in rooms}
        keep_forest = bool(kinds & {"FOREST", "BRUSH"})
        keep_water = bool(kinds & WATERY)
        if keep_forest and keep_water:
            continue
        for x, y in space["footprint"]:
            for i, j in cell_texels(x, y, box, per_room):
                if not (0 <= i < size[0] and 0 <= j < size[1]):
                    continue
                if not keep_forest and forest[i, j]:
                    forest[i, j] = 0
                    cleared["forest"] += 1
                if not keep_water and water[i, j]:
                    water[i, j] = 0
                    cleared["water"] += 1
    return cleared


def wander(x, y, spacing=1.3, seed=69):
    """Smooth value noise in [-1, 1] over MMapper cells, `spacing` cells between its lattice points: the wandering of
    a hand layer's outline (carve_coast()). The same numbers on every machine."""
    fx, fy = x / spacing, y / spacing
    i, j = math.floor(fx), math.floor(fy)
    tx, ty = fx - i, fy - j
    tx, ty = tx * tx * (3 - 2 * tx), ty * ty * (3 - 2 * ty)

    def lattice(a, b):
        h = (a * 374761393 + b * 668265263 + seed * 2147483647) & 0xFFFFFFFF
        h = ((h ^ (h >> 13)) * 1274126177) & 0xFFFFFFFF
        return ((h ^ (h >> 16)) & 0xFFFF) / 32767.5 - 1.0

    top = lattice(i, j) * (1 - tx) + lattice(i + 1, j) * tx
    bottom = lattice(i, j + 1) * (1 - tx) + lattice(i + 1, j + 1) * tx
    return top * (1 - ty) + bottom * ty


def carve_coast(entries, rooms, box, texels, masks, ground, surface, laid, protected, options):
    """The coast's hand layer (bake.json `coast.carve`, FIX.69(b)): a room of the sea whose own cell the surface's sea
    (the classes' blue at 255) does not fill is joined to it -- its cell and the shortest way from it to the nearest
    texel of that sea, within a band of radius `radius` cells round that way whose outline wanders by `wander` cells
    (wander()), its edge soft over `soft` cells. There the classes say sea (no forest, marsh or road), the ground takes
    the colour of the sea it joins, and the land not laid by a room comes down to that sea's height. A texel of
    `protected` (the cells of the rooms of the world that are not water, and the footprints of the spaces) is never
    touched: the shore keeps its land, and the sea starts at its water side. Entries are carved in their order, each
    joining the sea as the ones before left it. An entry may name a `cell` ([x, y]) instead of a `room`: a cell no room holds. Returns a report per entry."""
    width, rows = masks[2].size
    water = masks[2].load()
    others = [masks[k].load() for k in (0, 1, 3)]
    colour = ground.load()
    radius, wobble, soft = options.get("radius", 0.7), options.get("wander", 0.2), options.get("soft", 0.3)
    middle = lambda i, j: (east_cells(box, i, texels), north_cells(box, j, texels))
    report = []
    for entry in entries:
        if "cell" in entry:
            # A cell with no room in it (MAPEDIT.46, the Lhun mouth: the cells beside the island and west of the river rooms):
            # carved as the cell of a room of the sea would be.
            room_id = "cell:%d,%d" % (entry["cell"][0], entry["cell"][1])
            room = {"x": entry["cell"][0], "y": entry["cell"][1], "name": entry.get("name", "a cell with no room")}
        else:
            room_id = str(entry["room"])
            room = rooms.get(room_id)
        if room is None:
            report.append({"room": room_id, "missing": True})
            continue
        x, y = room["x"], room["y"]
        own = cell_texels(x, y, box, texels)
        before = sum(1 for i, j in own if water[i, j] == 255)
        if before == len(own):
            report.append({"room": room_id, "name": room["name"], "carved_texels": 0, "already_sea": True})
            continue
        best = None
        reach = int(options.get("search", 8) * texels)
        ci, cj = (x - box["west"]) * texels, (box["north"] - y) * texels
        for j in range(max(0, cj - reach), min(rows, cj + reach + texels)):
            for i in range(max(0, ci - reach), min(width, ci + reach + texels)):
                if water[i, j] == 255 and (i, j) not in own:
                    mx, my = middle(i, j)
                    d = (mx - x) ** 2 + (my - y) ** 2
                    if best is None or d < best[0]:
                        best = (d, i, j)
        if best is None:
            report.append({"room": room_id, "name": room["name"], "no_sea_within_cells": options.get("search", 8)})
            continue
        _, si, sj = best
        sx, sy = middle(si, sj)
        sea_colour, sea_height = colour[si, sj], surface[sj * width + si]
        length = math.hypot(sx - x, sy - y)
        span = int(math.ceil((radius + wobble + soft + 0.5) * texels))
        carved = 0
        for j in range(max(0, min(cj, sj) - span), min(rows, max(cj, sj) + span + 1)):
            for i in range(max(0, min(ci, si) - span), min(width, max(ci, si) + span + 1)):
                if (i, j) in protected:
                    continue
                mx, my = middle(i, j)
                t = 0.0 if length == 0 else max(0.0, min(1.0, ((mx - x) * (sx - x) + (my - y) * (sy - y)) / (length * length)))
                d = math.hypot(mx - (x + (sx - x) * t), my - (y + (sy - y) * t))
                w = max(0.0, min(1.0, (radius + wobble * wander(mx, my) - d) / soft + 0.5))
                if w <= 0.0:
                    continue
                if (i, j) in own:
                    w = 1.0
                old = water[i, j]
                water[i, j] = max(old, int(round(255 * w)))
                for channel in others:
                    channel[i, j] = int(round(channel[i, j] * (1.0 - w)))
                c = colour[i, j]
                colour[i, j] = tuple(int(round(c[k] + (sea_colour[k] - c[k]) * w)) for k in range(3))
                index = j * width + i
                if index not in laid and surface[index] > sea_height:
                    surface[index] = surface[index] + (sea_height - surface[index]) * w
                carved += 1 if water[i, j] != old else 0
        report.append({"room": room_id, "name": room["name"], "cell": [x, y], "sea_texels_before": before,
                       "to": [round(sx, 2), round(sy, 2)], "way_cells": round(length, 2), "carved_texels": carved,
                       "evidence": entry.get("evidence", "")})
    return report


def keeps_water(room_id, room, floors):
    """Whether a room of the world keeps the water under it: a room of water, a deck over the water (`deck_front`, the client's
    MapPresentation.waterfront_deck(): pier, jetty, dock, landing, vessel or wharf) or one of the settle's floors (`floors`: its bridges and
    decks, settle_rows.solve_part())."""
    return room["terrain"] in WATERY or bool(room.get("deck_front")) or room_id in floors


def open_cap(x, y, open_rects, texels, reach):
    """(share, across) the most the stand-back takes of the sea's texel at (x, y), in cells, for the open sea sides `open_rects`
    ([(rect, side)]): across a side only a wandering trace in the first texel, which stays the sea's (`across`), fading back to the whole
    share OPEN_FADE cells past the side's ends."""
    share, across = 1.0, False
    for rect, side in open_rects:
        out, beyond = side_offsets(x, y, rect, side)
        if not (0.0 < out <= reach and beyond < OPEN_FADE):
            continue
        trace = OPEN_FRINGE * (wander(x, y, OPEN_WANDER_SPACING) + 1.0) / 2.0 if out <= 1.0 / texels else 0.0
        t = beyond / OPEN_FADE
        share = min(share, trace + (1.0 - trace) * t * t * (3.0 - 2.0 * t))
        across = across or beyond == 0.0
    return share, across


def stand_back(rooms, left_out, floors, box, texels, masks, surface, laid, open_sea=(), options=None):
    """The coast stands back from every dry room of the world (FIX.673, ADR 0414): no texel of the sea is left inside the rectangle of a
    room on storey 0 that keeps no water (keeps_water()), and round a room the sea stood in the land reaches out into the sea by `radius`
    cells, its outline wandering by `wander` cells (wander()) and soft over `soft`, so that a strip of rooms Arda's sea covered becomes a
    shore, never a row of squares; a room whose rectangle the sea left alone keeps its shore as it is. The sea is the classes' water joined to the box's edge (bake/land/sea.py sea_mask()); a lake or a river is not touched. The
    rectangles of the rooms that keep their water are never filled, a place's own (`left_out`) too: the water stays under a deck, a bridge
    and a room of water, and a shore meets them on their sides (a cave mouth set into a place's room of water keeps the water before
    its side: bake1217z, 104383:south|104402:north). Across a side of `open_sea` ([(room, side)], the hand's open sea) the land never reaches
    out: the sea meets that side (110563 Sandy Beach west, open_cap()). A room left out never stands the coast back itself. The land not laid by a room rises toward the room's own level by the same weight. Returns
    {"rooms", "texels", "raised"}: the rooms the sea stood in, the texels of the sea taken back and the texels raised."""
    options = dict(STAND_BACK, **(options or {}))
    radius, wobble, soft = options["radius"], options["wander"], options["soft"]
    width, rows = masks[2].size
    sea = sea_mask(Image.merge("RGBA", masks).tobytes(), width, rows)
    water = masks[2].load()
    held, dry = set(), []
    for room_id, room in rooms.items():
        if room["z"] != 0:
            continue
        if keeps_water(room_id, room, floors):
            held.update(rect_texels(rect_of(room), box, texels))
        elif room_id not in left_out:
            dry.append(room)
    reach = radius + wobble + soft
    open_rects = [(rect_of(rooms[room_id])[:4], side) for room_id, side in open_sea]
    weight, level, kept_sea = {}, {}, set()
    touched = 0
    for room in dry:
        west, south, w, h = rect_of(room)[:4]
        own = set(rect_texels((west, south, w, h), box, texels))
        near = rect_texels((west - reach, south - reach, w + 2 * reach, h + 2 * reach), box, texels)
        wet = [(i, j) for i, j in near if sea[j * width + i]]
        if not any(texel in own for texel in wet):
            continue
        touched += 1
        inside = [j * width + i for i, j in own if 0 <= i < width and 0 <= j < rows]
        floor = sum(surface[index] for index in inside) / len(inside) if inside else 0.0
        for i, j in wet:
            if (i, j) in own:
                share = 1.0
            elif (i, j) in held:
                continue
            else:
                mx, my = east_cells(box, i, texels), north_cells(box, j, texels)
                dx = max(west - mx, 0.0, mx - (west + w))
                dy = max(south - my, 0.0, my - (south + h))
                share = max(0.0, min(1.0, (radius + wobble * wander(mx, my) - math.hypot(dx, dy)) / soft + 0.5))
                most, across = open_cap(mx, my, open_rects, texels, reach)
                share = min(share, most)
                if across:
                    kept_sea.add((i, j))
            if share > weight.get((i, j), 0.0):
                weight[(i, j)], level[(i, j)] = share, floor
    cleared = raised = 0
    for (i, j), share in weight.items():
        if share <= 0.0:
            continue
        old = water[i, j]
        water[i, j] = int(round(old * (1.0 - share)))
        kept = (i, j) in kept_sea and share < 1.0
        if kept:
            water[i, j] = max(water[i, j], min(old, land_codecs.WATER_SEA_READ))
        cleared += 1 if water[i, j] != old else 0
        index = j * width + i
        if not kept and index not in laid and surface[index] < level[(i, j)]:
            surface[index] = surface[index] + (level[(i, j)] - surface[index]) * share
            raised += 1
    return {"rooms": touched, "texels": cleared, "raised": raised}
