from __future__ import annotations

import json
import struct
import sys
from itertools import pairwise
from pathlib import Path

if __package__ in (None, ""):
    sys.path.insert(0, str(Path(__file__).resolve().parents[2]))

import numpy as np
from PIL import Image

from bake.shared import cover_codecs
from tools.house_lab import small_ways

ROOT = Path(__file__).resolve().parents[2]
PICTURE = "track_earth.png"
PICTURE_AT = ROOT / "assets/house_parts/small_towns" / PICTURE
GROUND_ARRAY = ROOT / "assets/ground/ground_albedo_height.webp"
SURFACE = cover_codecs.ROAD_ROWS["dirt"]
LAYER = cover_codecs.LAYERS.index(SURFACE[0])
TINT = np.array(SURFACE[1])
SCALE = SURFACE[5]
BAND = cover_codecs.ROAD_LIGHT
GRAIN_CHROMA = 0.35
GAUGE, GAUGE_WANDER, RUT_W = 0.42, 0.04, 0.12
RUT_DARK, FLOOR_DARK, LIP = np.array([0.8, 0.78, 0.76]), 0.08, 0.07
INNER, OUTER = 0.18, 0.66
CORE, FRINGE = 0.07, 0.19
HEADROOM = 0.75
CUT = 0.5
COLUMN, ROWS = 96, 512
LENGTH = 2.0 * SCALE
FADE = 1.7
OTHER = LENGTH / 2.0
COLUMNS = 3
LUMA = cover_codecs.LUMA


def linear(colour) -> np.ndarray:
    return cover_codecs.srgb_to_linear(colour)


def srgb(colour) -> np.ndarray:
    c = np.clip(np.asarray(colour, float), 0.0, 1.0)
    return np.where(c <= 0.0031308, c * 12.92, 1.055 * c ** (1.0 / 2.4) - 0.055)


