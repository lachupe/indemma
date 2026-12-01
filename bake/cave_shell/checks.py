"""The rules any correct shell holds, on any map: every room's middle and every walking line in the hollow, a rock rib where rooms touch
with no exit, no wall running along a cell line."""
from __future__ import annotations

import json
import struct

import numpy as np

from bake.cave_shell import packing
from bake.cave_shell.field import segment
from bake.cave_shell.rooms import CELL

MIDDLE_DEEP = 1.0     # units the hollow reaches round a room's middle, at least
LINE_CLEAR = 1.0      # units of hollow either side of a walking line, at least
RIB_LEAST = 1.2       # units of rock across a rib, at least
CROSSING = 3.0        # units either side of a walking line that may open a rib it crosses
RIB_HELD = 0.75       # share of a crossed rib, off the crossing, that stays rock
ON_LINE = 0.3         # units: an outline point this near a cell line, running along it


def along(ax, ay, bx, by, step=0.25):
    n = max(2, int(np.hypot(bx - ax, by - ay) / step) + 1)
    t = np.linspace(0, 1, n)
    return ax + (bx - ax) * t, ay + (by - ay) * t


def check(field, loops):
    """{rule: [what breaks it]} and the counts for field (a StoreyField) and its outline loops."""
    bad = {"middle": [], "walk": [], "rib": []}
    for r in field.members:
        d = float(field(np.array([r.centre[0]]), np.array([r.centre[1]]))[0])
        if d > -MIDDLE_DEEP:
            bad["middle"].append("%s %s (%.2f)" % (r.id, r.name, d))
    for line in field.lines:
        x, y = along(*line)
        worst = float(field(x, y).max())
        if worst > -LINE_CLEAR:
            bad["walk"].append("%.0f,%.0f -> %.0f,%.0f (%.2f)" % (*line, worst))
    rooms = field.place.rooms
    for a, b, side in field.ribs:
        # An exit always stays walkable: where another room's walking line crosses this rib, the rib may open for it and nowhere else.
        sx, sy = along(*side, step=0.1)
        crossed = np.zeros(sx.shape, bool)
        for line in field.lines:
            crossed |= segment(sx, sy, *line) < CROSSING
        if crossed.any():
            left = field(sx[~crossed], sy[~crossed]) > 0
            if not len(left) or float(left.mean()) < RIB_HELD:
                bad["rib"].append("%s|%s (%.2f of the side off the crossing is rock)" % (a, b, float(left.mean()) if len(left) else 0.0))
            continue
        x, y = along(*rooms[a].centre, *rooms[b].centre)
        rock = float((field(x, y) > 0).sum()) * float(np.hypot(x[1] - x[0], y[1] - y[0]))
        if rock < RIB_LEAST:
            bad["rib"].append("%s|%s (%.2f)" % (a, b, rock))
    points = on_line = 0
    for lp in loops:
        tx, ty = np.roll(lp[:, 0], -1) - np.roll(lp[:, 0], 1), np.roll(lp[:, 1], -1) - np.roll(lp[:, 1], 1)
        size = np.maximum(np.hypot(tx, ty), 1e-9)
        ox = np.abs(((lp[:, 0] - CELL / 2) / CELL - np.round((lp[:, 0] - CELL / 2) / CELL)) * CELL)
        oy = np.abs(((lp[:, 1] - CELL / 2) / CELL - np.round((lp[:, 1] - CELL / 2) / CELL)) * CELL)
        points += len(lp)
        on_line += int((((ox < ON_LINE) & (np.abs(tx / size) < 0.2)) | ((oy < ON_LINE) & (np.abs(ty / size) < 0.2))).sum())
    return bad, {"rooms": len(field.members), "ways": len(field.lines), "ribs": len(field.ribs), "blocks": len(field.blocks),
                 "loops": len(loops), "on_cell_line": round(100.0 * on_line / max(points, 1), 1)}


# FIX.657: the file as the game reads it (CaveShellFile).

FIELD_HEAD = 16       # a room map's u32 id, u16 columns, u16 rows, f32 west, f32 north (packing.pack_fields())
FORMATION_HEAD = 18   # a formations section's room: u32 id, f32 x, z, floor, u16 pieces (packing.pack_formations())
PIECE = 10


def tile_fault(raw: bytes, point_bytes: int = packing.POINT_BYTES) -> str:
    """Why a tile's (or a secret patch's) bytes would not read whole as CaveShellFile.decode_tile() reads them, "" when they do."""
    at = 0
    while at < len(raw):
        if at + 21 > len(raw):
            return "a batch's head runs past its tile's end"
        points, count = struct.unpack_from("<II", raw, at + 1)
        if points <= 0 or points > 0xFFFF or count % 3:
            return "a batch with no points, too many, or a broken triangle"
        end = at + 21 + points * point_bytes + count * 2
        if end > len(raw):
            return "a batch's points or triangles run past its tile's end"
        low = np.frombuffer(raw, np.uint8, count, at + 21 + points * point_bytes).astype(np.int64)
        high = np.frombuffer(raw, np.uint8, count, at + 21 + points * point_bytes + count).astype(np.int64)
        if count and int((np.cumsum(low | high << 8) & 0xFFFF).max()) >= points:
            return "a batch's triangles name points it does not have"
        at = end
    return ""


