import math
import os
import random
import sys

import bmesh
import bpy
import numpy as np
from mathutils import Euler, Matrix, Vector

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "props")
FRAGMENTS = ("meshy-models-1121/Rock_Angular.glb", "meshy-lcplants/Boulder_Small_B.glb", "meshy-lcplants/Boulder_Mid_B.glb",
             "meshy-models-1121/Rock_Flat_Slab.glb")
FALL = "meshy-cave-formations/Cave_Rubble_Collapse.glb"
CREASE = math.radians(38)
SCREEN_GAMMA = 2.2
STONE_ROUND = 0.55
LIES_ALONG = 0.4
FACES_FAN = 1.0
TAPER = 0.17
TAPER_FROM = 1.6
FACE_BACK = 2.735
BACK_FROM = 1.0
BACK_DEEP = 3.3
HEAP_BACK = 4.3
HEAP_SIDES = (-4.316, 4.315)
STONE_CUTS = np.array([(1, 0.1, 0.1), (-0.15, 1, 0.05), (0.1, -0.1, 1), (0.66, 0.6, 0.25), (-0.6, 0.55, 0.45), (0.3, -0.5, 0.72)])


def lattice(seed):
    return np.random.default_rng(seed).random((32, 32, 32))


def noise(grid, p, size):
    q = p / size
    low = np.floor(q).astype(int)
    f = q - low
    f = f * f * (3 - 2 * f)
    out = np.zeros(len(p))
    for corner in range(8):
        step = np.array([corner & 1, corner >> 1 & 1, corner >> 2 & 1])
        at = (low + step) % 32
        weight = np.prod(np.where(step == 1, f, 1 - f), axis=1)
        out += grid[at[:, 0], at[:, 1], at[:, 2]] * weight
    return out * 2 - 1


def rough(grid, p, sizes):
    return sum(deep * noise(grid, p + 17.3 * k, size) for k, (size, deep) in enumerate(sizes))


def joined(a, b, soft):
    h = np.clip(0.5 + 0.5 * (b - a) / soft, 0, 1)
    return b * (1 - h) + a * h - soft * h * (1 - h)


def surface(field, low, high, step):
    low, high = np.asarray(low, float), np.asarray(high, float)
    size = np.ceil((high - low) / step).astype(int) + 1
    axes = [low[k] + step * np.arange(size[k]) for k in range(3)]
    grid = np.stack(np.meshgrid(*axes, indexing="ij"), axis=-1)
    value = np.concatenate([field(part.reshape(-1, 3)) for part in np.array_split(grid, 12)]).reshape(size)
    solid = value < 0
    cells = size - 1
    total = np.zeros((*cells, 3))
    count = np.zeros(cells)
    corner = [(i, j, k) for i in (0, 1) for j in (0, 1) for k in (0, 1)]
    for a in corner:
        for axis in range(3):
            if a[axis]:
                continue
            b = list(a)
            b[axis] = 1
            va = value[tuple(slice(a[k], a[k] + cells[k]) for k in range(3))]
            vb = value[tuple(slice(b[k], b[k] + cells[k]) for k in range(3))]
            cross = (va < 0) != (vb < 0)
            share = np.where(cross, va / np.where(cross, va - vb, 1), 0)
            at = np.array(a, float) + np.eye(3)[axis] * share[..., None]
            total += np.where(cross[..., None], at, 0)
            count += cross
    used = count > 0
    index = np.full(cells, -1)
    index[used] = np.arange(used.sum())
    points = low + step * (np.argwhere(used) + total[used] / count[used][:, None])
    quads = []
    for axis in range(3):
        u, v = (axis + 1) % 3, (axis + 2) % 3
        cut = [slice(1, cells[k]) for k in range(3)]
        cut[axis] = slice(0, cells[axis])
        ahead = list(cut)
        ahead[axis] = slice(1, cells[axis] + 1)
        change = solid[tuple(cut)].astype(int) - solid[tuple(ahead)].astype(int)
        for sign in (1, -1):
            cell = np.argwhere(change == sign)
            cell = cell + np.array([0 if k == axis else 1 for k in range(3)])
            ring = []
            for du, dv in ((0, 0), (1, 0), (1, 1), (0, 1)):
                c = cell.copy()
                c[:, u] -= du
                c[:, v] -= dv
                ring.append(index[c[:, 0], c[:, 1], c[:, 2]])
            ring = np.stack(ring, axis=1)
            quads.append(ring if sign == 1 else ring[:, ::-1])
    return points, np.concatenate(quads)


