from __future__ import annotations

import time
import zlib

import numpy as np

from bake.shared import bc3
from bake.far import far_levels_file as flf
from bake.shared import piece_runner, tile_pieces
from bake.shared.tile_pieces import digest_of

PACKED = "far_packed"
ROAD_CHANNELS = {2: 1}
MIP_RULE = ("box 2x2 (sum+2)//4 on the stored bytes, to the last mip the apron holds a whole texel; "
            "the road share of pass 2 is halfway from that box to the strongest of the four")


def box(pixels):
    wide = pixels.astype(np.uint16)
    total = wide[0::2, 0::2] + wide[1::2, 0::2] + wide[0::2, 1::2] + wide[1::2, 1::2]
    return ((total + 2) // 4).astype(np.uint8)


def road_mip(shares):
    strongest = np.maximum.reduce([shares[0::2, 0::2], shares[1::2, 0::2], shares[0::2, 1::2], shares[1::2, 1::2]])
    return ((box(shares).astype(np.uint16) + strongest + 1) // 2).astype(np.uint8)


def mip_chain(level, pixels, road=None):
    chain = [np.asarray(pixels, np.uint8)]
    for _side in flf.mip_sides(level)[1:]:
        above, below = chain[-1], box(chain[-1])
        if road is not None:
            below[..., road] = road_mip(above[..., road])
        chain.append(below)
    return chain


def encode_pass(level, pixels, road=None):
    out = []
    for mip in mip_chain(level, pixels, road):
        pad = flf.blocked(len(mip)) - len(mip)
        out.append(bc3.encode(np.pad(mip, ((0, pad), (0, pad), (0, 0)), mode="edge")))
    return b"".join(out)


def pack_drawn(level, raw):
    side = flf.side_of(level)
    size = side * side * 4
    passes = [np.frombuffer(raw[k * size:(k + 1) * size], np.uint8).reshape(side, side, 4)
              for k in range(level["passes"])]
    return flf.blob_of(level, [encode_pass(level, p, ROAD_CHANNELS.get(k)) for k, p in enumerate(passes)])


def pack_step(levels, drawn, store=None, say=print):
    keys = sorted(drawn)
    names = {key: flf.tile_name(key) for key in keys}
    record = tile_pieces.TileRecords(PACKED, store=store)
    try:
        started = time.monotonic()
        digests = piece_runner.compute(PACKED, keys, lambda key: digest_of(zlib.decompress(drawn[key])))
        dirty = record.plan([names[k] for k in keys], ctx={"encoder": "%s %d" % (bc3.NAME, bc3.VERSION), "format": flf.VERSION, "mips": MIP_RULE},
                            tile_in={names[k]: {"drawn": digests[k]} for k in keys})
        kept = record.kept_bytes([names[k] for k in keys if names[k] not in dirty])
        todo = [k for k in keys if names[k] not in kept]
        say("  far levels: %d drawn tiles compared in %.1f s on %d workers" % (len(keys), time.monotonic() - started, piece_runner.RUNS[-1][2]))
        started = time.monotonic()
        blobs = piece_runner.compute(PACKED, todo, lambda key: pack_drawn(levels[key[0]], zlib.decompress(drawn[key])))
        say("  far levels: %d of %d tiles packed in %.1f s on %d workers" % (len(todo), len(keys), time.monotonic() - started, piece_runner.RUNS[-1][2]))
        replayed = [k for k in keys if k not in blobs]
        say("  far levels (pieces, %s): %s" % (PACKED, tile_pieces.summary(record, {names[k] for k in todo}, replayed)))
        outcomes = {names[k]: blobs[k] for k in todo}
        outcomes.update({names[k]: None for k in replayed})
        started = time.monotonic()
        record.finish(outcomes)
        say("  far levels: %d packed tiles kept in the store in %.1f s" % (len(todo), time.monotonic() - started))
        blobs.update({k: kept[names[k]] for k in replayed})
        return blobs
    finally:
        record.close()
