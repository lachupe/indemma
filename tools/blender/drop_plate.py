"""Removes the flat base plate Meshy sometimes bakes under a model (the user, 2026-11-19).

    $BLENDER_BIN -b --factory-startup -P tools/blender/drop_plate.py -- \
        --input model.glb --output clean.glb [--island-height 0.04] [--island-span 0.6] [--slab-ratio 1.08] [--slab-flat 0.15] [--plane]

Never writes over the input (refuses the same path). No decimation, no remesh: the triangle count drops by the
plate's faces only. Two cases, tried in this order, and what was done is printed on a line starting "DROP_PLATE":

(a) island: the lowest loose part (vertices welded by position, because Meshy splits them along texture seams) is a
    thin flat island, lower than --island-height of the model's height and spanning at least --island-span of the
    model's footprint: its faces are deleted ("island removed").
(b) fused slab: the bottom has a wide flat band whose footprint is --slab-ratio times wider (box area) than the model
    just above it, and up-facing faces (at least --slab-flat of the footprint in area; lower it for a bumpy dirt disc) lie flat on its top: everything below the slab's top surface is cut off
    (and anything lying on the slab whose underside is below the cut goes with it: the Old Castle gate's drawbridge deck,
    fornost-ruins-027b-castle-gate, 2026-11-28, left two thin rails; look at the views after)
    (bisect, the inner side cleared, the bottom left open, no fill) ("cut at z=...").
(c) tilted or floor plate (only with --plane, tried last, on what (a) and (b) left; it fires on almost any model with
    a flat foot, so name the models it is for after looking at them: the corner floor, the fallen fence's plank slab): a RANSAC plane through the biggest flat faces
    in the model's lowest --plane-low of height gives the plate's axis u (pointing to the model's mass); a second
    RANSAC over the up-facing (along u) faces of the bottom finds the plate's top surface. Everything within the
    plate's thickness of that surface is deleted: faces facing within --plane-angle of +-u, and every face lying wholly
    below the surface (rim, sides). Anything above stays. Needed only when the plate's flat area is at least
    --plane-area of the model's footprint in the plate's plane. Loose parts left smaller than --part-keep of the
    largest one (plants and splinters that stood on the plate) are dropped with it. "plane plate removed (...)".
Otherwise "no plate": the model is written unchanged.
Blender's Z is up here (glTF Y).
"""

import os as _guard_os, sys as _guard_sys  # tools/write_guard.py: never over the input without --in-place
_guard_sys.path.insert(0, _guard_os.path.join(_guard_os.path.dirname(_guard_os.path.abspath(__file__)), ".."))
import write_guard  # noqa: E402
import argparse
import math
import os
import random
import sys

import bmesh
import bpy
from mathutils import Vector


def arguments():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    p = argparse.ArgumentParser()
    p.add_argument("--input", required=True)
    p.add_argument("--output", required=True)
    p.add_argument("--island-height", type=float, default=0.04)
    p.add_argument("--island-span", type=float, default=0.6)
    p.add_argument("--slab-ratio", type=float, default=1.08)
    p.add_argument("--slab-flat", type=float, default=0.15)
    p.add_argument("--plane-low", type=float, default=0.12)
    p.add_argument("--plane-angle", type=float, default=25.0)
    p.add_argument("--plane-area", type=float, default=0.1)
    p.add_argument("--part-keep", type=float, default=0.05)
    p.add_argument("--plane", action="store_true")
    a = write_guard.parse(p, argv)
    return a


def world_bmesh(ob):
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    bmesh.ops.transform(bm, matrix=ob.matrix_world, verts=bm.verts)
    return bm


def parts(bm):
    """Loose parts as lists of faces, connected by positions (rounded to 0.1 mm)."""
    key = {v.index: tuple(round(c, 4) for c in v.co) for v in bm.verts}
    parent = {}

    def find(k):
        while parent.setdefault(k, k) != k:
            parent[k] = parent[parent[k]]
            k = parent[k]
        return k

    for f in bm.faces:
        ks = [key[v.index] for v in f.verts]
        for k in ks[1:]:
            parent[find(k)] = find(ks[0])
    groups = {}
    for f in bm.faces:
        groups.setdefault(find(key[f.verts[0].index]), []).append(f)
    return list(groups.values())