def gradient(field, p, e):
    steps = np.eye(3) * e
    g = np.stack([field(p + s) - field(p - s) for s in steps], axis=1)
    return g / np.maximum(np.linalg.norm(g, axis=1, keepdims=True), 1e-9)


def new_object(name, points, faces):
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(points.tolist(), [], faces.tolist())
    mesh.update()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    return obj


def apply(obj, kind, **values):
    bpy.context.view_layer.objects.active = obj
    made = obj.modifiers.new(kind, kind)
    for key, value in values.items():
        setattr(made, key, value)
    bpy.ops.object.modifier_apply(modifier=made.name)


def triangles(mesh):
    return sum(len(p.vertices) - 2 for p in mesh.polygons)


def keep_largest(mesh):
    work = bmesh.new()
    work.from_mesh(mesh)
    left = set(work.verts)
    parts = []
    while left:
        edge, part = [left.pop()], []
        while edge:
            at = edge.pop()
            part.append(at)
            for e in at.link_edges:
                other = e.other_vert(at)
                if other in left:
                    left.remove(other)
                    edge.append(other)
        parts.append(part)
    parts.sort(key=len)
    bmesh.ops.delete(work, geom=[v for part in parts[:-1] for v in part], context="VERTS")
    work.to_mesh(mesh)
    work.free()


def cull(mesh, gone):
    work = bmesh.new()
    work.from_mesh(mesh)
    bmesh.ops.delete(work, geom=[f for f in work.faces if gone(f.calc_center_median())], context="FACES")
    work.to_mesh(mesh)
    work.free()


def fractured(name, field, low, high, step, budget, gone, ease):
    points, quads = surface(field, low, high, step)
    obj = new_object(name, points, quads)
    keep_largest(obj.data)
    cull(obj.data, gone)
    apply(obj, "DECIMATE", ratio=min(1.0, budget / triangles(obj.data)))
    apply(obj, "TRIANGULATE")
    mesh = obj.data
    at = np.array([v.co for v in mesh.vertices])
    eased = gradient(field, at, ease)
    faces = np.array([p.normal for p in mesh.polygons])
    normals = []
    for face, polygon in enumerate(mesh.polygons):
        for v in polygon.vertices:
            n = eased[v]
            if n @ faces[face] < math.cos(CREASE):
                n = n * 0.35 + faces[face] * 0.65
                n = n / np.linalg.norm(n)
            normals.append(n.tolist())
    mesh.polygons.foreach_set("use_smooth", [True] * len(mesh.polygons))
    mesh.normals_split_custom_set(normals)
    open_share = np.ones(len(at))
    for reach, weight in ((0.12, 0.3), (0.35, 0.4), (0.8, 0.3)):
        open_share -= weight * (1 - np.clip(field(at + eased * reach) / reach, 0, 1))
    tint(mesh, (0.42 + 0.58 * open_share) * (0.93 + 0.1 * np.clip(eased[:, 2], 0, 1)))
    return obj


def tint(mesh, light):
    layer = mesh.color_attributes.new("Color", "FLOAT_COLOR", "POINT")
    light = np.clip(light / np.percentile(light, 70), 0, 1) ** (1 / SCREEN_GAMMA)
    layer.data.foreach_set("color", np.stack([light, light, light, np.ones(len(light))], axis=1).ravel().tolist())
    mesh.color_attributes.render_color_index = 0


