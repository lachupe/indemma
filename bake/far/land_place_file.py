from __future__ import annotations

import io
import json
import os
import struct
import zlib
from compression import zstd
from typing import NamedTuple

import numpy as np
from PIL import Image

from bake.far import far_levels_file
from bake.shared.grid import CELL_UNITS

PARTS = far_levels_file.PARTS
PART_LIMIT = far_levels_file.PART_LIMIT
PART_NAME = "land_place.%d.bin"
NAMES = tuple(PART_NAME % index for index in range(PARTS))
MAGIC = b"LPLC"
VERSION = 4
TILE_UNITS = 256
SIDE = 264
APRON = 4
POINTS = SIDE // 2
SHARE_LAYERS = 3
TONE_HALVES = 1
TONE_CODEC = 2
NEAR_QUALITY = 96
FAR_QUALITY = 100
PACKING = 4
LAYERS = 12
PALETTE = 12
UNUSED = 255
PAIR = 1
MINIATURE = 2
ROOMS = 3
MOUTH = 4
SHARES = 0
FACTS = 3
CLIFF = 4
SPOTS = 5
WAYS = 6
NEAR = 7
SQUARES = 4
FAR = 11
FRAME_AT = (0, 1, 2, 3, 5, 6)
FRAME_LAYERS = len(FRAME_AT)
TONES = (CLIFF, FAR)
WHOLE = 2 * SIDE
SQUARE_AT = APRON
LAYER_RAW = SIDE * SIDE * 4
TILE_RAW = LAYERS * LAYER_RAW
ROOMS_RAW = SIDE * SIDE + WHOLE * WHOLE * 3 + SIDE * SIDE * 3
MINI_POINT = 1 + 16 * (SHARE_LAYERS + 2 + SQUARES + 1) + 24
LEVEL = 19
CELL = int(CELL_UNITS)
HEAD = struct.Struct("<4sIIHHBBBBIIIIIBB22x")
TILE = struct.Struct("<iiIIIIIHH12s12sII")
PATCH = struct.Struct("<BBH4HIII")
ROOMS_HEAD = struct.Struct("<II")
SEALED = struct.Struct("<I")


class Patch(NamedTuple):
    kind: int
    subject: object
    rect: tuple
    frame: bytes
    raw: int


class Tile(NamedTuple):
    x: int
    s: int
    grounds: tuple
    spots: tuple
    crc: int
    frame: bytes
    near: bytes
    far: bytes
    cliff: bytes
    patches: tuple = ()


class LandPlaceDoc(NamedTuple):
    codec: int
    tiles: dict
    words: dict


def corner_of(key):
    return TILE_UNITS // 2 * key[0] - APRON // 2, TILE_UNITS // 2 * key[1] - APRON // 2


def frame_of(raw):
    return zstd.compress(raw, options={zstd.CompressionParameter.checksum_flag: 1, zstd.CompressionParameter.compression_level: LEVEL})


def sealed(raw):
    return SEALED.pack(len(raw)) + frame_of(raw)


def unsealed(data):
    raw = zstd.decompress(data[SEALED.size:])
    if len(raw) != SEALED.unpack_from(data)[0]:
        raise ValueError("land place: a sealed part is %d bytes, not %d" % (len(raw), SEALED.unpack_from(data)[0]))
    return raw


def webp_of(rgb, codec, quality, packing=PACKING):
    out = io.BytesIO()
    Image.fromarray(np.ascontiguousarray(rgb, np.uint8), "RGB").save(out, "WEBP", lossless=codec == 1, quality=100 if codec == 1 else quality, method=PACKING if codec == 1 else packing)
    return out.getvalue()


def webp_read(data):
    with Image.open(io.BytesIO(data)) as image:
        return np.asarray(image.convert("RGB"))


def webp_exact(rgba):
    out = io.BytesIO()
    Image.fromarray(np.ascontiguousarray(rgba, np.uint8), "RGBA").save(out, "WEBP", lossless=True, exact=True, quality=100, method=PACKING)
    return out.getvalue()


def webp_read_exact(data):
    with Image.open(io.BytesIO(data)) as image:
        return np.asarray(image.convert("RGBA"))


