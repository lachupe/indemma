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
from PIL import features

from bake.far import land_drawn, land_found, land_shown
from bake.far import land_place_file as lpf
from bake.paint import secret_walks
from bake.planes import mouth_patch
from bake.shared import code_ran, cover_codecs, piece_runner, pool_size, tile_pieces
from bake.shared.common import PROJECT
from bake.shared.grid import CELL_UNITS
from bake.shared.store import Store, store_path
from bake.shared.tile_pieces import digest_of

STEP = "land_place"
DRAWN = "%s.tile" % land_drawn.STEP
CELL = int(CELL_UNITS)
TILE_POINTS = lpf.TILE_UNITS // 2
BAND = 8
PATH_KIND = 0.65
LOOKS = "data/render/land_tiles.json"
MOST_GAIN = 2.0
PATH_FAR = 4.0
OFFSET_STEP = 16.0
OFFSET_ZERO = 128.0
HALF_STEP = 32.0
ARM_POINTS = 65
WEST, NORTH, EAST, SOUTH = range(4)
SIDES = ((0, -1), (-1, 0), (1, 0), (0, 1))
AROUND = tuple((dx, ds) for ds in (-1, 0, 1) for dx in (-1, 0, 1))


def tile_name(key):
    return "%d_%d" % key


def key_of(name):
    x, s = name.split("_")
    return int(x), int(s)


corner_of = lpf.corner_of


def drawn_pieces(reader):
    plain, found = {}, {}
    for name, data in reader.all_bytes(DRAWN).items():
        hidden = name.startswith(land_found.PREFIX)
        (found if hidden else plain)[key_of(name.removeprefix(land_found.PREFIX))] = data
    return plain, found


def drawn_piece(name, data):
    drawn = land_drawn.unpack(data)
    if drawn.sheer is None:
        raise ValueError("land place: %s is drawn without its sheer ground" % name)
    return drawn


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
    high, wide = mini.drawn.marks_a.shape[:2]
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


