"""Give a Tripo3D auto-rigged quadruped a source animal's clips, and export it game-ready for Indemma.

Run headless, at low priority (never opens a window):

    $BLENDER_BIN -b --factory-startup -P tools/blender/tripo_quadruped_retarget.py -- \
        --rig rigged.glb --source assets/animations/quaternius-animals/Wolf.glb \
        --output assets/creatures/tripo/Warg_Tripo.glb [--height 1.0] [--texture 512] [--forward +X]

What it does, in order:

1. Loads the Tripo rig (its stray "Icosphere" rig helper is dropped), turns it so it faces Blender -Y (glTF +Z, the
   way the Quaternius animals face), stands its feet on z=0, scales it so it stands --height metres tall, and applies
   every transform (no armature scale or offset is left over).
2. Reads the skeleton from its shape, not its names: Tripo's quadruped rig names its back half wrongly (the pelvis is
   "1_Left_Limb_0", one hind leg is "bone_21..23"), so legs are found as the chains that reach the ground, front
   from hind by where they hang, left from right by the side they hang on (the animal's left, facing forward). Every
   bone gets a plain name: Root, Spine, Chest, Neck, Head, Jaw, Pelvis, TailBase, Tail1.., and per side
   FrontUpper/FrontLower/FrontFoot and HindUpper/HindLower/HindFoot/HindToe .L/.R.
   A short bone that starts both forelegs (a shoulder: it drops less than a fifth of the way to the ground) is no leg
   segment.
3. If one hind (or front) leg has fewer bones than its twin (Tripo gave the warg's right hind leg three bones where
   the left has four, the foot fused into the shin), that leg is rebuilt as the mirror of its twin, bones and skin
   weights both (weights are copied from the mirrored vertex). Vertices on the other side that the short leg also
   pulled (Tripo left 157 on the warg's left hind leg, up to 0.24 each) lose those weights.
4. Retargets every clip of the source animal (a Quaternius animal: the glTF keys every deform bone, IK already
   baked) in world-space deltas: each target bone turns, in world space, the way its source bone turns from its own
   rest, so differing rest directions and bone rolls do not matter. The hips' travel is scaled by the ratio of the
   two hip heights. Torso, neck and tail bones are matched to the source bone nearest them along the body (by the
   middle of the skin each bone moves; between two source bones, a blend of both); legs segment by segment from the
   top. Turns are measured from the source's standing pose (first frame of --reference, Idle), not its rest. Then
   each leg's upper two bones are bent (two-bone IK, same bend plane) so the ankle stands as high as the source
   foot, scaled like the hips: without it the differently proportioned legs put the paws through the floor or in
   the air. Each clip is baked to keys on the target's own bones and keeps the source clip's name exactly (the game
   binds clips by name).
5. Exports one GLB: skin, every clip as its own animation, the texture scaled to --texture px and written as JPEG.

Prints one line starting "TRIPO_RETARGET " with a JSON report: bone map, renames, triangles, dimensions, clips.
"""

import argparse
import json
import math
import sys

import bpy
from mathutils import Matrix, Vector
from mathutils.kdtree import KDTree
import os

sys.path.append(os.path.dirname(os.path.abspath(__file__)) if "__file__" in globals() else os.path.join(os.getcwd(), "tools", "blender"))
from clip_kit import decimate, own_skin  # noqa: E402

FORWARD = Vector((0.0, -1.0, 0.0))  # Blender -Y is glTF +Z: where the Quaternius animals look
LEFT = Vector((1.0, 0.0, 0.0))      # the animal's left when it faces -Y with +Z up
UP = Vector((0.0, 0.0, 1.0))

# A Quaternius animal (Wolf, Fox, Husky, Stag...): its parts, by bone name. Legs run top to bottom; the IK foot bones
# carry baked keys in the glTF, so they are the feet. Sides are filled in from ".L".
QUATERNIUS = {
    "hips": "Back",
    "pelvis": "Back",
    "torso": ["Back", "Torso", "Torso2", "Torso3"],
    "neck": ["Neck1", "Neck2", "Neck3", "Head"],
    "tail": ["Tail1", "Tail2", "Tail3", "Tail4", "Tail5", "Tail6", "Tail7", "Tail8"],
    "front.L": ["FrontUpperLeg.L", "FrontLowerLeg.L", "IKFrontLeg.L", "FF.L"],
    "hind.L": ["BackLeg.L", "BackUpperLeg.L", "BackLowerLeg.L", "IKBackLeg.L", "FFB.L"],
    "front_foot": "IKFrontLeg.L",  # the bones whose heads are the ankles: how high the feet stand
    "hind_foot": "IKBackLeg.L",
}

FRONT_NAMES = ["FrontUpper", "FrontLower", "FrontFoot", "FrontToe"]
HIND_NAMES = ["HindUpper", "HindLower", "HindFoot", "HindToe"]


