"""Finish a Tripo-rigged animal that is not a quadruped (bird, snake, fish, beetle) for Indemma, with simple keyed clips.

Run headless, at low priority (never opens a window):

    $BLENDER_BIN -b --factory-startup -P tools/blender/tripo_body_clips.py -- \
        --rig rigged.glb --output assets/creatures/tripo/Crow_Tripo.glb --kind avian --height 0.45 \
        [--walk anim-march.glb] [--size length] [--forward +X] [--texture 512]

What it does:
1. Loads the rig (Tripo's "Icosphere" rig helper dropped), turns it to face Blender -Y (glTF +Z, as the Quaternius
   animals and tools/blender/tripo_quadruped_retarget.py do), stands it on z=0 and scales it so that its height (or,
   with --size length, its length nose to tail) is --height metres; every transform applied.
2. Clips, every one keying every bone so that none leaves another's pose behind:
   - Idle: a slow breath, a few degrees on every bone, the wave running from the root out.
   - Walk: --walk takes a Tripo preset (preset:serpentine:march, preset:aquatic:march, preset:hexapod:walk), its keys
     moved onto the finished rig (locations scaled like the body); without it, for a serpent or a swimmer, a wave
     running from head to tail (side to side, growing toward the tail); for a body with legs that reach the ground (a
     bird, a crayfish; found by legs()) steps; for anything else a short bob of the body.
   - Fly (--kind avian): the wings flap, found as the side limb pair standing highest; the rest of the body still.
     Not made when the rig has no wing bones (a bird drawn with folded wings).
   - Death: the body rolls onto its side (a fish belly up) and stays.
3. One GLB: skin, the clips as glTF animations, the texture scaled to --texture px as JPEG.
Prints one line starting "TRIPO_BODY " with a JSON report.

Keyed clips are deliberately plain (2026-10-09): Tripo sells no clip for birds and the presets were found unreliable
on the warg and the kraken (docs/current/assets-and-models.md, "Tripo"); this gives every rigged body something that moves until better clips are
made by hand.
"""
import argparse
import json
import math
import sys

import bpy
from mathutils import Matrix, Quaternion, Vector
import os

sys.path.append(os.path.dirname(os.path.abspath(__file__)) if "__file__" in globals() else os.path.join(os.getcwd(), "tools", "blender"))
from clip_kit import decimate  # noqa: E402

FORWARD = Vector((0.0, -1.0, 0.0))
SIDE = Vector((1.0, 0.0, 0.0))
UP = Vector((0.0, 0.0, 1.0))


def arguments():
    p = argparse.ArgumentParser()
    p.add_argument("--rig", required=True)
    p.add_argument("--output", required=True)
    p.add_argument("--kind", required=True, choices=["avian", "serpentine", "aquatic", "hexapod"])
    p.add_argument("--height", type=float, required=True, help="metres: the height, or the length with --size length")
    p.add_argument("--size", default="height", choices=["height", "length"])
    p.add_argument("--walk", default="", help="a Tripo animate_retarget GLB whose clip becomes Walk")
    p.add_argument("--forward", default="+X", help="the axis the Tripo model faces in Blender")
    p.add_argument("--max-tris", type=int, default=0, help="triangle budget (0: keep all)")
    p.add_argument("--texture", type=int, default=512)
    return p.parse_args(sys.argv[sys.argv.index("--") + 1:])


def import_glb(path):
    before, actions_before = set(bpy.data.objects), set(bpy.data.actions)
    bpy.ops.import_scene.gltf(filepath=path)
    new = [o for o in bpy.data.objects if o not in before]
    for o in [o for o in new if o.name.startswith("Icosphere")]:
        new.remove(o)
        bpy.data.objects.remove(o)
    arm = next(o for o in new if o.type == "ARMATURE")
    return arm, [o for o in new if o.type == "MESH"], [a for a in bpy.data.actions if a not in actions_before]


def points(meshes):
    return [m.matrix_world @ v.co for m in meshes for v in m.data.vertices]


