import argparse
import math
import os
import shutil
import sys
import tempfile

import bmesh
import bpy
import numpy as np

STOREY = 4.6
TILE = 8.0
PALE = np.array((0.84, 0.79, 0.67))
SILVER_GREY = np.array((0.66, 0.66, 0.62))
SILVER = (0.86, 0.88, 0.92)
LAMP_GLASS = (1.0, 0.86, 0.55)
CHAMFER = 0.012


def clouds(wide, high, spans, seed):
    rng = np.random.default_rng(seed)
    y, x = np.mgrid[0:high, 0:wide]
    out = np.zeros((high, wide))
    for waves, share in spans:
        for _ in range(7):
            across, up = rng.integers(0, waves + 1), rng.uniform(-waves, waves)
            out += share * np.cos(math.tau * across * x / wide + rng.uniform(0, math.tau)) * np.cos(math.tau * up * y / high + rng.uniform(0, math.tau))
    return out / 7


def wood_sheet(side=2048, seed=751):
    rng = np.random.default_rng(seed)
    metres = TILE / side
    y, x = np.mgrid[0:side, 0:side]
    px, py = x * metres, y * metres
    plank = 0.22
    row = np.floor(py / plank).astype(int)
    stagger = rng.uniform(0.0, TILE, size=int(TILE / plank) + 2)
    length = 2.4
    piece = np.floor((px + stagger[row % len(stagger)]) / length).astype(int)
    key = (row * 131 + piece * 17) % 997
    tone = np.array([rng.uniform(-1, 1) for _ in range(997)])[key]
    grain = np.zeros((side, side))
    for _ in range(26):
        waves = rng.uniform(6, 60)
        sway = 0.01 * np.sin(math.tau * (rng.integers(1, 4) * px / TILE + rng.uniform()))
        grain += np.sin(math.tau * (waves * (py + sway) / plank + rng.uniform()) / 7.0)
    grain /= 26
    weather = clouds(side, side, ((3, 1.0), (9, 0.7), (30, 0.4)), seed)
    silver = np.clip(0.5 + 1.6 * weather, 0.0, 1.0)[..., None]
    base = PALE * (1.0 + 0.05 * tone[..., None] + 0.04 * grain[..., None])
    sheet = base * (1.0 - 0.45 * silver) + SILVER_GREY * 0.45 * silver
    seam_across = np.abs(((py / plank) % 1.0) - 0.0)
    seam = np.minimum(seam_across, 1.0 - seam_across) * plank
    butt = np.abs(((px + stagger[row % len(stagger)]) % length))
    butt = np.minimum(butt, length - butt)
    dark = np.exp(-(seam / 0.004) ** 2) * 0.55 + np.exp(-(butt / 0.004) ** 2) * 0.4
    sheet = sheet * (1.0 - 0.6 * np.clip(dark, 0, 1)[..., None])
    return np.clip(sheet, 0.0, 1.0)


class Part:
    def __init__(self, name):
        self.name = name
        self.bm = bmesh.new()
        self.layer = self.bm.loops.layers.uv.new("UVMap")
        self.cut = []

    def box(self, low, high, silver=False, grain=0):
        made = bmesh.ops.create_cube(self.bm, size=1.0)
        verts = made["verts"]
        for v in verts:
            gx = low[0] if v.co.x < 0 else high[0]
            gy = low[1] if v.co.y < 0 else high[1]
            gz = low[2] if v.co.z < 0 else high[2]
            v.co = (gx, -gz, gy)
        faces = {f for v in verts for f in v.link_faces}
        for f in faces:
            f.material_index = 1 if silver else 0
        edges = {e for v in verts for e in v.link_edges if e.verts[0] in verts and e.verts[1] in verts}
        if not silver:
            bmesh.ops.bevel(self.bm, geom=list(edges), offset=min(CHAMFER, 0.4 * min(high[i] - low[i] for i in range(3))), segments=1, affect="EDGES")
        self.grain_faces = getattr(self, "grain_faces", [])
        for f in faces:
            self.grain_faces.append((f, grain))

    def prism(self, ring, along, silver=False, grain=0):
        faces_made = []
        verts_a = [self.bm.verts.new((x, -z, y)) for (x, y, z) in ring]
        verts_b = [self.bm.verts.new((x + along[0], -(z + along[2]), y + along[1])) for (x, y, z) in ring]
        n = len(ring)
        for i in range(n):
            j = (i + 1) % n
            faces_made.append(self.bm.faces.new((verts_a[i], verts_a[j], verts_b[j], verts_b[i])))
        faces_made.append(self.bm.faces.new(verts_a[::-1]))
        faces_made.append(self.bm.faces.new(verts_b))
        for f in faces_made:
            f.material_index = 1 if silver else 0
            self.grain_faces = getattr(self, "grain_faces", [])
            self.grain_faces.append((f, grain))

    def finish(self):
        bmesh.ops.recalc_face_normals(self.bm, faces=self.bm.faces[:])
        for f in self.bm.faces:
            if f.material_index == 1:
                for loop in f.loops:
                    loop[self.layer].uv = (0.5, 0.5)
                continue
            n = f.normal
            axis = int(np.argmax(np.abs((n.x, n.y, n.z))))
            for loop in f.loops:
                x, gy, bz = loop.vert.co.x, loop.vert.co.z, loop.vert.co.y
                gz = -bz
                if axis == 2:
                    u, v = x, gz
                elif axis == 0:
                    u, v = gz, gy
                else:
                    u, v = x, gy
                loop[self.layer].uv = (u / TILE, v / TILE)
        mesh = bpy.data.meshes.new(self.name)
        self.bm.to_mesh(mesh)
        self.bm.free()
        return mesh


