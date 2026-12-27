from __future__ import annotations

import argparse
import io
import json
import math
import struct
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
KIT = ROOT / "assets/house_parts/rivendell"


def wood_texture(picture: bytes) -> bytes:
    rgb = np.asarray(Image.open(io.BytesIO(picture)).convert("RGB"), dtype=np.float64) / 255.0
    height, width, _ = rgb.shape
    y, x = np.mgrid[0:height, 0:width] / max(height, width)
    rng = np.random.default_rng(855)
    grain = np.zeros_like(x)
    for _ in range(24):
        wave = rng.uniform(45.0, 330.0)
        sway = rng.uniform(0.002, 0.008) * np.sin(math.tau * (x * rng.uniform(1.0, 3.0) + rng.uniform()))
        grain += np.sin(math.tau * (wave * (y + sway) + rng.uniform()))
    relief = np.clip(rgb.mean(axis=2) / 0.82, 0.25, 1.22)
    tint = np.array([0.62, 0.40, 0.225])
    shaded = tint * (relief * (1.0 + grain * 0.012))[..., None]
    result = io.BytesIO()
    Image.fromarray(np.uint8(np.clip(shaded, 0.0, 1.0) * 255)).save(result, format="JPEG", quality=94, subsampling=0)
    return result.getvalue()


def make(source: Path, target: Path) -> None:
    raw = source.read_bytes()
    json_size = struct.unpack_from("<I", raw, 12)[0]
    doc = json.loads(raw[20:20 + json_size])
    body = raw[28 + json_size:]
    mat, = doc["materials"]
    texture = doc["textures"][mat["pbrMetallicRoughness"]["baseColorTexture"]["index"]]
    picture = doc["images"][texture["source"]]
    view = doc["bufferViews"][picture["bufferView"]]
    start, size = view["byteOffset"], view["byteLength"]
    end = start + size
    if any(v.get("byteOffset", 0) >= end for v in doc["bufferViews"]):
        raise ValueError("balustrade colour atlas is not the last buffer view")
    wooden = wood_texture(body[start:end])
    view["byteLength"] = len(wooden)
    body = body[:start] + wooden
    body += b"\x00" * (-len(body) % 4)
    doc["buffers"][0]["byteLength"] = len(body)
    mat["name"] = "carved_wood"
    mat["pbrMetallicRoughness"]["roughnessFactor"] = 0.73
    picture["name"] = "wood"
    doc["asset"]["generator"] = "Indemma wooden balustrade from carved rail"
    doc["asset"]["extras"] = {"source": "assets/house_parts/rivendell/balustrade-run.glb"}
    for node in doc["nodes"]:
        if node.get("name") == "balustrade-run":
            node["name"] = "wooden-balustrade-run"
    j = json.dumps(doc, separators=(",", ":")).encode()
    j += b" " * (-len(j) % 4)
    total = 12 + 8 + len(j) + 8 + len(body)
    target.write_bytes(struct.pack("<4sII", b"glTF", 2, total) + struct.pack("<II", len(j), 0x4E4F534A) + j
                       + struct.pack("<II", len(body), 0x004E4942) + body)


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--source", type=Path, default=KIT / "balustrade-run.glb")
    parser.add_argument("--out", type=Path, default=KIT / "wooden-balustrade-run.glb")
    args = parser.parse_args()
    make(args.source, args.out)


if __name__ == "__main__":
    main()