def arguments():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    p = argparse.ArgumentParser()
    p.add_argument("--rig", required=True, help="the Tripo rigged GLB")
    p.add_argument("--source", required=True, help="a Quaternius animal (assets/animations/quaternius-animals) whose clips are carried over")
    p.add_argument("--output", required=True)
    p.add_argument("--height", type=float, default=1.0, help="the standing height, top of the mesh, in metres")
    p.add_argument("--texture", type=int, default=512, help="the largest side of the texture, in px")
    p.add_argument("--forward", default="+X", help="the axis the Tripo model faces in Blender (+X, -X, +Y, -Y)")
    p.add_argument("--no-plant", action="store_true", help="skip the foot-height correction (plain world deltas)")
    p.add_argument("--reference", default="Idle",
                   help="the source clip whose first frame counts as standing still ('' for the source's rest)")
    p.add_argument("--max-tris", type=int, default=0, help="triangle budget (0: keep all)")
    p.add_argument("--rebuild", default="", choices=["", "front.L", "front.R", "hind.L", "hind.R"],
                   help="a leg to rebuild as its twin's mirror though it has as many bones: its skin is torn")
    p.add_argument("--midline", action="store_true",
                   help="follow the neck and the tail along the middle of the body, not the longest chain: wings or horns have more bones")
    p.add_argument("--mend-skin", action="store_true",
                   help="take toes and feet off the other legs' bones; not for a body whose tail or tentacles hang beside its legs")
    p.add_argument("--clips", default="", help="comma list: retarget only these clips (default: all)")
    return p.parse_args(argv)


def import_glb(path):
    before = set(bpy.data.objects)
    actions_before = set(bpy.data.actions)
    bpy.ops.import_scene.gltf(filepath=path)
    new = [o for o in bpy.data.objects if o not in before]
    for o in [o for o in new if o.name.startswith("Icosphere")]:  # the Tripo / Quaternius rig helper
        new.remove(o)
        bpy.data.objects.remove(o)
    arm = next(o for o in new if o.type == "ARMATURE")
    meshes = [o for o in new if o.type == "MESH"]
    return arm, meshes, [a for a in bpy.data.actions if a not in actions_before]


def mesh_points(meshes):
    return [m.matrix_world @ v.co for m in meshes for v in m.data.vertices]


def bake_transform(arm, meshes, matrix):
    """Move the rig by matrix, then apply every transform so armature and mesh sit at identity."""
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
    bpy.context.view_layer.update()


def weight_centroids(arm, meshes):
    """Per bone, the weighted middle of the skin it moves (world space); a bone moving nothing gets its middle."""
    sums = {}
    for m in meshes:
        names = {g.index: g.name for g in m.vertex_groups}
        for v in m.data.vertices:
            p = m.matrix_world @ v.co
            for g in v.groups:
                if g.weight > 0.0:
                    s = sums.setdefault(names[g.group], [Vector(), 0.0, 0])
                    s[0] += p * g.weight
                    s[1] += g.weight
                    s[2] += 1
    out = {}
    for b in arm.data.bones:
        s = sums.get(b.name)
        mid = arm.matrix_world @ ((b.head_local + b.tail_local) / 2)
        out[b.name] = (s[0] / s[1]) if s and s[1] > 0 else mid
    return out


