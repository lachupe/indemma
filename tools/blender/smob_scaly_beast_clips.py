"""Animate the Tripo-rigged scaly beast (MUME super mob, a huge lizard-like beast) for Indemma: keyed clips, game export.

Run headless, at low priority (never opens a window):

    $BLENDER_BIN -b --factory-startup -P tools/blender/smob_scaly_beast_clips.py -- \
        --rig rigged.glb --output assets/creatures/tripo/Scaly_Beast_Tripo.glb [--height 2.5] [--texture 512] [--check]

The rig is Tripo's quadruped rig (v2.5) on the scaly beast: 104 joints, 52 of them unnamed "bone_*". Nothing here
trusts a name; the parts are read from the skeleton's shape and skin:

- forward: the end of the long side that holds the highest skin (the head on its raised neck). The 2026-10-06 model
  already faces glTF +Z (Blender -Y), so it is not turned.
- legs: bones whose subtree reaches the floor and that point mostly down and are long (thigh, upper arm); each runs
  down single-child to the first bone with several children (the foot); everything below is toes (talons). Front from
  hind by where they hang, left from right by the side. A front leg's parent is its shoulder bone; that bone's other
  children (Tripo's "Spine_6/bone_29" twin of the upper arm) follow the upper arm rigidly.
- spine: Root up to the bone the shoulders hang from; neck and head: the shoulders' sibling chain, followed by the most
  skin; its last bone is the jaw if its skin lies below its parent's (then the parent is the head).
- tail: the largest remaining branch of the pelvis (the bone the hind legs hang from), followed to its tip (18 bones,
  a coiled tail whose tip curls back down).
- extras (eye joints, 19 near-empty bones over the back): follow their parents.

Tripo leaked skin weights far from their bones (a talon of one forefoot pulls vertices of the other feet; the eye
joints pull skin on the back): weights farther than a limit from their bone are dropped first (repair_weights).

Clips are keyed on every bone, every frame, from a small pose model: the body turns about the hips, the spine, neck
and tail bend about axes of the rest pose, and the legs are placed by two-bone IK on a foot target (a hind leg keeps
its metatarsus at the foot's angle), the feet flat on the ground while planted and rolling over the ball of the foot
at the end of a step. Ground contact is measured on the skin itself (probe vertices skinned in Python exactly as the
armature deforms them): a foot whose skin would go below the ground is lifted, the tail comes to rest on the ground
like a rope (raised joint by joint where it would dip below its clearance, 4 cm, or 0 while it slams or lies dead),
the neck is raised if the head would go through, and while dead the trunk is set down onto its lowest skin. Walk and
Gallop are in place: planted feet slide back at the body's speed. No source animal's clips are used: the Quaternius
animals (Wolf, Bull, Horse...) are mammal gaits, the Frog has only Attack, Death, Idle and Jump (no walk), and the
warg retarget's leg finder expects one leaf per leg where this rig's feet branch into talons; a lizard's walk
(diagonal pairs, the trunk swinging side to side in a standing wave, the tail following) is keyed here.

Clips (exact names, the game binds by name): Idle, Walk, Gallop, Attack, Death, HitReact, TailSlap, ClawRake, Hiss.

Export: faces glTF +Z, feet on y=0, --height metres to the top of the head, transforms applied, texture scaled to
--texture px and stored as JPEG named Image_0, skinned mesh and armature only, one glTF animation per action, keys
written as baked (no resampling). --check measures, per clip, the feet's ground contact and the tail's clearance on
the deformed mesh (Blender's own armature deform); --trace adds per-frame lines.

Prints one line starting "SCALY_BEAST " with a JSON report.
"""

import argparse
import json
import math
import sys
from collections import defaultdict

import bpy
from mathutils import Matrix, Quaternion, Vector
import os

sys.path.append(os.path.dirname(os.path.abspath(__file__)) if "__file__" in globals() else os.path.join(os.getcwd(), "tools", "blender"))
from clip_kit import ease, env  # noqa: E402

FORWARD = Vector((0.0, -1.0, 0.0))  # Blender -Y is glTF +Z
LEFT = Vector((1.0, 0.0, 0.0))      # the animal's left when it faces -Y, +Z up
UP = Vector((0.0, 0.0, 1.0))
I = Quaternion()
TAU = 2 * math.pi
CHECK_TRACE = False


def arguments():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    p = argparse.ArgumentParser()
    p.add_argument("--rig", required=True, help="the Tripo rigged GLB")
    p.add_argument("--output", required=True)
    p.add_argument("--height", type=float, default=2.5, help="standing height, top of the head, metres")
    p.add_argument("--texture", type=int, default=512, help="largest side of the texture, px")
    p.add_argument("--fps", type=int, default=30)
    p.add_argument("--clips", default="", help="comma list: key only these clips (default: all)")
    p.add_argument("--check", action="store_true", help="measure feet and tail against the ground on the mesh")
    p.add_argument("--trace", action="store_true", help="with --check: print each foot's lowest point per frame")
    return p.parse_args(argv)


# ---------------------------------------------------------------- scene set-up

def import_rig(path):
    before = set(bpy.data.objects)
    acts = set(bpy.data.actions)
    bpy.ops.import_scene.gltf(filepath=path)
    new = [o for o in bpy.data.objects if o not in before]
    arm = next(o for o in new if o.type == "ARMATURE")
    meshes = [o for o in new if o.type == "MESH"
              and any(m.type == "ARMATURE" and m.object == arm for m in o.modifiers)]
    for o in new:  # Tripo's "Icosphere" bone-shape helper
        if o is not arm and o not in meshes:
            bpy.data.objects.remove(o)
    for a in [a for a in bpy.data.actions if a not in acts]:
        bpy.data.actions.remove(a)
    if arm.animation_data:
        arm.animation_data_clear()
    for pb in arm.pose.bones:
        pb.matrix_basis = Matrix.Identity(4)
    return arm, meshes


def mesh_points(meshes):
    return [m.matrix_world @ v.co for m in meshes for v in m.data.vertices]


def bounds(pts):
    return (Vector([min(p[i] for p in pts) for i in range(3)]), Vector([max(p[i] for p in pts) for i in range(3)]))


def bake_transform(arm, meshes, matrix):
    """Move the rig by matrix, then apply every transform so armature and meshes sit at identity."""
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


def find_forward(meshes):
    """The end of the long horizontal side that holds the highest skin (the head), as a Blender axis."""
    pts = mesh_points(meshes)
    lo, hi = bounds(pts)
    top = max(pts, key=lambda p: p.z)
    if hi.x - lo.x > hi.y - lo.y:
        return ("+X", Vector((1, 0, 0))) if top.x > (lo.x + hi.x) / 2 else ("-X", Vector((-1, 0, 0)))
    return ("+Y", Vector((0, 1, 0))) if top.y > (lo.y + hi.y) / 2 else ("-Y", Vector((0, -1, 0)))


