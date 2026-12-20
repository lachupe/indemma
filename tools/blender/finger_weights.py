"""Give each finger's skin back to the finger it lies on, and set loose finger-tip end bones on the finger (Mixamo rigs).

    $BLENDER_BIN -b --factory-startup -P tools/blender/finger_weights.py -- --input body.glb --output fixed.glb
        [--hands Left,Right] [--fingers Index,Middle,Ring,Pinky,Thumb]

Tripo sometimes skins a fingertip to the finger beside it while the bones sit where they should (FEAT.661, pb10
2026-12-20: the right middle tip 36% and the ring tip 31% on their own bones), so that finger bends its neighbour.
Re-rigging the same mesh gives the same weights, so this fixes the weights instead: every vertex skinned to the
chosen fingers of a hand has that finger weight shared out by its distance to each finger's bone chain (fading over
a few millimetres, then smoothed over the mesh edges so touching fingers part gently), split between the two bones
of a joint near it, its other weights (the hand, the wrist) kept as they were. The end bones (...4) carry
no weight; one standing off the mesh (pb02's left thumb tip) is set in line with its finger.

Prints "FINGERS " with a JSON object: the vertices moved per hand and the end bones set.
"""
import os as _guard_os, sys as _guard_sys  # tools/write_guard.py: never over the input without --in-place
_guard_sys.path.insert(0, _guard_os.path.join(_guard_os.path.dirname(_guard_os.path.abspath(__file__)), ".."))
import write_guard  # noqa: E402
import argparse
import json
import math
import sys

import bpy
from mathutils import Vector
from mathutils.geometry import intersect_point_line

FINGERS = ("Thumb", "Index", "Middle", "Ring", "Pinky")
SIGMA = 0.004  # metres: how quickly a finger's pull fades with distance from its bones
SMOOTH = 4  # passes of smoothing over the mesh edges
BLEND = 0.2  # share of a segment either side of a joint where the two bones are blended


def arguments():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    p = argparse.ArgumentParser()
    p.add_argument("--input", required=True)
    p.add_argument("--output", required=True)
    p.add_argument("--hands", default="Left,Right")
    p.add_argument("--fingers", default=",".join(FINGERS))
    return write_guard.parse(p, argv)


def short(name):
    return name.split(":")[-1].replace("mixamorig_", "")


