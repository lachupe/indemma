from __future__ import annotations

import math
import struct

import numpy as np

from bake.side_chunks import banks
from bake.side_chunks.table import BANK

F32 = np.float32
MAGIC = b"SCT1"
KIT = "kit:"
TREE = "tree"
CLOSES = 1
TREE_ROW = 2
LINEAR_ROW = 4
LINEAR = ("wall", "fence", "log", "limb", "wall_broken", "fence_fallen", "ruin_run", "ruin_breach", "ruin_run_numenorean")
TREES = ("tree_broadleaf", "tree_broadleaf_b", "tree_broadleaf_c", "tree_broadleaf_d",
         "tree_broadleaf", "tree_broadleaf_b", "tree_broadleaf_c", "tree_broadleaf_d",
         "tree_broadleaf", "tree_broadleaf_b", "tree_broadleaf_c", "tree_broadleaf_d", "tree_pine", "tree_pine_b", "tree_pine_c", "tree_pine")
LEAST_SPREAD = 1.0
ROW = np.dtype([("mesh", "<u2"), ("role", "<u2"), ("edge", "<u2"), ("flags", "u1"), ("tree", "u1"), ("x", "<f4"), ("y", "<f4"), ("z", "<f4"),
                ("yaw", "<f4"), ("w", "<u2"), ("h", "<u2"), ("rgb", "u1", 3), ("pad", "u1"), ("pick", "<i8"), ("land", "<f8"),
                ("nearest", "<f4")])
EDGE = np.dtype([("across", "<f4", 3), ("flags", "u1")])
BANK_HEAD = np.dtype([("edge", "<u2"), ("own", "<u4"), ("vertices", "<u4"), ("indices", "<u4")])
KIT_HEAD = np.dtype([("edge", "<u2"), ("mesh", "<u2"), ("look", "<u2"), ("tone", "u1"), ("count", "<u4")])
KIT_LINE = np.dtype([("edge", "<u2"), ("sum", "<f4", 3), ("count", "<u4"), ("z", "<f4", 3), ("x", "<f4", 3), ("lo", "<f8"), ("hi", "<f8")])


def wrap(n):
    return (n + (1 << 63)) % (1 << 64) - (1 << 63)


def tree_of(x, y):
    n = math.floor(x * 8.0) * 73856093 ^ math.floor(y * 8.0) * 19349663
    return (n ^ (n >> 13)) % len(TREES)


def tree_seed(x, y):
    return math.floor(x * 8.0) * 7919 + math.floor(y * 8.0) * 104729


def spot_pick(x, y):
    n = math.floor(x * 4.0) * 73856093 ^ math.floor(y * 4.0) * 19349663
    return wrap(n ^ (n >> 13))


def across_of(points):
    if len(points) < 2:
        return (0.0, 0.0, 0.0)
    pts = np.asarray(points, F32)
    mean = np.zeros(2, F32)
    for point in pts:
        mean = (mean + point).astype(F32)
    mean = (mean / F32(len(pts))).astype(F32)
    xx = xz = zz = 0.0
    for point in pts:
        d = (point - mean).astype(F32)
        xx += float(d[0]) * float(d[0])
        xz += float(d[0]) * float(d[1])
        zz += float(d[1]) * float(d[1])
    angle = 0.5 * math.atan2(2.0 * xz, xx - zz)
    along = np.asarray([math.cos(angle), math.sin(angle)], F32)
    lo, hi = math.inf, -math.inf
    for point in pts:
        d = (point - mean).astype(F32)
        at = float(F32(d[0] * along[0] + d[1] * along[1]))
        lo, hi = min(lo, at), max(hi, at)
    if hi - lo < LEAST_SPREAD:
        return (0.0, 0.0, 0.0)
    return (float(-along[1]), 0.0, float(along[0]))


def nearest(points, place):
    if len(points) == 0:
        return math.inf
    pts = np.asarray(points, F32)
    dx = (pts[:, 0] - F32(place[0])).astype(F32)
    dy = (pts[:, 1] - F32(place[1])).astype(F32)
    return float(np.min(np.sqrt(dx * dx + dy * dy)))


