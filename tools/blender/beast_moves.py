"""Moves of its own for a beast that already carries a borrowed animal's clips, and the floor under all of them.

    $BLENDER_BIN -b --factory-startup -P tools/blender/beast_moves.py -- --input retargeted.glb --output finished.glb \
        [--moves dragon|scaly] [--wings Extra14+Extra15+Extra16,Extra27+Extra28+Extra29]

Runs on the output of tripo_quadruped_retarget.py (its bone names, facing -Y in Blender). A borrowed clip knows
nothing of a longer tail, a deeper chest or wings: the tail goes through the floor in a lunge and the fallen body lies
half under it. So every clip is sampled and mended:

- --wings names the left and the right wing's bones, root first (the left side is +X): they beat gently in every clip
  and fold in Death;
- Death: the trunk is raised until it lies on the floor, then neck, legs, tail and wings are bent up from their roots
  outward until each lies on it too;
  With --head-up the neck lifts the head first, for a round skull that its own turn would leave in the floor;
- the other clips: only the tail and the wings are bent up; the feet stay as the retarget planted them.

--moves dragon adds Sleep, GetUp, FireBreathStart, FireBreath, TailSweep and WingBuffet; --moves scaly adds TailSlap,
ClawRake and Hiss. Both add HitReact. Prints "BEAST_MOVES " and a JSON report: per clip the lowest skin point before
and after, in parts of the body's height.
"""

import argparse
import json
import math
import os
import sys

import bpy
import numpy as np
from mathutils import Matrix, Vector

sys.path.append(os.path.dirname(os.path.abspath(__file__)) if "__file__" in globals() else os.path.join(os.getcwd(), "tools", "blender"))
sys.path.append(os.path.join(sys.path[-1], ".."))
import write_guard  # noqa: E402
from clip_kit import ease, env  # noqa: E402

X, Y, Z = np.eye(3)
TRUNK = ("Root", "Pelvis", "Spine", "Chest", "FrontUpper", "HindUpper", "TailBase")


def arguments():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    p = argparse.ArgumentParser()
    p.add_argument("--input", required=True, help="a GLB by tripo_quadruped_retarget.py")
    p.add_argument("--output", required=True)
    p.add_argument("--moves", default="", choices=["", "dragon", "scaly"])
    p.add_argument("--wings", default="", help="LEFT,RIGHT: each wing's bones from the shoulder out, joined by +")
    p.add_argument("--clips", default="", help="only these clips (comma list), for trials")
    p.add_argument("--head-up", action="store_true", help="the neck lifts a fallen head out of the floor before the head turns")
    return write_guard.parse(p, argv)


def turning(axis, degrees, pivot):
    m = np.array(Matrix.Rotation(math.radians(degrees), 4, Vector(axis)))
    m[:3, 3] = pivot - m[:3, :3] @ pivot
    return m


