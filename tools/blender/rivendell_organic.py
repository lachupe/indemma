import argparse
import math
import os
import sys

import bmesh
import bpy

STOREY_TOP = 4.15
SIDES = 10


def blend(point):
    return (point[0], -point[2], point[1])


class Part:
    def __init__(self, name, colour):
        self.name, self.colour = name, colour
        self.verts, self.faces = [], []

    def vert(self, point):
        self.verts.append(blend(point))
        return len(self.verts) - 1

    def face(self, *ids):
        self.faces.append(tuple(ids))

    def quad(self, a, b, c, d, both=False):
        ids = [self.vert(p) for p in (a, b, c, d)]
        self.face(*ids)
        if both:
            self.face(*reversed(ids))

    def tube(self, path, radii, sides=SIDES, closed_ends=True):
        rings = []
        for i, point in enumerate(path):
            ahead = path[min(i + 1, len(path) - 1)]
            back = path[max(i - 1, 0)]
            tangent = normal_of(sub(ahead, back))
            side = normal_of(cross(tangent, (0.0, 0.0, 1.0)) if abs(tangent[2]) < 0.9 else cross(tangent, (1.0, 0.0, 0.0)))
            up = cross(tangent, side)
            ring = []
            for k in range(sides):
                angle = 2 * math.pi * k / sides
                offset = tuple(radii[i] * (math.cos(angle) * side[j] + math.sin(angle) * up[j]) for j in range(3))
                ring.append(self.vert(tuple(point[j] + offset[j] for j in range(3))))
            rings.append(ring)
        for a, b in zip(rings, rings[1:]):
            for k in range(sides):
                self.face(a[k], a[(k + 1) % sides], b[(k + 1) % sides], b[k])
        if closed_ends:
            self.face(*reversed(rings[0]))
            self.face(*rings[-1])

    def lathe(self, profile, sides=SIDES, centre=(0.0, 0.0)):
        rings = []
        for radius, height in profile:
            rings.append([self.vert((centre[0] + radius * math.cos(2 * math.pi * k / sides), height, centre[1] + radius * math.sin(2 * math.pi * k / sides))) for k in range(sides)])
        for a, b in zip(rings, rings[1:]):
            for k in range(sides):
                self.face(a[(k + 1) % sides], a[k], b[k], b[(k + 1) % sides])
        self.face(*rings[0])
        self.face(*reversed(rings[-1]))

    def blade(self, base, heading, length, width, rise, curl=0.5, steps=5):
        axis = (math.cos(heading), 0.0, math.sin(heading))
        across = (-axis[2], 0.0, axis[0])
        left, right = [], []
        for i in range(steps + 1):
            t = i / steps
            lift = rise * (t ** 1.4) + curl * length * 0.5 * (t ** 3) * -1.0
            centre = tuple(base[j] + axis[j] * length * t for j in range(3))
            centre = (centre[0], centre[1] + lift, centre[2])
            half = width * 0.5 * math.sin(math.pi * min(1.0, t * 0.92 + 0.04)) ** 0.8
            left.append(self.vert(tuple(centre[j] + across[j] * half for j in range(3))))
            right.append(self.vert(tuple(centre[j] - across[j] * half for j in range(3))))
        for i in range(steps):
            self.face(left[i], right[i], right[i + 1], left[i + 1])
            self.face(left[i + 1], right[i + 1], right[i], left[i])

    def prism(self, polygon, z0, z1):
        front = [self.vert((x, y, z0)) for x, y in polygon]
        back = [self.vert((x, y, z1)) for x, y in polygon]
        for tri in earclip(polygon):
            self.face(front[tri[2]], front[tri[1]], front[tri[0]])
            self.face(back[tri[0]], back[tri[1]], back[tri[2]])
        count = len(polygon)
        for i in range(count):
            j = (i + 1) % count
            self.face(front[i], front[j], back[j], back[i])

    def box(self, lo, hi):
        x0, y0, z0 = lo
        x1, y1, z1 = hi
        self.prism([(x0, y0), (x1, y0), (x1, y1), (x0, y1)], z0, z1)


