"""Mithnaur the Dragon (MUME super mob) for Indemma: a Tripo3D quadruped rig made game-ready with its clips.

Run headless, at low priority (never opens a window):

    $BLENDER_BIN -b --factory-startup -P tools/blender/smob_mithnaur_clips.py -- \
        --rig storage/tripo/mithnaur-p1/rigged.glb --output assets/creatures/tripo/Mithnaur_Tripo.glb \
        [--height 2.5] [--texture 512] [--check]

The input is Tripo's quadruped rig v2.5 of the dragon (32 joints, 7,974 triangles, facing +X, about 1 long). What
this script does, in order:

1. Loads the rig and drops Tripo's stray 2 m "Icosphere" helper. Before anything moves it reads two masks from the
   untouched mesh: the folded wings (the membrane is thin: a ray cast inward along the normal leaves the skin again
   within 0.035 model units, where the body is 0.2 thick) and the lower jaw (head skin below the mouth line).
2. Turns the dragon to face Blender -Y (glTF +Z), stands it on z=0, scales it so the top of the head is --height
   metres up, and applies every transform.
3. Names the bones plainly. Tripo's names are partly wrong and its six "bone_*" joints unnamed, so the map below is
   made for this rig and checked against where each bone sits. The right hind leg has three bones where the left has
   four (the foot fused into the shin) and the right hip hangs from the left one: the hip is moved onto the pelvis and
   the leg rebuilt as the left's mirror, bones and weights (tripo_quadruped_retarget.mirror_short_legs).
4. Rigs what Tripo left out. The rig has no wing bones (Tripo weighted the membrane to the hips, the hind thighs and
   the back) and no jaw (one bone moves the whole snout). Each wing gets three spans (front, middle, back), each an
   inner and an outer bone from the hinge on the back out to the edge, placed from the membrane's own shape; the
   membrane is weighted to them by place along and across the wing, blended back into the body near the hinge. A Jaw
   bone hinges behind the corner of the mouth and takes the lower jaw.
5. Clips (scene at 24 fps, as the Quaternius sources). Retargeted with tripo_quadruped_retarget.retarget (world-space
   deltas, feet set to the source's foot height): Idle, Walk, Gallop, Death and HitReact from the Bull (a heavy
   animal: its stride and its fall suit a dragon better than the wolf's light trot), Attack from the Wolf's bite
   lunge with the jaw opened on top; the Gallop keeps only 30% of the Bull's tail turns (it flicks the tail straight
   up), and in Death the wing left on top falls open over the back (rigid, it stood up like a fin). Keyed here: Sleep, GetUp, FireBreathStart, FireBreath, TailSweep, WingBuffet.
   Keyed clips are posed by turns about world axes chained down the skeleton; standing feet are held where they
   stand at rest by two-bone IK (paws kept flat). After posing, every frame of every clip is checked on the skinned
   mesh: a tail dipping into the ground is lifted at its base, and anything else below the ground lifts the body;
   lying clips set the lowest point on the ground.
6. Exports one GLB (skin, armature, one animation per clip, exporter resampling off, texture as --texture px JPEG),
   then imports it again and lists the animations it carries.

Prints one line starting "MITHNAUR " with a JSON report: bone map, wing and jaw rigging, triangles, dimensions,
clips with their frame ranges, and with --check the lowest skin point of every clip.
"""

import argparse
import json
import math
import os
import sys

import bpy
from mathutils import Matrix, Quaternion, Vector
from mathutils.bvhtree import BVHTree

HERE = os.path.dirname(os.path.abspath(__file__)) if "__file__" in globals() else os.path.join(os.getcwd(), "tools", "blender")
REPO = os.path.dirname(os.path.dirname(HERE))
FPS = 24


sys.path.append(HERE)   # appended: this folder has an inspect.py that must not shadow the standard one
import tripo_quadruped_retarget  # noqa: E402  (its main() runs only as a script)

W = vars(tripo_quadruped_retarget)    # the warg script's functions, by name

FWD = Vector((0.0, -1.0, 0.0))    # where the dragon looks once turned (glTF +Z)
LEFT = Vector((1.0, 0.0, 0.0))    # the dragon's left
UP = Vector((0.0, 0.0, 1.0))
PITCH = Vector((-1.0, 0.0, 0.0))  # +deg about PITCH lifts whatever points forward; lowers what points back
YAW = UP                          # +deg about YAW turns what points forward to the dragon's left

# Tripo name -> plain name. Checked in rename(): sides by x, legs reach the ground, the head is the front.
TRIPO_NAMES = {
    "tripo::Root": "Root",
    "tripo::Spine_0": "Pelvis",            # carries the tail and both hips
    "bone_2": "TailBase",
    "tripo::Tail_0": "Tail1", "tripo::Tail_1": "Tail2", "tripo::Tail_2": "Tail3", "tripo::Tail_3": "Tail4",
    "tripo::Spine_1": "Spine",
    "tripo::Spine_2": "Chest",             # carries the neck and both front legs
    "tripo::Spine_3": "Withers",           # 12 vertices; parent of the three below
    "tripo::Spine_4": "Ridge",             # the back between the shoulders (dorsal spikes)
    "bone_21": "Breast",                   # the front of the chest under the neck
    "bone_22": "Brisket",                  # the chest's underside: swells for the fire breath
    "bone_9": "Neck1", "tripo::Head_0": "Neck2", "tripo::Head_1": "Head", "tripo::Head_2": "Snout",
    "tripo::0_Left_Limb_0": "FrontUpper.L", "tripo::0_Left_Limb_1": "FrontLower.L", "tripo::0_Left_Limb_2": "FrontFoot.L",
    "tripo::0_Right_Limb_0": "FrontUpper.R", "tripo::0_Right_Limb_1": "FrontLower.R", "tripo::0_Right_Limb_2": "FrontFoot.R",
    "bone_23": "Hip.L", "bone_28": "Hip.R",
    "tripo::1_Left_Limb_0": "HindUpper.L", "tripo::1_Left_Limb_1": "HindLower.L",
    "tripo::1_Left_Limb_2": "HindFoot.L", "tripo::1_Left_Limb_3": "HindToe.L",
    "tripo::1_Right_Limb_0": "HindUpper.R", "tripo::1_Right_Limb_1": "HindLower.R", "tripo::1_Right_Limb_2": "HindFoot.R",
}
TAIL = ["TailBase", "Tail1", "Tail2", "Tail3", "Tail4"]
NECK = ["Neck1", "Neck2", "Head"]
TORSO = ["Root", "Pelvis", "Spine", "Chest", "Withers", "Ridge", "Breast", "Brisket"]
SCALED = ["Brisket", "Breast"]      # keyed with scale in every clip (1 where unused), so no clip leaves a swell behind

BULL = dict(W["QUATERNIUS"])
BULL["tail"] = ["Tail1", "Tail2", "Tail3", "Tail4", "Tail5", "Tail6", "Tail7"]

