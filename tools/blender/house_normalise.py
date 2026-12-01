"""A house model stood for the game (FEAT.271): turned so its way-in door is on its +Z wall, scaled so its longest side is `--long` metres, its
middle on the origin and its foot at 0. Nothing is decimated or remeshed. `--clean smoke`: what stands over the chimney's rim
is removed, and the red smear on the texture is painted out with the wall's colour round it. `--depth F`: the model's front-to-back axis scaled by F first,
where the generated mesh came out longer than its picture. `--clean turf_back`: its back half (a generated hill's flat wall) on a strip of the model's own grass, by UV. `--fill X,Z`: a hole in the front wall at that point closed from behind.

    $BLENDER_BIN -b --factory-startup -P tools/blender/house_normalise.py -- --input IN.glb --output OUT.glb --turn DEG --long M [--depth F] [--clean smoke|turf_back] [--fill X,Z]
"""
import os as _guard_os, sys as _guard_sys  # tools/write_guard.py: never over the input without --in-place
_guard_sys.path.insert(0, _guard_os.path.join(_guard_os.path.dirname(_guard_os.path.abspath(__file__)), ".."))
import write_guard  # noqa: E402
import bpy, bmesh, sys, math
import numpy as np
from mathutils import Matrix, Vector

argv = sys.argv[sys.argv.index("--") + 1:]
args = write_guard.pairs(argv)
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=args["--input"])
meshes = [o for o in bpy.context.scene.objects if o.type == "MESH"]
before = sum(len(o.data.polygons) for o in meshes)


def remove_smoke(ob, share):
    """The ribbon over the chimney: every vertex over `share` of the model's height (only the smoke stands that high)."""
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    world = ob.matrix_world
    zs = [(world @ v.co).z for v in bm.verts]
    line = min(zs) + (max(zs) - min(zs)) * share
    gone = [v for v, z in zip(bm.verts, zs) if z > line]
    print("house_normalise: the ribbon over %.3f: %d of %d vertices" % (line, len(gone), len(zs)))
    bmesh.ops.delete(bm, geom=gone, context="VERTS")
    bm.to_mesh(ob.data)
    bm.free()


def paint_out_red():
    """The red smear: strongly red texels of the base colour are filled in from the colours round them."""
    for image in bpy.data.images:
        if image.size[0] < 64 or "normal" in image.name.lower() or "metal" in image.name.lower() or "rough" in image.name.lower():
            continue
        w, h = image.size
        px = np.array(image.pixels[:], dtype=np.float32).reshape(h, w, 4)
        r, g, b = px[..., 0], px[..., 1], px[..., 2]
        red = (r > 0.25) & (r > g * 4.0) & (r > b * 4.0)
        if not red.any():
            continue
        ys, xs = np.nonzero(red)
        y0, y1, x0, x1 = max(ys.min() - 12, 0), min(ys.max() + 13, h), max(xs.min() - 12, 0), min(xs.max() + 13, w)
        patch = px[y0:y1, x0:x1]
        grown = red[y0:y1, x0:x1].copy()
        for _ in range(6):
            grown[1:] |= grown[:-1].copy(); grown[:-1] |= grown[1:].copy(); grown[:, 1:] |= grown[:, :-1].copy(); grown[:, :-1] |= grown[:, 1:].copy()
        for _ in range(200):               # filled in from its edge, so the wall and the shutter run on across it
            around = (np.roll(patch, 1, 0) + np.roll(patch, -1, 0) + np.roll(patch, 1, 1) + np.roll(patch, -1, 1)) / 4.0
            patch[grown, :3] = around[grown, :3]
        image.pixels[:] = px.ravel().tolist()
        image.pack()
        print("house_normalise: %s: %d red texels painted out" % (image.name, int(grown.sum())))


