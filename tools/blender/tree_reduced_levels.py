"""The middle and far detail levels of a tree whose wood is more than a straight trunk: conifers, willow, yew, bare trees.

Run headless, at the machine's NICE, then pack the levels into a scratch folder, as tools/blender/tree_levels.py says:

    $BLENDER_BIN -b --factory-startup -P tools/blender/tree_reduced_levels.py -- \
        --input assets/props/meshy-models-1121/Tree_Yew.glb --output-stem <scratch>/raw/Tree_Yew \
        --limb-parts 1 --voxel 0.05 0.1 --wood 650 95 --leaves shells plates --count 1300 50 --steep 1 1.2 \
        --fit 0.15 0.3 --times 1 3

Every list is given once per level, near to far. The wood is the model's own, its edges collapsed to --wood triangles;
its limbs thinner than --thin metres go first, and --twigs segments of them come back as tubes with three sides. The
leaves are, by --leaves, `plates` (tools/blender/tree_levels.py: one closed body for each of --count groups of leaf
parts, 0 for one per part), `shells` (the leaves' own faces, edges collapsed to --count triangles) or `none` (a bare tree:
every loose part is left out). Each face takes its colour from a patch of the model's own sheet and its normals from the
model's faces that look the same way. With --true-bark a face of the wood shows the very bark that is there on the model,
streaks and all. Last, points move where that brings the outline, seen from all round and from above
with back faces left out, nearer the model's, and the twigs are hung on the wood as it then is. The origin, scale and foot are the model's.

Prints one line per level starting "TREE " with a JSON object: output, triangles, of wood, twigs and leaves, least outline
overlap, lowest and highest corner.
"""

import argparse
import copy
import json
import os
import sys

import bmesh
import bpy
import numpy as np
from mathutils.bvhtree import BVHTree