def cells(seed, p, size):
    draw = np.random.default_rng(seed)
    jitter, value = draw.random((16, 16, 16, 3)), draw.random((16, 16, 16))
    q = p / np.asarray(size, float)
    low = np.floor(q).astype(int)
    first, second = np.full(len(p), 9.0), np.full(len(p), 9.0)
    held = np.zeros(len(p))
    for i in (-1, 0, 1):
        for j in (-1, 0, 1):
            for k in (-1, 0, 1):
                at = low + (i, j, k)
                wrapped = at % 16
                seat = at + 0.15 + 0.7 * jitter[wrapped[:, 0], wrapped[:, 1], wrapped[:, 2]]
                far = np.linalg.norm(q - seat, axis=1)
                near = far < first
                second = np.where(near, first, np.minimum(second, far))
                held = np.where(near, value[wrapped[:, 0], wrapped[:, 1], wrapped[:, 2]], held)
                first = np.where(near, far, first)
    return held, second - first


def rock_wall(name, half, lean, flanks, budget, height=4.6):
    draw = random.Random(8)
    grid = lattice(4)
    levels = [-1.6]
    while levels[-1] < height + 2:
        levels.append(levels[-1] + draw.uniform(0.44, 0.84))
    levels = np.array(levels)

    def front(p):
        x, z = p[:, 0], p[:, 2]
        flat = np.stack([x, np.zeros(len(p)), z], axis=1)
        bed = z + 0.2 * x + 0.16 * noise(grid, flat + 3, 1.1) + 0.05 * noise(grid, flat, 0.4)
        row = np.clip(np.searchsorted(levels, bed) - 1, 0, len(levels) - 2)
        share = (bed - levels[row]) / (levels[row + 1] - levels[row])
        bold = 1.0 + 1.5 * np.clip(0.55 + 0.9 * noise(grid, np.stack([x, 0.37 * row, 0 * x], axis=1) + 7, 0.9), 0, 1)
        saw = 0.26 * (levels[row + 1] - levels[row]) * bold * (0.5 - np.clip(share / 0.9, 0, 1) + np.clip((share - 0.9) / 0.1, 0, 1))
        warped = np.stack([x + 0.2 * noise(grid, flat + 11, 0.8), 0 * x + 0.5, bed + 0.35 * x], axis=1)
        slab, rim = cells(3, warped, (1.45, 1.0, 1.35))
        chip, edge = cells(5, warped * 1.0 + 9, (0.42, 1.0, 0.5))
        out = 0.02 + lean * np.maximum(z, -0.2) + saw + 0.34 * (slab - 0.5) + 0.07 * (chip - 0.5)
        out += 0.1 * np.exp(-(rim / 0.07) ** 2) + 0.03 * np.exp(-(edge / 0.08) ** 2)
        side = np.maximum(0, np.abs(x + 0.25 * noise(grid, flat + 21, 1.3)) - 0.7)
        if not flanks:
            return out - 0.25
        taper = TAPER * np.clip(z - TAPER_FROM, 0, None) ** 2 * np.clip((side - 0.1) / 1.6, 0, 1)
        return out * (0.12 + 0.88 * np.exp(-0.4 * side ** 1.5)) + 0.42 * side + 0.11 * side ** 2 + taper

    def field(p):
        body = (front(p) - p[:, 1]) * 0.75
        middle = 0.1 + 0.22 * np.sin(p[:, 2] * 1.15) + 0.07 * np.sin(p[:, 2] * 3.9)
        crack = np.abs(p[:, 0] - middle) - 0.06 - 0.06 * noise(grid, p, 0.7)
        depth = p[:, 1] - ((0.5 if flanks else 0.05) + lean * np.maximum(0, p[:, 2]))
        body = np.maximum(body, -np.maximum(crack, depth))
        body = body + rough(grid, p, ((0.5, 0.045), (0.2, 0.025)))
        if not flanks:
            body = np.maximum(body, np.maximum(np.abs(p[:, 0]) - half, -p[:, 2]))
        return np.maximum(body, p[:, 2] - height)

    back, root = (FACE_BACK, -0.28) if flanks else (0.6, 0.01)
    return fractured(name, field, (-half - 0.06, -0.9, -0.35), (half + 0.06, back + 0.2, height + 0.15), 0.065, budget,
                     lambda c: c.y > back or c.z < root or (flanks and abs(c.x) > half - 0.06), 0.045)