def read_tripo_skeleton(arm, meshes, midline=False):
    """Find the parts of a Tripo quadruped from the skeleton's shape (Tripo's names are not to be trusted)."""
    bones = arm.data.bones
    mw = arm.matrix_world
    pts = mesh_points(meshes)
    floor = min(p.z for p in pts)
    height = max(p.z for p in pts) - floor
    root = next(b for b in bones if b.parent is None)

    def low(b):
        return min((mw @ b.head_local).z, (mw @ b.tail_local).z) - floor

    def foot(b):
        """A low bone that branches into toes: the leg ends in it, its toes follow it."""
        return len(b.children) > 1 and all(low(c) < 0.2 * height and (mw @ c.head_local).z - floor < 0.25 * height
                                           for c in [b] + b.children_recursive)

    toes = {c.name for b in bones if foot(b) for c in b.children_recursive}
    leaves = [b for b in bones if b.name not in toes and (not b.children or foot(b))]
    # A tail lying on the floor is no leg (the mouse's curls to one side, 2026-10-09); Tripo names its tail bones so.
    leaves = [b for b in leaves if "tail" not in b.name.lower()]
    leg_leaves = [b for b in leaves if low(b) < 0.2 * height]
    if len(leg_leaves) != 4:
        # Legs hang to a side; a tail on the midline can reach as low (the rabbit, 2026-10-09), and a folded hind leg
        # can sit higher than a fifth of the body: then the four lowest leaves off the midline.
        def off_mid(b):
            return abs((mw @ b.tail_local).dot(LEFT)) > 0.02 * height
        leg_leaves = sorted([b for b in leaves if off_mid(b)], key=low)[:4] if len(leg_leaves) < 4 else \
            [b for b in leg_leaves if off_mid(b)]
    if len(leg_leaves) > 4:
        # A short tail or a belly bone can hang as low as the feet (the bear, 2026-10-09): the legs are the four
        # longest single-file chains.
        def chain_length(leaf):
            n, p = 1, leaf.parent
            while p is not None and p.parent is not None and len(p.children) == 1:
                n, p = n + 1, p.parent
            return n
        leg_leaves = sorted(leg_leaves, key=chain_length, reverse=True)[:4]
    if len(leg_leaves) != 4:
        raise SystemExit("expected four legs reaching the ground, found %d: %s" % (len(leg_leaves), [b.name for b in leg_leaves]))
    legs = []
    for leaf in leg_leaves:
        chain = [leaf]
        p = leaf.parent
        while p is not None and p.parent is not None and len(p.children) == 1:
            chain.insert(0, p)
            p = p.parent
        legs.append({"chain": [b.name for b in chain], "shoulder": [], "toe": [], "branch": p.name if p else None,
                     "top": mw @ chain[0].head_local, "foot": mw @ leaf.tail_local})
    legs.sort(key=lambda leg: leg["top"].dot(FORWARD), reverse=True)  # most forward first
    front, hind = legs[:2], legs[2:]

    def starts_with_shoulder(leg):
        first = bones[leg["chain"][0]]
        top = (mw @ first.head_local).z
        return len(leg["chain"]) > 3 and top - (mw @ first.tail_local).z < 0.2 * (top - floor)

    for pair in (front, hind):
        longer, shorter = sorted(pair, key=lambda leg: -len(leg["chain"]))
        while (len(longer["chain"]) > len(shorter["chain"])
               and (mw @ bones[longer["chain"][-1]].head_local).z - floor < 0.15 * height):
            longer["toe"].append(longer["chain"].pop())

    if all(starts_with_shoulder(leg) for leg in front):
        for leg in front:
            leg["shoulder"] = [leg["chain"].pop(0)]
            leg["top"] = mw @ bones[leg["chain"][0]].head_local
    parts = {"root": root.name}
    for kind, pair in (("front", front), ("hind", hind)):
        # Left of the pair's middle, not of the origin: a body Tripo did not centre (the mouse, 2026-10-09). Judged at
        # the feet: a leg may start from a shoulder bone on the midline (the sturdy pack horse, 2026-10-27).
        middle = (pair[0]["foot"].dot(LEFT) + pair[1]["foot"].dot(LEFT)) / 2.0
        for leg in pair:
            side = "L" if leg["foot"].dot(LEFT) > middle else "R"
            key = "%s.%s" % (kind, side)
            if key in parts:
                raise SystemExit("both %s legs hang on the same side" % kind)
            parts[key] = leg["chain"]
    front_branch, hind_branch = front[0]["branch"], hind[0]["branch"]
    in_legs = {n for leg in legs for n in leg["shoulder"] + leg["chain"] + leg["toe"]}

    def path_to_root(name):
        out = []
        b = bones[name]
        while b is not None:
            out.insert(0, b.name)
            b = b.parent
        return out

    def descend(start_children):
        """The single-file chain under a branch, skipping leg chains (first non-leg child each step)."""
        out = []
        kids = [c for c in start_children if c.name not in in_legs]
        while kids:
            kids.sort(key=lambda c: (midline and abs((mw @ c.tail_local).dot(LEFT) - middle_line) < 0.05 * height,
                                     len(c.children_recursive)), reverse=True)
            out.append(kids[0].name)
            kids = [c for c in kids[0].children if c.name not in in_legs]
        return out

    middle_line = (mw @ bones[front_branch].head_local).dot(LEFT)
    spine_path = path_to_root(front_branch)          # Root .. the bone the front legs hang from
    parts["spine"] = spine_path[1:]
    parts["neck"] = descend(bones[front_branch].children)
    parts["pelvis"] = hind_branch if hind_branch != root.name and hind_branch not in spine_path else None
    tail_start = bones[hind_branch].children if parts["pelvis"] else [c for c in root.children if c.name not in spine_path]
    parts["tail"] = descend(tail_start)
    named = {root.name} | set(parts["spine"]) | set(parts["neck"]) | set(parts["tail"]) | {n for leg in legs for n in leg["chain"]}
    if parts["pelvis"]:
        named.add(parts["pelvis"])
    parts["other"] = [b.name for b in bones if b.name not in named]
    return parts