class Beast:
    """The rig as plain arrays: a pose is each bone's world matrix, so that a turn, the skin and the floor are quick."""

    def __init__(self, arm, mesh, wings):
        self.arm, self.mesh, self.wings = arm, mesh, wings
        self.names = [b.name for b in arm.data.bones]
        self.at = {n: i for i, n in enumerate(self.names)}
        self.up = [self.at[b.parent.name] if b.parent else -1 for b in arm.data.bones]
        self.under = [[self.at[c.name] for c in [b] + b.children_recursive] for b in arm.data.bones]
        self.world = np.array(arm.matrix_world)
        self.rest = np.array([self.world @ np.array(b.matrix_local) for b in arm.data.bones])
        self.unrest = np.linalg.inv(self.rest)
        count = len(mesh.data.vertices)
        points = np.ones((count, 4))
        points[:, :3] = [mesh.matrix_world @ v.co for v in mesh.data.vertices]
        held = {g.index: self.at[g.name] for g in mesh.vertex_groups if g.name in self.at}
        self.bone = np.zeros((count, 4), int)
        self.weight = np.zeros((count, 4))
        for v in mesh.data.vertices:
            groups = sorted(((g.weight, held[g.group]) for g in v.groups if g.group in held), reverse=True)[:4]
            total = sum(w for w, _ in groups) or 1.0
            for k, (w, b) in enumerate(groups):
                self.bone[v.index, k], self.weight[v.index, k] = b, w / total
        self.points = points
        self.height = float(np.ptp(points[:, 2]))
        self.own = [np.nonzero(self.bone[:, 0] == i)[0] for i in range(len(self.names))]
        named = [n.split(".")[0] for n in self.names]
        self.trunk = np.concatenate([self.own[i] for i, n in enumerate(named) if n.startswith(TRUNK)])
        self.tail = [i for i, n in enumerate(named) if n.startswith("Tail")]
        self.neck = [i for i, n in enumerate(named) if n.startswith("Neck")] + [self.at["Head"]]
        self.legs = [i for i, n in enumerate(named) if n.startswith(("Front", "Hind")) and "Upper" not in n]
        self.wing = [i for w in wings for i in self.under[self.at[w[0]]]]
        self.feet = [i for i, n in enumerate(named) if n.endswith("Foot")]
        toes = {k for i in self.feet for k in self.under[i][1:]}
        self.legs = [i for i in self.legs if i not in toes]
        self.extra = [i for i, n in enumerate(named) if n.startswith("Extra") and i not in self.wing and i not in toes]
        self.arms = [self.at[n] for w in wings for n in w]
        for i in self.feet + [self.at[w[-1]] for w in wings]:
            self.own[i] = np.concatenate([self.own[k] for k in self.under[i]])

    def skin(self, pose, which=None):
        which = slice(None) if which is None else which
        moved = pose @ self.unrest
        spots = np.einsum("vkij,vj->vki", moved[self.bone[which]], self.points[which])
        return np.einsum("vki,vk->vi", spots, self.weight[which])[:, :3]

    def lowest(self, pose, which=None):
        return float(self.skin(pose, which)[:, 2].min())

    def turn(self, pose, name, axis, degrees):
        i = self.at.get(name) if isinstance(name, str) else name
        if i is not None and abs(degrees) > 1e-6:
            pose[self.under[i]] = turning(axis, degrees, pose[i, :3, 3]) @ pose[self.under[i]]

    def lift(self, pose, by):
        pose[:, 2, 3] += by

    def above(self, pose, chain, sunk, whole=False):
        """Bend the bones of `chain`, roots first, until the skin each one carries (a foot's with its toes, a wing hand's with
        its fingers; with `whole` all that hangs from the bone) is no more than `sunk` under the floor."""
        for i in sorted(chain, key=self.depth):
            own = np.concatenate([self.own[k] for k in self.under[i]]) if whole else self.own[i]
            if not len(own) or self.lowest(pose, own) >= -sunk:
                continue
            spots = self.skin(pose, own)
            way = spots[spots[:, 2].argmin()] - pose[i, :3, 3]
            flat = np.array([way[0], way[1], 0.0])
            if np.linalg.norm(flat) < 0.25 * np.linalg.norm(way):
                flat = flat + Y * np.linalg.norm(way)
            axis = np.cross(flat / np.linalg.norm(flat), Z)
            best, least = 0.0, self.lowest(pose, own)
            for degrees in np.arange(2.0, 112.0, 2.0):
                tried = pose.copy()
                self.turn(tried, i, axis, degrees)
                low = self.lowest(tried, own)
                if low > least:
                    best, least = degrees, low
                if low >= -sunk:
                    break
            self.turn(pose, i, axis, best)

    def drape(self, pose, name, share):
        """Let a wing that stands up fall over to the back's side until it touches the floor, `share` of the way."""
        i = self.at[name]
        own = np.concatenate([self.own[k] for k in self.under[i]])
        back = pose[self.at["Chest"], :3, :3] @ self.unrest[self.at["Chest"], :3, :3] @ Z
        along = np.cross(Z, np.array([back[0], back[1], 0.0]))
        if np.linalg.norm(along) < 0.3:
            return
        fell = 0.0
        tried = pose.copy()
        while fell < 100.0 and self.lowest(tried, own) > 0.01 * self.height:
            fell += 3.0
            tried = pose.copy()
            self.turn(tried, i, along, fell)
        self.turn(pose, i, along, fell * share)

    def depth(self, i):
        n = 0
        while self.up[i] >= 0:
            i, n = self.up[i], n + 1
        return n

    def read(self, action, frame):
        self.arm.animation_data.action = action
        if action.slots:
            self.arm.animation_data.action_slot = action.slots[0]
        bpy.context.scene.frame_set(int(frame), subframe=frame - int(frame))
        bpy.context.view_layer.update()
        pose = np.array([self.world @ np.array(self.arm.pose.bones[n].matrix) for n in self.names])
        self.arm.animation_data.action = None
        return pose

    def key(self, name, poses):
        """An action of `poses`, one a frame, straight between them."""
        if name in bpy.data.actions:
            bpy.data.actions.remove(bpy.data.actions[name])
        action = bpy.data.actions.new(name)
        self.arm.animation_data.action = action
        before = {}
        for frame, pose in enumerate(poses):
            for i, n in enumerate(self.names):
                over = self.world if self.up[i] < 0 else pose[self.up[i]]
                still = self.world if self.up[i] < 0 else self.rest[self.up[i]]
                local = np.linalg.inv(np.linalg.inv(still) @ self.rest[i]) @ np.linalg.inv(over) @ pose[i]
                place, spin, _ = Matrix(local).decompose()
                if n in before and before[n].dot(spin) < 0:
                    spin.negate()
                before[n] = spin
                b = self.arm.pose.bones[n]
                b.rotation_mode = "QUATERNION"
                b.location, b.rotation_quaternion = place, spin
                b.keyframe_insert("location", frame=frame)
                b.keyframe_insert("rotation_quaternion", frame=frame)
        for layer in action.layers:
            for strip in layer.strips:
                for bag in strip.channelbags:
                    for curve in bag.fcurves:
                        for point in curve.keyframe_points:
                            point.interpolation = "LINEAR"
        self.arm.animation_data.action = None
        action.use_fake_user = True


