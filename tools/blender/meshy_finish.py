"""Finish a Meshy (or Tripo) GLB for Indemma: textures capped, smooth normals kept, Meshy's own clips dropped.

Run headless, at low priority:

    $BLENDER_BIN -b --factory-startup -P tools/blender/meshy_finish.py -- \
        --input soldier2_rigged.glb --output assets/creatures/meshy/Dunadan_Meshy.glb [--texture 1024] [--no-smooth]
    ... -- --input sword_normalised.glb --output assets/weapons/meshy/Backsword.glb --flat 0.5

Meshy hands out a 2048 px base-colour texture and smooth normals. The house finish is smooth at 1024 px (the user,
2026-10-22; docs/current/assets-and-models.md, "Meshy"; the class flags in tools/meshy/family.json), so by default the
texture is capped at --texture 1024 px and Meshy's smooth normals stay. Flat faces only with --no-smooth, a smaller
texture only with a smaller --texture. A rigged body keeps its skin and its 24 bones (RetargetedBody.MESHY_BONES);
Meshy's own clip (a held pose called clip0) is dropped, since the library animates the body. A weapon goes through
tools/blender/normalise_weapon.py --source meshy first and through this after it, for the texture only.

Prints one line starting "MESHY " with a JSON object: triangles, bones, texture sizes before and after.
"""

import os as _guard_os, sys as _guard_sys  # tools/write_guard.py: never over the input without --in-place
_guard_sys.path.insert(0, _guard_os.path.join(_guard_os.path.dirname(_guard_os.path.abspath(__file__)), ".."))
import write_guard  # noqa: E402
import argparse
import json
import math
import sys

import bpy


def arguments():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    p = argparse.ArgumentParser()
    p.add_argument("--input", required=True)
    p.add_argument("--output", required=True)
    p.add_argument("--texture", type=int, default=1024, help="the largest side of every texture, in px")
    p.add_argument("--smooth", action=argparse.BooleanOptionalAction, default=True,
                   help="keep Meshy's smooth normals; --no-smooth marks every face flat")
    p.add_argument("--angle", type=float, default=0.0,
                   help="with --smooth: smooth only across edges flatter than this, degrees (30 for a wall piece: its big "
                        "faces shade evenly to their ends, so sections in a row match at the joints)")
    p.add_argument("--weld", action="store_true",
                   help="join the vertices Meshy's remesh splits along its thousands of texture seams (the UVs stay, they "
                        "are per corner), so that --angle smooths across them: a remeshed model comes flat-faced")
    p.add_argument("--height", type=float, default=0.0,
                   help="scale the whole model to stand this tall: Meshy's remesh hands a model back about 2 units "
                        "high whatever went in (a kit's item at the kit's own size again)")
    p.add_argument("--tall", type=float, default=1.0,
                   help="stretch the model upwards by this about its origin, after --height; its footprint stays")
    p.add_argument("--recolor", default="",
                   help="HUE0:HUE1:RRGGBB: base-colour pixels of that hue (degrees) and some saturation take the colour, "
                        "their shading kept (the Azure Crest Knight's cyan plume)")
    p.add_argument("--lift", type=float, default=0.0,
                   help="brighten every base-colour texture: a pixel's brightest channel v becomes 1 - (1 - v) ** LIFT and "
                        "the other two follow in proportion (1.6 takes a soot grey of 0.17 to 0.26, leaves pale bone as it "
                        "is and keeps a red red), for a piece that came darker than the "
                        "rock it stands beside (the orcs' tunnel wall; readability over atmosphere)")
    p.add_argument("--mute", default="",
                   help="HUE0:HUE1:SAT:VAL:TO:PULL: base-colour pixels whose hue (degrees) lies in HUE0..HUE1 keep SAT of "
                        "their saturation and VAL of their value, their hue pulled PULL of the way to TO, by how saturated "
                        "they are: a toxic turf green to muted moss (80:170:0.6:0.9:75:0.4; the user, 2026-10-10, of the "
                        "Stone Cottage's roof: \"this model wasnt as toxic green ... Can you tune it down in blender?\")")
    p.add_argument("--tone", default="",
                   help="R,G,B: every base-colour texture multiplied by it (0.80 and 0.81 on green and blue give a neutral "
                        "grey rock the cave kit's own warm cast, so that a place's rock tint colours both alike)")
    p.add_argument("--arm-reach", type=float, default=0.0,
                   help="metres: an arm's weight on a vertex farther than this from that arm's bones goes to the nearest "
                        "trunk bone (a scabbard or chest plate Meshy's rig tied to a hand hanging at the side)")
    p.add_argument("--crown", default="",
                   help="FROM:TO, shares of the body's height: the skin above TO goes to the Head bone alone, between "
                        "FROM and TO in a growing share (antlers and a crown of boughs that Meshy's rig tied to a "
                        "shoulder or the neck: the Forest Lord's, 0.80:0.86)")
    p.add_argument("--flat", type=float, default=1.0,
                   help="a weapon: scale its flat (Z) by this above --flat-from, to thin a blade Meshy made too deep")
    p.add_argument("--turn", type=float, default=0.0,
                   help="turn about the vertical, degrees: Tripo's models face +X, the game's +Z wants --turn -90")
    p.add_argument("--flat-from", type=float, default=0.06,
                   help="where the thinning starts along +Y, in the normalised model's length (just above the guard)")
    return write_guard.parse(p, argv)