def rename_parts(arm, meshes, parts):
    """Give every bone a plain name; vertex groups follow the bones."""
    plan = {parts["root"]: "Root"}
    spine = parts["spine"]
    for i, n in enumerate(spine):
        plan[n] = "Chest" if i == len(spine) - 1 and len(spine) > 1 else ("Spine" if len(spine) <= 2 else "Spine%d" % (i + 1))
    if parts["pelvis"]:
        plan[parts["pelvis"]] = "Pelvis"
    # Neck chain: the bone moving the most skin is the head; before it the neck, after it the jaw.
    neck = parts["neck"]
    counts = {}
    for m in meshes:
        idx = {g.name: g.index for g in m.vertex_groups}
        for n in neck:
            gi = idx.get(n)
            counts[n] = counts.get(n, 0) + (sum(1 for v in m.data.vertices for g in v.groups if g.group == gi and g.weight > 0.5) if gi is not None else 0)
    head_i = max(range(len(neck)), key=lambda i: counts[neck[i]]) if neck else 0
    for i, n in enumerate(neck):
        if i < head_i:
            plan[n] = "Neck" if head_i == 1 else "Neck%d" % (i + 1)
        elif i == head_i:
            plan[n] = "Head"
        else:
            plan[n] = "Jaw" if i == head_i + 1 else "Jaw%d" % (i - head_i)
    tail = parts["tail"]
    for i, n in enumerate(tail):
        plan[n] = ("TailBase" if i == 0 and len(tail) >= 4 else "Tail%d" % (i if len(tail) >= 4 else i + 1))
    for key, names in (("front", FRONT_NAMES), ("hind", HIND_NAMES)):
        for side in ("L", "R"):
            for i, n in enumerate(parts["%s.%s" % (key, side)]):
                plan[n] = "%s.%s" % (names[i] if i < len(names) else "%s%d" % (names[-1], i), side)
    for i, n in enumerate(parts["other"]):
        plan[n] = "Extra%d" % (i + 1)
    # Two passes, so a new name never collides with an old one still in use.
    for old in plan:
        arm.data.bones[old].name = "__tmp__" + old
    for m in meshes:
        for g in m.vertex_groups:
            if g.name in plan:
                g.name = "__tmp__" + g.name
    for old, new in plan.items():
        arm.data.bones["__tmp__" + old].name = new
    for m in meshes:
        for g in m.vertex_groups:
            if g.name.startswith("__tmp__"):
                g.name = plan[g.name[7:]]

    def ren(x):
        return [plan[n] for n in x] if isinstance(x, list) else (plan[x] if x else None)

    renamed = {k: ren(v) for k, v in parts.items()}
    return plan, renamed


def mirror_short_legs(arm, meshes, parts, rebuild=""):
    """Rebuild a leg that has fewer bones than its twin, or the one named in `rebuild` ("front.R"), as the twin's mirror
    (bones and weights)."""
    fixes = []
    mx = Matrix.Diagonal((-1.0, 1.0, 1.0, 1.0))  # left/right is Blender X once the rig faces -Y
    for kind in ("front", "hind"):
        left, right = parts[kind + ".L"], parts[kind + ".R"]
        named = rebuild[-1] if rebuild.startswith(kind + ".") else ""
        if len(left) == len(right) and not named:
            continue
        keep_left = named == "R" if named else len(left) > len(right)
        good, bad, good_side, bad_side = (left, right, "L", "R") if keep_left else (right, left, "R", "L")
        names = FRONT_NAMES if kind == "front" else HIND_NAMES
        new_chain = ["%s.%s" % (names[i] if i < len(names) else "%s%d" % (names[-1], i), bad_side) for i in range(len(good))]
        bpy.context.view_layer.objects.active = arm
        bpy.ops.object.mode_set(mode="EDIT")
        ebs = arm.data.edit_bones
        parent = ebs[bad[0]].parent
        for i, gname in enumerate(good):
            g = ebs[gname]
            eb = ebs.get(new_chain[i]) or ebs.new(new_chain[i])
            eb.parent = parent if i == 0 else ebs[new_chain[i - 1]]
            eb.use_connect = False
            eb.matrix = mx @ g.matrix @ mx
            eb.length = g.length
            eb.use_deform = True
        bpy.ops.object.mode_set(mode="OBJECT")
        # Weights: every vertex the short leg moved takes the weights of its mirror vertex, sides swapped.
        swap = dict(zip(good, new_chain))
        moved = set(bad)
        for m in meshes:
            vs = m.data.vertices
            kd = KDTree(len(vs))
            for v in vs:
                kd.insert(v.co, v.index)
            kd.balance()
            for n in new_chain:
                if n not in m.vertex_groups:
                    m.vertex_groups.new(name=n)
            names_by_index = {g.index: g.name for g in m.vertex_groups}
            changes = []
            stray = 0
            bad_sign = 1.0 if bad_side == "L" else -1.0
            for v in vs:
                w_bad = sum(g.weight for g in v.groups if names_by_index[g.group] in moved)
                if w_bad <= 1e-4:
                    continue
                if v.co.x * bad_sign < 0:
                    # A vertex on the good side that the short leg also pulled (Tripo leaves a few on the other
                    # hind paw): it keeps its own side's weights only.
                    stray += 1
                    weights = {}
                    for g in v.groups:
                        n = names_by_index[g.group]
                        if n not in moved:
                            weights[n] = g.weight
                    total = sum(weights.values())
                    if total <= 1e-6:
                        co, j, _ = kd.find(Vector((-v.co.x, v.co.y, v.co.z)))
                        weights = {names_by_index[g.group]: g.weight for g in vs[j].groups}
                    else:
                        weights = {n: w / total for n, w in weights.items()}
                    changes.append((v.index, [names_by_index[g.group] for g in v.groups], weights))
                    continue
                co, j, _ = kd.find(Vector((-v.co.x, v.co.y, v.co.z)))
                src = vs[j]
                weights = {}
                for g in src.groups:
                    n = names_by_index[g.group]
                    if n in swap:
                        n = swap[n]
                    elif n.endswith("." + good_side):
                        n = n[:-1] + bad_side
                    weights[n] = weights.get(n, 0.0) + g.weight
                changes.append((v.index, [names_by_index[g.group] for g in v.groups], weights))
            for vi, old, weights in changes:
                for n in old:
                    m.vertex_groups[n].remove([vi])
                for n, w in weights.items():
                    if n not in m.vertex_groups:
                        m.vertex_groups.new(name=n)
                    m.vertex_groups[n].add([vi], w, "REPLACE")
            fixes.append({"leg": "%s.%s" % (kind, bad_side), "bones_before": len(bad), "bones_after": len(good),
                          "vertices_reweighted": len(changes) - stray,
                          "stray_vertices_on_other_side": stray})
        # Bones of the old chain that the new one did not reuse by name are dropped.
        bpy.ops.object.mode_set(mode="EDIT")
        for n in bad:
            if n not in new_chain and n in arm.data.edit_bones:
                arm.data.edit_bones.remove(arm.data.edit_bones[n])
        bpy.ops.object.mode_set(mode="OBJECT")
        for m in meshes:
            for n in bad:
                if n not in new_chain and n in m.vertex_groups:
                    m.vertex_groups.remove(m.vertex_groups[n])
        parts[kind + "." + bad_side] = new_chain
    return fixes


