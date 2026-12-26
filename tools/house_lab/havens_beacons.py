from __future__ import annotations

import argparse
import itertools
import math
from pathlib import Path

import numpy as np

from tools.blender import glb_share_picture
from tools.house_lab.ring_parts import BASE, Part, unit

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "assets/house_parts/havens_harbour"
BRONZE = (0.46, 0.26, 0.115)
GOLD = (0.73, 0.49, 0.21)
MARBLE = (0.91, 0.89, 0.83)
CRYSTAL = (0.82, 0.93, 1.0)
CENTERS = {"harlond": 2.08, "forlond": 2.04}
RADII = {"harlond": .62, "forlond": .54}
MATERIALS = {
    "bronze": {"name": "Havens Bronze", "pbrMetallicRoughness": {"baseColorFactor": [1.0, 1.0, 1.0, 1.0], "metallicFactor": .72, "roughnessFactor": .34}},
    "marble": {"name": "Havens Pale Marble", "pbrMetallicRoughness": {"baseColorFactor": [1.0, 1.0, 1.0, 1.0], "metallicFactor": 0.0, "roughnessFactor": .47}},
    "crystal": {"name": "Havens Radiant Crystal", "pbrMetallicRoughness": {"baseColorFactor": [1.0, 1.0, 1.0, 1.0], "metallicFactor": .05, "roughnessFactor": .20},
                "emissiveFactor": [.62, .83, 1.0], "extensions": {"KHR_materials_emissive_strength": {"emissiveStrength": 2.0}}},
}


def profile(part: Part, rings, tone, sides: int = 32, tones=None) -> None:
    part.round([((0.0, y, 0.0), radius, [1.0] * sides) for y, radius in rings],
               tone, BASE, 0.0, sides, tones=tones, capped=True)