def main():
    a = arguments()
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=a.input)
    arm = next(o for o in bpy.data.objects if o.type == "ARMATURE")
    meshes = [o for o in bpy.data.objects if o.type == "MESH" and o.find_armature() == arm]
    bones = {short(b.name): b for b in arm.data.bones}
    world = arm.matrix_world
    report = {"moved": {}, "tips_set": []}
    for side in a.hands.split(","):
        chains = {}
        for f in a.fingers.split(","):
            names = ["%sHand%s%d" % (side, f, i) for i in range(1, 5)]
            if all(n in bones for n in names):
                chains[f] = [(n, world @ bones[n].head_local) for n in names]
        # an end bone with no vertex within 1 cm is set in line with the finger, as far past its last joint as the
        # last bone is long (it carries no weight, so only its place changes)
        verts = [o.matrix_world @ v.co for o in meshes for v in o.data.vertices]
        tips = []
        for f, c in chains.items():
            (n2, p2), (n3, p3), (n4, p4) = c[1], c[2], c[3]
            if min((q - p4).length for q in verts) > 0.01:
                p4 = p3 + (p3 - p2) * 0.9
                c[3] = (n4, p4)
                tips.append((n4, p4))
        weighted = {n for c in chains.values() for n, _ in c[:3]}
        moved = 0
        for o in meshes:
            groups = {g.index: short(g.name) for g in o.vertex_groups}
            by_name = {short(g.name): g for g in o.vertex_groups}
            for n in weighted:
                if n not in by_name:
                    by_name[n] = o.vertex_groups.new(name=n)
            totals, shares = {}, {}
            for v in o.data.vertices:
                finger = [g.weight for g in v.groups if groups.get(g.group) in weighted]
                if sum(finger) <= 0.001:
                    continue
                totals[v.index] = sum(finger)
                p = o.matrix_world @ v.co
                per = {}
                for f, c in chains.items():
                    best = None
                    for i in range(3):
                        (n0, p0), (n1, p1) = c[i], c[i + 1]
                        _, t = intersect_point_line(p, p0, p1)
                        t = min(max(t, 0.0), 1.0)
                        d = (p - (p0 + (p1 - p0) * t)).length
                        if best is None or d < best[0]:
                            best = (d, i, t)
                    d, i, t = best
                    split = {c[i][0]: 1.0}
                    if t < BLEND and i > 0:
                        k = 0.5 + 0.5 * t / BLEND
                        split = {c[i][0]: k, c[i - 1][0]: 1 - k}
                    elif t > 1 - BLEND and i < 2:
                        k = 0.5 + 0.5 * (1 - t) / BLEND
                        split = {c[i][0]: k, c[i + 1][0]: 1 - k}
                    per[f] = (math.exp(-(d / SIGMA) ** 2), split)
                norm = sum(w for w, _ in per.values()) or 1.0
                share = {}
                for w, split in per.values():
                    for n, k in split.items():
                        share[n] = share.get(n, 0) + k * w / norm
                if sum(share.values()) < 1e-6:
                    f = min(per, key=lambda f: -per[f][0])
                    share = dict(per[f][1])
                shares[v.index] = share
            # smooth the shares over the mesh edges among these vertices, so neighbouring fingers part gently; copies
            # of one point split at a texture seam are one node, or the skin tears open along the seams
            key = {i: tuple(round(c, 4) for c in o.data.vertices[i].co) for i in shares}
            members = {}
            for i, k in key.items():
                members.setdefault(k, []).append(i)
            node = {}
            for k, ids in members.items():
                acc = {}
                for i in ids:
                    for n, x in shares[i].items():
                        acc[n] = acc.get(n, 0) + x / len(ids)
                node[k] = acc
            near = {k: set() for k in node}
            for e in o.data.edges:
                x, y = e.vertices
                if x in key and y in key and key[x] != key[y]:
                    near[key[x]].add(key[y])
                    near[key[y]].add(key[x])
            for _ in range(SMOOTH):
                nxt = {}
                for k, sh in node.items():
                    acc = {n: 0.5 * x for n, x in sh.items()} if near[k] else dict(sh)
                    for j in near[k]:
                        for n, x in node[j].items():
                            acc[n] = acc.get(n, 0) + 0.5 * x / len(near[k])
                    tot = sum(acc.values()) or 1.0
                    nxt[k] = {n: x / tot for n, x in acc.items() if x / tot > 0.01}
                node = nxt
            shares = {i: node[key[i]] for i in shares}
            totals = {i: sum(totals[j] for j in members[key[i]]) / len(members[key[i]]) for i in shares}
            for i, sh in shares.items():
                v = o.data.vertices[i]
                old = {groups[g.group]: g.weight for g in v.groups if groups.get(g.group) in weighted}
                new = {n: totals[i] * k for n, k in sh.items()}
                if all(abs(old.get(n, 0) - new.get(n, 0)) < 0.02 for n in set(old) | set(new)):
                    continue
                for n in old:
                    by_name[n].remove([i])
                for n, w in new.items():
                    by_name[n].add([i], w, "REPLACE")
                moved += 1
        report["moved"][side] = moved
        if tips:
            bpy.context.view_layer.objects.active = arm
            bpy.ops.object.mode_set(mode="EDIT")
            inv = world.inverted()
            for n, p in tips:
                eb = next(b for b in arm.data.edit_bones if short(b.name) == n)
                length = (eb.tail - eb.head).length
                direction = (eb.tail - eb.head).normalized()
                eb.head = inv @ p
                eb.tail = eb.head + direction * length
                report["tips_set"].append(n)
            bpy.ops.object.mode_set(mode="OBJECT")
    bpy.ops.export_scene.gltf(filepath=a.output, export_format="GLB", export_skins=True, export_animations=False)
    print("FINGERS " + json.dumps(report))


if __name__ == "__main__":
    main()