def skin_by_bone(meshes, threshold=0.3):
    """bone -> list of world points of the vertices it moves with at least threshold weight."""
    out = defaultdict(list)
    for m in meshes:
        names = {g.index: g.name for g in m.vertex_groups}
        for v in m.data.vertices:
            p = m.matrix_world @ v.co
            for g in v.groups:
                if g.weight >= threshold:
                    out[names[g.group]].append(p)
    return out


# ---------------------------------------------------------------- reading the skeleton

def subtree(b):
    yield b
    for c in b.children:
        yield from subtree(c)


def find_parts(arm, meshes):
    bones = arm.data.bones
    skin = skin_by_bone(meshes)
    lo, hi = bounds(mesh_points(meshes))
    h = hi.z - lo.z
    root = next(b for b in bones if b.parent is None)

    def sub_low(b):
        return min(min(x.head_local.z, x.tail_local.z) for x in subtree(b))

    def is_leg_top(b):
        v = b.tail_local - b.head_local
        return (sub_low(b) < lo.z + 0.12 * h and v.length > 0.2 * h and -v.z > 0.6 * v.length
                and b.head_local.z > lo.z + 0.4 * h)

    tops = [b for b in bones if is_leg_top(b) and not (b.parent and is_leg_top(b.parent))]
    if len(tops) != 4:
        raise SystemExit("expected four leg tops, found %s" % [b.name for b in tops])
    tops.sort(key=lambda b: b.head_local.dot(FORWARD), reverse=True)
    legs = {}
    for kind, pair in (("front", tops[:2]), ("hind", tops[2:])):
        for top in pair:
            side = "L" if top.head_local.dot(LEFT) > 0 else "R"
            chain, b = [top], top
            while len(b.children) == 1:
                b = b.children[0]
                chain.append(b)
            if len(b.children) < 2:
                raise SystemExit("leg %s does not end in toes" % top.name)
            toes = [x.name for c in b.children for x in subtree(c)]
            toe_roots = [c.name for c in b.children]
            legs["%s.%s" % (kind, side)] = {"chain": [x.name for x in chain], "toes": toes, "toe_roots": toe_roots,
                                           "parent": top.parent.name}
    # front legs: the parent is a shoulder bone; its other children are twins of the upper leg
    twins = {}
    for key in ("front.L", "front.R"):
        sh = bones[legs[key]["parent"]]
        legs[key]["shoulder"] = sh.name
        for c in sh.children:
            if c.name != legs[key]["chain"][0]:
                for x in subtree(c):
                    twins[x.name] = legs[key]["chain"][0]
    chest = bones[legs["front.L"]["shoulder"]].parent
    spine = []
    b = chest
    while b is not None:
        spine.insert(0, b.name)
        b = b.parent
    used = set(spine) | {n for leg in legs.values() for n in leg["chain"] + leg["toes"]} | set(twins)
    used |= {legs[k]["shoulder"] for k in ("front.L", "front.R")}

    def skin_count(x):
        return sum(len(skin.get(y.name, [])) for y in subtree(x))

    # neck and head: the chest's child that is not a shoulder, followed by the most skin
    neck = []
    kids = [c for c in chest.children if c.name not in used]
    while kids:
        c = max(kids, key=skin_count)
        neck.append(c.name)
        kids = [k for k in c.children if skin_count(k) > 0]

    def centre(n):
        s = skin.get(n, [])
        return sum(s, Vector()) / len(s) if s else (bones[n].head_local + bones[n].tail_local) / 2

    jaw = None
    if len(neck) >= 2 and centre(neck[-1]).z < centre(neck[-2]).z:
        jaw = neck.pop()
    head = neck.pop()
    used |= set(neck) | {head} | ({jaw} if jaw else set())
    # tail: the largest remaining branch of the bone the hind legs hang from (the pelvis), to its tip
    pelvis = bones[legs["hind.L"]["parent"]]
    rest = [c for c in pelvis.children if c.name not in used]
    start = max(rest, key=lambda c: len(list(subtree(c))))
    tail = [start.name]
    b = start
    while b.children:
        b = max(b.children, key=lambda c: len(list(subtree(c))))
        tail.append(b.name)
    used |= set(tail)
    extras = [b.name for b in bones if b.name not in used]
    return {"root": root.name, "spine": spine, "neck": neck, "head": head, "jaw": jaw, "tail": tail,
            "legs": legs, "twins": twins, "extras": extras}


def repair_weights(arm, meshes, parts, height):
    """Drop skin weights Tripo leaked far from their bones: a talon bone of one foot pulls vertices of the other
    feet (up to 0.95, 1.5 m away on the 2026-10-06 model), the eye joints pull skin on the back. A weight on a toe
    bone farther than 0.12 x height from the bone, or on any other leg bone or a helper bone (eyes, back) farther
    than 0.23 x height, is removed and the vertex's other weights renormalised; a vertex left with nothing takes its
    nearest trunk, neck or tail bone."""
    bones = arm.data.bones
    toes = {n for leg in parts["legs"].values() for n in leg["toes"]}
    limbs = {n for leg in parts["legs"].values() for n in leg["chain"]} | set(parts["twins"])
    limbs |= {leg["shoulder"] for k, leg in parts["legs"].items() if "shoulder" in leg}
    helpers = set(parts["extras"])
    core = parts["spine"] + parts["neck"] + [parts["head"]] + ([parts["jaw"]] if parts["jaw"] else []) + parts["tail"]

    def dist(p, n):
        a, c = bones[n].head_local, bones[n].tail_local
        d = c - a
        t = max(0.0, min(1.0, (p - a).dot(d) / max(d.length_squared, 1e-12)))
        return (p - (a + d * t)).length

    removed, orphans = defaultdict(int), 0
    for m in meshes:
        names = {g.index: g.name for g in m.vertex_groups}
        for v in m.data.vertices:
            p = m.matrix_world @ v.co
            drop = []
            for g in v.groups:
                n = names[g.group]
                limit = 0.12 if n in toes else (0.23 if n in limbs or n in helpers else None)
                if limit is not None and g.weight > 0 and dist(p, n) > limit * height:
                    drop.append(n)
            if not drop:
                continue
            keep = {names[g.group]: g.weight for g in v.groups if names[g.group] not in drop and g.weight > 0}
            for n in drop:
                m.vertex_groups[n].remove([v.index])
                removed[n] += 1
            total = sum(keep.values())
            if total <= 1e-6:
                n = min(core, key=lambda c: dist(p, c))
                keep = {n: 1.0}
                total = 1.0
                orphans += 1
            for n, w in keep.items():
                if n not in m.vertex_groups:
                    m.vertex_groups.new(name=n)
                m.vertex_groups[n].add([v.index], w / total, "REPLACE")
    return {"removed": dict(sorted(removed.items(), key=lambda x: -x[1])), "vertices_reassigned": orphans}


# ---------------------------------------------------------------- the pose model

def hierarchy_order(arm):
    out = []

    def walk(b):
        out.append(b.name)
        for c in b.children:
            walk(c)
    for b in arm.data.bones:
        if b.parent is None:
            walk(b)
    return out


