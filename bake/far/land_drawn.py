from __future__ import annotations

import struct
from compression import zstd
from dataclasses import dataclass

import numpy as np

STEP = "land_drawn"
MINI = "land_drawn.mini"
MINI_BOX = "land_drawn.mini_box"
KINDS = ("land_drawn.code", "land_drawn.ctx", "land_drawn.room", "land_drawn.tile", "land_drawn.tile_in",
         "land_drawn.mini.code", "land_drawn.mini_ctx", "land_drawn.mini_room", MINI, MINI_BOX, "land_drawn.mini_tile_in")
PASSES = 4
TEXEL = 0.25
UNIT = 4
TONE_TEXEL = 2
MARK_TEXEL = 2
MAGIC = b"LDRW\x02"
HEAD = struct.Struct("<5sBBBHH")
LEVEL = 9
WORD_FLOOR = 128
WORD_BITS = 7
ID_BITS = 5
NO_ID = 31
RATIO_AT = 10
RATIO_STEPS = 31.0


@dataclass
class LandDrawn:
    ids: list
    shares: np.ndarray
    facts: np.ndarray
    near: np.ndarray
    far: np.ndarray
    cliff: np.ndarray
    near_bare: np.ndarray | None
    far_bare: np.ndarray | None
    owner: np.ndarray | None
    spots: dict
    told: np.ndarray
    marks_a: np.ndarray
    marks_b: np.ndarray
    stony: np.ndarray
    sheer: np.ndarray | None = None


def _to_linear():
    v = np.arange(256) / 255.0
    return np.where(v <= 0.04045, v / 12.92, ((v + 0.055) / 1.055) ** 2.4)


LINEAR = _to_linear()


def to_srgb(v):
    return np.where(v <= 0.0031308, v * 12.92, 1.055 * np.power(np.maximum(v, 0.0), 1.0 / 2.4) - 0.055)


def to_byte(v):
    return np.clip(np.floor(v * 255.0 + 0.5), 0, 255).astype(np.uint8)


def boxed(values, size):
    h, w = values.shape[0] // size, values.shape[1] // size
    return values.reshape((h, size, w, size) + values.shape[2:]).mean(axis=(1, 3))


def words(texels):
    held = np.clip(texels.astype(np.int64) - WORD_FLOOR, 0, (1 << WORD_BITS) - 1)
    word = held[..., 0] | held[..., 1] << WORD_BITS | held[..., 2] << 2 * WORD_BITS
    ratio = 0.5 + ((word >> RATIO_AT) & 31) / (2.0 * RATIO_STEPS)
    return word & NO_ID, (word >> ID_BITS) & NO_ID, ratio


def shares_of(texels):
    first, second, ratio = words(texels)
    alone = second == NO_ID
    weights = {}
    for layers, weight in ((first, np.where(alone, 1.0, ratio)), (second, 1.0 - ratio)):
        for layer in np.unique(layers):
            if layer != NO_ID:
                weights[int(layer)] = weights.get(int(layer), 0.0) + np.where(layers == layer, weight, 0.0)
    drawn = {layer: boxed(weight, UNIT) for layer, weight in weights.items()}
    ids = sorted(layer for layer, share in drawn.items() if to_byte(share).any())
    h, w = texels.shape[0] // UNIT, texels.shape[1] // UNIT
    return ids, whole_bytes([drawn[layer] for layer in ids], (h, w))


def whole_bytes(shares, shape):
    if not shares:
        return np.zeros((0,) + shape, np.uint8)
    exact = np.stack(shares) * 255.0
    low = np.floor(exact + 1e-9)
    left = (np.floor(exact.sum(0) + 0.5) - low.sum(0)).astype(np.int64)
    order = np.argsort(-(exact - low), axis=0, kind="stable")
    rank = np.empty_like(order)
    np.put_along_axis(rank, order, np.arange(len(shares)).reshape(-1, 1, 1) + np.zeros_like(order), axis=0)
    return np.clip(low + (rank < left), 0, 255).astype(np.uint8)


