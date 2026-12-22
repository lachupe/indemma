"""Animate a Tripo auto-rigged octopod (octopus, kraken, squid-like rig) for Indemma: keyed combat clips, game export.

Run headless, at low priority:

    $BLENDER_BIN -b --factory-startup -P tools/blender/tripo_tentacle_clips.py -- \
        --rig rigged.glb --output assets/creatures/tripo/Fornost_Cephalopod_Tripo.glb \
        [--walk tripo-walk.glb] [--span 3.0] [--texture 512] [--front auto|+X|-X|+Y|-Y] [--check]

Tripo's octopod rig names its joints badly (tripo::Spine_0 is an arm, bone_28 is the mantle), so nothing here goes by
name. The arms are found from the skin: children of the body bone whose subtree carries many low vertices far from the
body axis, each followed to its tip by the child with the most skin. The mantle is the bone with the most high skin
outside the arms, the head is the root of its branch, and the front is the side away from the mantle (an octopus's
mantle sits behind its eyes), snapped to the nearest axis. A bone that carries a long stretch of arm on its own
(Tripo weights some arms to one or two bones) gets child bones along the arm and its weights are spread over them, so
every arm can bend; existing bones keep their rest pose, so a Tripo preset clip (--walk) still plays on them.

Clips are keyed every frame from rotations about each arm's own axes (lift: up and down around the arm's sideways
axis; swing: around the vertical; curl: around the vertical in the way the arm's tip already curls), spread along the
chain by each bone's share of the arm's length, so a wave travels toward the tip. After each frame is posed, an arm
whose joints dip below its own lowest rest joint is raised at its root, so nothing sinks into the ground. Idle, Walk,
Attack, Grab, Slam, HitReact and Death are all keyed here. --walk takes Tripo's walk preset instead of the keyed Walk,
but check it first: on the 2026-10-06 kraken (preset:octopod:walk) it holds tripo::0_Left_Limb_1..4 straight down,
about 1 m below the ground at 3 m span in every frame, and tips the body so the front arms sink, so it is not used.
Every clip keys every animated bone, so no clip leaves another's pose behind.

The export faces +Z (glTF forward), stands on y=0, is --span metres across the arms with all transforms applied, has
its texture scaled to --texture px and stored as JPEG, and carries the skinned mesh and armature only, one glTF
animation per clip. --check prints, per clip, the lowest skin point and how much arm skin enters the body.

Prints one line starting "TENTACLES " with a JSON report: arms (bone chains), front, triangles, dimensions, clips.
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
from clip_kit import ease, ease_seams, env, own_skin  # noqa: E402

UP = Vector((0, 0, 1))
AXES = {"+X": Vector((1, 0, 0)), "-X": Vector((-1, 0, 0)), "+Y": Vector((0, 1, 0)), "-Y": Vector((0, -1, 0))}
GLTF_FORWARD = Vector((0, -1, 0))  # glTF +Z in Blender's Z-up axes


def arguments():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    p = argparse.ArgumentParser()
    p.add_argument("--rig", required=True, help="Tripo rigged GLB (octopod rig)")
    p.add_argument("--walk", help="the same rig with a Tripo walk preset; its clip replaces the keyed Walk")
    p.add_argument("--output", required=True)
    p.add_argument("--span", type=float, default=3.0, help="arm span (largest horizontal side) in metres")
    p.add_argument("--texture", type=int, default=512, help="largest side of the texture, px")
    p.add_argument("--fps", type=int, default=30)
    p.add_argument("--front", default="auto", help="model's front before export, Blender axes; auto = away from mantle")
    p.add_argument("--segment", type=float, default=0.28,
                   help="longest arm stretch one bone may carry, as a share of the arm's length; longer gets split")
    p.add_argument("--check", action="store_true", help="measure ground and body clearance of every clip")
    return p.parse_args(argv)


# ---------------------------------------------------------------- scene set-up

def skinned_meshes(arm):
    return [o for o in bpy.data.objects if o.type == "MESH"
            and any(m.type == "ARMATURE" and m.object == arm for m in o.modifiers)]


def import_rig(path):
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=path)
    new = [o for o in bpy.data.objects if o not in before]
    arm = next(o for o in new if o.type == "ARMATURE")
    meshes = skinned_meshes(arm)
    for o in new:  # Tripo leaves a 2 m "Icosphere" rig helper in the file
        if o is not arm and o not in meshes:
            bpy.data.objects.remove(o)
    return arm, meshes


def take_walk(path, arm):
    """Import the walk file, keep its action (renamed Walk), drop its objects."""
    have = set(bpy.data.actions)
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=path)
    for o in [o for o in bpy.data.objects if o not in before]:
        bpy.data.objects.remove(o)
    act = next(a for a in bpy.data.actions if a not in have)
    names = {b.name for b in arm.data.bones}
    for fc in list(fcurves(act)):
        bone = fc.data_path.split('"')[1] if fc.data_path.startswith("pose.bones") else None
        if bone not in names:
            raise SystemExit("walk clip animates %r, which the rig lacks" % fc.data_path)
    act.name = "Walk"
    # start at frame 0
    first = min(k.co[0] for fc in fcurves(act) for k in fc.keyframe_points)
    for fc in fcurves(act):
        for k in fc.keyframe_points:
            k.co[0] -= first; k.handle_left[0] -= first; k.handle_right[0] -= first
    return act


def fcurves(act):
    try:
        from bpy_extras import anim_utils
        out = []
        for slot in act.slots:
            cb = anim_utils.action_get_channelbag_for_slot(act, slot)
            if cb:
                out += list(cb.fcurves)
        return out
    except (ImportError, AttributeError):
        return list(act.fcurves)


def mesh_points(meshes, evaluated=False):
    pts = []
    dg = bpy.context.evaluated_depsgraph_get() if evaluated else None
    for o in meshes:
        if evaluated:
            e = o.evaluated_get(dg); m = e.to_mesh()
            pts += [e.matrix_world @ v.co for v in m.vertices]
            e.to_mesh_clear()
        else:
            pts += [o.matrix_world @ v.co for v in o.data.vertices]
    return pts


def bounds(pts):
    return (Vector([min(p[i] for p in pts) for i in range(3)]), Vector([max(p[i] for p in pts) for i in range(3)]))


def dominant_weights(meshes):
    """bone name -> list of (world point, weight) for every vertex weighted to it (weight > 0.05)."""
    out = defaultdict(list)
    for o in meshes:
        names = [g.name for g in o.vertex_groups]
        for v in o.data.vertices:
            p = o.matrix_world @ v.co
            for g in v.groups:
                if g.weight > 0.05:
                    out[names[g.group]].append((p, g.weight))
    return out


# ---------------------------------------------------------------- reading the rig

def subtree(bone):
    yield bone
    for c in bone.children:
        yield from subtree(c)


def find_parts(arm, meshes):
    """Body bone, arm chains, head and mantle, from the rest skin (armature space == world after normalising)."""
    bones = arm.data.bones
    weights = dominant_weights(meshes)
    lo, hi = bounds(mesh_points(meshes))
    axis = Vector(((lo.x + hi.x) / 2, (lo.y + hi.y) / 2, 0))
    height = hi.z - lo.z
    reach = max((Vector((p.x, p.y, 0)) - axis).length for p in mesh_points(meshes))

    def rad(p):
        return (Vector((p.x, p.y, 0)) - axis).length

    def skin(bone):
        return [pw for b in subtree(bone) for pw in weights.get(b.name, [])]

    root = next(b for b in bones if b.parent is None)
    body = max([root] + list(root.children), key=lambda b: len(b.children))
    arms, others = [], []
    for c in body.children:
        s = skin(c)
        far = [p for p, w in s if rad(p) > 0.6 * reach]
        low = sum(p.z for p, _ in s) / len(s) < lo.z + 0.3 * height if s else False
        (arms if len(far) >= 20 and low else others).append(c)
    chains = []
    for start in arms:
        chain, b = [start], start
        while b.children:
            kids = [k for k in b.children if len(skin(k)) >= 5]
            if not kids:
                break
            b = max(kids, key=lambda k: len(skin(k)))
            chain.append(b)
        s = skin(start)
        c = sum((p for p, _ in s), Vector()) / len(s)
        chains.append({"bones": [x.name for x in chain], "dir": (Vector((c.x, c.y, 0)) - axis).normalized()})
    head = max(others, key=lambda b: len(skin(b)))
    high = [(b, [p for p, _ in weights.get(b.name, []) if p.z > lo.z + 0.5 * height]) for b in subtree(head)]
    mantle_b, mantle_pts = max(high, key=lambda x: len(x[1]))
    mc = sum(mantle_pts, Vector()) / len(mantle_pts)
    return {"axis": axis, "reach": reach, "height": height, "body": body.name, "root": root.name,
            "head": head.name, "mantle": mantle_b.name, "chains": chains,
            "mantle_offset": Vector((mc.x - axis.x, mc.y - axis.y, 0)), "weights": weights}


def snap_front(offset):
    want = -offset.normalized()
    name, ax = max(AXES.items(), key=lambda kv: kv[1].dot(want))
    return name, ax, math.degrees(want.angle(ax))


def normalise(arm, meshes, front, span, walk):
    """Turn the front to glTF forward, scale to span, set on the ground; apply everything into the data."""
    pts = mesh_points(meshes)
    lo, hi = bounds(pts)
    s = span / max(hi.x - lo.x, hi.y - lo.y)
    turn = math.atan2(GLTF_FORWARD.y, GLTF_FORWARD.x) - math.atan2(front.y, front.x)
    rot = Matrix.Rotation(turn, 4, "Z")
    centre = Vector(((lo.x + hi.x) / 2, (lo.y + hi.y) / 2, lo.z))
    m = Matrix.Scale(s, 4) @ rot @ Matrix.Translation(-centre)
    for o in [arm] + meshes:
        o.matrix_world = m @ o.matrix_world
    bpy.ops.object.select_all(action="DESELECT")
    for o in [arm] + meshes:
        o.select_set(True)
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    # bone-local translations grow with the scale (the rotation rides along in the bones' frames)
    if walk is not None:
        for fc in fcurves(walk):
            if fc.data_path.endswith(".location"):
                for k in fc.keyframe_points:
                    k.co[1] *= s; k.handle_left[1] *= s; k.handle_right[1] *= s
    return s, math.degrees(turn)


def split_long_bones(arm, meshes, parts, share):
    """Give a bone that carries a long stretch of arm alone child bones along that stretch; spread its weights."""
    axis = parts["axis"]

    def rad(p):
        return (Vector((p.x, p.y, 0)) - axis).length

    added = []
    for ch in parts["chains"]:
        names = ch["bones"]
        first = arm.data.bones[names[0]].head_local
        length = parts["reach"] - rad(first)
        plans = []
        for name in names:
            pts = [p for p, w in parts["weights"].get(name, []) if w > 0.5]
            if len(pts) < 20:
                continue
            head = arm.data.bones[name].head_local
            far = sorted(pts, key=rad)[-max(5, len(pts) // 6):]
            fc = sum(far, Vector()) / len(far)
            d = Vector((fc.x - head.x, fc.y - head.y, 0)).normalized()
            ts = sorted((p - head).dot(d) for p in pts)
            span = ts[int(len(ts) * 0.97)]
            n = int(round(span / (share * length)))
            if n >= 2 and name == names[-1]:
                plans.append((name, head.copy(), d, span, n))
        for name, head, d, span, n in plans:
            seg = span / n
            # rest points along the stretch, at the mean height of the skin around each
            pts = [p for p, w in parts["weights"][name]]
            joints = []
            for k in range(n + 1):
                near = [p for p in pts if abs((p - head).dot(d) - k * seg) < seg * 0.5]
                z = sum(p.z for p in near) / len(near) if near else head.z
                joints.append(Vector((head.x + d.x * k * seg, head.y + d.y * k * seg, z if k else head.z)))
            bpy.context.view_layer.objects.active = arm
            bpy.ops.object.mode_set(mode="EDIT")
            eb = arm.data.edit_bones
            parent = eb[name]
            new = [name]
            for k in range(1, n):
                b = eb.new("%s_seg%d" % (name, k))
                b.head, b.tail = joints[k], joints[k + 1]
                b.parent = parent; b.use_connect = False; b.use_deform = True
                parent = b; new.append(b.name)
            bpy.ops.object.mode_set(mode="OBJECT")
            for o in meshes:
                src = o.vertex_groups.get(name)
                if src is None:
                    continue
                groups = [o.vertex_groups.get(x) or o.vertex_groups.new(name=x) for x in new]
                for v in o.data.vertices:
                    w = next((g.weight for g in v.groups if g.group == src.index), 0.0)
                    if w <= 0:
                        continue
                    x = max(0.0, min(n - 1.0, ((o.matrix_world @ v.co) - head).dot(d) / seg - 0.5))
                    j = int(math.floor(x)); f = x - j
                    share_w = {j: 1 - f}
                    if j + 1 < n:
                        share_w[j + 1] = f
                    for i in range(n):
                        wi = w * share_w.get(i, 0.0)
                        if wi > 1e-4:
                            groups[i].add([v.index], wi, "REPLACE")
                        elif i:
                            groups[i].remove([v.index])
                    if share_w.get(0, 0.0) <= 1e-4:
                        src.remove([v.index])
            ch["bones"] = names[:names.index(name)] + new + names[names.index(name) + 1:]
            added.append({"bone": name, "into": n})
    return added


def describe_arms(arm, parts, front):
    """Per arm: its bones with their place along the arm, its axes, and which way its tip curls."""
    axis = parts["axis"]
    side = front.cross(UP)
    out = []
    for ch in parts["chains"]:
        bones = [arm.data.bones[n] for n in ch["bones"]]
        joints = [b.head_local for b in bones] + [bones[-1].tail_local]
        lens = [(joints[i + 1] - joints[i]).length for i in range(len(bones))]
        total = sum(lens)
        acc, us, fr = 0.0, [], []
        for l in lens:
            us.append((acc + l / 2) / total); fr.append(l / total); acc += l
        d = ch["dir"]
        turn = 0.0
        dirs = [(joints[i + 1] - joints[i]) for i in range(len(bones))]
        for a, b in zip(dirs, dirs[1:]):
            turn += a.cross(b).z
        # which way the tip curls, from the skin: the side of the arm's line its outer fifth lies on
        pts = [p for n in ch["bones"] for p, w in parts["weights"].get(n, []) if w > 0.5]
        base = joints[0]
        along = [((p - base).dot(d), p) for p in pts]
        far = max(t for t, _ in along)
        tip = [p for t, p in along if t > 0.8 * far] or [joints[-1]]
        ct = sum(tip, Vector()) / len(tip)
        lat = (ct - base).dot(UP.cross(d))
        skin_curl = 1.0 if lat >= 0 else -1.0
        out.append({"bones": ch["bones"], "dir": d, "u": us, "frac": fr, "bone_curl": 1.0 if turn >= 0 else -1.0,
                    "lift": d.cross(UP).normalized(),            # +angle raises the arm
                    "front": d.dot(front), "side": d.dot(side),
                    "toward_front": 1.0 if UP.cross(d).dot(front) >= 0 else -1.0,
                    "curl": skin_curl,
                    "rest": [arm.data.bones[n].matrix_local.to_3x3().inverted() for n in ch["bones"]],
                    "floor": min(p.z for p in joints)})
    out.sort(key=lambda a: -a["front"])
    for i, a in enumerate(out):
        a["rank"] = i                                   # 0, 1 = the two front arms
        a["phase"] = math.atan2(a["side"], a["front"])  # around the body, for wave offsets
    return out


# ---------------------------------------------------------------- keying

class Pose:
    def __init__(self):
        self.rot = defaultdict(Quaternion)       # bone -> local quaternion
        self.loc = defaultdict(Vector)           # bone -> local translation (armature-space vector, converted)
        self.scale = {}

    def turn(self, bone, rest_inv, axis, degrees):
        if abs(degrees) > 1e-6:
            self.rot[bone] = self.rot[bone] @ Quaternion(rest_inv @ axis, math.radians(degrees))


def pose_arm(pose, a, lift_base=0.0, lift=0.0, swing_base=0.0, swing=0.0, curl=0.0, wave=None):
    """lift/swing/curl are total bends along the arm (degrees), spread by length; *_base turn the arm at the body.
    curl acts on the outer half; wave(u) -> extra lift per unit length at place u along the arm."""
    for i, name in enumerate(a["bones"]):
        u, f, R = a["u"][i], a["frac"][i], a["rest"][i]
        lift_i = lift * f + (wave(u) * f if wave else 0.0)
        swing_i = swing * f
        curl_w = max(0.0, (u - 0.45) / 0.55)
        curl_i = curl * f * curl_w * 2.2
        if i == 0:
            lift_i += lift_base; swing_i += swing_base
        pose.turn(name, R, a["lift"], lift_i)
        pose.turn(name, R, UP, swing_i * a["toward_front"] + curl_i * a["curl"])


class Rig:
    def __init__(self, arm, parts, arms, front):
        self.arm, self.parts, self.arms, self.front = arm, parts, arms, front
        self.side = front.cross(UP)
        b = arm.data.bones
        self.head_R = b[parts["head"]].matrix_local.to_3x3().inverted()
        self.mantle_R = b[parts["mantle"]].matrix_local.to_3x3().inverted()
        self.root_R = b[parts["root"]].matrix_local.to_3x3().inverted()
        self.size = parts["reach"] * 2

    def lean(self, pose, degrees):
        """head and mantle tip toward the front (+) or back (-)"""
        pose.turn(self.parts["head"], self.head_R, self.side, -degrees)

    def mantle(self, pose, scale=1.0, squash=1.0, droop=0.0):
        """breathe (uniform scale), squash (height only), droop (degrees, mantle tips back and down)"""
        if scale != 1.0 or squash != 1.0:
            # bone-local scale: approximate height as the bone's local axis closest to world up
            R = self.mantle_R
            up_local = R @ UP
            k = max(range(3), key=lambda i: abs(up_local[i]))
            s = [scale] * 3; s[k] *= squash
            pose.scale[self.parts["mantle"]] = Vector(s)
        if droop:
            pose.turn(self.parts["mantle"], self.mantle_R, self.side, droop)

    def move(self, pose, forward=0.0, up=0.0):
        """whole body (root bone), metres in armature space"""
        pose.loc[self.parts["root"]] = self.root_R @ (self.front * forward + UP * up)


def lowest_skin(arm, meshes, without):
    """The lowest point of the skin that follows none of the bones in `without`, above the lowest point of all."""
    lows = {True: [], False: []}
    for m in meshes:
        names = {g.index: g.name for g in m.vertex_groups}
        for v in m.data.vertices:
            if v.groups:
                first = names[max(v.groups, key=lambda g: g.weight).group]
                lows[first in without].append((m.matrix_world @ v.co).z)
    return max(0.0, min(lows[False]) - min(lows[True] + lows[False])) if lows[False] else 0.0


def animated_bones(rig):
    names = {rig.parts["root"], rig.parts["head"], rig.parts["mantle"]}
    for a in rig.arms:
        names.update(a["bones"])
    return names


def apply_pose(rig, pose, bones):
    for bn in bones:
        pb = rig.arm.pose.bones[bn]
        pb.rotation_mode = "QUATERNION"
        q = pose.rot.get(bn, Quaternion()).normalized()
        pb.rotation_quaternion = q
        pb.location = pose.loc.get(bn, Vector())
        pb.scale = pose.scale.get(bn, Vector((1, 1, 1)))


def keep_off_ground(rig, pose, bones, tolerance):
    """raise any arm whose joints dip below its own lowest rest joint (less tolerance), at the arm's root"""
    for _ in range(4):
        apply_pose(rig, pose, bones)
        bpy.context.view_layer.update()
        moved = False
        for a in rig.arms:
            pbs = [rig.arm.pose.bones[n] for n in a["bones"]]
            joints = [pb.head for pb in pbs] + [pbs[-1].tail]
            low = min(joints, key=lambda p: p.z)
            deficit = a["floor"] - tolerance - low.z
            if deficit > 1e-4:
                base = joints[0]
                reach = max(0.1 * rig.size, Vector((low.x - base.x, low.y - base.y, 0)).length)
                angle = math.atan2(deficit, reach) * 1.15
                name = a["bones"][0]
                pose.rot[name] = Quaternion(a["rest"][0] @ a["lift"], angle) @ pose.rot[name]
                moved = True
        if not moved:
            return