def rot(axis, deg):
    return Quaternion(axis, math.radians(deg))


class Rig:
    def __init__(self, arm, meshes, parts):
        self.arm, self.meshes, self.parts = arm, meshes, parts
        bones = arm.data.bones
        self.order = hierarchy_order(arm)
        self.parent = {n: (bones[n].parent.name if bones[n].parent else None) for n in self.order}
        self.rest = {n: bones[n].matrix_local.copy() for n in self.order}
        self.rest_rot = {n: self.rest[n].to_3x3() for n in self.order}
        self.rel = {n: (self.rest[self.parent[n]].inverted() @ self.rest[n]) if self.parent[n] else self.rest[n]
                    for n in self.order}
        self.head = {n: bones[n].head_local.copy() for n in self.order}
        self.tail_pt = {n: bones[n].tail_local.copy() for n in self.order}
        legs = parts["legs"]
        self.pivot = (self.head[legs["hind.L"]["chain"][0]] + self.head[legs["hind.R"]["chain"][0]]) / 2
        self.hip_h = self.pivot.z
        pts = mesh_points(meshes)
        lo, hi = bounds(pts)
        self.size = hi - lo
        skin = skin_by_bone(meshes, 0.5)
        self.under = {}
        for n in self.order:
            s = skin.get(n)
            if s:
                self.under[n] = min(self.head[n].z, self.tail_pt[n].z) - min(p.z for p in s)
        self.legs = {}
        for key, leg in legs.items():
            ch = leg["chain"]
            foot = ch[-1]
            ball = sum((self.head[t] for t in leg["toe_roots"]), Vector()) / len(leg["toe_roots"])
            ball.z = min(self.head[t].z for t in leg["toe_roots"])
            d = {"key": key, "chain": ch, "upper": ch[0], "lower": ch[1], "meta": ch[2] if len(ch) == 4 else None,
                 "foot": foot, "toes": leg["toes"], "toe_roots": leg["toe_roots"], "ball": ball,
                 "ankle": self.head[foot].copy(), "side": 1.0 if key.endswith(".L") else -1.0,
                 "front": key.startswith("front")}
            end = d["meta"] or foot
            d["a"] = (self.head[ch[1]] - self.head[ch[0]]).length
            d["b"] = (self.head[end] - self.head[ch[1]]).length
            d["meta_vec"] = (self.head[foot] - self.head[d["meta"]]) if d["meta"] else Vector()
            self.legs[key] = d
        self.twins = parts["twins"]
        self.rest_inv = {n: self.rest[n].inverted() for n in self.order}
        # skin probes: rest vertices with their weights, posed exactly as the armature deforms them
        probes = make_probes(meshes, parts, self)
        self.foot_probe, self.tail_probe, self.body_probe, self.head_probe = probes
        for key, L in self.legs.items():
            L["rest_low"] = probe_low(self, self.rest, self.foot_probe[key])


def make_probes(meshes, parts, rig):
    """Vertices for ground checks, each (rest point, [(bone, weight)...]) with weights normalised: per leg its low
    skin (below 0.3 m at rest, mostly on that leg); the tail's skin (every second vertex); the trunk, neck and head
    skin (every third vertex), split into the trunk's and the neck and head's."""
    feet = {k: [] for k in parts["legs"]}
    owner = {}
    for k, leg in parts["legs"].items():
        for n in leg["chain"] + leg["toes"]:
            owner[n] = k
    for twin, upper in parts["twins"].items():
        owner[twin] = owner[upper]
    for k, leg in parts["legs"].items():
        if "shoulder" in leg:
            owner[leg["shoulder"]] = k
    tail = set(parts["tail"])
    headset = set(parts["neck"]) | {parts["head"]} | ({parts["jaw"]} if parts["jaw"] else set())
    for n in parts["extras"]:
        b = rig.arm.data.bones[n]
        while b.parent is not None and b.name not in headset:
            b = b.parent
        if b.name in headset:
            headset.add(n)
    tail_vs, body_vs, head_vs = [], [], []
    for m in meshes:
        names = {g.index: g.name for g in m.vertex_groups}
        for v in m.data.vertices:
            gs = [(names[g.group], g.weight) for g in v.groups if g.weight > 0 and names[g.group] in rig.rest]
            tot = sum(w for _, w in gs)
            if tot <= 0:
                continue
            gs = [(n, w / tot) for n, w in gs]
            co = m.matrix_world @ v.co
            share = defaultdict(float)
            for n, w in gs:
                share[owner.get(n, "tail" if n in tail else ("head" if n in headset else "body"))] += w
            top = max(share, key=share.get)
            if top in feet:
                if co.z < 0.3:
                    feet[top].append((co, gs))
            elif top == "tail":
                if v.index % 2 == 0:
                    tail_vs.append((co, gs))
            elif top == "head":
                if v.index % 2 == 0:
                    head_vs.append((co, gs))
            elif v.index % 3 == 0:
                body_vs.append((co, gs))
    return feet, tail_vs, body_vs, head_vs


def probe_low(rig, M, probe, which=False):
    """The lowest point of these vertices, skinned on the posed bones (linear blend, as the armature does)."""
    S = {}
    low, at = 1e9, None
    for co, gs in probe:
        p = Vector()
        for n, w in gs:
            m = S.get(n)
            if m is None:
                m = S[n] = M[n] @ rig.rest_inv[n]
            p += (m @ co) * w
        if p.z < low:
            low, at = p.z, (co, gs)
    return (low, at) if which else low


class Pose:
    def __init__(self):
        self.off = Vector()            # body offset, world metres
        self.bend = {}                 # bone -> Quaternion about rest axes, relative to its parent
        self.feet = {}                 # leg key -> Foot
        self.free = set()              # legs posed by bends alone (no IK)
        self.splay = {}                # leg key -> outward push of the knee/elbow bend, metres
        self.tail_clear = 0.04         # metres the tail skin keeps above the ground
        self.tail_lift = 0.0           # extra raise of the tail root found by the clamp, degrees
        self.ground = 0.0              # 0..1: how far the lowest body skin is set onto the ground
        self.head_clear = 0.05         # metres the head and neck skin keep above the ground (raised at the neck)

    def turn(self, bone, axis, deg):
        if abs(deg) > 1e-7:
            self.bend[bone] = rot(axis, deg) @ self.bend.get(bone, I)

    def spread(self, bones, axis, total, weights=None):
        w = weights or [1.0] * len(bones)
        s = sum(w)
        for b, k in zip(bones, w):
            self.turn(b, axis, total * k / s)


class Foot:
    def __init__(self, ball=None, roll=0.0, toe=0.0, yaw=0.0):
        self.ball = ball if ball is not None else Vector()  # offset of the ball of the foot from rest, world
        self.roll = roll   # degrees about the lateral axis through the ball; + lifts the heel (top tips forward)
        self.toe = toe     # degrees the toes point down (+) or up (-) from flat, in the world (not with the roll)
        self.yaw = yaw     # degrees the foot turns about the vertical