def materials(image):
    wood = bpy.data.materials.new("wood")
    wood.use_nodes = True
    shader = wood.node_tree.nodes["Principled BSDF"]
    shader.inputs["Roughness"].default_value, shader.inputs["Metallic"].default_value = 0.72, 0.0
    look = wood.node_tree.nodes.new("ShaderNodeTexImage")
    look.image = image
    wood.node_tree.links.new(look.outputs["Color"], shader.inputs["Base Color"])
    silver = bpy.data.materials.new("silver")
    silver.use_nodes = True
    shader = silver.node_tree.nodes["Principled BSDF"]
    shader.inputs["Base Color"].default_value = (*SILVER, 1.0)
    shader.inputs["Metallic"].default_value, shader.inputs["Roughness"].default_value = 0.92, 0.28
    return wood, silver


def deck(part, side=15.9):
    h = side / 2
    top = 0.14
    part.box((-h, 0.0, -h), (h, top, h), grain=0)
    part.box((-h - 0.05, 0.0, -h - 0.05), (h + 0.05, top - 0.02, h + 0.05), grain=0)
    border = 0.34
    part.box((-h, top, -h), (h, top + 0.014, -h + border), grain=0)
    part.box((-h, top, h - border), (h, top + 0.014, h), grain=0)
    part.box((-h, top, -h + border), (-h + border, top + 0.014, h - border), grain=0)
    part.box((h - border, top, -h + border), (h, top + 0.014, h - border), grain=0)
    inset = border + 0.1
    line = 0.018
    for (x0, z0, x1, z1) in ((-h + inset, -h + inset, h - inset, -h + inset + line), (-h + inset, h - inset - line, h - inset, h - inset),
                              (-h + inset, -h + inset, -h + inset + line, h - inset), (h - inset - line, -h + inset, h - inset, h - inset)):
        part.box((x0, top + 0.014, z0), (x1, top + 0.019, z1), silver=True)
    part.box((-h - 0.052, 0.045, -h - 0.052), (h + 0.052, 0.062, h + 0.052), silver=True)


def rail(part, length=15.9, post_gap=1.99, height=1.0):
    half = length / 2
    count = round(length / post_gap)
    step = length / count
    for i in range(count + 1):
        x = -half + i * step
        part.box((x - 0.06, 0.0, -0.06), (x + 0.06, height - 0.06, 0.06))
        part.prism([(x - 0.06, height - 0.06, -0.06), (x + 0.06, height - 0.06, -0.06), (x + 0.06, height - 0.06, 0.06), (x - 0.06, height - 0.06, 0.06)],
                   (0.0, 0.0, 0.0))
        part.box((x - 0.07, height - 0.06, -0.07), (x + 0.07, height - 0.035, 0.07), silver=True)
        part.box((x - 0.045, height - 0.035, -0.045), (x + 0.045, height + 0.02, 0.045))
        part.box((x - 0.07, 0.30, -0.07), (x + 0.07, 0.322, 0.07), silver=True)
    part.box((-half, height - 0.1, -0.055), (half, height - 0.035, 0.055), grain=1)
    part.box((-half, height - 0.0998, -0.0085), (half, height - 0.0988, 0.0085), silver=True)
    part.box((-half + 0.0, height - 0.034, -0.0085), (half, height - 0.026, 0.0085), silver=True)
    part.box((-half, 0.52, -0.03), (half, 0.57, 0.03), grain=1)
    pitch = 0.46
    balusters = int(length / pitch)
    gap = length / balusters
    for i in range(balusters):
        x = -half + gap * (i + 0.5)
        if min(abs(x - (-half + k * step)) for k in range(count + 1)) < 0.12:
            continue
        part.box((x - 0.016, 0.1, -0.016), (x + 0.016, height - 0.1, 0.016))
    part.box((-half, 0.08, -0.03), (half, 0.12, 0.03), grain=1)


