#!/usr/bin/env python3
"""Makes what the wall kits' scanned surfaces are drawn with (FEAT.743), by the table data/props/wall_surfaces.json.

    python3 -I tools/wall_surfaces.py pack DOWNLOADS [OUT]    the layered scans from the 1K JPG sets, a folder a set
    python3 -I tools/wall_surfaces.py maps [OUT] [NAME...]    one map a kit picture, from the models' shape and colour

A map lies on the model's own texture coordinates. Red and green: how far the surface leans along the face and up it (0.5 none);
blue: occlusion; alpha: which material, in sevenths: 0 the picture alone, 1 to 4 stone, 5 and 6 dressed stone, 7 the field. The
numbers within a material shift the scan, so no grain runs from one stone into the next. docs/current/wall-surfaces.md has the rule.
"""
import hashlib
import importlib.util
import json
import os
import struct
import sys

import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake.shared import paths as store_paths  # noqa: E402

ROOT = store_paths.ROOT
TABLE = os.path.join(ROOT, "data", "props", "wall_surfaces.json")
KITS = os.path.join(ROOT, "assets", "wallkits")
TYPES = {5126: "<f4", 5123: "<u2", 5125: "<u4"}
WIDTHS = {"SCALAR": 1, "VEC2": 2, "VEC3": 3}
HARD = np.cos(np.radians(40.0))
WEAR = 0.045
JOINT = 0.045
NARROW = 0.35
CARVED = 0.05
SEAM, SEAM_DEPTH = 0.005, 0.02
STONE_AREA, STONE_SPAN = 0.12, 0.28
FIELD_DEPTH = 0.05
SHIFTS, DRESSED_SHIFTS = 4, 2
GUTTER = 24
STONE, DRESSED, FIELD, STEPS = 1, 5, 7, 7.0


def table():
    with open(TABLE, encoding="utf-8") as handle:
        return json.load(handle)


def made_from(entry):
    """What a map lies on: its models and the picture they share, as one digest."""
    whole = hashlib.sha256()
    for path in [entry["models"][0] + "_Image_0.jpg"] + [name + ".glb" for name in entry["models"]]:
        with open(os.path.join(KITS, path), "rb") as handle:
            whole.update(handle.read())
    return whole.hexdigest()[:12]


def model(path):
    with open(path, "rb") as handle:
        data = handle.read()
    size = struct.unpack("<I", data[12:16])[0]
    doc, body = json.loads(data[20:20 + size]), data[28 + size:]

    def read(index):
        accessor = doc["accessors"][index]
        view = doc["bufferViews"][accessor["bufferView"]]
        kind, width = TYPES[accessor["componentType"]], WIDTHS[accessor["type"]]
        if view.get("byteStride", np.dtype(kind).itemsize * width) != np.dtype(kind).itemsize * width:
            raise SystemExit("%s: interleaved" % path)
        start = view.get("byteOffset", 0) + accessor.get("byteOffset", 0)
        return np.frombuffer(body, kind, accessor["count"] * width, start).reshape(-1, width)

    part = doc["meshes"][0]["primitives"][0]
    points = read(part["attributes"]["POSITION"]).astype(float)
    return points, read(part["attributes"]["TEXCOORD_0"]).astype(float), read(part["indices"]).reshape(-1, 3).astype(int)