def fk(rig, pose, world):
    D, M = {}, {}
    for n in rig.order:
        p = rig.parent[n]
        if p is None:
            q = pose.bend.get(n, I)
            D[n] = q
            pos = rig.pivot + pose.off + q @ (rig.head[n] - rig.pivot)
        else:
            D[n] = world[n] if n in world else D[p] @ pose.bend.get(n, I)
            pos = (M[p] @ rig.rel[n]).translation
        M[n] = Matrix.Translation(pos) @ (D[n].to_matrix() @ rig.rest_rot[n]).to_4x4()
    return D, M


def two_bone(hip, knee, goal, a, b):
    """Where the knee goes so the end reaches goal, bending in the plane and the way of knee."""
    v = goal - hip
    d = max(min(v.length, a + b - 1e-5), abs(a - b) + 1e-5, 1e-5)
    x = v.normalized()
    bend = (knee - hip) - x * (knee - hip).dot(x)
    if bend.length < 1e-7:
        bend = UP.cross(x).cross(x)
    w = bend.normalized()
    u = (a * a - b * b + d * d) / (2 * d)
    hh = math.sqrt(max(a * a - u * u, 0.0))
    return hip + x * u + w * hh, hip + x * d


def place_legs(rig, pose, D, M, raise_by):
    """World rotations of the IK legs' bones for their foot targets (raised by raise_by[key])."""
    world, shortfall = {}, {}
    for key, L in rig.legs.items():
        if key in pose.free:
            continue
        f = pose.feet.get(key) or Foot()
        r = rot(UP, f.yaw) @ rot(LEFT, f.roll)
        ball = L["ball"] + f.ball + UP * raise_by.get(key, 0.0)
        ankle_goal = ball + r @ (L["ankle"] - L["ball"])
        end_goal = ankle_goal - r @ L["meta_vec"] if L["meta"] else ankle_goal
        hip = M[L["upper"]].translation
        knee0 = M[L["lower"]].translation + LEFT * L["side"] * pose.splay.get(key, 0.0)
        new_knee, new_end = two_bone(hip, knee0, end_goal, L["a"], L["b"])
        shortfall[key] = (new_end - end_goal).length
        Dup0 = D[L["upper"]]
        v0 = Dup0 @ (rig.head[L["lower"]] - rig.head[L["upper"]])
        Dup = v0.rotation_difference(new_knee - hip) @ Dup0
        end_name = L["meta"] or L["foot"]
        v1 = Dup @ (rig.head[end_name] - rig.head[L["lower"]])
        world[L["upper"]] = Dup
        world[L["lower"]] = v1.rotation_difference(new_end - new_knee) @ Dup
        if L["meta"]:
            world[L["meta"]] = r
        world[L["foot"]] = r
        for t in L["toe_roots"]:
            world[t] = rot(UP, f.yaw) @ rot(LEFT, f.toe)
        for t in L["toes"]:
            if t not in L["toe_roots"]:
                pose.bend[t] = rot(LEFT, max(0.0, f.toe - f.roll) * 0.4)
    for twin, upper in rig.twins.items():
        if upper in world:
            world[twin] = world[upper]
    return world, shortfall


def solve(rig, pose):
    """Posed world matrices of every bone: IK legs whose feet never go through the ground, the tail kept off it.
    pose.ground (0..1) sets the body down: its lowest trunk skin is moved that share of the way to the ground (used
    while it lies dead)."""
    D, M = fk(rig, pose, {})
    if pose.ground > 0:
        pose.off = pose.off + UP * (-probe_low(rig, M, rig.body_probe) * pose.ground)
        D, M = fk(rig, pose, {})
    raise_by = defaultdict(float)
    for _ in range(4):
        world, shortfall = place_legs(rig, pose, D, M, raise_by)
        D2, M2 = fk(rig, pose, world)
        moved = False
        for key, L in rig.legs.items():
            if key in pose.free:
                continue
            low = probe_low(rig, M2, rig.foot_probe[key])
            floor = min(0.0, L["rest_low"])
            if low < floor - 0.002:
                raise_by[key] += floor - low
                moved = True
        if not moved:
            break
    D, M = D2, M2
    # the tail comes to rest on the ground like a rope: from the root out, a joint whose skin would dip below the
    # clearance is raised to it by turning the bone before it up and the bone after it back down by as much (the
    # rest keeps its heading and is checked in turn); then any skin still below (the barbs, the coil's underside)
    # lifts the tail a little more just before it
    tail = rig.parts["tail"]
    index = {n: i for i, n in enumerate(tail)}

    def raise_bone(bone, axis_world, deg):
        parent = rig.parent[bone]
        axis_rest = D[parent].inverted() @ axis_world.normalized()
        pose.bend[bone] = Quaternion(axis_rest, math.radians(deg)) @ pose.bend.get(bone, I)
        pose.tail_lift = max(pose.tail_lift, deg)

    for i in range(1, len(tail)):
        prev, cur = tail[i - 1], tail[i]
        target = pose.tail_clear + min(max(rig.under.get(cur, 0.0), 0.0), 0.15)
        h, j = M[prev].translation, M[cur].translation
        if j.z >= target - 1e-4:
            continue
        v = j - h
        axis = v.cross(UP)
        if axis.length < 1e-6:
            continue
        now = math.asin(max(-1.0, min(1.0, v.z / v.length)))
        want = math.asin(max(-1.0, min(1.0, (target - h.z) / v.length)))
        deg = math.degrees(want - now) + 0.2
        raise_bone(prev, axis, deg)
        D, M = fk(rig, pose, world)
        raise_bone(cur, axis, -deg)          # the rest of the tail keeps its heading, so it can lie along the ground
        D, M = fk(rig, pose, world)
    for _ in range(30):
        low, at = probe_low(rig, M, rig.tail_probe, True)
        deficit = pose.tail_clear - low
        if deficit <= 1e-4:
            break
        co, gs = at
        k = index.get(max(gs, key=lambda g: g[1])[0], 0)
        bone = tail[max(0, k - 1)]
        p = sum(((M[n] @ rig.rest_inv[n]) @ co * w for n, w in gs), Vector())
        v = p - M[bone].translation
        flat = max(math.hypot(v.x, v.y), 0.15)
        axis = v.cross(UP) if v.cross(UP).length > 1e-6 else LEFT.copy()
        raise_bone(bone, axis, math.degrees(math.atan2(deficit, flat)) + 0.2)
        D, M = fk(rig, pose, world)
    # the head: raise the neck at its root while the head or neck dips below its clearance
    neck0 = rig.parts["neck"][0]
    for _ in range(8):
        deficit = pose.head_clear - probe_low(rig, M, rig.head_probe)
        if deficit <= 1e-4:
            break
        deg = math.degrees(math.atan2(deficit, 0.25 * rig.size.y)) * 1.1 + 0.2
        pose.turn(neck0, LEFT, -deg)
        D, M = fk(rig, pose, world)
    return M, shortfall


# ---------------------------------------------------------------- clip helpers

