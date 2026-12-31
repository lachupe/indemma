"""The rules any correct shell holds, on any map: every room's middle and every walking line in the hollow, a rock rib where rooms touch
with no exit, no wall running along a cell line."""
from __future__ import annotations

import struct

import numpy as np

from bake.tiles import pack
from bake.cave_shell.field import segment
from bake.cave_shell import worked
from bake.cave_shell.rooms import CELL

MIDDLE_DEEP = 1.0     # units the hollow reaches round a room's middle, at least
LINE_CLEAR = 1.0      # units of hollow either side of a walking line, at least
RIB_LEAST = 1.2       # units of rock across a rib, at least
RIB_WORKED = 2 * worked.WALL   # the same between two rooms of worked stone, whose walls stand upright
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
        least = RIB_WORKED - 0.25 if worked.keeps_size(rooms[a]) or worked.keeps_size(rooms[b]) else RIB_LEAST
        if rock < least - 1e-9:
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


FIELD_HEAD = 16
FORMATION_HEAD = 18
PIECE = 10


def fields_fault(raw: bytes) -> str:
    """Why a frame's block of room maps would not read whole (CaveRoomField.read_fields()), "" when it does."""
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


def layers_fault(raw, expected: int) -> str:
    """Why a batch does not carry the header's layer bytes, "" when it does."""
    try:
        geometry = pack.read_tile(raw).get(pack.GEOMETRY)
    except (ValueError, struct.error):
        return ""
    if not geometry:
        return ""
    for batch in geometry[1]:
        if batch["layers"].shape[1] != expected:
            return "a batch with %d layer bytes, the header says %d" % (batch["layers"].shape[1], expected)
    return ""


def file_faults(path):
    """Every way the game would fail to read a cave_shell.bin whole, as "frame what: why": each section inside the file and unpacking to
    the size its header gives, each tile, secret patch, formations section and fields block reading to its end and no further, no
    room map smaller than 2 by 2 cells. [] for a sound file."""
    header, start, data = pack.read_store(path)
    kinds = len(header.get("formations", []))
    expected = int(header["layer_bytes"]) if "layer_bytes" in header else None
    out = []

    def section(frame, what, row):
        try:
            return pack.section(data, start, row)
        except Exception as error:     # noqa: BLE001
            out.append("%s %s: %s" % (frame, what, error))
            return None

    def tile_fault(raw):
        why = pack.tile_fault(raw)
        return why if why or expected is None else layers_fault(raw, expected)

    for frame, row in header.get("frames", {}).items():
        for storey, cells in row.get("storeys", {}).items():
            for cell, at in cells.items():
                raw = section(frame, "tile %s %s" % (storey, cell), at)
                if raw is not None and tile_fault(raw):
                    out.append("%s tile %s %s: %s" % (frame, storey, cell, tile_fault(raw)))
        for key, patch in row.get("secrets", {}).items():
            raw = section(frame, "secret " + key, patch["block"])
            if raw is not None and tile_fault(raw):
                out.append("%s secret %s: %s" % (frame, key, tile_fault(raw)))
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
