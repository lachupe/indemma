"""The byte layout of floor_pictures.bin (PERF.214, contract point 7), held by data/floor_pictures_layout.json alone.

The game reads that file's numbers (FloorPictures); the bake step's writer must take them from the same file. The row
packer below is the reference: a writer that packs differently fails the same checks."""
import json
import os
import struct
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
with open(os.path.join(ROOT, "data", "floor_pictures_layout.json"), encoding="utf-8") as handle:
    LAYOUT = json.load(handle)


def pack_row(digest: bytes, offset: int, length: int, width: int, height: int, flags: int, mips: int, slots) -> bytes:
    row = bytearray(LAYOUT["row_size"])
    at = LAYOUT["row"]
    row[at["digest"]:at["digest"] + LAYOUT["digest_bytes"]] = digest
    struct.pack_into("<II", row, at["offset"], offset, length)
    struct.pack_into("<HHHB", row, at["width"], width, height, flags, mips)
    for index, (kind, colour) in enumerate(slots):
        base = at["slots"] + index * LAYOUT["slot_size"]
        struct.pack_into("<h", row, base + LAYOUT["slot"]["kind"], kind)
        row[base + LAYOUT["slot"]["colour"]:base + LAYOUT["slot"]["colour"] + 4] = bytes(colour)
    return bytes(row)


def pack_file(rows, pictures) -> bytes:
    ordered = sorted(zip(rows, pictures), key=lambda pair: pair[0][0])
    table_end = LAYOUT["header_size"] + len(ordered) * LAYOUT["row_size"]
    table = b""
    blobs = b""
    for (digest, width, height, flags, mips, slots), blob in ordered:
        table += pack_row(digest, table_end + len(blobs) if blob else 0, len(blob), width, height, flags, mips, slots)
        blobs += blob
    head = LAYOUT["magic"].encode("ascii") + struct.pack("<II", LAYOUT["version"], len(ordered))
    return head + table + blobs


def unpack_row(row: bytes) -> dict:
    at = LAYOUT["row"]
    offset, length = struct.unpack_from("<II", row, at["offset"])
    width, height, flags, mips = struct.unpack_from("<HHHB", row, at["width"])
    slots = []
    for index in range(LAYOUT["slot_count"]):
        base = at["slots"] + index * LAYOUT["slot_size"]
        kind, = struct.unpack_from("<h", row, base + LAYOUT["slot"]["kind"])
        colour = tuple(row[base + LAYOUT["slot"]["colour"]:base + LAYOUT["slot"]["colour"] + 4])
        slots.append((kind, colour))
    return {"digest": row[:LAYOUT["digest_bytes"]], "offset": offset, "length": length, "width": width, "height": height,
            "flags": flags, "mips": mips, "slots": slots}


def levels(width: int, height: int, least_side: int):
    out = [(width, height)]
    while min(out[-1]) // 2 >= least_side:
        out.append((max(1, out[-1][0] // 2), max(1, out[-1][1] // 2)))
    return out


class TheLayout(unittest.TestCase):
    def test_the_numbers_of_the_contract(self):
        self.assertEqual(LAYOUT["magic"], "FLP1")
        self.assertEqual(LAYOUT["header_size"], 12)
        self.assertEqual(LAYOUT["row_size"], 80)
        self.assertEqual(LAYOUT["digest_bytes"], 16)
        self.assertEqual(LAYOUT["slot_size"], 12)
        self.assertEqual(LAYOUT["slot_count"], 4)
        self.assertEqual(LAYOUT["kind_none"], -1)
        self.assertEqual(LAYOUT["flags"], {"where": 1, "shade": 2, "where_gb_are_grounds": 4, "where_a_is_land_share": 8,
                                           "where_b_is_land_share": 16})

    def test_the_fields_fill_a_row_without_overlap(self):
        at = LAYOUT["row"]
        spans = [(at["digest"], LAYOUT["digest_bytes"]), (at["offset"], 4), (at["length"], 4), (at["width"], 2), (at["height"], 2),
                 (at["flags"], 2), (at["mips"], 1), (at["free"], 1), (at["slots"], LAYOUT["slot_count"] * LAYOUT["slot_size"])]
        end = 0
        for start, size in spans:
            self.assertEqual(start, end)
            end = start + size
        self.assertEqual(end, LAYOUT["row_size"])
        slot = LAYOUT["slot"]
        self.assertEqual([slot["kind"], slot["free_short"], slot["colour"], slot["free"]], [0, 2, 4, 8])
        self.assertEqual(slot["free"] + 4, LAYOUT["slot_size"])

    def test_a_row_survives_the_packing(self):
        slots = [(3, (10, 20, 30, 255)), (-1, (0, 0, 0, 0)), (7, (255, 128, 1, 255)), (0, (1, 2, 3, 255))]
        digest = bytes(range(16))
        row = pack_row(digest, 1234, 567, 128, 96, 3, 4, slots)
        self.assertEqual(len(row), LAYOUT["row_size"])
        got = unpack_row(row)
        self.assertEqual((got["digest"], got["offset"], got["length"], got["width"], got["height"], got["flags"], got["mips"]),
                         (digest, 1234, 567, 128, 96, 3, 4))
        self.assertEqual(got["slots"], slots)

    def test_rows_are_sorted_by_digest_and_offsets_count_from_the_file_start(self):
        slots = [(-1, (0, 0, 0, 0))] * 4
        rows = [(bytes([9]) * 16, 128, 128, 1, 4, slots), (bytes([1]) * 16, 128, 128, 3, 4, slots), (bytes([5]) * 16, 64, 64, 0, 3, slots)]
        blobs = [b"aaaa", b"bbbbbb", b""]
        data = pack_file(rows, blobs)
        self.assertEqual(data[:4], b"FLP1")
        self.assertEqual(struct.unpack_from("<II", data, 4), (1, 3))
        table = [unpack_row(data[12 + index * 80:12 + (index + 1) * 80]) for index in range(3)]
        self.assertEqual([row["digest"][0] for row in table], [1, 5, 9])
        self.assertEqual(data[table[0]["offset"]:table[0]["offset"] + table[0]["length"]], b"bbbbbb")
        self.assertEqual(data[table[2]["offset"]:table[2]["offset"] + table[2]["length"]], b"aaaa")
        self.assertEqual((table[1]["flags"], table[1]["length"], table[1]["offset"]), (0, 0, 0))

    def test_mips_go_down_to_sixteen_texels_on_the_short_side(self):
        self.assertEqual(levels(128, 128, LAYOUT["mip_least_side"]), [(128, 128), (64, 64), (32, 32), (16, 16)])
        self.assertEqual(levels(256, 32, LAYOUT["mip_least_side"]), [(256, 32), (128, 16)])
        self.assertEqual(levels(32, 32, LAYOUT["mip_least_side"]), [(32, 32), (16, 16)])
        self.assertEqual(LAYOUT["neutral_shade"], 128)


if __name__ == "__main__":
    unittest.main()
