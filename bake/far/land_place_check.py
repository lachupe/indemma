from __future__ import annotations

import json
import os

import numpy as np

from bake.far import land_drawn, land_place
from bake.far import land_place_file as lpf
from bake.paint import secret_walks
from bake.shared import world_io

WIDE = 2 * lpf.APRON
PARTS = ("facts", "way a", "way b", "marks a", "marks b", "spots reach")
TONES = ("near", "far", "cliff")
MEAN_STEP = 2.0
WITHIN = 8
WITHIN_SHARE = 0.99
SHIFT = 2.0
CLIFF_WITHIN = 12
CLIFF_SHIFT = 5.0
SHARE_WITHIN = 32
SHARE_MEAN = 5.0
REACH_WITHIN = 16
SMALL_SPOT = 64
OPPOSITE = {"east": "west", "south": "north"}
BESIDE = {"east": (1, 0), "south": (0, 1)}


def line_of(grounds, spots, layers, side, sheer=None):
    def end(values, wide):
        part = slice(-wide, None) if side in BESIDE else slice(0, wide)
        return (values[:, part] if side in ("east", "west") else values[part]).astype(np.int16)

    def whole_end(values):
        part = slice(lpf.WHOLE - 3 * lpf.APRON, lpf.WHOLE - lpf.APRON) if side in BESIDE else slice(lpf.APRON, 3 * lpf.APRON)
        inner = slice(lpf.APRON, lpf.WHOLE - lpf.APRON)
        return (values[inner, part] if side in ("east", "west") else values[part, inner]).astype(np.int16)

    def middle(values):
        part = slice(lpf.APRON // 2, -lpf.APRON // 2)
        return values[:, part] if side in ("east", "west") else values[part]

    shares = {layer: end(layers[n // 4, :, :, n % 4], WIDE) for n, layer in enumerate(grounds)}
    spot_parts = lpf.quadrants(layers[lpf.SPOTS])
    spot_shares = {kind: end(spot_parts[n // 4][..., n % 4], WIDE // 2) for n, kind in enumerate(spots)}
    parts = [end(layers[lpf.FACTS], WIDE)]
    parts += [end(part, WIDE // 2) for part in (*lpf.quadrants(layers[lpf.WAYS]), spot_parts[3])]
    tones = [whole_end(lpf.near_crop(layers, (0, 0), (lpf.WHOLE, lpf.WHOLE))), end(layers[lpf.FAR, ..., :3], WIDE), end(layers[lpf.CLIFF, ..., :3], WIDE)]
    if sheer is None:
        return shares, spot_shares, parts, tones, None
    tones[-1] = middle(tones[-1])
    return shares, spot_shares, parts, tones, middle(end(sheer, WIDE)) > 0


def tone_figures(a, b):
    every = np.abs(a - b)
    apart = every.max(-1)
    return {"mean": float(every.mean()), "worst mean": float(apart.mean()), "within": float((apart <= WITHIN).mean()), "most": int(apart.max())}


def shift_of(a, b):
    apart = a - b
    parts = np.array_split(apart, 4, axis=int(apart.shape[1] > apart.shape[0]))
    return max(float(np.abs(part.reshape(-1, part.shape[-1]).mean(0)).max()) for part in parts)


def past(apart, within):
    return int((apart > within).sum())


def tone_faults(a, b):
    figures = tone_figures(a, b)
    if figures["mean"] <= MEAN_STEP and figures["within"] >= WITHIN_SHARE and shift_of(a, b) <= SHIFT:
        return 0
    return max(1, past(np.abs(a - b).max(-1), WITHIN))


def cliff_faults(a, b, sheer_here, sheer_there):
    shown = sheer_here & sheer_there
    alone = int((sheer_here ^ sheer_there).sum())
    apart = (a - b)[shown]
    count = past(np.abs(apart).max(-1), CLIFF_WITHIN)
    if len(apart) > SMALL_SPOT and np.abs(apart.mean(0)).max() > CLIFF_SHIFT:
        count = max(1, count)
    return count + (alone if alone > SMALL_SPOT else 0)


def share_faults(moved):
    count = past(moved, SHARE_WITHIN)
    if moved.mean() > SHARE_MEAN:
        return max(1, count)
    return count if count > SMALL_SPOT else 0


def line_parts(here, there, lossy=False):
    found = {}
    for name, held, other in (("materials", here[0], there[0]), ("spot kinds", here[1], there[1])):
        sample = next(iter({**held, **other}.values()), None)
        if sample is not None:
            none = np.zeros_like(sample)
            apart = [np.abs(held.get(kind, none) - other.get(kind, none)) for kind in {*held, *other}]
            found[name] = share_faults(sum(apart) // 2) if lossy and name == "materials" else sum(past(one, 1) for one in apart)
    for name, a, b in zip(PARTS, here[2], there[2], strict=True):
        found[name] = past(np.abs(a - b).max(-1), REACH_WITHIN if lossy and name == PARTS[-1] else 1)
    for name, a, b in zip(TONES, here[3], there[3], strict=True):
        if not lossy:
            found[name] = past(np.abs(a - b).max(-1), 1)
        elif name == TONES[-1]:
            every = np.ones(a.shape[:-1], bool)
            found[name] = cliff_faults(a, b, every if here[4] is None else here[4], every if there[4] is None else there[4])
        else:
            found[name] = tone_faults(a, b)
    return {name: count for name, count in found.items() if count}


def line_faults(here, there, lossy=False):
    return sum(line_parts(here, there, lossy).values())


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
            way_a, way_b, own = lpf.planes_of(laid[pair])
            at = slice(y0, y0 + high), slice(x0, x0 + wide)
            rank[at], held[at] = own, np.concatenate([way_a[..., 1:], way_b], -1)
        there = owned & (wanted > 0)
        if (rank != wanted)[owned].any() or (held != points)[there].any():
            found.append(secret_walks.name_of(pair))
    return found + [secret_walks.name_of(pair) for pair in laid if pair not in walks]


def faults(folder, store):
    reader = store.reader()
    doc = lpf.read(folder)
    with open(os.path.join(folder, "world.json"), encoding="utf-8") as handle:
        meta = json.load(handle)
    said, box = meta["surface"]["paint"], meta["box"]
    west, south, east, north = said["cells"]
    area = (8 * (box["north"] - north), 8 * (box["north"] - south + 1), 8 * (west - box["west"]), 8 * (east - box["west"] + 1))
    points = land_place.Points(box, area, *(world_io.read_raster(folder, said[name], np.uint8, 4) for name in ("points", "ways")))
    homes = land_place.homes_of(store)
    owned = homes.owned
    pieces = reader.all_bytes("%s.tile" % land_place.STEP)
    walks = secret_walks.read(reader)
    corners = {pair: points.corner(patch.window) for pair, (patch, _exits) in walks.items()}
    names = {land_place.tile_name(key) for key in doc.tiles}
    out = {"store": sorted(names ^ set(pieces)), "ways": [], "pairs": [], "lines": []}
    subjects = {patch.subject for tile in doc.tiles.values() for patch in tile.patches}
    lines = {}
    plain, found = ({land_place.tile_name(key): land_drawn.unpack(piece).sheer for key, piece in held.items()} for held in land_place.drawn_pieces(reader))
    for key, tile in doc.tiles.items():
        name = land_place.tile_name(key)
        if name in pieces and land_place.unpack_tile(name, pieces[name])[1]._replace(patches=()) != tile._replace(patches=()):
            out["store"].append(name)
        mine = owned_points(owned, box, key)
        blank = homes.blank(key)
        unfound = plain.get(name)
        if unfound is None or found.get(name, unfound) is None:
            out["store"].append("%s: no sheer ground drawn" % name)
        for state, laid, lit, sheer in (("bare", frozenset(), None, unfound), ("all laid", subjects, None, found.get(name, unfound)), ("no room lit", frozenset(), (), unfound)):
            layers = lpf.compose(doc, key, laid, lit)
            for side in ("east", "west", "south", "north"):
                lines[key, state, side] = line_of(tile.grounds, tile.spots, layers, side, sheer)
            if state == "bare":
                way_a, way_b = lpf.quadrants(layers[lpf.WAYS])[:2]
                paint, ways = points.cut(key)
                kept = mine & ~blank
                if (way_a[..., 1:] != paint[..., 1:])[kept].any() or (way_b != ways)[kept].any() or way_a[mine & blank].any() or way_b[mine & blank].any():
                    out["ways"].append(name)
        out["pairs"] += ["%s in %s" % (pair, name) for pair in pair_faults(doc, key, walks, corners, mine & ~blank)]
    for (key, state, side), line in lines.items():
        there = (key[0] + BESIDE[side][0], key[1] + BESIDE[side][1]) if side in BESIDE else None
        if there in doc.tiles:
            parts = line_parts(line, lines[there, state, OPPOSITE[side]], doc.codec == 2)
            if parts:
                out["lines"].append("%s/%s %s: %s" % (land_place.tile_name(key), land_place.tile_name(there), state, parts))
    return doc, out
