"""Normalise a weapon model into Indemma's hand-prop convention and export it as a GLB.

Run headless, at low priority:

    $BLENDER_BIN -b --factory-startup -P tools/blender/normalise_weapon.py -- \
        --input RAW.fbx --output assets/weapons/meshy/Sword.glb --kind sword [options]
    $BLENDER_BIN -b --factory-startup -P tools/blender/normalise_weapon.py -- \
        --batch data/weapons.json --raw "$(tools/store_paths.py beside)/assets/packs" [--only NAME ...]

The convention (docs/current/assets-and-models.md, "Weapons"; what src/runtime/bodies/weapon_props.gd expects):

- One mesh, transforms applied, no armature or skin (a bow keeps its mesh at rest), flat shaded,
  decimated only above --max-tris (1500), no Draco.
- glTF axes: +Y runs along the blade or haft from the grip to the tip, +X is the edge (the wider
  cross axis; for a single-sided head, the side the head reaches out to), +Z the flat.
- The origin is the grip: for blades (sword, greatsword, dagger, curved, rapier, cleaver) where the
  hilt meets the guard's lower end, or where the handle meets the blade when there is no guard;
  hafted weapons (axe, greataxe, hammer, mace, club, flail, tool) 25% up from the butt; spears,
  polearms and staffs 45%; a crossbow 30% up its stock; bows at the riser. The cross position is the
  centre of the section there, so the haft passes through the origin.
- Length along +Y is --length (1.0). Shields: centre origin, face toward +Z, largest dimension 1.0,
  +Y up (the wider end up, as a heater shield's). Bows: limbs along +/-Y, string toward -Z.
- Materials: a textured pack's material is renamed (--material-name, "palette") and exported
  without its image (--no-images), so every model of a pack shares one texture through one external
  material that the model's .import file points at (see data/weapons.json "materials"). Flat-colour
  materials keep their names and are shared the same way.

Meshy (tools/meshy/prompt.py) results go through the same pass with --source meshy, which also
rejects results too thin to read (exit code 3): one whose widest section is under --min-width
(0.03) of its length, or whose flat is under --min-thickness (0.008), and decimates to 600 triangles.

Every run prints one line per model starting with "WEAPON " and a JSON object: what was done,
the bounds after, the grip chosen and why. Exit code 0 when every model passed, 1 on an error,
3 when a model was rejected as too thin.
"""

import os as _guard_os, sys as _guard_sys  # tools/write_guard.py: never over the input without --in-place
_guard_sys.path.insert(0, _guard_os.path.join(_guard_os.path.dirname(_guard_os.path.abspath(__file__)), ".."))
import write_guard  # noqa: E402
import argparse
import json
import math
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
from bake.shared import paths as store_paths  # noqa: E402
import bmesh
import bpy
from mathutils import Matrix, Vector

BLADES = {"sword", "greatsword", "dagger", "curved", "rapier", "cleaver", "knife"}
HAFTED = {"axe", "greataxe", "hammer", "mace", "club", "flail", "tool", "spade"}
POLES = {"spear", "polearm", "staff"}
BOWS = {"bow"}
CROSSBOWS = {"crossbow"}
SHIELDS = {"shield"}
KINDS = BLADES | HAFTED | POLES | BOWS | CROSSBOWS | SHIELDS | {"whip", "sling", "odd"}

# How far up from the butt the grip sits, as a share of the length, per family.
GRIP_SHARE = {"hafted": 0.25, "pole": 0.45, "crossbow": 0.30}
SLICES = 64