def bake(arm, meshes, matrix):
    arm.matrix_world = matrix @ arm.matrix_world
    bpy.context.view_layer.update()
    worlds = {m: m.matrix_world.copy() for m in meshes}
    for m in meshes:
        m.parent = None
        m.matrix_world = worlds[m]
    for ob in [arm] + meshes:
        bpy.ops.object.select_all(action="DESELECT")
        ob.select_set(True)
        bpy.context.view_layer.objects.active = ob
        bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    for m in meshes:
        m.parent = arm
        m.matrix_parent_inverse = Matrix.Identity(4)
        for mod in m.modifiers:
            if mod.type == "ARMATURE":
                mod.object = arm
    bpy.context.view_layer.update()


def local_turn(bone, world_axis, degrees):
    """A pose rotation of `bone` turning it `degrees` about a world axis (its rest frame, transforms applied)."""
    axis = (bone.bone.matrix_local.to_3x3().inverted() @ world_axis).normalized()
    return Quaternion(axis, math.radians(degrees))


def depth(bone):
    n, b = 0, bone.parent
    while b is not None:
        n, b = n + 1, b.parent
    return n


def new_clip(arm, name):
    act = bpy.data.actions.new(name)
    arm.animation_data.action = act
    return act


def key_all(arm, frame, turns):
    for pb in arm.pose.bones:
        pb.rotation_quaternion = turns.get(pb.name, Quaternion())
        pb.keyframe_insert("rotation_quaternion", frame=frame)
        pb.keyframe_insert("location", frame=frame)


def wings(arm):
    """Spread wings: the two leaves reaching furthest to either side, well out beyond the body, followed up to where the
    chain meets the body's midline. Bones Tripo names Head, Spine or Tail are no wing (the great bat's head and the
    fell beast's spine leaned out further than its folded wings, 2026-10-09). Both sides or none."""
    bones = arm.data.bones
    top = max(max(b.head_local.z, b.tail_local.z) for b in bones)
    reach = max(abs(b.tail_local.dot(SIDE)) for b in bones)

    def body(b):
        return any(w in b.name.lower() for w in ("head", "spine", "tail"))

    leaves = [b for b in bones if not b.children and not body(b)]
    out = {}
    for sign in (1.0, -1.0):
        side = [b for b in leaves if sign * b.tail_local.dot(SIDE) > 0.6 * reach]
        if not side or reach < 0.5 * top:
            continue
        leaf = max(side, key=lambda b: sign * b.tail_local.dot(SIDE))
        chain, b = [], leaf
        while b is not None and b.parent is not None and not body(b) and abs(b.head_local.dot(SIDE)) > 0.05 * reach:
            chain.insert(0, b.name)
            b = b.parent
        if chain:
            out[sign] = chain
    return out if len(out) == 2 else {}


def legs(arm, meshes):
    """Legs that reach the ground: from every branching bone (or the root) down a single-child chain to its tip, where
    the tip ends in the lower part of the body, off the midline, and the chain is not short. A chain reaching
    to the front of the body is a pincer and stays out. Tripo's names are no help here (the crayfish's
    "Tail_0" is a leg). Each leg: its bones from the body out, the side it stands on (+1 right, -1 left), "hang" for a
    leg under the body (a bird's) or "sprawl" for one spread to the side (a crayfish's), and where it stands along the
    body."""
    pts = points(meshes)
    lo = Vector([min(p[i] for p in pts) for i in range(3)])
    hi = Vector([max(p[i] for p in pts) for i in range(3)])
    mid_x = (lo.x + hi.x) / 2
    size = max(hi.x - lo.x, hi.y - lo.y, hi.z - lo.z)
    out = []
    for hub in arm.data.bones:
        if hub.parent is not None and len(hub.children) < 2:
            continue
        for first in hub.children:
            chain, b = [first], first
            while len(b.children) == 1:
                b = b.children[0]
                chain.append(b)
            start, tip = first.head_local, b.tail_local
            d = tip - start
            side, down = abs(d.x), start.z - tip.z
            if tip.z > lo.z + 0.5 * (hi.z - lo.z) or abs(tip.x - mid_x) < 0.08 * (hi.x - lo.x) or d.length < 0.12 * size:
                continue
            if tip.y < lo.y + 0.2 * (hi.y - lo.y):  # reaching to the front of the body: a pincer
                continue
            out.append({"bones": [c.name for c in chain], "sign": 1.0 if tip.x > mid_x else -1.0,
                        "style": "sprawl" if side > down else "hang", "along": tip.dot(-FORWARD)})
    return out