sys.path.append(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
import tree_levels  # noqa: E402
import write_guard  # noqa: E402
from tree_levels import unit  # noqa: E402

ROUGH = 0.5
PATCH = 20
ALIKE = 0.08
CELL = 0.0075
GRID = np.array([(a, b, 1 - a - b) for a in np.linspace(0.04, 0.92, 7) for b in np.linspace(0.04, 0.92, 7) if a + b < 0.97])
CRUMB = 0.02
TURN = 0.4
GAP = 0.0003
SLENDER = 2.5


def arguments():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    p = argparse.ArgumentParser()
    p.add_argument("--input", required=True)
    p.add_argument("--output-stem", required=True, help="the levels are written to STEM_LOD1.glb, STEM_LOD2.glb ...")
    p.add_argument("--wood", type=int, nargs="+", required=True, help="triangles of the wood")
    p.add_argument("--voxel", type=float, nargs="+", help="metres: first makes one closed skin of the wood, as fine as this "
                   "and without its holes and flaps; 0 collapses the wood's own faces")
    p.add_argument("--fill", type=float, nargs="+", help="metres: hollows and cracks up to twice as wide close, with --voxel")
    p.add_argument("--leaves", choices=("plates", "shells", "none"), nargs="+", required=True)
    p.add_argument("--count", type=int, nargs="+", required=True, help="plates, or triangles of the shells")
    p.add_argument("--backs", action="store_true", help="give shells a back: for leaves that are open sheets in the model")
    p.add_argument("--twigs", type=int, nargs="+", help="segments of thin limbs, drawn as tubes")
    p.add_argument("--thin", type=float, default=0.0, help="radius under which a limb is a twig, metres")
    p.add_argument("--thick", type=float, nargs="+", help="width of a twig against the model's")
    p.add_argument("--band", type=float, nargs="+", help="length of a twig's segment, metres: long ones reach further for the same triangles")
    p.add_argument("--limb-parts", type=int, default=0, help="how many loose parts, by triangles, are wood as well")
    p.add_argument("--steep", type=float, nargs="+", help="height of a plate against its own")
    p.add_argument("--fit", type=float, nargs="+", help="how far a point may move at a time, a share of its edges' length")
    p.add_argument("--times", type=int, nargs="+", help="how often the points move, each time a little less far")
    p.add_argument("--shade", type=float, nargs="+", help="brightness of the leaves against the model's")
    p.add_argument("--true-bark", action="store_true", help="each face of the wood shows the bark that is there on the model")
    p.add_argument("--corners", type=int, choices=(3, 4), nargs="+", help="of a plate; one with 3 is a tapering strip of two triangles")
    p.add_argument("--hang", type=float, nargs="+", help="how much height counts in grouping plates: under 1 the groups hang as curtains")
    given = write_guard.parse(p, argv)
    levels = len(given.wood)
    for name, usual in (("voxel", 0.0), ("fill", 0.0), ("twigs", 0), ("thick", 1.0), ("band", 0.9), ("steep", 1.0), ("fit", 0.2), ("times", 1), ("shade", 1.0), ("corners", 4), ("hang", 1.0)):
        if getattr(given, name) is None:
            setattr(given, name, [usual] * levels)
    if any(isinstance(row, list) and len(row) != levels for row in vars(given).values()):
        p.error("every list is given once per level")
    return given


class Patches(tree_levels.Build):
    def __init__(self, tree, side):
        self.sheet = sheet = tree.sheet
        self.true_bark, self.is_leaf = False, tree.is_leaf
        self.points, self.normals, self.uvs, self.faces = [], [], [], []
        step = max(side // 2, 1)
        blocks = np.lib.stride_tricks.sliding_window_view(sheet.pixels, (side, side), axis=(0, 1))[::step, ::step]
        rows, columns = blocks.shape[:2]
        spots = np.stack(np.meshgrid(np.arange(columns), np.arange(rows)), 2).reshape(-1, 2) * step + 1.0
        kind = spots, blocks.mean((3, 4)).reshape(-1, 3), blocks.std((3, 4)).mean(2).ravel() * ROUGH, side - 2
        self.kinds = {True: kind, False: kind}

    def empty(self):
        build = copy.copy(self)
        build.points, build.normals, build.uvs, build.faces = [], [], [], []
        return build


class Bark:
    def __init__(self, tree, faces):
        self.sheet, self.at, self.uv = tree.sheet, tree.at[faces], corner_uvs(tree)[faces]
        self.whole = BVHTree.FromPolygons(self.at.reshape(-1, 3).tolist(), np.arange(len(faces) * 3).reshape(-1, 3).tolist())
        edges, sides = (np.stack([part[:, 1] - part[:, 0], part[:, 2] - part[:, 0]], 1) for part in (self.at, self.uv))
        self.way = np.einsum("fkx,fku->fxu", np.linalg.pinv(edges).transpose(0, 2, 1), sides)

    def on(self, face, points):
        return self.uv[face][0] + (points - self.at[face][0]) @ self.way[face]

    def nearest(self, spot, across):
        near = self.whole.find_nearest(spot)
        for far in (0.02 + near[3] * 1.5, 0.1 + near[3] * 4):
            alike = [found for found in self.whole.find_nearest_range(spot, far) if np.array(found[1]) @ across > TURN]
            if alike:
                return min(alike, key=lambda found: found[3])
        return near

    def under(self, corners, across):
        near = [self.nearest(spot, across) for spot in (GRID @ corners).tolist()]
        faces = np.array([found[2] for found in near])
        real = self.sheet.at(np.array([self.on(face, np.array(found[0])) for face, found in zip(faces, near, strict=True)]))
        best, least = None, ALIKE
        for face in np.unique(faces):
            uv = self.on(face, corners)
            if uv.min() < 0.001 or uv.max() > 0.999:
                continue
            seen = self.sheet.at(GRID @ uv)
            miss = np.linalg.norm(seen.mean(0) - real.mean(0)) + abs(seen.std(0) - real.std(0)).mean()
            if miss < least:
                best, least = uv, miss
        return best, real.mean(0), real.std(0).mean()


def corner_uvs(tree):
    mesh = tree.object.data
    uv = np.empty(len(mesh.loops) * 2)
    mesh.uv_layers.active.data.foreach_get("uv", uv)
    return uv.reshape(-1, 2)[np.array([t.loops for t in mesh.loop_triangles])]


def choose_wood(tree, loose):
    parts, back = np.unique(tree.part, return_inverse=True)
    tree.wood = parts[np.bincount(back, weights=tree.area).argmax()]
    counts = np.bincount(back) * (parts != tree.wood)
    for part in parts[np.argsort(-counts)[:loose]]:
        tree.part[tree.part == part] = tree.wood
    tree.woody = tree.part == tree.wood


def rooted(nodes):
    middles, bands = np.array([node["middle"] for node in nodes]), np.array([node["band"] for node in nodes])
    for i, node in enumerate(nodes):
        lower = np.flatnonzero(bands < node["band"])
        if node["parent"] is None and len(lower):
            node["parent"] = int(lower[np.linalg.norm(middles[lower] - node["middle"], axis=1).argmin()])
    return nodes


def thin_limbs(nodes, thin):
    stout = [node["radius"] for node in nodes]
    for i in sorted(range(len(nodes)), key=lambda i: -nodes[i]["band"]):
        parent = nodes[i]["parent"]
        if parent is not None:
            stout[parent] = max(stout[parent], stout[i])
    return {i for i in range(len(nodes)) if stout[i] < thin and nodes[i]["parent"] is not None}


def parted(tree, least, band):
    nodes = rooted(tree_levels.skeleton(tree, band / tree.height)) if least else []
    thin = thin_limbs(nodes, least)
    lost = np.concatenate([nodes[i]["faces"] for i in thin]) if thin else np.array([], int)
    return nodes, thin, np.setdiff1d(np.flatnonzero(tree.woody), lost)


def solid(triangles, cell):
    low = triangles.min((0, 1)) - 2.5 * cell
    size = np.ceil((triangles.max((0, 1)) - low) / cell).astype(int) + 3
    votes = np.zeros(size, np.int8)
    for axis in range(3):
        across, over = (axis + 1) % 3, (axis + 2) % 3
        at = (triangles - low) / cell - 0.5
        flat = at[:, :, [across, over]] + (1.7e-4, 2.3e-4)
        owner, u, v, first, third, turn = tree_levels.covered(flat, 0.0, 1e-12, both_ways=True)
        height = first * at[owner, 0, axis] + (1 - first - third) * at[owner, 1, axis] + third * at[owner, 2, axis]
        spot = [None] * 3
        spot[across], spot[over], spot[axis] = u, v, np.ceil(height).astype(int) - 1
        crossed = np.zeros(size, np.int16)
        np.add.at(crossed, tuple(spot), np.sign(turn).astype(np.int16))
        votes += np.flip(np.cumsum(np.flip(crossed, axis), axis), axis) > 0
    return votes >= 2, low


def blocks(inside, low, cell):
    corners = []
    for axis in range(3):
        step = np.diff(inside.astype(np.int8), axis=axis)
        side, over = np.eye(3, dtype=int)[(axis + 1) % 3], np.eye(3, dtype=int)[(axis + 2) % 3]
        for sign in (1, -1):
            start = np.argwhere(step == -sign) + np.eye(3, dtype=int)[axis]
            ring = np.array([np.zeros(3, int), side, side + over, over])[::sign]
            corners.append(start[:, None] + ring[None])
    corners = np.concatenate(corners)
    grid, faces = np.unique(corners.reshape(-1, 3), axis=0, return_inverse=True)
    return grid * cell + low, faces.reshape(-1, 4)


def grown(inside):
    found = inside.copy()
    for axis in range(3):
        ahead, behind = [slice(None)] * 3, [slice(None)] * 3
        ahead[axis], behind[axis] = slice(1, None), slice(None, -1)
        found[tuple(ahead)] |= inside[tuple(behind)]
        found[tuple(behind)] |= inside[tuple(ahead)]
    return found


def filled(inside, low, cell, fill):
    steps = int(round(fill / cell))
    inside = np.pad(inside, steps + 1)
    for _ in range(steps):
        inside = grown(inside)
    outside = ~inside
    for _ in range(steps):
        outside = grown(outside)
    return ~outside, low - (steps + 1) * cell


def closed(ob, triangles, cell, fill):
    inside, low = filled(*solid(triangles, cell), cell, fill)
    points, faces = blocks(inside, low, cell)
    made = bpy.data.meshes.new("solid")
    made.from_pydata(points.tolist(), [], faces.tolist())
    ob.data = made
    change = ob.modifiers.new("closed", "REMESH")
    change.mode = "VOXEL"
    change.voxel_size = cell
    change = ob.modifiers.new("even", "SMOOTH")
    change.iterations = 3
    made = bpy.data.meshes.new_from_object(ob.evaluated_get(bpy.context.evaluated_depsgraph_get()))
    ob.modifiers.clear()
    ob.data = made
    corners = np.array([p.vertices for p in made.polygons])
    label = tree_levels.joined(corners, len(made.vertices))[corners[:, 0]]
    sizes = np.bincount(label)
    skin = bmesh.new()
    skin.from_mesh(made)
    skin.faces.ensure_lookup_table()
    bmesh.ops.delete(skin, geom=[skin.faces[i] for i in np.flatnonzero(sizes[label] < len(corners) * CRUMB)], context="FACES")
    bmesh.ops.triangulate(skin, faces=skin.faces)
    skin.normal_update()
    whole = BVHTree.FromPolygons(triangles.reshape(-1, 3).tolist(), np.arange(len(triangles) * 3).reshape(-1, 3).tolist())
    for vertex in skin.verts:
        near, normal, _, _ = whole.find_nearest(vertex.co, cell)
        if near is not None and normal.dot(vertex.normal) > TURN:
            vertex.co = near
    skin.to_mesh(made)
    skin.free()


def reduced(tree, faces, count, voxel=0.0, fill=0.0):
    used, corners = np.unique(tree.faces[faces], return_inverse=True)
    corners = corners.reshape(-1, 3)
    corners = corners[(corners[:, 0] != corners[:, 1]) & (corners[:, 1] != corners[:, 2]) & (corners[:, 2] != corners[:, 0])]
    mesh = bpy.data.meshes.new("whole")
    mesh.from_pydata(tree.welded[used].tolist(), [], corners.tolist())
    mesh.validate()
    ob = bpy.data.objects.new("whole", mesh)
    bpy.context.scene.collection.objects.link(ob)
    if voxel:
        closed(ob, tree.at[faces], voxel, fill)
    change = ob.modifiers.new("fewer", "DECIMATE")
    change.ratio = min(count / len(ob.data.polygons), 1.0)
    change.use_collapse_triangulate = True
    made = ob.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh()
    points = np.array([v.co for v in made.vertices])
    found = np.array([p.vertices for p in made.polygons])
    bpy.data.objects.remove(ob, do_unlink=True)
    return points, found


def outward(points, faces):
    out = np.zeros_like(points)
    cross = np.cross(points[faces[:, 1]] - points[faces[:, 0]], points[faces[:, 2]] - points[faces[:, 0]])
    for corner in range(3):
        np.add.at(out, faces[:, corner], cross)
    return unit(out)


def from_middle(points, faces):
    label = tree_levels.joined(faces, len(points))
    out = np.zeros_like(points)
    for part in np.unique(label[faces]):
        out[label == part] = unit(points[label == part] - points[label == part].mean(0))
    return out


def turned(before, after):
    first, second = (np.cross(t[:, 1] - t[:, 0], t[:, 2] - t[:, 0]) for t in (before, after))
    return ((first * second).sum(1) < TURN * np.linalg.norm(first, axis=1) * np.linalg.norm(second, axis=1)).any()


def fitted(outline, points, faces, out, far):
    around = [[] for _ in points]
    for face, corners in enumerate(faces):
        for corner in corners:
            around[corner].append(face)
    for step in (far, far / 2):
        for v, mine in enumerate(around):
            if not mine:
                continue
            corners = faces[mine]
            size = step * np.linalg.norm(points[corners] - points[v], axis=2).sum() / (2 * len(mine))
            for move in (out[v], -out[v], np.array([0.0, 0.0, 1.0]), np.array([0.0, 0.0, -1.0])):
                if points[v][2] < outline.floor and abs(move[2]) > 0.3:
                    continue
                before, whole = points[v].copy(), points[corners].copy()
                points[v] = before + move * size
                points[v][2] = max(points[v][2], outline.foot)
                if turned(whole, points[corners]) or not outline.swap(whole, points[corners]):
                    points[v] = before


def draw(tree, build, points, faces, source, shade, bark=None):
    centres, normals, areas, colours = tree.at[source].mean(1), tree.normal[source], tree.area[source], tree.colour[source]
    for face in faces:
        corners = points[face]
        cross = np.cross(corners[1] - corners[0], corners[2] - corners[0])
        if np.linalg.norm(cross) < 1e-6:
            continue
        across, reach = unit(cross), np.sqrt(np.linalg.norm(cross)) * 0.7 + 1e-6
        along = np.maximum(normals @ across, 0.0) ** 2 * areas + 1e-12
        near = along * np.exp(-(np.linalg.norm(centres - corners.mean(0), axis=1) / reach) ** 2)
        colour = np.average(colours, axis=0, weights=near + 1e-15)
        bent = []
        for corner in corners:
            near = along * np.exp(-(np.linalg.norm(centres - corner, axis=1) / reach) ** 2)
            bent.append(unit(near @ normals + across * near.sum() * 0.25 + across * 1e-9))
        if bark is None:
            build.add(corners, np.array(bent), colour * shade, True)
            continue
        uv, colour, contrast = bark.under(corners, across)
        if uv is None:
            build.add(corners, np.array(bent), colour, True, contrast * ROUGH)
        else:
            build.place(corners, np.array(bent), uv)


def kept_twigs(nodes, thin, count):
    kept = set(thin)
    while len(kept) > count:
        parents = {nodes[i]["parent"] for i in kept}
        kept.discard(min((i for i in kept if i not in parents), key=lambda i: nodes[i]["radius"] * np.linalg.norm(
            nodes[i]["middle"] - nodes[nodes[i]["parent"]]["middle"])))
    return sorted(kept)


def in_wood(wood, node, wide):
    near, out, _, far = wood.find_nearest(node["middle"].tolist())
    near, out = np.array(near), np.array(out)
    across = wood.ray_cast((near - out * 1e-4).tolist(), (-out).tolist())[3] or 0.0
    inside = far <= node["radius"] and (node["middle"] - near) @ out <= -wide / 2
    return node["middle"] if inside else near - out * wide / 2, far <= node["radius"] * 2 and across >= node["radius"] / 2


def hang_twigs(build, nodes, thin, slender, kept, thick, points, faces):
    wood = BVHTree.FromPolygons(points.tolist(), faces.tolist())
    parents = {nodes[i]["parent"] for i in kept}
    least = np.median([nodes[i]["radius"] for i in thin]) / 2 if thin else 0.0
    ends = {}

    def limb(number, start, wide, end, closed=False):
        node = nodes[number]
        along = unit(node["middle"] - start)
        low = build.ring(start, along, wide, 3)
        if node["parent"] in ends:
            way, ring = ends[node["parent"]]
            low = ring if way @ along > 0 else tuple(side[::-1] for side in ring)
        if closed:
            build.close(low[0], node["middle"], low[1], node["colour"])
            return
        high = build.ring(node["middle"], along, end, 3)
        turn = max(range(3), key=lambda turn: (np.roll(high[1], turn, axis=0) * low[1]).sum())
        high = tuple(np.roll(side, turn, axis=0) for side in high)
        build.tube(low, high, node["colour"])
        ends[number] = along, high

    for i in sorted(kept, key=lambda i: nodes[i]["band"]):
        node, parent = nodes[i], nodes[nodes[i]["parent"]]
        girth = max(node["radius"], least)
        start, wide = parent["middle"], thick * min(max(parent["radius"], least), girth * 1.6)
        if node["parent"] not in thin and node["parent"] not in ends:
            lost, at = [], node["parent"]
            start, whole = in_wood(wood, nodes[at], wide)
            while not whole and nodes[at]["radius"] < slender and nodes[at]["parent"] is not None and nodes[at]["parent"] not in ends:
                lost.append(at)
                at = nodes[at]["parent"]
                start, whole = in_wood(wood, nodes[at], nodes[lost[-1]]["radius"])
            for number in reversed(lost):
                limb(number, start, nodes[number]["radius"], nodes[number]["radius"])
                start = nodes[number]["middle"]
        limb(i, start, wide, girth * thick, i not in parents)


def drawn(build):
    return np.array(build.points)[np.array(build.faces)] if build.faces else np.empty((0, 3, 3))


def main():
    given = arguments()
    tree = tree_levels.Tree(given.input)
    choose_wood(tree, given.limb_parts)
    height = tree.height
    outline = tree_levels.Outline(tree, CELL)
    outline.foot, outline.floor = tree.at[..., 2].min(), height * 0.02
    plates = tree.plates()
    patches = Patches(tree, PATCH)
    for number, kind in enumerate(given.leaves):
        build = patches.empty()
        nodes, thin, wood = parted(tree, given.thin, given.band[number])
        bark = Bark(tree, wood) if given.true_bark else None
        points, faces = reduced(tree, wood, given.wood[number], given.voxel[number], given.fill[number])
        points[:, 2] = np.maximum(points[:, 2], tree.at[wood][..., 2].min())
        twigs = kept_twigs(nodes, thin, given.twigs[number])
        hang_twigs(build, nodes, thin, given.thin * SLENDER, twigs, given.thick[number], points, faces)
        tubes = drawn(build)
        meshes = [[points, faces, outward(points, faces), wood, 1.0]]
        quads = []
        if kind == "shells":
            leaves = np.flatnonzero(~tree.woody)
            points, faces = reduced(tree, leaves, given.count[number])
            if given.backs:
                faces = np.concatenate([faces, faces[:, ::-1]])
            meshes.append([points, faces, from_middle(points, faces), leaves, given.shade[number]])
        elif kind == "plates":
            groups = tree_levels.grouped(plates, given.count[number], height, given.hang[number])
            quads = [q for q in (tree_levels.plate_body(tree, *g, given.steep[number], given.corners[number]) for g in groups) if q]
        outline.drawn = outline.count(np.concatenate([tubes] + [m[0][m[1]] for m in meshes]))
        for turn in range(given.times[number]):
            far = given.fit[number] * 0.8 ** turn
            if quads:
                outline.fit(quads, np.concatenate([tubes] + [m[0][m[1]] for m in meshes]), far, 0)
            for points, faces, out, _, _ in meshes:
                fitted(outline, points, faces, out, far)
        agreed = outline.agreed()
        build = patches.empty()
        hang_twigs(build, nodes, thin, given.thin * SLENDER, twigs, given.thick[number], *meshes[0][:2])
        for points, faces, _, source, shade in meshes:
            if source is not wood and given.backs:
                front = faces[:len(faces) // 2]
                points = np.concatenate([points, points - outward(points, front) * GAP * height])
                faces = np.concatenate([front, front[:, ::-1] + len(points) // 2])
            draw(tree, build, points, faces, source, shade, bark if source is wood else None)
        for corners, looks in quads:
            build.add_plate(corners, [(normals, colour * given.shade[number]) for normals, colour in looks])
        path = "%s_LOD%d.glb" % (given.output_stem, number + 1)
        triangles = build.emit(tree, path)
        points = np.array(build.points)
        print("TREE " + json.dumps({"output": os.path.basename(path), "triangles": triangles, "wood": len(meshes[0][1]), "twigs": len(twigs),
                                    "leaves": triangles - len(meshes[0][1]) - len(tubes), "least_outline_overlap": round(float(agreed), 3),
                                    "low": points.min(0).round(3).tolist(), "high": points.max(0).round(3).tolist()}))


if __name__ == "__main__":
    main()
