from __future__ import annotations

import struct

from bake.floor_pictures import kinds


def levels(width, height, least_side):
    out = [(width, height)]
    while min(out[-1]) // 2 >= least_side:
        out.append((max(1, out[-1][0] // 2), max(1, out[-1][1] // 2)))
    return out


def pack_row(layout, digest, offset, length, width, height, flags, mips, slots):
    row = bytearray(layout["row_size"])
    at = layout["row"]
    row[at["digest"]:at["digest"] + layout["digest_bytes"]] = digest
    struct.pack_into("<II", row, at["offset"], offset, length)
    struct.pack_into("<HHHB", row, at["width"], width, height, flags, mips)
    for index, (kind, colour) in enumerate(slots):
        base = at["slots"] + index * layout["slot_size"]
        struct.pack_into("<h", row, base + layout["slot"]["kind"], kind)
        row[base + layout["slot"]["colour"]:base + layout["slot"]["colour"] + 4] = bytes(colour)
    return bytes(row)


def unpack_row(layout, row):
    at = layout["row"]
    offset, length = struct.unpack_from("<II", row, at["offset"])
    width, height, flags, mips = struct.unpack_from("<HHHB", row, at["width"])
    slots = []
    for index in range(layout["slot_count"]):
        base = at["slots"] + index * layout["slot_size"]
        (kind,) = struct.unpack_from("<h", row, base + layout["slot"]["kind"])
        colour = tuple(row[base + layout["slot"]["colour"]:base + layout["slot"]["colour"] + 4])
        slots.append((kind, colour))
    return {"digest": bytes(row[:layout["digest_bytes"]]), "offset": offset, "length": length, "width": width, "height": height,
            "flags": flags, "mips": mips, "slots": slots}


def pack_file(rows, pictures, layout=None):
    layout = layout or kinds.layout()
    ordered = sorted(zip(rows, pictures, strict=False), key=lambda pair: pair[0][0])
    table_end = layout["header_size"] + len(ordered) * layout["row_size"]
    table, blobs, length = [], [], 0
    for (digest, width, height, flags, mips, slots), blob in ordered:
        table.append(pack_row(layout, digest, table_end + length if blob else 0, len(blob), width, height, flags, mips, slots))
        blobs.append(blob)
        length += len(blob)
    head = layout["magic"].encode("ascii") + struct.pack("<II", layout["version"], len(ordered))
    return head + b"".join(table) + b"".join(blobs)
