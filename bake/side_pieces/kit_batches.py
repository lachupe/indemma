import math
import struct

import numpy as np


def kit_size(row):
    return row.get("width", 4.), row.get("height", 4.)


def assemble(records, counts, size):
    tile = np.repeat(np.arange(len(counts)), counts)
    local = records["local"]
    w, h = records["dimensions"].T
    across = records["w"].astype(float) / 100 / np.maximum(w, .001)
    high = records["h"].astype(float) / 100 / np.maximum(h, .001)
    deep = records["deep"]
    yaw = (records["yaw"].astype(float) / 65535 * math.tau).astype(np.float32)
    co, sn = np.cos(yaw), np.sin(yaw)
    poses = np.zeros((len(records), 12), "<f4")
    poses[:, 0], poses[:, 2], poses[:, 5] = co * across, sn * deep, high
    poses[:, 8], poses[:, 10] = -sn * across, co * deep
    poses[:, 3] = records["x"].astype(float) / 65535 * size
    poses[:, 7] = records["z"].astype(float) / 100
    poses[:, 11] = records["y"].astype(float) / 65535 * -size
    groups = records["group"]
    order = np.lexsort((groups, tile))
    grouped = np.r_[True, (np.diff(groups[order]) != 0) | (np.diff(tile[order]) != 0)]
    starts = np.flatnonzero(grouped)
    lengths = np.diff(np.r_[starts, len(order)])
    out = np.empty(len(order) * 13 + len(lengths), "<u4")
    headers = 13 * starts + np.arange(len(starts))
    out[headers] = lengths
    offsets = np.arange(len(order)) - np.repeat(starts, lengths)
    out[np.repeat(headers + 1, lengths) + offsets] = local[order]
    rows = np.repeat(headers + 1 + lengths, lengths) + offsets * 12
    out[rows[:, None] + np.arange(12)] = poses[order].view("<u4")
    cuts = np.searchsorted(tile[order[starts]], np.arange(len(counts) + 1))
    slices = np.r_[headers, len(out)][cuts]
    return [out[a:b].tobytes() for a, b in zip(slices, slices[1:])]


def encode(tiles, rec, deep, frames, first_kit, sizes, size, memo=None):
    at = np.flatnonzero(rec["mesh"] >= first_kit)
    parts = {}
    keys = [None] * len(tiles)
    if len(at):
        selected = rec[at]
        starts = np.asarray([t[2] for t in tiles])
        indices = np.searchsorted(starts, at, side="right") - 1
        data = np.empty(len(at), dtype=[("local", "<u4"), ("group", "<u4"),
                                        ("dimensions", "<f8", 2), ("deep", "<f8")] + [(n, rec.dtype[n]) for n in ("x", "y", "z", "yaw", "w", "h")])
        data["local"] = at - starts[indices]
        r, g, b = selected["rgb"].astype(np.uint32).T
        material = (selected["mesh"].astype(np.uint64) << 24) | (r << 16) | (g << 8) | b
        order = np.lexsort((material, selected["edge"], indices))
        split = ((np.diff(indices[order]) != 0) | (np.diff(selected["edge"][order]) != 0) | (np.diff(material[order]) != 0))
        first = np.r_[0, np.flatnonzero(split) + 1]
        data["group"][order] = np.repeat(data["local"][order[first]], np.diff(np.r_[first, len(at)]))
        data["deep"] = deep[at]
        data["dimensions"] = np.asarray(sizes)[selected["mesh"] - first_kit]
        for field in ("x", "y", "z", "yaw", "w", "h"):
            data[field] = selected[field]
        cuts = np.r_[0, np.flatnonzero(np.diff(indices)) + 1, len(at)]
        for a, end in zip(cuts, cuts[1:]):
            i = indices[a]
            x, y, _, _, frame, storey = tiles[i]
            key = "%s|%d|%d|%d" % (frames[frame], storey, x, y)
            keys[i] = key
            parts[key] = data[a:end]

    def compute(todo):
        if not todo:
            return {}
        rows = [parts[k] for k in todo]
        return dict(zip(todo, assemble(np.concatenate(rows), [len(row) for row in rows], size), strict=True))

    made = compute(parts) if memo is None else memo.by_view("side_batches", parts, compute, struct.pack("<d", size),
                                                           part=128, view=lambda k: parts[k].tobytes(), models_in_view=True)
    if not made:
        return b""
    blocks = [made[k] if k is not None else b"" for k in keys]
    ends = np.cumsum([len(b) for b in blocks])
    if ends[-1] > 0xffffffff:
        raise ValueError("side batch offsets exceed 32 bits")
    return b"KTB1" + struct.pack("<I", len(tiles)) + ends.astype("<u4").tobytes() + b"".join(blocks)