def near_picture(layers):
    return np.concatenate([layers[NEAR + k, ..., :3] for k in range(SQUARES)], axis=1)


def square_of(k):
    return SQUARE_AT + 256 * (k >> 1), SQUARE_AT + 256 * (k & 1)


def lay_near(layers, at, rgb, wins):
    y0, x0 = at
    high, wide = wins.shape
    for k in range(SQUARES):
        top, left = square_of(k)
        ya, yb, xa, xb = max(y0, top), min(y0 + high, top + SIDE), max(x0, left), min(x0 + wide, left + SIDE)
        if ya < yb and xa < xb:
            there = wins[ya - y0:yb - y0, xa - x0:xb - x0]
            layers[NEAR + k, ya - top:yb - top, xa - left:xb - left, :3][there] = rgb[ya - y0:yb - y0, xa - x0:xb - x0][there]


def near_crop(layers, at, size):
    out = np.zeros((*size, 3), np.uint8)
    for k in range(SQUARES):
        top, left = square_of(k)
        ya, yb, xa, xb = max(at[0], top), min(at[0] + size[0], top + SIDE), max(at[1], left), min(at[1] + size[1], left + SIDE)
        if ya < yb and xa < xb:
            out[ya - at[0]:yb - at[0], xa - at[1]:xb - at[1]] = layers[NEAR + k, ya - top:yb - top, xa - left:xb - left, :3]
    return out


def quadrants(layer):
    return layer[:POINTS, :POINTS], layer[:POINTS, POINTS:], layer[POINTS:, :POINTS], layer[POINTS:, POINTS:]


def field_cells(x, s):
    along = np.arange(SIDE) - APRON + 0.5
    return (np.floor((TILE_UNITS * x + along + CELL / 2) / CELL).astype(np.int64), np.floor((TILE_UNITS * s + along + CELL / 2) / CELL).astype(np.int64))


def decoded(codec, layers, whole):
    near, far, cliff = webp_of(whole, codec, NEAR_QUALITY), webp_of(layers[FAR, ..., :3], codec, FAR_QUALITY), webp_of(layers[CLIFF, ..., :3], codec, FAR_QUALITY)
    held = layers.copy()
    set_tones(held, webp_read(near), webp_read(far), webp_read(cliff))
    return near, far, cliff, held


def set_tones(out, whole, far, cliff):
    for k in range(SQUARES):
        top, left = square_of(k)
        out[NEAR + k, ..., :3] = whole[top:top + SIDE, left:left + SIDE]
    out[FAR, ..., :3], out[CLIFF, ..., :3] = far, cliff
    out[NEAR:NEAR + SQUARES + 1, ..., 3] = 255
    out[CLIFF, ..., 3] = 255


def tile_of(x, s, grounds, spots, layers, patches=(), codec=TONE_CODEC, whole=None):
    layers = np.ascontiguousarray(layers, np.uint8)
    if layers.shape != (LAYERS, SIDE, SIDE, 4):
        raise ValueError("land place: the tile %d %d holds pictures of the shape %s" % (x, s, layers.shape))
    near = far = cliff = b""
    held = layers
    if codec:
        whole = near_crop(layers, (0, 0), (WHOLE, WHOLE)) if whole is None else np.ascontiguousarray(whole, np.uint8)
        near, far, cliff, held = decoded(codec, layers, whole)
        frame = sealed(webp_exact(held[list(FRAME_AT)].reshape(-1, SIDE, 4)))
    else:
        frame = frame_of(held.tobytes())
    return checked(codec, Tile(int(x), int(s), tuple(int(n) for n in grounds), tuple(int(n) for n in spots), zlib.crc32(held.tobytes()), frame, near, far, cliff,
                               tuple(patches)))


def patch_of(kind, subject, rect, rank, *planes):
    if not np.asarray(rank).any():
        raise ValueError("land place: the patch of %s changes nothing" % (subject,))
    parts = [*planes, rank] if kind == PAIR else [rank, *planes]
    raw = b"".join(np.ascontiguousarray(part, np.uint8).tobytes() for part in parts)
    return Patch(kind, subject, tuple(int(n) for n in rect), frame_of(raw), len(raw))