class Body:
    """Named handles on the beast's parts, sizes in metres from its own proportions."""

    def __init__(self, rig):
        p = rig.parts
        self.rig = rig
        self.root = p["root"]
        self.trunk = p["spine"][2:] if len(p["spine"]) > 3 else p["spine"][1:]   # bends between hips and chest
        self.neck = p["neck"]
        self.head = p["head"]
        self.jaw = p["jaw"]
        self.tail = p["tail"]
        self.H = rig.hip_h
        n = len(self.tail)
        # the coil: how each tail bone turns from its parent at rest (to unwind it)
        self.coil = [I]
        for i in range(1, n):
            a = rig.tail_pt[self.tail[i - 1]] - rig.head[self.tail[i - 1]]
            b = rig.tail_pt[self.tail[i]] - rig.head[self.tail[i]]
            self.coil.append(b.rotation_difference(a))

    def move(self, pose, side=0.0, fwd=0.0, up=0.0):
        pose.off = pose.off + LEFT * side + FORWARD * fwd + UP * up

    def turn_body(self, pose, yaw=0.0, pitch=0.0, roll=0.0):
        """the whole body about the hips: yaw + turns left, pitch + raises the nose, roll + lifts the right side"""
        pose.turn(self.root, FORWARD, roll)
        pose.turn(self.root, LEFT, -pitch)
        pose.turn(self.root, UP, yaw)

    def bend_trunk(self, pose, yaw=0.0, pitch=0.0, roll=0.0):
        pose.spread(self.trunk, UP, yaw)
        pose.spread(self.trunk, LEFT, -pitch)
        pose.spread(self.trunk, FORWARD, roll)

    def bend_neck(self, pose, yaw=0.0, pitch=0.0, roll=0.0, weights=None):
        """pitch + raises the neck"""
        pose.spread(self.neck, UP, yaw, weights)
        pose.spread(self.neck, LEFT, -pitch, weights)
        pose.spread(self.neck, FORWARD, roll, weights)

    def turn_head(self, pose, yaw=0.0, pitch=0.0, roll=0.0, jaw=0.0):
        pose.turn(self.head, FORWARD, roll)
        pose.turn(self.head, LEFT, -pitch)
        pose.turn(self.head, UP, yaw)
        if self.jaw:
            pose.turn(self.jaw, LEFT, jaw)

    def bend_tail(self, pose, fn, uncoil=0.0):
        """fn(u) -> (yaw, lift) degrees for the bone at place u (0 root .. 1 tip); + yaw swings the tip to the
        beast's left, + lift raises it. uncoil 0..1 unwinds the rest coil."""
        n = len(self.tail)
        for i, b in enumerate(self.tail):
            u = i / max(1, n - 1)
            yaw, lift = fn(u)
            if uncoil and i:
                pose.bend[b] = I.slerp(self.coil[i], uncoil) @ pose.bend.get(b, I)
            pose.turn(b, LEFT, lift)
            pose.turn(b, UP, -yaw)


def gait_foot(body, phase, duty, step, lift, front, roll_end=28.0, curl_swing=25.0):
    """A foot of an in-place gait at its own phase 0..1 (0: touch-down, reaching forward)."""
    p = phase % 1.0
    if p < duty:
        s = p / duty
        fwd = step * (0.5 - s)
        up = 0.0
        roll = roll_end * ease((s - 0.72) / 0.28, "in")
        toe = 0.0                                    # toes stay flat on the ground while the heel lifts
    else:
        s = (p - duty) / (1 - duty)
        fwd = step * (-0.5 + ease(s))
        up = lift * math.sin(math.pi * min(1.0, s * 1.08)) ** 1.2 if s < 0.93 else 0.0
        roll = roll_end * (1 - ease(s / 0.55)) - 8.0 * math.sin(math.pi * s) * (1 if front else 0.6)
        toe = (roll + curl_swing * math.sin(math.pi * s)) * ease(s / 0.25)   # talons hang, then flatten to land
    return Foot(ball=FORWARD * fwd + UP * up, roll=roll, toe=toe)


def lizard_gait(body, pose, t, period, duty, step, lift, phases, sway, bob, low, splay, tail_amp, neck_lift=0.0,
                head_drop=0.0, uncoil=0.0):
    w = TAU * t / period
    H = body.H
    for key, ph in phases.items():
        pose.feet[key] = gait_foot(body, t / period + ph, duty, step * H, lift * H, key.startswith("front"))
        pose.splay[key] = splay * H
    # lateral undulation: pelvis and chest yaw against each other, in step with the diagonal pairs
    # (left fore reaching forward = shoulders turned right)
    chest = -sway * math.cos(w)
    pelvis = sway * math.cos(w - 0.35)
    body.turn_body(pose, yaw=pelvis, roll=0.25 * sway * math.sin(w))
    body.bend_trunk(pose, yaw=chest - pelvis, pitch=1.0 * math.cos(2 * w))
    body.move(pose, side=0.012 * H * math.sin(w), up=-low * H + bob * H * math.cos(2 * w - 0.6))
    body.bend_neck(pose, yaw=-0.85 * chest, pitch=neck_lift + 2.0 * math.cos(2 * w + 0.4))
    body.turn_head(pose, yaw=0.1 * chest, pitch=-head_drop - 1.5 * math.cos(2 * w + 0.9), jaw=2.0)
    body.bend_tail(pose, lambda u: (tail_amp * (0.35 + u) * math.sin(w - 1.1 - 2.6 * u), 1.0 * (1 - u)),
                   uncoil=uncoil)
    pose.turn(body.tail[0], UP, -0.7 * pelvis)   # the tail root holds against the hips' swing


# ---------------------------------------------------------------- the clips

def clip_idle(body, pose, t):
    """standing, breathing; the head weaves slowly on the long neck, the tail sways in a slow travelling wave"""
    w = TAU * t / 4.0
    H = body.H
    body.move(pose, side=0.01 * H * math.sin(w), up=0.006 * H * math.sin(2 * w))
    body.turn_body(pose, yaw=1.2 * math.sin(w + 0.5), roll=0.8 * math.sin(w))
    body.bend_trunk(pose, pitch=0.8 * math.sin(2 * w), yaw=-2.0 * math.sin(w + 0.5))
    body.bend_neck(pose, yaw=12.0 * math.sin(w), pitch=4.0 + 5.0 * math.sin(2 * w + 0.7))
    body.turn_head(pose, yaw=4.0 * math.sin(w - 0.6), pitch=-3.0 * math.sin(2 * w + 0.7) - 2.0,
                   roll=3.0 * math.sin(w), jaw=2.0 + 2.0 * max(0.0, math.sin(2 * w)))
    body.bend_tail(pose, lambda u: (2.2 * (0.3 + u) * math.sin(w - 2.2 * u), 0.5 * (1 - u)))


def clip_walk(body, pose, t):
    """a lizard's walk: diagonal pairs, the trunk swinging side to side, low and heavy"""
    lizard_gait(body, pose, t, 1.6, duty=0.66, step=0.48, lift=0.12,
                phases={"front.L": 0.0, "hind.R": 0.04, "front.R": 0.5, "hind.L": 0.54},
                sway=11.0, bob=0.012, low=0.07, splay=0.06, tail_amp=2.0, neck_lift=2.0)