def recolor(spec, report):
    """Pixels of the hue range in every base-colour texture take the colour, scaled by their own value over the
    range's brightest, so the folds and strands stay."""
    import colorsys
    low, high, rgb = spec.split(":")
    target = [int(rgb[i:i + 2], 16) / 255.0 for i in (0, 2, 4)]
    for material in bpy.data.materials:
        for node in (material.node_tree.nodes if material.use_nodes else []):
            if node.type != "BSDF_PRINCIPLED" or not node.inputs["Base Color"].links:
                continue
            image = node.inputs["Base Color"].links[0].from_node.image
            pixels = list(image.pixels)
            hits = []
            for i in range(0, len(pixels), 4):
                h, s, v = colorsys.rgb_to_hsv(*pixels[i:i + 3])
                if float(low) <= h * 360.0 <= float(high) and s > 0.3:
                    hits.append((i, v))
            top = max((v for _, v in hits), default=1.0) or 1.0
            for i, v in hits:
                shade = 0.4 + 0.6 * v / top
                pixels[i:i + 3] = [c * shade for c in target]
            image.pixels[:] = pixels
            image.pack()
            report.setdefault("recolored", []).append({"image": image.name, "pixels": len(hits)})


def lift(power, report):
    """Every base-colour texture brightened by a curve that lifts the dark end and keeps the light one."""
    for material in bpy.data.materials:
        for node in (material.node_tree.nodes if material.use_nodes else []):
            if node.type != "BSDF_PRINCIPLED" or not node.inputs["Base Color"].links:
                continue
            image = node.inputs["Base Color"].links[0].from_node.image
            pixels = list(image.pixels)
            for i in range(0, len(pixels), 4):
                # By the brightest channel, all three alike: a daubed red stays red and does not turn pink.
                value = max(pixels[i], pixels[i + 1], pixels[i + 2])
                if value > 0.0:
                    gain = (1.0 - (1.0 - value) ** power) / value
                    for c in range(3):
                        pixels[i + c] *= gain
            image.pixels[:] = pixels
            image.pack()
            report.setdefault("lifted", []).append({"image": image.name, "power": power})


