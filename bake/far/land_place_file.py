from __future__ import annotations

import json
import struct
import zlib
from compression import zstd
from typing import NamedTuple

import numpy as np

NAME = "land_place.bin"
MAGIC = b"LPLC"
VERSION = 1
TILE_UNITS = 256
SIDE = 264
APRON = 4
POINTS = SIDE // 2
SHARE_LAYERS = 3
TONE_TEXEL = 2
PALETTE = 12
UNUSED = 255
PAIR = 1
MINIATURE = 2
LARGEST = 95_000_000
LEVEL = 19
HEAD = struct.Struct("<4sIIHHBBBBIIIII24x")
TILE = struct.Struct("<iiIIIHH12sI")
PATCH = struct.Struct("<BBH4HIII")


class Shape(NamedTuple):
    shares: int = SHARE_LAYERS
    tone_texel: int = TONE_TEXEL

    @property
    def layers(self):
        return self.shares + 2 + (self.tone_texel == 1)

    @property
    def raw(self):
        return self.layers * SIDE * SIDE * 4

    def mini_raw(self, points):
        return points * (1 + 16 * self.shares + 16 + (4 if self.tone_texel == 2 else 16) + 4)


class Patch(NamedTuple):
    kind: int
    subject: object
    rect: tuple
    frame: bytes
    raw: int


class Tile(NamedTuple):
    x: int
    s: int
    palette: tuple
    crc: int
    frame: bytes
    patches: tuple = ()


class LandPlaceDoc(NamedTuple):
    shape: Shape
    tiles: dict
    words: dict


def frame_of(raw):
    return zstd.compress(raw, options={zstd.CompressionParameter.checksum_flag: 1, zstd.CompressionParameter.compression_level: LEVEL})


def tile_of(shape, x, s, palette, layers, patches=()):
    raw = np.ascontiguousarray(layers, np.uint8).tobytes()
    if len(raw) != shape.raw:
        raise ValueError("land place: the tile %d %d holds %d bytes of pictures, not %d" % (x, s, len(raw), shape.raw))
    return checked(shape, Tile(int(x), int(s), tuple(int(n) for n in palette), zlib.crc32(raw), frame_of(raw), tuple(patches)))


def patch_of(kind, subject, rect, rank, *planes):
    if not np.asarray(rank).any():
        raise ValueError("land place: the patch of %s changes nothing" % (subject,))
    parts = [*planes, rank] if kind == PAIR else [rank, *planes]
    raw = b"".join(np.ascontiguousarray(part, np.uint8).tobytes() for part in parts)
    return Patch(kind, subject, tuple(int(n) for n in rect), frame_of(raw), len(raw))


def checked(shape, tile):
    named = "land place: the tile %d %d" % (tile.x, tile.s)
    if len(tile.palette) > 4 * shape.shares or list(tile.palette) != sorted(set(tile.palette)):
        raise ValueError("%s holds the materials %s" % (named, tile.palette))
    for patch in tile.patches:
        x0, y0, wide, high = patch.rect
        if min(x0, y0) < 0 or min(wide, high) < 1 or max(x0 + wide, y0 + high) > POINTS:
            raise ValueError("%s has a patch of %s outside it: %s" % (named, patch.subject, patch.rect))
        if patch.raw != (9 * wide * high if patch.kind == PAIR else shape.mini_raw(wide * high)):
            raise ValueError("%s has a patch of %s of the wrong size" % (named, patch.subject))
    laid = sum(patch.raw for patch in tile.patches)
    if laid > shape.raw:
        raise ValueError("%s has patches of %d bytes, more than its own pictures' %d" % (named, laid, shape.raw))
    return tile


def words_of(words):
    return json.dumps(words, sort_keys=True, separators=(",", ":"), ensure_ascii=False).encode()


def pack_file(shape, tiles, words):
    subjects = {(PAIR, (row["a"], row["b"])): n for n, row in enumerate(words["pairs"])}
    subjects.update({(MINIATURE, row["space"]): n for n, row in enumerate(words["miniatures"])})
    laid = [checked(shape, tile) for tile in sorted(tiles, key=lambda tile: (tile.s, tile.x))]
    patches = [sorted(((patch.kind, subjects[(patch.kind, patch.subject)], patch) for patch in tile.patches), key=lambda row: row[:2]) for tile in laid]
    said = words_of(words)
    head_words = frame_of(said)
    count = sum(len(rows) for rows in patches)
    at = HEAD.size + TILE.size * len(laid) + PATCH.size * count
    head = HEAD.pack(MAGIC, VERSION, TILE_UNITS, SIDE, APRON, shape.shares, shape.tone_texel, shape.layers, 0, len(laid), count, at, len(head_words), len(said))
    at += len(head_words)
    tile_rows, first = [], 0
    for tile, rows in zip(laid, patches, strict=True):
        palette = bytes(tile.palette) + bytes([UNUSED]) * (PALETTE - len(tile.palette))
        tile_rows.append(TILE.pack(tile.x, tile.s, at, len(tile.frame), first, len(rows), 0, palette, tile.crc))
        at, first = at + len(tile.frame), first + len(rows)
    patch_rows, frames = [], []
    for kind, subject, patch in (row for rows in patches for row in rows):
        patch_rows.append(PATCH.pack(kind, 0, subject, *patch.rect, at, len(patch.frame), patch.raw))
        frames.append(patch.frame)
        at += len(patch.frame)
    if at >= LARGEST:
        raise ValueError("land place: %d bytes, not under %d" % (at, LARGEST))
    return b"".join([head, *tile_rows, *patch_rows, head_words, *(tile.frame for tile in laid), *frames])