def rock_face():
    return rock_wall("Way_Rock_Face_Holds", 3.8, 0.26, True, 2860)


def rock_shaft():
    return rock_wall("Way_Rock_Shaft", 1.05, 0.08, False, 1300)


def tor(top=4.6, root=7.2):
    grid = lattice(12)
    sides = []
    for turn, far, batter in ((-92, 2.95, 0.05), (-58, 3.55, 0.1), (-20, 3.6, 0.04), (12, 3.55, 0.09), (47, 4.35, 0.14), (80, 4.55, 0.05),
                              (108, 4.35, 0.08), (141, 4.9, 0.06), (172, 3.95, 0.02), (203, 4.1, 0.03), (236, 4.3, 0.04)):
        a = math.radians(turn)
        sides.append((math.cos(a), math.sin(a), far, batter))
    middle = np.array([0.95, 0.95])
    corner = np.array([math.cos(math.radians(140)), math.sin(math.radians(140))])
    fallen = ((-2.8, 0.9, 0.5, 0.5), (-3.0, 2.0, 0.3, 0.28), (-2.5, 3.9, 0.7, 0.7), (-1.6, 5.0, 0.48, 0.42), (0.2, 5.75, 0.66, 0.6),
              (1.5, 6.15, 0.36, 0.32), (0.75, -2.4, 0.5, 0.42), (-0.1, -2.6, 0.3, 0.25))

    def field(p):
        level = np.clip((top - 0.3 - p[:, 2]) / 0.7, 0, 1)
        sway = np.stack([rough(grid, p + 5, ((3.4, 0.5), (1.3, 0.16))), rough(grid, p + 45, ((3.1, 0.5), (1.2, 0.16)))], axis=1)
        flat = p[:, :2] + sway
        down = top - p[:, 2]
        body = np.full(len(p), -9.0)
        spread = 0.5 * np.exp(-np.maximum(0, p[:, 2] + 0.15 + 0.5 * noise(grid, p * np.array([1, 1, 0.3]) + 71, 1.5)) / 0.55) - 0.25
        for nx, ny, far, batter in sides:
            plane = (flat[:, 0] - middle[0]) * nx + (flat[:, 1] - middle[1]) * ny - far - 0.1 - batter * down - spread
            body = np.maximum(body, plane) + 0.09 * np.clip(0.5 - np.abs(body - plane), 0, 1)
        past = (flat[:, 0] - middle[0]) * corner[0] + (flat[:, 1] - middle[1]) * corner[1] - 4.15 - 0.16 * down - spread
        body = -joined(-body, -past, 0.25)
        warped = np.stack([flat[:, 0], flat[:, 1], p[:, 2] + 0.14 * p[:, 0] - 0.08 * p[:, 1] + 0.3 * noise(grid, p + 60, 2.0)], axis=1)
        slab, rim = cells(6, warped, (2.7, 2.5, 3.9))
        chip, edge = cells(14, warped + 5, (1.15, 1.25, 0.8))
        bite = 0.62 * (slab - 0.45) + 0.2 * (chip - 0.5)
        groove = 0.09 * np.exp(-(rim / 0.05) ** 2) + 0.05 * np.exp(-(edge / 0.07) ** 2)
        body = body + level * (bite + groove)
        rim_drop = 0.5 * np.exp(np.minimum(0, body + 0.35) / 0.45)
        crown = p[:, 2] - top - 0.03 + rim_drop * 0.55 + 0.05 * noise(grid, p + 8, 1.4) + 0.1 * np.exp(-(rim / 0.03) ** 2)
        body = -joined(-body, -crown, 0.16)
        climb = np.clip((p[:, 1] + 3.0) / 6.2, 0, 1.12)
        steps = climb * 9 + 0.35 * noise(grid, p + 29, 1.1)
        whole = np.floor(steps)
        part = steps - whole
        stepped = (whole + np.clip((part - 0.66) / 0.34, 0, 1) + 0.16 * part) / 9
        tread = top * np.minimum(stepped, 1.0) - 0.14 + 0.1 * noise(grid, p + 13, 0.6)
        inner = -0.95 + 0.3 * noise(grid, p * np.array([0.2, 1, 1]) + 3, 1.3) + 0.3 * (slab - 0.5) - 0.13 * (p[:, 2] - tread)
        gully = np.maximum(np.maximum(tread - p[:, 2], p[:, 0] - inner), p[:, 1] - 4.4)
        body = -joined(-body, gully, 0.1)
        grain = rough(grid, p, ((1.5, 0.08), (0.55, 0.07), (0.24, 0.03)))
        body = body + grain * (0.25 + 0.75 * level)
        for x, y, broad, high in fallen:
            turned = 2.3 * x + y
            at = p - np.array([x, y, -0.25])
            along = np.stack([at[:, 0] * math.cos(turned) + at[:, 1] * math.sin(turned), at[:, 1] * math.cos(turned) - at[:, 0] * math.sin(turned),
                              at[:, 2] + 0.25 * at[:, 0]], axis=1) / np.array([broad, broad * 0.75, high])
            cut = np.max(np.abs(along @ STONE_CUTS.T), axis=1) + 0.1 * noise(grid, p + 7 * x, 0.35)
            body = np.minimum(body, (cut - 0.95) * high * 0.8)
        reach = np.maximum(np.abs(p[:, 0] - 1.4) - 4.65, np.abs(p[:, 1] - 1.8) - 4.73)
        return np.maximum(body, reach + 0.08 * noise(grid, p + 90, 0.7))

    def gone(c):
        return c.z < (-1.3 if c.x < 0.9 else -root)

    return fractured("Rock_Tor_Flat_Top", field, (-4.3, -4.3, -root - 0.2), (7.2, 7.2, top + 0.5), 0.12, 8200, gone, 0.09)


