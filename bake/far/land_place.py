from __future__ import annotations

import argparse
import hashlib
import json
import os
import sys
import time
import zlib
from types import SimpleNamespace
from typing import NamedTuple

import numpy as np

from bake.far import land_place_file as lpf
from bake.paint import secret_walks
from bake.shared import piece_runner, pool_size, tile_pieces
from bake.shared.store import Store, store_path
from bake.shared.tile_pieces import digest_of

STEP = "land_place"
EXPORT = "land_place.export"
EXPORTER = "land_place_export"
DRAWN = "land_drawn.tile"
MINI = "land_drawn.mini"
PAINTED = "paint.world.tile"
MINI_BOX = "land_drawn.mini_box"
CELL = 16
TILE_POINTS = lpf.TILE_UNITS // 2
APRON_POINTS = lpf.APRON // 2
BAND = 8
FORCED_SHARE = 0.01
PATH_KIND = 0.65
PATH_FAR = 4.0
OFFSET_STEP = 16.0
OFFSET_ZERO = 128.0
HALF_STEP = 32.0
ARM_POINTS = 65
WEST, NORTH, EAST, SOUTH = range(4)
SIDES = ((0, -1), (-1, 0), (1, 0), (0, 1))
AROUND = tuple((dx, ds) for ds in (-1, 0, 1) for dx in (-1, 0, 1))


class Mini(NamedTuple):
    space: str
    rect: tuple
    terrain: str
    corner: tuple
    drawn: object


class Way(NamedTuple):
    distance: np.ndarray
    offset: np.ndarray
    half: np.ndarray
    cells: np.ndarray


def tile_name(key):
    return "%d_%d" % key


def key_of(name):
    x, s = name.split("_")
    return int(x), int(s)


def corner_of(key):
    return TILE_POINTS * key[0] - APRON_POINTS, TILE_POINTS * key[1] - APRON_POINTS


def strips(key):
    inner = lpf.APRON, lpf.SIDE - lpf.APRON
    along = {-1: slice(inner[0], inner[0] + BAND), 0: slice(*inner), 1: slice(inner[1] - BAND, inner[1])}
    return {(key, (key[0] + dx, key[1] + ds)): (along[ds], along[dx]) for dx, ds in SIDES}


def weights_of(ids, shares):
    return {layer: int(part.sum()) for layer, part in zip(ids, shares.reshape(len(ids), -1).astype(np.int64), strict=True) if part.any()}


def line_shares(key, pictures):
    found = {}
    for line, at in strips(key).items():
        held = {}
        for ids, shares in pictures:
            for layer, weight in weights_of(ids, shares[(slice(None),) + at]).items():
                held[layer] = max(held.get(layer, 0), weight)
        size = np.empty((lpf.SIDE, lpf.SIDE), bool)[at].size
        found[line] = {layer for layer, weight in held.items() if weight > FORCED_SHARE * 255 * size}
    return found


def pictures_of(key, drawn, minis):
    out = [(drawn.ids, drawn.shares)]
    for mini in minis:
        place = meeting(key, mini.corner, mini_size(mini))
        if place is not None:
            tile, box = place
            laid = np.zeros((len(mini.drawn.ids), lpf.SIDE, lpf.SIDE), np.uint8)
            laid[(slice(None),) + fine(tile)] = mini.drawn.shares[(slice(None),) + fine(box)]
            out.append((mini.drawn.ids, laid))
    return out


def summary(key, drawn, minis=()):
    pictures = pictures_of(key, drawn, minis)
    weights = {}
    for ids, shares in pictures:
        for layer, weight in weights_of(ids, shares).items():
            weights[layer] = weights.get(layer, 0) + weight
    return weights, line_shares(key, pictures)