BEATS = {"Idle": (4, 0), "Idle_2": (4, 0), "Walk": (5, 0), "Gallop": (14, 8), "Attack": (12, 10), "Attack_Headbutt": (12, 10),
         "Attack_Kick": (10, 8), "Idle_HitReact1": (8, 6), "Idle_HitReact2": (8, 6)}


def beat(beast, pose, raised, swept):
    for side, wing in zip((1, -1), beast.wings, strict=False):
        for n, name in enumerate(wing):
            beast.turn(pose, name, Y, -side * raised * (1 if n == 0 else 0.35))
            beast.turn(pose, name, Z, side * swept * (1 if n == 0 else 0.3))


def bend(beast, pose, degrees, yaw=0.0):
    for i in beast.neck:
        beast.turn(pose, i, X, degrees / len(beast.neck))
        beast.turn(pose, i, Z, yaw / len(beast.neck))


def swing(beast, pose, yaw, lift=0.0):
    for n, i in enumerate(beast.tail):
        beast.turn(pose, i, Z, yaw / len(beast.tail) * (1 + 0.25 * n))
        beast.turn(pose, i, X, lift / len(beast.tail))


def mend(beast, name, pose, t):
    """One frame of a borrowed clip, `t` from 0 to 1, with the wings moving and nothing under the floor."""
    if name in BEATS:
        most, held = BEATS[name]
        beat(beast, pose, held * ease(t * 3) * ease((1 - t) * 3) + most * math.sin(2 * math.pi * t),
             0.3 * most * (math.cos(2 * math.pi * t) - 1))
    if name == "Death":
        fallen = ease(t * 1.4)
        for side, wing in zip((1, -1), beast.wings, strict=False):
            along = pose[beast.at["Chest"], :3, :3] @ np.linalg.inv(beast.rest[beast.at["Chest"], :3, :3])
            beast.turn(pose, wing[0], along @ Z, side * 20 * fallen)
        low = beast.lowest(pose, beast.trunk)
        beast.lift(pose, max(0.0, -low - 0.01 * beast.height))
        if beast.head_up:
            beast.above(pose, beast.neck[:-1], 0.02 * beast.height, whole=True)
        beast.above(pose, beast.neck + beast.legs + beast.extra, 0.02 * beast.height)
        for wing in beast.wings:
            beast.drape(pose, wing[0], fallen)
    beast.above(pose, beast.tail + beast.arms, 0.015 * beast.height)