def rooms_patch_of(owner, near_bare, far_bare, near, far, codec=TONE_CODEC):
    if not owner.any():
        raise ValueError("land place: the patch without rooms changes nothing")
    said = (owner > 0)[..., None]
    told = frame_of(np.ascontiguousarray(owner, np.uint8).tobytes())
    whole = webp_of(np.where(said.repeat(2, 0).repeat(2, 1), near_bare, near), codec or 1, NEAR_QUALITY)
    coarse = webp_of(np.where(said, far_bare, far), codec or 1, FAR_QUALITY)
    return Patch(ROOMS, 0, (0, 0, POINTS, POINTS), sealed(ROOMS_HEAD.pack(len(told), len(whole)) + told + whole + coarse), ROOMS_RAW)


def rooms_planes(patch):
    held = unsealed(patch.frame)
    told, whole = ROOMS_HEAD.unpack_from(held)
    at = ROOMS_HEAD.size
    owner = np.frombuffer(zstd.decompress(held[at:at + told]), np.uint8).reshape(SIDE, SIDE)
    near, far = webp_read(held[at + told:at + told + whole]), webp_read(held[at + told + whole:])
    if near.shape != (WHOLE, WHOLE, 3) or far.shape != (SIDE, SIDE, 3):
        raise ValueError("land place: the patch without rooms holds pictures of the shapes %s and %s" % (near.shape, far.shape))
    return [owner, near, far]


def patch_raw(patch):
    x0, y0, wide, high = patch.rect
    return {PAIR: 9 * wide * high, MINIATURE: MINI_POINT * wide * high, ROOMS: ROOMS_RAW, MOUTH: MINI_POINT * wide * high}[patch.kind]


def checked(codec, tile):
    named = "land place: the tile %d %d" % (tile.x, tile.s)
    for name, palette in (("materials", tile.grounds), ("spot kinds", tile.spots)):
        if len(palette) > PALETTE or list(palette) != sorted(set(palette)):
            raise ValueError("%s holds the %s %s" % (named, name, palette))
    if any(bool(part) != bool(codec) for part in (tile.near, tile.far, tile.cliff)):
        raise ValueError("%s has tone pictures that do not fit the codec %d" % (named, codec))
    for patch in tile.patches:
        x0, y0, wide, high = patch.rect
        if patch.kind not in (PAIR, MINIATURE, ROOMS, MOUTH) or min(x0, y0) < 0 or min(wide, high) < 1 or max(x0 + wide, y0 + high) > POINTS:
            raise ValueError("%s has a patch of %s outside it: %s" % (named, patch.subject, patch.rect))
        if patch.kind == ROOMS and patch.rect != (0, 0, POINTS, POINTS):
            raise ValueError("%s has a patch without rooms that is not the whole tile" % named)
        if patch.raw != patch_raw(patch):
            raise ValueError("%s has a patch of %s of the wrong size" % (named, patch.subject))
    laid = sum(patch.raw for patch in tile.patches)
    if laid > TILE_RAW:
        raise ValueError("%s has patches of %d bytes, more than its own pictures' %d" % (named, laid, TILE_RAW))
    return tile


def words_of(words):
    return json.dumps(words, sort_keys=True, separators=(",", ":"), ensure_ascii=False).encode()


def tile_weight(tile):
    return len(tile.frame) + len(tile.near) + len(tile.far) + len(tile.cliff) + sum(len(patch.frame) for patch in tile.patches)


def part_head(codec, index, parts, tiles=0, patches=0, words_at=HEAD.size, words_length=0, words_raw=0):
    return HEAD.pack(MAGIC, VERSION, TILE_UNITS, SIDE, APRON, SHARE_LAYERS, TONE_HALVES, LAYERS, codec, tiles, patches, words_at, words_length, words_raw, index, parts)