def clip_gallop(body, pose, t):
    """a fast scuttle: a running trot, body low, trunk and tail lashing side to side, head down and forward"""
    lizard_gait(body, pose, t, 0.8, duty=0.44, step=0.62, lift=0.16,
                phases={"front.L": 0.0, "hind.R": 0.0, "front.R": 0.5, "hind.L": 0.5},
                sway=13.0, bob=0.022, low=0.1, splay=0.1, tail_amp=2.2, neck_lift=-8.0, head_drop=-6.0,
                uncoil=0.35)


def clip_attack(body, pose, t):
    """a lunging bite: draws back with the neck coiled up, lunges forward and down with the jaws gaping, snaps
    them shut at full reach (0.55 s), recovers"""
    H = body.H
    wind = env(t, [(0, 0), (0.3, 1, "out"), (0.36, 1.0), (0.52, 0, "in"), (1.2, 0)])
    lunge = env(t, [(0, 0), (0.34, 0), (0.55, 1, "in"), (0.72, 0.9), (1.2, 0)])
    jaw = env(t, [(0, 0), (0.28, 4), (0.36, 10), (0.5, 40, "out"), (0.55, 42), (0.6, 0, "in"), (0.8, 3), (1.2, 0)])
    body.move(pose, fwd=-0.05 * H * wind + 0.1 * H * lunge, up=-0.03 * H * wind - 0.08 * H * lunge)
    body.turn_body(pose, pitch=3.0 * wind - 4.0 * lunge, yaw=2.0 * lunge)
    body.bend_trunk(pose, pitch=2.0 * wind - 4.0 * lunge)
    body.bend_neck(pose, pitch=24.0 * wind - 30.0 * lunge, weights=[1.6, 1.2, 0.8][:len(body.neck)])
    body.turn_head(pose, pitch=-18.0 * wind + 16.0 * lunge, jaw=jaw)
    body.bend_tail(pose, lambda u: (5.0 * lunge * math.sin(TAU * t / 0.6 - 2.0 * u) / 3,
                                    (3.0 * wind - 2.0 * lunge) * (1 - u)))


def clip_hit(body, pose, t):
    """a flinch: knocked back and aside, head thrown up, jaws part, tail jerks"""
    H = body.H
    j = env(t, [(0, 0), (0.07, 1, "out"), (0.16, 0.85), (0.5, 0)])
    body.move(pose, fwd=-0.05 * H * j, side=-0.02 * H * j, up=-0.03 * H * j)
    body.turn_body(pose, roll=-3.0 * j, yaw=-4.0 * j, pitch=2.0 * j)
    body.bend_trunk(pose, yaw=6.0 * j)
    body.bend_neck(pose, pitch=14.0 * j, yaw=-12.0 * j)
    body.turn_head(pose, pitch=10.0 * j, yaw=-6.0 * j, roll=6.0 * j, jaw=14.0 * j)
    body.bend_tail(pose, lambda u: (-10.0 * j * math.sin(math.pi * u), 8.0 * j * (1 - u)))


def clip_tailslap(body, pose, t):
    """the barbed tail swings up to the beast's left, unwinding, then whips round to its right and slams down
    flat on the ground there (0.58-0.8 s); the head looks round over the right shoulder"""
    H = body.H
    n = len(body.tail)
    # base angles of the whole tail (degrees, summed over the bones), the tip following late
    def side(tt):   # + to the beast's left
        return env(tt, [(0, 0), (0.34, 58, "out"), (0.4, 62), (0.6, -80, "in"), (0.66, -86), (0.82, -78), (1.2, 0)])

    def lift(tt):   # the root raises the tail
        return env(tt, [(0, 0), (0.34, 30, "out"), (0.42, 32), (0.58, 4, "in"), (0.8, 4), (1.2, 0)])

    def droop(tt):  # the middle bends it down onto the ground
        return env(tt, [(0, 0), (0.44, 0), (0.58, -34, "in"), (0.8, -34), (1.05, 0)])
    slam = env(t, [(0, 0), (0.5, 0), (0.58, 1, "in"), (0.82, 1), (1.0, 0)])
    unc = env(t, [(0, 0), (0.3, 1.0), (0.85, 1.0), (1.2, 0)])
    look = env(t, [(0, 0), (0.3, 0.6), (0.55, 1), (0.85, 1), (1.2, 0)])
    hips = side(t) / 60.0
    body.move(pose, side=0.012 * H * hips, up=-0.025 * H * abs(hips))
    body.turn_body(pose, yaw=-6.0 * hips, roll=-2.0 * hips)
    body.bend_trunk(pose, yaw=-5.0 * hips)
    body.bend_neck(pose, yaw=-30.0 * look, pitch=4.0 * look)
    body.turn_head(pose, yaw=-12.0 * look, jaw=12.0 * slam)
    pose.tail_clear = 0.04 * (1 - slam)
    w = [1.6 - u for u in (i / (n - 1) for i in range(n))]
    sw = sum(w)
    wd = [math.sin(math.pi * min(1.0, i / (n - 1) / 0.75)) for i in range(n)]
    sd = sum(wd)
    for i, b in enumerate(body.tail):
        u = i / (n - 1)
        if i:
            pose.bend[b] = I.slerp(body.coil[i], unc) @ pose.bend.get(b, I)
        lag = 0.07 * u
        pose.turn(b, LEFT, lift(t - lag) * w[i] / sw + droop(t - lag) * wd[i] / sd)
        pose.turn(b, UP, -side(t - lag) * w[i] / sw)


def clip_clawrake(body, pose, t):
    """rears a little, the right foreleg rises high and rakes forward-down and back through the air, talons
    hooked, then sets down"""
    H = body.H
    rear = env(t, [(0, 0), (0.3, 1, "out"), (0.7, 0.85), (1.0, 0)])
    raise_ = env(t, [(0, 0), (0.06, 0), (0.36, 1, "out"), (0.44, 1.0), (1.0, 1.0)])
    rake = env(t, [(0, 0), (0.42, 0), (0.62, 1, "in"), (1.0, 1)])
    down = env(t, [(0, 0), (0.7, 0), (0.95, 1), (1.0, 1)])
    body.move(pose, fwd=-0.03 * H * rear, up=-0.05 * H * rear)
    body.turn_body(pose, pitch=4.0 * rear, yaw=-3.0 * rear, roll=-3.0 * rear)
    body.bend_trunk(pose, pitch=2.0 * rear, yaw=-3.0 * rear)
    body.bend_neck(pose, pitch=10.0 * rear - 6.0 * rake * (1 - down), yaw=6.0 * rear)
    body.turn_head(pose, pitch=-8.0 * rear, jaw=12.0 * rear * (1 - down))
    # the raking paw: up and forward, then down and back, then set down at rest
    fwd = 0.5 * raise_ - 0.56 * rake + 0.06 * down
    upz = 0.8 * raise_ - 0.6 * rake - 0.2 * down
    pose.feet["front.R"] = Foot(ball=FORWARD * fwd * H + UP * max(0.0, upz) * H + LEFT * 0.04 * H * raise_ * (1 - down),
                                roll=(-45.0 * raise_ + 80.0 * rake) * (1 - down),
                                toe=(-70.0 * raise_ + 150.0 * rake) * (1 - down))
    pose.splay["front.R"] = 0.12 * H * raise_ * (1 - down)
    body.bend_tail(pose, lambda u: (8.0 * rear * math.sin(TAU * t / 1.0 - 2.0 * u) / 3, 2.0 * rear * (1 - u)))