def along(point, a, b):
    d = b - a
    return (point - a).dot(d) / max(d.length_squared, 1e-9)


def match_along(targets, sources, t_cent, s_cent, t_ends, s_ends):
    """Each target bone turns like the source part at the same place along the body (both normalised by the skin
    each bone moves): between two source bones, a blend of the two, so a long target bone covering a bent source
    chain takes the chain's average turn and no fold appears where one source bone hands over to the next."""
    us = sorted((along(s_cent[s], *s_ends), s) for s in sources)
    out = {}
    for t in targets:
        u = along(t_cent[t], *t_ends)
        if u <= us[0][0]:
            out[t] = [(us[0][1], 1.0)]
        elif u >= us[-1][0]:
            out[t] = [(us[-1][1], 1.0)]
        else:
            k = next(i for i in range(len(us) - 1) if us[i][0] <= u <= us[i + 1][0])
            w = (u - us[k][0]) / max(us[k + 1][0] - us[k][0], 1e-9)
            out[t] = [(us[k][1], round(1.0 - w, 3)), (us[k + 1][1], round(w, 3))]
    return out


def build_map(t_arm, t_parts, t_cent, s_arm, s_cent, profile):
    tb, sb = t_arm.data.bones, s_arm.data.bones

    def head(arm, n):
        return arm.matrix_world @ arm.data.bones[n].head_local

    def tip(arm, n):
        return arm.matrix_world @ arm.data.bones[n].tail_local

    mapping = {}
    # Torso: from the hind leg tops to the front leg tops.
    t_ends = (head(t_arm, t_parts["hind.L"][0]), head(t_arm, t_parts["front.L"][0]))
    s_ends = (head(s_arm, profile["hind.L"][0]), head(s_arm, profile["front.L"][0]))
    torso_t = [t_parts["root"]] + t_parts["spine"]
    mapping.update(match_along(torso_t, profile["torso"], t_cent, s_cent, t_ends, s_ends))
    if t_parts["pelvis"]:
        mapping[t_parts["pelvis"]] = [(profile["pelvis"], 1.0)]
    # Neck and head: from the front leg tops to the end of the head.
    if t_parts["neck"]:
        t_ends = (head(t_arm, t_parts["neck"][0]), tip(t_arm, t_parts["neck"][-1]))
        s_ends = (head(s_arm, profile["neck"][0]), tip(s_arm, profile["neck"][-1]))
        mapping.update(match_along(t_parts["neck"], profile["neck"], t_cent, s_cent, t_ends, s_ends))
    # Tail: by place along the tail bones themselves (the skin of a tail's first bone is often the rump).
    # The source's tail is the part of its tail bones it has (the Quaternius horse and stag stop short of Tail8), spread
    # over however many the Tripo tail has (beasts-1, 2026-10-27: horse and elk tails of six to nine bones).
    source_tail = [s for s in profile["tail"] if s in sb]
    if t_parts["tail"] and source_tail:
        nt, ns = len(t_parts["tail"]), len(source_tail)
        for i, n in enumerate(t_parts["tail"]):
            mapping[n] = [(source_tail[min(ns - 1, int((i + 0.5) * ns / nt))], 1.0)]
    # Legs: segment by segment from the top.
    for kind in ("front", "hind"):
        for side in ("L", "R"):
            src = [s[:-1] + side for s in profile[kind + ".L"]]
            for i, n in enumerate(t_parts["%s.%s" % (kind, side)]):
                mapping[n] = [(src[min(i, len(src) - 1)], 1.0)]
    for n, srcs in mapping.items():
        for s, _ in srcs:
            if s not in sb:
                raise SystemExit("source bone %s (for %s) not in the source rig" % (s, n))
    return mapping