def split(tiles, words, codec=TONE_CODEC, limit=PART_LIMIT, parts=PARTS):
    subjects = {(PAIR, (row["a"], row["b"])): n for n, row in enumerate(words["pairs"])}
    subjects.update({(MINIATURE, row["space"]): n for n, row in enumerate(words["miniatures"])})
    subjects[(ROOMS, 0)] = 0
    subjects.update({(MOUTH, row["key"]): n for n, row in enumerate(words.get("mouths", ()))})
    laid = [checked(codec, tile) for tile in sorted(tiles, key=lambda tile: (tile.s, tile.x))]
    patches = [sorted(((patch.kind, subjects[(patch.kind, patch.subject)], patch) for patch in tile.patches), key=lambda row: row[:2]) for tile in laid]
    said = words_of(words)
    head_words = frame_of(said)
    count = sum(len(rows) for rows in patches)
    rows_at = HEAD.size
    words_at = rows_at + TILE.size * len(laid) + PATCH.size * count
    room, at = words_at + len(head_words), 0
    where = []
    for tile in laid:
        need = tile_weight(tile)
        if room + need >= limit:
            at, room = at + 1, HEAD.size
            if at >= parts or room + need >= limit:
                raise ValueError("land place: the tiles do not fit %d parts under %d bytes: raise the number of parts (PARTS)" % (parts, limit))
        where.append(at)
        room += need
    cursor = [HEAD.size] * parts
    cursor[0] = words_at + len(head_words)
    bodies = [[] for _ in range(parts)]
    tile_rows, patch_rows, first = [], [], 0
    for tile, rows, index in zip(laid, patches, where, strict=True):
        grounds = bytes(tile.grounds) + bytes([UNUSED]) * (PALETTE - len(tile.grounds))
        spots = bytes(tile.spots) + bytes([UNUSED]) * (PALETTE - len(tile.spots))
        tile_rows.append(TILE.pack(tile.x, tile.s, cursor[index], len(tile.frame), len(tile.near), len(tile.far), first, len(rows), index, grounds, spots, tile.crc, len(tile.cliff)))
        bodies[index] += [tile.frame, tile.near, tile.far, tile.cliff]
        cursor[index] += len(tile.frame) + len(tile.near) + len(tile.far) + len(tile.cliff)
        for kind, subject, patch in rows:
            patch_rows.append(PATCH.pack(kind, index, subject, *patch.rect, cursor[index], len(patch.frame), patch.raw))
            bodies[index].append(patch.frame)
            cursor[index] += len(patch.frame)
        first += len(rows)
    head = part_head(codec, 0, parts, len(laid), count, words_at, len(head_words), len(said))
    out = [b"".join([head, *tile_rows, *patch_rows, head_words, *bodies[0]])]
    out += [b"".join([part_head(codec, index, parts), *bodies[index]]) for index in range(1, parts)]
    return out


def write(folder, tiles, words, codec=TONE_CODEC, limit=PART_LIMIT, parts=PARTS, write_bytes=None):
    files = []
    for index, data in enumerate(split(tiles, words, codec, limit, parts)):
        name = PART_NAME % index
        if write_bytes is None:
            with open(os.path.join(folder, name), "wb") as handle:
                handle.write(data)
        else:
            write_bytes(name, data)
        files.append({"file": name, "bytes": len(data)})
    return files


def read(folder):
    datas, parts, index = [], 1, 0
    while index < parts:
        path = os.path.join(folder, PART_NAME % index)
        if not os.path.isfile(path):
            raise ValueError("land place: %s is missing" % (PART_NAME % index))
        with open(path, "rb") as handle:
            datas.append(handle.read())
        if index == 0 and len(datas[0]) >= HEAD.size:
            parts = HEAD.unpack_from(datas[0])[-1]
        index += 1
    return read_parts(datas)


def cut(data, offset, length, what):
    if offset + length > len(data):
        raise ValueError("land place: %s lies beyond the end of the file" % what)
    return data[offset:offset + length]