def parse(argv):
    p = argparse.ArgumentParser(prog="normalise_weapon.py")
    p.add_argument("--input")
    p.add_argument("--output")
    p.add_argument("--kind", default="sword")
    p.add_argument("--batch", help="a JSON file with a 'sources' map: output path -> job")
    p.add_argument("--raw", default=os.path.join(store_paths.beside_checkout(), "assets", "packs"), help="root for batch 'from' paths")
    p.add_argument("--root", default=".", help="root for batch output paths (the repository)")
    p.add_argument("--only", nargs="*", default=[], help="batch: only outputs whose name has one of these")
    p.add_argument("--grip", type=float, default=None, help="grip as a share of the length from the butt")
    p.add_argument("--flip", action="store_true", help="swap tip and butt after the automatic choice")
    p.add_argument("--flip-edge", action="store_true", help="swap +X and -X after the automatic choice")
    p.add_argument("--flip-face", action="store_true", help="shields and bows: swap +Z and -Z")
    p.add_argument("--long-axis", choices=["x", "y", "z"], default=None, help="source axis along the weapon")
    p.add_argument("--edge-axis", choices=["x", "y", "z"], default=None, help="source axis of the edge")
    p.add_argument("--length", type=float, default=1.0)
    p.add_argument("--max-tris", type=int, default=1500)
    p.add_argument("--drop", nargs="*", default=[], help="mesh object names to leave out")
    p.add_argument("--material-name", default=None, help="rename a single textured material to this")
    p.add_argument("--no-images", action="store_true", help="export materials without their images")
    p.add_argument("--source", choices=["pack", "meshy"], default="pack")
    p.add_argument("--min-width", type=float, default=None, help="reject below this section width (share of length)")
    p.add_argument("--min-thickness", type=float, default=None, help="reject below this flat thickness (share)")
    p.add_argument("--dry-run", action="store_true", help="measure and report, write nothing")
    args = write_guard.parse(p, argv)
    if args.source == "meshy":
        if args.min_width is None:
            args.min_width = 0.03
        if args.min_thickness is None:
            args.min_thickness = 0.008
        if args.max_tris == 1500:
            args.max_tris = 600
    return args


def family(kind):
    if kind in BLADES:
        return "blade"
    if kind in HAFTED:
        return "hafted"
    if kind in POLES:
        return "pole"
    if kind in BOWS:
        return "bow"
    if kind in CROSSBOWS:
        return "crossbow"
    if kind in SHIELDS:
        return "shield"
    return "hafted"


# -- Loading --------------------------------------------------------------------------------------

def clear():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def load(path):
    ext = os.path.splitext(path)[1].lower()
    if ext == ".fbx":
        bpy.ops.import_scene.fbx(filepath=path)
    elif ext in (".glb", ".gltf"):
        bpy.ops.import_scene.gltf(filepath=path)
    elif ext == ".obj":
        bpy.ops.wm.obj_import(filepath=path)
    else:
        raise ValueError("unknown format: " + path)


def one_mesh(drop):
    """Joins every mesh into one object in world space, with no armature, skin or parent left.
    A skinned mesh (the bows) is kept at its rest shape: the modifier is removed, not applied."""
    scene = bpy.context.scene
    meshes = []
    for obj in list(scene.objects):
        if obj.type != "MESH":
            continue
        if obj.name in drop or obj.name.strip() in drop:
            continue
        # A mesh with no material at all is a stray helper (the Goblin bow ships an icosphere).
        if not any(slot.material for slot in obj.material_slots) and len(scene.objects) > 1:
            continue
        meshes.append(obj)
    if not meshes:
        raise ValueError("no mesh to keep")
    joined = []
    for obj in meshes:
        for mod in list(obj.modifiers):
            obj.modifiers.remove(mod)
        world = obj.matrix_world.copy()
        data = obj.data.copy()
        data.transform(world)
        for group in list(obj.vertex_groups):
            obj.vertex_groups.remove(group)
        joined.append((data, obj))
    target_data = joined[0][0]
    target = bpy.data.objects.new("Weapon", target_data)
    scene.collection.objects.link(target)
    bm = bmesh.new()
    materials = []
    for data, _obj in joined:
        # Material slots are merged by material, then the faces are re-pointed.
        remap = []
        for mat in data.materials:
            if mat not in materials:
                materials.append(mat)
            remap.append(materials.index(mat))
        before = len(bm.faces)
        bm.from_mesh(data)
        bm.faces.ensure_lookup_table()
        for face in bm.faces[before:]:
            if remap:
                face.material_index = remap[min(face.material_index, len(remap) - 1)]
    out = bpy.data.meshes.new("Weapon")
    bm.to_mesh(out)
    bm.free()
    for mat in materials:
        out.materials.append(mat)
    target.data = out
    for obj in list(scene.objects):
        if obj != target:
            bpy.data.objects.remove(obj, do_unlink=True)
    target.matrix_world = Matrix.Identity(4)
    return target


def tri_count(mesh):
    return sum(len(p.vertices) - 2 for p in mesh.polygons)


# -- Measuring ------------------------------------------------------------------------------------

def points(obj):
    return [v.co.copy() for v in obj.data.vertices]


