from __future__ import annotations

import numpy as np

NAME = "bc3-int"
VERSION = 1
BLOCK = 4
BLOCK_BYTES = 16
ALPHA_CODES = 8
COLOUR_CODES = 4


def blocks_of(pixels):
    pixels = np.asarray(pixels, np.uint8)
    rows, cols = pixels.shape[0], pixels.shape[1]
    if pixels.ndim != 3 or pixels.shape[2] != 4 or rows % BLOCK or cols % BLOCK:
        raise ValueError("bc3 takes RGBA pixels in whole 4 x 4 blocks, not %s" % (pixels.shape,))
    split = pixels.reshape(rows // BLOCK, BLOCK, cols // BLOCK, BLOCK, 4).transpose(0, 2, 1, 3, 4)
    return split.reshape(-1, BLOCK * BLOCK, 4).astype(np.int64)


def pixels_of(blocks, rows, cols):
    split = blocks.reshape(rows // BLOCK, cols // BLOCK, BLOCK, BLOCK, 4).transpose(0, 2, 1, 3, 4)
    return np.ascontiguousarray(split.reshape(rows, cols, 4)).astype(np.uint8)


def to_565(rgb):
    r = (rgb[..., 0] * 31 + 127) // 255
    g = (rgb[..., 1] * 63 + 127) // 255
    b = (rgb[..., 2] * 31 + 127) // 255
    return (r << 11) | (g << 5) | b


def from_565(packed):
    r, g, b = (packed >> 11) & 31, (packed >> 5) & 63, packed & 31
    return np.stack([(r << 3) | (r >> 2), (g << 2) | (g >> 4), (b << 3) | (b >> 2)], -1)


def colour_palette(c0, c1):
    p0, p1 = from_565(c0), from_565(c1)
    return np.stack([p0, p1, (2 * p0 + p1) // 3, (p0 + 2 * p1) // 3], 1)


def alpha_palette(a0, a1):
    codes = [a0, a1] + [((8 - k) * a0 + (k - 1) * a1) // 7 for k in range(2, ALPHA_CODES)]
    eight = np.stack(codes, 1)
    six = np.stack([a0, a1] + [((6 - k) * a0 + (k - 1) * a1) // 5 for k in range(2, 6)]
                   + [np.zeros_like(a0), np.full_like(a0, 255)], 1)
    return np.where((a0 > a1)[:, None], eight, six)


def ends(rgb):
    low, high = rgb.min(1), rgb.max(1)
    inset = (high - low) >> 4
    low, high = low + inset, high - inset
    span = high - low
    lead = np.argmax(span, 1)
    centred = 2 * rgb - (low + high)[:, None, :]
    lead_values = np.take_along_axis(centred, lead[:, None, None], 2)
    against = (centred * lead_values).sum(1)
    flip = against < 0
    first = np.where(flip, low, high)
    second = np.where(flip, high, low)
    return first, second


def nearest(values, palette):
    distance = ((values[:, :, None, :] - palette[:, None, :, :]) ** 2).sum(-1)
    return np.argmin(distance, 2)


def encode_colour(rgb):
    first, second = ends(rgb)
    c0, c1 = to_565(first), to_565(second)
    swap = c0 < c1
    c0, c1 = np.where(swap, c1, c0), np.where(swap, c0, c1)
    index = nearest(rgb, colour_palette(c0, c1))
    index = np.where((c0 == c1)[:, None], 0, index)
    bits = (index.astype(np.uint64) << (2 * np.arange(16, dtype=np.uint64))).sum(1)
    return c0.astype(np.uint16), c1.astype(np.uint16), bits.astype(np.uint32)


def encode_alpha(alpha):
    a0, a1 = alpha.max(1), alpha.min(1)
    palette = alpha_palette(a0, a1)
    index = np.argmin(np.abs(alpha[:, :, None] - palette[:, None, :]), 2)
    bits = (index.astype(np.uint64) << (3 * np.arange(16, dtype=np.uint64))).sum(1)
    return a0.astype(np.uint8), a1.astype(np.uint8), bits


def encode(pixels):
    blocks = blocks_of(pixels)
    a0, a1, alpha_bits = encode_alpha(blocks[..., 3])
    c0, c1, colour_bits = encode_colour(blocks[..., :3])
    out = np.zeros((len(blocks), BLOCK_BYTES), np.uint8)
    out[:, 0], out[:, 1] = a0, a1
    out[:, 2:8] = _le(alpha_bits, 6)
    out[:, 8:10] = _le(c0.astype(np.uint64), 2)
    out[:, 10:12] = _le(c1.astype(np.uint64), 2)
    out[:, 12:16] = _le(colour_bits.astype(np.uint64), 4)
    return out.tobytes()


def _le(values, width):
    values = np.asarray(values, np.uint64)
    return np.stack([((values >> np.uint64(8 * k)) & np.uint64(255)).astype(np.uint8) for k in range(width)], 1)


def _from_le(raw):
    raw = raw.astype(np.uint64)
    return sum(raw[:, k] << np.uint64(8 * k) for k in range(raw.shape[1]))


def decode(data, rows, cols):
    raw = np.frombuffer(data, np.uint8).reshape(-1, BLOCK_BYTES)
    if len(raw) * BLOCK * BLOCK != rows * cols:
        raise ValueError("%d bc3 blocks do not make %d x %d pixels" % (len(raw), rows, cols))
    a0, a1 = raw[:, 0].astype(np.int64), raw[:, 1].astype(np.int64)
    alpha_bits = _from_le(raw[:, 2:8])
    alpha_index = ((alpha_bits[:, None] >> (3 * np.arange(16, dtype=np.uint64))) & np.uint64(7)).astype(np.int64)
    alpha = np.take_along_axis(alpha_palette(a0, a1), alpha_index, 1)
    c0, c1 = _from_le(raw[:, 8:10]).astype(np.int64), _from_le(raw[:, 10:12]).astype(np.int64)
    colour_bits = _from_le(raw[:, 12:16])
    colour_index = ((colour_bits[:, None] >> (2 * np.arange(16, dtype=np.uint64))) & np.uint64(3)).astype(np.int64)
    colour = np.take_along_axis(colour_palette(c0, c1), colour_index[..., None], 1)
    return pixels_of(np.concatenate([colour, alpha[..., None]], -1), rows, cols)