def smooth(a: float, b: float, x) -> np.ndarray:
    t = np.clip((np.asarray(x, float) - a) / (b - a), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def earth(ground) -> np.ndarray:
    light = float(linear(ground) @ LUMA)
    mean = linear(cover_codecs.LAYER_MEAN[LAYER])
    grey = float(mean @ LUMA)
    muted = grey + (mean - grey) * cover_codecs.layer_chroma(LAYER)
    own = float(muted @ LUMA)
    return muted * (min(max(own, BAND[0] * light), BAND[1] * light) / own) * TINT


def tone(ground) -> np.ndarray:
    return srgb(earth(ground) / HEADROOM)


def noise(seed: int, along: float, across: float) -> np.ndarray:
    down, wide = max(1, round(LENGTH / along)), max(2, round((OUTER - INNER) * 2.0 / across) + 1)
    grid = np.random.default_rng(seed).random((down, wide))
    v = np.arange(ROWS) * down / ROWS
    u = np.linspace(0.0, wide - 1.001, COLUMN)
    j, i = v.astype(int), u.astype(int)
    fv, fu = smooth(0.0, 1.0, v - j)[:, None], smooth(0.0, 1.0, u - i)[None, :]
    near, far = grid[j % down], grid[(j + 1) % down]
    return ((near[:, i] * (1 - fu) + near[:, i + 1] * fu) * (1 - fv) + (far[:, i] * (1 - fu) + far[:, i + 1] * fu) * fv)


def evened(values: np.ndarray) -> np.ndarray:
    return np.argsort(np.argsort(values, axis=None)).reshape(values.shape) / values.size


def picture() -> np.ndarray:
    Image.MAX_IMAGE_PIXELS = None
    with Image.open(GROUND_ARRAY) as array:
        side = array.width // 2
        left, top = LAYER % 2 * side, LAYER // 2 * side
        tile = np.asarray(array.crop((left, top, left + side, top + side)).resize((ROWS // 2, ROWS // 2), Image.Resampling.LANCZOS), float) / 255.0
    grain = np.tile(tile[:, :COLUMN], (2, 1, 1))
    ratio = grain[:, :, :3] / np.asarray(cover_codecs.LAYER_MEAN[LAYER])
    grey = (ratio @ np.array([0.299, 0.587, 0.114]))[:, :, None]
    ratio = grey + (ratio - grey) * GRAIN_CHROMA
    centre = GAUGE + (noise(1, 1.3, 1.0) - 0.5) * 2.0 * GAUGE_WANDER
    deep = 0.45 + 0.55 * smooth(0.3, 0.7, noise(2, 0.9, 1.0))
    u = np.linspace(INNER, OUTER, COLUMN)[None, :]
    off = np.abs(u - centre)
    rut = (1.0 - smooth(RUT_W * 0.35, RUT_W, off)) * deep
    shade = 1.0 + (RUT_DARK - 1.0) * rut[:, :, None]
    shade *= (1.0 - (1.0 - smooth(0.0, RUT_W * 0.45, off)) * deep * FLOOR_DARK)[:, :, None]
    lip = smooth(RUT_W * 0.9, RUT_W * 1.15, off) * (1.0 - smooth(RUT_W * 1.3, RUT_W * 2.0, off)) * (u > centre)
    shade *= (1.0 + lip * deep * LIP)[:, :, None]
    colour = srgb(ratio * shade * HEADROOM)
    height = grain[:, :, 3]
    ragged = (height - np.median(height)) / (np.std(height) * 4.0) + (noise(3, 0.3, 0.14) - 0.5) * 0.9 + (noise(4, 0.09, 0.07) - 0.5) * 0.5
    keep = 1.0 - smooth(CORE, FRINGE, off) + ragged
    keep *= smooth(0.0, 0.03, u - INNER) * smooth(0.0, 0.03, OUTER - u)
    alpha = np.clip((keep - 0.5) * 4.0 + 0.5, 0.0, 1.0)
    steady = np.dstack((colour, alpha))
    shown = (np.arange(ROWS) * LENGTH / ROWS / FADE)[:, None]
    columns = [steady]
    for seed, shift in ((5, 0.0), (6, OTHER)):
        lead = np.roll(steady, -round(shift / LENGTH * ROWS), axis=0).copy()
        speckle = evened(noise(seed, 0.13, 0.11) * 0.75 + noise(seed + 2, 0.05, 0.05) * 0.25)
        lead[:, :, 3] *= np.clip((shown - speckle) * 8.0 + 0.5, 0.0, 1.0) * (shown > 0.0)
        columns.append(lead)
    return np.round(np.concatenate(columns, axis=1) * 255.0).astype(np.uint8)


def write_picture(path: Path = PICTURE_AT) -> None:
    fresh = path.with_name(path.stem + ".new.png")
    Image.fromarray(picture()).save(fresh, optimize=True)
    fresh.replace(path)


def rows_of(line: list[tuple], step: float) -> list[tuple[float, np.ndarray, np.ndarray]]:
    fine = small_ways.curved(line, 0.1)
    far = np.concatenate(([0.0], np.cumsum([np.linalg.norm((b - a)[:2]) for a, b in pairwise(fine)])))

    def spot(at: float) -> np.ndarray:
        return np.array([np.interp(at, far, [p[k] for p in fine]) for k in range(len(fine[0]))])

    lead, end = min(FADE, float(far[-1])), float(far[-1])
    marks = np.concatenate((np.linspace(0.0, lead, max(1, round(lead / step)) + 1), np.linspace(lead, end, max(1, round((end - lead) / step)) + 1)[1:]))
    rows = []
    for at in marks:
        way = (spot(min(at + 0.2, end)) - spot(max(at - 0.2, 0.0)))[:2]
        rows.append((float(at), spot(at), np.array([-way[1], way[0]]) / np.linalg.norm(way)))
    return rows


def draw(builder, line: list[tuple], floor, ground, step: float) -> list[tuple[float, float]]:
    uvs: list[tuple[float, float]] = []
    up = np.array([0.0, 1.0, 0.0])
    rows = rows_of(line, step)
    for wheel, sign in enumerate((-1.0, 1.0)):
        for (near, *one_row), (far, *two_row) in pairwise(rows):
            leading = far <= FADE + 1e-6
            column = 1 + wheel if leading else 0
            shift = 0.0 if leading else wheel * OTHER

            def corner(at: float, row: list, out: float, column: int = column, shift: float = shift, sign: float = sign) -> tuple:
                spot, side = row
                x, z = spot[:2] + side * sign * out * spot[2]
                place = np.array([x, floor(x, z) + small_ways.LIFT, z])
                return place, tone(ground(x, z)), ((column + (out - INNER) / (OUTER - INNER)) / COLUMNS, (at + shift) / LENGTH)

            for a, b in pairwise((INNER, GAUGE, OUTER)):
                first, second = corner(near, one_row, a), corner(near, one_row, b)
                third, fourth = corner(far, two_row, b), corner(far, two_row, a)
                for p, q, r in ((first, second, third), (first, third, fourth)):
                    if np.cross(q[0] - p[0], r[0] - p[0])[1] < 0:
                        q, r = r, q
                    before = len(builder.indices)
                    builder.add_tri(p[0], q[0], r[0], p[1], q[1], r[1], up, up, up)
                    if len(builder.indices) > before:
                        uvs.extend((p[2], q[2], r[2]))
    return uvs


def with_picture(raw: bytes, material: str, uvs: list[tuple[float, float]]) -> bytes:
    length = struct.unpack_from("<I", raw, 12)[0]
    doc = json.loads(raw[20:20 + length])
    body = bytearray(raw[28 + length:])
    number = next(i for i, each in enumerate(doc["materials"]) if each["name"] == material)
    part = next(each for each in doc["meshes"][0]["primitives"] if each["material"] == number)
    values = np.asarray(uvs, dtype="<f4")
    if len(values) != doc["accessors"][part["attributes"]["POSITION"]]["count"]:
        raise ValueError("the track's picture places do not match its corners")
    doc["bufferViews"].append({"buffer": 0, "byteOffset": len(body), "byteLength": values.nbytes})
    body.extend(values.tobytes())
    doc["accessors"].append({"bufferView": len(doc["bufferViews"]) - 1, "componentType": 5126, "count": len(values), "type": "VEC2"})
    part["attributes"]["TEXCOORD_0"] = len(doc["accessors"]) - 1
    doc["images"] = [{"uri": PICTURE, "name": Path(PICTURE).stem}]
    doc["samplers"] = [{}]
    doc["textures"] = [{"source": 0, "sampler": 0}]
    doc["materials"][number].update({"alphaMode": "MASK", "alphaCutoff": CUT})
    doc["materials"][number]["pbrMetallicRoughness"]["baseColorTexture"] = {"index": 0}
    doc["buffers"][0]["byteLength"] = len(body)
    words = json.dumps(doc, separators=(",", ":")).encode("utf-8")
    words += b" " * (-len(words) % 4)
    out = struct.pack("<4sII", b"glTF", 2, 28 + len(words) + len(body)) + struct.pack("<II", len(words), 0x4E4F534A) + words
    return out + struct.pack("<II", len(body), 0x004E4942) + bytes(body)


def fingerprint_parts() -> bytes:
    values = json.dumps((cover_codecs.LAYER_MEAN[LAYER], cover_codecs.layer_chroma(LAYER), SURFACE, BAND)).encode()
    return Path(__file__).read_bytes().replace(b"\r\n", b"\n") + values + PICTURE_AT.read_bytes()


if __name__ == "__main__":
    write_picture()
    print(f"wrote {PICTURE_AT}")