def extents(pts):
    lo = Vector((min(p[i] for p in pts) for i in range(3)))
    hi = Vector((max(p[i] for p in pts) for i in range(3)))
    return lo, hi


def sections(obj, axis, cross, lo, hi, count=SLICES):
    """For `count` planes across `axis` between lo and hi: the extent along `cross` of the mesh's
    section there (min, max), from the edges that cross each plane and the vertices on it. Empty
    sections inherit their neighbour's."""
    mesh = obj.data
    verts = [v.co for v in mesh.vertices]
    out = []
    for i in range(count):
        c = lo + (hi - lo) * (i + 0.5) / count
        smin, smax = math.inf, -math.inf
        cen = Vector((0.0, 0.0, 0.0))
        n = 0
        for e in mesh.edges:
            a, b = verts[e.vertices[0]], verts[e.vertices[1]]
            da, db = a[axis] - c, b[axis] - c
            if da == db or da * db > 0:
                continue
            t = da / (da - db)
            p = a.lerp(b, t)
            smin = min(smin, p[cross])
            smax = max(smax, p[cross])
            cen += p
            n += 1
        out.append((smin, smax, cen / n if n else None))
    for i in range(count):
        if out[i][2] is None:
            j = min(range(count), key=lambda k: abs(k - i) if out[k][2] is not None else 1e9)
            out[i] = out[j]
    return out


def widths(secs):
    return [max(s[1] - s[0], 0.0) for s in secs]


def axis_index(name):
    return {"x": 0, "y": 1, "z": 2}[name]


# -- Orienting ------------------------------------------------------------------------------------

def frame(long_axis, long_sign, edge_axis, edge_sign):
    """The rotation taking source axes to Blender's: the long axis to +Z (glTF +Y), the edge axis
    to +X. Y follows, so the turn is proper and no face is mirrored."""
    z = Vector((0.0, 0.0, 0.0))
    z[long_axis] = long_sign
    x = Vector((0.0, 0.0, 0.0))
    x[edge_axis] = edge_sign
    y = z.cross(x)
    # Rows are the new axes in source coordinates, so this maps a source point to new coordinates.
    return Matrix((x, y, z)).to_4x4()