def key_clip(rig, name, seconds, fps, fn, extra_bones=()):
    arm = rig.arm
    act = bpy.data.actions.new(name)
    ad = arm.animation_data or arm.animation_data_create()
    ad.action = act
    bones = animated_bones(rig) | set(extra_bones)
    frames = int(round(seconds * fps))
    for f in range(frames + 1):
        pose = Pose()
        fn(rig, pose, f / fps)
        keep_off_ground(rig, pose, bones, 0.01 * rig.size)
        apply_pose(rig, pose, bones)
        for bn in bones:
            pb = arm.pose.bones[bn]
            for path in ("rotation_quaternion", "location", "scale"):
                pb.keyframe_insert(path, frame=f, group=bn)
    for fc in fcurves(act):
        for k in fc.keyframe_points:
            k.interpolation = "LINEAR"
    ad.action = None
    for bn in bones:
        apply_pose(rig, Pose(), [bn])
    return act


def pad_rest(rig, act):
    """give a copied clip rest keys on every bone the other clips animate, so it leaves no pose behind"""
    arm = rig.arm
    ad = arm.animation_data or arm.animation_data_create()
    ad.action = act
    if getattr(ad, "action_slot", 1) is None and act.slots:
        ad.action_slot = act.slots[0]
    have = {(fc.data_path.split('"')[1], fc.data_path.rsplit(".", 1)[1]) for fc in fcurves(act)}
    first, last = act.frame_range
    for bn in animated_bones(rig):
        pb = arm.pose.bones[bn]
        pb.rotation_mode = "QUATERNION"
        for path, val in (("rotation_quaternion", Quaternion()), ("location", Vector()), ("scale", Vector((1, 1, 1)))):
            if (bn, path) in have:
                continue
            setattr(pb, path, val)
            pb.keyframe_insert(path, frame=first, group=bn)
            pb.keyframe_insert(path, frame=last, group=bn)
    ad.action = None