def fragment(mesh, draw, corners):
    at = np.array([v.co for v in mesh.vertices])
    for _ in range(3):
        out = np.array([draw.gauss(0, 1) for _ in range(3)])
        out /= np.linalg.norm(out)
        past = np.maximum(0, at @ out - draw.uniform(0.2, 0.34))
        at = at - past[:, None] * out
    chosen = [draw.randrange(len(at))]
    far = np.linalg.norm(at - at[chosen[0]], axis=1)
    while len(chosen) < corners:
        chosen.append(int(np.argmax(far * (0.8 + 0.2 * np.array([draw.random() for _ in range(len(at))])))))
        far = np.minimum(far, np.linalg.norm(at - at[chosen[-1]], axis=1))
    work = bmesh.new()
    for k in chosen:
        work.verts.new(at[k])
    hull = bmesh.ops.convex_hull(work, input=work.verts[:])
    bmesh.ops.delete(work, geom=list({v for v in hull["geom_interior"] + hull["geom_unused"] if isinstance(v, bmesh.types.BMVert)}), context="VERTS")
    bmesh.ops.recalc_face_normals(work, faces=work.faces[:])
    made = bpy.data.meshes.new("fragment")
    work.to_mesh(made)
    work.free()
    unit(made)
    return made


def unit(mesh):
    at = np.array([v.co for v in mesh.vertices])
    low, high = at.min(axis=0), at.max(axis=0)
    mesh.transform(Matrix.Diagonal((*(1 / np.maximum(high - low, 1e-6)), 1)) @ Matrix.Translation(Vector(-(low + high) / 2)))