def decide(obj, kind, args, notes):
    fam = family(kind)
    pts = points(obj)
    lo, hi = extents(pts)
    size = hi - lo
    order = sorted(range(3), key=lambda i: -size[i])
    if args.long_axis:
        long_axis = axis_index(args.long_axis)
    else:
        long_axis = order[0]
    rest = [i for i in order if i != long_axis]
    if args.edge_axis:
        edge_axis = axis_index(args.edge_axis)
    else:
        edge_axis = rest[0]
    thin_axis = [i for i in range(3) if i not in (long_axis, edge_axis)][0]

    secs = sections(obj, long_axis, edge_axis, lo[long_axis], hi[long_axis])
    w = widths(secs)
    n = len(w)
    long_sign = 1.0
    third = max(n // 4, 1)
    if fam == "blade":
        widest = max(range(n), key=lambda i: w[i])
        width_ratio = w[widest] / max(sorted(w)[n // 2], 1e-6)
        if width_ratio > 1.3 and min(widest, n - 1 - widest) < n * 0.4:
            # A guard: the butt is the end nearer to it.
            long_sign = 1.0 if widest < n / 2 else -1.0
            notes.append("guard at slice %d of %d (x%.2f the median section)" % (widest, n, width_ratio))
        else:
            # No guard: the handle is the narrower end.
            low_mean = sum(w[:third]) / third
            high_mean = sum(w[-third:]) / third
            long_sign = 1.0 if low_mean < high_mean else -1.0
            notes.append("no guard; handle is the narrower end")
    elif fam in ("hafted", "pole", "crossbow"):
        # The head (or a crossbow's prod) is the wider end.
        low_max = max(w[:third])
        high_max = max(w[-third:])
        long_sign = 1.0 if high_max >= low_max else -1.0
        notes.append("head at the %s end" % ("high" if long_sign > 0 else "low"))
    if args.flip:
        long_sign = -long_sign
        notes.append("tip flipped by hand")

    edge_sign = 1.0
    if fam in ("hafted", "blade", "pole"):
        # The side the head reaches out to from the haft's line is the edge.
        grip_secs = secs[:third] if long_sign > 0 else secs[-third:]
        head_secs = secs[-third:] if long_sign > 0 else secs[:third]
        haft = sum((s[0] + s[1]) * 0.5 for s in grip_secs) / len(grip_secs)
        reach_pos = max(s[1] for s in head_secs) - haft
        reach_neg = haft - min(s[0] for s in head_secs)
        if abs(reach_pos - reach_neg) > 0.15 * max(reach_pos, reach_neg, 1e-6):
            edge_sign = 1.0 if reach_pos >= reach_neg else -1.0
            notes.append("single-sided head: edge toward the longer reach")
    if args.flip_edge:
        edge_sign = -edge_sign
        notes.append("edge flipped by hand")

    if fam == "bow":
        # Limbs along Z (glTF Y); the depth axis (limb curve and string) to Blender Y, whose +Y is
        # glTF -Z: the string must end up on +Y. The string runs between the limb tips; the riser
        # bulges the other way.
        depth_axis = rest[0]
        side_axis = rest[1]
        dsecs = sections(obj, long_axis, depth_axis, lo[long_axis], hi[long_axis])
        tips = [(s[0] + s[1]) * 0.5 for s in dsecs[:3] + dsecs[-3:]]
        mid = dsecs[n // 2]
        riser = (mid[0] + mid[1]) * 0.5
        string_sign = 1.0 if sum(tips) / len(tips) > riser else -1.0
        if args.flip_face:
            string_sign = -string_sign
        # Blender Y = string side; Z = long (+); X = Y x Z.
        y = Vector((0.0, 0.0, 0.0))
        y[depth_axis] = string_sign
        z = Vector((0.0, 0.0, 0.0))
        z[long_axis] = 1.0
        x = y.cross(z)
        notes.append("bow: string on the %s side of the depth axis" % ("+" if string_sign > 0 else "-"))
        return Matrix((x, y, z)).to_4x4(), fam
    if fam == "shield":
        # Largest to up (Blender Z), thinnest to the face: glTF +Z is Blender -Y.
        up_axis = order[0]
        face_axis = order[2]
        wide_axis = order[1]
        up_secs = sections(obj, up_axis, wide_axis, lo[up_axis], hi[up_axis])
        uw = widths(up_secs)
        up_sign = 1.0 if sum(uw[-third:]) >= sum(uw[:third]) else -1.0
        # Outward is where the middle of the shield stands proud of its rim (a boss, a bulge).
        centre = (lo + hi) * 0.5
        radius = min(size[up_axis], size[wide_axis]) * 0.5
        inner = [p[face_axis] for p in pts
                 if Vector((p[up_axis] - centre[up_axis], p[wide_axis] - centre[wide_axis])).length < radius * 0.35]
        outer = [p[face_axis] for p in pts
                 if Vector((p[up_axis] - centre[up_axis], p[wide_axis] - centre[wide_axis])).length > radius * 0.7]
        face_sign = 1.0
        if inner and outer:
            # Compare the extreme each way: the boss sticks out further than the rim on the outside.
            out_pos = max(inner) - max(outer)
            out_neg = min(outer) - min(inner)
            face_sign = 1.0 if out_pos >= out_neg else -1.0
        if args.flip_face:
            face_sign = -face_sign
        if args.flip:
            up_sign = -up_sign
        y = Vector((0.0, 0.0, 0.0))
        y[face_axis] = -face_sign   # Blender -Y is glTF +Z, the outside.
        z = Vector((0.0, 0.0, 0.0))
        z[up_axis] = up_sign
        x = y.cross(z)
        notes.append("shield: face on the %s side, wider end up" % ("+" if face_sign > 0 else "-"))
        return Matrix((x, y, z)).to_4x4(), fam
    return frame(long_axis, long_sign, edge_axis, edge_sign), fam


def grip_point(obj, fam, args, notes):
    """In the turned mesh (long axis +Z from butt to tip), where the origin goes."""
    pts = points(obj)
    lo, hi = extents(pts)
    length = hi.z - lo.z
    if fam == "shield" or fam == "bow":
        centre = (lo + hi) * 0.5
        if fam == "bow":
            # The riser: the middle section, less the string. Its points split into two clusters
            # along the depth (Blender Y, the string on +Y) at the widest gap; the riser is the
            # lower one.
            mesh = obj.data
            z = centre.z
            cut = []
            for e in mesh.edges:
                a, b = mesh.vertices[e.vertices[0]].co, mesh.vertices[e.vertices[1]].co
                if (a.z - z) * (b.z - z) > 0 or a.z == b.z:
                    continue
                cut.append(a.lerp(b, (z - a.z) / (b.z - a.z)))
            if len(cut) >= 2:
                cut.sort(key=lambda p: p.y)
                gaps = [cut[i + 1].y - cut[i].y for i in range(len(cut) - 1)]
                split = max(range(len(gaps)), key=lambda i: gaps[i])
                riser = cut[: split + 1] if gaps[split] > 0.02 * (hi.z - lo.z) else cut
                centre = Vector((sum(p.x for p in riser) / len(riser), sum(p.y for p in riser) / len(riser), z))
                notes.append("bow: origin in the riser's section, %d of %d points" % (len(riser), len(cut)))
        return centre, 0.5
    share = args.grip
    if share is None and fam == "blade":
        secs = sections(obj, 2, 0, lo.z, hi.z)
        w = widths(secs)
        n = len(w)
        lower = w[: n // 2]
        widest = max(range(len(lower)), key=lambda i: lower[i])
        median = sorted(w)[n // 2]
        if w[widest] > 1.3 * median:
            # Walk down from the guard until the section falls under half the guard's width.
            i = widest
            while i > 0 and w[i - 1] > 0.5 * w[widest]:
                i -= 1
            share = i / n
            notes.append("grip at the guard's lower end")
        else:
            # No guard: where the handle meets the blade, the first section 1.5 times the handle's.
            # Walked from the handle's narrowest section, so a pommel wider than the grip does not
            # stop it at the butt.
            quarter = max(n // 4, 1)
            i = min(range(quarter), key=lambda k: w[k])
            handle = w[i]
            while i < n - 1 and w[i] < 1.5 * max(handle, 1e-6):
                i += 1
            share = i / n
            notes.append("grip where the handle meets the blade")
    if share is None:
        share = GRIP_SHARE.get(fam, 0.25)
        notes.append("grip at %d%% up from the butt" % round(share * 100))
    z = lo.z + share * length
    # The haft's centre at that height, so the grip passes through the origin.
    secs_x = sections(obj, 2, 0, z - 0.01 * length, z + 0.01 * length, 1)
    secs_y = sections(obj, 2, 1, z - 0.01 * length, z + 0.01 * length, 1)
    x = (secs_x[0][0] + secs_x[0][1]) * 0.5 if math.isfinite(secs_x[0][0]) else (lo.x + hi.x) * 0.5
    y = (secs_y[0][0] + secs_y[0][1]) * 0.5 if math.isfinite(secs_y[0][0]) else (lo.y + hi.y) * 0.5
    return Vector((x, y, z)), share


# -- The pass -------------------------------------------------------------------------------------

def flatten(obj):
    for poly in obj.data.polygons:
        poly.use_smooth = False
    if hasattr(obj.data, "has_custom_normals") and obj.data.has_custom_normals:
        bpy.context.view_layer.objects.active = obj
        bpy.ops.mesh.customdata_custom_splitnormals_clear()


def decimate(obj, max_tris, notes):
    tris = tri_count(obj.data)
    if tris <= max_tris:
        return
    bpy.context.view_layer.objects.active = obj
    mod = obj.modifiers.new("Decimate", "DECIMATE")
    mod.decimate_type = "COLLAPSE"
    mod.ratio = max_tris / tris * 0.97
    bpy.ops.object.modifier_apply(modifier=mod.name)
    notes.append("decimated %d -> %d triangles" % (tris, tri_count(obj.data)))


def materials(obj, args, notes):
    mats = [m for m in obj.data.materials if m is not None]
    textured = []
    for mat in mats:
        if mat.use_nodes and any(n.type == "TEX_IMAGE" and n.image for n in mat.node_tree.nodes):
            textured.append(mat)
    if args.material_name and len(mats) == 1:
        mats[0].name = args.material_name
    elif args.material_name and textured:
        # Several materials on one texture are one palette material.
        keep = textured[0]
        keep.name = args.material_name
        for i, mat in enumerate(obj.data.materials):
            if mat in textured and mat != keep:
                obj.data.materials[i] = keep
        notes.append("merged %d textured materials" % len(textured))
    for mat in obj.data.materials:
        if mat is not None:
            mat.use_backface_culling = True
            # Quaternius's FBX materials come in with alpha 0; nothing here is see-through.
            mat.diffuse_color[3] = 1.0
            if mat.use_nodes:
                for node in mat.node_tree.nodes:
                    if node.type == "BSDF_PRINCIPLED":
                        node.inputs["Alpha"].default_value = 1.0
                        node.inputs["Metallic"].default_value = 0.0
    return [m.name for m in obj.data.materials if m is not None]


def thin_reject(obj, fam, args):
    if args.min_width is None and args.min_thickness is None:
        return None
    if fam in ("shield", "bow"):
        return None
    lo, hi = extents(points(obj))
    length = hi.z - lo.z
    if args.min_thickness is not None and (hi.y - lo.y) < args.min_thickness * length:
        return "flat thickness %.4f of the length" % ((hi.y - lo.y) / length)
    if args.min_width is not None:
        # A needle: no section, not even the head's or the guard's, is wide enough to read.
        widest = max(widths(sections(obj, 2, 0, lo.z, hi.z)))
        if widest < args.min_width * length:
            return "widest section %.4f of the length" % (widest / length)
    return None


def process(src, out, kind, args):
    clear()
    notes = []
    load(src)
    obj = one_mesh(set(args.drop))
    before = tri_count(obj.data)
    turn, fam = decide(obj, kind, args, notes)
    obj.data.transform(turn)
    grip, share = grip_point(obj, fam, args, notes)
    obj.data.transform(Matrix.Translation(-grip))
    lo, hi = extents(points(obj))
    size = hi - lo
    length = max(size) if fam == "shield" else size.z
    scale = args.length / length
    obj.data.transform(Matrix.Scale(scale, 4))
    decimate(obj, args.max_tris, notes)
    flatten(obj)
    mats = materials(obj, args, notes)
    rejected = thin_reject(obj, fam, args)
    lo, hi = extents(points(obj))
    # Report in glTF axes: x = Blender x, y = Blender z, z = -Blender y.
    gl_lo = [round(lo.x, 4), round(lo.z, 4), round(-hi.y, 4)]
    gl_hi = [round(hi.x, 4), round(hi.z, 4), round(-lo.y, 4)]
    report = {"output": out, "input": src, "kind": kind, "family": fam, "tris_in": before,
              "tris": tri_count(obj.data), "scale": round(scale, 4), "grip_share": round(share, 3),
              "aabb_min": gl_lo, "aabb_max": gl_hi, "materials": mats, "notes": notes}
    if rejected:
        report["rejected"] = rejected
        print("WEAPON " + json.dumps(report))
        return 3
    if not args.dry_run:
        os.makedirs(os.path.dirname(os.path.abspath(out)), exist_ok=True)
        bpy.ops.object.select_all(action="SELECT")
        bpy.ops.export_scene.gltf(filepath=out, export_format="GLB", export_apply=True,
            export_animations=False, export_skins=False, export_yup=True,
            export_draco_mesh_compression_enable=False, export_normals=True,
            export_texcoords=True, export_materials="EXPORT",
            export_image_format="NONE" if args.no_images else "AUTO")
    print("WEAPON " + json.dumps(report))
    return 0


def batch(args):
    with open(args.batch) as handle:
        data = json.load(handle)
    status = 0
    for out, job in data.get("sources", {}).items():
        if args.only and not any(word in out for word in args.only):
            continue
        job_args = parse(sum(([("--" + k.replace("_", "-"))] + ([str(v)] if not isinstance(v, (bool, list)) else
                                                                  (v if isinstance(v, list) else []))
                              for k, v in job.get("options", {}).items() if v is not False), []))
        job_args.dry_run = args.dry_run
        src = os.path.join(args.raw, job["from"])
        dest = os.path.join(args.root, out.replace("res://", ""))
        try:
            code = process(src, dest, job["kind"], job_args)
        except Exception as error:  # a broken source is reported and the batch goes on
            print("WEAPON " + json.dumps({"output": out, "error": repr(error)}))
            code = 1
        status = max(status, code)
    return status


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    args = parse(argv)
    if args.batch:
        code = batch(args)
    else:
        if not args.input or not args.output:
            print("normalise_weapon.py: --input and --output, or --batch, are needed", file=sys.stderr)
            sys.exit(1)
        if args.kind not in KINDS:
            print("normalise_weapon.py: unknown kind " + args.kind, file=sys.stderr)
            sys.exit(1)
        code = process(args.input, args.output, args.kind, args)
    sys.exit(code)


if __name__ == "__main__":
    main()