# ---------------------------------------------------------------- the clips

TAU = 2 * math.pi


def clip_idle(rig, pose, t):
    """afloat at the surface: the body bobs, the arms ripple in a slow wave round the body and out to the tips"""
    w = TAU * t / 3.0
    rig.move(pose, up=rig.size * (0.03 + 0.016 * math.sin(w)))
    rig.lean(pose, 2.5 * math.sin(w + 0.8))
    rig.mantle(pose, scale=1 + 0.035 * math.sin(w - 0.6))
    for a in rig.arms:
        ph = a["phase"]
        wave = lambda u, ph=ph: 55 * u * math.sin(w - ph - 2.4 * u)
        pose_arm(pose, a, lift_base=-3.0 + 3.0 * math.sin(w - ph), lift=10.0,
                 swing=8 * math.sin(w - ph + 1.3), curl=12 * math.sin(w - ph - 1.0), wave=wave)


def clip_walk(rig, pose, t):
    """a crawl in place: the arms step in two alternating sets, lifting and reaching forward, then pushing back"""
    w = TAU * t / 2.0
    rig.move(pose, up=rig.size * (0.014 + 0.006 * math.cos(2 * w)), forward=rig.size * 0.006 * math.sin(2 * w))
    rig.lean(pose, 3 * math.sin(2 * w - 0.5))
    rig.mantle(pose, scale=1 + 0.02 * math.sin(2 * w))
    order = sorted(rig.arms, key=lambda a: a["phase"])
    for i, a in enumerate(order):
        p = w + (math.pi if i % 2 else 0.0) + 0.25 * a["phase"]
        up = max(0.0, math.sin(p))
        wave = lambda u, p=p: 30 * u * math.sin(p - 2.0 * u)
        pose_arm(pose, a, lift_base=16 * up ** 1.5 - 2, lift=18 * up, swing_base=-13 * math.cos(p),
                 curl=14 * math.sin(p), wave=wave)