def stair(part, width=1.4, rise=0.2, run=0.31):
    steps = round(STOREY / rise)
    rise = STOREY / steps
    for i in range(steps):
        y0 = rise * (i + 1) - 0.05
        part.box((i * run - 0.03, y0, -width / 2), ((i + 1) * run + 0.03, y0 + 0.05, width / 2), grain=0)
    total = steps * run
    for side in (-1, 1):
        z = side * (width / 2 + 0.04)
        ring = [(0.0, 0.0, z - 0.035), (0.0, 0.34, z - 0.035), (0.0, 0.34, z + 0.035), (0.0, 0.0, z + 0.035)]
        part.prism(ring, (total, STOREY, 0.0), grain=0)
        top = [(0.0, 0.92 + 0.0, z - 0.03), (0.0, 1.0, z - 0.03), (0.0, 1.0, z + 0.03), (0.0, 0.92, z + 0.03)]
        part.prism(top, (total, STOREY, 0.0), grain=0)
        inlay = [(0.0, 1.0, z - 0.008), (0.0, 1.004, z - 0.008), (0.0, 1.004, z + 0.008), (0.0, 1.0, z + 0.008)]
        part.prism(inlay, (total, STOREY, 0.0), silver=True)
        mid = [(0.0, 0.5, z - 0.02), (0.0, 0.55, z - 0.02), (0.0, 0.55, z + 0.02), (0.0, 0.5, z + 0.02)]
        part.prism(mid, (total, STOREY, 0.0), grain=0)
        for i in range(0, steps + 1, 4):
            x = i * run
            y = rise * i
            part.box((x - 0.045, y, z - 0.045), (x + 0.045, y + 1.0, z + 0.045))
            part.box((x - 0.055, y + 0.955, z - 0.055), (x + 0.055, y + 0.99, z + 0.055), silver=True)
        for i in range(steps):
            x = (i + 0.5) * run
            y = rise * (i + 1)
            part.box((x - 0.014, y, z - 0.014), (x + 0.014, y + 0.92, z + 0.014))


def lamp(part):
    part.box((-0.012, 0.0, -0.012), (0.012, 0.5, 0.012), silver=True)
    part.box((-0.07, 0.5, -0.07), (0.07, 0.54, 0.07), silver=True)
    for dx, dz in ((-0.06, -0.06), (0.06, -0.06), (0.06, 0.06), (-0.06, 0.06)):
        part.box((dx - 0.008, 0.54, dz - 0.008), (dx + 0.008, 0.84, dz + 0.008), silver=True)
    part.box((-0.065, 0.54, -0.065), (0.065, 0.84, 0.065), grain=2)
    part.box((-0.09, 0.84, -0.09), (0.09, 0.86, 0.09), silver=True)
    part.box((-0.03, 0.86, -0.03), (0.03, 0.92, 0.03), silver=True)


PARTS = {"flet-deck": deck, "flet-rail": rail, "flet-stair": stair, "flet-lamp": lamp}


def write(name, folder, out, image):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    wood_image = bpy.data.images.load(image)
    wood, silver = materials(wood_image)
    part = Part(name)
    PARTS[name](part)
    glass = None
    if name == "flet-lamp":
        glass = bpy.data.materials.new("glass")
        glass.use_nodes = True
        shader = glass.node_tree.nodes["Principled BSDF"]
        shader.inputs["Base Color"].default_value = (*LAMP_GLASS, 1.0)
        shader.inputs["Emission Color"].default_value = (*LAMP_GLASS, 1.0)
        shader.inputs["Emission Strength"].default_value = 3.0
        shader.inputs["Roughness"].default_value = 0.4
    mesh = part.finish()
    mesh.materials.append(glass if glass is not None else wood)
    mesh.materials.append(silver)
    thing = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(thing)
    bpy.context.view_layer.objects.active = thing
    thing.select_set(True)
    bpy.ops.object.shade_smooth_by_angle(angle=math.radians(35.0))
    weighted = thing.modifiers.new("weighted", "WEIGHTED_NORMAL")
    weighted.keep_sharp, weighted.weight = True, 100
    thing.modifiers.new("triangles", "TRIANGULATE").keep_custom_normals = True
    bpy.ops.export_scene.gltf(filepath=os.path.join(out, name + ".glb"), export_format="GLB", export_apply=True, export_yup=True,
                              export_image_format="JPEG", export_image_quality=90, export_animations=False)
    return sum(len(p.vertices) - 2 for p in mesh.polygons)


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(description="Models the flet parts of Caras Galadhon and writes one GLB each")
    parser.add_argument("--out", required=True)
    parser.add_argument("--part", action="append", choices=sorted(PARTS))
    args = parser.parse_args(argv)
    os.makedirs(args.out, exist_ok=True)
    with tempfile.TemporaryDirectory() as folder:
        sheet = wood_sheet()
        image = bpy.data.images.new("wood_sheet", sheet.shape[1], sheet.shape[0])
        image.pixels.foreach_set(np.concatenate([sheet[::-1], np.ones(sheet.shape[:2] + (1,))], 2).astype(np.float32).ravel())
        path = os.path.join(folder, "wood.png")
        image.filepath_raw, image.file_format = path, "PNG"
        image.save()
        for name in args.part or list(PARTS):
            tris = write(name, folder, args.out, path)
            print("lorien_parts: %s %d triangles" % (name, tris))


if __name__ == "__main__":
    main()