def source(rel):
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=os.path.join(ROOT, rel))
    made = [o for o in bpy.data.objects if o not in before]
    meshes = [o for o in made if o.type == "MESH"]
    bpy.ops.object.select_all(action="DESELECT")
    for o in meshes:
        o.select_set(True)
    bpy.context.view_layer.objects.active = meshes[0]
    if len(meshes) > 1:
        bpy.ops.object.join()
    mesh = bpy.context.view_layer.objects.active.data
    mesh.transform(bpy.context.view_layer.objects.active.matrix_world)
    weld = bmesh.new()
    weld.from_mesh(mesh)
    bmesh.ops.remove_doubles(weld, verts=weld.verts, dist=0.001)
    weld.to_mesh(mesh)
    weld.free()
    keep_largest(mesh)
    unit(mesh)
    for o in [o for o in bpy.data.objects if o not in before]:
        bpy.data.objects.remove(o)
    return mesh


def broad_face_out(mesh, flat, shape, out, draw):
    normals = np.array([p.normal for p in mesh.polygons]) / np.array(shape)
    size = np.linalg.norm(normals, axis=1)
    area = np.array([p.area for p in mesh.polygons]) * size
    normals /= size[:, None]
    best, turn = -1.0, None
    for _ in range(36):
        tried = Euler((draw.uniform(-0.7, 0.7), draw.uniform(-0.7, 0.7), draw.uniform(0, math.tau))).to_matrix()
        seen = area @ np.clip(normals @ np.array(flat @ tried).T @ np.array(out), 0, 1) ** 14
        if seen > best:
            best, turn = seen, tried
    return turn


def round_stones(mesh):
    at = np.array([v.co for v in mesh.vertices])
    middle = np.zeros(len(at) * 3)
    mesh.attributes["middle"].data.foreach_get("vector", middle)
    out = at - middle.reshape(-1, 3)
    out /= np.maximum(np.linalg.norm(out, axis=1, keepdims=True), 1e-9)
    normals = []
    for polygon in mesh.polygons:
        flat = np.array(polygon.normal)
        for v in polygon.vertices:
            n = flat + STONE_ROUND * out[v]
            normals.append((n / np.linalg.norm(n)).tolist())
    mesh.polygons.foreach_set("use_smooth", [True] * len(mesh.polygons))
    mesh.normals_split_custom_set(normals)


def heap_top(x, y, height, deep=math.inf):
    spread = 3.55 + 0.3 * np.sin(2.1 * x + 0.6) + 0.25 * np.sin(1.7 * y - 0.4)
    front = np.maximum(0, -(y + 0.2)) / spread
    side = np.abs(x) / (spread * (1 + 0.04 * np.maximum(0, y)))
    back = np.maximum(0, y - BACK_FROM) / deep
    far = np.maximum(0, np.sqrt(front ** 2 + side ** 2 + back ** 2) - 0.12) / 0.88
    crest = height - 0.33 * np.maximum(0, y - 0.9)
    return crest * (1 - np.clip(far, 0, 1.25) ** 0.95)


def ended(mesh, axis, end, held):
    at = np.array([v.co for v in mesh.vertices])
    middle = np.zeros(len(at) * 3)
    mesh.attributes["middle"].data.foreach_get("vector", middle)
    reach = at[:, axis].max() if end > 0 else at[:, axis].min()
    scale = (end - held) / (reach - held)
    for points in (at, middle.reshape(-1, 3)):
        past = (points[:, axis] - held) * np.sign(end) > 0
        points[past, axis] = held + (points[past, axis] - held) * scale
    mesh.vertices.foreach_set("co", at.ravel().tolist())
    mesh.attributes["middle"].data.foreach_set("vector", middle.tolist())
    mesh.update()


