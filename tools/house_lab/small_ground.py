from __future__ import annotations

import json
import math
import struct
import subprocess
import zlib
from pathlib import Path

import numpy as np

from bake.far import land_place_file as land_file
from bake.shared import grid, land_samples
from bake.shared.world_io import as_folder

CELL = grid.CELL_UNITS
MATERIAL = "TownGround"
REACH = 22
LAND_MOVED = 0.05
WAVES = ((1.7, 0.6, 0.0, 0.45), (-0.9, 2.1, 1.3, 0.33), (3.4, -2.7, 4.1, 0.22))


def socket_row(world_dir: Path, gem: str) -> dict:
    for row in json.loads((world_dir / "surface.json").read_text(encoding="utf-8"))["sockets"]["list"]:
        if row["id"] == gem:
            return row
    raise ValueError(f"{gem} has no socket in {world_dir}")


def socket_centre(world_dir: Path, gem: str) -> tuple[float, float]:
    centre = socket_row(world_dir, gem)["centre"]
    return float(centre[0]), float(centre[1])


def load_world_height_fine(world_dir: Path) -> dict:
    wj = json.loads((world_dir / "world.json").read_text(encoding="utf-8"))
    box = wj["box"]
    hf = wj["height_fine"]
    raw = (world_dir / hf["file"]).read_bytes()
    raw = (subprocess.run(["zstd", "-d", "-c"], input=raw, capture_output=True, check=True).stdout
           if hf.get("codec") == "zstd" or raw[:1] == b"Z" else zlib.decompress(raw))
    arr = np.frombuffer(raw, dtype="<f2").reshape(int(hf["height"]), int(hf["width"])).astype(np.float64)
    return {
        "west": float(box["west"]),
        "north": float(box["north"]),
        "ppc": float(hf["points_per_cell"]),
        "h": arr,
        "box": {"west": float(box["west"]), "north": float(box["north"])},
        "cuts": land_samples.load_cuts(as_folder(world_dir)),
    }


def sample_world_height(wh: dict, cell_x: float, cell_y: float) -> float:
    return land_samples.sample_drawn(wh["h"], wh["cuts"], wh["box"], cell_x, cell_y)


def land_around(world_dir: Path, gem: str):
    row, heights = socket_row(world_dir, gem), load_world_height_fine(world_dir)
    return lambda x, z: sample_world_height(heights, row["centre"][0] + x / CELL, row["centre"][1] - z / CELL) - row["level"]


def land_marks(land, line) -> list[list[float]]:
    return [[float(x), float(z), round(land(float(x), float(z)), 3)] for x, z in line]


def land_moved(world_dir: Path, gem: str, marks: list) -> str:
    if not (world_dir / "surface.json").is_file():
        return ""
    land = land_around(world_dir, gem)
    off = max((abs(land(x, z) - y) for x, z, y in marks), default=math.inf)
    return f"the land under its road moved by {off:.2f}" if off > LAND_MOVED else ""