def sub(a, b):
    return tuple(a[i] - b[i] for i in range(3))


def cross(a, b):
    return (a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0])


def normal_of(a):
    length = math.sqrt(sum(v * v for v in a)) or 1.0
    return tuple(v / length for v in a)


def area2(poly):
    return sum(poly[i][0] * poly[(i + 1) % len(poly)][1] - poly[(i + 1) % len(poly)][0] * poly[i][1] for i in range(len(poly)))


def earclip(poly):
    index = list(range(len(poly)))
    if area2(poly) < 0:
        index.reverse()
    out = []

    def inside(p, a, b, c):
        def side(u, v, w):
            return (u[0] - w[0]) * (v[1] - w[1]) - (v[0] - w[0]) * (u[1] - w[1])
        d1, d2, d3 = side(p, a, b), side(p, b, c), side(p, c, a)
        return not ((d1 < 0 or d2 < 0 or d3 < 0) and (d1 > 0 or d2 > 0 or d3 > 0))

    guard = 0
    while len(index) > 3 and guard < 10000:
        guard += 1
        for k in range(len(index)):
            a, b, c = index[k - 1], index[k], index[(k + 1) % len(index)]
            pa, pb, pc = poly[a], poly[b], poly[c]
            if (pb[0] - pa[0]) * (pc[1] - pa[1]) - (pb[1] - pa[1]) * (pc[0] - pa[0]) <= 1e-9:
                continue
            if any(inside(poly[o], pa, pb, pc) for o in index if o not in (a, b, c)):
                continue
            out.append((a, b, c))
            index.pop(k)
            break
        else:
            break
    out.append(tuple(index))
    return out


def arc(centre, radius, a0, a1, count):
    return [(centre[0] + radius * math.cos(a0 + (a1 - a0) * i / count), centre[1] + radius * math.sin(a0 + (a1 - a0) * i / count)) for i in range(count + 1)]


def column():
    part = Part("column", (0.9, 0.9, 0.88))
    part.lathe([(0.0, 0.0), (0.21, 0.0), (0.21, 0.09), (0.17, 0.13), (0.17, 0.2), (0.135, 0.24), (0.13, 0.6), (0.122, 2.0), (0.112, 3.45), (0.135, 3.5), (0.135, 3.56), (0.11, 3.6), (0.0, 3.6)], sides=12)
    for k in range(8):
        heading = 2 * math.pi * k / 8
        part.blade((0.1 * math.cos(heading), 3.58, 0.1 * math.sin(heading)), heading, 0.4, 0.24, 0.3, 0.8)
        mid = heading + math.pi / 8
        part.blade((0.11 * math.cos(mid), 3.6, 0.11 * math.sin(mid)), mid, 0.22, 0.13, 0.24, 0.6)
    part.lathe([(0.0, 3.93), (0.27, 3.93), (0.3, 3.99), (0.3, 4.1), (0.27, STOREY_TOP), (0.0, STOREY_TOP)], sides=12)
    return part


def arch():
    part = Part("arch-slim", (0.9, 0.9, 0.88))
    spring, radius, half = 2.0, 1.78, 2.0
    curve = arc((0.0, spring), radius, math.pi, 0.0, 24)
    outline = [(-half, spring), (-radius, spring)] + curve[1:-1] + [(radius, spring), (half, spring), (half, STOREY_TOP), (-half, STOREY_TOP)]
    part.prism(outline, -0.09, 0.09)
    path = [(x, y, -0.1) for x, y in arc((0.0, spring), radius + 0.05, math.pi, 0.0, 24)]
    part.tube(path, [0.055] * len(path), sides=6)
    for sign in (-1, 1):
        for k in range(4):
            leaf_blade_vertical(part, sign * 1.72, 2.55 + 0.28 * k, math.pi * 0.5 + sign * (-0.7 + 0.12 * k), 0.34 - 0.03 * k, -0.11, 0.07)
        for k in range(3):
            leaf_blade_vertical(part, sign * 1.5, 3.3, math.pi * 0.5 - sign * (0.35 + 0.5 * k), 0.4 - 0.05 * k, -0.11, 0.07)
    return part


