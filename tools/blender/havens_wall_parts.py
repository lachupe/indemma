"""The Grey Havens' white town wall as house-kit parts (FIX.545 part 2), made headless:

    blender -b --factory-startup -P tools/blender/havens_wall_parts.py -- --out assets/house_parts/havens [--part NAME]

Smooth white marble, a little worn by salt wind at the foot; the outer breastwork is a low flowing wave line, not merlons.
One 1024 x 1024 picture per part: six cells (marble, pale wood, oak, silver, iron, spare), every face mapped planar into its cell.
Every number the game needs (sockets, walk height, gate openings, hinge sides) is written once in WALL below and mirrored into
data/havens_wall_parts.json by this script, so the test and city_ring read the same facts.
"""
import json
import math
import sys
from pathlib import Path

import bmesh
import bpy
import numpy as np

# ---- the facts -------------------------------------------------------------------------------------------------------
WALK = 5.3          # y of the wall-walk: the one number; the breastwork and the curb are cut from it
LONG, THICK, TALL = 4.0, 1.4, 6.0
CREST, TROUGH = 6.0, 5.72   # the wave breastwork, over the walk
CURB = 5.55         # the low plain inner curb
PERIOD = 2.0        # of the wave, along the wall; LONG / PERIOD whole, so the runs join
BREAST = (0.45, 0.70)   # z span of the breastwork on the outer (+Z) face
TOWER_R, TOWER_H = 2.2, 9.0
OPEN_W, OPEN_H, SPRING = 2.8, 4.02, 1.6   # a pointed gate opening: two arcs of radius OPEN_W
LEAF_D = 0.12
GATES = {
    "harlond": {"leaf": "pale wood sheathed with silver and mithril", "face": "wood", "metal": "silver"},
    "forlond": {"leaf": "solid oak banded with iron", "face": "oak", "metal": "iron"},
}
CELLS = {"marble": 0, "wood": 1, "oak": 2, "silver": 3, "iron": 4}   # cell index in a 2 x 3 grid
TEX = 1024
CHAMFER = 0.015


# ---- a lean solid maker ----------------------------------------------------------------------------------------------
class Solids:
    """Closed solids as polygon faces with planar UVs into one cell each."""

    def __init__(self):
        self.faces = []   # (list of 3d points, cell, box)

    def poly(self, rings_faces, cell, box):
        for f in rings_faces:
            self.faces.append((f, cell, box))

    def prism(self, outline, x0, x1, cell, box=None, axis="x"):
        """outline: list of (a, b) ccw seen from +axis; extruded along axis from x0 to x1. axis x: (z, y); z: (x, y)."""
        def p(a, b, t):
            return (t, b, a) if axis == "x" else (a, b, t)
        n = len(outline)
        lo = [p(a, b, x0) for a, b in outline]
        hi = [p(a, b, x1) for a, b in outline]
        faces = [list(reversed(lo)), hi]
        for i in range(n):
            j = (i + 1) % n
            faces.append([lo[i], lo[j], hi[j], hi[i]])
        pts = np.array(lo + hi)
        box = box or (pts.min(0), pts.max(0))
        # orientation is fixed after the build by the volume sign
        self.poly(faces, cell, box)

    def sections(self, secs, cell, box=None):
        """secs: list of closed loops (same length) of 3d points, loops all wound alike; capped at both ends."""
        n = len(secs[0])
        faces = [list(reversed(secs[0])), list(secs[-1])]
        for a, b in zip(secs, secs[1:]):
            for i in range(n):
                j = (i + 1) % n
                faces.append([a[i], a[j], b[j], b[i]])
        pts = np.array([q for s in secs for q in s])
        self.poly(faces, cell, box or (pts.min(0), pts.max(0)))

    def box(self, x0, x1, y0, y1, z0, z1, cell, box=None):
        self.prism([(z0, y0), (z1, y0), (z1, y1), (z0, y1)], x0, x1, cell, box)

    def torus(self, prof, n, cell, wave=None):
        """prof: closed ccw loop of (r, y); revolved about Y. wave(theta) lifts the points flagged by a third value."""
        rings = []
        for k in range(n):
            th = 2 * math.pi * k / n
            ring = []
            for q in prof:
                r, y = q[0], q[1]
                if len(q) > 2 and wave:
                    y += wave(th) * q[2]
                ring.append((r * math.cos(th), y, r * math.sin(th)))
            rings.append(ring)
        m = len(prof)
        faces = []
        for k in range(n):
            a, b = rings[k], rings[(k + 1) % n]
            for i in range(m):
                j = (i + 1) % m
                faces.append([a[i], b[i], b[j], a[j]])
        pts = np.array([q for r_ in rings for q in r_])
        self.poly(faces, cell, (pts.min(0), pts.max(0)))

    def loft(self, levels, n, cell):
        """levels: list of (r, y) from bottom up; a solid round shaft capped at both ends."""
        secs = []
        for r, y in levels:
            secs.append([(r * math.cos(2 * math.pi * k / n), y, r * math.sin(2 * math.pi * k / n)) for k in range(n)])
        # wound so the first loop seen from below is clockwise
        self.sections([list(reversed(s)) for s in secs], cell)


