from __future__ import annotations

import json
import os

import numpy as np

from bake.far import land_place
from bake.far import land_place_file as lpf
from bake.paint import secret_walks
from bake.shared import world_io

WIDE = 2 * lpf.APRON
OPPOSITE = {"east": "west", "south": "north"}
BESIDE = {"east": (1, 0), "south": (0, 1)}


def line_of(shape, palette, layers, side):
    def end(values):
        n = WIDE if values.shape[0] == lpf.SIDE else WIDE // 2
        part = slice(-n, None) if side in BESIDE else slice(0, n)
        return (values[:, part] if side in ("east", "west") else values[part]).astype(np.int16)
    shares = {layer: end(layers[n // 4, :, :, n % 4]) for n, layer in enumerate(palette)}
    return shares, [end(layers[n]) for n in range(shape.shares, shape.layers) if n != shape.shares + 1] + [end(part) for part in lpf.quadrants(shape, layers)]


def line_faults(here, there):
    shares, parts = here
    others, others_parts = there
    none = np.zeros_like(parts[0][..., 0])
    apart = sum(int((np.abs(shares.get(layer, none) - others.get(layer, none)) > 1).sum()) for layer in {*shares, *others})
    return apart + sum(int((np.abs(a - b) > 1).any(-1).sum()) for a, b in zip(parts, others_parts, strict=True))


def owned_points(owned, box, key):
    left, top = land_place.corner_of(key)
    columns = (2 * (left + np.arange(lpf.POINTS)) + 9) // land_place.CELL - box["west"]
    rows = (2 * (top + np.arange(lpf.POINTS)) + 9) // land_place.CELL + box["north"]
    inside = np.ix_((rows >= 0) & (rows < owned.shape[0]), (columns >= 0) & (columns < owned.shape[1]))
    out = np.zeros((lpf.POINTS, lpf.POINTS), bool)
    out[inside] = owned[np.ix_(np.clip(rows, 0, owned.shape[0] - 1), np.clip(columns, 0, owned.shape[1] - 1))][inside]
    return out


def pair_faults(doc, key, walks, corners, owned):
    laid = {patch.subject: patch for patch in doc.tiles[key].patches if patch.kind == lpf.PAIR}
    found = []
    for pair, (patch, _exits) in walks.items():
        place = land_place.meeting(key, corners[pair], patch.rank.shape[::-1])
        wanted, points = np.zeros((lpf.POINTS, lpf.POINTS), np.uint8), np.zeros((lpf.POINTS, lpf.POINTS, 7), np.uint8)
        if place is not None:
            wanted[place[0]] = patch.rank[place[1]]
            points[place[0]] = patch.points[place[1]][..., 1:]
        rank, held = np.zeros_like(wanted), np.zeros_like(points)
        if pair in laid:
            x0, y0, wide, high = laid[pair].rect
            way_a, way_b, own = lpf.planes_of(doc.shape, laid[pair])
            at = slice(y0, y0 + high), slice(x0, x0 + wide)
            rank[at], held[at] = own, np.concatenate([way_a[..., 1:], way_b], -1)
        there = owned & (wanted > 0)
        if (rank != wanted)[owned].any() or (held != points)[there].any():
            found.append(secret_walks.name_of(pair))
    return found + [secret_walks.name_of(pair) for pair in laid if pair not in walks]


def faults(folder, reader):
    with open(os.path.join(folder, lpf.NAME), "rb") as handle:
        doc = lpf.read_file(handle.read())
    with open(os.path.join(folder, "world.json"), encoding="utf-8") as handle:
        meta = json.load(handle)
    said, box = meta["surface"]["paint"], meta["box"]
    west, south, east, north = said["cells"]
    area = (8 * (box["north"] - north), 8 * (box["north"] - south + 1), 8 * (west - box["west"]), 8 * (east - box["west"] + 1))
    points = land_place.Points(box, area, *(world_io.read_raster(folder, said[name], np.uint8, 4) for name in ("points", "ways")))
    owned = land_place.owned_of(reader, {"west": box["west"], "north": box["north"], "width": box["east"] - box["west"] + 1, "height": box["north"] - box["south"] + 1})
    pieces = reader.all_bytes("%s.tile" % land_place.STEP)
    walks = secret_walks.read(reader)
    corners = {pair: points.corner(patch.window) for pair, (patch, _exits) in walks.items()}
    names = {land_place.tile_name(key) for key in doc.tiles}
    out = {"store": sorted(names ^ set(pieces)), "ways": [], "pairs": [], "lines": []}
    subjects = {patch.subject for tile in doc.tiles.values() for patch in tile.patches}
    lines = {}
    for key, tile in doc.tiles.items():
        name = land_place.tile_name(key)
        if name in pieces and land_place.unpack_tile(name, pieces[name])[1]._replace(patches=()) != tile._replace(patches=()):
            out["store"].append(name)
        mine = owned_points(owned, box, key)
        for state, laid in (("bare", frozenset()), ("all laid", subjects)):
            layers = lpf.compose(doc, key, laid)
            for side in ("east", "west", "south", "north"):
                lines[key, state, side] = line_of(doc.shape, tile.palette, layers, side)
            if state == "bare":
                _tone, way_a, way_b, _marks = lpf.quadrants(doc.shape, layers)
                paint, ways = points.cut(key)
                if (way_a[..., 1:] != paint[..., 1:])[mine].any() or (way_b != ways)[mine].any():
                    out["ways"].append(name)
        out["pairs"] += ["%s in %s" % (pair, name) for pair in pair_faults(doc, key, walks, corners, mine)]
    for (key, state, side), line in lines.items():
        there = (key[0] + BESIDE[side][0], key[1] + BESIDE[side][1]) if side in BESIDE else None
        if there in doc.tiles:
            count = line_faults(line, lines[there, state, OPPOSITE[side]])
            if count:
                out["lines"].append("%s/%s %s: %d" % (land_place.tile_name(key), land_place.tile_name(there), state, count))
    return doc, out