def clip_hiss(body, pose, t):
    """a threat display: rears back, neck raised high, head down at the foe, jaws wide; the tail lashes"""
    H = body.H
    r = env(t, [(0, 0), (0.32, 1, "out"), (0.85, 0.95), (1.2, 0)])
    jaw = env(t, [(0, 0), (0.2, 5), (0.4, 42, "out"), (0.85, 40), (1.1, 0)])
    q = math.sin(TAU * t * 9.0) * env(t, [(0, 0), (0.35, 0), (0.45, 1), (0.8, 1), (0.95, 0)])
    body.move(pose, fwd=-0.06 * H * r, up=-0.07 * H * r)
    body.turn_body(pose, pitch=4.0 * r)
    body.bend_trunk(pose, pitch=3.0 * r)
    body.bend_neck(pose, pitch=42.0 * r, weights=[1.8, 1.2, 0.6][:len(body.neck)], yaw=1.5 * q)
    body.turn_head(pose, pitch=-26.0 * r, jaw=jaw + 2.5 * q, roll=2.0 * q)
    lash = math.sin(TAU * t / 0.55) * r
    body.bend_tail(pose, lambda u: (14.0 * lash * (0.3 + u) / 1.3 * math.cos(1.6 * u), 14.0 * r * (1 - u)),
                   uncoil=0.25 * r)


def clip_death(body, pose, t):
    """a last roar, the legs buckle and splay, it sinks onto its belly and rolls a little onto its right side; the
    neck drops and the head lies on its side on the ground, the tail unwinds and lies limp; held at the end"""
    H = body.H
    sp = env(t, [(0, 0), (0.18, 1, "out"), (0.4, 0.3), (0.7, 0)])
    fall = env(t, [(0, 0), (0.3, 0), (1.15, 1, "in"), (1.3, 0.97), (1.45, 1.0), (2.2, 1)])
    flop = env(t, [(0, 0), (0.7, 0), (1.35, 1, "in"), (1.5, 0.95), (1.62, 1.0), (2.2, 1)])
    body.move(pose, up=0.02 * H * sp, fwd=0.05 * H * fall, side=-0.04 * H * fall)
    pose.ground = fall
    body.turn_body(pose, pitch=4.0 * sp, roll=-12.0 * fall, yaw=4.0 * fall)
    body.bend_trunk(pose, yaw=8.0 * flop, roll=-4.0 * fall)
    body.bend_neck(pose, pitch=18.0 * sp - 30.0 * flop, yaw=24.0 * flop, roll=-12.0 * flop)
    body.turn_head(pose, pitch=10.0 * sp + 12.0 * flop, roll=-30.0 * flop, yaw=8.0 * flop,
                   jaw=30.0 * sp + 12.0 * flop)
    pose.head_clear = 0.05 * (1 - flop)
    for key, L in body.rig.legs.items():
        out = L["side"]
        fwd = 0.18 if L["front"] else -0.12
        pose.feet[key] = Foot(ball=(LEFT * out * 0.3 + FORWARD * fwd) * H * fall, roll=-20.0 * fall,
                              toe=20.0 * sp - 20.0 * fall)
        pose.splay[key] = 0.5 * H * fall
    pose.tail_clear = 0.04 * (1 - flop)
    body.bend_tail(pose, lambda u: (-30.0 * flop * math.sin(math.pi * u) / 6, (8.0 * sp - 10.0 * flop) * (1 - u) / 4),
                   uncoil=0.9 * flop)


CLIPS = [("Idle", 4.0, clip_idle), ("Walk", 1.6, clip_walk), ("Gallop", 0.8, clip_gallop),
         ("Attack", 1.2, clip_attack), ("Death", 2.2, clip_death), ("HitReact", 0.5, clip_hit),
         ("TailSlap", 1.2, clip_tailslap), ("ClawRake", 1.0, clip_clawrake), ("Hiss", 1.2, clip_hiss)]


# ---------------------------------------------------------------- keying

def fcurve_set(action, slot, data_path, index, group, frames, values):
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


def key_clip(rig, body, name, seconds, fps, fn):
    frames = list(range(int(round(seconds * fps)) + 1))
    rot_keys = {n: [] for n in rig.order}
    loc_keys = []
    prev = {}
    worst = defaultdict(float)
    lifts = []
    root = rig.order[0]
    for f in frames:
        pose = Pose()
        fn(body, pose, f / fps)
        M, short = solve(rig, pose)
        if CHECK_TRACE:
            tip = M[rig.parts["tail"][-1]].translation
            mid = M[rig.parts["tail"][9]].translation
            print("TRACE", name, f, "tip %.2f %.2f %.2f mid %.2f %.2f %.2f lift %.1f" % (*tip, *mid, pose.tail_lift))
        for k, v in short.items():
            worst[k] = max(worst[k], v)
        lifts.append(pose.tail_lift)
        for n in rig.order:
            p = rig.parent[n]
            base = rig.rest[n] if p is None else M[p] @ rig.rel[n]
            basis = base.inverted() @ M[n]
            q = basis.to_quaternion().normalized()
            if n in prev and prev[n].dot(q) < 0:
                q.negate()
            prev[n] = q
            rot_keys[n].append(q)
            if n == root:
                loc_keys.append(basis.translation.copy())
    act = bpy.data.actions.new(name)
    act.use_fake_user = True
    slot = act.slots.new(id_type="OBJECT", name=rig.arm.name)
    act.layers.new("Layer").strips.new(type="KEYFRAME")
    for n, qs in rot_keys.items():
        path = 'pose.bones["%s"].rotation_quaternion' % n
        for i in range(4):
            fcurve_set(act, slot, path, i, n, frames, [q[i] for q in qs])
    for i in range(3):
        fcurve_set(act, slot, 'pose.bones["%s"].location' % root, i, root, frames, [v[i] for v in loc_keys])
    info = {"seconds": seconds, "frames": len(frames),
            "ik_shortfall_cm": {k: round(v * 100, 1) for k, v in worst.items() if v > 0.002},
            "tail_lift_max_deg": round(max(lifts), 1)}
    return act, slot, info


# ---------------------------------------------------------------- checks