def watery_cells(grounds):
    kind = (grounds[..., 3].astype(np.int64) + ROOM_KIND_STEP // 2) // ROOM_KIND_STEP - 1
    return (grounds[..., 3] >= 13) & np.isin(kind, WATERY)


def blank_points(watery, west, north, key):
    left, top = corner_of(key)
    east = 2 * (left + np.arange(lpf.POINTS)) + 1
    south = 2 * (top + np.arange(lpf.POINTS)) + 1
    columns, rows = (east + CELL // 2) // CELL - west, (south + CELL // 2) // CELL + north
    high, wide = watery.shape
    inside = np.ix_((rows >= 0) & (rows < high), (columns >= 0) & (columns < wide))
    out = np.zeros((lpf.POINTS, lpf.POINTS), bool)
    out[inside] = watery[np.ix_(np.clip(rows, 0, high - 1), np.clip(columns, 0, wide - 1))][inside]
    return out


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


def cropped(rank):
    rows, columns = np.nonzero(rank)
    if not len(rows):
        return None
    return slice(int(rows.min()), int(rows.max()) + 1), slice(int(columns.min()), int(columns.max()) + 1)


def span_of_points(at):
    return at[1].start, at[0].start, at[1].stop - at[1].start, at[0].stop - at[0].start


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


FLOWER_KINDS = ("wildflowers", "named_bloom", "clover", "roses")
GROUNDS, SPOTS = "grounds", "spots"
MARKED = 115
STONY_WIDER = 0.2
WIDTH_ONE = 127.5
ROOM_SAME = 2
CLIFF_SPREAD = 6
CLIFF_FLAT = 128
ROOM_KIND_STEP = 28
WATERY = (4, 5, 6)
OWNER_AT = 10**6
OWNER_STEP = 10**7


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


def accent_look(kind):
    row = cover_codecs.ACCENT_ROWS[kind]
    family = 1 if row["layer"] >= 0 else 0 if row["name"] in FLOWER_KINDS else 2
    return family, tuple(float(v) for v in row["tint"])


def fields_of(drawn, what):
    if what == GROUNDS:
        return drawn.ids, drawn.shares
    kinds = sorted(drawn.spots)
    return kinds, (np.stack([drawn.spots[kind] for kind in kinds]) if kinds else np.zeros((0, *drawn.told.shape[:2]), np.uint8))


def size_of(what):
    return lpf.SIDE if what == GROUNDS else lpf.POINTS


def placed(at, what):
    return fine(at) if what == GROUNDS else at


def strips(key, size):
    apron, band = lpf.APRON * size // lpf.SIDE, BAND * size // lpf.SIDE
    inner = apron, size - apron
    along = {-1: slice(inner[0], inner[0] + band), 0: slice(*inner), 1: slice(inner[1] - band, inner[1])}
    return {(key, (key[0] + dx, key[1] + ds)): (along[ds], along[dx]) for dx, ds in SIDES}


def weights_of(ids, shares):
    whole = (shares.astype(np.int64) ** 2).sum((1, 2)) / 255.0
    return {layer: float(part) for layer, part in zip(ids, whole, strict=True) if part > 0}


def line_shares(key, pictures, size):
    found = {}
    for line, at in strips(key, size).items():
        held = found[line] = {}
        for ids, shares in pictures:
            for layer, weight in weights_of(ids, shares[(slice(None),) + at]).items():
                held[layer] = max(held.get(layer, 0.0), weight)
    return found


def pictures_of(key, drawn, minis, what):
    size = size_of(what)
    ids, shares = fields_of(drawn, what)
    out = [(ids, shares)]
    for mini in minis:
        place = meeting(key, mini.corner, mini_size(mini))
        if place is not None:
            tile, box = place
            mini_ids, mini_shares = fields_of(mini.drawn, what)
            laid = np.zeros((len(mini_ids), size, size), np.uint8)
            laid[(slice(None),) + placed(tile, what)] = mini_shares[(slice(None),) + placed(box, what)]
            out.append((mini_ids, laid))
    return out


def summary(key, drawn, minis=(), what=GROUNDS, found=None):
    pictures = pictures_of(key, drawn, minis, what)
    if found is not None:
        pictures.append(fields_of(found, what))
    weights = {}
    for ids, shares in pictures:
        for layer, weight in weights_of(ids, shares).items():
            weights[layer] = weights.get(layer, 0) + weight
    return weights, line_shares(key, pictures, size_of(what))


def palettes(summaries, limit=lpf.PALETTE):
    lost = {key: dict(weights) for key, (weights, _lines) in summaries.items()}
    for _weights, lines in summaries.values():
        for (_here, there), layers in lines.items():
            if there in lost:
                for layer, weight in layers.items():
                    lost[there][layer] = lost[there].get(layer, 0.0) + weight
    return {key: sorted(sorted(layers, key=lambda layer: (-layers[layer], layer))[:limit]) for key, layers in lost.items()}


def left_out(summaries, limit=lpf.PALETTE, ways=()):
    held = palettes(summaries, limit)
    whole = sum(sum(weights.values()) for weights, _ in summaries.values())
    kept = {key: set(layers).union(*(crop for crop in ways if not set(crop).isdisjoint(layers))) for key, layers in held.items()}
    lost = sum(weight for key, (weights, _) in summaries.items() for layer, weight in weights.items() if layer not in kept[key])
    return lost / whole if whole else 0.0


def fields_without_rows(summaries, held):
    return sum(1 for key, (weights, _) in summaries.items() for ways in land_drawn.CROP_IDS
               if len(set(ways)) > 1 and not set(ways).isdisjoint(weights) and set(ways).isdisjoint(held[key]))


def shown_layers(key, around, size=lpf.SIDE):
    own = around[key]
    out = np.ones((len(own), size, size), bool)
    wide = 2 * lpf.APRON * size // lpf.SIDE
    along = {-1: slice(0, wide), 0: slice(0, size), 1: slice(size - wide, size)}
    for dx, ds in AROUND:
        there = around.get((key[0] + dx, key[1] + ds))
        if there is not None:
            for n, layer in enumerate(own):
                if layer not in there:
                    out[n, along[ds], along[dx]] = False
    return out


def keep_the_crop(exact, ids, shares, palette, shown, ways):
    held = [n for n, layer in enumerate(palette) if layer in ways]
    if not held:
        return
    dropped = np.zeros(shares.shape[1:])
    for layer in set(ways).intersection(ids):
        here = shown[palette.index(layer)] if layer in palette else False
        dropped += np.where(here, 0, shares[ids.index(layer)])
    takes = np.argmax([np.where(shown[n], 1 + exact[n], 0) for n in held], axis=0)
    for at, n in enumerate(held):
        exact[n] += np.where((takes == at) & shown[n], dropped, 0)


@code_ran.memo()
def ground_looks():
    with open(os.path.join(PROJECT, LOOKS), encoding="utf-8") as handle:
        return tuple((0, tuple(float(v) for v in mean[:3])) for mean in json.load(handle)["means"])


def ground_look(kind):
    return ground_looks()[kind]


def stand_in(exact, ids, shares, palette, shown, rest, look):
    dropped = {}
    for n, layer in enumerate(ids):
        here = shown[palette.index(layer)] if layer in palette else False
        for ways in land_drawn.CROP_IDS:
            if layer in ways:
                for way in set(ways).intersection(palette):
                    here = here | shown[palette.index(way)]
        part = np.where(here, 0, shares[n])
        if part.any():
            dropped[layer] = part
    whole = sum(dropped.values(), np.zeros(shares.shape[1:]))
    for layer, part in dropped.items():
        left = rest * part / np.maximum(whole, 1)
        for other in nearest(layer, palette, look):
            take = shown[palette.index(other)] & (left > 0)
            exact[palette.index(other)] += np.where(take, left, 0)
            left = np.where(take, 0, left)


def share_layers(ids, shares, palette, shown, share_layers=lpf.SHARE_LAYERS, look=ground_look):
    shape = shares.shape[1:]
    exact = np.zeros((4 * share_layers,) + shape)
    for n, layer in enumerate(palette):
        if layer in ids:
            exact[n] = np.where(shown[n], shares[ids.index(layer)], 0)
    for ways in land_drawn.CROP_IDS:
        keep_the_crop(exact, ids, shares, palette, shown, ways)
    total = shares.sum(0, dtype=np.int64)
    held = exact.sum(0)
    gain = np.where(held > 0, np.minimum(total / np.maximum(held, 1), MOST_GAIN), 0.0)
    exact *= gain
    rest = total - gain * held
    if (rest > 1e-9).any():
        stand_in(exact, ids, shares, palette, shown, np.maximum(rest, 0), look)
    low = np.floor(exact + 1e-9)
    left = np.where(exact.sum(0) > 0, total - low.sum(0), 0).astype(np.int64)
    order = np.argsort(-(exact - low), axis=0, kind="stable")
    rank = np.empty_like(order)
    np.put_along_axis(rank, order, np.broadcast_to(np.arange(len(exact)).reshape(-1, 1, 1), order.shape).copy(), axis=0)
    whole = (low + (rank < left)).astype(np.uint8)
    return whole.reshape((share_layers, 4) + shape).transpose(0, 2, 3, 1)


def nearest(kind, palette, look):
    family, colour = look(kind)

    def apart(other):
        there, tint = look(other)
        return (there != family, float(np.sum((np.array(tint) - np.array(colour)) ** 2)), other)
    return sorted(palette, key=apart)


def spot_layer(spots, palette, shown, told, look=accent_look):
    shape = told.shape[:2]
    out = np.zeros((*shape, 4 * lpf.SHARE_LAYERS + 4), np.int64)
    held = {kind: n for n, kind in enumerate(palette)}
    for kind in sorted(spots):
        rest = spots[kind].astype(np.int64)
        if kind in held:
            out[..., held[kind]] += np.where(shown[held[kind]], rest, 0)
            rest = np.where(shown[held[kind]], 0, rest)
        order = [other for other in nearest(kind, palette, look) if other != kind]
        for other in order:
            take = (rest > 0) & shown[held[other]]
            out[..., held[other]] += np.where(take, rest, 0)
            rest = np.where(take, 0, rest)
        if order and rest.any():
            out[..., held[order[0]]] += rest
    out[..., 4 * lpf.SHARE_LAYERS:] = told
    return np.clip(out, 0, 255).astype(np.uint8).reshape(*shape, 4, 4)


def byte(values):
    return np.clip(np.floor(np.asarray(values, np.float64) + 0.5), 0, 255).astype(np.uint8)


def width_byte(paint_r, kind, stony):
    wide = byte(WIDTH_ONE * (1.0 + STONY_WIDER * np.asarray(stony, np.float64) / 255.0))
    plain = byte(np.asarray(paint_r, np.float64) / 255.0 * WIDTH_ONE)
    return np.where(np.asarray(kind) >= MARKED, wide, plain)


def way_quadrants(paint, ways, stony, home, blank):
    way_a = paint.copy()
    way_a[..., 0] = width_byte(paint[..., 0], paint[..., 2], stony)
    way_b = ways.copy()
    way_a[blank], way_b[blank] = 0, 0
    distance = byte(np.minimum(home.distance / PATH_FAR, 1.0) * 255.0)
    take = home.cells & ~blank & (distance < way_a[..., 1])
    way_a[take, 0] = width_byte(0, byte(PATH_KIND * 255.0), stony)[take]
    way_a[take, 1] = distance[take]
    way_a[take, 2] = byte(PATH_KIND * 255.0)
    way_b[take, :2] = byte(OFFSET_ZERO + home.offset[take] * OFFSET_STEP)
    way_b[take, 2] = byte(home.half[take] * HALF_STEP)
    way_b[take, 3] = 255
    return way_a, way_b, take


def marks(drawn):
    return drawn.marks_a, drawn.marks_b


def grown(wanted, reach):
    padded = np.pad(wanted, reach)
    out = np.zeros_like(wanted)
    for dy in range(2 * reach + 1):
        for dx in range(2 * reach + 1):
            out |= padded[dy:dy + wanted.shape[0], dx:dx + wanted.shape[1]]
    return out


def cliff_near(sheer):
    return grown(sheer > 0, CLIFF_SPREAD)


def flat_cliff(cliff, sheer):
    out = cliff.copy()
    out[~cliff_near(sheer)] = CLIFF_FLAT
    return out


def rgba(rgb):
    return np.concatenate([rgb, np.full(rgb.shape[:-1] + (1,), 255, np.uint8)], -1)


def tone_layers(drawn):
    squares = []
    for k in range(lpf.SQUARES):
        top, left = lpf.square_of(k)
        squares.append(rgba(drawn.near[top:top + lpf.SIDE, left:left + lpf.SIDE]))
    return rgba(flat_cliff(drawn.cliff, drawn.sheer)), squares, rgba(drawn.far)


def tile_layers(drawn, palette, shown, way_a, way_b, look=accent_look):
    layers = np.zeros((lpf.LAYERS, lpf.SIDE, lpf.SIDE, 4), np.uint8)
    layers[:lpf.SHARE_LAYERS] = share_layers(drawn.ids, drawn.shares, palette[0], shown[0])
    layers[lpf.FACTS] = drawn.facts
    cliff, near, far = tone_layers(drawn)
    layers[lpf.CLIFF], layers[lpf.FAR] = cliff, far
    layers[lpf.NEAR:lpf.NEAR + lpf.SQUARES] = near
    spot = spot_layer(drawn.spots, palette[1], shown[1], drawn.told, look)
    for q, part in enumerate(lpf.quadrants(layers[lpf.SPOTS])):
        part[...] = spot[:, :, q]
    for part, value in zip(lpf.quadrants(layers[lpf.WAYS]), (way_a, way_b, *marks(drawn)), strict=True):
        part[...] = value
    return layers


def room_patch(key, drawn, codec=lpf.TONE_CODEC):
    if drawn.owner is None or drawn.near_bare is None:
        return None
    cx, cy = lpf.field_cells(*key)
    cell = (cx[None, :] + OWNER_AT) * OWNER_STEP + cy[:, None] + OWNER_AT
    near = np.abs(drawn.near.astype(np.int16) - drawn.near_bare).reshape(lpf.SIDE, 2, lpf.SIDE, 2, 3).max((1, 3, 4))
    texel = np.maximum(near, np.abs(drawn.far.astype(np.int16) - drawn.far_bare).max(-1))
    codes, inverse = np.unique(cell, return_inverse=True)
    inverse = inverse.reshape(cell.shape)
    worst = np.zeros(len(codes), np.int16)
    np.maximum.at(worst, inverse.ravel(), texel.ravel())
    owner = np.where((worst <= ROOM_SAME)[inverse], 0, drawn.owner).astype(np.uint8)
    if not owner.any():
        return None
    return lpf.rooms_patch_of(owner, drawn.near_bare, drawn.far_bare, drawn.near, drawn.far, codec)


def pair_patches(key, pairs, stony, taken, blank):
    out = []
    for pair, corner, points, rank in pairs:
        place = meeting(key, corner, rank.shape[::-1])
        if place is None:
            continue
        tile, box = place
        whole = np.zeros((lpf.POINTS, lpf.POINTS), np.uint8)
        whole[tile] = np.where(taken[tile] | blank[tile], 0, rank[box])
        at = cropped(whole)
        if at is None:
            continue
        held = np.zeros((lpf.POINTS, lpf.POINTS, 8), np.uint8)
        held[tile] = points[box]
        way_a, way_b = held[..., :4].copy(), held[..., 4:].copy()
        way_a[..., 0] = width_byte(held[..., 0], held[..., 2], stony)
        out.append(lpf.patch_of(lpf.PAIR, pair, span_of_points(at), whole[at], way_a[at], way_b[at]))
    return out


def laid_mini(drawn, place, base, palette, shown, look):
    tile, box = place
    texels, source = fine(tile), fine(box)
    out = base.copy()
    out[(slice(0, lpf.SHARE_LAYERS),) + texels] = share_layers(drawn.ids, drawn.shares[(slice(None),) + source], palette[0], shown[0][(slice(None),) + texels])
    out[(lpf.FACTS,) + texels] = drawn.facts[source]
    seen = cliff_near(drawn.sheer)[source]
    out[(lpf.CLIFF,) + texels][seen] = rgba(drawn.cliff)[source][seen]
    lay_at = (4 * tile[0].start, 4 * tile[1].start)
    covered = np.ones((4 * (tile[0].stop - tile[0].start), 4 * (tile[1].stop - tile[1].start)), bool)
    lpf.lay_near(out, lay_at, drawn.near[tuple(slice(4 * part.start, 4 * part.stop) for part in box)], covered)
    out[(lpf.FAR,) + texels] = rgba(drawn.far)[source]
    said = spot_layer({kind: held[box] for kind, held in drawn.spots.items()}, palette[1], shown[1][(slice(None),) + tile], drawn.told[box], look)
    for q, part in enumerate(lpf.quadrants(out[lpf.SPOTS])):
        part[tile] = said[:, :, q]
    ways = lpf.quadrants(out[lpf.WAYS])
    ways[2][tile], ways[3][tile] = drawn.marks_a[box], drawn.marks_b[box]
    return out


def changed_points(out, base):
    apart = (out != base).any(-1)
    fine_apart = [apart[n].reshape(lpf.POINTS, 2, lpf.POINTS, 2).any((1, 3)) for n in (0, 1, 2, lpf.FACTS, lpf.CLIFF, lpf.FAR)]
    spots = apart[lpf.SPOTS]
    ways = apart[lpf.WAYS]
    whole = lpf.near_crop(out, (0, 0), (lpf.WHOLE, lpf.WHOLE)) != lpf.near_crop(base, (0, 0), (lpf.WHOLE, lpf.WHOLE))
    near = whole.any(-1).reshape(lpf.POINTS, 4, lpf.POINTS, 4).any((1, 3))
    quadrants = [spots[:lpf.POINTS, :lpf.POINTS], spots[:lpf.POINTS, lpf.POINTS:], spots[lpf.POINTS:, :lpf.POINTS], spots[lpf.POINTS:, lpf.POINTS:],
                 ways[lpf.POINTS:, :lpf.POINTS], ways[lpf.POINTS:, lpf.POINTS:]]
    return np.any([*fine_apart, near, *quadrants], axis=0)


def mini_planes(out, at, rank):
    fine_at = fine(at)
    top, left = 4 * at[0].start, 4 * at[1].start
    size = (4 * (at[0].stop - at[0].start), 4 * (at[1].stop - at[1].start))
    quadrants = lpf.quadrants(out[lpf.SPOTS])
    ways = lpf.quadrants(out[lpf.WAYS])
    return [rank, *(out[n][fine_at] for n in range(lpf.SHARE_LAYERS + 2)), rgba(lpf.near_crop(out, (top, left), size)), out[lpf.FAR][fine_at],
            np.stack([q[at] for q in quadrants], axis=2), ways[2][at], ways[3][at]]


def mini_patches(key, minis, base, palette, shown, share_at, look=accent_look):
    met = [(mini, place) for mini in minis if (place := meeting(key, mini.corner, mini_size(mini))) is not None]
    laid = []
    for mini, place in met:
        out = laid_mini(mini.drawn, place, base, palette, shown, look)
        laid.append((out, changed_points(out, base)))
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
        out.append(lpf.patch_of(lpf.MINIATURE, mini.space, span_of_points(at), *mini_planes(picture, at, whole[at])))
    return out


def mouth_patches(key, found, base, palette, shown, way_a, way_b, mouths, look=accent_look):
    met = [(name, shape) for name, shape in mouths if land_found.meets(key, shape)]
    if not met:
        return []
    if found is None:
        raise RuntimeError("land place: no drawing of the tile %s with its hidden mouths found: step 8f runs first" % tile_name(key))
    picture = tile_layers(found, palette, shown, way_a, way_b, look)
    out = []
    for name, mine in land_found.shares(key, changed_points(picture, base), met):
        at = cropped(mine)
        if at is not None:
            rank = mine[at].astype(np.uint8)
            out.append(lpf.patch_of(lpf.MOUTH, name, span_of_points(at), *mini_planes(picture, at, rank)))
    return out


def built(key, drawn, around, paint, ways, home, blank, pairs, minis, share_at, look=accent_look, codec=lpf.TONE_CODEC, found=None, mouths=()):
    palette = (around[0][key], around[1][key])
    shown = (shown_layers(key, around[0], lpf.SIDE), shown_layers(key, around[1], lpf.POINTS))
    way_a, way_b, taken = way_quadrants(paint, ways, drawn.stony, home, blank)
    base = tile_layers(drawn, palette, shown, way_a, way_b, look)
    rooms = room_patch(key, drawn, codec)
    patches = ([rooms] if rooms else []) + pair_patches(key, pairs, drawn.stony, taken, blank) + mini_patches(key, minis, base, palette, shown, share_at, look)
    patches += mouth_patches(key, found, base, palette, shown, way_a, way_b, mouths, look)
    return lpf.tile_of(key[0], key[1], palette[0], palette[1], base, patches, codec, drawn.near)


def pack_tile(codec, tile):
    head = {"crc": tile.crc, "codec": codec, "lengths": [len(tile.frame), len(tile.near), len(tile.far), len(tile.cliff)], "grounds": list(tile.grounds), "spots": list(tile.spots),
            "patches": [[patch.kind, secret_walks.name_of(patch.subject) if patch.kind == lpf.PAIR else patch.subject, list(patch.rect), len(patch.frame), patch.raw]
                        for patch in tile.patches]}
    return json.dumps(head, sort_keys=True, separators=(",", ":"), ensure_ascii=False).encode() + b"\n" + b"".join([tile.frame, tile.near, tile.far, tile.cliff, *(patch.frame for patch in tile.patches)])


def unpack_tile(name, data):
    said, _, frames = data.partition(b"\n")
    head = json.loads(said)
    x, s = key_of(name)
    frame, near, far, cliff = head["lengths"]
    at, patches = frame + near + far + cliff, []
    for kind, subject, rect, length, raw in head["patches"]:
        patches.append(lpf.Patch(kind, tuple(subject.split("/")) if kind == lpf.PAIR else subject, tuple(rect), frames[at:at + length], raw))
        at += length
    return head["codec"], lpf.Tile(x, s, tuple(head["grounds"]), tuple(head["spots"]), head["crc"], frames[:frame], frames[frame:frame + near], frames[frame + near:frame + near + far], frames[frame + near + far:frame + near + far + cliff],
                                   tuple(patches))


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
    held = dict(land_shown.paint_piece(name, data) for name, data in reader.all_bytes(land_shown.PAINT_KIND).items())
    if not held:
        raise RuntimeError("land place: no %s piece in the store: step 7p runs first" % land_shown.PAINT_KIND)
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
    watery: np.ndarray
    west: int
    north: int

    def at(self, key):
        return home_paths(self.roads, self.offsets, self.owned, self.west, self.north, key)

    def blank(self, key):
        return blank_points(self.watery, self.west, self.north, key)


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
    watery = watery_cells(np.frombuffer(raw["grounds"], np.uint8).reshape(shape))
    return Homes(*fields, owned_of(store.reader(), box), watery, int(box["west"]), int(box["north"]))


def minis_of(reader, layout):
    out = []
    drawn, boxes = reader.all_bytes(land_drawn.MINI), reader.all(land_drawn.MINI_BOX)
    for held in sorted(land_shown.footprints(layout), key=lambda held: held.space):
        if held.space in drawn:
            out.append(Mini(held.space, tuple(float(v) for v in held.rect), held.terrain, tuple(int(v) for v in boxes[held.space]["corner"]),
                            drawn_piece(held.space, drawn[held.space])))
    return out


def words_of(tiles, exits, minis):
    laid = {patch.subject for tile in tiles for patch in tile.patches}
    pairs = sorted((subject for subject in laid if isinstance(subject, tuple)), key=lambda pair: (int(pair[0]), int(pair[1])))
    words = {"pairs": [{"a": a, "b": b, "exits": [list(row) for row in exits[(a, b)]]} for a, b in pairs],
             "miniatures": [{"space": mini.space, "rect": [round(v * 64) / 64 for v in mini.rect], "terrain": mini.terrain} for mini in minis if mini.space in laid]}
    mouths = sorted({patch.subject for tile in tiles for patch in tile.patches if patch.kind == lpf.MOUTH})
    if mouths:
        words["mouths"] = [{"key": name} for name in mouths]
    return words


def tile_inputs(key, digests, around, points, homes, pairs, minis, founds, mouths):
    paint, ways = points.cut(key)
    home, blank = homes.at(key), homes.blank(key)
    met = [(pair, digests[pair], corner) for pair, corner, _, rank in pairs if meeting(key, corner, rank.shape[::-1])]
    laid = [(mini.space, digests[mini.space], mini.corner, mini.rect) for mini in minis if meeting(key, mini.corner, mini_size(mini))]
    return {"drawn": digests[key], "materials": digest_of([{tile_name(k): v for k, v in part.items()} for part in around]), "paint": digest_of((paint, ways)),
            "home": digest_of((*home, blank)) if home.cells.any() or blank.any() else "", "pairs": digest_of(met), "miniatures": digest_of(laid),
            "found": hashlib.sha256(founds[key]).hexdigest() if key in founds else "",
            "mouths": digest_of([(name, *shape) for name, shape in mouths if land_found.meets(key, shape)])}


def neighbours(held, key):
    return tuple({at: part[at] for dx, ds in AROUND if (at := (key[0] + dx, key[1] + ds)) in part} for part in held)


class Inputs(NamedTuple):
    keys: list
    homes: Homes
    points: Points
    minis: list
    exits: dict
    pairs: list
    digests: dict
    summaries: list
    held: tuple
    founds: dict
    mouths: list


def found_of(key, founds):
    return land_drawn.unpack(founds[key]) if key in founds else None


def mouths_of(reader, homes):
    box = {"west": homes.west, "north": homes.north}
    return [(name, land_found.geometry(patch, box)) for name, patch in sorted(reader.all(mouth_patch.PIECES).items())]


def inputs_of(store, layout, pieces, say=print, secret=True, founds=None):
    founds = founds or {}
    reader = store.reader()
    keys = sorted(pieces, key=lambda key: (key[1], key[0]))
    homes = homes_of(store)
    points = points_of(reader, {"west": homes.west, "north": homes.north})
    minis = minis_of(reader, layout)
    walks = secret_walks.read(reader) if secret else {}
    exits = {pair: said for pair, (_patch, said) in walks.items()}
    pairs = [(pair, points.corner(patch.window), patch.points, patch.rank) for pair, (patch, _said) in walks.items()]
    digests = {key: hashlib.sha256(data).hexdigest() for key, data in pieces.items()}
    digests.update({pair: digest_of((patch.points, patch.rank)) for pair, (patch, _said) in walks.items()})
    digests.update({mini.space: hashlib.sha256(reader.get_bytes(land_drawn.MINI, mini.space)).hexdigest() for mini in minis})
    summaries = [piece_runner.compute(STEP, keys, lambda key, what=what: summary(key, drawn_piece(tile_name(key), pieces[key]), minis, what, found_of(key, founds))) for what in (GROUNDS, SPOTS)]
    held = tuple(palettes(part) for part in summaries)
    say("  land place: %d tiles, %d secret pairs, %d miniatures; the weight left out of the materials %s, of the spot kinds %s; %d crop fields of a tile without rows" % (
        len(keys), len(pairs), len(minis), said_left(summaries[0], land_drawn.CROP_IDS), said_left(summaries[1]), fields_without_rows(summaries[0], held[0])))
    return Inputs(keys, homes, points, minis, exits, pairs, digests, summaries, held, founds, mouths_of(reader, homes))


def trial_file(store, layout, pieces, say=print, secret=True, founds=None):
    made = inputs_of(store, layout, pieces, say, secret, founds)
    tiles = [built(key, drawn_piece(tile_name(key), pieces[key]), neighbours(made.held, key), *made.points.cut(key), made.homes.at(key), made.homes.blank(key), made.pairs, made.minis,
                   land_shown.miniature_share, codec=lpf.TONE_CODEC, found=found_of(key, made.founds), mouths=made.mouths) for key in made.keys]
    return lpf.split(tiles, words_of(tiles, made.exits, made.minis), lpf.TONE_CODEC)


def step(store, layout, say=print):
    started = time.monotonic()
    reader = store.reader()
    pieces, founds = drawn_pieces(reader)
    if not pieces:
        raise RuntimeError("land place: no %s piece in the store: step 8f runs first" % DRAWN)
    keys, homes, points, minis, exits, pairs, digests, summaries, held, founds, mouths = inputs_of(store, layout, pieces, say, founds=founds)
    record = tile_pieces.TileRecords(STEP, store=store)
    try:
        names = {key: tile_name(key) for key in keys}
        tile_in = piece_runner.compute(STEP, keys, lambda key: tile_inputs(key, digests, neighbours(held, key), points, homes, pairs, minis, founds, mouths))
        dirty = record.plan([names[key] for key in keys], ctx={"format": lpf.VERSION, "codec": lpf.TONE_CODEC, "quality": [lpf.NEAR_QUALITY, lpf.FAR_QUALITY, lpf.PACKING], "looks": digest_of(ground_looks()), "webp": features.version("webp")}, tile_in={names[key]: tile_in[key] for key in keys})
        todo = [key for key in keys if names[key] in dirty]

        def solve(key):
            tile = built(key, drawn_piece(tile_name(key), pieces[key]), neighbours(held, key), *points.cut(key), homes.at(key), homes.blank(key), pairs, minis, land_shown.miniature_share, codec=lpf.TONE_CODEC, found=found_of(key, founds), mouths=mouths)
            return pack_tile(lpf.TONE_CODEC, tile)

        def take(key, data):
            record.keep(names[key], data)
        piece_runner.as_done(solve, todo, pool_size.workers_for(STEP, len(todo)), take, STEP)
        say("  land place (pieces): %s" % tile_pieces.summary(record, {names[key] for key in todo}, [key for key in keys if names[key] not in dirty]))
        record.finish({names[key]: None for key in keys})
    finally:
        record.close()
    say("  land place: the tiles in %.1f s" % (time.monotonic() - started))
    return exits, minis


def said_left(summaries, ways=()):
    try:
        return "%.3f %%" % (100.0 * left_out(summaries, ways=ways))
    except ValueError:
        return "not to be told, too many materials at a line"


def export(store, out_dir, exits, minis, say=print):
    with store.tx() as tx:
        held = [unpack_tile(name, data) for name, data in sorted(tx.all_bytes("%s.tile" % STEP).items())]
    codecs = {codec for codec, _tile in held}
    if len(codecs) != 1:
        raise RuntimeError("land place: the tiles are of the codecs %s" % sorted(codecs))
    tiles = [tile for _codec, tile in held]
    words = words_of(tiles, exits, minis)
    files = lpf.write(out_dir, tiles, words, codecs.pop())
    say("land place: %d tiles, %d patches of %d secret pairs and %d miniatures, %s MB -> %s" % (
        len(tiles), sum(len(tile.patches) for tile in tiles), len(words["pairs"]), len(words["miniatures"]), " + ".join("%.1f" % (row["bytes"] / 1e6) for row in files), out_dir))


def run(store, out_dir, say=print):
    from bake.layout import baked_layout
    layout = baked_layout.plain(baked_layout.read(store.reader(), fields=("frames", "space_grounds"))["layout"])
    exits, minis = step(store, layout, say)
    return export(store, out_dir, exits, minis, say)


def main(argv=None):
    parser = argparse.ArgumentParser(prog="python3 -m bake.far.land_place", description="land_place.0.bin .. land_place.3.bin, the near land as place pictures (8n).")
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