class Names:
    def __init__(self):
        self.list, self.index = [], {}

    def of(self, name):
        if name not in self.index:
            self.index[name] = len(self.list)
            self.list.append(name)
        return self.index[name]


def _world(table, tile, at):
    size = table.size
    rec = table.rec[at]
    x = tile.x * size + int(rec["x"]) / 65535.0 * size
    y = tile.y * size + int(rec["y"]) / 65535.0 * size
    return x, y, int(rec["z"]) / 100.0


def _local(table, tile, at, origin):
    x, y, z = _world(table, tile, at)
    return F32(x - origin[0] * table.size), F32(z), F32(-(y - origin[1] * table.size))


def line_facts(table, tile):
    courses, openings = {}, []
    size = table.size
    for dy in (-1, 0, 1):
        for dx in (-1, 0, 1):
            other = table.neighbour(tile, dx, dy)
            if other is None:
                continue
            own = dx == 0 and dy == 0
            for at in other.records():
                role = int(table.role_of[at])
                opening = bool(table.opening[role])
                if not opening and not (own and table.course[role]):
                    continue
                rec = table.rec[at]
                place = (float(F32((dx + int(rec["x"]) / 65535.0) * size)), float(F32(-(dy + int(rec["y"]) / 65535.0) * size)))
                if opening:
                    openings.append(place)
                else:
                    courses.setdefault(int(rec["edge"]), []).append(place)
    return courses, openings


def make(table, tile, land):
    names, edges = Names(), Names()
    world_land = land is not None and tile.frame == 0 and tile.storey == 0
    origin = (tile.x, tile.y)
    size = table.size
    courses, openings = line_facts(table, tile)
    rows, kit_records, across = [], [], {}
    for at in tile.records():
        edge = int(table.rec["edge"][at])
        if not table.closed(edge):
            continue
        mesh = str(table.mesh_of[at])
        if mesh == BANK:
            continue
        if mesh.startswith(KIT):
            kit_records.append(at)
            continue
        rec = table.rec[at]
        x, y, _ = _world(table, tile, at)
        lx, ly, lz = _local(table, tile, at, origin)
        row = np.zeros(1, ROW)[0]
        row["mesh"] = names.of(mesh)
        row["role"] = names.of(table.roles[int(table.role_of[at])])
        row["edge"] = edges.of(table.edges[edge])
        flags = CLOSES if int(rec["role"]) & 0x80 else 0
        if mesh == TREE:
            flags |= TREE_ROW
            row["tree"] = tree_of(x, y)
            row["pick"] = tree_seed(x, y)
        elif mesh in LINEAR:
            flags |= LINEAR_ROW
        else:
            row["pick"] = spot_pick(x, y)
        row["flags"] = flags
        row["x"], row["y"], row["z"] = lx, ly, lz
        row["yaw"] = F32(int(rec["yaw"]) / 65535.0 * math.tau)
        row["w"], row["h"] = rec["w"], rec["h"]
        row["rgb"] = rec["rgb"]
        row["nearest"] = nearest(openings, (lx, lz))
        if edge not in across:
            across[edge] = across_of(courses.get(edge, []))
        rows.append(row)
    rows = np.asarray(rows, ROW) if rows else np.zeros(0, ROW)
    if world_land and len(rows):
        rows["land"] = land.at(rows["x"].astype(np.float64) + tile.x * size, rows["z"].astype(np.float64) - tile.y * size)
    else:
        rows["land"] = math.nan
    edge_rows = {}
    for edge in across:
        edge_rows[edges.of(table.edges[edge])] = (across[edge], int(table.flags[edge]))
    bank_parts = make_banks(table, tile, land if world_land else None, edges)
    kit_groups, kit_lines = make_kits(table, tile, kit_records, names, edges)
    for edge_key in edges.list:
        index = edges.index[edge_key]
        if index not in edge_rows:
            edge = table.edge_index[edge_key]
            edge_rows[index] = ((0.0, 0.0, 0.0), int(table.flags[edge]))
    return encode(names.list, edges.list, edge_rows, rows, bank_parts, kit_groups, kit_lines)