def hierarchy_order(arm):
    out = []

    def walk(b):
        out.append(b)
        for c in b.children:
            walk(c)
    for b in arm.data.bones:
        if b.parent is None:
            walk(b)
    return out


def fcurve_set(action, slot, data_path, index, group, frames, values):
    """Write one channel's keys at once (Blender 4.4+ layered actions)."""
    bag = action.layers[0].strips[0].channelbag(slot, ensure=True)
    fc = bag.fcurves.find(data_path, index=index) or bag.fcurves.new(data_path, index=index, group_name=group)
    fc.keyframe_points.add(len(frames))
    co = []
    for f, v in zip(frames, values):
        co += [f, v]
    fc.keyframe_points.foreach_set("co", co)
    for k in fc.keyframe_points:
        k.interpolation = "LINEAR"
    fc.update()


def two_bone(hip, knee, ankle, goal, a, b):
    """Where the knee goes so the ankle reaches goal, bending in the same plane and the same way as now."""
    v = goal - hip
    d = max(min(v.length, a + b - 1e-4), abs(a - b) + 1e-4, 1e-4)
    x = v.normalized()
    bend = (knee - hip) - x * (knee - hip).dot(x)
    if bend.length < 1e-6:
        bend = (knee - hip).cross(UP).cross(x)
    w = bend.normalized()
    u = (a * a - b * b + d * d) / (2 * d)
    h = math.sqrt(max(a * a - u * u, 0.0))
    return hip + x * u + w * h, hip + x * d


def reference_pose(s_arm, action):
    """The source's world bone rotations at the first frame of its standing clip: its rest is not always how it
    stands (the Quaternius wolf holds its tail 38 degrees lower in Idle than at rest), and the target's rest is a
    standing pose, so turns are measured from the standing pose."""
    s_mw = s_arm.matrix_world
    if action is None:
        return {b.name: (s_mw @ b.matrix_local).to_3x3().normalized() for b in s_arm.data.bones}
    s_arm.animation_data.action = action
    if action.slots and s_arm.animation_data.action_slot is None:
        s_arm.animation_data.action_slot = action.slots[0]
    bpy.context.scene.frame_set(int(action.frame_range[0]))
    return {pb.name: (s_mw @ pb.matrix).to_3x3().normalized() for pb in s_arm.pose.bones}


