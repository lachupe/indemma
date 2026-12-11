from __future__ import annotations

import numpy as np

from bake.shared import bc3
from bake.far import far_levels_file as flf
from bake.shared import tile_pieces
from bake.shared.tile_pieces import digest_of

PACKED = "far_packed"


def tile_name(key):
    return "%d_%d_%d" % key


MIP_RULE = "box 2x2 (sum+2)//4 on the stored bytes, to the last mip the apron holds a whole texel"


def box(pixels):
    wide = pixels.astype(np.uint16)
    total = wide[0::2, 0::2] + wide[1::2, 0::2] + wide[0::2, 1::2] + wide[1::2, 1::2]
    return ((total + 2) // 4).astype(np.uint8)


def mip_chain(level, pixels):
    chain = [np.asarray(pixels, np.uint8)]
    for _side in flf.mip_sides(level)[1:]:
        chain.append(box(chain[-1]))
    return chain


def encode_pass(level, pixels):
    out = []
    for mip in mip_chain(level, pixels):
        pad = flf.blocked(len(mip)) - len(mip)
        out.append(bc3.encode(np.pad(mip, ((0, pad), (0, pad), (0, 0)), mode="edge")))
    return b"".join(out)


def pack_drawn(level, raw):
    side = flf.side_of(level)
    size = side * side * 4
    passes = [np.frombuffer(raw[k * size:(k + 1) * size], np.uint8).reshape(side, side, 4)
              for k in range(level["passes"])]
    return flf.blob_of(level, [encode_pass(level, p) for p in passes])


def pack_step(levels, drawn, store=None, say=print):
    keys = sorted(drawn)
    names = {key: tile_name(key) for key in keys}
    record = tile_pieces.TileRecords(PACKED, store=store)
    try:
        dirty = record.plan([names[k] for k in keys], ctx={"encoder": "%s %d" % (bc3.NAME, bc3.VERSION), "format": flf.VERSION, "mips": MIP_RULE},
                            tile_in={names[k]: {"drawn": digest_of(drawn[k])} for k in keys})
        kept = record.kept_bytes([names[k] for k in keys if names[k] not in dirty])
        todo = [k for k in keys if names[k] not in kept]
        blobs = {k: pack_drawn(levels[k[0]], drawn[k]) for k in todo}
        replayed = [k for k in keys if k not in blobs]
        say("  far levels (pieces, %s): %s" % (PACKED, tile_pieces.summary(record, {names[k] for k in todo}, replayed)))
        outcomes = {names[k]: blobs[k] for k in todo}
        outcomes.update({names[k]: None if record.source == PACKED else kept[names[k]] for k in replayed})
        record.finish(outcomes)
        blobs.update({k: kept[names[k]] for k in replayed})
        return blobs
    finally:
        record.close()