# What comes from where: source file stem -> (profile, {source clip: our clip}).
RETARGETS = [
    ("Bull", BULL, {"Idle": "Idle", "Walk": "Walk", "Gallop": "Gallop", "Death": "Death",
                    "Idle_HitReact1": "HitReact"}),
    ("Wolf", W["QUATERNIUS"], {"Attack": "Attack"}),
]


def arguments():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    p = argparse.ArgumentParser()
    p.add_argument("--rig", required=True)
    p.add_argument("--output", required=True)
    p.add_argument("--height", type=float, default=2.5, help="top of the head above the ground, metres")
    p.add_argument("--texture", type=int, default=512)
    p.add_argument("--animals", default=os.path.join(REPO, "assets", "animations", "quaternius-animals"))
    p.add_argument("--clips", default="", help="comma list: make only these clips (for trials)")
    p.add_argument("--extra", default="", help="trials: extra retargets as Source:clip=Name,... (e.g. Wolf:Walk=WalkWolf)")
    p.add_argument("--check", action="store_true", help="measure the lowest skin point of every clip")
    return p.parse_args(argv)


def ss(a, b, x):
    t = max(0.0, min(1.0, (x - a) / (b - a)))
    return t * t * (3 - 2 * t)


# ---------------------------------------------------------------- masks, read on the untouched Tripo mesh

def read_masks(mesh):
    """Per vertex: wing membrane share (0..1) and lower-jaw share (0..1), in Tripo's own frame (+X front, +Y left)."""
    mw = mesh.matrix_world
    me = mesh.data
    pts = [mw @ v.co for v in me.vertices]
    nrm = [(mw.to_3x3() @ v.normal).normalized() for v in me.vertices]
    bvh = BVHTree.FromPolygons(pts, [tuple(p.vertices) for p in me.polygons])
    names = {g.index: g.name for g in mesh.vertex_groups}
    dominant = [names[max(v.groups, key=lambda g: g.weight).group] if v.groups else "" for v in me.vertices]
    thin = [0.0] * len(pts)
    for i, (p, n) in enumerate(zip(pts, nrm)):
        # the wings lie on the flanks between the shoulders and the hips, above the legs, off the midline;
        # the spur on each elbow is thin too but belongs to the foreleg (Tripo's front legs are 0_*_Limb_*)
        if not (-0.27 < p.x < 0.25 and p.z > 0.13 and abs(p.y) > 0.06) or dominant[i].startswith("tripo::0_"):
            continue
        hit = bvh.ray_cast(p - n * 0.0005, -n, 0.06)
        d = hit[3] if hit[0] is not None else 0.06
        thin[i] = 1.0 - ss(0.026, 0.04, d)
    # Smooth over the surface (positions merged: glTF splits vertices at UV seams) so the wrist and the leading
    # edge, a little thicker, join the membrane and the edge of the mask is soft.
    key = {}
    for i, p in enumerate(pts):
        key.setdefault((round(p.x, 4), round(p.y, 4), round(p.z, 4)), []).append(i)
    rep = {}
    for ids in key.values():
        for i in ids:
            rep[i] = ids[0]
    nb = {}
    for e in me.edges:
        a, b = rep[e.vertices[0]], rep[e.vertices[1]]
        if a != b:
            nb.setdefault(a, set()).add(b)
            nb.setdefault(b, set()).add(a)
    reps = sorted(set(rep.values()))
    val = {r: max(thin[i] for i in key[(round(pts[r].x, 4), round(pts[r].y, 4), round(pts[r].z, 4))]) for r in reps}
    for _ in range(3):
        val = {r: 0.5 * val[r] + 0.5 * (sum(val[q] for q in nb.get(r, ())) / max(1, len(nb.get(r, ())))) for r in reps}
    wing = [0.0 if dominant[i].startswith("tripo::0_") else ss(0.25, 0.6, val[rep[i]]) for i in range(len(pts))]
    # Lower jaw: head skin forward of the mouth corner and below the mouth line (corner (0.428, 0.4345), front of the
    # mouth (0.49, 0.42), read off a side render of the head).
    jaw = [0.0] * len(pts)
    for i, p in enumerate(pts):
        if p.x < 0.40 or abs(p.y) > 0.06:
            continue
        line = 0.4345 + (p.x - 0.428) * (0.42 - 0.4345) / (0.49 - 0.428)
        jaw[i] = ss(0.405, 0.43, p.x) * ss(0.0, 0.006, line - p.z)
    return pts, wing, jaw


# ---------------------------------------------------------------- skeleton

def rename(arm, meshes):
    missing = [n for n in TRIPO_NAMES if n not in arm.data.bones]
    if missing:
        raise SystemExit("not the Mithnaur rig: missing %s" % missing)
    for old, new in TRIPO_NAMES.items():
        arm.data.bones[old].name = new
        for m in meshes:
            g = m.vertex_groups.get(old)
            if g:
                g.name = new
    b = arm.data.bones
    for side, sign in (("L", 1), ("R", -1)):
        for n in ("FrontUpper", "HindUpper"):
            if (b["%s.%s" % (n, side)].head_local.x) * sign <= 0:
                raise SystemExit("%s.%s hangs on the wrong side" % (n, side))
    if not (b["Head"].head_local.y < b["Chest"].head_local.y < b["Pelvis"].head_local.y < b["Tail4"].head_local.y):
        raise SystemExit("head, chest, pelvis and tail are not in a row from front to back")
    if min(b["FrontFoot.L"].tail_local.z, b["HindToe.L"].tail_local.z) > 0.05:
        raise SystemExit("the legs do not reach the ground")
    # The right hip hangs from the left one: give it to the pelvis like its twin.
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.mode_set(mode="EDIT")
    arm.data.edit_bones["Hip.R"].parent = arm.data.edit_bones["Pelvis"]
    bpy.ops.object.mode_set(mode="OBJECT")


def vertex_weights(mesh):
    names = {g.index: g.name for g in mesh.vertex_groups}
    return [{names[g.group]: g.weight for g in v.groups if g.weight > 0.0} for v in mesh.data.vertices]


def set_weights(mesh, index, weights):
    """Replace one vertex's weights (normalised, at most four, tiny ones dropped)."""
    items = sorted(((n, w) for n, w in weights.items() if w > 0.01), key=lambda x: -x[1])[:4]
    total = sum(w for _, w in items) or 1.0
    for g in mesh.vertex_groups:
        g.remove([index])
    for n, w in items:
        g = mesh.vertex_groups.get(n) or mesh.vertex_groups.new(name=n)
        g.add([index], w / total, "REPLACE")


def add_bone(arm, name, head, tail, parent):
    eb = arm.data.edit_bones.new(name)
    eb.head, eb.tail = head, tail
    eb.parent = arm.data.edit_bones[parent]
    eb.use_connect = False
    eb.use_deform = True
    eb.roll = 0.0
    return eb


