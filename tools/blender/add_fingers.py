"""Give a Mixamo-named biped rig without finger bones its forty finger bones, read from the mesh's own open hands.

    $BLENDER_BIN -b --factory-startup -P tools/blender/add_fingers.py -- --input rigged.glb --output fingers.glb

Meshy's rig stops at the hand (FEAT.662, 2027-01-01). The five fingers are found as the five farthest ends of the hand
over its surface, each finger's middle line from its slices, and the bones get Mixamo's names, which
RetargetedBody.MIXAMO_BONES knows. Needs open hands with the fingers apart; refused when five are not found.

Prints "FINGERS " with a JSON object: the length of each finger and the vertices it moves, per hand.
"""
import argparse
import heapq
import json
import os
import sys

import bpy
import numpy
from mathutils import Vector

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
import write_guard  # noqa: E402

PREFIX = "mixamorig:"
FINGERS = ("Index", "Middle", "Ring", "Pinky")
SLICES = 10
KNUCKLE_OF_HAND = 0.52
OPEN_FINGER = 0.72
JOINTS = (0.0, 0.46, 0.74, 1.0)
THUMB_JOINTS = (0.0, 0.52, 1.0)
BLEND = 0.18
SMOOTH = 3


def arguments():
    parser = argparse.ArgumentParser()
    parser.add_argument("--input", required=True)
    parser.add_argument("--output", required=True)
    return write_guard.parse(parser, sys.argv[sys.argv.index("--") + 1:])


def short(name):
    return name.split(":")[-1].replace("mixamorig_", "")


def welded(mesh_object):
    seen, node_of, places = {}, [], []
    for vertex in mesh_object.data.vertices:
        place = mesh_object.matrix_world @ vertex.co
        key = tuple(round(value, 4) for value in place)
        if key not in seen:
            seen[key] = len(places)
            places.append(place)
        node_of.append(seen[key])
    near = [set() for _ in places]
    for edge in mesh_object.data.edges:
        a, b = (node_of[index] for index in edge.vertices)
        if a != b:
            near[a].add(b)
            near[b].add(a)
    return node_of, numpy.array([tuple(place) for place in places]), near


def spread(places, near, inside, starts):
    reached = {start: 0.0 for start in starts}
    queue = [(0.0, start) for start in starts]
    while queue:
        distance, node = heapq.heappop(queue)
        if distance > reached[node]:
            continue
        for other in near[node]:
            if other not in inside:
                continue
            longer = distance + float(numpy.linalg.norm(places[node] - places[other]))
            if longer < reached.get(other, 1e9):
                reached[other] = longer
                heapq.heappush(queue, (longer, other))
    return reached


def parts(near, inside):
    left, found = set(inside), []
    while left:
        stack, part = [left.pop()], set()
        while stack:
            node = stack.pop()
            part.add(node)
            for other in near[node] & left:
                left.discard(other)
                stack.append(other)
        found.append(part)
    return found


def five_fingers(far, near, length):
    best = None
    for step in range(95, 20, -1):
        line = length * step / 100
        high = {node for node, distance in far.items() if distance > line}
        for part in parts(near, high):
            tip = max(part, key=far.get)
            if far[tip] - line < 0.12 * length:
                continue
            if best is None:
                best = {}
            if not any(other in part for other in best if other != tip):
                best[tip] = part
    return best or {}


def middle_line(part, far, places):
    low, high = min(far[node] for node in part), max(far[node] for node in part)
    line = []
    for index in range(SLICES):
        a, b = low + (high - low) * index / SLICES, low + (high - low) * (index + 1) / SLICES
        ring = [places[node] for node in part if a <= far[node] <= b]
        if ring:
            ring = numpy.array(ring)
            line.append((ring.min(axis=0) + ring.max(axis=0)) / 2)
    line.append(places[max(part, key=far.get)])
    return numpy.array(line)


def along(line, share):
    steps = numpy.linalg.norm(numpy.diff(line, axis=0), axis=1)
    goal = share * steps.sum()
    for index, step in enumerate(steps):
        if goal <= step or index == len(steps) - 1:
            return line[index] + (line[index + 1] - line[index]) * min(goal / max(step, 1e-9), 1.0)
        goal -= step