def cut(data, offset, length, what):
    if offset + length > len(data):
        raise ValueError("land place: %s lies beyond the end of the file" % what)
    return data[offset:offset + length]


def read_file(data):
    if len(data) < HEAD.size or len(data) >= LARGEST:
        raise ValueError("land place: %d bytes" % len(data))
    magic, version, units, side, apron, shares, tone_texel, layers, _, tiles, patches, words_at, words_length, words_raw = HEAD.unpack_from(data)
    if (magic, version) != (MAGIC, VERSION):
        raise ValueError("land place: a file of %r %d, not %r %d" % (magic, version, MAGIC, VERSION))
    shape = Shape(shares, tone_texel)
    if (units, side, apron, layers) != (TILE_UNITS, SIDE, APRON, shape.layers) or shares not in (2, 3) or tone_texel not in (1, 2):
        raise ValueError("land place: a head of another shape")
    said = zstd.decompress(cut(data, words_at, words_length, "the words"))
    if len(said) != words_raw:
        raise ValueError("land place: the words are %d bytes, not %d" % (len(said), words_raw))
    words = json.loads(said)
    names = {PAIR: [(row["a"], row["b"]) for row in words["pairs"]], MINIATURE: [row["space"] for row in words["miniatures"]]}
    cut(data, HEAD.size, tiles * TILE.size + patches * PATCH.size, "a row")
    base = HEAD.size + tiles * TILE.size
    held = []
    for n in range(patches):
        kind, _, subject, x0, y0, wide, high, offset, length, raw = PATCH.unpack_from(data, base + n * PATCH.size)
        held.append(Patch(kind, names[kind][subject], (x0, y0, wide, high), bytes(cut(data, offset, length, "a patch")), raw))
    out = {}
    for n in range(tiles):
        x, s, offset, length, first, count, _, palette, crc = TILE.unpack_from(data, HEAD.size + n * TILE.size)
        tile = Tile(x, s, tuple(n for n in palette if n != UNUSED), crc, bytes(cut(data, offset, length, "a tile")), tuple(held[first:first + count]))
        if (x, s) in out or first + count > patches:
            raise ValueError("land place: the tile %d %d stands twice or has patches past the last" % (x, s))
        out[(x, s)] = checked(shape, tile)
    return LandPlaceDoc(shape, out, words)


def pictures(shape, tile):
    raw = zstd.decompress(tile.frame)
    if len(raw) != shape.raw or zlib.crc32(raw) != tile.crc:
        raise ValueError("land place: the pictures of the tile %d %d are not those it was written with" % (tile.x, tile.s))
    return np.frombuffer(raw, np.uint8).reshape(shape.layers, SIDE, SIDE, 4)


def planes_of(shape, patch):
    x0, y0, wide, high = patch.rect
    raw = np.frombuffer(zstd.decompress(patch.frame), np.uint8)
    if raw.size != patch.raw:
        raise ValueError("land place: the patch of %s is %d bytes, not %d" % (patch.subject, raw.size, patch.raw))
    fine, coarse = (2 * high, 2 * wide, 4), (high, wide, 4)
    shapes = [coarse, coarse, (high, wide)]
    if patch.kind == MINIATURE:
        shapes = [(high, wide), *[fine] * (shape.shares + 1), coarse if shape.tone_texel == 2 else fine, coarse]
    out, at = [], 0
    for each in shapes:
        size = int(np.prod(each))
        out.append(raw[at:at + size].reshape(each))
        at += size
    return out


def quadrants(shape, layers):
    broad = layers[shape.shares + 1]
    return broad[:POINTS, :POINTS], broad[:POINTS, POINTS:], broad[POINTS:, :POINTS], broad[POINTS:, POINTS:]


def compose(doc, tile, subjects):
    shape, held = doc.shape, doc.tiles[tile]
    out = pictures(shape, held).copy()
    tone, way_a, way_b, marks = quadrants(shape, out)
    ranks = {PAIR: np.zeros((POINTS, POINTS), np.uint8), MINIATURE: np.zeros((POINTS, POINTS), np.uint8)}
    for patch in held.patches:
        if patch.subject not in subjects:
            continue
        x0, y0, wide, high = patch.rect
        at = (slice(y0, y0 + high), slice(x0, x0 + wide))
        planes = planes_of(shape, patch)
        rank = planes[-1] if patch.kind == PAIR else planes[0]
        wins = rank > ranks[patch.kind][at]
        ranks[patch.kind][at] = np.maximum(ranks[patch.kind][at], rank)
        if patch.kind == PAIR:
            wet = np.where(rank > 0, np.maximum(way_a[at][..., 3], planes[0][..., 3]), way_a[at][..., 3])
            way_a[at][wins] = planes[0][wins]
            way_b[at][wins] = planes[1][wins]
            way_a[at][..., 3] = wet
            continue
        fine_at = (slice(2 * y0, 2 * (y0 + high)), slice(2 * x0, 2 * (x0 + wide)))
        fine = wins.repeat(2, 0).repeat(2, 1)
        for layer in range(shape.shares + 1):
            out[layer][fine_at][fine] = planes[1 + layer][fine]
        if shape.tone_texel == 2:
            tone[at][wins] = planes[-2][wins]
        else:
            out[shape.shares + 2][fine_at][fine] = planes[-2][fine]
        marks[at][wins] = planes[-1][wins]
    return out