def retarget(t_arm, s_arm, mapping, t_pivot, s_pivot, hip_scale, src_action, name, legs, s_rest_rot):
    """legs: per leg, its target chain (top to bottom; the last bone's head is the ankle) and the source foot bone.
    When legs is not empty, each leg's upper two bones are turned (two-bone IK, keeping their bend) so the ankle
    stands as high above the floor as the source foot does, scaled like the hips: the world-delta pose alone puts the
    paws through the floor or in the air wherever the two animals' legs are proportioned differently."""
    scene = bpy.context.scene
    s_mw = s_arm.matrix_world
    s_pivot_rest = s_mw @ s_arm.data.bones[s_pivot].head_local
    order = hierarchy_order(t_arm)
    t_rest = {b.name: b.matrix_local.copy() for b in order}  # armature space == world (transforms applied)
    t_rel = {b.name: (t_rest[b.parent.name].inverted() @ t_rest[b.name]) if b.parent else t_rest[b.name] for b in order}
    t_pivot_rest = t_arm.data.bones[t_pivot].head_local.copy()
    root_name = order[0].name
    for leg in legs:
        leg["rest_ankle_z"] = t_rest[leg["chain"][-1]].translation.z
        leg["src_rest_z"] = (s_mw @ s_arm.data.bones[leg["source_foot"]].head_local).z

    s_arm.animation_data.action = src_action
    if src_action.slots and s_arm.animation_data.action_slot is None:
        s_arm.animation_data.action_slot = src_action.slots[0]
    start, end = src_action.frame_range
    steps = max(1, int(round(end - start)))
    frames = [start + (end - start) * i / steps for i in range(steps + 1)]

    def forward(world_rot, root_pos):
        posed = {}
        for b in order:
            n = b.name
            pos = root_pos if b.parent is None else (posed[b.parent.name] @ t_rel[n]).translation
            if n in world_rot:
                posed[n] = Matrix.Translation(pos) @ world_rot[n].to_4x4()
            else:
                posed[n] = posed[b.parent.name] @ t_rel[n] if b.parent else t_rest[n]
        return posed

    rot_keys = {b.name: [] for b in order}
    loc_keys = []
    prev = {}
    for f in frames:
        scene.frame_set(int(math.floor(f)), subframe=f - math.floor(f))
        pbs = s_arm.pose.bones
        world_rot = {}
        for tname, srcs in mapping.items():
            q = None
            for sname, w in srcs:
                cur = (s_mw @ pbs[sname].matrix).to_3x3().normalized()
                qs = (cur @ s_rest_rot[sname].inverted()).to_quaternion()
                q = qs if q is None else q.slerp(qs, w)
            world_rot[tname] = q.to_matrix() @ t_rest[tname].to_3x3()
        d_root = (world_rot[root_name] @ t_rest[root_name].to_3x3().inverted()) if root_name in world_rot else Matrix.Identity(3)
        world_rot.setdefault(root_name, t_rest[root_name].to_3x3())
        s_piv = s_mw @ pbs[s_pivot].head
        piv = t_pivot_rest + (s_piv - s_pivot_rest) * hip_scale
        root_pos = piv + d_root @ (t_rest[root_name].translation - t_pivot_rest)
        posed = forward(world_rot, root_pos)
        for leg in legs:
            c = leg["chain"]
            hip, knee = posed[c[0]].translation, posed[c[1]].translation
            mid = posed[c[2]].translation if len(c) > 3 else None   # a hind leg's hock, kept rigid to the ankle
            ankle = posed[c[-1]].translation
            src_z = (s_mw @ pbs[leg["source_foot"]].head).z
            goal_ankle = Vector((ankle.x, ankle.y, leg["rest_ankle_z"] + (src_z - leg["src_rest_z"]) * hip_scale))
            end_now = mid if mid is not None else ankle
            goal = goal_ankle - (ankle - end_now)
            a, b = (knee - hip).length, (end_now - knee).length
            new_knee, new_end = two_bone(hip, knee, end_now, goal, a, b)
            r1 = (knee - hip).rotation_difference(new_knee - hip).to_matrix()
            r2 = (r1 @ (end_now - knee)).rotation_difference(new_end - new_knee).to_matrix()
            world_rot[c[0]] = r1 @ world_rot.get(c[0], posed[c[0]].to_3x3())
            world_rot[c[1]] = r2 @ r1 @ world_rot.get(c[1], posed[c[1]].to_3x3())
        if legs:
            posed = forward(world_rot, root_pos)
        for b in order:
            n = b.name
            base = t_rest[n] if b.parent is None else posed[b.parent.name] @ t_rel[n]
            basis = base.inverted() @ posed[n]
            q = basis.to_quaternion().normalized()
            if n in prev and prev[n].dot(q) < 0:
                q.negate()
            prev[n] = q
            rot_keys[n].append(q)
            if n == root_name:
                loc_keys.append(basis.translation.copy())

    act = bpy.data.actions.new(name)
    act.use_fake_user = True
    slot = act.slots.new(id_type="OBJECT", name=t_arm.name)
    act.layers.new("Layer").strips.new(type="KEYFRAME")
    for n, qs in rot_keys.items():
        path = 'pose.bones["%s"].rotation_quaternion' % n
        for i in range(4):
            fcurve_set(act, slot, path, i, n, frames, [q[i] for q in qs])
    path = 'pose.bones["%s"].location' % root_name
    for i in range(3):
        fcurve_set(act, slot, path, i, root_name, frames, [v[i] for v in loc_keys])
    return act, slot, (frames[0], frames[-1])