def make_banks(table, tile, land, edges):
    size = table.size
    found = []
    for dy in (-1, 0, 1):
        for dx in (-1, 0, 1):
            other = table.neighbour(tile, dx, dy)
            if other is None or other.count <= 0:
                continue
            for at in (table.bank_records(other) if other is tile else table.reaching_banks(tile, other)):
                if str(table.mesh_of[at]) != BANK:
                    continue
                edge = int(table.rec["edge"][at])
                if table.closed(edge):
                    found.append((other, at, edge))
    by_edge = {}
    for other, at, edge in found:
        by_edge.setdefault(edge, []).append((other, at))
    if land is not None:
        east, south = tile.x * size, -tile.y * size
        reader = lambda px, pz: land.at(np.asarray(px, np.float64) + east, np.asarray(pz, np.float64) + south)
    else:
        reader = lambda px, pz: np.full(np.shape(px), np.nan)
    parts = []
    for edge, members in by_edge.items():
        centres, widths, heights, tints, own = [], [], [], [], 0
        for other, at in members:
            lx, ly, lz = _local(table, other, at, (tile.x, tile.y))
            if other is tile:
                own += 1
            rec = table.rec[at]
            centres.append((lx, ly, lz))
            widths.append(F32(int(rec["w"]) / 100.0))
            heights.append(F32(int(rec["h"]) / 100.0))
            tints.append(banks.colour8(*(int(c) for c in rec["rgb"])))
        if own == 0:
            continue
        made = banks.arrays_of(centres, widths, heights, tints, (0.0, -size, size, size), (F32(tile.x * size), F32(tile.y * size)), reader)
        parts.append((edges.of(table.edges[edge]), own, made))
    return parts


def make_kits(table, tile, records, names, edges):
    groups, lines = [], {}
    if not records:
        return groups, lines
    block = table.kit_block(tile)
    selected = np.zeros(tile.count, bool)
    selected[np.asarray(records) - tile.first] = True
    cursor = 0
    while cursor < len(block):
        count = struct.unpack_from("<I", block, cursor)[0]
        indices = np.frombuffer(block, "<u4", count, cursor + 4)
        start = cursor + 4 + count * 4
        cursor = start + count * 48
        poses = np.frombuffer(block, "<f4", count * 12, start).reshape(count, 12)
        take = [i for i in range(count) if selected[int(indices[i])]]
        if not take:
            continue
        for i in take:
            selected[int(indices[i])] = False
        first = tile.first + int(indices[take[0]])
        edge = table.edges[int(table.rec["edge"][first])]
        rgb = table.rec["rgb"][first]
        rows = poses[take]
        roles = []
        for i in take:
            at = tile.first + int(indices[i])
            roles.append(names.of(table.roles[int(table.role_of[at])]))
            add_line(lines, edges.of(table.edges[int(table.rec["edge"][at])]), table.roles[int(table.role_of[at])], poses[i],
                     int(table.rec["w"][at]) / 100.0)
        groups.append((edges.of(edge), names.of(str(table.mesh_of[first])), (int(rgb[0]) << 8) | int(rgb[1]), int(rgb[2]),
                       np.ascontiguousarray(rows, F32), np.asarray(roles, "<u2")))
    return groups, lines


def _normalized(v):
    v = np.asarray(v, F32)
    lsq = F32(v[0] * v[0] + v[1] * v[1] + v[2] * v[2])
    if lsq == 0:
        return np.zeros(3, F32)
    return (v / np.sqrt(lsq)).astype(F32)


def add_line(lines, edge, role, pose, width):
    if role not in ("kit_wall", "kit_plain"):
        return
    origin = np.asarray([pose[3], pose[7], pose[11]], F32)
    if edge not in lines:
        lines[edge] = [np.zeros(3, F32), 0, _normalized([pose[2], pose[6], pose[10]]), _normalized([pose[0], pose[4], pose[8]]), math.inf, -math.inf]
    line = lines[edge]
    run = float(F32(origin[0] * line[3][0] + origin[1] * line[3][1] + origin[2] * line[3][2]))
    line[0] = (line[0] + origin).astype(F32)
    line[1] += 1
    line[4] = min(line[4], run - width * 0.5)
    line[5] = max(line[5], run + width * 0.5)