def bronze_arms(sides: int, far: bool = False) -> Part:
    part = Part("bronze-stand")
    base = [(0.0, .78), (.085, .78), (.125, .72), (.17, .72), (.21, .45)]
    tones = [BRONZE, BRONZE, GOLD, GOLD, BRONZE]
    kept = (0, 1, 4) if far else range(5)
    profile(part, [base[i] for i in kept], BRONZE, sides, tones=[tones[i] for i in kept])
    for angle in (0.0, math.pi / 2, math.pi, 3 * math.pi / 2):
        direction = np.array([math.cos(angle), 0.0, math.sin(angle)])
        across = np.array([-math.sin(angle), 0.0, math.cos(angle)])
        curve = ((.44, .17, .105), (.53, .42, .084), (.72, .79, .066), (.84, 1.22, .052),
                 (.84, 1.55, .058), (.74, 1.84, .075), (.59, 2.06, .066))
        shades = [BRONZE, BRONZE, GOLD, GOLD, GOLD, BRONZE, GOLD]
        ring_sides = 4 if far else max(6, sides // 3)
        if far:
            curve, shades = curve[::2], shades[::2]
        rings = [(direction * distance + np.array([0.0, y, 0.0]), width, [1.0] * ring_sides)
                 for distance, y, width in curve]
        part.round(rings, GOLD, BASE, 0.0, ring_sides, east=across, capped=True,
                   tones=shades)
    return part


def marble_pedestal(sides: int, far: bool = False) -> Part:
    part = Part("marble-pedestal")
    contour = [(0.0, .78), (.10, .78), (.13, .72), (.23, .72), (.30, .60), (.34, .55), (.40, .49),
               (.46, .42), (1.20, .42), (1.26, .48), (1.33, .54), (1.40, .63), (1.48, .63), (1.53, .52)]
    tones = [tuple(c * (0.89 + .08 * (i % 3 == 0)) for c in MARBLE) for i in range(len(contour))]
    kept = (0, 1, 4, 7, 8, 11, 12, 13) if far else range(len(contour))
    profile(part, [contour[i] for i in kept], MARBLE, sides, tones=[tones[i] for i in kept])
    return part


def crystal(center: float, radius: float, divisions: int, layers: int) -> Part:
    part = Part("faceted-orb")
    middle = np.array([0.0, center, 0.0])
    rings = []
    for row in range(1, layers):
        angle = math.pi * row / layers
        ring = []
        for col in range(divisions):
            azimuth = math.tau * (col + (row % 2) * .5) / divisions
            ring.append(middle + radius * np.array([math.sin(angle) * math.cos(azimuth), math.cos(angle), math.sin(angle) * math.sin(azimuth)]))
        rings.append(ring)
    north, south = middle + [0.0, radius, 0.0], middle - [0.0, radius, 0.0]
    faces = []
    for col in range(divisions):
        other = (col + 1) % divisions
        faces.append((north, rings[0][col], rings[0][other]))
        faces.append((south, rings[-1][col], rings[-1][other]))
        for row, (lower, upper) in enumerate(itertools.pairwise(rings)):
            faces.extend(((lower[col], lower[other], upper[col if row % 2 else other]),
                          (upper[col], upper[other], lower[other if row % 2 else col])))
    for index, triangle in enumerate(faces):
        a, b, c = triangle
        normal = unit(np.cross(b - a, c - a))
        out = sum(triangle) / 3.0 - middle
        if float(normal @ out) < 0:
            normal = -normal
        shade = .77 + .23 * ((index * 0.618) % 1.0)
        colour = tuple(component * shade for component in CRYSTAL)
        part.turned([part.vertex(point, normal, colour, BASE, 0.0) for point in triangle], normal)
    return part


def assemble(name: str, lod: int) -> dict[str, Part]:
    sides, far = (32, 20, 12)[lod], lod == 2
    orb = crystal(CENTERS[name], RADII[name], (24, 16, 10)[lod], (12, 8, 6)[lod])
    if name == "harlond":
        return {"bronze": bronze_arms(sides, far), "crystal": orb}
    return {"marble": marble_pedestal(sides, far), "crystal": orb}


def write_glb(path: Path, parts: dict[str, Part]) -> None:
    blob = bytearray()
    accessors, views, primitives, materials = [], [], [], []
    for tag, part in parts.items():
        rows, triangles = part.arrays()
        arrays = (("POSITION", rows[:, :3].astype("<f4"), "VEC3", 5126),
                  ("NORMAL", rows[:, 3:6].astype("<f4"), "VEC3", 5126),
                  ("COLOR_0", rows[:, 6:10].astype("<f4"), "VEC4", 5126),
                  ("", triangles.reshape(-1).astype("<u4"), "SCALAR", 5125))
        attributes = {}
        for attr, values, shape, kind in arrays:
            chunk = values.tobytes()
            index = len(accessors)
            views.append({"buffer": 0, "byteOffset": len(blob), "byteLength": len(chunk)})
            accessor = {"bufferView": index, "componentType": kind, "type": shape, "count": len(values)}
            if attr == "POSITION":
                accessor.update(min=values.min(axis=0).tolist(), max=values.max(axis=0).tolist())
            accessors.append(accessor)
            blob.extend(chunk)
            if attr:
                attributes[attr] = index
        primitives.append({"attributes": attributes, "indices": index, "material": len(materials)})
        materials.append(MATERIALS[tag])
    doc = {"asset": {"version": "2.0", "generator": "indemma-havens-beacons"},
           "extensionsUsed": ["KHR_materials_emissive_strength"], "scene": 0, "scenes": [{"nodes": [0]}],
           "nodes": [{"mesh": 0, "name": path.stem}], "meshes": [{"primitives": primitives}],
           "accessors": accessors, "bufferViews": views, "materials": materials, "buffers": [{"byteLength": len(blob)}]}
    path.write_bytes(glb_share_picture.write(doc, bytes(blob)))


def targets(out: Path, name: str):
    return [out / f"{name}-beacon{suffix}.glb" for suffix in ("", "_LOD1", "_LOD2")]


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--out", type=Path, default=OUT)
    args = parser.parse_args()
    args.out.mkdir(parents=True, exist_ok=True)
    for name in CENTERS:
        for lod, path in enumerate(targets(args.out, name)):
            parts = assemble(name, lod)
            write_glb(path, parts)
            print(path.name, sum(len(part.faces) for part in parts.values()))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
