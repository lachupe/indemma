"""Animate a Tripo auto-rigged spider (octopod rig) for Indemma: a fresh eight-leg skeleton, keyed clips, game export.

Run headless, at low priority:

    $BLENDER_BIN -b --factory-startup -P tools/blender/tripo_spider_clips.py -- \
        --rig rigged.glb --output assets/creatures/tripo/Mormaeg_Tripo.glb \
        [--span 3.0] [--texture 512] [--front auto|+X|-X|+Y|-Y] [--check]

Tripo's octopod rig does not fit a spider: on Mormaeg (2026-10-06) one chain (tripo::1_Left_Limb_1..4) carries most of
two legs, the abdomen bone (tripo::1_Right_Limb_0) carries most of a front leg and leaks onto others, and
tripo::0_Left_Limb_0 / 0_Right_Limb_0 are the fangs and palps. So nothing is taken from its bones or weights; the
legs are found from the mesh itself (the report still lists which Tripo bones carried each leg):

  * the surface is welded at its UV seams and long low-poly edges get extra points, so geodesic rings stay whole;
  * the eight tips are the low points far from the body, grouped by their direction round the body;
  * from each tip a geodesic distance runs up the leg; each ring of equal distance has a centre (the leg's centre
    line) and a shape diameter (how far rays from the ring go inward before leaving the mesh: about a leg's width).
    The leg ends where that diameter jumps, into the body (Tripo's leg tubes run on under the body to meet, so a
    ring's size alone does not show where the leg ends). The knee is the highest centre, the tarsus joint a
    seventh of the knee-to-tip way above the tip, the middle joint the sharpest bend between them;
  * the front is away from the body point farthest from the middle of the leg roots (the abdomen's end), snapped
    to an axis; the abdomen is the body behind the narrowest waist behind the leg roots; the fangs and palps are
    the low body in front of the front leg roots, split left and right; the cephalothorax keeps the rest.

The old armature is replaced by Root > Body > (Abdomen, Fang.L, Fang.R, Leg.<L|R><1-4>.1-4; 1 = front), every vertex
reweighted from that split with short blends at the joints. Legs are posed by IK (one target per leg on its tip,
twist locked) so planted tips stay where they are put (a planted tip's lowest point is held exactly on the ground),
mixed with keyed rotations where a leg lifts or curls; a keyed leg or the body that would dip into the ground is
raised. Every frame is baked to plain bone keys and the constraints are removed before export.

Clips: Idle, Walk (alternating tetrapod L1 R2 L3 R4 / R1 L2 R3 L4, a slight back-to-front wave, body level), Gallop
(the same, quicker), Attack, HitReact, Death (held), RearUp, PoisonBite, WebCast; all in place, the loops loop.

The export faces +Z (glTF forward), stands on y=0, is --span metres across the legs with transforms applied, has its
texture scaled to --texture px as a JPEG named Image_0, and carries the skinned mesh and armature only, one glTF
animation per clip, written as keyed (no exporter resampling). --check measures, per clip: the lowest skin point,
the planted tips' heights, the closest two legs' bones come, leg skin inside the body's bounding ellipsoids, and for
Walk and Gallop which tips are down ("_") or lifted ("^") in each frame.

Prints one line starting "SPIDER " with a JSON report.
"""

import argparse
import heapq
import json
import math
import sys
from collections import defaultdict

import bpy
from mathutils import Matrix, Quaternion, Vector
import os

sys.path.append(os.path.dirname(os.path.abspath(__file__)) if "__file__" in globals() else os.path.join(os.getcwd(), "tools", "blender"))
from mathutils.kdtree import KDTree  # noqa: E402
from clip_kit import ease, ease_seams, env  # noqa: E402

UP = Vector((0, 0, 1))
AXES = {"+X": Vector((1, 0, 0)), "-X": Vector((-1, 0, 0)), "+Y": Vector((0, 1, 0)), "-Y": Vector((0, -1, 0))}
GLTF_FORWARD = Vector((0, -1, 0))  # glTF +Z in Blender's Z-up axes
TAU = 2 * math.pi


def arguments():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    p = argparse.ArgumentParser()
    p.add_argument("--rig", required=True, help="Tripo rigged GLB (octopod rig on a spider)")
    p.add_argument("--output", required=True)
    p.add_argument("--span", type=float, default=3.0, help="leg span (largest horizontal side) in metres")
    p.add_argument("--texture", type=int, default=512, help="largest side of the texture, px")
    p.add_argument("--fps", type=int, default=30)
    p.add_argument("--fangs", type=float, default=1.0, help="how far the fangs open, 1 = in full; less for jaws grown together")
    p.add_argument("--front", default="auto", help="model's front before export, Blender axes; auto = away from abdomen")
    p.add_argument("--name", default="Spider", help="mesh object name")
    p.add_argument("--clips", default="", help="only these clips (comma list), for trials")
    p.add_argument("--check", action="store_true", help="measure ground, planting, leg and body clearance per clip")
    return p.parse_args(argv)


# ---------------------------------------------------------------- scene set-up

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


def import_rig(path):
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=path)
    new = [o for o in bpy.data.objects if o not in before]
    arm = next(o for o in new if o.type == "ARMATURE")
    meshes = [o for o in new if o.type == "MESH" and any(m.type == "ARMATURE" and m.object == arm for m in o.modifiers)]
    for o in new:  # Tripo leaves a 2 m "Icosphere" rig helper in the file
        if o is not arm and o not in meshes:
            bpy.data.objects.remove(o)
    if len(meshes) != 1:
        raise SystemExit("expected one skinned mesh, found %d" % len(meshes))
    return arm, meshes[0]


def world_points(o):
    return [o.matrix_world @ v.co for v in o.data.vertices]


def bounds(pts):
    return (Vector([min(p[i] for p in pts) for i in range(3)]), Vector([max(p[i] for p in pts) for i in range(3)]))


def normalise(arm, mesh, front, span):
    """Turn the front to glTF forward, scale to span, set on the ground; apply everything into the data."""
    pts = world_points(mesh)
    lo, hi = bounds(pts)
    s = span / max(hi.x - lo.x, hi.y - lo.y)
    turn = math.atan2(GLTF_FORWARD.y, GLTF_FORWARD.x) - math.atan2(front.y, front.x)
    centre = Vector(((lo.x + hi.x) / 2, (lo.y + hi.y) / 2, lo.z))
    m = Matrix.Scale(s, 4) @ Matrix.Rotation(turn, 4, "Z") @ Matrix.Translation(-centre)
    for o in (arm, mesh):
        o.matrix_world = m @ o.matrix_world
    bpy.ops.object.select_all(action="DESELECT")
    for o in (arm, mesh):
        o.select_set(True)
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    return s, math.degrees(turn)


# ---------------------------------------------------------------- reading the mesh

