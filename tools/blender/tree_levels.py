"""The middle and far detail levels of a tree whose crown is made of separate leaf plates.

Run headless, at the machine's NICE, then pack the levels into a scratch folder and copy only the two level files beside
the tree: tools/plant_levels.py writes the full model again as well, so packing onto assets/ would change it.

    $BLENDER_BIN -b --factory-startup -P tools/blender/tree_levels.py -- \
        --input assets/props/meshy-trees-1119/Tree_Broad_Oak.glb --output-stem <scratch>/raw/Tree_Broad_Oak \
        --plates 410 60 --limbs 34 7 --sides 14 5 --limb-sides 4 3 --steep 1.5 1.1 --fit 0.1 0.3 --patch 40 20
    python3 tools/plant_levels.py assets/props/meshy-trees-1119/Tree_Broad_Oak.glb <scratch>/raw/Tree_Broad_Oak_LOD1.glb \
        <scratch>/raw/Tree_Broad_Oak_LOD2.glb --to=<scratch>/final/Tree_Broad_Oak

Every number is given once per level, near to far. --plates is the number of leaf plates (0: every plate of the model);
fewer plates each stand for a group of neighbours that face alike. The game draws no back faces, so a plate is a closed
body of four triangles on four corners: its front folds along one diagonal and has the normals and colour of the
model's upper leaf faces, its back folds along the other and has those of the lower ones. The trunk is a closed tube
around the model's own trunk up to its first fork (none where it forks at the ground), its foot spread in roots when it
has more than 6 sides, and the limbs are tubes along the model's own limbs, closed to a point where they end. Each part
takes its colour from a patch of the model's own sheet, the one nearest in colour to the faces it stands for. A crown
that is not plain green takes --own-leaves, a model whose leaves are partly one piece with its wood --leafy-wood.
--closer follows a leaning trunk and fits whole plates too; thin crowns take a smaller --cell and --limb-width, bark
that is not of one colour --true-bark, which also gives the near trunk more rings. Last, plate corners move where that
brings the outline, seen from all round and from above with back faces left out, nearer the model's. The origin, scale
and foot are the model's.

Prints one line per level starting "TREE " with a JSON object: output, triangles, plates, limbs, least outline overlap, height
of the fork, lowest and highest corner.
"""

import argparse
import heapq
import itertools
import json
import os
import sys

import bpy
import numpy as np
from mathutils import geometry

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
import write_guard  # noqa: E402

BAND = 0.075
FACING = 0.075
FOOT = 0.025
REACH = 0.0125