def clip_attack(rig, pose, t):
    """the two front arms rear up and curl back, then lash forward and down at the target; the next pair follows"""
    up = env(t, [(0, 0), (0.38, 1, "out"), (0.5, 1.04), (0.64, 0, "in"), (1.2, 0)])
    lash = env(t, [(0, 0), (0.5, 0), (0.64, 1, "in"), (0.82, 0.75), (1.2, 0)])
    rig.move(pose, forward=rig.size * env(t, [(0, 0), (0.38, -0.025), (0.64, 0.07, "in"), (0.85, 0.06), (1.2, 0)]))
    rig.lean(pose, env(t, [(0, 0), (0.38, -9, "out"), (0.5, -10), (0.64, 14, "in"), (0.85, 10), (1.2, 0)]))
    rig.mantle(pose, scale=1 + 0.05 * up)
    for a in rig.arms:
        if a["rank"] < 2:
            pose_arm(pose, a, lift_base=40 * up + 6 * lash, lift=85 * up - 22 * lash,
                     swing_base=-20 * up + 14 * lash, curl=-20 * up - 45 * lash)
        elif a["rank"] < 4:
            up2 = env(t, [(0, 0), (0.45, 1, "out"), (0.7, 0, "in"), (1.2, 0)])
            lash2 = env(t, [(0, 0), (0.55, 0), (0.7, 1, "in"), (0.9, 0.6), (1.2, 0)])
            pose_arm(pose, a, lift_base=28 * up2 - 4 * lash2, lift=40 * up2 - 10 * lash2,
                     swing_base=-8 * up2 + 10 * lash2, curl=-15 * up2 + 10 * lash2)
        else:  # the back arms brace
            pose_arm(pose, a, lift_base=-3 * lash, swing=-8 * lash, curl=-12 * lash)