def mute(spec, report):
    """Base-colour pixels of a hue band made less saturated, darker and pulled to another hue (--mute)."""
    import numpy as np
    h0, h1, sat, val, to, pull = (float(v) for v in spec.split(":"))
    for material in bpy.data.materials:
        for node in (material.node_tree.nodes if material.use_nodes else []):
            if node.type != "BSDF_PRINCIPLED" or not node.inputs["Base Color"].links:
                continue
            image = node.inputs["Base Color"].links[0].from_node.image
            px = np.array(image.pixels[:], dtype=np.float32).reshape(-1, 4)
            rgb = px[:, :3]
            mx = rgb.max(axis=1)
            mn = rgb.min(axis=1)
            delta = mx - mn
            s = np.where(mx > 0, delta / np.maximum(mx, 1e-6), 0.0)
            r, g, b = rgb[:, 0], rgb[:, 1], rgb[:, 2]
            safe = np.maximum(delta, 1e-6)
            h = np.where(mx == r, ((g - b) / safe) % 6.0, np.where(mx == g, (b - r) / safe + 2.0, (r - g) / safe + 4.0)) * 60.0
            hit = (h >= h0) & (h <= h1) & (delta > 1e-4)
            weight = np.clip(s, 0.0, 1.0) * hit
            nh = (h + (to - h) * pull * weight) % 360.0
            ns = s * (1.0 - (1.0 - sat) * weight)
            nv = mx * (1.0 - (1.0 - val) * weight)
            c = nv * ns
            x = c * (1 - np.abs((nh / 60.0) % 2 - 1))
            m = nv - c
            k = (nh // 60).astype(int) % 6
            out = np.zeros_like(rgb)
            for i, (a, bb, cc) in enumerate([(c, x, 0), (x, c, 0), (0, c, x), (0, x, c), (x, 0, c), (c, 0, x)]):
                sel = k == i
                out[sel, 0] = (a[sel] if hasattr(a, "__len__") else a)
                out[sel, 1] = (bb[sel] if hasattr(bb, "__len__") else bb)
                out[sel, 2] = (cc[sel] if hasattr(cc, "__len__") else cc)
            out += m[:, None]
            px[:, :3] = np.where(hit[:, None], out, rgb)
            image.pixels[:] = px.ravel()
            image.pack()
            report.setdefault("muted", []).append({"image": image.name, "pixels": int(hit.sum())})


def tone(by, report):
    """Every base-colour texture multiplied by a colour."""
    for material in bpy.data.materials:
        for node in (material.node_tree.nodes if material.use_nodes else []):
            if node.type != "BSDF_PRINCIPLED" or not node.inputs["Base Color"].links:
                continue
            image = node.inputs["Base Color"].links[0].from_node.image
            pixels = list(image.pixels)
            for i in range(0, len(pixels), 4):
                for c in range(3):
                    pixels[i + c] *= by[c]
            image.pixels[:] = pixels
            image.pack()
            report.setdefault("toned", []).append({"image": image.name, "by": by})


ARM = ["Shoulder", "Arm", "ForeArm", "Hand"]
TRUNK = ["Hips", "Spine", "Spine01", "Spine02", "neck"]


def unhand(reach, report):
    """Meshy's rig, given a body whose arms hang at its sides, ties what lies beside a hand to it: the Azure Crest
    Knight's scabbard swung with the right arm in the run and tore from the belt. Each arm's share of a vertex
    farther than `reach` from that arm's bones, or below its fist, moves to the nearest trunk bone, so it hangs
    from the belt or rides the chest."""
    from mathutils.geometry import intersect_point_line

    def distance(point, head, tail):
        nearest, along = intersect_point_line(point, head, tail)
        return (point - (head if along < 0 else tail if along > 1 else nearest)).length

    for rig in [ob for ob in bpy.data.objects if ob.type == "ARMATURE"]:
        bones = {bone.name: (rig.matrix_world @ bone.head_local, rig.matrix_world @ bone.tail_local)
                 for bone in rig.data.bones}
        trunk = [name for name in TRUNK if name in bones]
        for ob in [ob for ob in bpy.data.objects if ob.type == "MESH" and ob.parent == rig]:
            groups = {group.index: group.name for group in ob.vertex_groups}
            moved = 0
            for vertex in ob.data.vertices:
                point = ob.matrix_world @ vertex.co
                for side in ("Left", "Right"):
                    arm = [side + name for name in ARM if side + name in bones]
                    share = [(g.group, g.weight) for g in vertex.groups if groups.get(g.group) in arm and g.weight > 0]
                    if not share:
                        continue
                    wrist = bones[side + "Hand"][0]
                    # Below the fist (the forearm's length under the wrist) nothing is the arm's: the
                    # knight's scabbard, its fist above it, lay within reach of the hand.
                    fist = wrist.z - (wrist - bones[side + "ForeArm"][0]).length
                    if point.z >= fist and min(distance(point, *bones[name]) for name in arm) <= reach:
                        continue
                    weight = sum(w for _, w in share)
                    for group, _ in share:
                        ob.vertex_groups[groups[group]].remove([vertex.index])
                    near = min(trunk, key=lambda name: distance(point, *bones[name]))
                    ob.vertex_groups[near].add([vertex.index], weight, "ADD")
                    moved += 1
            report.setdefault("unhanded", []).append({"mesh": ob.name, "reach": reach, "vertices": moved})


def crown(spec, report):
    """Meshy's rig, given a head with antlers or a crown of boughs, puts its head bone under them and leaves what
    rises over it to a shoulder or the neck: the Forest Lord's left antler and half its head hung from the left
    shoulder and sheared off the rest whenever that arm moved. The skin above TO (a share of the body's height) goes to
    the Head bone alone, and between FROM and TO in a share growing with the height, so the neck still bends."""
    low, high = (float(x) for x in spec.split(":"))
    for rig in [ob for ob in bpy.data.objects if ob.type == "ARMATURE"]:
        for ob in [ob for ob in bpy.data.objects if ob.type == "MESH" and ob.parent == rig]:
            if "Head" not in ob.vertex_groups:
                continue
            heights = [(ob.matrix_world @ vertex.co).z for vertex in ob.data.vertices]
            foot, top = min(heights), max(heights)
            head = ob.vertex_groups["Head"]
            moved = 0
            for vertex, z in zip(ob.data.vertices, heights):
                share = ((z - foot) / (top - foot) - low) / max(high - low, 1e-6)
                if share <= 0.0:
                    continue
                share = min(share, 1.0)
                total = sum(g.weight for g in vertex.groups) or 1.0
                kept = 0.0
                for g in list(vertex.groups):
                    if g.group == head.index:
                        continue
                    weight = g.weight / total * (1.0 - share)
                    kept += weight
                    if weight > 0.0:
                        ob.vertex_groups[g.group].add([vertex.index], weight, "REPLACE")
                    else:
                        ob.vertex_groups[g.group].remove([vertex.index])
                head.add([vertex.index], 1.0 - kept, "REPLACE")
                moved += 1
            report.setdefault("crowned", []).append({"mesh": ob.name, "from": low, "to": high, "vertices": moved})


def weld(report):
    """Joins the vertices a file splits along its texture seams (the UVs are per corner and stay)."""
    import bmesh
    welded = 0
    for ob in bpy.data.objects:
        if ob.type == "MESH":
            mesh = bmesh.new()
            mesh.from_mesh(ob.data)
            before = len(mesh.verts)
            bmesh.ops.remove_doubles(mesh, verts=mesh.verts, dist=1e-5 * max(max(ob.dimensions), 1e-6))
            welded += before - len(mesh.verts)
            mesh.to_mesh(ob.data)
            mesh.free()
    report["welded"] = welded


def main():
    args = arguments()
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=args.input)
    # Tripo's rigged files carry a 2 m sphere named Icosphere, a rig helper that is not part of the body.
    for ob in [ob for ob in bpy.data.objects if ob.name.startswith("Icosphere")]:
        bpy.data.objects.remove(ob)
    report = {"input": args.input, "output": args.output, "textures": []}
    if args.weld:
        weld(report)
    for image in bpy.data.images:
        if image.size[0] == 0:
            continue
        before = list(image.size)
        side = max(before)
        if side > args.texture:
            image.scale(max(1, before[0] * args.texture // side), max(1, before[1] * args.texture // side))
            # The scaled pixels live only in memory until packed; the exporter writes what is packed.
            image.pack()
        report["textures"].append({"name": image.name, "before": before, "after": list(image.size)})
    if args.recolor:
        recolor(args.recolor, report)
    if args.mute:
        mute(args.mute, report)
    if args.lift:
        lift(args.lift, report)
    if args.tone:
        tone([float(v) for v in args.tone.split(",")], report)
    if args.arm_reach:
        unhand(args.arm_reach, report)
    if args.crown:
        crown(args.crown, report)
    # A community download carries emission and metal/roughness maps (the Grim Reaper: an all-black emission at
    # strength 1); the flat look keeps the base colour only, as Meshy's own bodies come: metallic 0, roughness 0.8.
    for material in bpy.data.materials:
        for node in (material.node_tree.nodes if material.use_nodes else []):
            if node.type != "BSDF_PRINCIPLED":
                continue
            for name, value in (("Metallic", 0.0), ("Roughness", 0.8), ("Emission Strength", 0.0)):
                for link in list(node.inputs[name].links):
                    material.node_tree.links.remove(link)
                node.inputs[name].default_value = value
            for link in list(node.inputs["Emission Color"].links):
                material.node_tree.links.remove(link)
            node.inputs["Emission Color"].default_value = (0.0, 0.0, 0.0, 1.0)
    if args.flat != 1.0:
        # Meshy's blades come out narrow and deep, about 3:1 where the kit swords are 5:1, and read as a rod. The
        # blade is thinned and the hilt left as it is, so the hand still closes on the same grip.
        thinned = 0
        for ob in bpy.data.objects:
            if ob.type != "MESH":
                continue
            for vertex in ob.data.vertices:
                # glTF +Y (along the blade) and +Z (the flat) are Blender's +Z and -Y after import.
                if vertex.co.z > args.flat_from:
                    vertex.co.y *= args.flat
                    thinned += 1
        report["thinned"] = {"factor": args.flat, "from": args.flat_from, "vertices": thinned}
    # The glTF importer keeps the file's normals as custom split normals, which override the faces' flat and smooth
    # flags: without clearing them neither the flat look nor --angle took (an elven wall's big face kept its corners'
    # 55-degree normals and shaded dark towards both ends, a band at every joint of a row). --smooth alone keeps them.
    if not args.smooth or args.angle > 0.0:
        for ob in bpy.data.objects:
            if ob.type == "MESH" and ob.data.has_custom_normals:
                bpy.ops.object.select_all(action="DESELECT")
                ob.select_set(True)
                bpy.context.view_layer.objects.active = ob
                bpy.ops.mesh.customdata_custom_splitnormals_clear()
    if args.smooth and args.angle > 0.0:
        for ob in bpy.data.objects:
            if ob.type == "MESH":
                bpy.ops.object.select_all(action="DESELECT")
                ob.select_set(True)
                bpy.context.view_layer.objects.active = ob
                bpy.ops.object.shade_smooth_by_angle(angle=math.radians(args.angle))
                for modifier in list(ob.modifiers):
                    bpy.ops.object.modifier_apply(modifier=modifier.name)
    tris = 0
    bones = 0
    for ob in bpy.data.objects:
        if ob.type == "MESH":
            if not args.smooth:
                for poly in ob.data.polygons:
                    poly.use_smooth = False
            tris += sum(len(poly.vertices) - 2 for poly in ob.data.polygons)
        elif ob.type == "ARMATURE":
            bones += len(ob.data.bones)
            if ob.animation_data:
                ob.animation_data.action = None
    for action in list(bpy.data.actions):
        bpy.data.actions.remove(action)
    # Meshy's rig is in centimetres under a 0.01 scale on the armature, which its skinned mesh inherits. The game
    # sizes a body by its meshes' nodes (BodyModel.measure()) while the skin follows the bones, so a body left so
    # was measured at 1.8 cm and drawn a hundred times too big. The scale is applied: bones, mesh and nodes in metres.
    bpy.ops.object.select_all(action="DESELECT")
    for ob in bpy.data.objects:
        if ob.type in ("ARMATURE", "MESH"):
            ob.select_set(True)
            bpy.context.view_layer.objects.active = ob
    if args.height > 0.0:
        bpy.context.view_layer.update()
        tops = [(ob.matrix_world @ v.co).z for ob in bpy.data.objects if ob.type == "MESH" for v in ob.data.vertices]
        factor = args.height / max(max(tops) - min(tops), 1e-9)
        for ob in bpy.data.objects:
            if ob.parent is None:
                ob.scale = [c * factor for c in ob.scale]
                ob.location = [c * factor for c in ob.location]
        bpy.context.view_layer.update()
        report["scaled"] = round(factor, 5)
    if args.turn:
        for ob in bpy.data.objects:
            if ob.parent is None:
                ob.rotation_mode = "XYZ"
                ob.rotation_euler.z += math.radians(args.turn)
        bpy.context.view_layer.update()
    bpy.ops.object.transform_apply(location=bool(args.height > 0.0), rotation=bool(args.turn), scale=True)
    if args.tall != 1.0:
        for ob in bpy.data.objects:
            if ob.parent is None:
                ob.scale = (1.0, 1.0, args.tall)
        bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
        report["tall"] = args.tall
    report["scales"] = {ob.name: [round(v, 4) for v in ob.matrix_world.to_scale()] for ob in bpy.data.objects}
    report.update({"tris": tris, "bones": bones})
    # Tripo names its texture after the task ("Color_<id>"); Godot extracts a texture under the image's name, so every
    # finished file's are Image_0, Image_1, ... as Meshy's are.
    for n, image in enumerate(image for image in bpy.data.images if image.size[0] > 0):
        image.name = "Image_%d" % n
    bpy.ops.export_scene.gltf(filepath=args.output, export_format="GLB", export_skins=True,
                              export_animations=False, export_yup=True, export_apply=False,
                              export_image_format="JPEG", export_jpeg_quality=90)
    print("MESHY " + json.dumps(report))


if __name__ == "__main__":
    main()