class Surface:
    """The mesh welded at its UV seams as a graph: unique points (first) and extra points along long edges, so that
    geodesic rings stay unbroken on a low-poly mesh; neighbours with edge lengths; vertex -> point."""

    def __init__(self, mesh, step):
        key, self.pts, self.of = {}, [], []
        for v in mesh.data.vertices:
            k = tuple(round(c, 5) for c in v.co)
            if k not in key:
                key[k] = len(self.pts); self.pts.append(v.co.copy())
            self.of.append(key[k])
        self.n_real = len(self.pts)
        self.nb = [dict() for _ in self.pts]
        done = set()
        for e in mesh.data.edges:
            a, b = self.of[e.vertices[0]], self.of[e.vertices[1]]
            if a == b or (min(a, b), max(a, b)) in done:
                continue
            done.add((min(a, b), max(a, b)))
            pa, pb = self.pts[a], self.pts[b]
            n = max(1, int(math.ceil((pa - pb).length / step)))
            chain = [a]
            for k in range(1, n):
                self.pts.append(pa.lerp(pb, k / n)); self.nb.append(dict()); chain.append(len(self.pts) - 1)
            chain.append(b)
            for x, y in zip(chain, chain[1:]):
                d = (self.pts[x] - self.pts[y]).length
                self.nb[x][y] = d; self.nb[y][x] = d
        self.loose = self.loose_pieces()

    def loose_pieces(self):
        """The points of every small separate piece (a bristle, an eye, a plate of fur), piece by piece: no leg is read
        from them, and each follows the skin it sits on."""
        seen, out = set(), []
        lo, hi = bounds(self.pts)
        whole = (hi - lo).length
        for start in range(self.n_real):
            if start in seen:
                continue
            piece, stack = [], [start]
            seen.add(start)
            while stack:
                i = stack.pop()
                piece.append(i)
                for j in self.nb[i]:
                    if j not in seen:
                        seen.add(j)
                        stack.append(j)
            lo, hi = bounds([self.pts[i] for i in piece])
            if sum(1 for i in piece if i < self.n_real) < 0.02 * self.n_real and (hi - lo).length < 0.2 * whole:
                out.append(piece)
        return out

    def find_thickness(self, mesh):
        """shape diameter: how far a ray goes inward from each point (median of a small cone) before it leaves
        the shape; thin on a leg, large on the body"""
        from mathutils.bvhtree import BVHTree
        me = mesh.data
        tree = BVHTree.FromPolygons([v.co for v in me.vertices], [list(p.vertices) for p in me.polygons])
        nsum = [Vector() for _ in range(self.n_real)]
        for v in me.vertices:
            nsum[self.of[v.index]] += v.normal
        normals = [n.normalized() if n.length > 1e-9 else Vector((0, 0, 1)) for n in nsum]
        normals += [None] * (len(self.pts) - self.n_real)
        # edge points take the normal of the nearer real end along their chain
        for x in range(self.n_real, len(self.pts)):
            stack, seen = [x], {x}
            while stack and normals[x] is None:
                y = stack.pop(0)
                for z in self.nb[y]:
                    if z < self.n_real:
                        normals[x] = normals[z]; break
                    if z not in seen:
                        seen.add(z); stack.append(z)
            if normals[x] is None:
                normals[x] = Vector((0, 0, 1))
        self.normals = normals
        self.thick = []
        for p, n in zip(self.pts, normals):
            inward = -n
            side = inward.orthogonal().normalized()
            other = inward.cross(side)
            ds = []
            for d in (inward, (inward + side * 0.35).normalized(), (inward - side * 0.35).normalized(),
                      (inward + other * 0.35).normalized(), (inward - other * 0.35).normalized()):
                hit = tree.ray_cast(p + d * 0.004, d)
                if hit[0] is not None:
                    ds.append(hit[3] + 0.004)
            self.thick.append(sorted(ds)[len(ds) // 2] if ds else 0.0)

    def geodesic(self, start, limit):
        dist = {start: 0.0}
        heap = [(0.0, start)]
        while heap:
            d, i = heapq.heappop(heap)
            if d > dist.get(i, 1e9) or d > limit:
                continue
            for j, w in self.nb[i].items():
                nd = d + w
                if nd < dist.get(j, 1e9):
                    dist[j] = nd; heapq.heappush(heap, (nd, j))
        return dist


def find_tips(surf, axis, reach, lo, height, count=8):
    """Low points far out, grouped by direction round the body; the farthest of each group is the tip. Two feet set
    close together round the body (the beasts-2 tarantula's, 2026-10-29) fall in one group at the first try, so the
    gap that parts groups narrows step by step until there are enough."""
    cand = []
    loose = {i for piece in surf.loose for i in piece}
    for i, p in enumerate(surf.pts):
        if i in loose:
            continue
        r = (Vector((p.x, p.y, 0)) - axis).length
        if p.z < lo.z + 0.15 * height and r > 0.55 * reach:
            cand.append((math.atan2(p.y - axis.y, p.x - axis.x), r, i))
    cand.sort()
    found = 0
    for gap in (6, 4, 3, 2):
        groups, cur = [], [cand[0]]
        for a, b in zip(cand, cand[1:]):
            if b[0] - a[0] > math.radians(gap):
                groups.append(cur); cur = []
            cur.append(b)
        if groups and cand[0][0] + TAU - cand[-1][0] <= math.radians(gap):
            groups[0] = cur + groups[0]
        else:
            groups.append(cur)
        found = max(found, len(groups))
        if len(groups) < count:
            continue
        tips = [max(g, key=lambda c: c[1])[2] for g in groups]
        if len(tips) == count and gap == 6:
            return tips
        chosen = mirrored(surf, axis, reach, tips, count)
        if chosen:
            return chosen
    raise SystemExit("found %d leg tips, want %d" % (found, count))


def mirrored(surf, axis, reach, tips, count):
    """The `count` tips that best pair up across the body's midline, or None when no midline pairs them well. A
    spider's feet come in mirrored pairs; the end of a low abdomen, also low and far out, has no twin (the beasts-2
    tarantula's was taken for a foot and its front left foot left out, 2026-10-29)."""
    flat = [Vector((surf.pts[i].x - axis.x, surf.pts[i].y - axis.y, 0)) for i in tips]
    best = None
    for step in range(90):
        line = Vector((math.cos(math.radians(step * 2)), math.sin(math.radians(step * 2)), 0))
        mirror = [2 * p.dot(line) * line - p for p in flat]
        miss = []
        for a, p in enumerate(flat):
            twin = min((mirror[b] - p).length for b in range(len(flat)) if b != a)
            off = abs(p.cross(line).z)  # distance from the midline: a point on it pairs with nothing
            miss.append(twin if off > 0.12 * reach else reach)
        keep = sorted(range(len(flat)), key=lambda a: miss[a])[:count]
        score = sum(miss[a] for a in keep)
        if best is None or score < best[0]:
            best = (score, keep)
    if best is None or best[0] / count > 0.15 * reach:
        return None
    return [tips[a] for a in best[1]]


def trace_leg(surf, tip, reach):
    """Geodesic rings from the tip up the leg; the leg ends where its ring sinks into the body (Tripo runs the leg
    tubes on inside the body to meet in the middle), or where the ring swells into the body's surface."""
    dist = surf.geodesic(tip, 2.5 * reach)
    w = reach / 45.0
    bands = defaultdict(list)
    for i, d in dist.items():
        bands[int(d / w)].append(i)
    rings, stop, empty = [], None, 0
    for k in range(int(2.5 * reach / w)):
        ids = bands.get(k, [])
        if len(ids) < 3:
            empty += 1
            if empty >= 3:
                stop = k - 2; break
            continue
        empty = 0
        c = sum((surf.pts[i] for i in ids), Vector()) / len(ids)
        r = sum((surf.pts[i] - c).length for i in ids) / len(ids)
        th = sorted(surf.thick[i] for i in ids)[len(ids) // 2]
        if len(rings) >= 8:
            typical = sorted(x[3] for x in rings[3:])[len(rings[3:]) // 2]
            if th > 2.2 * typical:
                stop = k; break
        rings.append((c, r, k, th))
    if stop is None:
        stop = rings[-1][2] + 1
    return {"dist": dist, "band": w, "stop": stop * w, "rings": [x[0] for x in rings],
            "ring_k": [x[2] for x in rings], "ring_th": [x[3] for x in rings],
            "radius": sorted(x[1] for x in rings)[len(rings) // 2]}


def leg_joints(leg):
    """Root, knee (highest), the sharpest bend between knee and tip, tarsus joint, tip; as arcs from the root."""
    rings = leg["rings"]                      # tip first
    w, total = leg["band"], leg["stop"]
    arcs = [total - (k + 0.5) * w for k in leg["ring_k"]]
    root_k = len(rings) - 1
    knee_k = max(range(len(rings) // 4, len(rings) - 2), key=lambda k: rings[k].z)
    tip, knee = rings[0], rings[knee_k]
    # sharpest bend between knee and tip: largest distance from the knee-tip line
    line = (tip - knee).normalized()

    def off(k):
        v = rings[k] - knee
        return (v - line * v.dot(line)).length
    # the tarsus: the last seventh of the way from knee to tip
    ank_arc = total - (total - arcs[knee_k]) / 7.0
    ank_k = min(range(len(rings)), key=lambda k: abs(arcs[k] - ank_arc))
    span = [k for k in range(ank_k + 2, knee_k - 1)]
    mid_k = max(span, key=off) if span else (knee_k + ank_k) // 2
    joints = [rings[root_k], rings[knee_k], rings[mid_k], rings[ank_k], tip]
    jarcs = [0.0, arcs[knee_k], arcs[mid_k], arcs[ank_k], total]
    return joints, jarcs


def legs_of(mesh):
    """Welded surface, the eight traced legs and which surface point belongs to which leg."""
    vs = world_points(mesh)
    lo, hi = bounds(vs)
    height = hi.z - lo.z
    axis = Vector(((lo.x + hi.x) / 2, (lo.y + hi.y) / 2, 0))
    reach = max((Vector((p.x, p.y, 0)) - axis).length for p in vs)
    surf = Surface(mesh, reach / 90.0)
    surf.find_thickness(mesh)
    tips = find_tips(surf, axis, reach, lo, height)
    legs = [trace_leg(surf, t, reach) for t in tips]
    # each point belongs to the leg it is geodesically closest to, if within that leg
    owner = {}
    for li, leg in enumerate(legs):
        for i, d in leg["dist"].items():
            if d < leg["stop"] and (i not in owner or d < legs[owner[i]]["dist"][i]):
                owner[i] = li
    for leg in legs:
        leg["joints"], leg["arcs"] = leg_joints(leg)
    return surf, legs, owner, axis, reach, lo, hi, height


def find_front(mesh):
    """The abdomen reaches farthest from the middle of the legs' roots: the front is the other way. (Not the body's
    mean point: the head, fangs and palps have many more vertices than the big, low-poly abdomen.)"""
    surf, legs, owner, *_ = legs_of(mesh)
    C = sum((l["joints"][0] for l in legs), Vector()) / len(legs)
    loose = {i for piece in surf.loose for i in piece}
    body = [surf.pts[i] for i in range(surf.n_real) if i not in owner and i not in loose]
    far = max(body, key=lambda p: (p.x - C.x) ** 2 + (p.y - C.y) ** 2)
    want = -Vector((far.x - C.x, far.y - C.y, 0)).normalized()
    name, ax = max(AXES.items(), key=lambda kv: kv[1].dot(want))
    return name, ax, math.degrees(want.angle(ax))


def find_parts(mesh, front):
    """Legs, body regions and the joints of the new skeleton, from the welded surface (final space)."""
    surf, legs, owner, axis, reach, lo, hi, height = legs_of(mesh)
    pts = surf.pts
    side = front.cross(UP)                    # the spider's right
    for leg in legs:
        root = leg["joints"][0]
        leg["right"] = (root - axis).dot(side)
        leg["fwd"] = (root - axis).dot(front)
    # names: L/R by side, 1..4 front to back
    for sgn, tag in ((-1, "L"), (1, "R")):
        mine = sorted([l for l in legs if l["right"] * sgn > 0], key=lambda l: -l["fwd"])
        for n, l in enumerate(mine):
            l["name"] = "Leg.%s%d" % (tag, n + 1)
            l["pair"], l["side"] = n + 1, tag
    if sorted(l.get("name", "?") for l in legs) != sorted("Leg.%s%d" % (s, n) for s in "LR" for n in range(1, 5)):
        raise SystemExit("legs do not split four a side: %s" % [l.get("name") for l in legs])

    # cephalothorax centre: middle of the leg roots; the waist: narrowest body between it and the abdomen
    roots = [l["joints"][0] for l in legs]
    C = sum(roots, Vector()) / len(roots)
    loose = {i for piece in surf.loose for i in piece}
    body = [i for i in range(len(pts)) if i not in owner and i not in loose]
    s_of = lambda p: (p - C).dot(front)
    back = min(s_of(pts[i]) for i in body)
    s_roots_back = min(s_of(r) for r in roots)
    prof = []
    steps = 24
    for k in range(steps):
        s0 = s_roots_back + (back - s_roots_back) * k / steps
        s1 = s_roots_back + (back - s_roots_back) * (k + 1) / steps
        sl = [pts[i] for i in body if s1 <= s_of(pts[i]) < s0]
        width = max((abs((p - C).dot(side)) for p in sl), default=0.0)
        prof.append(((s0 + s1) / 2, width, len(sl)))
    # waist: the narrowest slice in the first half of the way back
    waist_s = min(prof[: steps // 2 + 1], key=lambda x: x[1] if x[2] else 9)[0]
    abd = [pts[i] for i in body if s_of(pts[i]) < waist_s]
    abd_c = sum(abd, Vector()) / len(abd)
    near_waist = [pts[i] for i in body if abs(s_of(pts[i]) - waist_s) < 0.03 * reach]
    waist = sum(near_waist, Vector()) / len(near_waist) if near_waist else C + front * waist_s
    # fangs and palps: in front of the front leg roots and below the carapace's front rim
    s_front_roots = max(s_of(r) for r in roots)
    head_pts = [pts[i] for i in body if s_of(pts[i]) > s_front_roots]
    top = max(p.z for p in head_pts) if head_pts else C.z
    jaw_z = C.z + 0.25 * (top - C.z)
    jaw = [i for i in body if s_of(pts[i]) > s_front_roots - 0.02 * reach and pts[i].z < jaw_z]
    fangs = {}
    for tag, sgn in (("L", -1), ("R", 1)):
        ids = [i for i in jaw if (pts[i] - C).dot(side) * sgn > 0]
        if not ids:
            continue
        ps = [pts[i] for i in ids]
        tipp = max(ps, key=lambda p: s_of(p) - (p.z - lo.z))
        rootp = Vector((C.x, C.y, 0)) + front * s_front_roots + side * sgn * 0.04 * reach
        rootp.z = jaw_z
        fangs[tag] = {"ids": set(ids), "head": rootp, "tail": tipp}
    return {"surf": surf, "legs": legs, "owner": owner, "C": C, "axis": axis, "reach": reach, "height": height,
            "waist": waist, "waist_s": waist_s, "abd_c": abd_c, "abd_back": back, "fangs": fangs, "jaw_z": jaw_z,
            "front": front, "side": side, "s_front_roots": s_front_roots, "lo": lo, "hi": hi}


# ---------------------------------------------------------------- the new skeleton and skin

def build_armature(old, mesh, parts):
    """A fresh armature: Root > Body > Abdomen, Fang.L/R, Leg.X#.1-4; the old Tripo armature is removed."""
    front, C = parts["front"], parts["C"]
    reach = parts["reach"]
    data = bpy.data.armatures.new("Armature")
    arm = bpy.data.objects.new("Armature", data)
    bpy.context.scene.collection.objects.link(arm)
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.mode_set(mode="EDIT")
    eb = data.edit_bones
    root = eb.new("Root"); root.head = Vector((C.x, C.y, 0)); root.tail = root.head + front * 0.15 * reach
    body = eb.new("Body"); body.head = C.copy(); body.tail = C + front * 0.18 * reach; body.parent = root
    ab = eb.new("Abdomen"); ab.head = parts["waist"].copy()
    ab.tail = parts["abd_c"] + (parts["abd_c"] - parts["waist"]) * 0.6
    ab.parent = body
    for tag, f in parts["fangs"].items():
        b = eb.new("Fang." + tag); b.head = f["head"]; b.tail = f["tail"]; b.parent = body
    for leg in parts["legs"]:
        prev = body
        j = leg["joints"]
        out = Vector((j[-1].x - j[0].x, j[-1].y - j[0].y, 0)).normalized()
        for n in range(4):
            b = eb.new("%s.%d" % (leg["name"], n + 1))
            b.head, b.tail = j[n], j[n + 1]
            b.align_roll(out.cross(UP))
            b.parent = prev; b.use_connect = n > 0
            prev = b
    bpy.ops.object.mode_set(mode="OBJECT")
    mesh.modifiers.clear()
    mesh.parent = None
    mesh.vertex_groups.clear()
    bpy.data.objects.remove(old)
    mod = mesh.modifiers.new("Armature", "ARMATURE"); mod.object = arm
    mesh.parent = arm
    return arm


def skin(mesh, parts):
    """Weights from the split: legs by arc length with blends at joints, body by region with blends."""
    surf, legs, owner = parts["surf"], parts["legs"], parts["owner"]
    front, side, C = parts["front"], parts["side"], parts["C"]
    reach = parts["reach"]
    weights = [defaultdict(float) for _ in surf.pts]
    for i, p in enumerate(surf.pts):
        if i in owner:
            leg = legs[owner[i]]
            arc = leg["stop"] - leg["dist"][i]
            ja = leg["arcs"]
            h = 0.035 * ja[-1]
            # blend with the body over the first stretch of the leg
            if arc < h:
                t = max(0.0, min(1.0, (arc + h) / (2 * h)))
                weights[i]["Body"] += 1 - t
                weights[i]["%s.1" % leg["name"]] += t
                continue
            for n in range(4):
                if arc <= ja[n + 1] or n == 3:
                    break
            name = "%s.%d" % (leg["name"], n + 1)
            # near the next joint, blend into the next bone; near the previous joint, into the previous
            if n < 3 and arc > ja[n + 1] - h:
                t = (arc - (ja[n + 1] - h)) / (2 * h)
                weights[i][name] += 1 - t; weights[i]["%s.%d" % (leg["name"], n + 2)] += t
            elif n > 0 and arc < ja[n] + h:
                t = (arc - (ja[n] - h)) / (2 * h)
                weights[i]["%s.%d" % (leg["name"], n)] += 1 - t; weights[i][name] += t
            else:
                weights[i][name] += 1.0
            continue
        s = (p - C).dot(front)
        band = 0.05 * reach
        wa = max(0.0, min(1.0, (parts["waist_s"] + band - s) / (2 * band)))
        wf = {}
        for tag, f in parts["fangs"].items():
            if i in f["ids"]:
                # fade into the body near the jaw's top and back edges
                k = min(1.0, (parts["jaw_z"] - p.z) / (0.06 * reach) + 0.25,
                        (s - parts["s_front_roots"]) / (0.05 * reach) + 0.6)
                wf[tag] = max(0.0, k)
        rest = 1.0
        for tag, k in wf.items():
            weights[i]["Fang." + tag] += k; rest -= k
        rest = max(0.0, rest)
        weights[i]["Abdomen"] += rest * wa
        weights[i]["Body"] += rest * (1 - wa)
    loose = {i for piece in surf.loose for i in piece}
    held = [i for i in range(len(surf.pts)) if i not in loose]
    tree = KDTree(len(held))
    for i in held:
        tree.insert(surf.pts[i], i)
    tree.balance()
    for piece in surf.loose:
        seat = min((tree.find(surf.pts[i]) for i in piece), key=lambda found: found[2])[1]
        for i in piece:
            weights[i] = weights[seat]
    groups = {}
    for v in mesh.data.vertices:
        ws = weights[surf.of[v.index]]
        tot = sum(ws.values())
        for name, w in ws.items():
            if w <= 1e-4:
                continue
            if name not in groups:
                groups[name] = mesh.vertex_groups.new(name=name)
            groups[name].add([v.index], w / tot, "REPLACE")


# ---------------------------------------------------------------- posing

class LegPose:
    def __init__(self, rest_target):
        self.target = rest_target.copy()      # IK target (armature space), the tip's rest place by default
        self.ik = 1.0                          # IK weight; below 1 the keyed rotations show through
        self.raise_ = 0.0                      # FK: whole leg up at the body (degrees)
        self.flex = [0.0, 0.0, 0.0, 0.0]       # FK: extra bend per joint, + raises the bone's tip
        self.swing = 0.0                       # FK: whole leg forward (+) or back round the vertical at the body
        self.planted = False                   # set by settle: fully IK with its target on the ground


class Pose:
    def __init__(self, rig):
        self.root_loc = Vector()               # metres, armature space
        self.pitch = 0.0                       # body nose up (+), degrees
        self.roll = 0.0                        # body right side down (+)
        self.yaw = 0.0                         # body turns left (+)
        self.abd_pitch = 0.0                   # abdomen tip up (+)
        self.abd_yaw = 0.0
        self.abd_scale = 1.0
        self.fang_open = 0.0                   # fangs apart (+), degrees
        self.fang_pitch = 0.0                  # fangs forward/up (+)
        self.legs = {l["name"]: LegPose(l["target"]) for l in rig.legs}


class Rig:
    def __init__(self, arm, mesh, parts, fangs=1.0):
        self.fangs = fangs
        self.arm, self.mesh, self.parts = arm, mesh, parts
        self.front, self.side = parts["front"], parts["side"]
        self.size = 2 * parts["reach"]
        b = arm.data.bones
        self.R = {bn.name: bn.matrix_local.to_3x3().inverted() for bn in b}
        self.legs = []
        surf = parts["surf"]
        for leg in parts["legs"]:
            names = ["%s.%d" % (leg["name"], n + 1) for n in range(4)]
            tip = b[names[-1]].tail_local.copy()
            # stance target: the tail lowered so the leg's lowest tip point touches the ground
            near = [surf.pts[i] for i, d in leg["dist"].items() if d < 0.06 * leg["stop"]]
            drop = min(p.z for p in near)
            j = leg["joints"]
            out = Vector((j[-1].x - j[0].x, j[-1].y - j[0].y, 0)).normalized()
            self.legs.append({"name": leg["name"], "bones": names, "pair": leg["pair"], "side": leg["side"],
                              "target": tip - Vector((0, 0, drop)), "out": out, "lift": out.cross(UP),
                              "rest_tip": tip, "length": leg["arcs"][-1]})
        self.by = {l["name"]: l for l in self.legs}
        self.targets = {}
        for l in self.legs:
            e = bpy.data.objects.new("IK_" + l["name"], None)
            bpy.context.scene.collection.objects.link(e)
            e.location = l["target"]
            self.targets[l["name"]] = e
            pb = arm.pose.bones[l["bones"][-1]]
            c = pb.constraints.new("IK")
            c.target = e; c.chain_count = 4; c.use_tail = True; c.use_stretch = False; c.iterations = 500
            for bn in l["bones"]:
                arm.pose.bones[bn].lock_ik_y = True
        for pb in arm.pose.bones:
            pb.rotation_mode = "QUATERNION"
        names = [g.name for g in mesh.vertex_groups]
        self.leg_vids, self.body_vids = defaultdict(list), []
        for v in mesh.data.vertices:
            if not v.groups:
                continue
            n = names[max(v.groups, key=lambda g: g.weight).group]
            if n.startswith("Leg."):
                self.leg_vids[n.rsplit(".", 1)[0]].append(v.index)
            else:
                self.body_vids.append(v.index)

    def gait_group(self, l):
        """alternating tetrapod: L1 R2 L3 R4 (0) against R1 L2 R3 L4 (1)"""
        return (l["pair"] + (0 if l["side"] == "L" else 1)) % 2

    def turn(self, bone, axis, degrees, q=None):
        q = q if q is not None else Quaternion()
        return Quaternion(self.R[bone] @ axis, math.radians(degrees)) @ q

    def apply(self, pose):
        arm = self.arm
        pbs = arm.pose.bones
        for pb in pbs:
            pb.location = Vector(); pb.rotation_quaternion = Quaternion(); pb.scale = Vector((1, 1, 1))
        pbs["Root"].location = self.R["Root"] @ pose.root_loc
        q = Quaternion()
        q = self.turn("Body", UP, pose.yaw, q)
        q = self.turn("Body", self.front, pose.roll, q)
        q = self.turn("Body", self.side, pose.pitch, q)
        pbs["Body"].rotation_quaternion = q
        qa = self.turn("Abdomen", self.side, -pose.abd_pitch)
        qa = self.turn("Abdomen", UP, pose.abd_yaw, qa)
        pbs["Abdomen"].rotation_quaternion = qa
        pbs["Abdomen"].scale = Vector((pose.abd_scale,) * 3)
        for tag, sgn in (("L", -1), ("R", 1)):
            n = "Fang." + tag
            if n in pbs:
                qf = self.turn(n, UP, -sgn * pose.fang_open * self.fangs)
                qf = self.turn(n, self.side, pose.fang_pitch * self.fangs, qf)
                pbs[n].rotation_quaternion = qf
        for l in self.legs:
            lp = pose.legs[l["name"]]
            self.targets[l["name"]].location = lp.target
            pbs[l["bones"][-1]].constraints[0].influence = max(0.0, min(1.0, lp.ik))
            for n, bn in enumerate(l["bones"]):
                qq = Quaternion()
                if n == 0:
                    qq = self.turn(bn, UP, lp.swing * (1 if l["side"] == "R" else -1), qq)
                    qq = self.turn(bn, l["lift"], lp.raise_, qq)
                qq = self.turn(bn, l["lift"], lp.flex[n], qq)
                pbs[bn].rotation_quaternion = qq

    def joints(self, l):
        pbs = [self.arm.pose.bones[n] for n in l["bones"]]
        return [pb.head.copy() for pb in pbs] + [pbs[-1].tail.copy()]

    def skin_points(self):
        dg = bpy.context.evaluated_depsgraph_get()
        e = self.mesh.evaluated_get(dg); m = e.to_mesh()
        co = [v.co.copy() for v in m.vertices]
        e.to_mesh_clear()
        return co

    def settle(self, pose, margin):
        """apply; then raise any keyed (not fully IK) leg whose skin dips below the ground, at its root, and lift
        the whole body (root) when the body, abdomen or fangs would touch it"""
        for l in self.legs:
            lp = pose.legs[l["name"]]
            lp.planted = lp.ik >= 0.999 and abs(lp.target.z - l["target"].z) < 1e-4
        self.apply(pose)
        bpy.context.view_layer.update()
        for _ in range(6):
            co = self.skin_points()
            moved = False
            for l in self.legs:
                lp = pose.legs[l["name"]]
                low = min(co[i].z for i in self.leg_vids[l["name"]])
                if lp.ik >= 0.999:
                    # a planted tip: its lowest point exactly on the ground (the claw tilts as the leg reaches)
                    if lp.planted and abs(low) > 0.002:
                        lp.target = lp.target - UP * low
                        moved = True
                    continue
                if low < margin * 0.5:
                    js = self.joints(l)
                    reach = max(0.1 * self.size, (Vector((js[-1].x - js[0].x, js[-1].y - js[0].y, 0))).length)
                    lp.raise_ += math.degrees(math.atan2(margin - low, reach)) * 1.1
                    moved = True
            low = min(co[i].z for i in self.body_vids)
            if low < margin - 1e-4:
                pose.root_loc = pose.root_loc + UP * (margin - low)
                moved = True
            if not moved:
                break
            self.apply(pose)
            bpy.context.view_layer.update()

    def snapshot(self):
        """every bone's basis as the constraints leave it"""
        arm = self.arm
        out = {}
        for pb in arm.pose.bones:
            m = arm.convert_space(pose_bone=pb, matrix=pb.matrix, from_space="POSE", to_space="LOCAL")
            out[pb.name] = m.copy()
        return out


# ---------------------------------------------------------------- the clips

def stride_target(rig, l, phase, duty, stride, lift):
    """place of a tip at phase 0..1 of a step: planted and sliding back for `duty`, then lifted and swung forward"""
    base = l["target"]
    f = rig.front
    if phase < duty:
        s = phase / duty
        return base + f * stride * (0.5 - s), 0.0
    s = (phase - duty) / (1 - duty)
    e = ease(s)
    up = lift * math.sin(math.pi * s) ** 0.8
    return base + f * stride * (-0.5 + e) + UP * up, up


def gait(rig, pose, t, period, duty, stride, lift, bob, pitch=0.0, sway=0.0):
    ph = (t / period) % 1.0
    for l in rig.legs:
        g = rig.gait_group(l)
        lp = pose.legs[l["name"]]
        p = (ph + 0.5 * g + 0.03 * (l["pair"] - 1)) % 1.0
        target, up = stride_target(rig, l, p, duty, stride * (1.0 if l["pair"] < 4 else 0.9), lift)
        lp.target = target
        # a lifted leg folds a little at the knee so it clears the ground
        lp.flex = [0.0, 0.0, 0.0, 0.0]
    w = TAU * ph
    pose.root_loc = UP * (rig.size * bob * (0.5 + 0.5 * math.cos(2 * w))) + rig.front * rig.size * 0.004 * math.sin(2 * w)
    pose.pitch = pitch
    pose.roll = sway * math.sin(w)
    pose.yaw = 0.6 * sway * math.sin(w + 0.4)
    pose.abd_pitch = 1.5 * math.sin(2 * w - 0.8)
    pose.abd_yaw = -1.5 * sway * math.sin(w - 0.6)


def clip_idle(rig, pose, t):
    """standing: the abdomen breathes, the body sways a little, two legs in turn lift and set down again"""
    w = TAU * t / 4.0
    pose.root_loc = UP * rig.size * 0.004 * math.sin(w)
    pose.pitch = 1.0 * math.sin(w + 0.5)
    pose.yaw = 1.2 * math.sin(w)
    pose.abd_scale = 1 + 0.03 * math.sin(2 * w)
    pose.abd_pitch = 2.0 * math.sin(2 * w - 0.6)
    pose.fang_open = 4 * max(0.0, math.sin(2 * w + 1.0)) ** 3
    for name, t0 in (("Leg.L1", 0.6), ("Leg.R2", 2.4), ("Leg.R1", 1.6), ("Leg.L3", 3.2)):
        k = env(t, [(0, 0), (t0, 0), (t0 + 0.25, 1), (t0 + 0.5, 0)])
        if k > 0:
            l = rig.by[name]
            pose.legs[name].target = l["target"] + UP * rig.size * 0.035 * k + rig.front * rig.size * 0.01 * math.sin(math.pi * k)
    for l in rig.legs:
        if l["name"] not in ("Leg.L1", "Leg.R2", "Leg.R1", "Leg.L3"):
            pose.legs[l["name"]].target = l["target"] + rig.front * rig.size * 0.004 * math.sin(w + l["pair"])


def clip_walk(rig, pose, t):
    """alternating tetrapod: L1 R2 L3 R4 step while R1 L2 R3 L4 hold, tips planted, body level"""
    gait(rig, pose, t, 1.2, 0.56, rig.size * 0.13, rig.size * 0.045, 0.004, sway=1.2)


def clip_gallop(rig, pose, t):
    """the same gait, quicker, with longer steps, higher lifts and the body low and nose down"""
    gait(rig, pose, t, 0.6, 0.5, rig.size * 0.17, rig.size * 0.06, 0.006, pitch=-3.0, sway=1.8)
    pose.root_loc += UP * -rig.size * 0.008


def front_legs(rig, pose, pairs, raise_, flex, swing=0.0, ik=0.0):
    for l in rig.legs:
        if l["pair"] in pairs:
            lp = pose.legs[l["name"]]
            k = pairs[l["pair"]]
            lp.ik = ik
            lp.raise_ = raise_ * k
            lp.flex = [f * k for f in flex]
            lp.swing = swing * k


def clip_attack(rig, pose, t):
    """a lunge: it gathers back, the front legs lift, it darts forward and bites, then draws back"""
    gather = env(t, [(0, 0), (0.25, 1), (0.42, 0, "in"), (1.0, 0)])
    lunge = env(t, [(0, 0), (0.25, 0), (0.42, 1, "in"), (0.62, 0.9), (1.0, 0)])
    lift = env(t, [(0, 0), (0.22, 1, "out"), (0.42, 0.7), (0.62, 0.5), (0.9, 0)])
    bite = env(t, [(0, 0), (0.3, 1), (0.42, 0, "in"), (0.6, 0), (0.85, 0)])
    pose.root_loc = rig.front * rig.size * (-0.03 * gather + 0.09 * lunge) + UP * rig.size * (0.01 * gather - 0.012 * lunge)
    pose.pitch = 6 * gather - 9 * lunge
    pose.abd_pitch = 6 * gather - 4 * lunge
    pose.fang_open = 22 * bite
    pose.fang_pitch = 10 * bite - 8 * lunge
    ik = env(t, [(0, 1), (0.14, 0), (0.75, 0), (1.0, 1)])     # the front pairs leave the ground and come back
    front_legs(rig, pose, {1: lift, 2: 0.45 * lift}, 38, [0, 20, -10, -10], swing=10, ik=0)
    for l in rig.legs:
        if l["pair"] <= 2:
            pose.legs[l["name"]].ik = ik


def clip_hit(rig, pose, t):
    """a flinch: the body jolts back and up, the abdomen wobbles, the legs hold their ground"""
    j = env(t, [(0, 0), (0.07, 1, "out"), (0.2, 0.7), (0.5, 0)])
    wob = math.sin(TAU * t / 0.25) * env(t, [(0, 0), (0.08, 1), (0.5, 0)])
    pose.root_loc = rig.front * -rig.size * 0.03 * j + UP * rig.size * 0.012 * j
    pose.pitch = 7 * j
    pose.roll = 3 * wob
    pose.abd_pitch = -6 * j + 4 * wob
    pose.abd_scale = 1 - 0.03 * j
    pose.fang_open = 12 * j


def clip_death(rig, pose, t):
    """a spasm, then the legs curl in under the body and it sinks to the ground; the last pose holds"""
    sp = env(t, [(0, 0), (0.12, 1, "out"), (0.3, 0.3), (0.42, 0.8, "out"), (0.7, 0)])
    curl = env(t, [(0, 0), (0.3, 0), (1.5, 1, "out"), (2.0, 1)])
    sink = env(t, [(0, 0), (0.45, 0), (1.3, 1, "in"), (2.0, 1)])
    pose.root_loc = UP * (rig.size * 0.015 * sp - rig.sink * sink)
    pose.pitch = 4 * sp - 4 * sink
    pose.roll = 2 * sp + 3 * sink
    pose.abd_pitch = 5 * sp - 6 * sink
    pose.abd_scale = 1 + 0.03 * sp - 0.03 * sink
    pose.fang_open = 25 * sp + 6 * curl
    for l in rig.legs:
        lp = pose.legs[l["name"]]
        lp.ik = 1 - ease(min(1.0, curl * 3))
        # knees up, the outer legs folded down and in; the pairs fan apart (front ones forward, back ones back)
        # so that no two folded legs meet (closest bones 0.18 m apart at 3 m span)
        lp.raise_ = 12 * sp + 20 * curl
        lp.flex = [10 * sp, -20 * sp - 60 * curl, -40 * curl, -20 * curl]
        lp.swing = 5 * sp + (30, 10, -10, -30)[l["pair"] - 1] * curl


def clip_rearup(rig, pose, t):
    """the threat display: the body rears, the front two pairs lift high and spread, fangs bared; then settles"""
    up = env(t, [(0, 0), (0.35, 1, "out"), (0.72, 1), (1.0, 0, "in")])
    shake = math.sin(TAU * t / 0.18) * env(t, [(0, 0), (0.35, 0), (0.45, 1), (0.7, 1), (0.8, 0)])
    pose.root_loc = UP * rig.size * 0.04 * up + rig.front * -rig.size * 0.015 * up
    pose.pitch = 17 * up
    pose.abd_pitch = 12 * up
    pose.fang_open = 26 * up + 3 * shake
    pose.fang_pitch = 20 * up
    front_legs(rig, pose, {1: up, 2: 0.7 * up}, 40, [0, 10 + 5 * shake, 0, -5], swing=8, ik=0)
    for l in rig.legs:
        if l["pair"] <= 2:
            pose.legs[l["name"]].ik = 1 - min(1.0, up * 6)


def clip_poisonbite(rig, pose, t):
    """a slower, deeper bite: it rises with fangs spread, then drives forward and down, the abdomen tucking
    forward under it, holds the bite, and draws back"""
    rise = env(t, [(0, 0), (0.32, 1), (0.48, 0, "in"), (1.0, 0)])
    drive = env(t, [(0, 0), (0.32, 0), (0.48, 1, "in"), (0.78, 1), (1.0, 0)])
    pose.root_loc = (UP * rig.size * (0.03 * rise + 0.012 * drive)
                     + rig.front * rig.size * (-0.015 * rise + 0.055 * drive))
    pose.pitch = 9 * rise - 8 * drive
    pose.abd_pitch = 6 * rise - 16 * drive
    pose.abd_scale = 1 + 0.04 * drive
    pose.fang_open = 32 * rise + 4 * drive
    pose.fang_pitch = 22 * rise - 12 * drive
    lift = env(t, [(0, 0), (0.25, 1), (0.48, 0.7), (0.8, 0.7), (1.0, 0)])
    front_legs(rig, pose, {1: lift}, 30, [0, 18, -12, -10], swing=-6, ik=0)
    for l in rig.legs:
        if l["pair"] == 1:
            pose.legs[l["name"]].ik = 1 - min(1.0, lift * 5)


def clip_webcast(rig, pose, t):
    """the abdomen tips up and forward over the back, the front legs flick out and back"""
    tip = env(t, [(0, 0), (0.35, 1, "out"), (0.85, 1), (1.2, 0)])
    flick = env(t, [(0, 0), (0.4, 0), (0.55, 1, "out"), (0.75, 0.2), (0.85, 0.8, "out"), (1.05, 0)])
    pose.pitch = -5 * tip
    pose.root_loc = UP * rig.size * 0.01 * tip
    pose.abd_pitch = 48 * tip
    pose.abd_scale = 1 + 0.03 * flick
    pose.fang_open = 8 * flick
    front_legs(rig, pose, {1: flick}, 28, [0, -10, -20, -10], swing=22, ik=0)
    for l in rig.legs:
        if l["pair"] == 1:
            pose.legs[l["name"]].ik = 1 - min(1.0, flick * 5)


CLIPS = [("Idle", 4.0, clip_idle), ("Walk", 1.2, clip_walk), ("Gallop", 0.6, clip_gallop),
         ("Attack", 1.0, clip_attack), ("HitReact", 0.5, clip_hit), ("Death", 2.0, clip_death),
         ("RearUp", 1.0, clip_rearup), ("PoisonBite", 1.0, clip_poisonbite), ("WebCast", 1.2, clip_webcast)]


def bake_clip(rig, seconds, fps, fn):
    """every frame posed with IK live and read back as plain bone transforms; also which tips are planted"""
    frames = int(round(seconds * fps))
    out, planted = [], []
    for f in range(frames + 1):
        pose = Pose(rig)
        fn(rig, pose, f / fps)
        rig.settle(pose, 0.01)
        out.append(rig.snapshot())
        planted.append({l["name"] for l in rig.legs if pose.legs[l["name"]].planted})
    return out, planted


def write_action(rig, name, frames):
    arm = rig.arm
    act = bpy.data.actions.new(name)
    ad = arm.animation_data or arm.animation_data_create()
    ad.action = act
    for f, snap in enumerate(frames):
        for bn, m in snap.items():
            pb = arm.pose.bones[bn]
            loc, rot, sca = m.decompose()
            pb.location, pb.rotation_quaternion, pb.scale = loc, rot, sca
            for path in ("rotation_quaternion", "location", "scale"):
                pb.keyframe_insert(path, frame=f, group=bn)
    for fc in fcurves(act):
        for k in fc.keyframe_points:
            k.interpolation = "LINEAR"
    ad.action = None
    return act


# ---------------------------------------------------------------- checks and export

def check_clip(rig, act, rest):
    """lowest skin point; the highest planted tip (IK legs at ground targets); closest legs; leg skin inside body"""
    arm, mesh = rig.arm, rig.mesh
    ad = arm.animation_data
    ad.action = act
    if getattr(ad, "action_slot", 1) is None and act.slots:
        ad.action_slot = act.slots[0]
    first, last = int(act.frame_range[0]), int(act.frame_range[1])
    low, low_f, close, close_pair, inside = 1e9, None, 1e9, None, 0
    tip_lo, tip_hi = 1e9, -1e9
    close_by_frame = []
    steps = defaultdict(str)                 # per leg, per frame: "_" tip on the ground, "^" lifted
    for f in range(first, last + 1):
        bpy.context.scene.frame_set(f)
        dg = bpy.context.evaluated_depsgraph_get()
        e = mesh.evaluated_get(dg); m = e.to_mesh()
        co = [v.co.copy() for v in m.vertices]
        e.to_mesh_clear()
        z = min(c.z for c in co)
        if z < low:
            low, low_f = z, f
        # tips: lowest point of each leg's tip region; planted if within 3 cm of the ground at 3 m span
        for name, ids in rest["tip_ids"].items():
            steps[name] += "_" if min(co[i].z for i in ids) < 0.01 else "^"
            if name in rig.planted[act.name][f - first]:
                tz = min(co[i].z for i in ids)
                tip_lo, tip_hi = min(tip_lo, tz), max(tip_hi, tz)
        # leg against leg: closest distance between bone segments of different legs
        segs = {l["name"]: rig.joints(l) for l in rig.legs}
        close_f = 1e9
        for a in rig.legs:
            for b in rig.legs:
                if a["name"] >= b["name"]:
                    continue
                d = min(seg_dist(segs[a["name"]][i], segs[a["name"]][i + 1], segs[b["name"]][j], segs[b["name"]][j + 1])
                        for i in range(1, 4) for j in range(1, 4))
                close_f = min(close_f, d)
                if d < close:
                    close, close_pair = d, (a["name"], b["name"], f)
        # leg skin (outer 3/4) inside the body ellipsoids
        n_in = 0
        for bone, (c0, radii) in rest["ellipsoids"].items():
            M = arm.pose.bones[bone].matrix @ arm.data.bones[bone].matrix_local.inverted()
            Mi = M.inverted()
            for i in rest["leg_outer"]:
                q = Mi @ co[i] - c0
                if (q.x / radii.x) ** 2 + (q.y / radii.y) ** 2 + (q.z / radii.z) ** 2 < 0.8:
                    n_in += 1
        inside = max(inside, n_in)
        close_by_frame.append(round(close_f, 2))
    ad.action = None
    return {"lowest_m": round(low, 3), "at_frame": low_f,
            "planted_tips_z_m": [round(tip_lo, 3), round(tip_hi, 3)] if tip_hi > -1e9 else None, "closest_legs_m": round(close, 3),
            "closest_pair": close_pair, "leg_skin_in_body": inside,
            "closest_legs_last_m": close_by_frame[-1],
            "steps": {n: steps[n] for n in sorted(steps)} if act.name in ("Walk", "Gallop") else None}


def seg_dist(a0, a1, b0, b1):
    best = 1e9
    for t in (0.0, 0.25, 0.5, 0.75, 1.0):
        p = a0.lerp(a1, t)
        d = b1 - b0
        s = max(0.0, min(1.0, (p - b0).dot(d) / max(1e-9, d.dot(d))))
        best = min(best, (p - b0 - d * s).length)
        q = b0.lerp(b1, t)
        d2 = a1 - a0
        s2 = max(0.0, min(1.0, (q - a0).dot(d2) / max(1e-9, d2.dot(d2))))
        best = min(best, (q - a0 - d2 * s2).length)
    return best


def rest_measures(rig, parts):
    """vertex sets for the checks: each leg's tip region, the legs' outer three quarters, body ellipsoids"""
    surf, mesh = parts["surf"], rig.mesh
    by_pt = defaultdict(list)
    for v in mesh.data.vertices:
        by_pt[surf.of[v.index]].append(v.index)
    tip_ids, outer = {}, []
    for leg in parts["legs"]:
        ids = [vi for i, d in leg["dist"].items() if d < 0.05 * leg["stop"] for vi in by_pt[i]]
        tip_ids[leg["name"]] = ids
        outer += [vi for i, d in leg["dist"].items() if d < 0.7 * leg["stop"] and parts["owner"].get(i) is not None
                  and parts["legs"][parts["owner"][i]] is leg for vi in by_pt[i]]
    ell = {}
    owner = parts["owner"]
    front, C = parts["front"], parts["C"]
    body = [surf.pts[i] for i in range(len(surf.pts)) if i not in owner and all(i not in f["ids"] for f in parts["fangs"].values())]
    for bone, sel in (("Abdomen", lambda p: (p - C).dot(front) < parts["waist_s"]),
                      ("Body", lambda p: (p - C).dot(front) >= parts["waist_s"])):
        ps = [p for p in body if sel(p)]
        lo, hi = bounds(ps)
        ell[bone] = ((lo + hi) / 2, (hi - lo) / 2)
    return {"tip_ids": tip_ids, "leg_outer": outer, "ellipsoids": ell}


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
        img.name = "Image_0" if not out else "Image_%d" % len(out)
        out.append({"name": img.name, "before": before, "after": list(img.size)})
    return out


def main():
    args = arguments()
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.render.fps = args.fps
    old, mesh = import_rig(args.rig)
    scale, _ = normalise(old, mesh, GLTF_FORWARD, args.span)        # size first, so every measure is in metres
    front_name, front0, off = find_front(mesh)
    if args.front != "auto":
        front_name, front0, off = args.front, AXES[args.front], 0.0
    _, turn = normalise(old, mesh, front0, args.span)
    mesh.name = mesh.data.name = args.name
    for i, mat in enumerate(mesh.data.materials):
        if mat is not None:
            mat.name = args.name if i == 0 else "%s_%d" % (args.name, i)
    parts = find_parts(mesh, GLTF_FORWARD)
    tripo_bones = defaultdict(lambda: defaultdict(int))
    names = [g.name for g in mesh.vertex_groups]
    for v in mesh.data.vertices:
        i = parts["surf"].of[v.index]
        if i in parts["owner"] and v.groups:
            tripo_bones[parts["legs"][parts["owner"][i]]["name"]][names[max(v.groups, key=lambda g: g.weight).group]] += 1
    arm = build_armature(old, mesh, parts)
    skin(mesh, parts)
    print("SEAMS eased", ease_seams([mesh], rounds=6, rings=2))
    rig = Rig(arm, mesh, parts, args.fangs)
    # how far the body may sink in Death: until its lowest point (excluding legs) nearly reaches the ground
    loose = {i for piece in parts["surf"].loose for i in piece}
    body_low = min(p.z for i, p in enumerate(parts["surf"].pts) if i not in parts["owner"] and i not in loose)
    rig.sink = max(0.0, body_low - 0.01 * rig.size)

    baked, rig.planted = {}, {}
    for name, secs, fn in CLIPS:
        if args.clips and name not in args.clips.split(","):
            continue
        baked[name], rig.planted[name] = bake_clip(rig, secs, args.fps, fn)
    for l in rig.legs:
        pb = arm.pose.bones[l["bones"][-1]]
        for c in list(pb.constraints):
            pb.constraints.remove(c)
    for e in rig.targets.values():
        bpy.data.objects.remove(e)
    acts = {name: write_action(rig, name, frames) for name, frames in baked.items()}
    order = [n for n, _, _ in CLIPS if n in acts]

    ad = arm.animation_data or arm.animation_data_create()
    ad.action = None
    for tr in list(ad.nla_tracks):
        ad.nla_tracks.remove(tr)
    for name in order:
        act = acts[name]
        act.use_fake_user = True
        tr = ad.nla_tracks.new(); tr.name = name
        st = tr.strips.new(name, int(act.frame_range[0]), act)
        if getattr(st, "action_slot", 1) is None and act.slots:
            st.action_slot = act.slots[0]
        tr.mute = True
    for a in [a for a in bpy.data.actions if a.name not in acts or acts[a.name] is not a]:
        bpy.data.actions.remove(a)
    for pb in arm.pose.bones:
        pb.location = Vector(); pb.rotation_quaternion = Quaternion(); pb.scale = Vector((1, 1, 1))

    pts = world_points(mesh)
    lo, hi = bounds(pts)
    report = {"front_found": front_name, "front_off_axis_deg": round(off, 1),
              "scale": round(scale, 4), "turned_deg": round(turn, 1),
              "legs": [{"name": l["name"], "joints": [[round(c, 3) for c in j] for j in l["joints"]],
                        "length_m": round(l["arcs"][-1], 3), "ring_radius_m": round(l["radius"], 3),
                        "tripo_bones": dict(sorted(tripo_bones[l["name"]].items(), key=lambda kv: -kv[1]))}
                       for l in sorted(parts["legs"], key=lambda l: l["name"])],
              "fangs": sorted(parts["fangs"]), "triangles": sum(len(p.vertices) - 2 for p in mesh.data.polygons),
              "size_m": [round(hi.x - lo.x, 3), round(hi.y - lo.y, 3), round(hi.z - lo.z, 3)],
              "lowest_z": round(lo.z, 4), "bones": len(arm.data.bones)}
    if args.check:
        rest = rest_measures(rig, parts)
        report["rest_tip_lowest_m"] = {n: round(min(mesh.data.vertices[i].co.z for i in ids), 3)
                                      for n, ids in rest["tip_ids"].items()}
        report["checks"] = {n: check_clip(rig, acts[n], rest) for n in order}
        scene.frame_set(0)

    report["textures"] = shrink_texture(args.texture)
    bpy.ops.object.select_all(action="DESELECT")
    for o in (arm, mesh):
        o.select_set(True)
    bpy.context.view_layer.objects.active = arm
    bpy.ops.export_scene.gltf(filepath=args.output, export_format="GLB", use_selection=True, export_yup=True,
                              export_apply=False, export_skins=True, export_animations=True,
                              export_animation_mode="NLA_TRACKS", export_force_sampling=False,
                              export_frame_range=False, export_anim_single_armature=True,
                              export_def_bones=False, export_morph=False, export_cameras=False,
                              export_lights=False, export_image_format="JPEG", export_jpeg_quality=88)
    report["clips"] = {n: round((acts[n].frame_range[1] - acts[n].frame_range[0]) / args.fps, 2) for n in order}
    print("SPIDER " + json.dumps(report))


if __name__ == "__main__":
    main()