def clip_grab(rig, pose, t):
    """two front arms lift and reach forward, curl in tight round the prey and pull it back to the beak"""
    reach = env(t, [(0, 0), (0.4, 1, "out"), (0.55, 1), (0.85, 0.6), (1.5, 0)])
    curl = env(t, [(0, 0), (0.42, 0), (0.72, 1, "in"), (1.1, 1), (1.45, 0)])
    pull = env(t, [(0, 0), (0.72, 0), (1.0, 1), (1.12, 1), (1.5, 0)])
    rig.lean(pose, 8 * reach - 8 * pull)
    rig.move(pose, forward=rig.size * (0.035 * reach - 0.03 * pull))
    rig.mantle(pose, scale=1 + 0.03 * curl)
    for a in rig.arms:
        if a["rank"] < 2:
            pose_arm(pose, a, lift_base=30 * reach + 6 * curl - 8 * pull, lift=-12 * reach + 175 * curl,
                     swing_base=18 * reach + 8 * curl, curl=-50 * reach + 40 * curl)
        else:
            pose_arm(pose, a, lift_base=-1.0 * curl, swing=6 * pull, curl=8 * curl)


def clip_slam(rig, pose, t):
    """the mantle rears up with the front arms raised, then crashes down forward, the arms slapping the ground"""
    rear = env(t, [(0, 0), (0.42, 1, "out"), (0.52, 1.03), (0.66, 0, "in"), (1.2, 0)])
    hit = env(t, [(0, 0), (0.6, 0), (0.68, 1, "in"), (0.82, 0.75), (1.2, 0)])
    rig.move(pose, up=rig.size * 0.08 * rear, forward=rig.size * (-0.03 * rear + 0.07 * hit))
    rig.lean(pose, -22 * rear + 18 * hit)
    rig.mantle(pose, scale=1 + 0.05 * rear, squash=1 - 0.14 * hit)
    for a in rig.arms:
        if a["rank"] < 4:
            k = 1.0 if a["rank"] < 2 else 0.75
            pose_arm(pose, a, lift_base=k * 50 * rear - 10 * hit, lift=k * 55 * rear - 20 * hit,
                     swing_base=-18 * rear - 8 * hit, curl=-25 * rear - 30 * hit)
        else:  # the back arms hold the raised body up, then splay with the impact
            pose_arm(pose, a, lift_base=-10 * rear - 4 * hit, lift=10 * rear, swing=-12 * hit, curl=-15 * rear)


