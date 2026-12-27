"""Cuts a building model's doors out and makes each a movable leaf (FEAT.324;
the user, 2026-11-19, on the ruined castle of the Broken Road: "remove the gate, cut a hole, place proper door leafs on
all 3 exits"). Draw the building with its doors shut; this tool opens them.

    $BLENDER_BIN -b --factory-startup -P tools/blender/door_leaves.py -- \
        --input model.glb --spec openings.json --output /path/stem

The model at its installed size, Blender axes (X east, Y north, Z up). Spec: {"openings": [{"name": "leaf_<name>",
"wall": "S|N|E|W", "at": metres along the wall (X for S/N walls; for E/W along +Y on E and -Y on W), "width",
"sill" (the threshold's height over the model's floor, 0 when left out: the opening's bottom and the leaf's hinge stand on it, what is
below it stays, such as the steps up to a raised gate), "height" (the crown, over the sill), "spring" (where a round top starts, over the
sill; leave out for a square hole), "leaf": "from_wall" (the wall's
own faces inside the opening: a painted door, a secret stone) | "from_wall_double" (the same, split at the middle) |
"planks" (a plank leaf in the painted door's wood), "thickness", "recess" (the leaf's front behind the wall face;
negative sits it on the face), "grow" (a leaf bigger than the hole by so much each side, to cover the frame), "back":
true for a dark closed reveal behind (a hollow building; "reveal" its depth), "open": true for a ruin, seen from
inside: no dark back whatever else is said, no face on the darkest texel, the lining in the wall's own skin and no deeper than the measured wall (a
wall of one sheet, with nothing within 0.6 behind it: no deeper than the leaf), "face" (the wall's depth on the inward axis, where the model's doorway is an open hole and rays would find the far wall), "swing" (degrees, outward), "slide" and
"aside" (a stone block pulled out and moved along the wall)}]}

Each opening is cut out within the wall's own depth (rays find its front and back face), lined in the texture's
darkest texel, and its leaf made a node of its own with its origin on the hinge. Writes stem_closed.glb (leaves shut),
stem_open.glb (all open, outward) and stem_openings.json (each opening's wall, centre, size, through or closed behind;
`nodes`: each leaf node's hinge and its open pose in the GLB's own frame, +Y up: {"node", "hinge" [x, y, z], "turn" degrees
about +Y} or {"node", "hinge", "slide" [x, y, z]}, which is what the game moves it by). Nothing is decimated or smoothed; the
original stays the source. Normally run through tools/gem_leaves.py, which writes the spec from a gem row.
"""
import os as _guard_os, sys as _guard_sys  # tools/write_guard.py: never over the input without --in-place
_guard_sys.path.insert(0, _guard_os.path.join(_guard_os.path.dirname(_guard_os.path.abspath(__file__)), ".."))
import write_guard  # noqa: E402
import bpy, bmesh, sys, json, math
from mathutils import Vector, Matrix
from mathutils.bvhtree import BVHTree

argv = sys.argv[sys.argv.index("--") + 1:]
args = write_guard.pairs(argv)
spec = json.load(open(args["--spec"]))
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=args["--input"])
meshes = [o for o in bpy.context.scene.objects if o.type == "MESH"]
castle = meshes[0]
bpy.context.view_layer.objects.active = castle
for part in meshes:
    part.select_set(True)
if len(meshes) > 1:
    bpy.ops.object.join()
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
castle.name = "castle"
me = castle.data
# The opening's heights are over the model's bottom: a model made around its middle (Meshy's) is stood on Z = 0 first.
BOTTOM = min(v.co.z for v in me.vertices)
me.transform(Matrix.Translation((0, 0, -BOTTOM)))
me.update()
mat = me.materials[0]
img = next(n.image for n in mat.node_tree.nodes if n.type == "TEX_IMAGE" and n.image)
W, H = img.size
PX = img.pixels[:]