def lie(beast, stand, how, breath=0.0):
    """Asleep on the belly, `how` from 0 (standing) to 1: legs folded, wings laid back, head and tail on the floor."""
    pose = stand.copy()
    for side in ("L", "R"):
        for name, degrees in (("FrontUpper", 60), ("FrontLower", -128), ("FrontFoot", 68), ("HindUpper", -54), ("HindLower", 109),
                              ("HindFoot", -68)):
            beast.turn(pose, "%s.%s" % (name, side), X, degrees * how)
    beat(beast, pose, -30 * how, 32 * how)
    low = min(beast.lowest(pose, beast.trunk), beast.lowest(pose, np.concatenate([beast.own[i] for i in beast.legs])) if how < 1 else 9.0)
    beast.lift(pose, -low)
    beast.above(pose, beast.legs + beast.extra, 0.01 * beast.height)
    swing(beast, pose, 70 * how)
    head = np.concatenate([beast.own[i] for i in beast.under[beast.at["Head"]]])
    down = 0.0
    if how > 0:
        lying = pose.copy()
        while down < 130 and beast.lowest(lying, head) > 0.02 * beast.height:
            down += 2.0
            lying = pose.copy()
            lower(beast, lying, down)
        down *= how
    lower(beast, pose, down + breath)
    beast.above(pose, beast.tail + beast.arms, 0.01 * beast.height)
    return pose


def lower(beast, pose, degrees):
    """The neck bent down from its root and level again toward the head."""
    count = len(beast.neck) - 1
    for n, i in enumerate(beast.neck[:-1]):
        beast.turn(pose, i, X, degrees * 2 * (count - n) / (count * (count + 1)) * 1.5)
    beast.turn(pose, "Head", X, -degrees * 0.5)


def moves(beast, kind, stand):
    """(name, seconds, frame(t) -> pose) of the beast's own moves."""
    def posed(change):
        def frame(t):
            pose = stand.copy()
            change(pose, t)
            beast.above(pose, beast.tail + beast.arms, 0.015 * beast.height)
            return pose
        return frame

    def sweep(pose, t):
        yaw = env(t, [(0, 0), (0.3, -55), (0.6, 95), (1, 0)])
        beast.turn(pose, "Spine1", Z, -0.12 * yaw)
        swing(beast, pose, yaw, env(t, [(0, 0), (0.3, -14), (0.6, 4), (1, 0)]))
        bend(beast, pose, 0, -0.3 * yaw)
        beat(beast, pose, env(t, [(0, 0), (0.4, 14), (1, 0)]), 0)

    def rake(pose, t):
        beast.turn(pose, "FrontUpper.R", X, env(t, [(0, 0), (0.35, -16), (0.6, 12), (1, 0)]))
        beast.turn(pose, "FrontLower.R", X, env(t, [(0, 0), (0.35, -58), (0.6, 14), (1, 0)]))
        beast.turn(pose, "FrontFoot.R", X, env(t, [(0, 0), (0.35, 24), (0.6, -18), (1, 0)]))
        bend(beast, pose, env(t, [(0, 0), (0.35, -14), (0.6, 14), (1, 0)]), env(t, [(0, 0), (0.35, 10), (0.6, -14), (1, 0)]))

    def hiss(pose, t):
        bend(beast, pose, env(t, [(0, 0), (0.3, -28), (0.75, -28), (1, 0)]))
        beast.turn(pose, "Head", X, env(t, [(0, 0), (0.3, 30), (0.75, 34), (1, 0)]))
        beast.turn(pose, "Jaw", X, env(t, [(0, 0), (0.25, 22), (0.8, 22), (1, 0)]))
        beast.turn(pose, "Head", Z, 6 * math.sin(25 * t) * env(t, [(0, 0), (0.3, 1), (0.75, 1), (1, 0)]))
        swing(beast, pose, 18 * math.sin(9 * t) * env(t, [(0, 0), (0.2, 1), (0.8, 1), (1, 0)]))

    def buffet(pose, t):
        beat(beast, pose, env(t, [(0, 0), (0.2, 34), (0.36, -30), (0.55, 34), (0.7, -30), (1, 0)]),
             env(t, [(0, 0), (0.2, 8), (0.36, -22), (0.55, 8), (0.7, -22), (1, 0)]))
        bend(beast, pose, env(t, [(0, 0), (0.3, -12), (0.7, -12), (1, 0)]))

    def breath_start(pose, t):
        bend(beast, pose, -40 * ease(t))
        beast.turn(pose, "Head", X, 18 * ease(t))
        beast.turn(pose, "Jaw", X, 8 * ease(t))
        beat(beast, pose, 16 * ease(t), 0)

    def breath(pose, t):
        bend(beast, pose, env(t, [(0, -40), (0.15, 46), (0.8, 46), (1, 0)]),
             10 * math.sin(7 * t) * env(t, [(0, 0), (0.2, 1), (0.8, 1), (1, 0)]))
        beast.turn(pose, "Head", X, env(t, [(0, 18), (0.15, -20), (0.8, -26), (1, 0)]))
        beast.turn(pose, "Jaw", X, env(t, [(0, 8), (0.12, 24), (0.8, 24), (1, 0)]))
        beat(beast, pose, env(t, [(0, 16), (0.2, 22), (0.8, 22), (1, 0)]), 0)

    if kind == "scaly":
        return [("TailSlap", 1.4, posed(sweep)), ("ClawRake", 1.2, posed(rake)), ("Hiss", 2.0, posed(hiss))]
    if kind == "dragon":
        return [("TailSweep", 1.5, posed(sweep)), ("WingBuffet", 1.6, posed(buffet)), ("FireBreathStart", 1.0, posed(breath_start)),
                ("FireBreath", 2.0, posed(breath)),
                ("Sleep", 4.0, lambda t: lie(beast, stand, 1.0, 1.5 * math.sin(2 * math.pi * t) - 1.5)),
                ("GetUp", 2.0, lambda t: lie(beast, stand, 1.0 - ease(t), -1.5 * (1.0 - ease(t))))]
    return []