def painted_patch(world_dir: Path, centre: tuple[float, float]) -> np.ndarray:
    tiles = land_file.read(world_dir).tiles
    east, south = centre[0] * CELL, -centre[1] * CELL
    pictures: dict[tuple[int, int], np.ndarray] = {}
    size = 2 * REACH + 3
    wide = np.zeros((size, size, 3))
    for j in range(size):
        for i in range(size):
            x, s = math.floor(east + i - REACH - 1), math.floor(south + j - REACH - 1)
            key = (x // land_file.TILE_UNITS, s // land_file.TILE_UNITS)
            if key not in pictures:
                pictures[key] = land_file.webp_read(tiles[key].far)
            wide[j, i] = pictures[key][s - key[1] * land_file.TILE_UNITS + land_file.APRON, x - key[0] * land_file.TILE_UNITS + land_file.APRON]
    even = sum(wide[1 + b:size - 1 + b, 1 + a:size - 1 + a] for a in (-1, 0, 1) for b in (-1, 0, 1)) / 9.0
    return np.rint(even) / 255.0


def painted(patch: np.ndarray, bx: float, bz: float) -> np.ndarray:
    u, v = (min(max(at + REACH, 0.0), 2.0 * REACH - 1e-6) for at in (bx, bz))
    i, j = int(u), int(v)
    fx, fz = u - i, v - j
    return ((patch[j, i] * (1 - fx) + patch[j, i + 1] * fx) * (1 - fz) + (patch[j + 1, i] * (1 - fx) + patch[j + 1, i + 1] * fx) * fz)


def wander(x: float, z: float) -> float:
    return sum(size * math.sin(a * x + b * z + turn) for a, b, turn, size in WAVES)


def rect_reach(rect: tuple[float, float, float, float], x: float, z: float) -> float:
    x0, z0, x1, z1 = rect
    return math.hypot(max(x0 - x, 0.0, x - x1), max(z0 - z, 0.0, z - z1))


def lay(builder, xs: np.ndarray, zs: np.ndarray, height, keep, edge_height, tone) -> None:
    points = {}
    for j, z in enumerate(zs):
        for i, x in enumerate(xs):
            x, z = float(x), float(z)
            points[j, i] = (np.array([x, height(x, z), z]), keep(x, z), tone(x, z))

    def normal(j: int, i: int) -> np.ndarray:
        west, east = points[j, max(0, i - 1)][0], points[j, min(len(xs) - 1, i + 1)][0]
        north, south = points[max(0, j - 1), i][0], points[min(len(zs) - 1, j + 1), i][0]
        lean = np.array([(west[1] - east[1]) / (east[0] - west[0]), 1.0, (north[1] - south[1]) / (south[2] - north[2])])
        return lean / np.linalg.norm(lean)

    ways = {at: normal(*at) for at in points}
    for j in range(len(zs) - 1):
        for i in range(len(xs) - 1):
            for corners in (((j + 1, i), (j + 1, i + 1), (j, i + 1)), ((j + 1, i), (j, i + 1), (j, i))):
                shape = []
                for a, b in zip(corners, corners[1:] + corners[:1], strict=True):
                    (p, held, c), (q, there, d) = points[a], points[b]
                    if held > 0.0:
                        shape.append((p, c, ways[a]))
                    if (held > 0.0) != (there > 0.0):
                        t = held / (held - there)
                        spot = p + (q - p) * t
                        spot[1] = edge_height(float(spot[0]), float(spot[2]))
                        way = ways[a] + (ways[b] - ways[a]) * t
                        shape.append((spot, c + (d - c) * t, way / np.linalg.norm(way)))
                for k in range(1, len(shape) - 1):
                    a, b, c = shape[0], shape[k], shape[k + 1]
                    if np.cross(b[0] - a[0], c[0] - a[0])[1] > 1e-7:
                        builder.add_tri(a[0], b[0], c[0], a[1], b[1], c[1], a[2], b[2], c[2])


def glb_bytes(name: str, title: str, generator: str, builder, ground: tuple[int, int], extras: dict) -> tuple[bytes, dict]:
    corners, turns = ground
    parts = ((slice(corners, None), slice(turns, None), corners), (slice(0, corners), slice(0, turns), 0))
    whole = np.asarray(builder.verts, dtype="<f4")
    accessors, views, primitives, body = [], [], [], bytearray()

    def held(values: np.ndarray, kind: int, shape: str, more: dict) -> int:
        views.append({"buffer": 0, "byteOffset": len(body), "byteLength": values.nbytes})
        body.extend(values.tobytes())
        accessors.append({"bufferView": len(views) - 1, "componentType": kind, "count": len(values), "type": shape, **more})
        return len(accessors) - 1

    for material, (rows, turned, first) in enumerate(parts):
        spots = whole[rows]
        faces = np.asarray(builder.indices[turned], dtype="<u4") - np.uint32(first)
        if len(faces) == 0 or int(faces.max()) >= len(spots):
            raise ValueError(f"{name}: the ground and the town are not two separate surfaces")
        primitives.append({
            "attributes": {
                "POSITION": held(spots, 5126, "VEC3", {"min": spots.min(axis=0).tolist(), "max": spots.max(axis=0).tolist()}),
                "NORMAL": held(np.asarray(builder.norms[rows], dtype="<f4"), 5126, "VEC3", {}),
                "COLOR_0": held(np.asarray(builder.cols[rows], dtype="<f4"), 5126, "VEC4", {}),
            },
            "indices": held(faces, 5125, "SCALAR", {}),
            "material": material,
        })
    gltf = {
        "asset": {"version": "2.0", "generator": generator, "extras": extras},
        "scene": 0,
        "scenes": [{"nodes": [0]}],
        "nodes": [{"mesh": 0, "name": name}],
        "materials": [{"name": each, "pbrMetallicRoughness": {"baseColorFactor": [1.0, 1.0, 1.0, 1.0], "metallicFactor": 0.0, "roughnessFactor": rough}}
                      for each, rough in ((title, 0.94), (MATERIAL, 1.0))],
        "meshes": [{"name": name, "primitives": primitives}],
        "accessors": accessors,
        "bufferViews": views,
        "buffers": [{"byteLength": len(body)}],
    }
    words = json.dumps(gltf, separators=(",", ":")).encode("utf-8")
    words += b" " * (-len(words) % 4)
    raw = struct.pack("<4sII", b"glTF", 2, 28 + len(words) + len(body)) + struct.pack("<II", len(words), 0x4E4F534A) + words
    raw += struct.pack("<II", len(body), 0x004E4942) + bytes(body)
    return raw, {"tris": len(builder.indices) // 3, "min": whole.min(axis=0).tolist(), "max": whole.max(axis=0).tolist()}


def read_glb(raw: bytes) -> tuple[dict, np.ndarray, np.ndarray, np.ndarray, np.ndarray]:
    length = struct.unpack_from("<I", raw, 12)[0]
    doc = json.loads(raw[20:20 + length])
    blob = raw[28 + length:]

    def values(at: int) -> np.ndarray:
        row = doc["accessors"][at]
        across = {"SCALAR": 1, "VEC3": 3, "VEC4": 4}[row["type"]]
        found = np.frombuffer(blob, {5126: "<f4", 5125: "<u4"}[row["componentType"]], row["count"] * across, doc["bufferViews"][row["bufferView"]]["byteOffset"])
        return found.reshape(-1, across)

    spots, ways, tones, faces, first = [], [], [], [], 0
    for part in reversed(doc["meshes"][0]["primitives"]):
        spots.append(values(part["attributes"]["POSITION"]))
        ways.append(values(part["attributes"]["NORMAL"]))
        tones.append(values(part["attributes"]["COLOR_0"]))
        faces.append(values(part["indices"]).reshape(-1, 3).astype(np.int64) + first)
        first += len(spots[-1])
    return doc, np.concatenate(spots), np.concatenate(ways), np.concatenate(tones), np.concatenate(faces)