def darkest_texel():
    best = None
    for i in range(24):
        for j in range(24):
            x, y = int((i + .5) / 24 * W), int((j + .5) / 24 * H)
            a = (y * W + x) * 4
            lum = PX[a] + PX[a + 1] + PX[a + 2]
            if PX[a + 3] > .5 and lum > 0.03 and (best is None or lum < best[0]):
                best = (lum, ((i + .5) / 24, (j + .5) / 24))
    return best[1]


DARK = darkest_texel()

# Wall frames: outward normal, along-axis, depth axis pointing INTO the building.
FRAMES = {
    "S": (Vector((0, -1, 0)), Vector((1, 0, 0))),
    "N": (Vector((0, 1, 0)), Vector((-1, 0, 0))),
    "E": (Vector((1, 0, 0)), Vector((0, 1, 0))),
    "W": (Vector((-1, 0, 0)), Vector((0, -1, 0))),
}


def outline_points(o, n=10):
    """The opening's outline in (along, z), counter-clockwise from the bottom left, a round top above spring. On the floor it runs on under
    the model, so that the cut takes the wall's foot; on a raised sill it stops there."""
    hw = o["width"] / 2
    sill = sill_of(o)
    spring = sill + o.get("spring", o["height"])
    bottom = sill if sill > 0 else -0.3
    pts = [(-hw, bottom), (hw, bottom), (hw, spring)]
    rise = sill + o["height"] - spring
    if rise > 0.01:
        for k in range(1, n):
            t = math.pi * k / n
            pts.append((hw * math.cos(t), spring + rise * math.sin(t)))
    pts.append((-hw, spring))
    return pts


def sill_of(o):
    """The opening's threshold over the model's floor."""
    return float(o.get("sill", 0.0))


def frame_of(o):
    out, along = FRAMES[o["wall"]]
    return out, along, -out


def to_local(o, co):
    out, along, inn = frame_of(o)
    base = along * o["at"]
    rel = co - base
    return rel.dot(along), co.z, rel.dot(inn)  # along, up, depth (into the building, from the axis line)


def from_local(o, a, z, d):
    out, along, inn = frame_of(o)
    return along * o["at"] + along * a + inn * d + Vector((0, 0, z))


def bvh():
    bm = bmesh.new()
    bm.from_mesh(me)
    t = BVHTree.FromBMesh(bm)
    bm.free()
    return t


CROWN_GAP = 0.25       # metres of open air under an opening's crown that a jagged leaf top may leave