def arguments():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    p = argparse.ArgumentParser()
    p.add_argument("--input", required=True)
    p.add_argument("--output-stem", required=True, help="the levels are written to STEM_LOD1.glb, STEM_LOD2.glb ...")
    p.add_argument("--plates", type=int, nargs="+", required=True)
    p.add_argument("--limbs", type=int, nargs="+", required=True, help="limb segments")
    p.add_argument("--sides", type=int, nargs="+", required=True, help="sides of the trunk")
    p.add_argument("--limb-sides", type=int, nargs="+", required=True)
    p.add_argument("--steep", type=float, nargs="+", required=True,
                   help="height of a plate against that of its corners on the model")
    p.add_argument("--patch", type=int, nargs="+", required=True, help="pixels of the sheet across one leaf patch")
    p.add_argument("--fit", type=float, nargs="+", required=True,
                   help="how far a plate corner may move at a time towards the model's outline, a share of the plate's half width")
    p.add_argument("--own-leaves", action="store_true", help="tell leaves from bark by the colours of this tree's plates, not by their green")
    p.add_argument("--leafy-wood", action="store_true", help="make plates of the leaves that are one piece with the wood as well")
    p.add_argument("--closer", type=int, nargs="+",
                   help="further passes that fit the trunk's rings, whole plates and their corners every way (0: none)")
    p.add_argument("--limb-width", type=float, nargs="+", help="width of the limbs against the model's (1)")
    p.add_argument("--cell", type=float, default=0.0075, help="how finely the outline is compared, a share of the height")
    p.add_argument("--bark", type=int, nargs="+", help="pixels of the sheet across one bark patch (half a leaf patch)")
    p.add_argument("--true-bark", action="store_true",
                   help="each side of the wood takes the colour and the contrast of the model's faces that look its way")
    given = write_guard.parse(p, argv)
    given.closer = given.closer or [0] * len(given.plates)
    given.limb_width = given.limb_width or [1.0] * len(given.plates)
    given.bark = given.bark or [max(side // 2, 8) for side in given.patch]
    wanted = len(given.plates)
    if any(len(row) != wanted for row in (given.limbs, given.sides, given.limb_sides, given.steep, given.fit, given.patch, given.closer,
                                            given.limb_width, given.bark)):
        p.error("every number is given once per level")
    return given


def unit(v):
    return v / (np.linalg.norm(v, axis=-1, keepdims=True) + 1e-12)


def joined(faces, count):
    label = np.arange(count)
    while True:
        new = label.copy()
        low = label[faces].min(1)
        for corner in range(faces.shape[1]):
            np.minimum.at(new, faces[:, corner], low)
        new = new[new]
        if (new == label).all():
            return label
        label = new


def is_leaf(colour):
    return (colour[..., 1] > colour[..., 0] * 1.02) & (colour[..., 2] < colour[..., 1] * 0.75)


class LeafColour:
    def __init__(self, leaves, wood):
        bark = np.ones(len(wood), bool)
        for _ in range(8):
            leaf_middle, bark_middle = leaves.mean(0), wood[bark].mean(0)
            spread = np.cov(leaves.T) + np.cov(wood[bark].T) + np.eye(3) * 1e-6
            self.way = np.linalg.solve(spread, leaf_middle - bark_middle)
            self.least = (leaf_middle + bark_middle) / 2 @ self.way
            bark = ~self(wood)

    def __call__(self, colour):
        return np.asarray(colour) @ self.way > self.least


class Sheet:
    def __init__(self, image):
        width, height = image.size
        self.pixels = np.array(image.pixels[:], dtype=float).reshape(height, width, -1)[:, :, :3]
        self.size = np.array([width, height], float)

    def at(self, uv):
        x = np.clip((uv[..., 0] * self.size[0]).astype(int), 0, int(self.size[0]) - 1)
        y = np.clip((uv[..., 1] * self.size[1]).astype(int), 0, int(self.size[1]) - 1)
        return self.pixels[y, x]

    def patches(self, side, leaf, is_leaf=is_leaf):
        step = max(side // 2, 1)
        height, width = self.pixels.shape[:2]
        found, colours, rough, pure = [], [], [], []
        for y in range(0, height - side, step):
            for x in range(0, width - side, step):
                block = self.pixels[y:y + side, x:x + side].reshape(-1, 3)
                found.append((x + 1, y + 1))
                colours.append(block.mean(0))
                rough.append(0.0 if leaf else block.std(0).mean())
                pure.append((is_leaf(block) == leaf).mean())
        good = np.array(pure) > 0.97
        if good.sum() < 8:
            good = np.array(pure) >= np.percentile(pure, 95)
        return np.array(found, float)[good], np.array(colours)[good], np.array(rough)[good], side - 2


class Tree:
    def __init__(self, path, own_leaves=False, leafy_wood=False):
        bpy.ops.wm.read_factory_settings(use_empty=True)
        bpy.ops.import_scene.gltf(filepath=path)
        self.object = next(ob for ob in bpy.data.objects if ob.type == "MESH")
        mesh = self.object.data
        mesh.calc_loop_triangles()
        corners = np.array([t.loops for t in mesh.loop_triangles])
        faces = np.array([t.vertices for t in mesh.loop_triangles])
        self.frame = np.array(self.object.matrix_world)
        points = np.array([v.co for v in mesh.vertices]) @ self.frame[:3, :3].T + self.frame[:3, 3]
        uv = np.empty(len(mesh.loops) * 2)
        mesh.uv_layers.active.data.foreach_get("uv", uv)
        self.uv_name = mesh.uv_layers.active.name
        self.material = mesh.materials[0]
        image = next(n.image for n in self.material.node_tree.nodes if n.type == "TEX_IMAGE")
        self.sheet = Sheet(image)
        self.at = points[faces]
        cross = np.cross(self.at[:, 1] - self.at[:, 0], self.at[:, 2] - self.at[:, 0])
        self.area = np.linalg.norm(cross, axis=1) / 2
        self.normal = unit(cross)
        weights = np.array([[1, 1, 1], [4, 1, 1], [1, 4, 1], [1, 1, 4]], float)
        weights /= weights.sum(1, keepdims=True)
        self.colour = self.sheet.at(np.einsum("kb,fbi->fki", weights, uv.reshape(-1, 2)[corners])).mean(1)
        self.welded, back = np.unique(np.round(points, 4), axis=0, return_inverse=True)
        self.faces = back.ravel()[faces]
        self.part = joined(self.faces, len(self.welded))[self.faces[:, 0]]
        self.wood = np.bincount(self.part).argmax()
        self.height = points[:, 2].max() - points[:, 2].min()
        self.woody = self.part == self.wood
        self.is_leaf = LeafColour(self.colour[~self.woody], self.colour[self.woody]) if own_leaves else is_leaf
        if leafy_wood:
            self.part_leaves()

    def part_leaves(self):
        usual = np.median([self.area[self.part == part].sum() for part in np.unique(self.part[~self.woody])])
        mine = np.flatnonzero(self.woody)
        mine = mine[self.is_leaf(self.colour[mine])]
        label = joined(self.faces[mine], len(self.welded))[self.faces[mine][:, 0]]
        free = len(self.welded)
        for one in np.unique(label):
            some = mine[label == one]
            if self.area[some].sum() < usual / 3 or self.at[some][..., 2].max() < self.height / 4:
                continue
            count = max(1, round(self.area[some].sum() / usual))
            place = np.concatenate([self.at[some].mean(1), self.normal[some] * np.sqrt(usual) / 2], axis=1)
            self.part[some] = free + clustered(place, self.area[some], count)
            self.woody[some] = False
            free += count

    def plates(self):
        made = []
        for part in np.unique(self.part):
            mine = np.flatnonzero((self.part == part) & ~self.woody)
            if len(mine) == 0:
                continue
            if self.at[mine][..., 2].max() < self.height * FOOT:
                continue
            middle = self.at[mine].reshape(-1, 3).mean(0)
            spread = self.at[mine].reshape(-1, 3) - middle
            facing = np.linalg.eigh(spread.T @ spread)[1][:, 0]
            if abs(facing[2]) > 0.05:
                facing = facing * np.sign(facing[2])
            elif facing[:2] @ middle[:2] < 0:
                facing = -facing
            above = self.normal[mine] @ facing > 0.1
            upper, lower = mine[above], mine[~above]
            if len(upper) == 0:
                continue
            weight = self.area[upper]
            made.append({
                "upper": upper,
                "lower": lower,
                "middle": np.average(self.at[upper].mean(1), axis=0, weights=weight),
                "normal": unit((self.normal[upper] * weight[:, None]).sum(0)),
                "area": weight.sum(),
            })
        return made


def clustered(place, weight, count):
    chosen = [int(np.argmax(place[:, 2]))]
    far = np.full(len(place), np.inf)
    while len(chosen) < count:
        far = np.minimum(far, np.linalg.norm(place - place[chosen[-1]], axis=1))
        chosen.append(int(np.argmax(far)))
    centre = place[chosen]
    for _ in range(40):
        owner = np.linalg.norm(place[:, None] - centre[None], axis=2).argmin(1)
        for k in range(count):
            if (owner == k).any():
                centre[k] = np.average(place[owner == k], axis=0, weights=weight[owner == k])
    return owner


def grouped(plates, count, height, hang=1.0):
    if count <= 0 or count >= len(plates):
        return [(plate["upper"], plate["lower"]) for plate in plates]
    middle = np.array([p["middle"] for p in plates])
    normal = np.array([p["normal"] for p in plates])
    area = np.array([p["area"] for p in plates])
    place = np.concatenate([middle * [1.0, 1.0, hang], normal * (FACING * height)], axis=1)
    owner = clustered(place, area, count)
    return [tuple(np.concatenate([plates[i][side] for i in np.flatnonzero(owner == k)]) for side in ("upper", "lower"))
            for k in range(count) if (owner == k).any()]


def covered(flat, centre, least, both_ways=False, wide=None):
    low = np.ceil(flat.min(1) - centre).astype(int)
    high = np.floor(flat.max(1) - centre).astype(int)
    if wide is not None:
        low, high = np.maximum(low, 0), np.minimum(high, wide - 1)
    size = np.maximum(high - low + 1, 0)
    many = size[:, 0] * size[:, 1]
    owner = np.repeat(np.arange(len(flat)), many)
    place = np.arange(len(owner)) - np.repeat(np.cumsum(many) - many, many)
    across = np.maximum(size[owner, 0], 1)
    x, y = low[owner, 0] + place % across, low[owner, 1] + place // across
    a, b, c = (flat[owner, corner] for corner in range(3))
    turn = (b[:, 0] - a[:, 0]) * (c[:, 1] - a[:, 1]) - (b[:, 1] - a[:, 1]) * (c[:, 0] - a[:, 0])
    turn = np.where((abs(turn) if both_ways else turn) < least, np.inf, turn)
    third = ((b[:, 0] - a[:, 0]) * (y + centre - a[:, 1]) - (b[:, 1] - a[:, 1]) * (x + centre - a[:, 0])) / turn
    first = ((c[:, 0] - b[:, 0]) * (y + centre - b[:, 1]) - (c[:, 1] - b[:, 1]) * (x + centre - b[:, 0])) / turn
    inside = (third >= 0) & (first >= 0) & (third + first <= 1) & np.isfinite(turn)
    return owner[inside], x[inside], y[inside], first[inside], third[inside], turn[inside]


def shoelace(ring):
    x, y = ring[:, 0], ring[:, 1]
    return abs(x @ np.roll(y, -1) - y @ np.roll(x, -1)) / 2


def sides_of(corners):
    if len(corners) == 3:
        return [[0, 1, 2]], [[0, 2, 1]]
    if np.linalg.det(corners[1:] - corners[0]) < 0:
        return [[0, 1, 2], [0, 2, 3]], [[0, 3, 1], [1, 3, 2]]
    return [[0, 1, 3], [1, 2, 3]], [[0, 2, 1], [0, 3, 2]]


def body(corners):
    front, back = sides_of(corners)
    return [corners[face] for face in front + back]


def plate_body(tree, faces, under, steep, count=4):
    weight = tree.area[faces]
    points = np.unique(tree.at[faces].reshape(-1, 3), axis=0)
    normal = unit((tree.normal[faces] * weight[:, None]).sum(0))
    side = unit(np.cross(normal, [0.0, 1.0, 0.0] if abs(normal[1]) < 0.9 else [1.0, 0.0, 0.0]))
    over = np.cross(normal, side)
    middle = np.average(tree.at[faces].mean(1), axis=0, weights=weight)
    flat = np.stack([(points - middle) @ side, (points - middle) @ over], 1)
    hull = geometry.convex_hull_2d([tuple(p) for p in flat])
    ring = flat[hull]
    if len(hull) < count:
        picked = list(range(len(hull)))
    else:
        while len(hull) > 14:
            cut = [shoelace(ring[[i - 1, i, (i + 1) % len(hull)]]) for i in range(len(hull))]
            hull.pop(int(np.argmin(cut)))
            ring = flat[hull]
        picked = list(max(itertools.combinations(range(len(hull)), count), key=lambda c: shoelace(ring[list(c)])))
    whole = shoelace(flat[geometry.convex_hull_2d([tuple(p) for p in flat])])
    corners = points[[hull[i] for i in picked]]
    if len(corners) < 3:
        return None
    if (np.cross(corners[1] - corners[0], corners[2] - corners[0]) @ normal) < 0:
        corners = corners[::-1]
    scale = np.sqrt(whole / max(shoelace(ring[picked]), 1e-6))
    heart = corners.mean(0)
    corners = heart + (corners - heart) * scale
    corners[:, 2] = heart[2] + (corners[:, 2] - heart[2]) * steep
    looks = []
    for own, turn in ((faces, 1), (under, 1) if len(under) else (faces, -1)):
        weight, centres = tree.area[own], tree.at[own].mean(1)
        normals = []
        for corner in corners:
            near = weight * np.exp(-(np.linalg.norm(centres - corner, axis=1) / (scale * 0.35 * np.sqrt(whole))) ** 2) + 1e-9
            normals.append(unit((tree.normal[own] * near[:, None]).sum(0)) * turn)
        looks.append((np.array(normals), np.average(tree.colour[own], axis=0, weights=weight)))
    return corners, looks


def wall(low, high):
    count = len(low[0])
    pairs = [(i, (i + 1) % count) for i in range(count)]
    return [np.array(corners) for i, j in pairs
            for corners in ((low[0][i], low[0][j], high[0][j]), (low[0][i], high[0][j], high[0][i]))]


class Outline:
    def __init__(self, tree, cell):
        self.views = []
        for lift, turns in ((4, 8), (40, 8), (80, 1)):
            for i in range(turns):
                a, e = i * 2 * np.pi / turns, np.radians(lift)
                right = np.array([np.cos(a), np.sin(a), 0.0])
                up = np.array([-np.sin(a) * np.sin(e), np.cos(a) * np.sin(e), np.cos(e)])
                self.views.append(np.stack([right, up], 1))
        reach = np.abs(tree.at).max() * 1.5
        self.cell = tree.height * cell
        self.wide = int(2 * reach / self.cell)
        self.middle = np.array([0.0, 0.0, tree.at[..., 2].max() / 2])
        self.goal = self.count(tree.at) > 0
        self.drawn = np.zeros_like(self.goal, dtype=int)

    def spots(self, triangles):
        flat = np.einsum("tcx,vxk->vtck", triangles - self.middle, np.array(self.views)) / self.cell + self.wide / 2
        view = np.repeat(np.arange(len(self.views)), len(triangles))
        flat = flat.reshape(-1, 3, 2)
        owner, x, y, _, _, _ = covered(flat, 0.5, 1e-9, wide=self.wide)
        return (view[owner] * self.wide + y) * self.wide + x

    def count(self, triangles):
        found = np.zeros(len(self.views) * self.wide * self.wide, int)
        for start in range(0, len(triangles), 500):
            found += np.bincount(self.spots(np.asarray(triangles[start:start + 500])), minlength=len(found))
        return found.reshape(len(self.views), self.wide, self.wide)

    def change(self, triangles, sign):
        cells, times = np.unique(self.spots(np.asarray(triangles)), return_counts=True)
        drawn, goal = self.drawn.ravel(), self.goal.ravel()[cells]
        before = drawn[cells]
        after = before + sign * times
        drawn[cells] = after
        return int(((after > 0) == goal).sum()) - int(((before > 0) == goal).sum())

    def swap(self, old, new):
        gain = self.change(old, -1) + self.change(new, 1)
        if gain > 1:
            return True
        self.change(new, -1)
        self.change(old, 1)
        return False

    def fit_rings(self, rings):
        self.drawn[:] = 0
        for low, high in itertools.pairwise(rings):
            self.change(wall(low, high), 1)

        def around(number):
            return [triangle for low, high in itertools.pairwise(rings) if low is rings[number] or high is rings[number] for triangle in wall(low, high)]

        for _ in range(3):
            for number, ring in enumerate(rings):
                for size in (0.92, 1.05):
                    old, points = around(number), ring[0].copy()
                    ring[0][:] = points.mean(0) + (points - points.mean(0)) * size
                    if not self.swap(old, around(number)):
                        ring[0][:] = points

    def fit_closer(self, plates, step):
        for corners, _ in plates:
            size = step * np.linalg.norm(corners - corners.mean(0), axis=1).mean()
            for which in [slice(None)] + [slice(i, i + 1) for i in range(len(corners))]:
                for move in np.concatenate([np.eye(3), -np.eye(3)]) * size:
                    moved = corners.copy()
                    moved[which] += move
                    if self.swap(body(corners), body(moved)):
                        corners[:] = moved

    def fit(self, plates, fixed, far, closer):
        self.drawn = self.count(fixed)
        for corners, _ in plates:
            self.change(body(corners), 1)
        for step in (far, far / 2) if far else ():
            for corners, _ in plates:
                for corner in range(len(corners)):
                    heart = corners.mean(0)
                    out = unit(corners[corner] - heart)
                    for move in (out, -out, np.array([0.0, 0.0, 1.0]), np.array([0.0, 0.0, -1.0])):
                        size = step * np.linalg.norm(corners[corner] - heart)
                        moved = corners.copy()
                        moved[corner] += move * size
                        if self.swap(body(corners), body(moved)):
                            corners[:] = moved
        for number in range(closer):
            self.fit_closer(plates, far / 2 ** (number / 2))
        return self.agreed()

    def agreed(self):
        same = (self.drawn > 0) & self.goal
        return (same.sum((1, 2)) / ((self.drawn > 0) | self.goal).sum((1, 2))).min()


def skeleton(tree, share=BAND):
    mine = np.flatnonzero(tree.woody)
    faces = tree.faces[mine]
    links = {}
    for a, b in {tuple(sorted(e)) for f in faces for e in ((f[0], f[1]), (f[1], f[2]), (f[2], f[0]))}:
        length = float(np.linalg.norm(tree.welded[a] - tree.welded[b]))
        links.setdefault(a, []).append((b, length))
        links.setdefault(b, []).append((a, length))
    away = np.full(len(tree.welded), np.inf)
    queue = []
    for v in links:
        if tree.welded[v][2] <= tree.height * FOOT:
            away[v] = 0.0
            queue.append((0.0, int(v)))
    heapq.heapify(queue)
    while queue:
        d, v = heapq.heappop(queue)
        if d > away[v]:
            continue
        for other, length in links[v]:
            if d + length < away[other]:
                away[other] = d + length
                heapq.heappush(queue, (d + length, int(other)))
    reached = np.isfinite(away[faces]).all(1)
    mine, faces = mine[reached], faces[reached]
    band = (away[faces].mean(1) / (tree.height * share)).astype(int)
    nodes, of_face = [], np.empty(len(faces), int)
    for b in np.unique(band):
        inside = np.flatnonzero(band == b)
        label = joined(faces[inside], len(tree.welded))[faces[inside][:, 0]]
        for part in np.unique(label):
            some = inside[label == part]
            weight = tree.area[mine[some]]
            middle = np.average(tree.at[mine[some]].mean(1), axis=0, weights=weight)
            of_face[some] = len(nodes)
            nodes.append({"band": b, "middle": middle, "area": weight.sum(), "faces": mine[some],
                          "vertices": set(faces[some].ravel().tolist()), "parent": None})
    by_band = {}
    for i, node in enumerate(nodes):
        by_band.setdefault(node["band"], []).append(i)
    for node in nodes:
        shared = [(len(node["vertices"] & nodes[i]["vertices"]), i) for i in by_band.get(node["band"] - 1, [])]
        if shared and max(shared)[0] > 0:
            node["parent"] = max(shared)[1]
    for node in nodes:
        origin = nodes[node["parent"]]["middle"] if node["parent"] is not None else node["middle"] - [0, 0, 1.0]
        along = unit(node["middle"] - origin)
        off = tree.at[node["faces"]].mean(1) - node["middle"]
        off = off - np.outer(off @ along, along)
        node["radius"] = float(np.average(np.linalg.norm(off, axis=1), weights=tree.area[node["faces"]]))
        node["colour"] = np.average(tree.colour[node["faces"]], axis=0, weights=tree.area[node["faces"]])
    return nodes


def pruned(nodes, count):
    kept = {i for i, node in enumerate(nodes) if node["parent"] is not None}
    while len(kept) > count:
        parents = {nodes[i]["parent"] for i in kept}
        tips = [i for i in kept if i not in parents]
        kept.discard(min(tips, key=lambda i: nodes[i]["radius"] * np.linalg.norm(nodes[i]["middle"] - nodes[nodes[i]["parent"]]["middle"])))
    return sorted(kept)


class Build:
    def __init__(self, tree, patch, bark, true_bark=False):
        self.tree, self.true_bark = tree, true_bark
        self.sheet = tree.sheet
        self.is_leaf = tree.is_leaf
        self.points, self.normals, self.uvs, self.faces = [], [], [], []
        self.kinds = {True: self.sheet.patches(patch, True, tree.is_leaf), False: self.sheet.patches(bark, False, tree.is_leaf)}

    def add(self, corners, normals, colour, leaf, contrast=0.0):
        found, colours, rough, side = self.kinds[leaf]
        spot = found[(np.linalg.norm(colours - colour, axis=1) + abs(rough - contrast)).argmin()]
        square = np.array([[0, 0], [1, 0], [1, 1], [0, 1]], float)[:len(corners)]
        self.place(corners, normals, (spot + square * side) / self.sheet.size)

    def place(self, corners, normals, uv):
        start = len(self.points)
        self.points += list(corners)
        self.normals += list(normals)
        self.uvs += list(uv)
        self.faces += [(start, start + 1, start + 2)] + ([(start, start + 2, start + 3)] if len(corners) == 4 else [])

    def add_plate(self, corners, looks):
        for (normals, colour), faces in zip(looks, sides_of(corners), strict=True):
            start = len(self.points)
            self.add(corners, normals, colour, True)
            self.faces[-len(faces):] = [tuple(start + corner for corner in face) for face in faces]

    def add_wood(self, corners, normals, colour, faces):
        contrast = 0.0
        if self.true_bark and faces is not None:
            weight = self.tree.area[faces] * (np.maximum(self.tree.normal[faces] @ unit(normals.sum(0)), 0.0) ** 2 + 1e-6)
            colour = np.average(self.tree.colour[faces], axis=0, weights=weight)
            contrast = np.sqrt(np.average((self.tree.colour[faces] - colour) ** 2, axis=0, weights=weight)).mean()
        self.add(corners, normals, colour, bool(self.is_leaf(np.asarray(colour))), contrast)

    def close(self, low, tip, normals, colour, faces=None):
        for i in range(len(normals)):
            j = (i + 1) % len(normals)
            self.add_wood(np.array([low[i], low[j], tip]), np.array([normals[i], normals[j], unit(normals[i] + normals[j])]), colour, faces)

    def ring(self, middle, along, radius, sides):
        side = unit(np.cross(along, [0.0, 1.0, 0.0] if abs(along[1]) < 0.9 else [1.0, 0.0, 0.0]))
        over = np.cross(along, side)
        turn = np.arange(sides) * 2 * np.pi / sides
        out = np.outer(np.cos(turn), side) + np.outer(np.sin(turn), over)
        return middle + out * np.asarray(radius).reshape(-1, 1), out

    def tube(self, low, high, colour, faces=None):
        sides = len(low[0])
        for i in range(sides):
            j = (i + 1) % sides
            corners = np.array([low[0][i], low[0][j], high[0][j], high[0][i]])
            normals = np.array([low[1][i], low[1][j], high[1][j], high[1][i]])
            self.add_wood(corners, normals, colour, faces)

    def emit(self, tree, path):
        for ob in [ob for ob in bpy.data.objects if ob.name.startswith("level")]:
            bpy.data.objects.remove(ob, do_unlink=True)
        mesh = bpy.data.meshes.new("level")
        foot = tree.at[..., 2].min()
        self.points = [(x, y, max(z, foot)) for x, y, z in self.points]
        mesh.from_pydata(self.points, [], self.faces)
        layer = mesh.uv_layers.new(name=tree.uv_name)
        for loop in mesh.loops:
            layer.data[loop.index].uv = self.uvs[loop.vertex_index]
        mesh.polygons.foreach_set("use_smooth", [True] * len(mesh.polygons))
        mesh.normals_split_custom_set_from_vertices([tuple(unit(n)) for n in self.normals])
        mesh.materials.append(tree.material)
        ob = bpy.data.objects.new("level", mesh)
        bpy.context.scene.collection.objects.link(ob)
        bpy.ops.object.select_all(action="DESELECT")
        ob.select_set(True)
        bpy.context.view_layer.objects.active = ob
        bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True, export_animations=False)
        return len(self.faces)


def stem_points(points, stem, start, height, reach):
    middle, radius = stem
    near = points[abs(points[:, 2] - height) < reach]
    near = near[np.linalg.norm(near[:, :2] - middle[:2], axis=1) < radius * 1.35]
    if height - start < reach or (len(near) and np.linalg.norm((near.min(0) + near.max(0))[:2] / 2 - middle[:2]) < radius / 2):
        return near if len(near) else np.append(middle[:2] + np.array([[radius, 0], [0, radius], [-radius, 0], [0, -radius]]), np.full((4, 1), height), 1)
    halfway = (start + height) / 2
    return stem_points(points, stem_of(stem_points(points, stem, start, halfway, reach)), halfway, height, reach)


def stem_of(near):
    middle = (near.min(0) + near.max(0)) / 2
    return middle, np.median(np.linalg.norm(near[:, :2] - middle[:2], axis=1))


def stem_line(line, height):
    x, y, radius = (np.interp(height, *zip(*((node[0], node[k]) for node in line), strict=True)) for k in (1, 2, 3))
    return np.array([x, y, height]), radius


def trunk(tree, build, nodes, sides, outline, closer):
    wood = tree.woody
    centres = tree.at[wood].mean(1)
    colours, areas = tree.colour[wood], tree.area[wood]
    points = tree.welded[np.unique(tree.faces[wood])]
    counts = {}
    for node in nodes:
        counts[node["band"]] = counts.get(node["band"], 0) + 1
    fork = min((node["middle"][2] for node in nodes if counts[node["band"]] > 1), default=points[:, 2].max())
    if fork < tree.height * FOOT:
        return fork
    finer = [0.28, 0.38] if build.true_bark else []
    heights = [0.0, 0.07, 0.18, *finer, 0.5, 1.0] if sides > 6 else [0.0, 0.18, 1.0]
    rings, stem = [], None
    line = sorted((*node["middle"][[2, 0, 1]], node["radius"]) for node in nodes
                  if closer and counts[node["band"]] == 1 and node["middle"][2] <= fork)
    for share in heights:
        z = share * fork
        slab = max(0.05 * fork, tree.height / 120)
        if stem is None:
            near = points[points[:, 2] < 0.05 * fork]
        elif line:
            stem = middle, wide = stem_line(line, z)
            near = points[(abs(points[:, 2] - z) < slab) & (np.linalg.norm(points[:, :2] - middle[:2], axis=1) < 1.6 * wide)]
            if not len(near):
                near = middle + wide * np.array([[1, 0, 0], [0, 1, 0], [-1, 0, 0], [0, -1, 0]])
        else:
            near = stem_points(points, stem, rings[-1][2], z, slab)
        if stem is None or not line:
            stem = middle, _ = stem_of(near)
        middle[2] = points[:, 2].min() if share == 0 else z
        turn = np.arctan2(near[:, 1] - middle[1], near[:, 0] - middle[0])
        reach = np.linalg.norm(near[:, :2] - middle[:2], axis=1)
        radius = []
        for i in range(sides):
            off = abs((turn - i * 2 * np.pi / sides + np.pi) % (2 * np.pi) - np.pi)
            inside = reach[off < np.pi / sides]
            rank = 75 if sides <= 6 or share > 0.1 else (95, 15)[i % 2]
            radius.append(np.percentile(inside, rank) if len(inside) else np.median(reach))
        turns = np.arange(sides) * 2 * np.pi / sides
        out = np.stack([np.cos(turns), np.sin(turns), np.zeros(sides)], 1)
        rings.append((middle + out * np.array(radius)[:, None], out, z))
    if closer:
        outline.fit_rings(rings)
    for low, high in itertools.pairwise(rings):
        inside = (centres[:, 2] >= low[2]) & (centres[:, 2] <= high[2])
        if not inside.any():
            inside = abs(centres[:, 2] - low[2]).argsort()[:8]
        colour = np.average(colours[inside], axis=0, weights=areas[inside])
        seen = np.flatnonzero(wood)[inside]
        build.tube(low, high, colour, seen)
    build.close(rings[-1][0], rings[-1][0].mean(0), np.repeat([[0.0, 0.0, 1.0]], sides, axis=0), colour, seen)
    return fork


def main():
    given = arguments()
    tree = Tree(given.input, given.own_leaves, given.leafy_wood)
    plates = tree.plates()
    nodes = skeleton(tree)
    outline = Outline(tree, given.cell)
    for number in range(len(given.plates)):
        build = Build(tree, given.patch[number], given.bark[number], given.true_bark)
        fork = trunk(tree, build, nodes, given.sides[number], outline, given.closer[number])
        above = [dict(node) for node in nodes]
        for node in above:
            if node["parent"] is not None and node["middle"][2] < fork - 0.2 and nodes[node["parent"]]["middle"][2] < fork:
                node["parent"] = None
        limbs = pruned(above, given.limbs[number])
        carrying = {above[i]["parent"] for i in limbs}
        for i in limbs:
            node, parent = above[i], above[above[i]["parent"]]
            along = unit(node["middle"] - parent["middle"])
            width = given.limb_width[number]
            thick = min(parent["radius"], node["radius"] * 1.6) * width
            low = build.ring(parent["middle"], along, thick, given.limb_sides[number])
            end = node["middle"] + along * tree.height * REACH
            if i in carrying:
                build.tube(low, build.ring(end, along, node["radius"] * width, given.limb_sides[number]), node["colour"], node["faces"])
            else:
                build.close(low[0], end, low[1], node["colour"], node["faces"])
        groups = grouped(plates, given.plates[number], tree.height)
        made = [found for found in (plate_body(tree, *group, given.steep[number]) for group in groups) if found]
        points = np.array(build.points)
        agreed = outline.fit(made, [points[list(face)] for face in build.faces], given.fit[number], given.closer[number])
        for corners, looks in made:
            build.add_plate(corners, looks)
        path = "%s_LOD%d.glb" % (given.output_stem, number + 1)
        triangles = build.emit(tree, path)
        points = np.array(build.points)
        print("TREE " + json.dumps({"output": os.path.basename(path), "triangles": triangles, "plates": len(groups), "limbs": len(limbs),
                                    "least_outline_overlap": round(float(agreed), 3), "fork": round(float(fork), 2), "low": points.min(0).round(3).tolist(), "high": points.max(0).round(3).tolist()}))


if __name__ == "__main__":
    main()