def palettes(summaries, share_layers=lpf.SHARE_LAYERS):
    at_line = {}
    for _weights, lines in summaries.values():
        for (here, there), layers in lines.items():
            at_line.setdefault(tuple(sorted((here, there))), set()).update(layers)
    forced = {key: set() for key in summaries}
    for line, layers in at_line.items():
        for key in line:
            if key in forced:
                forced[key] |= layers
    out = {}
    for key, (weights, _lines) in summaries.items():
        if len(forced[key]) > 4 * share_layers:
            raise ValueError("land place: the tile %s has %d materials at its lines, more than %d: %s" % (key, len(forced[key]), 4 * share_layers, sorted(forced[key])))
        rest = sorted((layer for layer in weights if layer not in forced[key]), key=lambda layer: (-weights[layer], layer))
        out[key] = sorted([*forced[key], *rest[:4 * share_layers - len(forced[key])]])
    return out


def left_out(summaries, share_layers):
    held = palettes(summaries, share_layers)
    whole = sum(sum(weights.values()) for weights, _ in summaries.values())
    lost = sum(weight for key, (weights, _) in summaries.items() for layer, weight in weights.items() if layer not in held[key])
    return lost / whole if whole else 0.0


def shown_layers(key, around):
    own = around[key]
    out = np.zeros((len(own), lpf.SIDE, lpf.SIDE), bool)
    wide = 2 * lpf.APRON
    along = {-1: slice(0, wide), 0: slice(0, lpf.SIDE), 1: slice(lpf.SIDE - wide, lpf.SIDE)}
    out[:] = True
    for dx, ds in AROUND:
        there = around.get((key[0] + dx, key[1] + ds))
        if there is not None:
            for n, layer in enumerate(own):
                if layer not in there:
                    out[n, along[ds], along[dx]] = False
    return out


def share_layers(ids, shares, palette, shown, share_layers=lpf.SHARE_LAYERS):
    shape = shares.shape[1:]
    exact = np.zeros((4 * share_layers,) + shape)
    for n, layer in enumerate(palette):
        if layer in ids:
            exact[n] = np.where(shown[n], shares[ids.index(layer)], 0)
    total = shares.sum(0, dtype=np.int64)
    held = exact.sum(0)
    exact *= np.where(held > 0, total / np.maximum(held, 1), 0.0)
    low = np.floor(exact + 1e-9)
    left = np.where(held > 0, total - low.sum(0), 0).astype(np.int64)
    order = np.argsort(-(exact - low), axis=0, kind="stable")
    rank = np.empty_like(order)
    np.put_along_axis(rank, order, np.broadcast_to(np.arange(len(exact)).reshape(-1, 1, 1), order.shape).copy(), axis=0)
    whole = (low + (rank < left)).astype(np.uint8)
    return whole.reshape((share_layers, 4) + shape).transpose(0, 2, 3, 1)


def meeting(key, corner, size):
    left, top = corner_of(key)
    x0, y0 = max(corner[0] - left, 0), max(corner[1] - top, 0)
    x1, y1 = min(corner[0] + size[0] - left, lpf.POINTS), min(corner[1] + size[1] - top, lpf.POINTS)
    if x1 <= x0 or y1 <= y0:
        return None
    dx, dy = left - corner[0], top - corner[1]
    return (slice(y0, y1), slice(x0, x1)), (slice(y0 + dy, y1 + dy), slice(x0 + dx, x1 + dx))


def fine(at):
    return tuple(slice(2 * part.start, 2 * part.stop) for part in at)


def mini_size(mini):
    high, wide = mini.drawn.marks.shape[:2]
    return wide, high


def bend(offset, width, along):
    t = np.clip(along / max(CELL / 2 - width / 2, CELL / 4), 0.0, 1.0)
    return offset * t * t * (3.0 - 2.0 * t)


def arms(widths, offsets):
    along = np.linspace(0.0, CELL / 2, ARM_POINTS)
    for side in range(4):
        width = widths[side] / 16.0
        if width <= 0:
            continue
        across = bend((offsets[side] - OFFSET_ZERO) / 16.0, width, along)
        toward = along if side in (EAST, SOUTH) else -along
        yield width / 2, (toward, across) if side in (WEST, EAST) else (across, toward)