def main():
    args = arguments()
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    report = {"rig": args.rig, "source": args.source, "output": args.output}

    # 1. The Tripo rig, facing -Y, feet on the floor, --height tall, transforms applied.
    t_arm, t_meshes, t_actions = import_glb(args.rig)
    for a in t_actions:
        bpy.data.actions.remove(a)
    if t_arm.animation_data:
        t_arm.animation_data_clear()
    for pb in t_arm.pose.bones:
        pb.matrix_basis = Matrix.Identity(4)
    turn = {"+X": -90, "-X": 90, "+Y": 180, "-Y": 0}[args.forward]
    rot = Matrix.Rotation(math.radians(turn), 4, "Z")
    bpy.context.view_layer.update()
    pts = [rot @ p for p in mesh_points(t_meshes)]
    lo = Vector([min(p[i] for p in pts) for i in range(3)])
    hi = Vector([max(p[i] for p in pts) for i in range(3)])
    k = args.height / (hi.z - lo.z)
    centre = Vector(((lo.x + hi.x) / 2, (lo.y + hi.y) / 2, lo.z))
    bake_transform(t_arm, t_meshes, Matrix.Scale(k, 4) @ Matrix.Translation(-centre) @ rot)
    for m in t_meshes:
        for mod in m.modifiers:
            if mod.type == "ARMATURE":
                mod.object = t_arm
        if m.data.shape_keys:
            m.shape_key_clear()
    report["scale"] = round(k, 4)
    report["triangles_before_budget"] = sum(len(q.vertices) - 2 for m in t_meshes for q in m.data.polygons)
    decimate(t_meshes, args.max_tris)

    # 2-3. Skeleton by shape, plain names, short leg mirrored.
    raw = read_tripo_skeleton(t_arm, t_meshes, args.midline)
    report["tripo_parts"] = raw
    plan, parts = rename_parts(t_arm, t_meshes, raw)
    report["renamed"] = plan
    report["leg_fixes"] = mirror_short_legs(t_arm, t_meshes, parts, args.rebuild)
    if args.mend_skin:
        report["skin_mended"] = own_skin(t_arm, t_meshes, [{"bones": parts["%s.%s" % (kind, side)], "style": "hang"}
                                                           for kind in ("front", "hind") for side in ("L", "R")])
    report["parts"] = parts
    t_arm.name = "Armature"
    t_arm.data.name = "Armature"
    for m in t_meshes:
        m.name = "Warg" if len(t_meshes) == 1 else m.name
    for pb in t_arm.pose.bones:
        pb.rotation_mode = "QUATERNION"

    # 4. The source animal: its clips, renamed aside so the baked clips can take their names.
    s_arm, s_meshes, s_actions = import_glb(args.source)
    s_arm.name = "SourceArmature"
    for a in s_actions:
        a.name = "SRC__" + a.name
    if s_arm.animation_data:
        s_arm.animation_data.action = None
        for track in list(s_arm.animation_data.nla_tracks):
            s_arm.animation_data.nla_tracks.remove(track)
    for pb in s_arm.pose.bones:
        pb.matrix_basis = Matrix.Identity(4)
    bpy.context.view_layer.update()
    s_cent = weight_centroids(s_arm, s_meshes)
    t_cent = weight_centroids(t_arm, t_meshes)
    mapping = build_map(t_arm, parts, t_cent, s_arm, s_cent, QUATERNIUS)
    report["bone_map"] = {t: " + ".join(n if w == 1.0 else "%s*%.2f" % (n, w) for n, w in srcs) for t, srcs in mapping.items()}
    s_pivot = QUATERNIUS["hips"]
    t_pivot = parts["pelvis"] or parts["root"]
    s_floor = min(p.z for p in mesh_points(s_meshes))
    s_hip = (s_arm.matrix_world @ s_arm.data.bones[s_pivot].head_local).z - s_floor
    t_hip = t_arm.data.bones[t_pivot].head_local.z
    hip_scale = t_hip / s_hip
    report["hip_heights"] = {"target": round(t_hip, 4), "source": round(s_hip, 4), "scale": round(hip_scale, 4)}
    for m in s_meshes:
        bpy.data.objects.remove(m)

    legs = []
    if not args.no_plant:
        for kind in ("front", "hind"):
            for side in ("L", "R"):
                chain = parts["%s.%s" % (kind, side)]
                if len(chain) >= 3:
                    legs.append({"chain": chain, "source_foot": QUATERNIUS["%s_foot" % kind][:-1] + side})
    ref_action = next((a for a in s_actions if a.name == "SRC__" + args.reference), None) if args.reference else None
    s_ref = reference_pose(s_arm, ref_action)
    report["reference"] = args.reference if ref_action else "rest"
    wanted = [c for c in args.clips.split(",") if c]
    clips = []
    t_arm.animation_data_create()
    for sa in sorted(s_actions, key=lambda a: a.name):
        name = sa.name[len("SRC__"):]
        if wanted and name not in wanted:
            continue
        act, slot, rng = retarget(t_arm, s_arm, mapping, t_pivot, s_pivot, hip_scale, sa, name, legs, s_ref)
        track = t_arm.animation_data.nla_tracks.new()
        track.name = name
        strip = track.strips.new(name, int(rng[0]), act)
        strip.action_slot = slot
        track.mute = True
        clips.append({"name": name, "frames": [round(rng[0], 3), round(rng[1], 3)]})
    report["clips"] = clips

    # Drop the source rig and its clips.
    bpy.data.objects.remove(s_arm)
    for a in s_actions:
        bpy.data.actions.remove(a)
    t_arm.animation_data.action = None
    for pb in t_arm.pose.bones:
        pb.matrix_basis = Matrix.Identity(4)
    for o in list(bpy.data.objects):
        if o != t_arm and o not in t_meshes:
            bpy.data.objects.remove(o)

    # 5. Texture down to --texture px, then one GLB.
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
    pts = mesh_points(t_meshes)
    lo = Vector([min(p[i] for p in pts) for i in range(3)])
    hi = Vector([max(p[i] for p in pts) for i in range(3)])
    report["dimensions_m"] = {"width_x": round(hi.x - lo.x, 3), "length_y": round(hi.y - lo.y, 3), "height_z": round(hi.z - lo.z, 3),
                              "floor_z": round(lo.z, 4)}
    report["triangles"] = sum(len(p.vertices) - 2 for m in t_meshes for p in m.data.polygons)
    report["bones"] = len(t_arm.data.bones)
    for ob in bpy.data.objects:
        ob.select_set(ob == t_arm or ob in t_meshes)
    # Keys are written as baked, not resampled: resampling snaps to whole frames and cuts a clip ending at 13.6
    # (Gallop) to 13, which leaves a hitch where the loop wraps.
    bpy.ops.export_scene.gltf(
        filepath=args.output, export_format="GLB", use_selection=True,
        export_apply=False, export_skins=True, export_def_bones=False, export_morph=False,
        export_animations=True, export_animation_mode="ACTIONS", export_force_sampling=False,
        export_frame_range=False, export_reset_pose_bones=True, export_yup=True,
        export_image_format="JPEG", export_jpeg_quality=85, export_materials="EXPORT")
    print("TRIPO_RETARGET " + json.dumps(report))


if __name__ == "__main__":
    main()