def main():
    args = arguments()
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=os.path.abspath(args.input))
    arm = next(o for o in bpy.data.objects if o.type == "ARMATURE")
    mesh = next(o for o in bpy.data.objects if o.type == "MESH" and o.find_armature() == arm)
    fps = bpy.context.scene.render.fps
    if not arm.animation_data:
        arm.animation_data_create()
    for track in list(arm.animation_data.nla_tracks):
        arm.animation_data.nla_tracks.remove(track)
    beast = Beast(arm, mesh, [w.split("+") for w in args.wings.split(",") if w])
    beast.head_up = args.head_up
    clips = {a.name: a for a in bpy.data.actions}
    stand = beast.read(clips["Idle"], clips["Idle"].frame_range[0])
    report = {}

    def floor(poses):
        return round(min(beast.lowest(p) for p in poses) / beast.height, 3)

    done = {}
    wanted = [c for c in args.clips.split(",") if c]
    for name, action in clips.items():
        if wanted and name not in wanted:
            continue
        first, last = action.frame_range
        count = max(1, int(round(last - first)))
        raw = [beast.read(action, first + n) for n in range(count + 1)]
        mended = [p.copy() for p in raw]
        for n, pose in enumerate(mended):
            mend(beast, name, pose, n / count)
        report[name] = [floor(raw), floor(mended)]
        done[name] = mended
    for name, seconds, frame in moves(beast, args.moves, stand):
        if wanted and name not in wanted:
            continue
        count = int(round(seconds * fps))
        done[name] = [frame(n / count) for n in range(count + 1)]
        report[name] = [None, floor(done[name])]
    if "Idle_HitReact1" in done:
        done["HitReact"] = done["Idle_HitReact1"]
    for name, poses in done.items():
        beast.key(name, poses)
    for b in arm.pose.bones:
        b.matrix_basis = Matrix()
    bpy.context.view_layer.update()
    for o in bpy.data.objects:
        o.select_set(o in (arm, mesh))
    bpy.ops.export_scene.gltf(filepath=os.path.abspath(args.output), export_format="GLB", use_selection=True, export_animations=True,
                              export_animation_mode="ACTIONS", export_force_sampling=False, export_frame_range=False,
                              export_reset_pose_bones=True, export_image_format="JPEG", export_jpeg_quality=88)
    print("BEAST_MOVES " + json.dumps({"height": round(beast.height, 3), "fps": fps, "floor": report}))


if __name__ == "__main__":
    main()