def uv_for(point, normal, cell, box):
    lo, hi = box
    span = np.maximum(hi - lo, 1e-6)
    t = (np.array(point) - lo) / span
    ax = int(np.argmax(np.abs(normal)))
    if ax == 2:
        u, v = t[0], t[1]
    elif ax == 0:
        u, v = t[2], t[1]
    else:
        u, v = t[0], t[2]
    col, row = cell % 2, cell // 2
    cw, ch = TEX / 2, TEX / 3
    margin = 3.0
    return ((col * cw + margin + u * (cw - 2 * margin)) / TEX, (row * ch + margin + v * (ch - 2 * margin)) / TEX)


# ---- the marble and the wood -----------------------------------------------------------------------------------------
def periodic_noise(h, w, rng, power, lo=1):
    f = np.fft.fft2(rng.standard_normal((h, w)))
    fy = np.fft.fftfreq(h)[:, None] * h
    fx = np.fft.fftfreq(w)[None, :] * w
    r = np.sqrt(fx * fx + fy * fy)
    r[0, 0] = 1
    f *= (r ** -power) * (r >= lo)
    f[0, 0] = 0
    out = np.real(np.fft.ifft2(f))
    return out / (np.abs(out).max() + 1e-9)


def atlas():
    rng = np.random.default_rng(545)
    cw, ch = TEX // 2, TEX // 3 + 1
    img = np.zeros((TEX, TEX, 3), np.float32)
    img[:] = 0.5
    yy = np.linspace(0, 1, ch)[:, None]
    # marble: warm-cool white, faint veins, a salt-stained foot and a little cool wear
    n = periodic_noise(ch, cw, rng, 1.6)
    vein = 1 - np.abs(np.sin((np.arange(cw)[None, :] / cw * 6 + n * 3.2) * math.pi))
    m = 0.90 + 0.05 * n - 0.035 * np.clip(vein - 0.8, 0, 1) * 5
    m = m * (1 - 0.16 * np.exp(-yy * 12))                 # the foot: salt damp
    m = m * (1 - 0.05 * periodic_noise(ch, cw, rng, 0.9) ** 2)
    marble = np.stack([m * 0.985, m * 0.995, m * 1.0], -1)
    marble[:, :, 1] *= 1 - 0.03 * np.exp(-yy * 8)
    marble[:, :, 2] *= 1 + 0.01 * np.exp(-yy * 8)
    def wood(base, grain_hz, rng):
        g = periodic_noise(ch, cw, rng, 1.2)
        stripes = 0.5 + 0.5 * np.sin(np.arange(cw)[None, :] * 2 * math.pi * grain_hz / cw + g * 6)
        plank = (np.arange(cw)[None, :] // (cw // 5)) % 2 * 0.04
        t = (0.8 + 0.2 * stripes - plank)[:, :, None]
        return np.clip(t * np.array(base)[None, None, :] + 0.0 * g[:, :, None], 0, 1)
    tiles = {
        "marble": marble,
        "wood": wood((0.84, 0.74, 0.55), 40, rng),
        "oak": wood((0.42, 0.28, 0.16), 28, rng),
    }
    sn = periodic_noise(ch, cw, rng, 1.0)
    tiles["silver"] = np.clip((0.80 + 0.08 * sn)[:, :, None] * np.array([0.93, 0.96, 1.0]), 0, 1)
    tiles["iron"] = np.clip((0.20 + 0.06 * sn)[:, :, None] * np.array([1.0, 0.98, 0.96]), 0, 1)
    for name, tile in tiles.items():
        c = CELLS[name]
        col, row = c % 2, c // 2
        x0, y0 = col * cw, row * (TEX // 3)
        hh = min(ch, TEX - y0)
        img[y0:y0 + hh, x0:x0 + cw] = tile[:hh]
    return img


# ---- export ----------------------------------------------------------------------------------------------------------
def write(name, solids, out):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bm = bmesh.new()
    uvl = bm.loops.layers.uv.new("UVMap")
    for pts, cell, box in solids.faces:
        verts = [bm.verts.new(p) for p in pts]
        try:
            f = bm.faces.new(verts)
        except ValueError:
            continue
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
    bm.normal_update()
    # outward: flip every solid piece whose signed volume is negative is not tracked per piece, so fix by face centre rule below
    bm.faces.ensure_lookup_table()
    return bm, uvl


def build_object(name, solids):
    """One mesh object holding every solid; each solid is wound outward by its own signed volume."""
    verts, faces, cells, boxes = [], [], [], []
    start = 0
    groups = []
    # group faces by their solid: consecutive faces sharing the same box object
    cur, curbox = [], None
    for f in solids.faces:
        if curbox is None or f[2] is not curbox:
            if cur:
                groups.append(cur)
            cur, curbox = [], f[2]
        cur.append(f)
    groups.append(cur)
    out_faces = []
    for g in groups:
        vol = 0.0
        for pts, _, _ in g:
            p0 = np.array(pts[0])
            for i in range(1, len(pts) - 1):
                vol += np.dot(p0, np.cross(np.array(pts[i]), np.array(pts[i + 1]))) / 6
        flip = vol < 0
        for pts, cell, box in g:
            out_faces.append((list(reversed(pts)) if flip else pts, cell, box))
    mesh = bpy.data.meshes.new(name)
    bm = bmesh.new()
    uvl = bm.loops.layers.uv.new("UVMap")
    for pts, cell, box in out_faces:
        vs = [bm.verts.new(p) for p in pts]
        f = bm.faces.new(vs)
        n = np.array(f.normal)
        for lo, v in zip(f.loops, pts):
            lo[uvl].uv = uv_for(v, n, cell, box)
    bm.normal_update()
    bmesh.ops.triangulate(bm, faces=bm.faces[:], quad_method="BEAUTY", ngon_method="EAR_CLIP")
    bm.to_mesh(mesh)
    bm.free()
    ob = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(ob)
    return ob


def finish(name, solids, out):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    ob = build_object(name, solids)
    bpy.context.view_layer.objects.active = ob
    ob.select_set(True)
    bev = ob.modifiers.new("chamfer", "BEVEL")
    bev.width = CHAMFER
    bev.segments = 1
    bev.limit_method = "ANGLE"
    bev.angle_limit = math.radians(35)
    bpy.ops.object.modifier_apply(modifier="chamfer")
    me = ob.data
    for p in me.polygons:
        p.use_smooth = False
    img = bpy.data.images.new(name + "_tex", TEX, TEX)
    px = np.ones((TEX, TEX, 4), np.float32)
    px[:, :, :3] = atlas()[::-1] if False else atlas()
    img.pixels.foreach_set(px.ravel())
    img.filepath_raw = str(out / (name + ".jpg"))
    img.file_format = "JPEG"
    img.save()
    mat = bpy.data.materials.new("havens_marble")
    mat.use_nodes = True
    nt = mat.node_tree
    bsdf = nt.nodes["Principled BSDF"]
    tex = nt.nodes.new("ShaderNodeTexImage")
    tex.image = img
    nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
    bsdf.inputs["Roughness"].default_value = 0.55
    me.materials.append(mat)
    ob.location = (0, 0, 0)
    bpy.ops.export_scene.gltf(filepath=str(out / (name + ".glb")), export_format="GLB", use_selection=True, export_yup=False,
                              export_image_format="JPEG", export_apply=True, export_materials="EXPORT")
    tris = sum(len(p.vertices) - 2 for p in me.polygons)
    print("havens_wall_parts: %s %d triangles" % (name, tris))
    return tris


# ---- the wave ---------------------------------------------------------------------------------------------------------
def wave_y(x, x0=0.0):
    """Height of the breastwork's top at x: a crest at x0 and every PERIOD from it."""
    return TROUGH + (CREST - TROUGH) * 0.5 * (1 + math.cos(2 * math.pi * (x - x0) / PERIOD))


def breastwork(s, xa, xb, x0, steps_per_period=8, pad=0.0):
    n = max(2, int(round((xb - xa) / PERIOD * steps_per_period)))
    secs = []
    for i in range(n + 1):
        x = xa + (xb - xa) * i / n
        top = wave_y(x, x0)
        # the section loop in (x, y, z): the cross-section of the breastwork, a slender rounded-top block
        z0, z1 = BREAST
        zc = (z0 + z1) / 2
        secs.append([(x, WALK - 0.02, z0), (x, WALK - 0.02, z1), (x, top - 0.04, z1), (x, top, zc), (x, top - 0.04, z0)])
    # sections are ordered along x; wind so the loop is counter-clockwise seen from +x
    s.sections(secs, CELLS["marble"])


def wall_body(s, xa, xb, walk=WALK):
    """The wall's body between xa and xb: a plain white mass, a corbel under the walk, the low inner curb."""
    prof = [(-0.70, 0), (0.70, 0), (0.70, 4.85), (0.74, 5.05), (0.74, walk - 0.1), (0.70, walk - 0.1), (0.70, walk),
            (-0.55, walk), (-0.55, CURB), (-0.70, CURB)]
    s.prism(prof, xa, xb, CELLS["marble"], axis="x")


def string_course(s, xa, xb):
    s.box(xa, xb, 3.0, 3.07, -0.74, 0.74, CELLS["marble"])


def pilasters(s, xs):
    for x in xs:
        s.box(x - 0.16, x + 0.16, 0.0, 4.85, 0.70, 0.74, CELLS["marble"])


# ---- the parts ---------------------------------------------------------------------------------------------------------
def part_wall(out):
    s = Solids()
    wall_body(s, -LONG / 2, LONG / 2)
    breastwork(s, -LONG / 2, LONG / 2, 0.0)
    string_course(s, -LONG / 2, LONG / 2)
    pilasters(s, [-1.0, 1.0])
    return finish("wall", s, out)


def part_end(out):
    """Where the wall stops at the shore: a stub with a slender pier and a pyramid cap, its open end joins a run."""
    s = Solids()
    wall_body(s, -1.0, 0.45)
    breastwork(s, -1.0, 0.45, -1.0)
    string_course(s, -1.0, 0.45)
    pier = [(-0.85, 0), (0.85, 0), (0.80, 6.1), (-0.80, 6.1)]
    s.prism(pier, 0.20, 1.0, CELLS["marble"], axis="x")
    s.box(0.20, 1.0, 5.25, 5.35, -0.90, 0.90, CELLS["marble"])
    # a low pyramid cap
    cap = [[(0.20, 6.1, -0.80), (1.0, 6.1, -0.80), (1.0, 6.1, 0.80), (0.20, 6.1, 0.80)]]
    apex = (0.6, 6.8, 0.0)
    box = (np.array([0.2, 6.1, -0.8]), np.array([1.0, 6.8, 0.8]))
    faces = [list(reversed(cap[0]))]
    c = cap[0]
    for i in range(4):
        faces.append([c[i], c[(i + 1) % 4], apex])
    s.poly(faces, CELLS["marble"], box)
    return finish("end", s, out)


def part_tower(out):
    """A slender round tower, 3.9 across and 9.0 tall: a gently tapered shaft, a corbel flare, a wave-topped parapet round the deck."""
    s = Solids()
    n = 20

    def shaft(y):
        return 1.85 - 0.30 * y / 7.3
    s.loft([(shaft(0.0), 0.0), (shaft(3.0), 3.0), (shaft(6.4), 6.4), (shaft(7.3), 7.3)], n, CELLS["marble"])
    s.loft([(shaft(7.3), 7.30), (1.72, 7.62), (1.95, 8.05)], n, CELLS["marble"])

    def w(th):
        return 0.5 * (1 + math.cos(th * 6))
    s.torus([(1.55, 8.0), (1.95, 8.0), (1.95, 8.72), (1.75, 8.72, 0.28), (1.55, 8.72)], 48, CELLS["marble"], wave=w)
    for y in (2.4, 5.0):
        s.loft([(shaft(y) + 0.03, y), (shaft(y) + 0.03, y + 0.07)], n, CELLS["marble"])
    return finish("tower", s, out)


def arch_points(sign=1, steps=8):
    """The opening's pointed top, from the spring on the left (sign -1) to the apex (x = 0) and down to the right."""
    pts = []
    for i in range(steps + 1):
        t = math.radians(60) * i / steps       # arc centred on the other spring
        pts.append((-OPEN_W / 2 + OPEN_W * math.cos(t) - 0.0, SPRING + OPEN_W * math.sin(t)))
    right = pts                                # x from +? computed below
    right = [(x - 0.0, y) for x, y in pts]
    return right


def part_gate(out, name):
    s = Solids()
    hw = OPEN_W / 2
    # the piers either side of the opening, full wall profile
    wall_body(s, -LONG / 2, -hw)
    wall_body(s, hw, LONG / 2)
    # the lintel above the pointed arch, flat to the walk; apex at OPEN_H
    left = [(-hw + OPEN_W - OPEN_W * math.cos(math.radians(60) * i / 10) , SPRING + OPEN_W * math.sin(math.radians(60) * i / 10)) for i in range(11)]
    # left arc (centre at +hw): x = hw - W cos t -> from -hw (t=0) to 0 (t=60deg)
    left = [(hw - OPEN_W * math.cos(math.radians(60) * i / 10), SPRING + OPEN_W * math.sin(math.radians(60) * i / 10)) for i in range(11)]
    right = [(-x, y) for x, y in reversed(left)][1:]
    arch = left + right    # spring left ... apex ... spring right
    top = WALK
    outline = arch + [(hw, top), (-hw, top)]
    # as a prism along z: the outline in (x, y), thickness 1.25 (the walk keeps its curb)
    s.prism(outline, -0.70, 0.70, CELLS["marble"], axis="z")
    breastwork(s, -LONG / 2, LONG / 2, 0.0)
    # inner curb across the lintel
    s.box(-hw, hw, WALK, CURB, -0.70, -0.55, CELLS["marble"])
    # a moulding ring round the arch, on the outer face
    ring = []
    for i, (x, y) in enumerate(arch):
        pass
    s.box(-LONG / 2, -hw, 3.0, 3.07, -0.74, 0.74, CELLS["marble"])
    s.box(hw, LONG / 2, 3.0, 3.07, -0.74, 0.74, CELLS["marble"])
    return finish("gate-" + name, s, out)


def leaf_outline():
    """The right leaf: x 0..OPEN_W/2 (hinge on +x), straight to the spring, then the arc up to the apex at x = 0."""
    hw = OPEN_W / 2
    arc = [(-hw + OPEN_W * math.cos(math.radians(60) * (1 - i / 8)), SPRING + OPEN_W * math.sin(math.radians(60) * (1 - i / 8))) for i in range(9)]
    # arc from the apex (x = 0) to the spring (x = hw)
    arc = [(-hw + OPEN_W * math.cos(math.radians(60) * (1 - i / 8)), SPRING + OPEN_W * math.sin(math.radians(60) * (1 - i / 8))) for i in range(9)]
    arc = list(reversed(arc))   # from the spring (x = hw) up to the apex (x = 0)
    return [(0.0, 0.0), (hw, 0.0)] + arc + []


def part_leaf(out, name):
    g = GATES[name]
    s = Solids()
    hw = OPEN_W / 2
    outline = [(0.0, 0.0), (hw - 0.02, 0.0)]
    for i in range(9):
        t = math.radians(60) * i / 8
        outline.append((-hw + OPEN_W * math.cos(t), SPRING + OPEN_W * math.sin(t)))
    outline[-1] = (0.0, OPEN_H)
    outline = [(x if x > 0.001 else 0.0, y) for x, y in outline]
    # outline runs ccw seen from +z: bottom left, bottom right, up the hinge edge, over the arc to the apex, down the meeting edge
    s.prism(outline, -LEAF_D / 2, LEAF_D / 2, CELLS[g["face"]], axis="z")
    metal = CELLS[g["metal"]]
    # strips: horizontal bands (iron bands, or silver sheathing rails) inside the leaf, proud by 1.5 cm both faces
    ys = [0.35, 1.35, 2.35] if name == "forlond" else [0.25, 1.0, 1.75, 2.5]
    for y in ys:
        s.box(0.04, hw - 0.04, y, y + (0.16 if name == "forlond" else 0.10), -LEAF_D / 2 - 0.018, LEAF_D / 2 + 0.018, metal)
    # a vertical sheathing strip along the meeting edge and the hinge edge, below the spring
    s.box(0.0, 0.08, 0.0, SPRING + 0.9, -LEAF_D / 2 - 0.018, LEAF_D / 2 + 0.018, metal)
    s.box(hw - 0.10, hw - 0.02, 0.0, SPRING, -LEAF_D / 2 - 0.018, LEAF_D / 2 + 0.018, metal)
    if name == "harlond":
        for x in (0.45, 0.85):
            s.box(x, x + 0.05, 0.1, SPRING + 0.3, -LEAF_D / 2 - 0.012, LEAF_D / 2 + 0.012, metal)
    else:
        for y in ys:
            for x in (0.25, 0.7, 1.15):
                s.box(x, x + 0.07, y + 0.045, y + 0.115, -LEAF_D / 2 - 0.03, LEAF_D / 2 + 0.03, metal)
    return finish("leaf-" + name, s, out)


PARTS = {
    "wall": part_wall, "end": part_end, "tower": part_tower,
    "gate-harlond": lambda o: part_gate(o, "harlond"), "gate-forlond": lambda o: part_gate(o, "forlond"),
    "leaf-harlond": lambda o: part_leaf(o, "harlond"), "leaf-forlond": lambda o: part_leaf(o, "forlond"),
}


def facts():
    hw = OPEN_W / 2
    return {
        "walk": WALK, "curb": CURB, "crest": CREST, "trough": TROUGH, "period": PERIOD,
        "wall": {"file": "wall", "made": [LONG, TALL, 1.48], "hold": [], "joins": "x", "overlap": 1.0, "origin": "bottom centre"},
        "end": {"file": "end", "joins_at": "-x", "origin": "bottom centre"},
        "tower": {"file": "tower", "made": [3.9, TOWER_H, 3.9], "origin": "bottom centre, on the axis", "tall": TOWER_H},
        "gates": {n: {"frame": "gate-" + n, "leaf": "leaf-" + n, "wording": g["leaf"],
                      "opening": {"width": OPEN_W, "height": OPEN_H, "shape": "arch", "depth": THICK, "spring": SPRING},
                      "leaf_size": [hw, OPEN_H, LEAF_D], "pair": True,
                      "hinge": "+x edge of the right leaf as modelled (leaf spans x 0..%.1f); the left leaf is the mirror, hinge on -x" % hw,
                      "hung": True, "sill": 0.0} for n, g in GATES.items()},
    }


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    out = Path(argv[argv.index("--out") + 1]) if "--out" in argv else Path("assets/house_parts/havens")
    only = argv[argv.index("--part") + 1] if "--part" in argv else None
    out.mkdir(parents=True, exist_ok=True)
    tri = {}
    for k, fn in PARTS.items():
        if only and k != only:
            continue
        tri[k] = fn(out)
    for j in out.glob("*.jpg"):
        j.unlink()
    if not only:
        data = facts()
        data["by"] = "tools/blender/havens_wall_parts.py (FIX.545): the walk, the sockets, the gate openings and hinge sides of the Havens' white wall parts"
        data["triangles"] = tri
        Path(argv[argv.index("--data") + 1] if "--data" in argv else "data/havens_wall_parts.json").write_text(json.dumps(data, indent=1, sort_keys=True) + "\n")
    print("havens_wall_parts: done", json.dumps(tri))


if __name__ == "__main__":
    main()