def read_parts(datas):
    heads = []
    for index, data in enumerate(datas):
        if len(data) < HEAD.size or len(data) >= PART_LIMIT:
            raise ValueError("land place: part %d is %d bytes" % (index, len(data)))
        heads.append(HEAD.unpack_from(data))
    first = heads[0]
    for index, head in enumerate(heads):
        magic, version, units, side, apron, shares, halves, layers, codec = head[:9]
        if (magic, version) != (MAGIC, VERSION):
            raise ValueError("land place: a file of %r %d, not %r %d" % (magic, version, MAGIC, VERSION))
        if (units, side, apron, shares, halves, layers) != (TILE_UNITS, SIDE, APRON, SHARE_LAYERS, TONE_HALVES, LAYERS) or codec not in (0, 1, 2):
            raise ValueError("land place: a head of another shape")
        if head[-2:] != (index, len(datas)) or codec != first[8] or (index > 0 and head[9:14] != (0, 0, HEAD.size, 0, 0)):
            raise ValueError("land place: %s is not part %d of %d of this file" % (PART_NAME % index, index, len(datas)))
    codec, tiles, patches, words_at, words_length, words_raw = first[8:14]
    data = datas[0]
    said = zstd.decompress(cut(data, words_at, words_length, "the words"))
    if len(said) != words_raw:
        raise ValueError("land place: the words are %d bytes, not %d" % (len(said), words_raw))
    words = json.loads(said)
    names = {PAIR: [(row["a"], row["b"]) for row in words["pairs"]], MINIATURE: [row["space"] for row in words["miniatures"]], ROOMS: [0], MOUTH: [row["key"] for row in words.get("mouths", ())]}
    cut(data, HEAD.size, tiles * TILE.size + patches * PATCH.size, "a row")
    base = HEAD.size + tiles * TILE.size
    held = []
    for n in range(patches):
        kind, part, subject, x0, y0, wide, high, offset, length, raw = PATCH.unpack_from(data, base + n * PATCH.size)
        if kind not in names or subject >= len(names[kind]) or part >= len(datas):
            raise ValueError("land place: a patch of the kind %d and the subject %d" % (kind, subject))
        held.append((part, Patch(kind, names[kind][subject], (x0, y0, wide, high), bytes(cut(datas[part], offset, length, "a patch")), raw)))
    out = {}
    for n in range(tiles):
        x, s, offset, length, near, far, first_patch, count, part, grounds, spots, crc, cliff = TILE.unpack_from(data, HEAD.size + n * TILE.size)
        if part >= len(datas):
            raise ValueError("land place: the tile %d %d lies in the part %d of %d" % (x, s, part, len(datas)))
        pieces = [bytes(cut(datas[part], offset + at, size, "a tile")) for at, size in ((0, length), (length, near), (length + near, far), (length + near + far, cliff))]
        if (x, s) in out or first_patch + count > patches or any(held[k][0] != part for k in range(first_patch, first_patch + count)):
            raise ValueError("land place: the tile %d %d stands twice, has patches past the last or patches in another part" % (x, s))
        tile = Tile(x, s, tuple(g for g in grounds if g != UNUSED), tuple(k for k in spots if k != UNUSED), crc, *pieces, tuple(row[1] for row in held[first_patch:first_patch + count]))
        out[(x, s)] = checked(codec, tile)
    return LandPlaceDoc(codec, out, words)


def pictures(codec, tile):
    held = list(range(LAYERS)) if codec == 0 else list(FRAME_AT)
    raw = zstd.decompress(tile.frame) if codec == 0 else webp_read_exact(unsealed(tile.frame)).tobytes()
    if len(raw) != len(held) * LAYER_RAW:
        raise ValueError("land place: the pictures of the tile %d %d are %d bytes, not %d" % (tile.x, tile.s, len(raw), len(held) * LAYER_RAW))
    out = np.zeros((LAYERS, SIDE, SIDE, 4), np.uint8)
    out[held] = np.frombuffer(raw, np.uint8).reshape(len(held), SIDE, SIDE, 4)
    if codec:
        set_tones(out, webp_read(tile.near), webp_read(tile.far), webp_read(tile.cliff))
    if zlib.crc32(out.tobytes()) != tile.crc:
        raise ValueError("land place: the pictures of the tile %d %d are not those it was written with" % (tile.x, tile.s))
    return out