def clip_hit(rig, pose, t):
    """a quick flinch: the arms jerk in and up, the mantle recoils back and squashes"""
    j = env(t, [(0, 0), (0.08, 1, "out"), (0.18, 0.85), (0.5, 0)])
    rig.move(pose, forward=-0.035 * rig.size * j, up=0.01 * rig.size * j)
    rig.lean(pose, -12 * j)
    rig.mantle(pose, scale=1 - 0.04 * j, squash=1 - 0.06 * j)
    for a in rig.arms:
        pose_arm(pose, a, lift_base=6 * j, lift=40 * j, swing=-10 * j, curl=60 * j)


def clip_death(rig, pose, t):
    """one spasm, then the arms go slack and lie flat and straightened; the mantle sags and sinks; ends held"""
    sp = env(t, [(0, 0), (0.12, 1, "out"), (0.3, 0.2), (0.4, 0.7, "out"), (0.7, 0)])
    slack = env(t, [(0, 0), (0.35, 0), (1.4, 1, "out"), (2.0, 1)])
    rig.move(pose, up=rig.size * 0.012 * sp - rig.sink * slack)
    rig.lean(pose, -10 * sp + 10 * slack)
    rig.mantle(pose, scale=1 + 0.06 * sp - 0.03 * slack, squash=1 - 0.25 * slack, droop=24 * slack)
    for a in rig.arms:
        ph = a["phase"]
        pose_arm(pose, a, lift_base=10 * sp * (1 + 0.3 * math.sin(3 * ph)) - 4 * slack,
                 lift=60 * sp - 6 * slack, swing=12 * sp * math.sin(2 * ph) + 6 * slack,
                 curl=45 * sp - 100 * slack)


