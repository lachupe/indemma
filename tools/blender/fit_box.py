"""Fits a model onto a box, each axis on its own: a wall kit piece onto its wall module
(docs/current/assets-and-models.md, "Semantic kits" and "Model sizes").

    $BLENDER_BIN -b --factory-startup -P tools/blender/fit_box.py -- \
        --input finished.glb --output fitted.glb --box=-2,2,0,4.15,-1,0 [--turn 180] [--keep-depth] [--uniform xy|all|length]

--box is x0,x1,y0,y1,z0,z1 in the game's axes (glTF: X across, Y up, Z depth; a wall's flat back on z0 = the
boundary side, its relief towards z1... as the dungeon kit's pieces lie: wall -2..2 x 0..4.15 x -1..0, gate
-2.2..2.2 x 0..4.4 x -0.7..0.7, corner -0.65..0.65 x 0..4.4 x -0.65..0.65, a door leaf by its own size).
--turn turns the model about the vertical axis first, in degrees (a piece must face -Z: its carved face at z0).
--keep-depth scales depth with the width instead of stretching it to the box (a leaf's thickness, a relief), and
centres or backs it: with --back the model's back (its far side from the face) is laid on z1.
--uniform xy scales width and height alike by the smaller ratio (no stretch across the face), centred across and
stood on y0; --uniform length scales every axis by the length's (X) ratio, the box's y and z ranges only place it;
--uniform all scales every axis by the height's ratio (with --anchor-above: a broken pier).
--halve keeps the +X half of a door drawn whole; --backing R,G,B puts a plain box inside a leaf whose planks gape.

Written 2026-10-08 on the desktop: the script the first kits were fitted with (storage/meshy/fit_box.py) is in the
laptop's store only (TODO A.16). It prints the box before and after and the scale of each axis: a stretch over
about 1.3 between two axes of the face shows, so read it.
"""

import os as _guard_os, sys as _guard_sys  # tools/write_guard.py: never over the input without --in-place
_guard_sys.path.insert(0, _guard_os.path.join(_guard_os.path.dirname(_guard_os.path.abspath(__file__)), ".."))
import write_guard  # noqa: E402
import argparse
import math
import sys

import bpy
from mathutils import Matrix, Vector


def arguments():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    p = argparse.ArgumentParser()
    p.add_argument("--input", required=True)
    p.add_argument("--output", required=True)
    p.add_argument("--box", required=True, help="x0,x1,y0,y1,z0,z1 in glTF axes")
    p.add_argument("--turn", type=float, default=0.0)
    p.add_argument("--keep-depth", action="store_true")
    p.add_argument("--back", action="store_true")
    p.add_argument("--uniform", default="")
    p.add_argument("--halve", action="store_true",
                   help="first cut the model in two on its middle plane across and keep the +X half, the cut filled: "
                        "one leaf of a pair from a door drawn whole (the elven leaf came as a full pointed door)")
    p.add_argument("--crop-width", type=float, default=0.0,
                   help="after the fit, cut off what stands past this width (centred across) and close the cuts with a plain face "
                        "drawn from the texture's median colour: a uniform fit that comes a few per cent wider than the module "
                        "(the rough stone wall, 4.17 m for 4 m) is trimmed at its flat ends, not stretched")
    p.add_argument("--crop-height", type=float, default=0.0,
                   help="after the fit, cut off what stands higher than this above the foot, the cut closed as --crop-width's are "
                        "(the rough doorway: uniform to its 4.4 m width it stands 4.36 high, the walls' module is 4.15)")
    p.add_argument("--backing", default="",
                   help="R,G,B (0..1): after the fit, a plain box of that colour inside the model, 0.96 of its face and "
                        "half its depth, so that gaps between modelled planks or slits in a slab show no daylight")
    p.add_argument("--stack", type=int, default=1,
                   help="first stand this many copies of the model on one another: a panel drawn twice as long as high "
                        "(the timber wall came as a fence) makes the square module without stretching its rails")
    p.add_argument("--stack-with", default="",
                   help="with --stack 2: the upper copy is this other model, scaled to the first's width (a wall with a "
                        "buttress below and the plain wall above it)")
    p.add_argument("--backing-face", type=float, default=0.96, help="the backing's share of the model's width")
    p.add_argument("--backing-depth", type=float, default=0.5, help="the backing's share of the model's depth")
    p.add_argument("--anchor-above", type=float, default=-1.0,
                   help="with --uniform all: place the model across and in depth by the middle of what stands above "
                        "this share of its height (a broken pier with its capstone at its foot: the pier, not the heap)")
    return write_guard.parse(p, argv)