def planes_of(patch):
    if patch.kind == ROOMS:
        return rooms_planes(patch)
    x0, y0, wide, high = patch.rect
    raw = np.frombuffer(zstd.decompress(patch.frame), np.uint8)
    if raw.size != patch.raw:
        raise ValueError("land place: the patch of %s is %d bytes, not %d" % (patch.subject, raw.size, patch.raw))
    fine, coarse, tone = (2 * high, 2 * wide, 4), (high, wide, 4), (4 * high, 4 * wide, 4)
    shapes = {PAIR: [coarse, coarse, (high, wide)],
              MINIATURE: [(high, wide), *[fine] * (SHARE_LAYERS + 2), tone, fine, (high, wide, 4, 4), coarse, coarse]}[PAIR if patch.kind == PAIR else MINIATURE]
    out, at = [], 0
    for each in shapes:
        size = int(np.prod(each))
        out.append(raw[at:at + size].reshape(each))
        at += size
    return out


def lay_rooms(out, key, planes, lit):
    owner, near, far = planes
    cx, cy = field_cells(*key)
    said = owner.astype(np.int64) - 1
    own = cx[None, :] + said % 3 - 1, cy[:, None] + said // 3 - 1
    code = (own[0] + 10**6) * 10**7 + own[1] + 10**6
    wanted = np.array([(a + 10**6) * 10**7 + b + 10**6 for a, b in lit], np.int64)
    off = (owner > 0) & ~np.isin(code, wanted)
    out[FAR, ..., :3][off] = far[off]
    lay_near(out, (0, 0), near, off.repeat(2, 0).repeat(2, 1))


def lay_land(out, planes, x0, y0, wins):
    at = (slice(y0, y0 + wins.shape[0]), slice(x0, x0 + wins.shape[1]))
    fine_at = (slice(2 * y0, 2 * at[0].stop), slice(2 * x0, 2 * at[1].stop))
    fine = wins.repeat(2, 0).repeat(2, 1)
    for n in range(SHARE_LAYERS + 2):
        out[n, fine_at[0], fine_at[1]][fine] = planes[1 + n][fine]
    lay_near(out, (4 * y0, 4 * x0), planes[6][..., :3], wins.repeat(4, 0).repeat(4, 1))
    out[FAR, fine_at[0], fine_at[1]][fine] = planes[7][fine]
    spots, ways = quadrants(out[SPOTS]), quadrants(out[WAYS])
    for q in range(4):
        spots[q][at][wins] = planes[8][:, :, q][wins]
    ways[2][at][wins] = planes[9][wins]
    ways[3][at][wins] = planes[10][wins]


def compose(doc, tile, subjects, lit=None):
    held = doc.tiles[tile]
    out = pictures(doc.codec, held).copy()
    for patch in held.patches:
        if patch.kind == MOUTH and patch.subject in subjects:
            planes = planes_of(patch)
            lay_land(out, planes, patch.rect[0], patch.rect[1], planes[0] > 0)
    for patch in held.patches:
        if patch.kind == ROOMS and lit is not None:
            lay_rooms(out, tile, planes_of(patch), lit)
    ranks = {PAIR: np.zeros((POINTS, POINTS), np.uint8), MINIATURE: np.zeros((POINTS, POINTS), np.uint8)}
    ways = quadrants(out[WAYS])
    for kind in (MINIATURE, PAIR):
        for patch in held.patches:
            if patch.kind != kind or patch.subject not in subjects:
                continue
            x0, y0, wide, high = patch.rect
            at = (slice(y0, y0 + high), slice(x0, x0 + wide))
            planes = planes_of(patch)
            rank = planes[-1] if kind == PAIR else planes[0]
            wins = rank > ranks[kind][at]
            ranks[kind][at] = np.maximum(ranks[kind][at], rank)
            if kind == PAIR:
                way_a = ways[0][at]
                wet = np.where(rank > 0, np.maximum(way_a[..., 3], planes[0][..., 3]), way_a[..., 3])
                way_a[wins] = planes[0][wins]
                ways[1][at][wins] = planes[1][wins]
                way_a[..., 3] = wet
                continue
            lay_land(out, planes, x0, y0, wins)
    return out