CLIPS = [("Idle", 3.0, clip_idle), ("Walk", 2.0, clip_walk), ("Attack", 1.2, clip_attack),
         ("Grab", 1.5, clip_grab), ("Slam", 1.2, clip_slam), ("HitReact", 0.5, clip_hit),
         ("Death", 2.0, clip_death)]


# ---------------------------------------------------------------- checks and export

def check_clip(rig, meshes, act, rest_lo, step=2):
    """lowest skin point over the clip, and the most arm skin found inside the body's column at once"""
    arm = rig.arm
    ad = arm.animation_data
    ad.action = act
    if getattr(ad, "action_slot", 1) is None and act.slots:
        ad.action_slot = act.slots[0]
    axis, parts = rig.parts["axis"], rig.parts
    o = meshes[0]
    names = [g.name for g in o.vertex_groups]
    armset = {n for a in rig.arms for n in a["bones"]}
    arm_vs = [v.index for v in o.data.vertices
              if v.groups and names[max(v.groups, key=lambda g: g.weight).group] in armset
              and (Vector(((o.matrix_world @ v.co).x, (o.matrix_world @ v.co).y, 0)) - axis).length > 0.45 * parts["reach"]]
    body_r = 0.22 * parts["reach"]
    first, last = int(act.frame_range[0]), int(act.frame_range[1])
    low, inside, worst = 1e9, 0, None
    dg = bpy.context.evaluated_depsgraph_get()
    for f in list(range(first, last + 1, step)) + [last]:
        bpy.context.scene.frame_set(f)
        dg = bpy.context.evaluated_depsgraph_get()
        e = o.evaluated_get(dg); m = e.to_mesh()
        z = min(v.co.z for v in m.vertices)
        root = arm.pose.bones[parts["root"]].matrix.translation  # body moves with the root
        c = Vector((axis.x + root.x - arm.data.bones[parts["root"]].head_local.x,
                    axis.y + root.y - arm.data.bones[parts["root"]].head_local.y, 0))
        n_in = sum(1 for i in arm_vs if (Vector((m.vertices[i].co.x, m.vertices[i].co.y, 0)) - c).length < body_r
                   and m.vertices[i].co.z > rest_lo + 0.1 * parts["height"])
        e.to_mesh_clear()
        if z < low:
            low, worst = z, f
        inside = max(inside, n_in)
    ad.action = None
    return {"lowest": round(low - rest_lo, 3), "at_frame": worst, "arm_skin_in_body": inside}