def _strings(values):
    out = [struct.pack("<I", len(values))]
    for value in values:
        raw = value.encode()
        out.append(struct.pack("<H", len(raw)) + raw)
    return b"".join(out)


def encode(names, edges, edge_rows, rows, bank_parts, kit_groups, kit_lines):
    out = [MAGIC, _strings(names), _strings(edges)]
    table = np.zeros(len(edges), EDGE)
    for index, (across, flags) in edge_rows.items():
        table[index]["across"] = across
        table[index]["flags"] = flags
    out.append(table.tobytes())
    out.append(struct.pack("<I", len(rows)) + rows.tobytes())
    made = [(edge, own, arrays) for edge, own, arrays in bank_parts if arrays is not None]
    out.append(struct.pack("<I", len(made)))
    for edge, own, (vertices, normals, colours, indices) in made:
        head = np.zeros(1, BANK_HEAD)
        head["edge"], head["own"], head["vertices"], head["indices"] = edge, own, len(vertices), len(indices)
        out += [head.tobytes(), vertices.astype("<f4").tobytes(), normals.astype("<f4").tobytes(), colours.astype("<f4").tobytes(),
                indices.astype("<i4").tobytes()]
    out.append(struct.pack("<I", len(kit_groups)))
    for edge, mesh, look, tone, poses, roles in kit_groups:
        head = np.zeros(1, KIT_HEAD)
        head["edge"], head["mesh"], head["look"], head["tone"], head["count"] = edge, mesh, look, tone, len(poses)
        out += [head.tobytes(), poses.astype("<f4").tobytes(), roles.astype("<u2").tobytes()]
    line_rows = np.zeros(len(kit_lines), KIT_LINE)
    for k, (edge, line) in enumerate(kit_lines.items()):
        line_rows[k] = (edge, line[0], line[1], line[2], line[3], line[4], line[5])
    out.append(struct.pack("<I", len(line_rows)) + line_rows.tobytes())
    return b"".join(out)


class Reader:
    def __init__(self, data):
        self.data, self.at = data, 0

    def take(self, size):
        part = self.data[self.at:self.at + size]
        self.at += size
        return part

    def u32(self):
        return struct.unpack("<I", self.take(4))[0]

    def strings(self):
        out = []
        for _ in range(self.u32()):
            size = struct.unpack("<H", self.take(2))[0]
            out.append(self.take(size).decode())
        return out

    def array(self, dtype, count):
        return np.frombuffer(self.take(np.dtype(dtype).itemsize * count), dtype, count)


def decode(data):
    read = Reader(data)
    if read.take(4) != MAGIC:
        raise ValueError("not a side chunk")
    names = read.strings()
    edges = read.strings()
    edge_rows = read.array(EDGE, len(edges))
    rows = read.array(ROW, read.u32())
    bank_parts = []
    for _ in range(read.u32()):
        head = read.array(BANK_HEAD, 1)[0]
        n, m = int(head["vertices"]), int(head["indices"])
        bank_parts.append((int(head["edge"]), int(head["own"]), read.array("<f4", n * 3).reshape(n, 3), read.array("<f4", n * 3).reshape(n, 3),
                           read.array("<f4", n * 4).reshape(n, 4), read.array("<i4", m)))
    kit_groups = []
    for _ in range(read.u32()):
        head = read.array(KIT_HEAD, 1)[0]
        n = int(head["count"])
        kit_groups.append((int(head["edge"]), int(head["mesh"]), int(head["look"]), int(head["tone"]), read.array("<f4", n * 12).reshape(n, 12),
                           read.array("<u2", n)))
    lines = read.array(KIT_LINE, read.u32())
    if read.at != len(data):
        raise ValueError("side chunk has %d bytes left over" % (len(data) - read.at))
    return {"names": names, "edges": edges, "edge_rows": edge_rows, "rows": rows, "banks": bank_parts, "kits": kit_groups, "lines": lines}
