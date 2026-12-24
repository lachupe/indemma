#!/usr/bin/env python3
"""Gives a model without a normal map one read from its own picture: light grain stands high, dark cracks lie deep. Broad light and dark stay flat."""
from __future__ import annotations

import argparse
import io
import json
import pathlib
import struct

import numpy as np
from PIL import Image, ImageFilter

BROAD = 24
DEPTH = 7.0


def normals_of(picture: Image.Image, size: int) -> Image.Image:
    grey = picture.convert("L").resize((size, size), Image.Resampling.LANCZOS)
    fine = np.asarray(grey.filter(ImageFilter.GaussianBlur(0.7)), float)
    high = np.clip((fine - np.asarray(grey.filter(ImageFilter.GaussianBlur(BROAD * size / 1024)), float)) / 255.0, -0.2, 0.2) * DEPTH
    down, across = np.gradient(high)
    way = np.stack([-across, down, np.ones_like(high)], axis=-1)
    way /= np.linalg.norm(way, axis=-1, keepdims=True)
    return Image.fromarray(np.uint8(np.round((way * 0.5 + 0.5) * 255)), "RGB")


def read(path: pathlib.Path) -> tuple[dict, bytes]:
    data = path.read_bytes()
    long = struct.unpack("<I", data[12:16])[0]
    return json.loads(data[20:20 + long]), data[28 + long:]


def write(path: pathlib.Path, doc: dict, body: bytes) -> None:
    head = json.dumps(doc, separators=(",", ":")).encode()
    head += b" " * (-len(head) % 4)
    body += b"\0" * (-len(body) % 4)
    chunks = struct.pack("<II", len(head), 0x4E4F534A) + head + struct.pack("<II", len(body), 0x004E4942) + body
    path.write_bytes(struct.pack("<4sII", b"glTF", 2, 12 + len(chunks)) + chunks)


def give(path: pathlib.Path, size: int) -> bool:
    doc, body = read(path)
    made: dict[int, int] = {}
    for material in doc.get("materials", []):
        base = material.get("pbrMetallicRoughness", {}).get("baseColorTexture")
        if base is None or "normalTexture" in material:
            continue
        texture = doc["textures"][base["index"]]
        source = texture["source"]
        if source not in made:
            view = doc["bufferViews"][doc["images"][source]["bufferView"]]
            start = view.get("byteOffset", 0)
            with Image.open(io.BytesIO(body[start:start + view["byteLength"]])) as picture:
                packed = io.BytesIO()
                normals_of(picture, size).save(packed, "PNG", optimize=True)
            body += b"\0" * (-len(body) % 4)
            doc["bufferViews"].append({"buffer": 0, "byteOffset": len(body), "byteLength": packed.tell()})
            body += packed.getvalue()
            doc["images"].append({"bufferView": len(doc["bufferViews"]) - 1, "mimeType": "image/png", "name": "Image_%d" % len(doc["images"])})
            doc["textures"].append({**texture, "source": len(doc["images"]) - 1})
            made[source] = len(doc["textures"]) - 1
        material["normalTexture"] = {"index": made[source]}
    if not made:
        return False
    body += b"\0" * (-len(body) % 4)
    doc["buffers"][0]["byteLength"] = len(body)
    write(path, doc, body)
    return True


def main() -> None:
    ask = argparse.ArgumentParser(description=__doc__)
    ask.add_argument("models", nargs="+", type=pathlib.Path)
    ask.add_argument("--size", type=int, default=1024)
    said = ask.parse_args()
    for path in said.models:
        print("%s: %s" % (path.name, "normals from its picture" if give(path, said.size) else "has its own normals or no picture"))


if __name__ == "__main__":
    main()