def shrink_texture(side):
    out = []
    for img in bpy.data.images:
        if img.size[0] == 0:
            continue
        before = list(img.size)
        big = max(before)
        if big > side:
            img.scale(max(1, before[0] * side // big), max(1, before[1] * side // big))
            img.pack()
        out.append({"name": img.name, "before": before, "after": list(img.size)})
    return out


def main():
    args = arguments()
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.render.fps = args.fps
    arm, meshes = import_rig(args.rig)
    walk = take_walk(args.walk, arm) if args.walk else None
    arm.name = "Armature"
    meshes[0].name = "Cephalopod"

    parts = find_parts(arm, meshes)
    if args.front == "auto":
        front_name, front0, off = snap_front(parts["mantle_offset"])
    else:
        front_name, front0, off = args.front, AXES[args.front], 0.0
    scale, turn = normalise(arm, meshes, front0, args.span, walk)
    parts = find_parts(arm, meshes)                 # again, in the final space
    mended = own_skin(arm, meshes, [{"bones": arm_chain["bones"], "style": "sprawl"} for arm_chain in parts["chains"]])
    print("SKIN mended", mended, "eased", ease_seams(meshes))
    front = GLTF_FORWARD
    added = split_long_bones(arm, meshes, parts, args.segment)
    parts["weights"] = dominant_weights(meshes)
    arms = describe_arms(arm, parts, front)
    rig = Rig(arm, parts, arms, front)
    armed = {n for a in arms for n in a["bones"]}
    rig.sink = max(0.01 * rig.size, 0.9 * lowest_skin(arm, meshes, armed))

    acts = {}
    for name, secs, fn in CLIPS:
        if name == "Walk" and walk is not None:
            continue
        acts[name] = key_clip(rig, name, secs, args.fps, fn)
    if walk is not None:
        pad_rest(rig, walk)
        acts["Walk"] = walk
    order = ["Idle", "Walk", "Attack", "Grab", "Slam", "HitReact", "Death"]

    ad = arm.animation_data or arm.animation_data_create()
    ad.action = None
    for t in list(ad.nla_tracks):
        ad.nla_tracks.remove(t)
    for name in order:
        if name not in acts:
            continue
        act = acts[name]
        act.use_fake_user = True
        tr = ad.nla_tracks.new(); tr.name = name
        st = tr.strips.new(name, int(act.frame_range[0]), act)
        if getattr(st, "action_slot", 1) is None and act.slots:
            st.action_slot = act.slots[0]
        tr.mute = True
    for a in [a for a in bpy.data.actions if a.name not in acts or acts[a.name] is not a]:
        bpy.data.actions.remove(a)

    for o in [o for o in bpy.data.objects if o not in [arm] + meshes]:
        bpy.data.objects.remove(o)
    mesh_pts = mesh_points(meshes)
    lo, hi = bounds(mesh_pts)
    report = {"front_found": front_name, "front_off_axis_deg": round(off, 1), "scale": round(scale, 4),
              "turned_deg": round(turn, 1), "body": parts["body"], "head": parts["head"], "mantle": parts["mantle"],
              "arms": [{"bones": a["bones"], "rank": a["rank"],
                        "azimuth_from_front_deg": round(math.degrees(a["phase"]), 1),
                        "curl": a["curl"], "bone_curl": a["bone_curl"]} for a in arms],
              "split": added,
              "triangles": sum(len(p.vertices) - 2 for o in meshes for p in o.data.polygons),
              "size_m": [round(hi.x - lo.x, 3), round(hi.y - lo.y, 3), round(hi.z - lo.z, 3)],
              "lowest_z": round(lo.z, 4), "bones": len(arm.data.bones)}
    if args.check:
        report["checks"] = {n: check_clip(rig, meshes, acts[n], lo.z) for n in order if n in acts}
        scene.frame_set(0)

    report["textures"] = shrink_texture(args.texture)
    bpy.ops.object.select_all(action="DESELECT")
    for o in [arm] + meshes:
        o.select_set(True)
    bpy.context.view_layer.objects.active = arm
    bpy.ops.export_scene.gltf(filepath=args.output, export_format="GLB", use_selection=True, export_yup=True,
                              export_apply=False, export_skins=True, export_animations=True,
                              export_animation_mode="NLA_TRACKS", export_force_sampling=True,
                              export_frame_range=False, export_anim_single_armature=True,
                              export_def_bones=False, export_morph=False, export_cameras=False,
                              export_lights=False, export_image_format="JPEG", export_jpeg_quality=88)
    report["clips"] = {n: round((acts[n].frame_range[1] - acts[n].frame_range[0]) / args.fps, 2)
                       for n in order if n in acts}
    print("TENTACLES " + json.dumps(report))


if __name__ == "__main__":
    main()