def wall_depths(o):
    """Front and back face of the wall at the opening, along the inward axis: the first hit from outside and the
    surface after it (the courtyard face), or None for the back where the next hit is far (a hollow tower)."""
    if "face" in o:         # a model whose doorway is an open hole: no wall on the door's line for a ray to find, so its face is stated (house_models.py)
        return float(o["face"]), float(o["face"]) + float(o.get("reveal", 0.7))
    tree = bvh()
    out, along, inn = frame_of(o)
    fronts, backs = [], []
    for a in (-o["width"] * .3, 0, o["width"] * .3):
        for z in (0.5, 1.0, min(1.5, o["height"] * .7)):
            start = from_local(o, a, sill_of(o) + z, 0) + out * 12
            hit = tree.ray_cast(start, inn, 30)
            if hit[0] is None:
                continue
            d0 = to_local(o, hit[0])[2]
            fronts.append(d0)
            nxt = tree.ray_cast(hit[0] + inn * 0.02, inn, 30)
            if nxt[0] is not None:
                backs.append(to_local(o, nxt[0])[2])
    d0 = sorted(fronts)[len(fronts) // 2]
    d1 = sorted(backs)[len(backs) // 2] if backs else d0 + 0.6
    return d0, d1


def crown_in_air(o, d0):
    """Whether the opening's top stands above the wall: no mesh at the wall's depth within CROWN_GAP under the crown, at any of six spots across it (a
    leaf's top may be jagged). The Outpost's gates: a 2.80 m record on 2.04 m leaves lined the opening up into the open air, a dark frame hanging there."""
    tree = bvh()
    out, _along, inn = frame_of(o)
    top = sill_of(o) + o["height"]
    for step in range(int(CROWN_GAP / 0.05) + 1):
        for a in (-.4, -.25, -.1, .1, .25, .4):
            hit = tree.ray_cast(from_local(o, a * o["width"], top - step * 0.05, 0) + out * 12, inn, 30)
            if hit[0] is not None and to_local(o, hit[0])[2] < d0 + 0.6:
                return False
    return True


def wall_skin(o, tree, a, z, d0):
    """Four UVs from the largest front face of the wall round the point (a, z) beside an opening."""
    point = from_local(o, a, z, d0)
    out = frame_of(o)[0]
    uvs = me.uv_layers.active.data
    faces = [me.polygons[i] for _co, _normal, i, _far in tree.find_nearest_range(point, 0.3) if me.polygons[i].normal.dot(out) > 0.3]
    face = max(faces, key=lambda p: p.area) if faces else me.polygons[tree.find_nearest(point)[2]]
    corners = [tuple(uvs[i].uv) for i in face.loop_indices][:3]
    return corners + [tuple(sum(c[k] for c in corners) / 3 for k in range(2))]


def lining_uvs(o, tree, a, z, d0):
    """The UVs of a lining or floor quad at the outline point (a, z): the wall's skin just beyond it in a ruin, else the darkest texel."""
    if not o.get("open"):
        return [DARK] * 4
    da, dz = a, z - (sill_of(o) + o["height"] / 2)
    step = 0.15 / max(1e-6, math.hypot(da, dz))
    return wall_skin(o, tree, a + da * step, z + dz * step, d0)


def near(bm, o, d0, d1):
    """The geometry round the opening, all a cutting plane may touch: an infinite plane through the whole model multiplied its triangles
    (13,885 to 65,643 on the castle) and scored every wall it crossed."""
    hw = o["width"] / 2 + 0.3
    faces = []
    for f in bm.faces:
        loc = [to_local(o, v.co) for v in f.verts]
        if max(l[0] for l in loc) >= -hw and min(l[0] for l in loc) <= hw and min(l[1] for l in loc) <= sill_of(o) + o["height"] + 0.3 \
                and max(l[1] for l in loc) >= sill_of(o) - 0.3 \
                and max(l[2] for l in loc) >= d0 - 0.4 and min(l[2] for l in loc) <= d1 + 0.3:
            faces.append(f)
    edges = {e for f in faces for e in f.edges}
    verts = {v for f in faces for v in f.verts}
    return list(verts) + list(edges) + faces


def inside(pts, a, z, eps=1e-5):
    n = len(pts)
    for i in range(n):
        (x0, y0), (x1, y1) = pts[i], pts[(i + 1) % n]
        if ((x1 - x0) * (z - y0) - (y1 - y0) * (a - x0)) / max(1e-9, ((x1 - x0) ** 2 + (y1 - y0) ** 2) ** 0.5) < -eps:
            return False
    return True


report = []
leaves = []
for o in spec["openings"]:
    d0, d1 = wall_depths(o)
    in_air = crown_in_air(o, d0)
    thick = d1 - d0
    hollow = not o.get("open") and (o.get("back", False) or thick > 1.6)
    if o.get("open"):
        d1 = d1 if d1 - d0 <= 0.6 else d0 + o.get("recess", 0.15) + o.get("thickness", 0.1)
    elif hollow:
        d1 = d0 + o.get("reveal", 0.7)
    pts = outline_points(o)
    sill = sill_of(o)
    out, along, inn = frame_of(o)
    tree = bvh()
    bm = bmesh.new()
    bm.from_mesh(me)
    uvl = bm.loops.layers.uv.verify()
    n = len(pts)
    for i in range(n):
        (a0, z0), (a1, z1) = pts[i], pts[(i + 1) % n]
        p0 = from_local(o, a0, z0, 0)
        p1 = from_local(o, a1, z1, 0)
        edge = p1 - p0
        normal = edge.cross(inn).normalized()
        bmesh.ops.bisect_plane(bm, geom=near(bm, o, d0, d1), dist=1e-4, plane_co=p0, plane_no=normal)
    if o["leaf"] == "from_wall_double":
        bmesh.ops.bisect_plane(bm, geom=near(bm, o, d0, d1), dist=1e-4, plane_co=from_local(o, 0, 0, 0), plane_no=along)
    # Depth planes so only this wall's stretch is taken.
    for d in (d0 - 0.25, d1 + (0.02 if hollow else 0.15)):
        bmesh.ops.bisect_plane(bm, geom=near(bm, o, d0, d1), dist=1e-4, plane_co=from_local(o, 0, 0, d), plane_no=inn)
    gone = []
    front = []
    for f in bm.faces:
        a, z, d = to_local(o, f.calc_center_median())
        if inside(pts, a, z) and d0 - 0.25 < d < d1 + (0.02 if hollow else 0.15):
            gone.append(f)
            # Only faces lying wholly inside the outline and on the face: a strap face that runs on past the jamb
            # stood out of the swung leaf as a rod.
            loc = [to_local(o, v.co) for v in f.verts]
            if f.normal.dot(out) > 0.3 and all(inside(pts, la, max(lz, sill) + 0.001, 0.03) and abs(ld - d0) < 0.2 for la, lz, ld in loc):
                front.append(f)
    # The leaf from the wall's own faces (painted gate, flush stone block).
    leaf_geo = None
    if o["leaf"].startswith("from_wall") and front:
        leaf_geo = [(tuple(tuple(v.co) for v in f.verts), tuple(tuple(l[uvl].uv) for l in f.loops)) for f in front]
    bmesh.ops.delete(bm, geom=gone, context="FACES")
    skins = [lining_uvs(o, tree, (pts[i][0] + pts[(i + 1) % n][0]) / 2, (max(pts[i][1], sill) + max(pts[(i + 1) % n][1], sill)) / 2, d0)
             for i in range(n)]
    floor_skin = lining_uvs(o, tree, -o["width"] / 2, sill + 0.3, d0)
    for i in range(n):
        (a0, z0), (a1, z1) = pts[i], pts[(i + 1) % n]
        if max(z0, z1) <= sill:
            continue
        z0, z1 = max(z0, sill), max(z1, sill)
        # (a hidden stone's lining starts behind the wall's face: a lip in front of it drew the secret door's outline on the plain wall)
        lip = d0 + 0.04 if o.get("slide") else d0 - 0.05
        vs = [bm.verts.new(from_local(o, a0, z0, lip)), bm.verts.new(from_local(o, a1, z1, lip)),
              bm.verts.new(from_local(o, a1, z1, d1)), bm.verts.new(from_local(o, a0, z0, d1))]
        f = bm.faces.new(vs)
        f.normal_update()
        c = f.calc_center_median()
        mid = from_local(o, 0, sill + o["height"] / 2, (d0 + d1) / 2)
        if f.normal.dot(mid - c) < 0:
            f.normal_flip()
        for l, uv in zip(f.loops, skins[i], strict=True):
            l[uvl].uv = uv
    hw = o["width"] / 2
    lip = d0 + 0.04 if o.get("slide") else d0 - 0.05
    fl = bm.faces.new([bm.verts.new(from_local(o, -hw, sill + 0.02, lip)), bm.verts.new(from_local(o, hw, sill + 0.02, lip)),
                       bm.verts.new(from_local(o, hw, sill + 0.02, d1)), bm.verts.new(from_local(o, -hw, sill + 0.02, d1))])
    fl.normal_update()
    if fl.normal.z < 0:
        fl.normal_flip()
    for l, uv in zip(fl.loops, floor_skin, strict=True):
        l[uvl].uv = uv
    if hollow:
        back = [bm.verts.new(from_local(o, a, max(z, sill), d1)) for a, z in pts]
        bf = bm.faces.new(back)
        bf.normal_update()
        if bf.normal.dot(out) < 0:
            bf.normal_flip()
        for l in bf.loops:
            l[uvl].uv = DARK
    bm.to_mesh(me)
    bm.free()
    me.update()
    report.append({"name": o["name"], "wall": o["wall"], "at": o["at"], "width": o["width"], "height": o["height"], "sill": sill,
                   "front": round(d0, 3), "back": round(d1, 3), "through": not hollow, "faces_cut": len(gone), "crown_in_air": in_air,
                   "leaf": o["leaf"], "centre": [round(x, 3) for x in from_local(o, 0, 0, d0)]})
    leaves.append((o, d0, d1, leaf_geo, pts))


def gate_uv_box():
    """UV box of the painted gate: the planks, used to skin a plank leaf."""
    for o, d0, d1, geo, pts in leaves:
        if geo:
            # The biggest single painted face: one stretch of planks, not the whole atlas between islands.
            def area(f):
                vs = [Vector(c) for c in f[0]]
                return sum(((vs[i] - vs[0]).cross(vs[i + 1] - vs[0])).length for i in range(1, len(vs) - 1)) / 2
            best = max(geo, key=area)
            us = best[1]
            return (min(u for u, v in us), min(v for u, v in us), max(u for u, v in us), max(v for u, v in us))
    return None


def wood_uv_box():
    """UV box of the texture's most door-brown patch: the skin of a plank leaf where the model has no painted door to take it from (an open doorway)."""
    n, best = 32, None
    for i in range(n):
        for j in range(n):
            texels = [(int((i + (s + .5) / 4) / n * W), int((j + (r + .5) / 4) / n * H)) for s in range(4) for r in range(4)]
            rgb = [sum(PX[(y * W + x) * 4 + c] for x, y in texels) / len(texels) for c in range(3)]
            miss = abs(rgb[0] - 0.30) + abs(rgb[1] - 0.17) + abs(rgb[2] - 0.08)
            if best is None or miss < best[0]:
                best = (miss, (i / n, j / n, (i + 1) / n, (j + 1) / n))
    return best[1]


PLANK = None


def make_leaf(name, o, d0, pts_leaf, thickness, recess, geo=None, hinge_a=None):
    """A leaf as its own object: the outline (or the wall's faces) as a front, extruded by thickness, its origin on the
    hinge line (hinge_a along the wall) at the leaf's back plane."""
    global PLANK
    mesh = bpy.data.meshes.new(name)
    bm = bmesh.new()
    uvl = bm.loops.layers.uv.verify()
    dfront = d0 + recess
    sill = sill_of(o)
    if geo:
        for vs, uvs in geo:
            nv = []
            for co in vs:
                a, z, d = to_local(o, Vector(co))
                # (a stone block keeps the wall's own relief, so that shut it is that wall; a leaf is laid flat in its plane)
                nv.append(bm.verts.new(from_local(o, a, z, d if o.get("slide") else dfront)))
            try:
                f = bm.faces.new(nv)
            except ValueError:
                continue
            for l, uv in zip(f.loops, uvs):
                l[uvl].uv = uv
    else:
        box = PLANK
        vs = [bm.verts.new(from_local(o, a, max(z, sill), dfront)) for a, z in pts_leaf]
        f = bm.faces.new(vs)
        amin = min(a for a, z in pts_leaf); amax = max(a for a, z in pts_leaf)
        zmax = max(z for a, z in pts_leaf)
        for l in f.loops:
            a, z, d = to_local(o, l.vert.co)
            u = box[0] + (a - amin) / (amax - amin) * (box[2] - box[0])
            v = box[1] + (max(z, sill) - sill) / (zmax - sill) * (box[3] - box[1])
            l[uvl].uv = (u, v)
    # Extrude backward by thickness.
    faces = bm.faces[:]
    for f in faces:
        f.normal_update()
    ret = bmesh.ops.extrude_face_region(bm, geom=faces)
    newv = [e for e in ret["geom"] if isinstance(e, bmesh.types.BMVert)]
    out, along, inn = frame_of(o)
    bmesh.ops.translate(bm, verts=newv, vec=inn * thickness)
    for f in bm.faces:
        f.normal_update()
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    bm.to_mesh(mesh)
    bm.free()
    ob = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(ob)
    mesh.materials.append(mat)
    pivot = from_local(o, hinge_a if hinge_a is not None else 0.0, sill, dfront)
    mesh.transform(Matrix.Translation(-pivot))
    ob.location = pivot
    return ob


PLANK = gate_uv_box() or wood_uv_box()
made = []
for o, d0, d1, geo, pts in leaves:
    hw = o["width"] / 2
    t = o.get("thickness", 0.1)
    rec = o.get("recess", 0.15)
    g = o.get("grow", 0.0)
    sill = sill_of(o)      # (a grown leaf grows up from its sill)
    inset = [(a * 0.97, z) for a, z in pts] if not g else \
        [(a * (1 + 2 * g / o["width"]), sill + (z - sill) * (1 + g / o["height"]) if z > sill else z) for a, z in pts]
    if o["leaf"] == "from_wall_double" and geo:
        left = [f for f in geo if to_local(o, Vector(tuple(sum(c[i] for c in f[0]) / len(f[0]) for i in range(3))))[0] < 0]
        right = [f for f in geo if f not in left]
        if not left or not right:
            sys.exit("door_leaves: %s: the wall has no faces on one half of the opening: move it, or use a plank leaf" % o["name"])
        made.append((make_leaf(o["name"] + "_l", o, d0, inset, t, rec, left, -hw), o, -1))
        made.append((make_leaf(o["name"] + "_r", o, d0, inset, t, rec, right, hw), o, 1))
    elif o["leaf"] == "from_wall" and geo:
        # (a stone block slides, so its origin is its middle; a single leaf cut from the wall turns on its jamb)
        made.append((make_leaf(o["name"], o, d0, inset, t, rec, geo, 0.0 if o.get("slide") else -hw), o, 0 if o.get("slide") else -1))
    else:
        made.append((make_leaf(o["name"], o, d0, inset, t, rec, None, min(a for a, z in inset)), o, -1))

stem = args["--output"]


def export(path):
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", export_yup=True, use_selection=False)


def gltf(v):
    """A Blender vector (X east, Y north, Z up) in the GLB's frame (+Y up, +Z south)."""
    return [round(v.x, 4), round(v.z, 4), round(-v.y, 4)]


export(stem + "_closed.glb")
nodes = []
for ob, o, side in made:
    out, along, inn = frame_of(o)
    pose = {"node": ob.name, "opening": o["name"], "hinge": gltf(ob.location)}
    if o.get("slide"):
        move = -inn * o["slide"] + along * o.get("aside", 0.0)
        pose["slide"] = gltf(move)
        ob.location = ob.location + move
    else:
        ang = math.radians(o.get("swing", 80)) * (side if side else -1)
        pose["turn"] = round(math.degrees(ang), 3)     # about Blender's +Z, which is the GLB's +Y
        ob.rotation_euler = (0, 0, ang)
    nodes.append(pose)
export(stem + "_open.glb")
json.dump({"openings": report, "leaves": [ob.name for ob, o, s in made], "nodes": nodes}, open(stem + "_openings.json", "w"), indent=1)
print("TRIAL", json.dumps(report))