def thumb_chain(line, wrist):
    return [wrist + (line[0] - wrist) * 0.35] + [along(line, share) for share in THUMB_JOINTS]


def finger_chain(part, tip, wrist, places):
    end = places[tip]
    size = KNUCKLE_OF_HAND * float(numpy.linalg.norm(end - wrist))
    nodes = numpy.array([places[node] for node in sorted(part)])
    away = numpy.linalg.norm(nodes - end, axis=1)
    outer = nodes[away < size / 2]
    inward = numpy.linalg.svd(outer - outer.mean(axis=0))[2][0]
    if numpy.dot(outer.mean(axis=0) - end, inward) < 0:
        inward = -inward
    middle = (outer.min(axis=0) + outer.max(axis=0)) / 2
    points = [middle + inward * (numpy.dot(end - middle, inward) + size * (1 - share)) for share in JOINTS[:-1]]
    open_part = {node for node in part if numpy.dot(places[node] - end, inward) < OPEN_FINGER * size}
    return points + [end], open_part


def smooth_step(value):
    value = min(max(value, 0.0), 1.0)
    return value * value * (3 - 2 * value)


def shares_at(place, chain):
    best = None
    for index in range(3):
        a, b = chain[index], chain[index + 1]
        way = b - a
        share = float(numpy.dot(place - a, way) / numpy.dot(way, way))
        held = min(max(share, 0.0), 1.0)
        distance = float(numpy.linalg.norm(place - (a + way * held)))
        if best is None or distance < best[0]:
            best = (distance, index, share)
    _, index, share = best
    result = {index: 1.0}
    if share < BLEND and index > 0:
        own = 0.5 + 0.5 * max(share, 0.0) / BLEND
        result = {index: own, index - 1: 1 - own}
    elif share > 1 - BLEND and index < 2:
        own = 0.5 + 0.5 * max(1 - share, 0.0) / BLEND
        result = {index: own, index + 1: 1 - own}
    return result


def hand(side, armature, mesh_object, node_of, places, near):
    bones = {short(bone.name): bone for bone in armature.data.bones}
    world = armature.matrix_world
    wrist = numpy.array(world @ bones[side + "Hand"].head_local)
    elbow = numpy.array(world @ bones[side + "ForeArm"].head_local)
    way = (wrist - elbow) / numpy.linalg.norm(wrist - elbow)
    reach = numpy.linalg.norm(wrist - elbow)
    inside = {index for index, place in enumerate(places)
              if numpy.dot(place - wrist, way) > 0 and numpy.linalg.norm(place - wrist) < reach * 1.6}
    inside = max(parts(near, inside), key=lambda part: max(numpy.dot(places[node] - wrist, way) for node in part))
    edge = [node for node in inside if numpy.dot(places[node] - wrist, way) < 0.12 * reach]
    far = spread(places, near, inside, edge)
    found = five_fingers(far, near, max(far.values()))
    if len(found) != 5:
        sys.exit("add_fingers.py: %s hand shows %d fingers, not 5" % (side, len(found)))
    lines = {tip: middle_line(part, far, places) for tip, part in found.items()}
    thumb = min(lines, key=lambda tip: numpy.dot(lines[tip][0] - wrist, way))
    row = [tip for tip in lines if tip != thumb]
    ends = numpy.array([places[tip] for tip in row])
    across = numpy.linalg.svd(ends - ends.mean(axis=0))[2][0]
    if numpy.dot(ends.mean(axis=0) - places[thumb], across) < 0:
        across = -across
    row.sort(key=lambda tip: numpy.dot(places[tip], across))
    names = dict(zip([thumb] + row, ("Thumb",) + FINGERS, strict=True))
    chains = {"Thumb": thumb_chain(lines[thumb], wrist)}
    for tip in row:
        chains[names[tip]], found[tip] = finger_chain(found[tip], tip, wrist, places)
    weights = {}
    for tip, part in found.items():
        chain = chains[names[tip]]
        for node in part:
            weights[node] = {"%sHand%s%d" % (side, names[tip], index + 1): share
                             for index, share in shares_at(places[node], chain).items()}
    for node in inside - set(weights):
        near_by = min(chains, key=lambda name: numpy.linalg.norm(
            places[node] - (chains[name][0] + chains[name][1]) / 2))
        a, b = chains[near_by][0], chains[near_by][1]
        share = float(numpy.dot(places[node] - a, b - a) / numpy.dot(b - a, b - a))
        own = smooth_step((share + 0.15) / 0.75) * (0.6 if near_by == "Thumb" else 1.0)
        if own > 0.01:
            weights[node] = {"%sHand%s1" % (side, near_by): own}
    for _ in range(SMOOTH):
        after = {}
        for node in inside:
            total = {name: 0.5 * share for name, share in weights.get(node, {}).items()}
            around = near[node] & inside
            for other in around:
                for name, share in weights.get(other, {}).items():
                    total[name] = total.get(name, 0) + 0.5 * share / len(around)
            total = {name: share for name, share in total.items() if share > 0.01}
            if total:
                after[node] = total
        weights = after
    return chains, weights