def reduce(raw, side, tone_texel):
    drawn = np.frombuffer(raw, np.uint8)
    height, rest = divmod(drawn.size, PASSES * 4 * side)
    coarse = int(MARK_TEXEL / TEXEL)
    if rest or not height or side % coarse or height % coarse:
        raise ValueError("land drawn: %d bytes are no %d passes of %d texels a row" % (drawn.size, PASSES, side))
    tone, near, facts, marks = drawn.reshape(PASSES, height, side, 4)
    ids, shares = shares_of(near[..., :3])
    size = int(tone_texel / TEXEL)
    colour = to_srgb(boxed(LINEAR[tone[..., :3]], size))
    held = boxed(marks[..., :1] / 255.0, size)
    said = np.stack([marks[..., 1], marks[..., 3], tone[..., 3], marks[..., 2]], -1) / 255.0
    return LandDrawn(ids, shares, to_byte(boxed(facts / 255.0, UNIT)), to_byte(np.concatenate([colour, held], -1)),
                     to_byte(boxed(said, coarse)), int(tone_texel))


def shapes_of(count, spots, height, width, bare):
    half, mark = height // MARK_TEXEL, width // MARK_TEXEL
    return [("shares", (count, height, width)), ("facts", (height, width, 4)), ("near", (2 * height, 2 * width, 3)), ("far", (height, width, 3)),
            ("cliff", (height, width, 3)), ("told", (half, mark, 4)), ("marks_a", (half, mark, 4)), ("marks_b", (half, mark, 4)), ("stony", (half, mark))] + [
        ("spot", (half, mark))] * spots + ([("near_bare", (2 * height, 2 * width, 3)), ("far_bare", (height, width, 3)), ("owner", (height, width))] if bare else [])


def pack(drawn):
    height, width = drawn.facts.shape[:2]
    bare = drawn.owner is not None
    kinds = sorted(drawn.spots)
    sheer = drawn.sheer is not None
    head = HEAD.pack(MAGIC, bare + 2 * sheer, len(drawn.ids), len(kinds), width, height)
    parts = [head, bytes(drawn.ids), bytes(kinds)]
    spot_of = iter(kinds)
    for name, _shape in shapes_of(len(drawn.ids), len(kinds), height, width, bare):
        part = drawn.spots[next(spot_of)] if name == "spot" else getattr(drawn, name)
        parts.append(np.ascontiguousarray(part).tobytes())
    if sheer:
        parts.append(np.ascontiguousarray(drawn.sheer).tobytes())
    return zstd.compress(b"".join(parts), level=LEVEL)


def unpack(data):
    raw = zstd.decompress(data)
    magic, flags, count, spots, width, height = HEAD.unpack_from(raw)
    if magic != MAGIC:
        raise ValueError("land drawn: a piece of %r, not %r" % (magic, MAGIC))
    at = HEAD.size
    ids = list(raw[at:at + count])
    kinds = list(raw[at + count:at + count + spots])
    at += count + spots
    held = {}
    spot_at = iter(kinds)
    spot_shares = {}
    for name, shape in shapes_of(count, spots, height, width, bool(flags & 1)):
        size = int(np.prod(shape))
        part = np.frombuffer(raw, np.uint8, size, at).reshape(shape)
        if name == "spot":
            spot_shares[next(spot_at)] = part
        else:
            held[name] = part
        at += size
    sheer = None
    if flags & 2:
        sheer = np.frombuffer(raw, np.uint8, height * width, at).reshape(height, width)
        at += height * width
    if at != len(raw):
        raise ValueError("land drawn: %d bytes left over" % (len(raw) - at))
    return LandDrawn(ids, held["shares"], held["facts"], held["near"], held["far"], held["cliff"], held.get("near_bare"), held.get("far_bare"),
                     held.get("owner"), spot_shares, held["told"], held["marks_a"], held["marks_b"], held["stony"], sheer)