def home_paths(roads, offsets, owned, west, north, key):
    left, top = corner_of(key)
    east = 2 * (left + np.arange(lpf.POINTS)) + 1
    south = 2 * (top + np.arange(lpf.POINTS)) + 1
    columns, rows = (east + CELL // 2) // CELL - west, (south + CELL // 2) // CELL + north
    way = Way(np.full((lpf.POINTS, lpf.POINTS), np.inf), np.zeros((lpf.POINTS, lpf.POINTS, 2)), np.zeros((lpf.POINTS, lpf.POINTS)),
              np.zeros((lpf.POINTS, lpf.POINTS), bool))
    high, wide = owned.shape
    for row in np.unique(rows[(rows >= 0) & (rows < high)]):
        for column in np.unique(columns[(columns >= 0) & (columns < wide)]):
            if owned[row, column] or not roads[row, column].any():
                continue
            at = np.ix_(np.flatnonzero(rows == row), np.flatnonzero(columns == column))
            px, py = np.meshgrid(east[at[1][0]] - CELL * (column + west), south[at[0][:, 0]] - CELL * (row - north))
            way.cells[at] = True
            for half, (line_x, line_y) in arms(roads[row, column].astype(np.float64), offsets[row, column].astype(np.float64)):
                dx, dy = line_x - px[..., None], line_y - py[..., None]
                away = np.hypot(dx, dy)
                near = away.argmin(-1)[..., None]
                distance = np.take_along_axis(away, near, -1)[..., 0] / half
                take = distance < way.distance[at]
                way.distance[at] = np.where(take, distance, way.distance[at])
                way.half[at] = np.where(take, half, way.half[at])
                step = np.concatenate([np.take_along_axis(dx, near, -1), np.take_along_axis(dy, near, -1)], -1)
                way.offset[at] = np.where(take[..., None], step, way.offset[at])
    return way


def byte(values):
    return np.clip(np.round(values), 0, 255).astype(np.uint8)


def way_quadrants(paint, ways, own, home):
    way_a = np.concatenate([own[..., None], paint[..., 1:]], -1).astype(np.uint8)
    way_b = ways.copy()
    distance = byte(np.minimum(home.distance / PATH_FAR, 1.0) * 255.0)
    take = home.cells & (distance < way_a[..., 1])
    way_a[take, 1] = distance[take]
    way_a[take, 2] = byte(PATH_KIND * 255.0)
    way_b[take, :2] = byte(OFFSET_ZERO + home.offset[take] * OFFSET_STEP)
    way_b[take, 2] = byte(home.half[take] * HALF_STEP)
    way_b[take, 3] = 255
    return way_a, way_b, take


def tone_layers(drawn, way_a, way_b):
    broad = np.zeros((lpf.SIDE, lpf.SIDE, 4), np.uint8)
    n = lpf.POINTS
    if drawn.tone_texel == 2:
        broad[:n, :n] = drawn.tone
    broad[:n, n:], broad[n:, :n] = way_a, way_b
    broad[n:, n:, :3] = drawn.marks[..., :3]
    return [broad] if drawn.tone_texel == 2 else [broad, drawn.tone]


def cropped(rank):
    rows, columns = np.nonzero(rank)
    if not len(rows):
        return None
    return slice(int(rows.min()), int(rows.max()) + 1), slice(int(columns.min()), int(columns.max()) + 1)


def rect_of(at):
    return at[1].start, at[0].start, at[1].stop - at[1].start, at[0].stop - at[0].start


def pair_patches(key, pairs, own, taken):
    out = []
    for pair, corner, points, rank in pairs:
        place = meeting(key, corner, rank.shape[::-1])
        if place is None:
            continue
        tile, box = place
        whole = np.zeros((lpf.POINTS, lpf.POINTS), np.uint8)
        whole[tile] = np.where(taken[tile], 0, rank[box])
        at = cropped(whole)
        if at is None:
            continue
        held = np.zeros((lpf.POINTS, lpf.POINTS, 8), np.uint8)
        held[tile] = points[box]
        way_a = np.concatenate([own[..., None], held[..., 1:4]], -1)
        out.append(lpf.patch_of(lpf.PAIR, pair, rect_of(at), whole[at], way_a[at], held[..., 4:][at]))
    return out


def differs(a, b):
    apart = (a != b).any(-1)
    if apart.shape[0] == lpf.POINTS:
        return apart
    return apart.reshape(lpf.POINTS, 2, lpf.POINTS, 2).any((1, 3))


def strengths(minis, places, share_at, key):
    left, top = corner_of(key)
    x, south = np.meshgrid((2 * (left + np.arange(lpf.POINTS)) + 1) / CELL, (2 * (top + np.arange(lpf.POINTS)) + 1) / CELL)
    shares = [np.full(x.shape, np.inf) for _ in minis]
    for n, place in enumerate(places):
        shares[n][place[0]] = share_at(minis[n].rect, x, -south)[place[0]]
    out = []
    for n, share in enumerate(shares):
        weaker = [np.isfinite(other) & ((other > share) | ((other == share) & (k > n))) for k, other in enumerate(shares) if k != n]
        out.append(1 + np.sum(weaker, axis=0, dtype=np.int64) if weaker else np.ones(x.shape, np.int64))
    return out


def mini_patches(key, minis, base, palette, shown, share_at, layers=lpf.SHARE_LAYERS):
    met = [(mini, place) for mini in minis if (place := meeting(key, mini.corner, mini_size(mini))) is not None]
    laid = [laid_mini(key, mini.drawn, place, base, palette, shown, layers) for mini, place in met]
    ranks = strengths([mini for mini, _ in met], [place for _, place in met], share_at, key)
    out = []
    for n, ((mini, (tile, _box)), (picture, changed)) in enumerate(zip(met, laid, strict=True)):
        says = changed.copy()
        for k, (_picture, other) in enumerate(laid):
            says[tile] |= (other & (ranks[k] < ranks[n]))[tile]
        whole = np.where(says, ranks[n], 0)
        at = cropped(whole)
        if at is None:
            continue
        marks = np.concatenate([picture.marks[..., :3], np.zeros(picture.marks.shape[:2] + (1,), np.uint8)], -1)
        out.append(lpf.patch_of(lpf.MINIATURE, mini.space, rect_of(at), whole[at], *(picture.shares[k][fine(at)] for k in range(layers)),
                                picture.facts[fine(at)], picture.tone[at if picture.tone_texel == 2 else fine(at)], marks[at]))
    return out


def laid_mini(key, drawn, place, base, palette, shown, layers):
    tile, box = place
    if drawn.tone_texel != base.tone_texel:
        raise ValueError("land place: a miniature is drawn at %d units a texel, its tile %s at %d" % (drawn.tone_texel, key, base.tone_texel))
    texels = fine(tile)
    shares, facts, tone, marks = base.shares.copy(), base.facts.copy(), base.tone.copy(), base.marks.copy()
    shares[(slice(None),) + texels] = share_layers(drawn.ids, drawn.shares[(slice(None),) + fine(box)], palette, shown[(slice(None),) + texels], layers)
    facts[texels] = drawn.facts[fine(box)]
    tone_at, tone_from = (tile, box) if drawn.tone_texel == 2 else (texels, fine(box))
    tone[tone_at] = drawn.tone[tone_from]
    marks[tile] = drawn.marks[box]
    changed = differs(facts, base.facts) | differs(tone, base.tone) | differs(marks[..., :3], base.marks[..., :3])
    for n in range(layers):
        changed |= differs(shares[n], base.shares[n])
    return Base(shares, facts, tone, marks, drawn.tone_texel), changed


class Base(NamedTuple):
    shares: np.ndarray
    facts: np.ndarray
    tone: np.ndarray
    marks: np.ndarray
    tone_texel: int


def built(key, drawn, around, paint, ways, home, pairs, minis, share_at, layers=lpf.SHARE_LAYERS):
    palette, shown = around[key], shown_layers(key, around)
    shares = share_layers(drawn.ids, drawn.shares, palette, shown, layers)
    own = drawn.marks[..., 3]
    way_a, way_b, taken = way_quadrants(paint, ways, own, home)
    base = Base(shares, drawn.facts, drawn.tone, drawn.marks, drawn.tone_texel)
    patches = pair_patches(key, pairs, own, taken) + mini_patches(key, minis, base, palette, shown, share_at, layers)
    pictures = np.stack([*shares, drawn.facts, *tone_layers(drawn, way_a, way_b)])
    return lpf.tile_of(lpf.Shape(layers, drawn.tone_texel), key[0], key[1], palette, pictures, patches)


def pack_tile(shape, tile):
    head = {"crc": tile.crc, "length": len(tile.frame), "palette": list(tile.palette), "shape": list(shape),
            "patches": [[patch.kind, secret_walks.name_of(patch.subject) if patch.kind == lpf.PAIR else patch.subject, list(patch.rect), len(patch.frame), patch.raw]
                        for patch in tile.patches]}
    return json.dumps(head, sort_keys=True, separators=(",", ":"), ensure_ascii=False).encode() + b"\n" + b"".join([tile.frame, *(patch.frame for patch in tile.patches)])


def unpack_tile(name, data):
    said, _, frames = data.partition(b"\n")
    head = json.loads(said)
    x, s = key_of(name)
    at, patches = head["length"], []
    for kind, subject, rect, length, raw in head["patches"]:
        patches.append(lpf.Patch(kind, tuple(subject.split("/")) if kind == lpf.PAIR else subject, tuple(rect), frames[at:at + length], raw))
        at += length
    return lpf.Shape(*head["shape"]), lpf.Tile(x, s, tuple(head["palette"]), head["crc"], frames[:head["length"]], tuple(patches))


class Points:
    def __init__(self, box, area, paint, ways):
        self.left, self.top = CELL // 2 * box["west"] - 4 + area[2], -(CELL // 2) * box["north"] - 4 + area[0]
        self.area, self.paint, self.ways = area, paint, ways

    def corner(self, window):
        return self.left + window[2] - self.area[2], self.top + window[0] - self.area[0]

    def cut(self, key):
        paint, ways = np.zeros((lpf.POINTS, lpf.POINTS, 4), np.uint8), np.zeros((lpf.POINTS, lpf.POINTS, 4), np.uint8)
        paint[..., 1] = 255
        ways[..., :2] = 255
        place = meeting(key, (self.left, self.top), self.paint.shape[1::-1])
        if place is not None:
            paint[place[0]], ways[place[0]] = self.paint[place[1]], self.ways[place[1]]
        return paint, ways


def points_of(reader, box):
    held = {}
    for name, data in reader.all_bytes(PAINTED).items():
        window = tuple(int(n) for n in name.split("_"))
        high, wide = window[1] - window[0], window[3] - window[2]
        size = high * wide * 4
        raw = zlib.decompress(data)
        held[window] = [np.frombuffer(raw, np.uint8, size, at).reshape(high, wide, 4) for at in (0, size)]
    if not held:
        raise RuntimeError("land place: no %s piece in the store: step 7p runs first" % PAINTED)
    j0, _, i0, _ = (min(axis) for axis in zip(*held, strict=True))
    _, j1, _, i1 = (max(axis) for axis in zip(*held, strict=True))
    paint, ways = np.zeros((j1 - j0, i1 - i0, 4), np.uint8), np.zeros((j1 - j0, i1 - i0, 4), np.uint8)
    paint[..., 1], ways[..., :2] = 255, 255
    for (y0, y1, x0, x1), (block, way_block) in held.items():
        at = slice(y0 - j0, y1 - j0), slice(x0 - i0, x1 - i0)
        paint[at], ways[at] = block, way_block
    return Points(box, (j0, j1, i0, i1), paint, ways)


class Homes(NamedTuple):
    roads: np.ndarray
    offsets: np.ndarray
    owned: np.ndarray
    west: int
    north: int

    def at(self, key):
        return home_paths(self.roads, self.offsets, self.owned, self.west, self.north, key)


def owned_of(reader, box):
    from bake.land_inputs import land_inputs
    whole = land_inputs.Box(box["west"], box["north"], box["width"], box["height"])
    out = np.zeros((whole.deep, whole.wide), bool)
    pieces = reader.all_bytes("%s.tile" % land_inputs.STEP)
    for tile in land_inputs.tiles_of(whole):
        part = land_inputs.tile_box(whole, tile)
        raw = zlib.decompress(pieces[land_inputs.tile_name(tile)])
        cells = part.deep * part.wide
        said = SimpleNamespace(box=whole, said=len(raw) > 2 * cells)
        land_inputs.cut(out, whole, part)[...] = land_inputs.unpack(said, tile, raw)["owned"] > 127
    return out


def homes_of(store):
    from bake.far import far_rasters
    box, raw = far_rasters.read(store)
    shape = (int(box["height"]), int(box["width"]), far_rasters.DEPTH)
    fields = (np.frombuffer(raw[name], np.uint8).reshape(shape) for name in ("roads", "offsets"))
    return Homes(*fields, owned_of(store.reader(), box), int(box["west"]), int(box["north"]))


def minis_of(reader, layout, land_drawn, land_shown):
    out = []
    drawn, boxes = reader.all_bytes(MINI), reader.all(MINI_BOX)
    for held in sorted(land_shown.footprints(layout), key=lambda held: held.space):
        if held.space in drawn:
            out.append(Mini(held.space, tuple(float(v) for v in held.rect), held.terrain, tuple(int(v) for v in boxes[held.space]["corner"]),
                            land_drawn.unpack(drawn[held.space])))
    return out


def words_of(tiles, exits, minis):
    laid = {patch.subject for tile in tiles for patch in tile.patches}
    pairs = sorted((subject for subject in laid if isinstance(subject, tuple)), key=lambda pair: (int(pair[0]), int(pair[1])))
    return {"pairs": [{"a": a, "b": b, "exits": [list(row) for row in exits[(a, b)]]} for a, b in pairs],
            "miniatures": [{"space": mini.space, "rect": [round(v * 64) / 64 for v in mini.rect], "terrain": mini.terrain} for mini in minis if mini.space in laid]}


def tile_inputs(key, digests, around, points, homes, pairs, minis):
    paint, ways = points.cut(key)
    home = homes.at(key)
    met = [(pair, digests[pair], corner) for pair, corner, _, rank in pairs if meeting(key, corner, rank.shape[::-1])]
    laid = [(mini.space, digests[mini.space], mini.corner, mini.rect) for mini in minis if meeting(key, mini.corner, mini_size(mini))]
    return {"drawn": digests[key], "materials": digest_of({tile_name(k): v for k, v in around.items()}), "paint": digest_of((paint, ways)),
            "home": digest_of(tuple(home)) if home.cells.any() else "", "pairs": digest_of(met), "miniatures": digest_of(laid)}


def neighbours(held, key):
    return {at: held[at] for dx, ds in AROUND if (at := (key[0] + dx, key[1] + ds)) in held}


def step(store, land_drawn, land_shown, layout, say=print):
    started = time.monotonic()
    reader = store.reader()
    pieces = {key_of(name): data for name, data in reader.all_bytes(DRAWN).items()}
    if not pieces:
        raise RuntimeError("land place: no %s piece in the store: step 8f runs first" % DRAWN)
    keys = sorted(pieces, key=lambda key: (key[1], key[0]))
    homes = homes_of(store)
    points = points_of(reader, {"west": homes.west, "north": homes.north})
    minis = minis_of(reader, layout, land_drawn, land_shown)
    walks = secret_walks.read(reader)
    exits = {pair: said for pair, (_patch, said) in walks.items()}
    pairs = [(pair, points.corner(patch.window), patch.points, patch.rank) for pair, (patch, _said) in walks.items()]
    digests = {key: hashlib.sha256(data).hexdigest() for key, data in pieces.items()}
    digests.update({pair: digest_of((patch.points, patch.rank)) for pair, (patch, _said) in walks.items()})
    digests.update({mini.space: hashlib.sha256(reader.get_bytes(MINI, mini.space)).hexdigest() for mini in minis})
    summaries = piece_runner.compute(STEP, keys, lambda key: summary(key, land_drawn.unpack(pieces[key]), minis))
    held = palettes(summaries)
    say("  land place: %d tiles, %d secret pairs, %d miniatures; the weight left out with 2 share layers %s, with 3 %.3f %%" % (
        len(keys), len(pairs), len(minis), said_left(summaries, 2), 100.0 * left_out(summaries, 3)))
    record = tile_pieces.TileRecords(STEP, store=store)
    try:
        names = {key: tile_name(key) for key in keys}
        tile_in = piece_runner.compute(STEP, keys, lambda key: tile_inputs(key, digests, neighbours(held, key), points, homes, pairs, minis))
        dirty = record.plan([names[key] for key in keys], ctx={"shares": lpf.SHARE_LAYERS, "tone": lpf.TONE_TEXEL}, tile_in={names[key]: tile_in[key] for key in keys})
        todo = [key for key in keys if names[key] in dirty]

        def solve(key):
            tile = built(key, land_drawn.unpack(pieces[key]), neighbours(held, key), *points.cut(key), homes.at(key), pairs, minis, land_shown.miniature_share)
            return pack_tile(lpf.Shape(lpf.SHARE_LAYERS, lpf.TONE_TEXEL), tile)

        def take(key, data):
            record.keep(names[key], data)
        piece_runner.as_done(solve, todo, pool_size.workers_for(STEP, len(todo)), take, STEP)
        say("  land place (pieces): %s" % tile_pieces.summary(record, {names[key] for key in todo}, [key for key in keys if names[key] not in dirty]))
        record.finish({names[key]: None for key in keys})
    finally:
        record.close()
    say("  land place: the tiles in %.1f s" % (time.monotonic() - started))
    return exits, minis


def said_left(summaries, layers):
    try:
        return "%.3f %%" % (100.0 * left_out(summaries, layers))
    except ValueError:
        return "not to be told, too many materials at a line"


def file_sha(path):
    with open(path, "rb") as handle:
        return hashlib.file_digest(handle, "sha256").hexdigest()


def export(store, out_dir, exits, minis, say=print):
    from bake.shared import manifest
    path = os.path.join(out_dir, lpf.NAME)
    with store.tx() as tx:
        held = [unpack_tile(name, data) for name, data in sorted(tx.all_bytes("%s.tile" % STEP).items())]
        shapes = {shape for shape, _tile in held}
        if len(shapes) != 1:
            raise RuntimeError("land place: the tiles are of the shapes %s" % sorted(shapes))
        tiles = [tile for _shape, tile in held]
        words = words_of(tiles, exits, minis)
        said = {"code": manifest.code_key("bake.far.land_place_file"), "words": digest_of(words),
                "tiles": digest_of([(tile.x, tile.s, tile.crc, tile.palette, [(patch.subject, patch.rect, zlib.crc32(patch.frame)) for patch in tile.patches]) for tile in tiles])}
        kept = tx.get(EXPORT, lpf.NAME)
        if kept and os.path.isfile(path) and kept == {**said, "file": file_sha(path)}:
            say("land place: %s is the tiles' file already" % path)
            return False
        data = lpf.pack_file(shapes.pop(), tiles, words)
        with open(path, "wb") as handle:
            handle.write(data)
        tx.put(EXPORT, lpf.NAME, {**said, "file": hashlib.sha256(data).hexdigest()}, EXPORTER)
    say("land place: %d tiles, %d patches of %d secret pairs and %d miniatures, %.1f MB -> %s" % (
        len(tiles), sum(len(tile.patches) for tile in tiles), len(words["pairs"]), len(words["miniatures"]), len(data) / 1e6, path))
    return True


def run(store, out_dir, say=print):
    from bake.far import land_drawn, land_shown
    from bake.layout import baked_layout
    layout = baked_layout.plain(baked_layout.read(store.reader(), fields=("frames", "space_grounds"))["layout"])
    exits, minis = step(store, land_drawn, land_shown, layout, say)
    return export(store, out_dir, exits, minis, say)


def main(argv=None):
    parser = argparse.ArgumentParser(prog="python3 -m bake.far.land_place", description="land_place.bin, the near land as place pictures (8n).")
    parser.add_argument("world")
    parser.add_argument("--store", default=None)
    args = parser.parse_args(argv)
    store = Store(args.store or store_path())
    try:
        run(store, args.world)
    finally:
        store.close()
    return 0


if __name__ == "__main__":
    sys.exit(main())