def fields_fault(raw: bytes) -> str:
    """Why a frame's block of room maps would not read whole (CaveShellFile.read_fields()), "" when it does."""
    if len(raw) < 4:
        return "a fields block with no count"
    at = 4
    for _ in range(struct.unpack_from("<I", raw, 0)[0]):
        if at + FIELD_HEAD > len(raw):
            return "a room map's head runs past its block's end"
        room, columns, rows = struct.unpack_from("<IHH", raw, at)
        at += FIELD_HEAD + columns * rows * 3
        if at + 2 > len(raw):
            return "a room map's cells run past its block's end"
        at += 2 + struct.unpack_from("<H", raw, at)[0] * PIECE
        if at > len(raw):
            return "a room map's formations run past its block's end"
        if columns < 2 or rows < 2:
            return "a room map smaller than 2 by 2 cells (room %d)" % room
    return "" if at == len(raw) else "a fields block with bytes past its last room"


def formations_fault(raw: bytes, kinds: int) -> str:
    """Why a formations section would not read whole (CaveFormationDraw.read_tile()), "" when it does."""
    if len(raw) < 2:
        return "a formations section with no count"
    at = 2
    for _ in range(struct.unpack_from("<H", raw, 0)[0]):
        if at + FORMATION_HEAD > len(raw):
            return "a room's formations head runs past their section's end"
        count = struct.unpack_from("<H", raw, at + 16)[0]
        if at + FORMATION_HEAD + count * PIECE > len(raw):
            return "a room's formations run past their section's end"
        if any(raw[at + FORMATION_HEAD + k * PIECE] >= kinds for k in range(count)):
            return "a formation of a kind the header does not name"
        at += FORMATION_HEAD + count * PIECE
    return "" if at == len(raw) else "a formations section with bytes past its last room"


def read_header(path):
    """(header, where the sections start, the file's bytes) of a cave_shell.bin."""
    with open(path, "rb") as handle:
        data = handle.read()
    if data[:4] not in (packing.MAGIC, packing.OLD_MAGIC):
        raise ValueError("%s is not a shell file" % path)
    length = struct.unpack_from("<I", data, 4)[0]
    return json.loads(data[8:8 + length]), 8 + length, data


def file_faults(path):
    """Every way the game would fail to read a cave_shell.bin whole, as "frame what: why": each section inside the file and unpacking to
    the size its header gives, each tile, secret patch, formations section and fields block reading to its end and no further, no
    room map smaller than 2 by 2 cells. [] for a sound file."""
    from compression import zstd
    header, start, data = read_header(path)
    point_bytes = packing.POINT_BYTES if data[:4] == packing.MAGIC else packing.OLD_POINT_BYTES
    kinds = len(header.get("formations", []))
    out = []

    def section(frame, what, row):
        offset, packed, size = (int(v) for v in row)
        if start + offset + packed > len(data):
            out.append("%s %s: a section past the file's end" % (frame, what))
            return None
        try:
            raw = zstd.decompress(data[start + offset:start + offset + packed])
        except Exception as error:     # noqa: BLE001 -- any failure to unpack is the fault
            out.append("%s %s: does not unpack (%s)" % (frame, what, error))
            return None
        if len(raw) != size:
            out.append("%s %s: unpacks to %d bytes, its header says %d" % (frame, what, len(raw), size))
            return None
        return raw

    for frame, row in header.get("frames", {}).items():
        for storey, cells in row.get("storeys", {}).items():
            for cell, at in cells.items():
                raw = section(frame, "tile %s %s" % (storey, cell), at)
                if raw is not None and tile_fault(raw, point_bytes):
                    out.append("%s tile %s %s: %s" % (frame, storey, cell, tile_fault(raw, point_bytes)))
        for key, patch in row.get("secrets", {}).items():
            raw = section(frame, "secret " + key, patch["block"])
            if raw is not None and tile_fault(raw, point_bytes):
                out.append("%s secret %s: %s" % (frame, key, tile_fault(raw, point_bytes)))
        for storey, cells in row.get("formations", {}).items():
            for cell, at in cells.items():
                raw = section(frame, "formations %s %s" % (storey, cell), at)
                if raw is not None and formations_fault(raw, kinds):
                    out.append("%s formations %s %s: %s" % (frame, storey, cell, formations_fault(raw, kinds)))
        raw = section(frame, "fields", row["fields"])
        if raw is not None and fields_fault(raw):
            out.append("%s fields: %s" % (frame, fields_fault(raw)))
    return out


if __name__ == "__main__":
    import os
    import sys
    path = os.path.join(sys.argv[1] if len(sys.argv) > 1 else "data/world", "cave_shell.bin")
    faults = file_faults(path)
    print("cave_shell.bin: %d faults" % len(faults))
    for line in faults[:20]:
        print("  " + line)
    sys.exit(1 if faults else 0)