def strut():
    part = Part("strut", (0.26, 0.29, 0.24))
    main = bezier([(0.0, -1.15), (0.1, 0.6), (1.0, 0.1), (1.75, 0.5)], 14)
    part.tube([(0.0, y, -r) for r, y in main], [0.06 - 0.03 * i / 13 for i in range(14)], sides=7)
    brace = bezier([(0.0, -0.1), (0.6, -0.05), (1.0, 0.3), (1.2, 0.5)], 10)
    part.tube([(0.0, y, -r) for r, y in brace], [0.035 - 0.015 * i / 9 for i in range(10)], sides=6)
    part.lathe([(0.0, -1.3), (0.05, -1.26), (0.075, -1.2), (0.07, -1.12), (0.0, -1.1)], sides=7)
    for k in range(2):
        part.blade((0.0, -0.9 + 0.55 * k, -0.02 - 0.3 * k), math.pi * 0.5 + 0.0, 0.3, 0.14, 0.12, 0.3, 4)
    return part


def bezier(points, count):
    out = []
    for i in range(count):
        t = i / (count - 1)
        u = 1 - t
        x = u ** 3 * points[0][0] + 3 * u * u * t * points[1][0] + 3 * u * t * t * points[2][0] + t ** 3 * points[3][0]
        y = u ** 3 * points[0][1] + 3 * u * u * t * points[1][1] + 3 * u * t * t * points[2][1] + t ** 3 * points[3][1]
        out.append((x, y))
    return out


def bud(part, centre, height, radius, sides=6):
    part.lathe([(0.0, centre[1]), (radius * 0.9, centre[1] + height * 0.25), (radius, centre[1] + height * 0.45), (radius * 0.6, centre[1] + height * 0.75), (0.0, centre[1] + height)], sides=sides, centre=(centre[0], centre[2]))


def crest():
    part = Part("crest", (0.26, 0.29, 0.24))
    path = [(-1.0 + 2.0 * i / 8, 0.0, 0.0) for i in range(9)]
    part.tube(path, [0.05] * 9, sides=6)
    for x in (-0.75, -0.25, 0.25, 0.75):
        bud(part, (x, 0.02, 0.0), 0.2, 0.06)
    for x in (-0.5, 0.0, 0.5, 1.0, -1.0):
        part.blade((x, 0.02, 0.0), math.pi * 0.5, 0.07, 0.04, 0.05, 0.2, 3)
    return part


def finial():
    part = Part("finial", (0.26, 0.29, 0.24))
    part.lathe([(0.0, 0.0), (0.09, 0.0), (0.06, 0.1), (0.03, 0.3), (0.035, 0.7), (0.1, 0.82), (0.12, 0.95), (0.05, 1.15), (0.015, 1.5), (0.0, 1.75)], sides=8)
    for k in range(6):
        heading = 2 * math.pi * k / 6
        part.blade((0.03 * math.cos(heading), 0.55, 0.03 * math.sin(heading)), heading, 0.22, 0.09, 0.2, 0.9, 4)
    return part


def gable_plate():
    part = Part("gable-plate", (0.9, 0.9, 0.88))
    half, bottom, top, sill, spring, radius = 2.88, 4.1, 8.9, 5.2, 6.4, 1.8
    part.prism([(-half, bottom), (half, bottom), (half, sill), (-half, sill)], -0.25, 0.25)
    part.prism([(-half, sill), (-radius, sill), (-radius, top), (-half, top)], -0.25, 0.25)
    part.prism([(radius, sill), (half, sill), (half, top), (radius, top)], -0.25, 0.25)
    curve = arc((0.0, spring), radius, math.pi, 0.0, 24)
    part.prism(curve + [(radius, top), (-radius, top)], -0.25, 0.25)
    part.box((-radius, sill - 0.15, 0.25), (radius, sill, 1.8))
    for x in (-radius + 0.1, radius - 0.1):
        part.box((x - 0.07, sill - 0.55, 0.25), (x + 0.07, sill - 0.15, 0.7))
    return part