def check_clip(rig, act, slot, fps, foot_sets, tail_set):
    """Per frame on the deformed mesh: each foot's lowest point; the tail's lowest point."""
    arm = rig.arm
    ad = arm.animation_data
    ad.action = act
    ad.action_slot = slot
    o = rig.meshes[0]
    first, last = int(act.frame_range[0]), int(act.frame_range[1])
    feet = {k: [] for k in foot_sets}
    tail_low = []
    for f in range(first, last + 1):
        bpy.context.scene.frame_set(f)
        dg = bpy.context.evaluated_depsgraph_get()
        e = o.evaluated_get(dg)
        m = e.to_mesh()
        zs = [v.co.z for v in m.vertices]
        e.to_mesh_clear()
        for k, idx in foot_sets.items():
            feet[k].append(min(zs[i] for i in idx))
        tail_low.append(min(zs[i] for i in tail_set))
    ad.action = None
    if CHECK_TRACE:
        for k, zs in feet.items():
            print("TRACE", act.name, k, " ".join("%.0f" % (z * 100) for z in zs))
    out = {"tail_lowest_cm": round(min(tail_low) * 100, 1)}
    for k, zs in feet.items():
        # planted frames: the foot's lowest point within 5 cm of the ground
        planted = [z for z in zs if z < 0.05]
        out[k] = {"lowest_cm": round(min(zs) * 100, 1), "at": zs.index(min(zs)),
                  "planted_frames": len(planted), "of": len(zs),
                  "planted_range_cm": [round(min(planted) * 100, 1), round(max(planted) * 100, 1)] if planted else None}
    return out


def vertex_sets(rig):
    o = rig.meshes[0]
    names = {g.index: g.name for g in o.vertex_groups}
    feet = {}
    for key, L in rig.legs.items():
        own = set(L["toes"]) | {L["foot"]}
        feet[key] = [v.index for v in o.data.vertices
                     if v.groups and names[max(v.groups, key=lambda g: g.weight).group] in own]
    tail = set(rig.parts["tail"][1:])
    tail_vs = [v.index for v in o.data.vertices
               if v.groups and names[max(v.groups, key=lambda g: g.weight).group] in tail]
    return feet, tail_vs


# ---------------------------------------------------------------- main

def main():
    global CHECK_TRACE
    args = arguments()
    CHECK_TRACE = args.trace
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.render.fps = args.fps
    arm, meshes = import_rig(args.rig)
    report = {"rig": args.rig, "output": args.output, "bones": len(arm.data.bones),
              "unnamed_bones": sum(1 for b in arm.data.bones if b.name.startswith("bone_"))}

    # face -Y (glTF +Z), feet on z=0, head --height tall, transforms applied
    fname, fvec = find_forward(meshes)
    turn = {"+X": -90, "-X": 90, "+Y": 180, "-Y": 0}[fname]
    r = Matrix.Rotation(math.radians(turn), 4, "Z")
    pts = [r @ p for p in mesh_points(meshes)]
    lo, hi = bounds(pts)
    k = args.height / (hi.z - lo.z)
    centre = Vector(((lo.x + hi.x) / 2, (lo.y + hi.y) / 2, lo.z))
    bake_transform(arm, meshes, Matrix.Scale(k, 4) @ Matrix.Translation(-centre) @ r)
    for m in meshes:
        if m.data.shape_keys:
            m.shape_key_clear()
    report.update({"forward_found": fname, "turned_deg": turn, "scale": round(k, 4)})
    arm.name = arm.data.name = "Armature"
    if len(meshes) == 1:
        meshes[0].name = "ScalyBeast"
    for pb in arm.pose.bones:
        pb.rotation_mode = "QUATERNION"

    parts = find_parts(arm, meshes)
    report["weight_repair"] = repair_weights(arm, meshes, parts, args.height)
    report["parts"] = {k2: v for k2, v in parts.items() if k2 != "twins"}
    report["twins"] = parts["twins"]
    rig = Rig(arm, meshes, parts)
    body = Body(rig)
    skin = skin_by_bone(meshes, 0.5)
    trunk_low = min(p.z for n in parts["spine"] for p in skin.get(n, []))
    report["rest"] = {"hip_height_m": round(rig.hip_h, 3), "trunk_lowest_m": round(trunk_low, 3),
                      "feet_lowest_cm": {}, "tail_under_m": {n: round(rig.under.get(n, 0), 3) for n in parts["tail"]}}
    for key, L in rig.legs.items():
        own = set(L["toes"]) | {L["foot"]}
        low = min(p.z for n in own for p in skin.get(n, [Vector((0, 0, 9))]))
        report["rest"]["feet_lowest_cm"][key] = round(low * 100, 1)

    wanted = [c for c in args.clips.split(",") if c]
    ad = arm.animation_data_create()
    clips = {}
    foot_sets, tail_set = vertex_sets(rig)
    for name, secs, fn in CLIPS:
        if wanted and name not in wanted:
            continue
        act, slot, info = key_clip(rig, body, name, secs, args.fps, fn)
        if args.check:
            info["check"] = check_clip(rig, act, slot, args.fps, foot_sets, tail_set)
        track = ad.nla_tracks.new()
        track.name = name
        strip = track.strips.new(name, 0, act)
        strip.action_slot = slot
        track.mute = True
        clips[name] = info
    report["clips"] = clips
    ad.action = None
    for pb in arm.pose.bones:
        pb.matrix_basis = Matrix.Identity(4)

    # texture: scaled down, stored as JPEG, named Image_0
    report["textures"] = []
    for img in bpy.data.images:
        if img.size[0] == 0:
            continue
        before = list(img.size)
        side = max(before)
        if side > args.texture:
            img.scale(max(1, before[0] * args.texture // side), max(1, before[1] * args.texture // side))
            img.pack()
        img.name = "Image_0"
        report["textures"].append({"name": img.name, "before": before, "after": list(img.size)})
    bpy.context.view_layer.update()
    lo, hi = bounds(mesh_points(meshes))
    report["dimensions_m"] = {"width_x": round(hi.x - lo.x, 3), "length_y": round(hi.y - lo.y, 3),
                              "height_z": round(hi.z - lo.z, 3), "floor_z": round(lo.z, 4)}
    report["triangles"] = sum(len(p.vertices) - 2 for m in meshes for p in m.data.polygons)
    for o in [o for o in bpy.data.objects if o is not arm and o not in meshes]:
        bpy.data.objects.remove(o)
    bpy.ops.object.select_all(action="DESELECT")
    for ob in [arm] + meshes:
        ob.select_set(True)
    bpy.context.view_layer.objects.active = arm
    bpy.ops.export_scene.gltf(
        filepath=args.output, export_format="GLB", use_selection=True,
        export_apply=False, export_skins=True, export_def_bones=False, export_morph=False,
        export_animations=True, export_animation_mode="ACTIONS", export_force_sampling=False,
        export_frame_range=False, export_reset_pose_bones=True, export_yup=True,
        export_cameras=False, export_lights=False,
        export_image_format="JPEG", export_jpeg_quality=85, export_materials="EXPORT")
    print("SCALY_BEAST " + json.dumps(report))


if __name__ == "__main__":
    main()