def rubble_heap(height=4.3):
    draw = random.Random(33)
    grid = lattice(9)
    pool = [source(rel) for rel in FRAGMENTS]
    great = [fragment(pool[k % 4], draw, 34) for k in range(8)]
    middling = [fragment(pool[k % 4], draw, 13) for k in range(14)]
    small = [fragment(pool[k % 3], draw, 8) for k in range(10)]
    parts = []

    def lie(mesh, x, y, size, sunk, lift=0.0):
        top = float(heap_top(np.array([x]), np.array([y]), height, BACK_DEEP)[0])
        e = 0.3
        around = heap_top(x + e * np.array([-1, 1, 0, 0]), y + e * np.array([0, 0, -1, 1]), height, BACK_DEEP)
        slope = Vector((float(around[0] - around[1]) / (2 * e), float(around[2] - around[3]) / (2 * e), 1.0))
        if top <= 0:
            top, slope = 0.0, Vector((0, 0, 1))
        flat = Matrix.Identity(3).lerp(Vector((0, 0, 1)).rotation_difference(slope.normalized()).to_matrix(), LIES_ALONG)
        shape = (size * draw.uniform(0.85, 1.35), size * draw.uniform(0.75, 1.1), size * draw.uniform(0.6, 0.95))
        aside = math.atan2(y - (3.0 if y <= BACK_FROM else -0.5), x) + draw.uniform(-FACES_FAN, FACES_FAN)
        out = Vector((math.cos(aside), math.sin(aside), (1.85 - top) / 4.5))
        turn = broad_face_out(mesh, flat, shape, out.normalized(), draw)
        copy = mesh.copy()
        copy.transform(Matrix.Translation((x, y, top + shape[2] * (0.5 - sunk) + lift)) @ (flat @ turn).to_4x4() @ Matrix.Diagonal((*shape, 1)))
        middle = copy.attributes.new("middle", "FLOAT_VECTOR", "POINT")
        middle.data.foreach_set("vector", [x, y, top + shape[2] * (0.5 - sunk) + lift] * len(copy.vertices))
        obj = bpy.data.objects.new("stone", copy)
        bpy.context.collection.objects.link(obj)
        parts.append(obj)

    axis = np.linspace(-3.9, 3.9, 21)
    deep = np.linspace(-3.9, 4.3, 17)
    gx, gy = np.meshgrid(axis, deep, indexing="ij")
    flat = np.stack([gx.ravel(), gy.ravel(), np.zeros(gx.size)], axis=1)
    bed = heap_top(flat[:, 0], flat[:, 1], height, BACK_DEEP) - 0.16 + rough(grid, flat, ((1.1, 0.16), (0.5, 0.1)))
    flat[:, 2] = np.maximum(bed, -0.4)
    faces = [(i * 17 + j, (i + 1) * 17 + j, (i + 1) * 17 + j + 1, i * 17 + j + 1) for i in range(20) for j in range(16)]
    under = new_object("under", flat, np.array(faces))
    cull(under.data, lambda c: c.z < -0.3)
    under.data.attributes.new("middle", "FLOAT_VECTOR", "POINT").data.foreach_set(
        "vector", [c for v in under.data.vertices for c in (v.co.x, v.co.y, -99.0)])
    parts.append(under)
    for x, y, size in ((-1.5, -1.0, 1.5), (1.35, -0.45, 1.6), (0.1, -2.0, 1.35), (-0.85, 0.4, 1.1), (2.35, -1.5, 1.2), (-2.5, 0.5, 1.3),
                       (0.55, -1.0, 1.0), (2.2, 1.0, 1.45), (-0.9, -2.9, 1.0), (-1.9, 2.2, 1.4), (1.5, 2.6, 1.3), (0.3, 0.7, 0.9)):
        lie(draw.choice(great), x, y, size, 0.42)
    laid, kept = 0, []
    while laid < 155:
        x, y = draw.uniform(-3.3, 3.3), draw.uniform(-3.4, 3.2)
        if heap_top(np.array([x]), np.array([y]), height)[0] < 0.15 or any(math.hypot(x - a, y - b) < 0.36 for a, b in kept):
            continue
        kept.append((x, y))
        lie(draw.choice(middling), x, y, 0.42 + 0.62 * draw.random() ** 1.7, 0.36)
        laid += 1
    laid = 0
    while laid < 150:
        x, y = draw.uniform(-4.2, 4.2), draw.uniform(-4.2, 3.0)
        top = heap_top(np.array([x]), np.array([y]), height)[0]
        if top < -0.75 or draw.random() > (1.0 if -0.3 < top < 1.2 else 0.3):
            continue
        lie(draw.choice(small), x, y, draw.uniform(0.15, 0.42), 0.26)
        laid += 1
    for x, y, size in ((-3.9, -1.7, 0.6), (1.6, -3.95, 0.5), (3.9, -2.2, 0.45)):
        lie(draw.choice(middling), x, y, size, 0.2)
    laid, kept = 0, []
    while laid < 26:
        x, y = draw.uniform(-3.6, 3.6), draw.uniform(1.4, 4.0)
        if heap_top(np.array([x]), np.array([y]), height, BACK_DEEP)[0] < 0.0 or any(math.hypot(x - a, y - b) < 0.5 for a, b in kept):
            if draw.random() > 0.02:
                continue
        kept.append((x, y))
        lie(draw.choice(middling), x, y, 0.65 + 0.6 * draw.random() ** 1.5, 0.36)
        laid += 1
    bpy.ops.object.select_all(action="DESELECT")
    for o in parts:
        o.select_set(True)
    bpy.context.view_layer.objects.active = parts[0]
    bpy.ops.object.join()
    obj = bpy.context.view_layer.objects.active
    obj.name = "Way_Rubble_Climb"
    mesh = obj.data
    cull(mesh, lambda c: c.z < -0.12)
    ended(mesh, 1, HEAP_BACK, 3.0)
    for side in HEAP_SIDES:
        ended(mesh, 0, side, math.copysign(3.4, side))
    round_stones(mesh)
    at = np.array([v.co for v in mesh.vertices])
    over = at[:, 2] - np.maximum(0, heap_top(at[:, 0], at[:, 1], height, BACK_DEEP))
    tint(mesh, 0.5 + 0.5 * np.clip((over + 0.12) / 0.34, 0, 1))
    return obj