def fill_hole(ob, near):
    """A hole the generator left in the front wall: rays from the front find it round `near` (x, z in metres), and one quad just behind the wall closes it, laid
    over a patch of the texture in the wall's colour. The mesh is otherwise untouched."""
    from mathutils.bvhtree import BVHTree
    node = next(n for n in ob.data.materials[0].node_tree.nodes if n.type == "TEX_IMAGE" and n.image and n.image.colorspace_settings.name == "sRGB")
    w, h = node.image.size
    px = np.array(node.image.pixels[:], dtype=np.float32).reshape(h, w, 4)
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    bm.faces.ensure_lookup_table()
    tree = BVHTree.FromBMesh(bm)
    uv = bm.loops.layers.uv.active
    front = min(v.co.y for v in bm.verts) - 1.0
    step = 0.05
    def first(x, z):
        hit = tree.ray_cast(Vector((x, front, z)), Vector((0, 1, 0)))
        return (hit[0].y, hit[2]) if hit[0] is not None else (None, None)
    depths = [first(near[0] + i * step, near[1] + j * step)[0] for i in range(-50, 51, 5) for j in range(-50, 51, 5)]
    wall = float(np.median([d for d in depths if d is not None]))
    open_at = lambda x, z: (lambda d: d is None or d > wall + 0.6)(first(x, z)[0])
    start = (round(near[0] / step), round(near[1] / step))
    if not open_at(start[0] * step, start[1] * step):
        raise SystemExit("house_normalise: no hole at the --fill point")
    seen, stack = {start}, [start]
    while stack:
        i, j = stack.pop()
        for u in ((i + 1, j), (i - 1, j), (i, j + 1), (i, j - 1)):
            if u not in seen and abs(u[0] - start[0]) * step <= 1.3 and abs(u[1] - start[1]) * step <= 1.3 and open_at(u[0] * step, u[1] * step):
                seen.add(u)
                stack.append(u)
    reds = []
    for i in range(-30, 31, 2):
        for j in range(-30, 31, 2):
            depth, face = first(near[0] + i * step, near[1] + j * step)
            if face is not None and abs(depth - wall) < 0.2:
                c = np.mean([[l[uv].uv.x, l[uv].uv.y] for l in bm.faces[face].loops], axis=0)
                texel = px[min(int(c[1] * h), h - 1), min(int(c[0] * w), w - 1), :3]
                if texel[0] > texel[1] * 1.5:
                    reds.append(texel)
    colour = np.median(reds, axis=0)
    ty0, tx0, ty1, tx1 = largest_rect((np.abs(px[..., :3] - colour).sum(2) < 0.13) & (px[..., 0] > px[..., 1] * 1.6))
    y = wall + 0.03
    rows = {}
    for i, j in seen:
        rows.setdefault(j, []).append(i)
    z0, z1 = (min(rows) - 1) * step, (max(rows) + 1) * step
    x0, x1 = (min(min(v) for v in rows.values()) - 1) * step, (max(max(v) for v in rows.values()) + 1) * step
    for j, cells in rows.items():           # one strip per row of the hole, a cell wider each side, so it stays behind the wall and under the roof
        a, b = (min(cells) - 1) * step, (max(cells) + 1) * step
        low, high = (j - 0.5) * step, (j + 0.5) * step
        face = bm.faces.new([bm.verts.new((x, y, z)) for x, z in ((a, low), (b, low), (b, high), (a, high))])
        for loop in face.loops:
            loop[uv].uv = ((tx0 + 1 + (loop.vert.co.x - x0) / (x1 - x0) * (tx1 - tx0 - 3)) / w, (ty0 + 1 + (loop.vert.co.z - z0) / (z1 - z0) * (ty1 - ty0 - 3)) / h)
    bm.to_mesh(ob.data)
    bm.free()
    print("house_normalise: fill_hole: %d rows, %.2f x %.2f m, behind the wall at y %.2f, on a %d x %d patch" % (len(rows), x1 - x0, z1 - z0, y, tx1 - tx0, ty1 - ty0))


def largest_rect(mask):
    """(y0, x0, y1, x1) of the largest all-True rectangle of `mask`."""
    best, heights = (0, 0, 0, 0, 0), np.zeros(mask.shape[1], int)
    for y, row in enumerate(mask):
        heights = (heights + 1) * row
        stack = []
        for x, height in enumerate(list(heights) + [0]):
            start = x
            while stack and stack[-1][1] >= height:
                start, top = stack.pop()
                if top * (x - start) > best[0]:
                    best = (top * (x - start), y - top + 1, start, y + 1, x)
            stack.append((start, height))
    return best[1:]