def main():
    args = arguments()
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=args.input)
    armature = next(thing for thing in bpy.data.objects if thing.type == "ARMATURE")
    mesh_object = next(thing for thing in bpy.data.objects if thing.type == "MESH" and thing.find_armature() == armature)
    there = [bone.name for bone in armature.data.bones if short(bone.name).endswith(("HandIndex1", "HandThumb1"))]
    if there:
        sys.exit("add_fingers.py: %s has finger bones already: %s" % (args.input, ", ".join(there)))
    node_of, places, near = welded(mesh_object)
    hands = {side: hand(side, armature, mesh_object, node_of, places, near) for side in ("Left", "Right")}
    bpy.context.view_layer.objects.active = armature
    bpy.ops.object.mode_set(mode="EDIT")
    edit = armature.data.edit_bones
    back = armature.matrix_world.inverted()
    for side, (chains, _) in hands.items():
        old = next((bone for bone in edit if short(bone.name) == side + "HandMiddle4"), None)
        if old:
            edit.remove(old)
        palm = next(bone for bone in edit if short(bone.name) == side + "Hand")
        for finger, chain in chains.items():
            parent = palm
            points = [back @ Vector(point) for point in chain]
            points.append(points[3] + (points[3] - points[2]) * 0.4)
            for index in range(4):
                bone = edit.new("%s%sHand%s%d" % (PREFIX, side, finger, index + 1))
                bone.head, bone.tail = points[index], points[index + 1]
                bone.align_roll(palm.z_axis)
                bone.parent = parent
                parent = bone
    bpy.ops.object.mode_set(mode="OBJECT")
    groups = {short(group.name): group for group in mesh_object.vertex_groups}
    report = {}
    for side, (chains, weights) in hands.items():
        report[side] = {finger: round(float(numpy.linalg.norm(chain[3] - chain[0])), 3) for finger, chain in chains.items()}
        gone = groups.pop(side + "HandMiddle4", None)
        if gone:
            mesh_object.vertex_groups.remove(gone)
            groups = {short(group.name): group for group in mesh_object.vertex_groups}
        for name in {name for share in weights.values() for name in share}:
            groups[name] = mesh_object.vertex_groups.new(name=PREFIX + name)
        moved = 0
        for vertex in mesh_object.data.vertices:
            share = weights.get(node_of[vertex.index])
            if not share:
                continue
            total = sum(share.values())
            if total > 1:
                share = {name: value / total for name, value in share.items()}
            palm_share = max(0.0, 1 - sum(share.values()))
            for held in list(vertex.groups):
                mesh_object.vertex_groups[held.group].remove([vertex.index])
            for name, value in share.items():
                groups[name].add([vertex.index], value, "REPLACE")
            if palm_share > 0.001:
                groups[side + "Hand"].add([vertex.index], palm_share, "REPLACE")
            moved += 1
        report[side]["vertices"] = moved
    bpy.ops.export_scene.gltf(filepath=args.output, export_format="GLB", export_skins=True, export_animations=False)
    print("FINGERS " + json.dumps(report))


if __name__ == "__main__":
    main()
