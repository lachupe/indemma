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
model's faces that look the same way. Last, points move where that brings the outline, seen from all round and from above
with back faces left out, nearer the model's. The origin, scale and foot are the model's.

Prints one line per level starting "TREE " with a JSON object: output, triangles, of wood, twigs and leaves, least outline
overlap, lowest and highest corner.
"""

import argparse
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
CRUMB = 0.02
TURN = 0.4
GAP = 0.0003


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
    p.add_argument("--band", type=float, default=0.9, help="length of a twig's segment, metres")
    p.add_argument("--limb-parts", type=int, default=0, help="how many loose parts, by triangles, are wood as well")
    p.add_argument("--steep", type=float, nargs="+", help="height of a plate against its own")
    p.add_argument("--fit", type=float, nargs="+", help="how far a point may move at a time, a share of its edges' length")
    p.add_argument("--times", type=int, nargs="+", help="how often the points move, each time a little less far")
    p.add_argument("--shade", type=float, nargs="+", help="brightness of the leaves against the model's")
    p.add_argument("--bark", type=float, nargs="+", help="brightness of the wood against the model's")
    p.add_argument("--patch", type=int, nargs="+", help="pixels of the sheet across one patch")
    p.add_argument("--facing", type=float, default=0.075, help="how much the way plates face counts in grouping them, a share of the height")
    given = write_guard.parse(p, argv)
    levels = len(given.wood)
    for name, usual in (("voxel", 0.0), ("fill", 0.0), ("twigs", 0), ("thick", 1.0), ("steep", 1.0), ("fit", 0.2), ("times", 1), ("shade", 1.0), ("bark", 1.0), ("patch", 20)):
        if getattr(given, name) is None:
            setattr(given, name, [usual] * levels)
    if any(isinstance(row, list) and len(row) != levels for row in vars(given).values()):
        p.error("every list is given once per level")
    return given


class Patches(tree_levels.Build):
    def __init__(self, sheet, side):
        self.sheet = sheet
        self.points, self.normals, self.uvs, self.faces = [], [], [], []
        step = max(side // 2, 1)
        blocks = np.lib.stride_tricks.sliding_window_view(sheet.pixels, (side, side), axis=(0, 1))[::step, ::step]
        rows, columns = blocks.shape[:2]
        spots = np.stack(np.meshgrid(np.arange(columns), np.arange(rows)), 2).reshape(-1, 2) * step + 1.0
        kind = spots, blocks.mean((3, 4)).reshape(-1, 3), blocks.std((3, 4)).mean(2).ravel() * ROUGH, side - 2
        self.kinds = {True: kind, False: kind}


class Outline(tree_levels.Outline):
    def spots(self, triangles):
        flat = np.einsum("tcx,vxk->vtck", triangles - self.middle, np.array(self.views)) / self.cell + self.wide / 2
        view = np.repeat(np.arange(len(self.views)), len(triangles))
        flat = flat.reshape(-1, 3, 2)
        low = np.maximum(np.ceil(flat.min(1) - 0.5).astype(int), 0)
        size = np.maximum(np.minimum(np.floor(flat.max(1) - 0.5).astype(int), self.wide - 1) - low + 1, 0)
        many = size[:, 0] * size[:, 1]
        owner = np.repeat(np.arange(len(flat)), many)
        place = np.arange(len(owner)) - np.repeat(np.cumsum(many) - many, many)
        wide = np.maximum(size[owner, 0], 1)
        x, y = low[owner, 0] + place % wide, low[owner, 1] + place // wide
        a, b, c = (flat[owner, corner] for corner in range(3))
        turn = (b[:, 0] - a[:, 0]) * (c[:, 1] - a[:, 1]) - (b[:, 1] - a[:, 1]) * (c[:, 0] - a[:, 0])
        turn = np.where(turn < 1e-9, np.inf, turn)
        first = ((b[:, 0] - a[:, 0]) * (y + 0.5 - a[:, 1]) - (b[:, 1] - a[:, 1]) * (x + 0.5 - a[:, 0])) / turn
        second = ((c[:, 0] - b[:, 0]) * (y + 0.5 - b[:, 1]) - (c[:, 1] - b[:, 1]) * (x + 0.5 - b[:, 0])) / turn
        inside = (first >= 0) & (second >= 0) & (first + second <= 1) & np.isfinite(turn)
        return ((view[owner] * self.wide + y) * self.wide + x)[inside]

    def count(self, triangles):
        found = np.zeros(len(self.views) * self.wide * self.wide, int)
        for start in range(0, len(triangles), 500):
            found += np.bincount(self.spots(triangles[start:start + 500]), minlength=len(found))
        return found.reshape(len(self.views), self.wide, self.wide)

    def change(self, triangles, sign):
        cells, times = np.unique(self.spots(np.asarray(triangles)), return_counts=True)
        drawn, goal = self.drawn.ravel(), self.goal.ravel()[cells]
        before = drawn[cells]
        after = before + sign * times
        drawn[cells] = after
        return int(((after > 0) == goal).sum()) - int(((before > 0) == goal).sum())


def choose_wood(tree, loose):
    parts, back = np.unique(tree.part, return_inverse=True)
    tree.wood = parts[np.bincount(back, weights=tree.area).argmax()]
    counts = np.bincount(back) * (parts != tree.wood)
    for part in parts[np.argsort(-counts)[:loose]]:
        tree.part[tree.part == part] = tree.wood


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


def solid(triangles, cell):
    low = triangles.min((0, 1)) - 2.5 * cell
    size = np.ceil((triangles.max((0, 1)) - low) / cell).astype(int) + 3
    votes = np.zeros(size, np.int8)
    for axis in range(3):
        across, over = (axis + 1) % 3, (axis + 2) % 3
        at = (triangles - low) / cell - 0.5
        flat = at[:, :, [across, over]] + (1.7e-4, 2.3e-4)
        start = np.ceil(flat.min(1)).astype(int)
        many = np.maximum(np.floor(flat.max(1)).astype(int) - start + 1, 0)
        cells = many[:, 0] * many[:, 1]
        owner = np.repeat(np.arange(len(at)), cells)
        place = np.arange(len(owner)) - np.repeat(np.cumsum(cells) - cells, cells)
        u, v = start[owner, 0] + place % many[owner, 0], start[owner, 1] + place // many[owner, 0]
        p, q, r = (flat[owner, corner] for corner in range(3))
        turn = (q[:, 0] - p[:, 0]) * (r[:, 1] - p[:, 1]) - (q[:, 1] - p[:, 1]) * (r[:, 0] - p[:, 0])
        turn = np.where(abs(turn) < 1e-12, np.inf, turn)
        third = ((q[:, 0] - p[:, 0]) * (v - p[:, 1]) - (q[:, 1] - p[:, 1]) * (u - p[:, 0])) / turn
        first = ((r[:, 0] - q[:, 0]) * (v - q[:, 1]) - (r[:, 1] - q[:, 1]) * (u - q[:, 0])) / turn
        hit = (third >= 0) & (first >= 0) & (third + first <= 1) & np.isfinite(turn)
        height = first * at[owner, 0, axis] + (1 - first - third) * at[owner, 1, axis] + third * at[owner, 2, axis]
        spot = [None] * 3
        spot[across], spot[over], spot[axis] = u[hit], v[hit], np.ceil(height[hit]).astype(int) - 1
        crossed = np.zeros(size, np.int16)
        np.add.at(crossed, tuple(spot), np.sign(turn[hit]).astype(np.int16))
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
                if turned(whole, points[corners]):
                    points[v] = before
                    continue
                points[v] = before
                gain = outline.change(points[corners], -1)
                points[v] = before + move * size
                gain += outline.change(points[corners], 1)
                if gain <= 1:
                    outline.change(points[corners], -1)
                    points[v] = before
                    outline.change(points[corners], 1)


def draw(tree, build, points, faces, source, shade):
    centres, normals, areas, colours = tree.at[source].mean(1), tree.normal[source], tree.area[source], tree.colour[source]
    for face in faces:
        corners = points[face]
        cross = np.cross(corners[1] - corners[0], corners[2] - corners[0])
        across, reach = unit(cross), np.sqrt(np.linalg.norm(cross)) * 0.7 + 1e-6
        along = np.maximum(normals @ across, 0.0) ** 2 * areas + 1e-12
        near = along * np.exp(-(np.linalg.norm(centres - corners.mean(0), axis=1) / reach) ** 2)
        colour = np.average(colours, axis=0, weights=near + 1e-15)
        bent = []
        for corner in corners:
            near = along * np.exp(-(np.linalg.norm(centres - corner, axis=1) / reach) ** 2)
            bent.append(unit(near @ normals + across * near.sum() * 0.25 + across * 1e-9))
        build.add(corners, np.array(bent), colour * shade, True)


def twig_tubes(build, nodes, thin, count, thick, shade, points, faces):
    wood = BVHTree.FromPolygons(points.tolist(), faces.tolist())
    for node in nodes:
        node["reach"] = node["radius"] * thick
    kept = set(thin)
    while len(kept) > count:
        parents = {nodes[i]["parent"] for i in kept}
        kept.discard(min((i for i in kept if i not in parents), key=lambda i: nodes[i]["radius"] * np.linalg.norm(
            nodes[i]["middle"] - nodes[nodes[i]["parent"]]["middle"])))
    parents = {nodes[i]["parent"] for i in kept}
    for i in sorted(kept):
        node, parent = nodes[i], nodes[nodes[i]["parent"]]
        along = unit(node["middle"] - parent["middle"])
        start = parent["middle"]
        if nodes[i]["parent"] not in thin:
            near, _, _, far = wood.find_nearest(start.tolist())
            if far > parent["radius"]:
                start = np.array(near)
                along = unit(node["middle"] - start)
        low = build.ring(start, along, min(parent["reach"], node["reach"] * 1.6), 3)
        if i in parents:
            build.tube(low, build.ring(node["middle"], along, node["reach"], 3), node["colour"] * shade)
            continue
        build.close(low[0], node["middle"], low[1], node["colour"] * shade)
    return len(kept)


def main():
    given = arguments()
    tree = tree_levels.Tree(given.input)
    choose_wood(tree, given.limb_parts)
    height = tree.height
    tree_levels.BAND = given.band / height
    outline = Outline(tree)
    outline.floor = height * 0.02
    nodes = rooted(tree_levels.skeleton(tree)) if given.thin else []
    thin = thin_limbs(nodes, given.thin)
    lost = np.concatenate([nodes[i]["faces"] for i in thin]) if thin else np.array([], int)
    wood = np.setdiff1d(np.flatnonzero(tree.part == tree.wood), lost)
    plates = tree.plates()
    for number, kind in enumerate(given.leaves):
        build = Patches(tree.sheet, given.patch[number])
        points, faces = reduced(tree, wood, given.wood[number], given.voxel[number], given.fill[number])
        points[:, 2] = np.maximum(points[:, 2], tree.at[wood][..., 2].min())
        twigs = twig_tubes(build, nodes, thin, given.twigs[number], given.thick[number], given.bark[number], points, faces)
        tubes = np.array(build.points)[np.array(build.faces)] if twigs else np.empty((0, 3, 3))
        meshes = [[points, faces, outward(points, faces), wood, given.bark[number]]]
        quads = []
        if kind == "shells":
            leaves = np.flatnonzero(tree.part != tree.wood)
            points, faces = reduced(tree, leaves, given.count[number])
            if given.backs:
                faces = np.concatenate([faces, faces[:, ::-1]])
            meshes.append([points, faces, from_middle(points, faces), leaves, given.shade[number]])
        elif kind == "plates":
            groups = tree_levels.grouped(plates, given.count[number], given.facing * height)
            quads = [q for q in (tree_levels.plate_body(tree, *g, given.steep[number]) for g in groups) if q]
        outline.drawn = outline.count(np.concatenate([tubes] + [m[0][m[1]] for m in meshes]))
        for turn in range(given.times[number]):
            far = given.fit[number] * 0.8 ** turn
            if quads:
                outline.fit(quads, np.concatenate([tubes] + [m[0][m[1]] for m in meshes]), far)
            for points, faces, out, _, _ in meshes:
                fitted(outline, points, faces, out, far)
        same = (outline.drawn > 0) & outline.goal
        agreed = (same.sum((1, 2)) / ((outline.drawn > 0) | outline.goal).sum((1, 2))).min()
        for points, faces, _, source, shade in meshes:
            if source is not wood and given.backs:
                front = faces[:len(faces) // 2]
                points = np.concatenate([points, points - outward(points, front) * GAP * height])
                faces = np.concatenate([front, front[:, ::-1] + len(points) // 2])
            draw(tree, build, points, faces, source, shade)
        for corners, looks in quads:
            build.add_plate(corners, [(normals, colour * given.shade[number]) for normals, colour in looks])
        path = "%s_LOD%d.glb" % (given.output_stem, number + 1)
        triangles = build.emit(tree, path)
        points = np.array(build.points)
        print("TREE " + json.dumps({"output": os.path.basename(path), "triangles": triangles, "wood": len(meshes[0][1]), "twigs": twigs,
                                    "leaves": triangles - len(meshes[0][1]) - len(tubes), "least_outline_overlap": round(float(agreed), 3),
                                    "low": points.min(0).round(3).tolist(), "high": points.max(0).round(3).tolist()}))


if __name__ == "__main__":
    main()