def turf_tile(px, grass, width, height, block=14, seed=7):
    """A `width` x `height` tile of the model's own grass: blocks of real grass texels, overlapped and feathered so no square shows."""
    rng = np.random.default_rng(seed)
    whole = np.ones_like(grass)
    summed = np.cumsum(np.cumsum(grass.astype(np.int64), 0), 1)
    fits = summed[block:, block:] - summed[:-block, block:] - summed[block:, :-block] + summed[:-block, :-block] == block * block
    ys, xs = np.nonzero(fits)
    if len(ys) < 8:
        raise SystemExit("house_normalise: too little whole grass for a tile")
    ramp = np.minimum(np.arange(block) + 1, np.arange(block)[::-1] + 1) / (block / 2.0)
    feather = np.minimum.outer(np.minimum(ramp, 1.0), np.minimum(ramp, 1.0))[..., None]
    sum_rgb, sum_w = np.zeros((height, width, 3), np.float32), np.zeros((height, width, 1), np.float32)
    step = block // 2
    for y in range(-step, height, step):
        for x in range(-step, width, step):
            at = rng.integers(len(ys))
            patch = px[ys[at] + 1:ys[at] + 1 + block, xs[at] + 1:xs[at] + 1 + block, :3]
            y0, x0 = max(y, 0), max(x, 0)
            y1, x1 = min(y + block, height), min(x + block, width)
            cut = (y0 - y, x0 - x)
            sum_rgb[y0:y1, x0:x1] += (patch * feather)[cut[0]:cut[0] + y1 - y0, cut[1]:cut[1] + x1 - x0]
            sum_w[y0:y1, x0:x1] += feather[cut[0]:cut[0] + y1 - y0, cut[1]:cut[1] + x1 - x0]
    del whole
    return sum_rgb / np.maximum(sum_w, 1e-4)