class Faces:
    """A model's triangles, joined into the surfaces that hard edges part."""

    def __init__(self, points, corners, sided):
        self.at = points[corners]
        normal = np.cross(self.at[:, 1] - self.at[:, 0], self.at[:, 2] - self.at[:, 0])
        length = np.linalg.norm(normal, axis=1)
        self.area = length / 2
        self.normal = normal / np.maximum(length, 1e-12)[:, None]
        self.of = np.arange(len(corners))
        _, welded = np.unique(np.round(points, 3), axis=0, return_inverse=True)
        self.box = points.min(0), points.max(0)
        self._join(welded.reshape(-1)[corners], sided)

    def root(self, one):
        while self.of[one] != one:
            self.of[one] = self.of[self.of[one]]
            one = self.of[one]
        return one

    def _join(self, corners, sided):
        shared = {}
        for index, three in enumerate(corners):
            if self.area[index] < 1e-7:
                continue
            for k in range(3):
                a, b = three[k], three[(k + 1) % 3]
                if a != b:
                    shared.setdefault((min(a, b), max(a, b)), []).append((index, k))
        hard = []
        for sides in shared.values():
            for index, k in sides:
                line = self.at[index, k], self.at[index, (k + 1) % 3]
                others = [o for o, _ in sides if o != index]
                soft = [o for o in others if self.normal[index] @ self.normal[o] > HARD]
                for other in soft:
                    self.of[self.root(index)] = self.root(other)
                if soft or (sided and any(abs(line[0][0] - end) < 0.02 and abs(line[1][0] - end) < 0.02 for end in (self.box[0][0], self.box[1][0]))):
                    continue
                if self._goes_on(index, *line):
                    continue
                proud = all((self.at[o].mean(0) - line[0]) @ self.normal[index] < 1e-4 for o in others)
                hard.append((index, line[0], line[1], proud))
        self.of = np.array([self.root(i) for i in range(len(corners))])
        self.hard = {}
        for index, start, end, proud in hard:
            self.hard.setdefault(self.of[index], []).append((start, end, proud))

    def _goes_on(self, index, start, end):
        """Whether the same face lies just past an edge: a seam of the mesh, not of the stone."""
        normal = self.normal[index]
        out = np.cross(end - start, normal)
        out *= SEAM / max(np.linalg.norm(out), 1e-12)
        near = (self.normal @ normal > HARD) & (abs(((self.at.mean(1) - start) * self.normal).sum(-1)) < SEAM_DEPTH) & (self.area > 1e-7)
        at, face = self.at[near], self.normal[near]
        for share in (0.2, 0.5, 0.8):
            point = start + share * (end - start) + out
            inside = np.ones(len(at), bool)
            for k in range(3):
                inside &= (np.cross(at[:, (k + 1) % 3] - at[:, k], point - at[:, k]) * face).sum(-1) >= -1e-9
            if not inside.any():
                return False
        return True

    def groups(self):
        """Each surface's area, mean normal, box; the largest first."""
        out = []
        for one in np.unique(self.of):
            mine = self.of == one
            area = self.area[mine].sum()
            if area > 1e-6:
                corners = self.at[mine].reshape(-1, 3)
                normal = (self.normal[mine] * self.area[mine][:, None]).sum(0) / area
                out.append((one, area, normal, corners.min(0), corners.max(0)))
        return sorted(out, key=lambda row: -row[1])


def materials(faces, sided):
    """Which step of the map's alpha each surface wears: neighbouring stones differ; a stone cut by a wall piece's end goes on in the next."""
    steps, laid = {}, []
    ends = faces.box[0][0], faces.box[1][0]
    for one, area, normal, low, high in faces.groups():
        across = sorted(high - low)
        big = area >= STONE_AREA and across[1] >= STONE_SPAN and abs(normal[1]) < 0.6
        first, count = (STONE, SHIFTS) if big else (DRESSED, DRESSED_SHIFTS)
        taken = set()
        twin = None
        for step, other_normal, other_low, other_high in laid:
            if not first <= step < first + count or normal @ other_normal < 0.5:
                continue
            if ((low - 0.08 < other_high) & (other_low < high + 0.08)).all():
                taken.add(step)
            if sided and max(abs(low[1] - other_low[1]), abs(high[1] - other_high[1])) < 0.04 and (
                    (abs(low[0] - ends[0]) < 0.02 and abs(other_high[0] - ends[1]) < 0.02) or (abs(high[0] - ends[1]) < 0.02 and abs(other_low[0] - ends[0]) < 0.02)):
                twin = step
        free = [s for s in range(first, first + count) if s not in taken] or [first]
        steps[one] = twin if twin is not None else free[int(abs(low @ (7.3, 3.1, 1.7)) * 10) % len(free)]
        laid.append((steps[one], normal, low, high))
    return steps


