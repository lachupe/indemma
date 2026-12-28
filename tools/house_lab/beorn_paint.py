from __future__ import annotations

import io
import math

import numpy as np
from PIL import Image

from tools.house_lab.log_parts import Shape, packed
from tools.plant_levels import Model

TILE = 8
CORNERS = np.array(((2.5, 2.5), (5.5, 2.5), (2.5, 5.5)))


def faces_of(shape: Shape) -> tuple[np.ndarray, np.ndarray]:
    rows = np.array(shape.rows, float)
    order = np.array(shape.faces)
    points = rows[order, :3]
    valid = np.linalg.norm(np.cross(points[:, 1] - points[:, 0], points[:, 2] - points[:, 0]), axis=1) > 1e-7
    return rows, order[valid]


def colour_keys(rows: np.ndarray, order: np.ndarray) -> tuple[np.ndarray, np.ndarray]:
    linear = rows[order, 6:9]
    srgb = np.where(linear <= 0.0031308, linear * 12.92, 1.055 * linear ** (1 / 2.4) - 0.055)
    rgb = np.clip(np.round(srgb * (255 / 4)) * 4, 0, 255).astype(np.int32)
    keys = rgb @ np.array((65536, 256, 1))
    turn = np.argsort(keys, axis=1, kind="stable")
    return np.take_along_axis(keys, turn, axis=1), np.argsort(turn, axis=1)


def atlas(keys: np.ndarray) -> tuple[int, bytes]:
    count = len(keys)
    side = TILE * 2 ** math.ceil(math.log2(max(1, math.ceil(math.sqrt(count)))))
    cells = side // TILE
    row, col = np.indices((TILE, TILE))
    b, c = np.clip((col + 0.5 - CORNERS[0, 0]) / 3, 0, 1), np.clip((row + 0.5 - CORNERS[0, 1]) / 3, 0, 1)
    weights = np.stack((np.maximum(0, 1 - b - c), b, c), axis=-1)
    weights /= weights.sum(axis=-1, keepdims=True)
    colours = (keys[:, :, None] >> np.array((16, 8, 0))) & 255
    image = np.empty((side, side, 3), dtype=np.uint8)
    image[:] = np.round(colours.mean(axis=(0, 1))).astype(np.uint8)
    for i, colour in enumerate(colours):
        x, y = i % cells * TILE, i // cells * TILE
        image[y:y + TILE, x:x + TILE] = np.round(weights @ colour).astype(np.uint8)
    out = io.BytesIO()
    Image.fromarray(image).save(out, format="PNG", optimize=True)
    return side, out.getvalue()


def painted_levels(shapes: list[Shape]) -> list[bytes]:
    if not shapes:
        return []
    meshes = [faces_of(shape) for shape in shapes]
    keyed = [colour_keys(rows, order) for rows, order in meshes]
    unique = np.unique(np.concatenate([keys for keys, _turn in keyed]), axis=0)
    side, image = atlas(unique)
    tile_of = {tuple(key): i for i, key in enumerate(unique)}
    cells = side // TILE
    result = []
    for level, (shape, (rows, order), (keys, turns)) in enumerate(zip(shapes, meshes, keyed, strict=True)):
        tiles = np.array([tile_of[tuple(key)] for key in keys])
        xy = np.column_stack((tiles % cells, tiles // cells)) * TILE
        pixels = xy[:, None, :] + CORNERS[turns]
        joined = np.column_stack((order.reshape(-1), (pixels * 2).reshape(-1, 2).astype(np.int32)))
        vertices, indices = np.unique(joined, axis=0, return_inverse=True)
        pos = rows[vertices[:, 0], :3].astype("<f4")
        normals = rows[vertices[:, 0], 3:6].astype("<f4")
        uv = (vertices[:, 1:] / (2 * side)).astype("<f4")
        blocks = [("POSITION", pos, 5126, "VEC3", {"min": pos.min(0).tolist(), "max": pos.max(0).tolist()}),
                  ("NORMAL", normals, 5126, "VEC3", {}), ("TEXCOORD_0", uv, 5126, "VEC2", {}),
                  ("", indices.astype("<u4").reshape(-1), 5125, "SCALAR", {})]
        look = {"name": shape.name, "pbrMetallicRoughness": {"baseColorTexture": {"index": 0}, "metallicFactor": 0.0, "roughnessFactor": 0.95}}
        model = Model(packed(shape.name, blocks, look, {}))
        model.doc["images"] = [{"name": "paint", "mimeType": "image/png"}]
        model.doc["textures"] = [{"source": 0, "sampler": 0}]
        model.doc["samplers"] = [{"magFilter": 9729, "minFilter": 9729, "wrapS": 33071, "wrapT": 33071}]
        model.pictures[0] = image
        if level:
            model.drop_pictures()
        result.append(model.packed())
    return result