def gable_tracery():
    part = Part("gable-tracery", (0.9, 0.9, 0.88))
    sill, spring, radius = 5.2, 6.4, 1.8
    frame = [(x, y, 0.0) for x, y in arc((0.0, spring), radius - 0.06, math.pi, 0.0, 20)]
    part.tube(frame, [0.05] * len(frame), sides=6)
    for x in (-radius + 0.06, radius - 0.06):
        part.tube([(x, sill + 0.06, 0.0), (x, spring, 0.0)], [0.05, 0.05], sides=6)
    part.tube([(-radius + 0.06, sill + 0.06, 0.0), (radius - 0.06, sill + 0.06, 0.0)], [0.05, 0.05], sides=6)
    for x in (-0.6, 0.6):
        top = spring + math.sqrt(max(0.0, (radius - 0.06) ** 2 - x * x))
        part.tube([(x, sill + 0.06, 0.0), (x, top - 0.02, 0.0)], [0.03, 0.03], sides=6)
    for phase in (0.0, math.pi):
        path = [(-radius + 0.1 + (2 * radius - 0.2) * i / 24, 6.0 + 0.55 * math.sin(2 * math.pi * 1.5 * i / 24 + phase), 0.0) for i in range(25)]
        part.tube(path, [0.028] * 25, sides=6)
    for x, y, h in ((-1.2, 6.0, 0.3), (0.0, 6.0, 0.4), (1.2, 6.0, 0.3), (-0.6, 7.3, 0.3), (0.6, 7.3, 0.3)):
        for k in range(5):
            heading = math.pi * 0.5 + (k - 2) * 0.55
            leaf_blade_vertical(part, x, y, heading, h)
    return part


def leaf_blade_vertical(part, x, y, heading, length, z=0.0, wide=0.045):
    steps = 4
    left, right = [], []
    for i in range(steps + 1):
        t = i / steps
        cx, cy = x + math.cos(heading) * length * t, y + math.sin(heading) * length * t
        half = wide * math.sin(math.pi * min(1.0, t * 0.9 + 0.05))
        nx, ny = -math.sin(heading), math.cos(heading)
        left.append(part.vert((cx + nx * half, cy + ny * half, z)))
        right.append(part.vert((cx - nx * half, cy - ny * half, z)))
    for i in range(steps):
        part.face(left[i], right[i], right[i + 1], left[i + 1])
        part.face(left[i + 1], right[i + 1], right[i], left[i])


PARTS = (column, arch, strut, crest, finial, gable_plate, gable_tracery)


def write(part, folder):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    mesh = bpy.data.meshes.new(part.name)
    mesh.from_pydata(part.verts, [], [list(face) for face in part.faces])
    mesh.update()
    shaped = bmesh.new()
    shaped.from_mesh(mesh)
    bmesh.ops.remove_doubles(shaped, verts=shaped.verts, dist=1e-5)
    bmesh.ops.dissolve_degenerate(shaped, edges=shaped.edges, dist=1e-6)
    shaped.to_mesh(mesh)
    shaped.free()
    mesh.validate(clean_customdata=True)
    for polygon in mesh.polygons:
        polygon.use_smooth = False
    made = bpy.data.materials.new("organic")
    made.use_nodes = True
    node = made.node_tree.nodes["Principled BSDF"]
    node.inputs["Base Color"].default_value = (*part.colour, 1.0)
    node.inputs["Roughness"].default_value = 0.8
    mesh.materials.append(made)
    thing = bpy.data.objects.new(part.name, mesh)
    bpy.context.scene.collection.objects.link(thing)
    path = os.path.join(folder, part.name + ".glb")
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", export_apply=True, export_yup=True, export_animations=False)
    return len(part.faces)


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(description="Models the organic parts of Rivendell's own look: slender columns with leaf capitals, a slim arch, a curved strut, a crest with buds, a finial, an open gable with tracery")
    parser.add_argument("--out", required=True)
    args = parser.parse_args(argv)
    os.makedirs(args.out, exist_ok=True)
    for build in PARTS:
        part = build()
        print("organic %s %d faces" % (part.name, write(part, args.out)))


main()