def turf_back(ob):
    """The back half of a generated hill (the door is on -Y) drawn in the model's own turf: a strip of its grass is added under the texture and the back's
    faces get UVs over it. The mesh is untouched; only a chimney (brick, high up) keeps its old UVs."""
    material = next(m for m in ob.data.materials)
    node = next(n for n in material.node_tree.nodes if n.type == "TEX_IMAGE" and n.image and n.image.colorspace_settings.name == "sRGB")
    w, h = node.image.size
    px = np.array(node.image.pixels[:], dtype=np.float32).reshape(h, w, 4)
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    uv = bm.loops.layers.uv.active
    def colour(face):
        at = np.mean([[l[uv].uv.x, l[uv].uv.y] for l in face.loops], axis=0)
        return px[min(int(at[1] * h), h - 1) % h, min(int(at[0] * w), w - 1) % w, :3]
    zs, ys, xs = [v.co.z for v in bm.verts], [v.co.y for v in bm.verts], [v.co.x for v in bm.verts]
    top, y_mid = max(zs), (min(ys) + max(ys)) / 2
    brick = [f.calc_center_median() for f in bm.faces if f.calc_center_median().z > top * 0.62 and (lambda c: c[0] > c[1] * 1.4 and c[0] > c[2] * 1.4)(colour(f))]
    def in_chimney(c):
        return c.z > top * 0.55 and any(abs(c.x - f.x) < 0.45 and abs(c.y - f.y) < 0.45 for f in brick)
    up = ob.matrix_world.to_3x3()
    grass = np.zeros((h, w), bool)
    for face in bm.faces:
        if (up @ face.normal).normalized().z > 0.7:
            pts = [(l[uv].uv.x * w, l[uv].uv.y * h) for l in face.loops]
            grass[max(int(min(p[1] for p in pts)), 0):int(max(p[1] for p in pts)) + 1, max(int(min(p[0] for p in pts)), 0):int(max(p[0] for p in pts)) + 1] = True
    r, g, b = px[..., 0], px[..., 1], px[..., 2]
    grass &= (g > r * 0.95) & (g > b * 1.2) & (g > 0.04)
    span_x, span_z = max(xs) - min(xs), max(zs) - min(zs)
    strip = max(64, int(round(w * span_z / span_x)))
    strip = min(strip, h // 2)
    tile = turf_tile(px, grass, w, strip)
    grown = np.ones((h + strip, w, 4), np.float32)
    grown[:h] = px
    grown[h:, :, :3] = tile
    name = node.image.name                  # the same name: the game's import reads `<model>_<image name>.<ext>` beside the model
    node.image.name = name + "_old"
    image = bpy.data.images.new(name, w, h + strip, alpha=False)
    image.colorspace_settings.name = "sRGB"
    image.pixels[:] = grown.ravel().tolist()
    image.file_format = "PNG"
    image.pack()
    node.image = image
    mid_x = (min(xs) + max(xs)) / 2
    def wrap(co):           # along the back, and on round its two ends, so an end's faces do not smear into lines
        return co.x + (1 if co.x >= mid_x else -1) * max(co.y - y_mid, 0.0)
    us = [wrap(v.co) for v in bm.verts]
    low_u, high_u = min(us), max(us)
    done = 0
    for face in bm.faces:
        c = face.calc_center_median()
        back = c.y > y_mid and (up @ face.normal).normalized().z <= 0.7 and not in_chimney(c)
        for loop in face.loops:
            if back:
                loop[uv].uv = ((wrap(loop.vert.co) - low_u) / (high_u - low_u) * (w - 2) / w + 1 / w, (h + 1 + (loop.vert.co.z - min(zs)) / span_z * (strip - 2)) / (h + strip))
            else:
                loop[uv].uv = (loop[uv].uv.x, loop[uv].uv.y * h / (h + strip))
        done += back
    bm.to_mesh(ob.data)
    bm.free()
    print("house_normalise: turf_back: %d faces on a %d x %d strip of the model's grass" % (done, w, strip))


if args.get("--clean") == "smoke":
    for ob in meshes:
        remove_smoke(ob, 0.825)
    paint_out_red()
turn = Matrix.Scale(float(args.get("--depth", 1.0)), 4, (0, 1, 0)) @ Matrix.Rotation(math.radians(float(args.get("--turn", 0.0))), 4, "Z")
for ob in meshes:
    ob.matrix_world = turn @ ob.matrix_world
bpy.context.view_layer.update()
points = [ob.matrix_world @ v.co for ob in meshes for v in ob.data.vertices]
low = Vector((min(p.x for p in points), min(p.y for p in points), min(p.z for p in points)))
high = Vector((max(p.x for p in points), max(p.y for p in points), max(p.z for p in points)))
scale = float(args["--long"]) / max(high.x - low.x, high.y - low.y)
move = Matrix.Scale(scale, 4) @ Matrix.Translation(Vector((-(low.x + high.x) / 2, -(low.y + high.y) / 2, -low.z)))
for ob in meshes:
    ob.matrix_world = move @ ob.matrix_world
    bpy.context.view_layer.objects.active = ob
    bpy.ops.object.select_all(action="DESELECT")
    ob.select_set(True)
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
if args.get("--clean") == "smoke":              # the smear is a small flap of its own on the back shutter: its two loose sheets go with it
    for ob in meshes:
        bm = bmesh.new()
        bm.from_mesh(ob.data)
        seen, gone = set(), []
        for v in bm.verts:
            if v.index in seen:
                continue
            stack, part = [v], []
            seen.add(v.index)
            while stack:
                u = stack.pop()
                part.append(u)
                for e in u.link_edges:
                    w = e.other_vert(u)
                    if w.index not in seen:
                        seen.add(w.index)
                        stack.append(w)
            if len(part) <= 20 and all(2.15 <= u.co.x <= 2.78 and 2.45 <= u.co.y <= 2.65 and 1.0 <= u.co.z <= 1.72 for u in part) and \
                    max(u.co.z for u in part) - min(u.co.z for u in part) > 0.5:
                gone += part
        print("house_normalise: the smear's flap: %d vertices" % len(gone))
        bmesh.ops.delete(bm, geom=gone, context="VERTS")
        bm.to_mesh(ob.data)
        bm.free()
if args.get("--clean") == "turf_back":
    for ob in meshes:
        turf_back(ob)
if args.get("--fill"):
    fill_hole(meshes[0], [float(v) for v in args["--fill"].split(",")])
after = sum(len(o.data.polygons) for o in meshes)
print("house_normalise: %s: faces %d -> %d, %.2f x %.2f x %.2f m" % (args["--output"], before, after, (high.x - low.x) * scale, (high.y - low.y) * scale, (high.z - low.z) * scale))
bpy.ops.export_scene.gltf(filepath=args["--output"], export_format="GLB", export_apply=False, export_yup=True)