def rig_wings(arm, mesh, wing):
    """Three spans per wing, each an inner and an outer bone from the hinge out to the edge; membrane weighted to
    them by place along (front to back) and across (hinge to edge) the wing."""
    me = mesh.data
    pts = [v.co.copy() for v in me.vertices]    # transforms applied: local == world
    old = vertex_weights(mesh)
    report = {}
    torso = {n: (arm.data.bones[n].head_local, arm.data.bones[n].tail_local) for n in ("Chest", "Spine", "Pelvis")}

    def nearest_torso(p):
        def dist(seg):
            a, b = seg
            d = b - a
            t = max(0.0, min(1.0, (p - a).dot(d) / d.length_squared))
            return (a + d * t - p).length
        return min(torso, key=lambda n: dist(torso[n]))

    plans = {}
    for side, sign in (("L", 1.0), ("R", -1.0)):
        ids = [i for i, p in enumerate(pts) if wing[i] > 0.5 and p.x * sign > 0]
        ys = sorted(pts[i].y for i in ids)
        y0, y1 = ys[int(0.02 * len(ys))], ys[int(0.98 * len(ys))]
        span_len = y1 - y0
        stations = []
        for k, u in enumerate((0.16, 0.5, 0.84)):
            ys_ = y0 + span_len * u
            slab = [pts[i] for i in ids if abs(pts[i].y - ys_) < 0.12 * span_len]
            inner = sorted(slab, key=lambda p: abs(p.x))[:max(4, len(slab) // 7)]
            h = sum(inner, Vector()) / len(inner)
            far = sorted(slab, key=lambda p: (p - h).length)
            t = sum(far[-max(4, len(far) // 10):], Vector()) / max(4, len(far) // 10)
            dmax = (t - h).length
            midp = [p for p in slab if 0.42 * dmax < (p - h).length < 0.58 * dmax] or [(h + t) / 2]
            m = sum(midp, Vector()) / len(midp)
            h.y = t.y = m.y = ys_
            stations.append({"y": ys_, "hinge": h, "mid": m, "tip": t, "parent": nearest_torso(h),
                             "inner": "Wing%d.%s" % (k + 1, side), "outer": "Wing%dTip.%s" % (k + 1, side)})
        plans[side] = (ids, stations)

    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.mode_set(mode="EDIT")
    for side, (ids, stations) in plans.items():
        for s in stations:
            add_bone(arm, s["inner"], s["hinge"], s["mid"], s["parent"])
            add_bone(arm, s["outer"], s["mid"], s["tip"], s["inner"])
    bpy.ops.object.mode_set(mode="OBJECT")

    legs = ("Front", "Hind", "Hip")
    for side, sign in (("L", 1.0), ("R", -1.0)):
        stations = plans[side][1]
        changed = 0
        for i, p in enumerate(pts):
            f = wing[i]
            if f <= 0.0 or p.x * sign <= 0:
                continue
            # place along the wing: a blend of the two nearest spans
            if p.y <= stations[0]["y"]:
                share = [(stations[0], 1.0)]
            elif p.y >= stations[-1]["y"]:
                share = [(stations[-1], 1.0)]
            else:
                k = 0 if p.y < stations[1]["y"] else 1
                a, b = stations[k], stations[k + 1]
                t = (p.y - a["y"]) / (b["y"] - a["y"])
                share = [(a, 1.0 - t), (b, t)]
            wing_w = {}
            across = 0.0
            for s, sh in share:
                h, tip = s["hinge"], s["tip"]
                d = Vector((tip.x - h.x, 0.0, tip.z - h.z))
                q = Vector((p.x - h.x, 0.0, p.z - h.z))
                u = q.dot(d) / d.length_squared
                across += u * sh
                out = ss(0.3, 0.7, u)
                wing_w[s["inner"]] = wing_w.get(s["inner"], 0.0) + sh * (1.0 - out)
                wing_w[s["outer"]] = wing_w.get(s["outer"], 0.0) + sh * out
            g = f * ss(-0.05, 0.25, across)
            body = {n: w for n, w in old[i].items() if not n.startswith(legs)}   # never the legs
            tot = sum(body.values())
            body = {n: w / tot for n, w in body.items()} if tot > 1e-6 else {share[0][0]["parent"]: 1.0}
            new = {n: w * (1.0 - g) for n, w in body.items()}
            for n, w in wing_w.items():
                new[n] = new.get(n, 0.0) + w * g
            set_weights(mesh, i, new)
            changed += 1
        report[side] = {"vertices": changed,
                        "spans": [{"bones": [s["inner"], s["outer"]], "parent": s["parent"],
                                   "hinge": [round(c, 3) for c in s["hinge"]],
                                   "tip": [round(c, 3) for c in s["tip"]]} for s in stations]}
    return report


def rig_jaw(arm, mesh, jaw, m_world):
    """A Jaw bone from behind the mouth corner to the chin; the lower jaw's skin moves with it."""
    hinge = m_world @ Vector((0.415, 0.0, 0.437))
    chin = m_world @ Vector((0.49, 0.0, 0.415))
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.mode_set(mode="EDIT")
    add_bone(arm, "Jaw", hinge, chin, "Head")
    bpy.ops.object.mode_set(mode="OBJECT")
    old = vertex_weights(mesh)
    n = 0
    for i, j in enumerate(jaw):
        if j <= 0.0:
            continue
        new = {k: w * (1.0 - j) for k, w in old[i].items()}
        new["Jaw"] = new.get("Jaw", 0.0) + j
        set_weights(mesh, i, new)
        n += 1
    return {"vertices": n, "hinge": [round(c, 3) for c in hinge], "chin": [round(c, 3) for c in chin]}


# ---------------------------------------------------------------- posing

class Body:
    """The rest skeleton, and a solver from a Spec (turns about world axes, chained down the bones) to local keys."""

    def __init__(self, arm):
        self.arm = arm
        self.order = W["hierarchy_order"](arm)
        self.names = [b.name for b in self.order]
        self.parent = {b.name: (b.parent.name if b.parent else None) for b in self.order}
        self.rest = {b.name: b.matrix_local.copy() for b in self.order}
        self.rest3 = {n: m.to_3x3() for n, m in self.rest.items()}
        self.rel = {n: (self.rest[p].inverted() @ self.rest[n]) if p else self.rest[n] for n, p in self.parent.items()}
        self.root = self.order[0].name
        self.legs = {}
        for side in ("L", "R"):
            self.legs["front." + side] = ["FrontUpper." + side, "FrontLower." + side, "FrontFoot." + side]
            self.legs["hind." + side] = ["HindUpper." + side, "HindLower." + side, "HindFoot." + side, "HindToe." + side]

    def head(self, n):
        return self.rest[n].translation.copy()

    def forward(self, world_rot, root_pos):
        posed = {}
        for n in self.names:
            p = self.parent[n]
            pos = root_pos if p is None else (posed[p] @ self.rel[n]).translation
            posed[n] = Matrix.Translation(pos) @ world_rot[n].to_4x4()
        return posed

    def solve(self, spec):
        delta = {}
        for n in self.names:
            d = spec.rot.get(n, Quaternion()).to_matrix()
            p = self.parent[n]
            delta[n] = (spec.root_rot.to_matrix() @ d) if p is None else delta[p] @ d
        world_rot = {n: delta[n] @ self.rest3[n] for n in self.names}
        if spec.pivot == "hind":     # about the hind feet: the front rises, the hind legs stay put
            pivot = Vector((0.0, self.head("Pelvis").y, 0.0))
        else:
            pivot = spec.pivot if spec.pivot is not None else self.head(self.root)
        root_pos = pivot + spec.root_rot.to_matrix() @ (self.head(self.root) - pivot) + spec.root_off
        posed = self.forward(world_rot, root_pos)
        planted = [k for k in self.legs if k not in spec.free]
        for k in planted:
            c = self.legs[k]
            foot = c[2]
            rest_ankle = self.head(foot)
            goal_ankle = rest_ankle + spec.feet.get(k, Vector())
            # c[2] is the front paw (wrist down) or the hind metatarsus (hock down): it and the toe keep their rest
            # direction, so planting its head plants the whole foot
            hip, knee = posed[c[0]].translation, posed[c[1]].translation
            end_now = posed[c[2]].translation
            a, b = (knee - hip).length, (end_now - knee).length
            new_knee, new_end = W["two_bone"](hip, knee, end_now, goal_ankle, a, b)
            r1 = (knee - hip).rotation_difference(new_knee - hip).to_matrix()
            r2 = (r1 @ (end_now - knee)).rotation_difference(new_end - new_knee).to_matrix()
            world_rot[c[0]] = r1 @ world_rot[c[0]]
            world_rot[c[1]] = r2 @ r1 @ world_rot[c[1]]
            for n in c[2:]:
                world_rot[n] = spec.foot_rot.get(k, Quaternion()).to_matrix() @ self.rest3[n]
        if planted:
            posed = self.forward(world_rot, root_pos)
        basis = {}
        for n in self.names:
            p = self.parent[n]
            base = self.rest[n] if p is None else posed[p] @ self.rel[n]
            basis[n] = base.inverted() @ posed[n]
        return basis


class Spec:
    def __init__(self):
        self.rot = {}
        self.root_off = Vector()
        self.root_rot = Quaternion()
        self.pivot = None
        self.feet = {}        # leg -> offset of its planted ankle from rest
        self.foot_rot = {}    # leg -> world turn of the planted foot
        self.free = set()     # legs posed by turns (not planted)
        self.scale = {}

    def turn(self, bone, axis, deg):
        if abs(deg) > 1e-6:
            self.rot[bone] = Quaternion(axis, math.radians(deg)) @ self.rot.get(bone, Quaternion())

    def chain(self, bones, axis, deg, weights=None):
        """spread deg over the bones (by weights, default evenly)"""
        w = weights or [1.0] * len(bones)
        tot = sum(w)
        for b, x in zip(bones, w):
            self.turn(b, axis, deg * x / tot)


class Clip:
    def __init__(self, name, frames):
        self.name = name
        self.frames = frames
        self.rot = []      # per frame: bone -> Quaternion (local)
        self.loc = []      # per frame: root location (local)
        self.scale = []    # per frame: bone -> float


def basis_to_frame(body, basis, scale):
    rot = {}
    for n in body.names:
        rot[n] = basis[n].to_quaternion().normalized()
    return rot, basis[body.root].translation.copy(), dict(scale)


# ---------------------------------------------------------------- ground

class Ground:
    def __init__(self, body, mesh):
        self.body, self.mesh = body, mesh
        names = {g.index: g.name for g in mesh.vertex_groups}
        self.tail_vs = set()
        for v in mesh.data.vertices:
            if v.groups:
                g = max(v.groups, key=lambda g: g.weight)
                if names[g.group] in TAIL[1:]:
                    self.tail_vs.add(v.index)

    def pose(self, rot, loc, scale):
        arm = self.body.arm
        for n in self.body.names:
            pb = arm.pose.bones[n]
            pb.rotation_mode = "QUATERNION"
            pb.rotation_quaternion = rot[n]
            pb.location = loc if n == self.body.root else Vector()
            s = scale.get(n, 1.0)
            pb.scale = Vector((s, s, s))
        bpy.context.view_layer.update()

    def heights(self):
        dg = bpy.context.evaluated_depsgraph_get()
        e = self.mesh.evaluated_get(dg)
        m = e.to_mesh()
        zs = [v.co.z for v in m.vertices]
        cos = [v.co.copy() for v in m.vertices]
        e.to_mesh_clear()
        return zs, cos

    def fix(self, rot, loc, scale, mode, tol=0.01):
        """mode 'stand': lift a sinking tail at its base, then lift the body if anything else is below -tol.
        mode 'lie': the body's lowest point (tail aside) goes on the ground, then a sinking tail is lifted."""
        body = self.body
        root_rest = body.rest3[body.root]
        if mode == "lie":
            self.pose(rot, loc, scale)
            zs, _ = self.heights()
            low = min(z for i, z in enumerate(zs) if i not in self.tail_vs)
            loc = loc + root_rest.inverted() @ Vector((0.0, 0.0, -low))
        for _ in range(5):
            self.pose(rot, loc, scale)
            zs, cos = self.heights()
            low_i = min(self.tail_vs, key=lambda i: zs[i])
            if zs[low_i] >= -tol:
                break
            pb = body.arm.pose.bones["TailBase"]
            base = pb.head
            p = cos[low_i]
            d = Vector((p.x - base.x, p.y - base.y, 0.0))
            if d.length < 1e-4:
                break
            ang = math.atan2(-tol * 0.5 - zs[low_i], d.length) * 1.1
            axis = d.normalized().cross(UP)
            P = pb.matrix.to_quaternion()
            rot["TailBase"] = (rot["TailBase"] @ P.inverted() @ Quaternion(axis, ang) @ P).normalized()
        if mode == "lie":
            return rot, loc
        self.pose(rot, loc, scale)
        zs, _ = self.heights()
        low = min(zs)
        if low < -tol:
            loc = loc + root_rest.inverted() @ Vector((0.0, 0.0, -tol * 0.5 - low))
        return rot, loc


# ---------------------------------------------------------------- actions

def read_action(body, act, name):
    """A clip from an action keyed on every bone at the same frames (as retarget() writes them)."""
    curves = {}
    for fc in act.layers[0].strips[0].channelbags[0].fcurves:
        curves[(fc.data_path, fc.array_index)] = fc
    first = curves[('pose.bones["%s"].rotation_quaternion' % body.root, 0)]
    frames = [k.co[0] for k in first.keyframe_points]
    clip = Clip(name, frames)
    for fi, f in enumerate(frames):
        rot = {}
        for n in body.names:
            q = [curves[('pose.bones["%s"].rotation_quaternion' % n, i)].keyframe_points[fi].co[1] for i in range(4)]
            rot[n] = Quaternion(q)
        loc = Vector([curves[('pose.bones["%s"].location' % body.root, i)].keyframe_points[fi].co[1] for i in range(3)])
        clip.rot.append(rot)
        clip.loc.append(loc)
        clip.scale.append({})
    return clip


def write_action(body, clip):
    old = bpy.data.actions.get(clip.name)
    if old:
        old.name = "__old__" + clip.name
        bpy.data.actions.remove(old)
    act = bpy.data.actions.new(clip.name)
    act.use_fake_user = True
    slot = act.slots.new(id_type="OBJECT", name=body.arm.name)
    act.layers.new("Layer").strips.new(type="KEYFRAME")
    prev = {}
    for fi in range(len(clip.frames)):
        for n in body.names:
            q = clip.rot[fi][n]
            if n in prev and prev[n].dot(q) < 0:
                q = -q
                clip.rot[fi][n] = q
            prev[n] = q
    for n in body.names:
        path = 'pose.bones["%s"].rotation_quaternion' % n
        for i in range(4):
            W["fcurve_set"](act, slot, path, i, n, clip.frames, [r[n][i] for r in clip.rot])
    path = 'pose.bones["%s"].location' % body.root
    for i in range(3):
        W["fcurve_set"](act, slot, path, i, body.root, clip.frames, [l[i] for l in clip.loc])
    for n in SCALED:
        path = 'pose.bones["%s"].scale' % n
        for i in range(3):
            W["fcurve_set"](act, slot, path, i, n, clip.frames, [s.get(n, 1.0) for s in clip.scale])
    return act, slot


def key_clip(body, ground, name, seconds, fn, mode="stand", after=None):
    """fn(t, spec) poses one moment; every frame is solved, checked against the ground and stored."""
    n = max(1, int(round(seconds * FPS)))
    clip = Clip(name, [float(f) for f in range(n + 1)])
    for f in range(n + 1):
        spec = Spec()
        m = fn(f / FPS, spec) or mode
        basis = body.solve(spec)
        rot, loc, scale = basis_to_frame(body, basis, spec.scale)
        if after:
            rot, loc = after(f / FPS, rot, loc)
        rot, loc = ground.fix(rot, loc, scale, m)
        clip.rot.append(rot)
        clip.loc.append(loc)
        clip.scale.append(scale)
    return clip


def overlay(body, clip, fn):
    """Add local turns on top of a clip: fn(t) -> {bone: (axis_world_at_rest, degrees)}."""
    for fi, f in enumerate(clip.frames):
        t = (f - clip.frames[0]) / FPS
        for bone, (axis, deg) in fn(t).items():
            local_axis = body.rest3[bone].inverted() @ axis
            clip.rot[fi][bone] = clip.rot[fi][bone] @ Quaternion(local_axis, math.radians(deg))


# ---------------------------------------------------------------- the keyed clips

TAU = 2 * math.pi


def env(t, keys):
    """keys: [(time, value[, 'in'|'out'|'lin'])...] -> value at t, smooth between keys"""
    if t <= keys[0][0]:
        return keys[0][1]
    for a, b in zip(keys, keys[1:]):
        if t <= b[0]:
            s = (t - a[0]) / (b[0] - a[0])
            kind = b[2] if len(b) > 2 else "smooth"
            s = s * s * s if kind == "in" else (1 - (1 - s) ** 3 if kind == "out" else (s if kind == "lin" else s * s * (3 - 2 * s)))
            return a[1] + (b[1] - a[1]) * s
    return keys[-1][1]


def wings(spec, lift=0.0, spread=0.0, sweep=0.0, droop=0.0):
    """lift: inner spans turn up and out about the hinge (deg); spread: the outer spans open further; sweep: the whole
    wing swings forward (+) about the vertical; droop: the back edge lowers (folding tighter)."""
    for side, sgn in (("L", 1.0), ("R", -1.0)):
        for k in (1, 2, 3):
            inner, outer = "Wing%d.%s" % (k, side), "Wing%dTip.%s" % (k, side)
            # +deg about FWD rolls the dragon's left side up: lifts the left wing, lowers the right
            spec.turn(inner, FWD, sgn * (lift + droop * (k - 1) * 0.5))
            spec.turn(inner, YAW, -sgn * sweep * (0.6 + 0.2 * k))
            spec.turn(outer, FWD, sgn * spread)


def neck(spec, pitch=0.0, yaw=0.0, head_pitch=0.0, roll=0.0):
    spec.chain(["Neck1", "Neck2"], PITCH, pitch, [1.0, 1.2])
    spec.chain(["Neck1", "Neck2", "Head"], YAW, yaw, [1.0, 1.0, 0.6])
    spec.turn("Head", PITCH, head_pitch)
    if roll:
        spec.turn("Head", FWD, roll)


def tail(spec, lift=0.0, swing=0.0, curl=0.0, wave=None):
    """lift: whole tail up (deg spread down the chain); swing: toward the dragon's left (+) at the base;
    curl: toward the left, growing toward the tip; wave(u) -> extra swing per bone at place u (0 base .. 1 tip)."""
    n = len(TAIL)
    for i, b in enumerate(TAIL):
        u = i / (n - 1)
        spec.turn(b, LEFT, lift / n)                 # +deg about LEFT raises a tail that points back
        s = (swing if i == 0 else 0.0) + curl * (0.5 + u) / n + (wave(u) if wave else 0.0)
        spec.turn(b, YAW, -s)                        # +deg about YAW swings what points back to the right


def fold_front(spec, side, k):
    """k 0..1: the foreleg folds under the chest, forearm flat on the ground pointing forward, paw down."""
    spec.free.add("front." + side)
    spec.turn("FrontUpper." + side, PITCH, -70 * k)     # elbow swings back
    spec.turn("FrontLower." + side, PITCH, 150 * k)     # forearm folds forward
    spec.turn("FrontFoot." + side, PITCH, -80 * k)      # paw flat


def fold_hind(spec, side, k):
    """k 0..1: the hind leg folds like a lying cat's: knee forward, shin back, metatarsus forward on the ground."""
    spec.free.add("hind." + side)
    spec.turn("HindUpper." + side, PITCH, 60 * k)      # knee forward
    spec.turn("HindLower." + side, PITCH, -120 * k)    # shin back
    spec.turn("HindFoot." + side, PITCH, 150 * k)     # metatarsus forward along the ground
    spec.turn("HindToe." + side, PITCH, -90 * k)      # paw flat


def sleep_pose(spec, t=0.0, k=1.0):
    """the curled sleep, k 0..1 of the way there; t drives the slow breathing (4 s)"""
    breath = math.sin(TAU * t / 4.0)
    for s in ("L", "R"):
        fold_front(spec, s, k)
        fold_hind(spec, s, k)
    spec.turn("Spine", YAW, 12 * k)                  # the body bends a little toward the curl
    spec.turn("Chest", YAW, 10 * k)
    spec.turn("Pelvis", YAW, -8 * k)
    # the neck lowers first (turns about world axes compose: pitch the raised neck down, then swing it round)
    spec.chain(["Neck1", "Neck2"], PITCH, -72 * k, [1.0, 1.0])
    spec.turn("Head", PITCH, 24 * k)
    spec.chain(["Neck1", "Neck2", "Head"], YAW, 150 * k, [1.0, 1.2, 0.5])
    spec.turn("Head", FWD, -14 * k)                  # cheek tips toward the ground
    tail(spec, lift=-10 * k, swing=25 * k, curl=170 * k)
    wings(spec, lift=-4 * k)
    spec.chain(["Spine", "Chest"], PITCH, 1.2 * breath * k)
    spec.scale["Brisket"] = 1.0 + 0.05 * k * (0.5 + 0.5 * breath)
    spec.scale["Breast"] = 1.0 + 0.03 * k * (0.5 + 0.5 * breath)
    spec.turn("Jaw", PITCH, 0.0)
    return "lie"


def clip_sleep(t, spec):
    return sleep_pose(spec, t, 1.0)


def clip_getup(t, spec):
    """the wake: the head lifts, the forelegs push the front up, then the hind legs rise; a shake to finish"""
    T = 2.4
    u = t / T
    head = env(u, [(0, 0), (0.35, 1)])
    fr = env(u, [(0, 0), (0.2, 0), (0.55, 1)])
    hi = env(u, [(0, 0), (0.42, 0), (0.82, 1)])
    curl = env(u, [(0, 0), (0.15, 0), (0.75, 1)])
    for s in ("L", "R"):
        fold_front(spec, s, 1.0 - fr)
        fold_hind(spec, s, 1.0 - hi)
    k = 1.0 - curl
    spec.turn("Spine", YAW, 12 * k)
    spec.turn("Chest", YAW, 10 * k)
    spec.turn("Pelvis", YAW, -8 * k)
    nk = 1.0 - head
    spec.chain(["Neck1", "Neck2"], PITCH, -72 * nk + 14 * math.sin(math.pi * head) * (1 - hi))
    spec.turn("Head", PITCH, 24 * nk)
    spec.chain(["Neck1", "Neck2", "Head"], YAW, 150 * (1.0 - curl) * (0.4 + 0.6 * nk), [1.0, 1.2, 0.5])
    spec.turn("Head", FWD, -14 * nk)
    tail(spec, lift=-10 * k, swing=25 * k, curl=170 * k)
    wings(spec, lift=-4 * k + 10 * math.sin(math.pi * env(u, [(0, 0), (0.82, 0), (1.0, 1)])))
    # the front rises first: pitch the body up about the hips while the forelegs are longer than the hind
    spec.pivot = "hind"
    spec.root_rot = Quaternion(PITCH, math.radians(9 * (fr - hi)))
    spec.scale["Brisket"] = 1.0 + 0.05 * k
    spec.scale["Breast"] = 1.0 + 0.03 * k
    return "lie"


def clip_fire_start(t, spec):
    """0.8 s: the head rears back and up, the chest swells, the wings lift a little; feet stay planted"""
    u = env(t, [(0, 0), (0.62, 1, "out"), (0.8, 1.0)])
    neck(spec, pitch=34 * u, head_pitch=-12 * u)
    spec.chain(["Spine", "Chest"], PITCH, 6 * u)
    spec.pivot = "hind"
    spec.root_rot = Quaternion(PITCH, math.radians(4 * u))
    spec.root_off = Vector((0.0, 0.08 * u, 0.0))
    wings(spec, lift=18 * u, spread=8 * u)
    tail(spec, lift=6 * u)
    spec.scale["Brisket"] = 1.0 + 0.16 * u
    spec.scale["Breast"] = 1.0 + 0.10 * u
    spec.turn("Jaw", PITCH, -6 * u)


def clip_fire(t, spec):
    """1.5 s: from the reared pose the head thrusts forward and low, jaws wide, a long exhale; then recovers"""
    rear = env(t, [(0, 1), (0.22, 0, "in"), (1.5, 0)])
    thrust = env(t, [(0, 0), (0.22, 1, "in"), (1.0, 0.9), (1.5, 0)])
    jaw = env(t, [(0, 0.15), (0.2, 1, "in"), (1.02, 0.9), (1.35, 0)])
    breath = env(t, [(0, 1), (0.2, 0.9), (1.05, -0.35, "lin"), (1.5, 0)])
    neck(spec, pitch=34 * rear - 22 * thrust, head_pitch=-12 * rear + 8 * thrust,
         yaw=6 * math.sin(TAU * (t - 0.2) / 1.6) * thrust)
    spec.chain(["Spine", "Chest"], PITCH, 6 * rear - 5 * thrust)
    spec.pivot = "hind"
    spec.root_rot = Quaternion(PITCH, math.radians(4 * rear - 3 * thrust))
    spec.root_off = Vector((0.0, 0.08 * rear - 0.14 * thrust, -0.04 * thrust))
    wings(spec, lift=18 * rear + 6 * thrust, spread=8 * rear + 4 * thrust)
    tail(spec, lift=6 * rear)
    spec.scale["Brisket"] = 1.0 + 0.16 * max(breath, -0.4) * (1 if breath > 0 else 0.25)
    spec.scale["Breast"] = 1.0 + 0.10 * max(breath, 0.0)
    spec.turn("Jaw", PITCH, -34 * jaw)


def clip_tail_sweep(t, spec):
    """1.2 s: the body turns to its left, swinging the hindquarters and the lifted tail round in a wide arc to
    the right and behind; the tail whips (the tip lags the base), then everything returns"""
    s = env(t, [(0, 0), (0.25, -0.25), (0.62, 1, "in"), (0.8, 1.05), (1.2, 0)])
    whip = env(t, [(0, 0), (0.3, 0), (0.62, 1, "in"), (0.75, 1.4), (0.95, 0.5), (1.2, 0)])
    lift = env(t, [(0, 0), (0.3, 1), (0.85, 1), (1.2, 0)])
    spec.root_rot = Quaternion(YAW, math.radians(10 * s))
    spec.turn("Pelvis", YAW, 14 * s)
    spec.turn("Spine", YAW, -6 * s)
    spec.turn("Chest", YAW, -6 * s)
    neck(spec, yaw=16 * s, pitch=-4 * lift)
    tail(spec, lift=22 * lift, swing=-30 * s, curl=-55 * whip)
    wings(spec, lift=6 * lift)
    spec.root_off = Vector((0.0, 0.0, -0.05 * lift))


def clip_wing_buffet(t, spec):
    """1.2 s: the folded wings snap partway open out to the sides, rise and draw back, beat down and forward once,
    then fold; the front rises with the beat and settles"""
    open_ = env(t, [(0, 0), (0.2, 1, "out"), (0.78, 1), (1.08, 0, "in"), (1.2, 0)])
    beat = env(t, [(0, 0), (0.2, -0.6), (0.36, -1), (0.56, 1, "in"), (0.7, 0.9), (1.0, 0), (1.2, 0)])
    wings(spec, lift=60 * open_ - 22 * beat, spread=14 * open_ - 8 * max(beat, 0.0), sweep=26 * beat)
    rise = env(t, [(0, 0), (0.25, 0.3), (0.5, 1), (0.7, 0.8), (1.2, 0)])
    spec.pivot = "hind"
    spec.root_rot = Quaternion(PITCH, math.radians(5 * rise))
    spec.root_off = Vector((0.0, 0.05 * beat, 0.0))
    neck(spec, pitch=14 * rise - 6 * max(beat, 0), head_pitch=-6 * rise)
    spec.chain(["Spine", "Chest"], PITCH, 4 * rise)
    tail(spec, lift=8 * rise)
    spec.scale["Brisket"] = 1.0 + 0.06 * rise
    spec.turn("Jaw", PITCH, -14 * env(t, [(0, 0), (0.45, 0), (0.6, 1), (0.9, 0)]))


KEYED = [
    ("Sleep", 4.0, clip_sleep, "lie"),
    ("GetUp", 2.4, clip_getup, "lie"),
    ("FireBreathStart", 0.8, clip_fire_start, "stand"),
    ("FireBreath", 1.5, clip_fire, "stand"),
    ("TailSweep", 1.2, clip_tail_sweep, "stand"),
    ("WingBuffet", 1.2, clip_wing_buffet, "stand"),
]


# ---------------------------------------------------------------- retargeting

def retarget_from(path, profile, wanted, arm, meshes, parts, report):
    s_arm, s_meshes, s_actions = W["import_glb"](path)
    s_arm.name = "SourceArmature"
    for a in s_actions:
        a.name = "SRC__" + a.name
    if s_arm.animation_data:
        s_arm.animation_data.action = None
        for tr in list(s_arm.animation_data.nla_tracks):
            s_arm.animation_data.nla_tracks.remove(tr)
    for pb in s_arm.pose.bones:
        pb.matrix_basis = Matrix.Identity(4)
    bpy.context.view_layer.update()
    s_cent = W["weight_centroids"](s_arm, s_meshes)
    t_cent = W["weight_centroids"](arm, meshes)
    mapping = W["build_map"](arm, parts, t_cent, s_arm, s_cent, profile)
    s_floor = min(p.z for p in W["mesh_points"](s_meshes))
    s_hip = (s_arm.matrix_world @ s_arm.data.bones[profile["hips"]].head_local).z - s_floor
    t_hip = arm.data.bones["Pelvis"].head_local.z
    hip_scale = t_hip / s_hip
    for m in s_meshes:
        bpy.data.objects.remove(m)
    legs = []
    for kind in ("front", "hind"):
        for side in ("L", "R"):
            legs.append({"chain": parts["%s.%s" % (kind, side)], "source_foot": profile["%s_foot" % kind][:-1] + side})
    ref = next((a for a in s_actions if a.name == "SRC__Idle"), None)
    s_ref = W["reference_pose"](s_arm, ref)
    out = {}
    for src_name, name in wanted.items():
        sa = bpy.data.actions.get("SRC__" + src_name)
        if sa is None:
            raise SystemExit("%s has no clip %s" % (path, src_name))
        act, slot, rng = W["retarget"](arm, s_arm, mapping, "Pelvis", profile["hips"], hip_scale, sa, name, legs, s_ref)
        out[name] = act
    report.setdefault("bone_map", {})[os.path.basename(path)] = {
        t: " + ".join(n if w == 1.0 else "%s*%.2f" % (n, w) for n, w in srcs) for t, srcs in mapping.items()}
    report.setdefault("hip_scale", {})[os.path.basename(path)] = round(hip_scale, 4)
    bpy.data.objects.remove(s_arm)
    for a in s_actions:
        bpy.data.actions.remove(a)
    arm.animation_data.action = None
    for pb in arm.pose.bones:
        pb.matrix_basis = Matrix.Identity(4)
    return out


def damp(body, clip, bones, keep):
    """keep only a share of a clip's turns on some bones (the Bull's gallop flicks its tail straight up)"""
    for rot in clip.rot:
        for b in bones:
            q = rot[b]
            if q.w < 0:
                q = -q
            rot[b] = Quaternion().slerp(q, keep)


def death_wings(body, ground, clip):
    """As the body rolls onto its side, the wing left on top falls open over the back onto the ground and the one
    underneath folds tight (Tripo's wings are rigid to the body otherwise, and the upper one stood up like a fin)."""
    last = len(clip.frames) - 1
    ground.pose(clip.rot[last], clip.loc[last], clip.scale[last])
    pbs = body.arm.pose.bones
    up = "L" if pbs["Wing2.L"].head.z > pbs["Wing2.R"].head.z else "R"
    n = clip.frames[-1] - clip.frames[0]
    for fi, f in enumerate(clip.frames):
        u = env((f - clip.frames[0]) / n, [(0, 0), (0.4, 0), (0.85, 1, "in"), (1, 1)])
        for side, sgn in (("L", 1.0), ("R", -1.0)):
            lift, spread = (125 * u, 15 * u) if side == up else (-8 * u, 0.0)
            for k in (1, 2, 3):
                for bone, deg in (("Wing%d.%s" % (k, side), lift), ("Wing%dTip.%s" % (k, side), spread)):
                    local_axis = body.rest3[bone].inverted() @ FWD
                    clip.rot[fi][bone] = clip.rot[fi][bone] @ Quaternion(local_axis, math.radians(sgn * deg))
    return up


def bite(t, length):
    """the jaw opens as the head lunges and snaps shut at the end of the lunge (Wolf Attack: lunge peaks ~0.55)"""
    u = t / length
    return env(u, [(0, 0), (0.25, 0.2), (0.45, 1, "out"), (0.58, 1), (0.66, 0, "in"), (1, 0)])


# ---------------------------------------------------------------- checks and export

def check_clip(ground, clip):
    low, at = 1e9, None
    for fi in range(len(clip.frames)):
        ground.pose(clip.rot[fi], clip.loc[fi], clip.scale[fi])
        zs, _ = ground.heights()
        z = min(zs)
        if z < low:
            low, at = z, clip.frames[fi]
    return {"lowest_m": round(low, 4), "at_frame": at}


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
        img.name = "Image_0"
        out.append({"name": img.name, "before": before, "after": list(img.size)})
    return out


def main():
    args = arguments()
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.render.fps = FPS
    report = {"rig": args.rig, "output": args.output}

    # 1. The rig, its helper dropped; masks read before anything moves.
    arm, meshes, acts = W["import_glb"](args.rig)
    for a in acts:
        bpy.data.actions.remove(a)
    if arm.animation_data:
        arm.animation_data_clear()
    if len(meshes) != 1:
        raise SystemExit("expected one skinned mesh, found %d" % len(meshes))
    mesh = meshes[0]
    _, wing, jaw = read_masks(mesh)

    # 2. Facing -Y, on the ground, the head --height up, transforms applied.
    rot = Matrix.Rotation(math.radians(-90), 4, "Z")      # Tripo faces +X
    pts = [rot @ p for p in W["mesh_points"](meshes)]
    lo = Vector([min(p[i] for p in pts) for i in range(3)])
    hi = Vector([max(p[i] for p in pts) for i in range(3)])
    k = args.height / (hi.z - lo.z)
    centre = Vector(((lo.x + hi.x) / 2, (lo.y + hi.y) / 2, lo.z))
    m_world = Matrix.Scale(k, 4) @ Matrix.Translation(-centre) @ rot
    W["bake_transform"](arm, meshes, m_world)
    for mod in mesh.modifiers:
        if mod.type == "ARMATURE":
            mod.object = arm
    if mesh.data.shape_keys:
        mesh.shape_key_clear()
    report["scale"] = round(k, 4)

    # 3. Plain names, the right hip on the pelvis, the short right hind leg rebuilt as the left's mirror.
    rename(arm, meshes)
    parts = {"root": "Root", "pelvis": "Pelvis", "spine": ["Spine", "Chest"], "neck": NECK, "tail": TAIL,
             "front.L": ["FrontUpper.L", "FrontLower.L", "FrontFoot.L"],
             "front.R": ["FrontUpper.R", "FrontLower.R", "FrontFoot.R"],
             "hind.L": ["HindUpper.L", "HindLower.L", "HindFoot.L", "HindToe.L"],
             "hind.R": ["HindUpper.R", "HindLower.R", "HindFoot.R"]}
    report["leg_fixes"] = W["mirror_short_legs"](arm, meshes, parts)
    # mirror_short_legs builds the missing bone from a new, zero-length edit bone, which keeps Blender's default
    # direction (the right hind toe pointed straight up); square every rebuilt bone with its twin's mirror.
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.mode_set(mode="EDIT")
    ebs = arm.data.edit_bones
    for fix in report["leg_fixes"]:
        kind, side = fix["leg"].split(".")
        twin = "L" if side == "R" else "R"
        for n in parts["%s.%s" % (kind, twin)]:
            a, b = ebs[n], ebs[n[:-1] + side]
            b.head = Vector((-a.head.x, a.head.y, a.head.z))
            b.tail = Vector((-a.tail.x, a.tail.y, a.tail.z))
            b.roll = -a.roll
    bpy.ops.object.mode_set(mode="OBJECT")
    report["bones_renamed"] = TRIPO_NAMES

    # 4. Wings and jaw.
    report["wings"] = rig_wings(arm, mesh, wing)
    report["jaw"] = rig_jaw(arm, mesh, jaw, m_world)
    arm.name = arm.data.name = "Armature"
    mesh.name = mesh.data.name = "Mithnaur"
    for pb in arm.pose.bones:
        pb.rotation_mode = "QUATERNION"
        pb.matrix_basis = Matrix.Identity(4)
    bpy.context.view_layer.update()
    body = Body(arm)
    ground = Ground(body, mesh)
    wanted = [c for c in args.clips.split(",") if c]

    # 5. Clips.
    arm.animation_data_create()
    clips = {}
    sources = list(RETARGETS)
    for spec in [x for x in args.extra.split(",") if x]:
        src, rest = spec.split(":")
        a, b = rest.split("=")
        sources.append((src, BULL if src in ("Bull", "Horse", "Stag") else W["QUATERNIUS"], {a: b}))
    for src, profile, names in sources:
        names = {a: b for a, b in names.items() if not wanted or b in wanted}
        if not names:
            continue
        for name, act in retarget_from(os.path.join(args.animals, src + ".glb"), profile, names, arm, meshes,
                                       parts, report).items():
            clip = read_action(body, act, name)
            bpy.data.actions.remove(act)
            if name.startswith("Attack"):
                length = (clip.frames[-1] - clip.frames[0]) / FPS
                overlay(body, clip, lambda t: {"Jaw": (PITCH, -38 * bite(t, length))})
            if name.startswith("Gallop"):
                damp(body, clip, TAIL, 0.3)
            if name.startswith("Death"):
                report.setdefault("death_wing_on_top", {})[name] = death_wings(body, ground, clip)
            mode = "stand"
            for fi in range(len(clip.frames)):
                clip.rot[fi], clip.loc[fi] = ground.fix(clip.rot[fi], clip.loc[fi], clip.scale[fi], mode)
            clips[name] = clip
    for name, secs, fn, mode in KEYED:
        if wanted and name not in wanted:
            continue
        clips[name] = key_clip(body, ground, name, secs, fn, mode)

    # GetUp ends where Idle starts, so the two join without a pop.
    if "GetUp" in clips and "Idle" in clips:
        g, idle = clips["GetUp"], clips["Idle"]
        n = len(g.frames)
        for fi in range(n):
            w = ss(0.8, 1.0, fi / (n - 1))
            for b in body.names:
                q0, q1 = g.rot[fi][b], idle.rot[0][b]
                if q0.dot(q1) < 0:
                    q1 = -q1
                g.rot[fi][b] = q0.slerp(q1, w)
            g.loc[fi] = g.loc[fi].lerp(idle.loc[0], w)

    if args.check:
        report["checks"] = {n: check_clip(ground, c) for n, c in clips.items()}

    order = ["Idle", "Walk", "Gallop", "Attack", "HitReact", "Death", "Sleep", "GetUp",
             "FireBreathStart", "FireBreath", "TailSweep", "WingBuffet"]
    order += [n for n in clips if n not in order]
    ad = arm.animation_data
    for name in order:
        if name not in clips:
            continue
        act, slot = write_action(body, clips[name])
        tr = ad.nla_tracks.new()
        tr.name = name
        st = tr.strips.new(name, int(clips[name].frames[0]), act)
        st.action_slot = slot
        tr.mute = True
    report["clips"] = [{"name": n, "frames": [clips[n].frames[0], clips[n].frames[-1]],
                        "seconds": round((clips[n].frames[-1] - clips[n].frames[0]) / FPS, 3)}
                       for n in order if n in clips]
    ad.action = None
    for pb in arm.pose.bones:
        pb.matrix_basis = Matrix.Identity(4)
    for o in list(bpy.data.objects):
        if o is not arm and o is not mesh:
            bpy.data.objects.remove(o)

    # 6. Texture, export, re-import.
    report["textures"] = shrink_texture(args.texture)
    bpy.context.view_layer.update()
    pts = W["mesh_points"]([mesh])
    lo = Vector([min(p[i] for p in pts) for i in range(3)])
    hi = Vector([max(p[i] for p in pts) for i in range(3)])
    report["dimensions_m"] = {"width_x": round(hi.x - lo.x, 3), "length_y": round(hi.y - lo.y, 3),
                              "height_z": round(hi.z - lo.z, 3), "floor_z": round(lo.z, 4)}
    report["triangles"] = sum(len(p.vertices) - 2 for p in mesh.data.polygons)
    report["bones"] = len(arm.data.bones)
    bpy.ops.object.select_all(action="DESELECT")
    arm.select_set(True)
    mesh.select_set(True)
    bpy.context.view_layer.objects.active = arm
    bpy.ops.export_scene.gltf(
        filepath=args.output, export_format="GLB", use_selection=True,
        export_apply=False, export_skins=True, export_def_bones=False, export_morph=False,
        export_animations=True, export_animation_mode="ACTIONS", export_force_sampling=False,
        export_frame_range=False, export_reset_pose_bones=True, export_yup=True,
        export_cameras=False, export_lights=False,
        export_image_format="JPEG", export_jpeg_quality=85, export_materials="EXPORT")

    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=args.output)
    report["reimported"] = {"objects": sorted("%s:%s" % (o.type, o.name) for o in bpy.data.objects),
                            "animations": sorted(a.name for a in bpy.data.actions),
                            "images": [(i.name, list(i.size)) for i in bpy.data.images]}
    print("MITHNAUR " + json.dumps(report))


if __name__ == "__main__":
    main()