def bounds(objects):
    low = Vector((math.inf,) * 3)
    high = Vector((-math.inf,) * 3)
    for o in objects:
        for v in o.data.vertices:
            w = o.matrix_world @ v.co
            for i in range(3):
                low[i] = min(low[i], w[i])
                high[i] = max(high[i], w[i])
    return low, high


def median_uv(piece):
    """The UV of a texel of the piece's colour image whose colour is the median one (a stone, not mortar or soot)."""
    import numpy as np
    for material in piece.data.materials:
        for node in (material.node_tree.nodes if material and material.use_nodes else []):
            if node.type == "TEX_IMAGE" and node.image is not None:
                image = node.image
                width, height = image.size
                pixels = np.array(image.pixels[:]).reshape(height, width, -1)[::16, ::16, :3]
                flat = pixels.reshape(-1, 3)
                grey = flat.sum(axis=1)
                target = np.sort(grey)[len(grey) // 2]
                pick = int(np.argmin(np.abs(grey - target)))
                rows, cols = pixels.shape[0], pixels.shape[1]
                return ((pick % cols + 0.5) / cols, (pick // cols + 0.5) / rows)
    return (0.5, 0.5)


def crop_width(piece, wide):
    import bmesh
    low, high = bounds([piece])
    middle = (low.x + high.x) * 0.5
    uv = median_uv(piece)
    bm = bmesh.new()
    bm.from_mesh(piece.data)
    for side in (1.0, -1.0):
        geom = bm.verts[:] + bm.edges[:] + bm.faces[:]
        cut = bmesh.ops.bisect_plane(bm, geom=geom, plane_co=(middle + side * wide * 0.5, 0.0, 0.0), plane_no=(side, 0.0, 0.0),
                                     clear_outer=True, clear_inner=False)
        edges = [e for e in cut["geom_cut"] if isinstance(e, bmesh.types.BMEdge)]
        if edges:
            filled = bmesh.ops.holes_fill(bm, edges=edges)
            layer = bm.loops.layers.uv.active or bm.loops.layers.uv.verify()
            for face in filled["faces"]:
                for loop in face.loops:
                    loop[layer].uv = uv
    bm.to_mesh(piece.data)
    bm.free()
    piece.data.update()


def crop_height(piece, tall):
    import bmesh
    low, high = bounds([piece])
    uv = median_uv(piece)
    bm = bmesh.new()
    bm.from_mesh(piece.data)
    geom = bm.verts[:] + bm.edges[:] + bm.faces[:]
    cut = bmesh.ops.bisect_plane(bm, geom=geom, plane_co=(0.0, 0.0, low.z + tall), plane_no=(0.0, 0.0, 1.0),
                                 clear_outer=True, clear_inner=False)
    edges = [e for e in cut["geom_cut"] if isinstance(e, bmesh.types.BMEdge)]
    if edges:
        filled = bmesh.ops.holes_fill(bm, edges=edges)
        layer = bm.loops.layers.uv.active or bm.loops.layers.uv.verify()
        for face in filled["faces"]:
            for loop in face.loops:
                loop[layer].uv = uv
    bm.to_mesh(piece.data)
    bm.free()
    piece.data.update()


def main():
    args = arguments()
    x0, x1, y0, y1, z0, z1 = (float(v) for v in args.box.split(","))
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=args.input)
    meshes = [o for o in bpy.data.objects if o.type == "MESH"]
    for o in meshes:
        world = o.matrix_world.copy()
        o.parent = None
        o.matrix_world = world
    for o in list(bpy.data.objects):
        if o.type != "MESH":
            bpy.data.objects.remove(o)
    bpy.ops.object.select_all(action="DESELECT")
    for o in meshes:
        o.select_set(True)
    bpy.context.view_layer.objects.active = meshes[0]
    if len(meshes) > 1:
        bpy.ops.object.join()
    piece = bpy.context.view_layer.objects.active
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    if args.turn:
        # About the vertical axis: Blender's Z. glTF's turn about +Y by t is Blender's about +Z by t.
        piece.matrix_world = Matrix.Rotation(math.radians(args.turn), 4, "Z") @ piece.matrix_world
        bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    if args.halve:
        import bmesh
        low, high = bounds([piece])
        bm = bmesh.new()
        bm.from_mesh(piece.data)
        geom = bm.verts[:] + bm.edges[:] + bm.faces[:]
        cut = bmesh.ops.bisect_plane(bm, geom=geom, plane_co=((low.x + high.x) * 0.5, 0.0, 0.0), plane_no=(-1.0, 0.0, 0.0),
                                     clear_outer=True, clear_inner=False)
        edges = [e for e in cut["geom_cut"] if isinstance(e, bmesh.types.BMEdge)]
        if edges:
            bmesh.ops.holes_fill(bm, edges=edges)
        bm.to_mesh(piece.data)
        bm.free()
        piece.data.update()
    if args.stack > 1:
        low, high = bounds([piece])
        copies = []
        for n in range(1, args.stack):
            if args.stack_with:
                before = set(bpy.data.objects)
                bpy.ops.import_scene.gltf(filepath=args.stack_with)
                added = [o for o in bpy.data.objects if o not in before and o.type == "MESH"]
                for o in [o for o in bpy.data.objects if o not in before and o.type != "MESH"]:
                    world = [(m, m.matrix_world.copy()) for m in added]
                    bpy.data.objects.remove(o)
                bpy.ops.object.select_all(action="DESELECT")
                for o in added:
                    o.select_set(True)
                bpy.context.view_layer.objects.active = added[0]
                if len(added) > 1:
                    bpy.ops.object.join()
                copy = bpy.context.view_layer.objects.active
                bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
                other_low, other_high = bounds([copy])
                wide = (high.x - low.x) / (other_high.x - other_low.x)
                # Across to the first's width, its back (glTF +z, Blender's least y) on the first's back, on its top: the
                # first model must face -z already (--turn).
                copy.matrix_world = Matrix.Translation((low.x - other_low.x * wide, low.y - other_low.y * wide,
                                                        high.z - other_low.z * wide)) @ Matrix.Diagonal((wide, wide, wide, 1.0))
            else:
                copy = piece.copy()
                copy.data = piece.data.copy()
                bpy.context.collection.objects.link(copy)
                copy.matrix_world = Matrix.Translation((0.0, 0.0, (high.z - low.z) * n)) @ piece.matrix_world
            copies.append(copy)
        bpy.ops.object.select_all(action="DESELECT")
        for o in copies + [piece]:
            o.select_set(True)
        bpy.context.view_layer.objects.active = piece
        bpy.ops.object.join()
        bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    low, high = bounds([piece])
    size = high - low
    # Blender X = glTF X, Blender Z = glTF Y (up), Blender Y = -glTF Z.
    want = Vector((x1 - x0, z1 - z0, y1 - y0))
    scale = Vector((want.x / size.x, want.y / size.y, want.z / size.z))
    if args.uniform == "xy":
        both = min(scale.x, scale.z)
        scale.x = scale.z = both
    if args.uniform == "all":
        scale = Vector((scale.z, scale.z, scale.z))
    if args.uniform == "length":
        # every axis by the length's (X) ratio: an eaves strip made 4 m long, its depth and height as they came
        scale = Vector((scale.x, scale.x, scale.x))
    if args.keep_depth:
        scale.y = scale.x
    print("FIT before: %.3f wide x %.3f high x %.3f deep" % (size.x, size.z, size.y))
    print("FIT scale: across %.3f, up %.3f, depth %.3f (stretch across/up %.2f)" % (
        scale.x, scale.z, scale.y, max(scale.x, scale.z) / min(scale.x, scale.z)))
    piece.matrix_world = Matrix.Diagonal((scale.x, scale.y, scale.z, 1.0)) @ piece.matrix_world
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    low, high = bounds([piece])
    # Across: centred in the box. Up: stood on y0. Depth: glTF z0..z1 is Blender -z1..-z0.
    move = Vector(((x0 + x1) * 0.5 - (low.x + high.x) * 0.5, 0.0, y0 - low.z))
    if args.keep_depth and args.back:
        move.y = -z1 - low.y
    elif args.keep_depth:
        move.y = -(z0 + z1) * 0.5 - (low.y + high.y) * 0.5
    else:
        move.y = -z1 - low.y
    if args.anchor_above >= 0.0:
        level = low.z + (high.z - low.z) * args.anchor_above
        upper = [piece.matrix_world @ v.co for v in piece.data.vertices]
        upper = [w for w in upper if w.z >= level]
        ux = (min(w.x for w in upper) + max(w.x for w in upper)) * 0.5
        uy = (min(w.y for w in upper) + max(w.y for w in upper)) * 0.5
        move.x = (x0 + x1) * 0.5 - ux
        move.y = -(z0 + z1) * 0.5 - uy
    piece.matrix_world = Matrix.Translation(move) @ piece.matrix_world
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    low, high = bounds([piece])
    if args.crop_width > 0.0 and high.x - low.x > args.crop_width + 1e-4:
        crop_width(piece, args.crop_width)
        low, high = bounds([piece])
    if args.crop_height > 0.0 and high.z - low.z > args.crop_height + 1e-4:
        crop_height(piece, args.crop_height)
        low, high = bounds([piece])
    if args.backing:
        colour = [float(v) for v in args.backing.split(",")]
        bpy.ops.mesh.primitive_cube_add(size=1.0, location=((low.x + high.x) * 0.5, (low.y + high.y) * 0.5, (low.z + high.z) * 0.5))
        box = bpy.context.view_layer.objects.active
        box.name = "Backing"
        box.scale = ((high.x - low.x) * args.backing_face, (high.y - low.y) * args.backing_depth, (high.z - low.z) * 0.98)
        material = bpy.data.materials.new("Backing")
        material.use_nodes = True
        shader = material.node_tree.nodes.get("Principled BSDF")
        shader.inputs["Base Color"].default_value = (colour[0], colour[1], colour[2], 1.0)
        shader.inputs["Roughness"].default_value = 1.0
        shader.inputs["Metallic"].default_value = 0.0
        box.data.materials.append(material)
        bpy.ops.object.select_all(action="DESELECT")
        box.select_set(True)
        bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
        # One mesh of two materials: the game takes a kit piece's one mesh (CaveKit.loaded()).
        piece.select_set(True)
        bpy.context.view_layer.objects.active = piece
        bpy.ops.object.join()
    print("FIT after (glTF): x %.3f..%.3f, y %.3f..%.3f, z %.3f..%.3f" % (low.x, high.x, low.z, high.z, -high.y, -low.y))
    bpy.ops.export_scene.gltf(filepath=args.output, export_format="GLB", use_selection=False, export_apply=True)
    print("FIT wrote %s" % args.output)


if __name__ == "__main__":
    main()
