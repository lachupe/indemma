from pathlib import Path

from tools.blender import glb_share_picture
from tools.house_lab.ring_parts import BASE, Part

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "assets/house_parts/havens_harbour"
STONE = (0.78, 0.79, 0.76)


def apertured(name, width, height, depth, width_open, low, high):
    made = Part(name)
    xs = [-width / 2, -width_open / 2, width_open / 2, width / 2]
    ys = [0, low, high, height]
    z = depth / 2
    for i in range(3):
        for j in range(3):
            if (i, j) == (1, 1):
                continue
            a, b = xs[i:i + 2]
            c, d = ys[j:j + 2]
            faces = [(((a,c,-z),(a,d,-z),(b,d,-z),(b,c,-z)), (0,0,-1)),
                     (((a,c,z),(b,c,z),(b,d,z),(a,d,z)), (0,0,1))]
            if i == 0 or (i - 1, j) == (1, 1):
                faces.append((((a,c,z),(a,d,z),(a,d,-z),(a,c,-z)), (-1,0,0)))
            if i == 2 or (i + 1, j) == (1, 1):
                faces.append((((b,c,-z),(b,d,-z),(b,d,z),(b,c,z)), (1,0,0)))
            if j == 0 or (i, j - 1) == (1, 1):
                faces.append((((a,c,-z),(b,c,-z),(b,c,z),(a,c,z)), (0,-1,0)))
            if j == 2 or (i, j + 1) == (1, 1):
                faces.append((((a,d,z),(b,d,z),(b,d,-z),(a,d,-z)), (0,1,0)))
            for corners, normal in faces:
                made.turned([made.vertex(v, normal, STONE, BASE, 0) for v in corners], normal)
    return made


def guard_bay(width):
    return apertured("guard-bay", width, 4.15, .6, .32, 1.05, 2.85)


def lantern_bay(width):
    return apertured("lantern-bay", width, 4.15, .6, width - .65, .95, 3.78)


def barricade():
    return apertured("archer-barricade", 2.0, 1.0, .42, .30, .40, .85)


def write(path, part):
    rows, faces = part.arrays()
    if path.stem in ("bay-guard-slit", "bay-lantern"):
        rows[:, 2] -= .30
    blob = bytearray()
    accessors, views = [], []
    arrays = [(rows[:, :3].astype("<f4"), "VEC3", 5126), (rows[:, 3:6].astype("<f4"), "VEC3", 5126),
              (rows[:, 6:10].astype("<f4"), "VEC4", 5126), (faces.reshape(-1).astype("<u4"), "SCALAR", 5125)]
    for values, shape, kind in arrays:
        raw = values.tobytes()
        views.append({"buffer": 0, "byteOffset": len(blob), "byteLength": len(raw)})
        accessor = {"bufferView": len(views) - 1, "componentType": kind, "type": shape, "count": len(values)}
        if not accessors:
            accessor.update(min=values.min(axis=0).tolist(), max=values.max(axis=0).tolist())
        accessors.append(accessor)
        blob.extend(raw)
    doc = {"asset": {"version": "2.0", "generator": "indemma-havens-lookouts"}, "scene": 0,
           "scenes": [{"nodes": [0]}], "nodes": [{"mesh": 0, "name": path.stem}],
           "meshes": [{"primitives": [{"attributes": {"POSITION": 0, "NORMAL": 1, "COLOR_0": 2},
                                       "indices": 3, "material": 0}]}],
           "materials": [{"name": "Pale dressed Havens stone", "pbrMetallicRoughness": {"baseColorFactor": [1, 1, 1, 1], "metallicFactor": 0, "roughnessFactor": .96}}],
           "accessors": accessors, "bufferViews": views, "buffers": [{"byteLength": len(blob)}]}
    path.write_bytes(glb_share_picture.write(doc, bytes(blob)))


def glass_roof(plan):
    x, z = [v * 8 for v in plan["size"]]
    top = plan["wall_top"]
    rows = []
    beam = .14
    nx, nz = round(x), round(z)
    dx, dz = x * 2 / nx, z * 2 / nz

    def box(key, part, material, at, size, colour=""):
        rows.append({"key": key, "part": part, "shape": "box", "role": "cutaway", "layer": "roof",
                     "material": material, "origin": [round(v, 4) for v in at], "size": [round(v, 4) for v in size],
                     "yaw": 0.0, "pitch": 0.0, **({"colour": colour} if colour else {})})

    for i in range(nx + 1):
        box(f"glass/mullion-x-{i}", "glass_frame", "carved_wood", (-x + i * dx, top + .1, 0), (beam, .22, z * 2 + beam), "d8d0b9")
    for i in range(nx):
        a = -x + (i + .5) * dx
        for j in range(nz + 1):
            box(f"glass/mullion-z-{i}-{j}", "glass_frame", "carved_wood", (a, top + .1, -z + j * dz), (dx - beam, .22, beam), "d8d0b9")
        for j in range(nz):
            box(f"glass/pane-{i}-{j}", "roof_plane", "clear_glass", (a, top + .12, -z + (j + .5) * dz), (dx - beam, .035, dz - beam))
    return {**plan, "clear_ceiling": True, "placements": rows}


def main():
    for name, part in (("bay-guard-slit", guard_bay(4)), ("bay-lantern", lantern_bay(4)),
                       ("archer-barricade", barricade())):
        write(OUT / (name + ".glb"), part)


if __name__ == "__main__":
    main()