def rows(corners, size):
    """Each triangle's texels and their shares of its corners."""
    for index, (a, b, c) in enumerate(corners):
        low = np.maximum(np.floor(np.minimum(np.minimum(a, b), c) - 1).astype(int), 0)
        high = np.minimum(np.ceil(np.maximum(np.maximum(a, b), c) + 1).astype(int), size)
        twice = (b[0] - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (b[1] - a[1])
        if (high <= low).any() or abs(twice) < 1e-9:
            continue
        x, y = np.meshgrid(np.arange(low[0], high[0]) + 0.5, np.arange(low[1], high[1]) + 0.5)
        second = ((x - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (y - a[1])) / twice
        third = ((b[0] - a[0]) * (y - a[1]) - (x - a[0]) * (b[1] - a[1])) / twice
        inside = (second >= -1e-3) & (third >= -1e-3) & (second + third <= 1.001)
        if inside.any():
            down, along = np.nonzero(inside)
            yield index, down + low[1], along + low[0], np.stack([1 - second - third, second, third], -1)[inside]


def uneven(points):
    """A slow, smooth value from 0 to 1 over space."""
    waves = np.sin(points @ np.array([[9.1, 23.7, -14.3], [5.3, -11.9, 21.1], [-7.7, 17.3, 31.9]])) + 0.6 * np.sin(points @ np.array([[41.0, 63.0, 3.0], [37.0, -29.0, 55.0], [-51.0, 19.0, 47.0]]))
    return np.clip(waves.mean(-1) * 0.6 + 0.5, 0.0, 1.0)


def nearest(points, lines):
    """How far each point is from the nearest line, and the unit way to it."""
    far, way = np.full(len(points), 9.0), np.zeros_like(points)
    for start, end in lines:
        run = end - start
        share = np.clip((points - start) @ run / max(run @ run, 1e-12), 0.0, 1.0)
        gap = start + share[:, None] * run - points
        apart = np.sqrt((gap * gap).sum(-1))
        closer = apart < far
        far[closer] = apart[closer]
        way[closer] = gap[closer] / np.maximum(apart[closer], 1e-6)[:, None]
    return far, way


def softened(plane, reach):
    weights = np.exp(-0.5 * (np.arange(-3, 4) / reach) ** 2)
    weights /= weights.sum()
    for axis in (0, 1):
        plane = sum(weight * np.roll(plane, step, axis) for step, weight in zip(range(-3, 4), weights, strict=True))
    return plane


def spread(made, covered):
    """The texels no surface lies on take the nearest surface's, so that smaller mipmaps stay clean."""
    made, covered = made.copy(), covered.copy()
    for _ in range(GUTTER):
        for step in ((0, 1), (0, -1), (1, 0), (-1, 0)):
            fresh = np.roll(covered, step, (0, 1)) & ~covered
            made[fresh] = np.roll(made, step, (0, 1))[fresh]
            covered |= fresh
    made[~covered] = (0.5, 0.5, 1.0, STONE / STEPS)
    return made


def main_depths(faces, side):
    """Where most of a wall's front or back stands."""
    facing = faces.normal[:, 2] * side > 0.9
    if not facing.any():
        return None
    middle = faces.at[facing][:, :, 2].mean(1)
    count, edges = np.histogram(middle, bins=60, weights=faces.area[facing])
    return edges[count.argmax()] + (edges[1] - edges[0]) / 2


def turned_round(corners):
    """Whether each triangle lies mirrored on its picture: the shader turns the lean of those, so the others are painted first."""
    first, second = corners[:, 1] - corners[:, 0], corners[:, 2] - corners[:, 0]
    return first[:, 0] * second[:, 1] - first[:, 1] * second[:, 0] > 0


def surface_map(entry, worn):
    names = entry["models"]
    picture = np.asarray(Image.open(os.path.join(KITS, names[0] + "_Image_0.jpg")).convert("RGB"), float) / 255.0
    size = len(picture)
    light = softened(picture @ np.array([0.2126, 0.7152, 0.0722]), 0.8)
    blue = softened(picture[:, :, 2] - picture[:, :, 0], 1.0)
    slope_v, slope_u = np.gradient(light)
    made, covered = np.zeros((size, size, 4)), np.zeros((size, size), bool)
    made[:, :, :2] = 0.5
    for name in names:
        points, uvs, corners = model(os.path.join(KITS, name + ".glb"))
        sided = "/wall" in name
        faces = Faces(points, corners, sided)
        steps = materials(faces, sided)
        field = [main_depths(faces, side) for side in (1, -1)] if "field" in entry else [None, None]
        laid = {}
        laid_first = np.argsort(turned_round(uvs[corners]), kind="stable")
        for at, down, along, shares in rows(uvs[corners][laid_first] * size, size):
            index = laid_first[at]
            fresh = ~covered[down, along]
            if fresh.any() and faces.of[index] in steps:
                laid.setdefault(faces.of[index], []).append((index, down[fresh], along[fresh], shares[fresh]))
        for one, parts in laid.items():
            down, along = np.concatenate([p[1] for p in parts]), np.concatenate([p[2] for p in parts])
            which = np.concatenate([np.full(len(p[1]), p[0]) for p in parts])
            place = np.concatenate([p[3] @ faces.at[p[0]] for p in parts])
            normal = faces.normal[which]
            right = np.stack([normal[:, 2], np.zeros(len(normal)), -normal[:, 0]], -1)
            flat = np.linalg.norm(right, axis=1) < 0.05
            right[flat] = (1.0, 0.0, 0.0)
            right /= np.linalg.norm(right, axis=1)[:, None]
            up = np.cross(normal, right)
            lean = np.zeros((len(which), 3))
            for index in np.unique(which):
                mine = which == index
                a, b, c = uvs[corners[index]] * size
                p, q, r = faces.at[index]
                inverse = np.linalg.inv(np.stack([b - a, c - a], 1))
                jacobian = np.stack([q - p, r - p], 1) @ inverse
                metric = np.linalg.pinv(jacobian.T @ jacobian)
                lean[mine] = -CARVED * (np.stack([slope_u, slope_v], -1)[down[mine], along[mine]] @ metric @ jacobian.T)
            strong = np.linalg.norm(lean, axis=1)
            lean *= (np.minimum(strong, 0.6) / np.maximum(strong, 1e-6))[:, None]
            edges = faces.hard.get(one, [])
            step = np.full(len(which), steps[one])
            shade = np.ones(len(which))
            if edges:
                far, _ = nearest(place, [(s, e) for s, e, _ in edges])
                span = np.sort(np.ptp(faces.at[faces.of == one].reshape(-1, 3), axis=0))[1]
                share = min(span / NARROW, 1.0)
                shade -= worn["joint"] * share * np.exp(-(far / (JOINT * share)) ** 2)
                proud, way = nearest(place, [(s, e) for s, e, out in edges if out])
                reach = WEAR * (0.35 + 1.3 * uneven(place))
                lean += way * (worn["wear"] * np.clip(1.0 - proud / reach, 0.0, 1.0))[:, None]
            for side, depth in zip((1, -1), field, strict=True):
                if depth is not None:
                    low, high = entry["field"]
                    step[(normal[:, 2] * side > 0.9) & (abs(place[:, 2] - depth) < FIELD_DEPTH) & (place[:, 1] > low) & (place[:, 1] < high)] = FIELD
            if "field" in entry:
                step[blue[down, along] > 0.015] = 0
            made[down, along, 0] = 0.5 + 0.5 * np.clip((lean * right).sum(-1), -1, 1)
            made[down, along, 1] = 0.5 + 0.5 * np.clip((lean * up).sum(-1), -1, 1)
            made[down, along, 2] = shade
            made[down, along, 3] = step / STEPS
            covered[down, along] = True
    return spread(made, covered), covered


def save(path, picture, quality):
    Image.fromarray(np.round(picture * 255).astype(np.uint8), "RGBA").save(path, format="WEBP", quality=quality, alpha_quality=100, method=6, exact=True)
    print("%s %d KB" % (os.path.basename(path), os.path.getsize(path) // 1024))


def maps(out, only):
    doc = table()
    for name, entry in doc["maps"].items():
        if only and name not in only:
            continue
        made, covered = surface_map(entry, doc["wears"][entry["wears"]])
        shares = [round(float((np.round(made[covered][:, 3] * STEPS) == step).mean()), 2) for step in range(8)]
        print(name, "from", made_from(entry), "covered %.2f" % covered.mean(), "steps", shares)
        save(os.path.join(out, name + ".webp"), made, 88)


def pack(out, downloads):
    spec = importlib.util.spec_from_file_location("pack_house_materials", os.path.join(ROOT, "assets", "house_materials", "pack_house_materials.py"))
    packer = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(packer)
    doc = table()
    size, columns = doc["pack"]["size"], doc["pack"]["columns"]
    sheets = [packer.layer_sheets(layer, [downloads], size) for layer in doc["layers"]]
    for name, at in ((doc["pack"]["albedo"], 0), (doc["pack"]["normals"], 1)):
        save(os.path.join(out, name), packer.grid([sheet[at] for sheet in sheets], columns) / 255.0, 84)


def main():
    words = sys.argv[1:]
    folder = os.path.join(ROOT, table()["pack"]["folder"])
    if words[:1] == ["pack"] and len(words) in (2, 3):
        pack(words[2] if len(words) == 3 else folder, words[1])
    elif words[:1] == ["maps"]:
        maps(words[1] if len(words) > 1 else folder, words[2:])
    else:
        raise SystemExit(__doc__)


if __name__ == "__main__":
    main()