def own_skin(arm, meshes, found_legs):
    """Every vertex of a leg or a head keeps only the bones near it. Tripo tied the great bustard's beak to a toe and the
    whimbrel's toes to its tail and its other foot, so a step dragged them across the ground (2026-12-21): a weight on a
    leg's or a head's bone, or any weight below a thigh, goes when its bone lies further off than the nearest one by more
    than a tenth of the body, a foot keeps no weight on another leg at all, and a vertex left with none follows its nearest bone. Returns the number of
    vertices mended."""
    bones = arm.data.bones
    limb = {}
    thighs = {leg["bones"][0] for leg in found_legs}
    for i, leg in enumerate(found_legs):
        first = bones[leg["bones"][0]]
        for b in [first] + first.children_recursive:
            limb[b.name] = i
    shins = {n for n in limb if n not in thighs}
    for b in bones:
        if "head" in b.name.lower():
            limb.setdefault(b.name, "head")
    pts = points(meshes)
    size = max(max(p[i] for p in pts) - min(p[i] for p in pts) for i in range(3))
    root = next(b.name for b in bones if b.parent is None)
    spans = {b.name: (arm.matrix_world @ b.head_local, arm.matrix_world @ b.tail_local) for b in bones}

    def distance(p, name):
        a, b = spans[name]
        d = b - a
        t = max(0.0, min(1.0, (p - a).dot(d) / max(d.length_squared, 1e-12)))
        return (p - a - d * t).length

    def feet(m, nearest):
        """Which leg each vertex below the thighs is part of: a piece of connected skin belongs to the leg its upper part
        lies on, so toes that cross under the other foot stay with their own; feet grown together go by the nearest bone."""
        up = list(range(len(m.data.vertices)))

        def top(i):
            while up[i] != i:
                up[i] = up[up[i]]
                i = up[i]
            return i

        low = {i for i, n in nearest.items() if n in shins}
        seen = {}
        for i in low:
            up[top(i)] = top(seen.setdefault(tuple(round(c, 5) for c in m.data.vertices[i].co), i))
        for e in m.data.edges:
            a, b = e.vertices
            if a in low and b in low:
                up[top(a)] = top(b)
        pieces = {}
        for i in low:
            pieces.setdefault(top(i), []).append(i)
        out = {}
        for piece in pieces.values():
            piece.sort(key=lambda i: -(m.matrix_world @ m.data.vertices[i].co).z)
            votes = [limb[nearest[i]] for i in piece[:max(1, len(piece) // 5)]]
            leg = max(set(votes), key=votes.count)
            grown = votes.count(leg) < 0.9 * len(votes)
            for i in piece:
                out[i] = limb[nearest[i]] if grown else leg
        return out

    mended = 0
    for m in meshes:
        names = {g.index: g.name for g in m.vertex_groups}
        near = {v.index: min((n for n in spans if n != root), key=lambda n: distance(m.matrix_world @ v.co, n))
                for v in m.data.vertices}
        foot = feet(m, near)
        for v in m.data.vertices:
            p = m.matrix_world @ v.co
            nearest = near[v.index]
            leg = foot.get(v.index)
            if leg is not None and limb[nearest] != leg:
                nearest = min((n for n in shins if limb[n] == leg), key=lambda n: distance(p, n))
            closest = distance(p, nearest)
            held = {names[g.group]: g.weight for g in v.groups if g.weight > 0.0 and names[g.group] in spans}
            wrong = [n for n in held if (n in limb or nearest in shins) and limb.get(n) != limb.get(nearest)
                     and (distance(p, n) > closest + 0.1 * size or (leg is not None and isinstance(limb.get(n), int)))]
            if not wrong:
                continue
            for n in wrong:
                m.vertex_groups[n].remove([v.index])
                del held[n]
            if sum(held.values()) < 1e-4:
                held = {nearest: 1.0}
            total = sum(held.values())
            for n, w in held.items():
                (m.vertex_groups.get(n) or m.vertex_groups.new(name=n)).add([v.index], w / total, "REPLACE")
            mended += 1
    return mended


def part_limbs(meshes, found_legs):
    """Cut the skin where it bridges a leg to another limb: a face whose corners belong, each by more than half its
    weight, to bones of different limbs, one of them a leg, is removed. The heron's toes cross and the crayfish's leg tips
    touch its pincers, so one skin ran from foot to foot and tore across the ground once the legs stepped (2026-10-30);
    the bridges are slivers where the two touch, nothing shows at rest. The ring where a leg's first bone meets the body is
    no bridge: cutting it left the whimbrel's thighs hanging in holes (2026-12-21). Returns the number of faces removed."""
    import bmesh
    thighs = {leg["bones"][0] for leg in found_legs}
    limb = {name: i for i, leg in enumerate(found_legs) for name in leg["bones"]}
    removed = 0
    for m in meshes:
        names = {g.index: g.name for g in m.vertex_groups}
        owner, thigh = {}, set()
        for v in m.data.vertices:
            best = max(v.groups, key=lambda g: g.weight, default=None)
            if best is not None and best.weight > 0.5:
                owner[v.index] = limb.get(names[best.group], names[best.group])
                if names[best.group] in thighs:
                    thigh.add(v.index)
        bm = bmesh.new()
        bm.from_mesh(m.data)
        bridges = []
        for f in bm.faces:
            owners = {owner.get(v.index) for v in f.verts} - {None}
            on_legs = {o for o in owners if isinstance(o, int)}
            joined = len(on_legs) == 1 and all(v.index in thigh for v in f.verts if isinstance(owner.get(v.index), int))
            if len(owners) > 1 and on_legs and not joined:
                bridges.append(f)
        if bridges:
            bmesh.ops.delete(bm, geom=bridges, context="FACES_ONLY")
            bm.to_mesh(m.data)
            removed += len(bridges)
        bm.free()
    return removed


def main():
    args = arguments()
    bpy.ops.wm.read_factory_settings(use_empty=True)
    report = {"rig": args.rig, "output": args.output, "kind": args.kind}
    arm, meshes, actions = import_glb(args.rig)
    for a in actions:
        bpy.data.actions.remove(a)
    arm.animation_data_clear()
    turn = {"+X": -90, "-X": 90, "+Y": 180, "-Y": 0}[args.forward]
    rot = Matrix.Rotation(math.radians(turn), 4, "Z")
    bpy.context.view_layer.update()
    pts = [rot @ p for p in points(meshes)]
    lo = Vector([min(p[i] for p in pts) for i in range(3)])
    hi = Vector([max(p[i] for p in pts) for i in range(3)])
    k = args.height / ((hi.z - lo.z) if args.size == "height" else (hi.y - lo.y))
    centre = Vector(((lo.x + hi.x) / 2, (lo.y + hi.y) / 2, lo.z))
    bake(arm, meshes, Matrix.Scale(k, 4) @ Matrix.Translation(-centre) @ rot)
    report["scale"] = round(k, 4)
    report["triangles_before_budget"] = sum(len(q.vertices) - 2 for m in meshes for q in m.data.polygons)
    decimate(meshes, args.max_tris)
    arm.name = arm.data.name = "Armature"
    for pb in arm.pose.bones:
        pb.rotation_mode = "QUATERNION"
    arm.animation_data_create()
    root = next(pb for pb in arm.pose.bones if pb.parent is None)
    clips = []

    def push(act, end):
        track = arm.animation_data.nla_tracks.new()
        track.name = act.name
        strip = track.strips.new(act.name, 0, act)
        if hasattr(strip, "action_slot") and act.slots:
            strip.action_slot = act.slots[0]
        track.mute = True
        clips.append({"name": act.name, "frames": [0, end]})
        arm.animation_data.action = None

    # Idle: a breath.
    act = new_clip(arm, "Idle")
    for f in range(0, 49, 4):
        phase = 2 * math.pi * f / 48
        key_all(arm, f, {pb.name: local_turn(pb, SIDE, 2.5 * math.sin(phase - 0.6 * depth(pb))) for pb in arm.pose.bones
                         if pb.parent is not None})
    push(act, 48)

    # Walk: Tripo's preset where bought, else a bob.
    if args.walk:
        w_arm, w_meshes, w_actions = import_glb(args.walk)
        src = w_actions[0] if w_actions else None
        if src is not None:
            src.name = "Walk"
            for fc in src.fcurves if hasattr(src, "fcurves") else []:
                if fc.data_path.endswith(".location"):
                    for kp in fc.keyframe_points:
                        kp.co.y *= k
                        kp.handle_left.y *= k
                        kp.handle_right.y *= k
            if hasattr(src, "layers"):  # Blender 5: slotted actions keep their curves in layers
                for layer in src.layers:
                    for strip in layer.strips:
                        for bag in strip.channelbags:
                            for fc in bag.fcurves:
                                if fc.data_path.endswith(".location"):
                                    for kp in fc.keyframe_points:
                                        kp.co.y *= k
                                        kp.handle_left.y *= k
                                        kp.handle_right.y *= k
            arm.animation_data.action = src
            if hasattr(arm.animation_data, "action_slot") and src.slots:
                arm.animation_data.action_slot = src.slots[0]
            push(src, int(src.frame_range[1]))
            report["walk"] = args.walk
        for o in [w_arm] + w_meshes:
            bpy.data.objects.remove(o)
    elif args.kind in ("serpentine", "aquatic"):
        # A travelling wave: each bone turns side to side about the vertical, its phase by where it lies from head to
        # tail, the swing growing toward the tail. The bob below left the eel, the leech and the water-drake standing
        # still (beasts-2, 2026-10-29); the game moves the body, the wave only has to look like it pushes.
        act = new_clip(arm, "Walk")
        along = {pb.name: (arm.matrix_world @ pb.bone.head_local).dot(-FORWARD) for pb in arm.pose.bones}
        head, tail = min(along.values()), max(along.values())
        reach = max(tail - head, 1e-6)
        for f in range(0, 25, 2):
            phase = 2 * math.pi * f / 24
            turns = {}
            for pb in arm.pose.bones:
                if pb.parent is None:
                    continue
                t = (along[pb.name] - head) / reach
                turns[pb.name] = local_turn(pb, UP, (5.0 + 9.0 * t) * math.sin(phase - 2 * math.pi * 1.2 * t))
            key_all(arm, f, turns)
        push(act, 24)
    elif found_legs := legs(arm, meshes):
        # Steps: a leg under the body swings at the hip about the side axis, its next bone folding the foot up and
        # back while it comes forward, the two legs opposite; a leg spread to the side swings forward and back about
        # the vertical and lifts on the way forward, every other leg along each side together and the sides crossed
        # (a tripod gait). The body sways a little. The bob alone left the heron, the hen and the crayfish gliding
        # (beasts-2, 2026-10-30).
        act = new_clip(arm, "Walk")
        report["legs"] = [{"bones": len(leg["bones"]), "style": leg["style"], "sign": leg["sign"]} for leg in found_legs]
        report["skin_mended"] = own_skin(arm, meshes, found_legs)
        report["bridges_removed"] = part_limbs(meshes, found_legs)
        for sign in (1.0, -1.0):
            side = sorted((leg for leg in found_legs if leg["sign"] == sign), key=lambda leg: leg["along"])
            for i, leg in enumerate(side):
                if leg["style"] == "hang":
                    leg["offset"] = 0.0 if sign > 0 else math.pi
                else:
                    leg["offset"] = math.pi * ((i + (sign < 0)) % 2)
        in_legs = {name for leg in found_legs for name in leg["bones"]}
        for f in range(0, 25, 2):
            phase = 2 * math.pi * f / 24
            turns = {pb.name: local_turn(pb, FORWARD, 2.0 * math.sin(phase + 0.5 * depth(pb)))
                     for pb in arm.pose.bones if pb.parent is not None and pb.name not in in_legs}
            for leg in found_legs:
                p = phase + leg["offset"]
                coming = max(0.0, -math.cos(p))  # the foot travels forward while cos < 0: lift it then
                bones = [arm.pose.bones[n] for n in leg["bones"]]
                if leg["style"] == "hang":
                    turns[bones[0].name] = local_turn(bones[0], SIDE, 22.0 * math.sin(p))
                    if len(bones) > 1:
                        turns[bones[1].name] = local_turn(bones[1], SIDE, 35.0 * coming)
                else:
                    hip = bones[1] if len(bones) > 2 else bones[0]  # a long leg's first bone sits inside the shell
                    turns[hip.name] = (local_turn(hip, UP, leg["sign"] * 14.0 * math.sin(p))
                                       @ local_turn(hip, FORWARD, leg["sign"] * 12.0 * coming))
            key_all(arm, f, turns)
        push(act, 24)
    else:
        act = new_clip(arm, "Walk")
        for f in range(0, 25, 3):
            phase = 2 * math.pi * f / 24
            key_all(arm, f, {pb.name: local_turn(pb, FORWARD, 4.0 * math.sin(phase + 0.5 * depth(pb)))
                             for pb in arm.pose.bones if pb.parent is not None})
        push(act, 24)

    # Fly: the wings.
    found = wings(arm) if args.kind == "avian" else {}
    report["wings"] = found
    if found:  # a bird drawn with its wings folded has no wing bones (the crow, 2026-10-09): no Fly
        act = new_clip(arm, "Fly")
        for f in range(0, 17, 2):
            phase = 2 * math.pi * f / 16
            turns = {}
            for sign, chain in found.items():
                for i, name in enumerate(chain):
                    amp = 38.0 if i == 0 else 14.0
                    turns[name] = local_turn(arm.pose.bones[name], FORWARD, -sign * amp * math.sin(phase - 0.7 * i))
            key_all(arm, f, turns)
        push(act, 16)

    # Death: onto the side (a fish belly up), and stays.
    act = new_clip(arm, "Death")
    roll = 180.0 if args.kind == "aquatic" else 90.0
    for f in range(0, 41, 4):
        t = min(1.0, f / 20.0)
        key_all(arm, f, {root.name: local_turn(root, FORWARD, roll * (1 - (1 - t) ** 2))})
    push(act, 40)
    report["clips"] = clips
    for pb in arm.pose.bones:
        pb.matrix_basis = Matrix.Identity(4)

    report["textures"] = []
    for image in bpy.data.images:
        if image.size[0] == 0:
            continue
        before = list(image.size)
        side = max(before)
        if side > args.texture:
            image.scale(max(1, before[0] * args.texture // side), max(1, before[1] * args.texture // side))
            image.pack()
        report["textures"].append({"name": image.name, "before": before, "after": list(image.size)})
    bpy.context.view_layer.update()
    pts = points(meshes)
    lo = Vector([min(p[i] for p in pts) for i in range(3)])
    hi = Vector([max(p[i] for p in pts) for i in range(3)])
    report["dimensions_m"] = {"width_x": round(hi.x - lo.x, 3), "length_y": round(hi.y - lo.y, 3), "height_z": round(hi.z - lo.z, 3)}
    report["triangles"] = sum(len(p.vertices) - 2 for m in meshes for p in m.data.polygons)
    report["bones"] = len(arm.data.bones)
    for ob in bpy.data.objects:
        ob.select_set(ob == arm or ob in meshes)
    bpy.ops.export_scene.gltf(
        filepath=args.output, export_format="GLB", use_selection=True,
        export_apply=False, export_skins=True, export_def_bones=False, export_morph=False,
        export_animations=True, export_animation_mode="ACTIONS", export_force_sampling=False,
        export_frame_range=False, export_reset_pose_bones=True, export_yup=True,
        export_image_format="JPEG", export_jpeg_quality=85, export_materials="EXPORT")
    print("TRIPO_BODY " + json.dumps(report))


if __name__ == "__main__":
    main()