def export(obj, out):
    mesh = obj.data
    for layer in list(mesh.uv_layers):
        mesh.uv_layers.remove(layer)
    for name in [a.name for a in mesh.color_attributes if a.name != "Color"]:
        mesh.color_attributes.remove(mesh.color_attributes[name])
    mesh.materials.clear()
    rock = bpy.data.materials.new("rock")
    rock.use_nodes = True
    shader = rock.node_tree.nodes["Principled BSDF"]
    shader.inputs["Base Color"].default_value = (0.13, 0.12, 0.11, 1)
    shader.inputs["Roughness"].default_value = 0.95
    mesh.materials.append(rock)
    mesh.polygons.foreach_set("material_index", [0] * len(mesh.polygons))
    mesh.validate()
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.export_scene.gltf(filepath=os.path.join(out, obj.name + ".glb"), use_selection=True, export_format="GLB", export_yup=True,
                              export_vertex_color="ACTIVE", export_all_vertex_colors=False)
    at = np.array([v.co for v in mesh.vertices])
    low, high = at.min(axis=0), at.max(axis=0)
    print("PIECE", obj.name, "triangles", triangles(mesh), "low", low.round(4).tolist(), "high", high.round(4).tolist())


def main():
    given = sys.argv[sys.argv.index("--") + 1:]
    for build in (rubble_heap, rock_face, rock_shaft, tor):
        if len(given) > 1 and build.__name__ not in given[1:]:
            continue
        bpy.ops.wm.read_factory_settings(use_empty=True)
        export(build(), given[0])


if __name__ == "__main__":
    main()