def box(faces):
    vs = [v.co for f in faces for v in f.verts]
    return (min(v.x for v in vs), max(v.x for v in vs), min(v.y for v in vs), max(v.y for v in vs),
            min(v.z for v in vs), max(v.z for v in vs))


def area(b):
    return max(b[1] - b[0], 1e-9) * max(b[3] - b[2], 1e-9)


def verts_box(vs):
    return (min(v.co.x for v in vs), max(v.co.x for v in vs), min(v.co.y for v in vs), max(v.co.y for v in vs),
            min(v.co.z for v in vs), max(v.co.z for v in vs))


def ransac_plane(items, tol, tries=400, angle=10.0, signed=False):
    """items: (centre, normal, area). Best plane (normal, point, inlier area, inliers) by inlier area."""
    rnd = random.Random(7)
    cos = math.cos(math.radians(angle))
    big = sorted(items, key=lambda t: -t[2])[:max(40, len(items) // 6)]
    weights = [t[2] for t in big]
    best = None
    for c, n, _ in rnd.choices(big, weights=weights, k=min(tries, len(big) * 3)):
        inl = [t for t in items if (t[1].dot(n) if signed else abs(t[1].dot(n))) >= cos and abs((t[0] - c).dot(n)) <= tol]
        tot = sum(t[2] for t in inl)
        if best is None or tot > best[2]:
            best = (n, c, tot, inl)
    return best


def plane_plate(bm, a):
    """Stage (c). Returns (said, faces to delete) or (None, [])."""
    vs = [v.co for v in bm.verts]
    allb = verts_box(bm.verts)
    ext = max(allb[1] - allb[0], allb[3] - allb[2], allb[5] - allb[4])
    low_z = allb[4] + (allb[5] - allb[4]) * a.plane_low
    tol = 0.012 * ext
    cen = Vector(tuple(sum(c) / len(vs) for c in zip(*vs)))
    low = [(f.calc_center_median(), f.normal.copy(), f.calc_area()) for f in bm.faces
           if f.calc_center_median().z <= low_z and f.calc_area() > 1e-7]
    if len(low) < 20:
        return None, []
    p1 = ransac_plane(low, tol)
    u = p1[0].copy()
    if (cen - p1[1]).dot(u) < 0:
        u = -u
    # the top surface: up-facing (along u) faces in the lowest slice measured along u
    ds = [(c - p1[1]).dot(u) for c in vs]
    dmin, dmax = min(ds), max(ds)
    cut = dmin + (dmax - dmin) * a.plane_low
    up = [(f.calc_center_median(), f.normal.copy(), f.calc_area()) for f in bm.faces
          if f.normal.dot(u) > 0.9 and (f.calc_center_median() - p1[1]).dot(u) <= cut + 1e-9]
    if len(up) < 10:
        return None, []
    top = ransac_plane(up, tol, signed=True)
    n, c0 = top[0], top[1]
    u = n if n.dot(u) > 0 else -n
    ds = [(v - c0).dot(u) for v in vs]
    dmin = min(ds)
    # footprint of the model in the plate's plane (box in two axes across u)
    ax = u.cross(Vector((1, 0, 0)) if abs(u.x) < 0.9 else Vector((0, 1, 0))).normalized()
    ay = u.cross(ax)
    pa = [(v - c0).dot(ax) for v in vs]
    pb = [(v - c0).dot(ay) for v in vs]
    foot = (max(pa) - min(pa)) * (max(pb) - min(pb))
    ratio = max(top[2], p1[2] if p1[0].dot(u) < -0.9 else 0.0) / foot
    thick = -dmin
    if ratio < a.plane_area or thick > 0.25 * (max(ds) - dmin):
        return None, []
    cosa = math.cos(math.radians(a.plane_angle))
    kill = []
    for f in bm.faces:
        dd = [(v.co - c0).dot(u) for v in f.verts]
        wholly_below = max(dd) <= tol
        flat = abs(f.normal.dot(u)) >= cosa and max(dd) <= tol * 1.5 and min(dd) >= dmin - tol
        if wholly_below or flat:
            kill.append(f)
    tilt = math.degrees(math.acos(max(-1, min(1, u.z))))
    return f"plane plate removed (top surface covers {ratio:.2f} of the footprint, {thick:.3f} thick, tilted {tilt:.1f} deg, {len(kill)} faces)", kill


def process(ob, a):
    bm = world_bmesh(ob)
    allb = verts_box(bm.verts)
    height = allb[5] - allb[4]
    foot = area(allb)
    said = "no plate"
    ps = parts(bm)
    if len(ps) > 1:
        low = min(ps, key=lambda g: box(g)[4])
        b = box(low)
        if (b[5] - b[4]) < a.island_height * height and area(b) >= a.island_span * foot:
            bmesh.ops.delete(bm, geom=low, context="FACES")
            said = f"island removed ({len(low)} faces, {b[5] - b[4]:.3f} of {height:.3f} high)"
    if said == "no plate":
        # slab: look at the bottom 15 % in 1 % steps for a top surface of up-facing faces with a wider band below it
        best = None
        for step in range(1, 16):
            z = allb[4] + height * step / 100.0
            below = [v for v in bm.verts if v.co.z <= z + 1e-6]
            above = [v for v in bm.verts if z < v.co.z <= z + height * 0.05]
            if len(below) < 8 or len(above) < 8:
                continue
            ratio = area(verts_box(below)) / area(verts_box(above))
            flat = sum(f.calc_area() for f in bm.faces
                       if f.normal.z > 0.9 and abs(sum(v.co.z for v in f.verts) / len(f.verts) - z) < height * 0.012)
            if ratio >= a.slab_ratio and flat > a.slab_flat * foot and (best is None or ratio > best[0]):
                best = (ratio, z)
        if best:
            z = best[1]
            geom = list(bm.verts) + list(bm.edges) + list(bm.faces)
            bmesh.ops.bisect_plane(bm, geom=geom, plane_co=(0, 0, z), plane_no=(0, 0, 1), clear_inner=True,
                                   clear_outer=False)
            said = f"cut at z={z:.3f} (box ratio {best[0]:.2f}, {z - allb[4]:.3f} above the foot)"
    if a.plane:
        why, kill = plane_plate(bm, a)
        if why:
            bmesh.ops.delete(bm, geom=kill, context="FACES")
            ps = [g for g in parts(bm) if g]
            if ps:
                top = max(len(g) for g in ps)
                small = [f for g in ps if len(g) < a.part_keep * top for f in g]
                if small:
                    bmesh.ops.delete(bm, geom=small, context="FACES")
                    why += f"; {len(small)} faces of small loose parts dropped"
            said = why if said == "no plate" else said + "; " + why
    # back into the object (world to local)
    if said != "no plate":
        bmesh.ops.transform(bm, matrix=ob.matrix_world.inverted(), verts=bm.verts)
        bm.to_mesh(ob.data)
        ob.data.update()
    bm.free()
    return said


def main():
    a = arguments()
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=a.input)
    meshes = [o for o in bpy.data.objects if o.type == "MESH"]
    before = sum(len(o.data.polygons) for o in meshes)
    said = [process(o, a) for o in meshes]
    after = sum(len(o.data.polygons) for o in meshes)
    print("DROP_PLATE", os.path.basename(os.path.dirname(a.input)), "|", "; ".join(said), f"| faces {before} -> {after}")
    bpy.ops.export_scene.gltf(filepath=a.output, export_format="GLB")


if __name__ == "__main__":
    main()
