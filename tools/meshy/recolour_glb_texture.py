#!/usr/bin/env python3
"""Recolour the acid foliage of a GLB's embedded base-colour JPEG, leaving everything else byte for byte.

    python3 tools/meshy/recolour_glb_texture.py IN.glb OUT.glb [--preview P.png] [--dump-original O.jpg] [--in-place]

OUT is a new file: the same path as IN is refused unless --in-place (tools/write_guard.py).

Meshy's moss and ivy bake as a saturated yellow-green that glows against the muted olive land. Every pixel whose
hue is yellow-green (HUE_LO..HUE_HI, in degrees) and whose saturation is above SAT_MIN is pulled to a dull dark
mossy green-brown: hue toward olive (HUE_TO), saturation and value scaled down, with a soft edge in hue and
saturation so the stone (grey, brown, low saturation) is untouched. The GLB's JSON, other buffer views and
material are copied as they are; only the image's bytes and its buffer view length change (buffers re-packed,
4-byte aligned). Pillow and numpy only. Used for building:overgrown-watchtower (the user, 2026-10-25: "This acid
green on the tower has to go"); the same call fixes its low-texture variant.
"""
import argparse
import io
import os
import sys
import json
import struct

import numpy as np
from PIL import Image

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
import write_guard  # noqa: E402  never over the input without --in-place

HUE_LO, HUE_HI = 50.0, 120.0   # degrees: yellow-green through green
HUE_FEATHER = 12.0
SAT_MIN, SAT_FEATHER = 0.28, 0.12
HUE_TO = 78.0                  # olive
HUE_PULL = 0.65                # how far the hue moves toward HUE_TO
SAT_SCALE, SAT_CAP = 0.50, 0.38
VAL_SCALE, VAL_CAP = 0.62, 0.40


def recolour(img: Image.Image) -> Image.Image:
    rgb = img.convert("RGB")
    hsv = np.asarray(rgb.convert("HSV")).astype(np.float32)
    h, s, v = hsv[..., 0] * 360.0 / 255.0, hsv[..., 1] / 255.0, hsv[..., 2] / 255.0
    w_h = np.clip(np.minimum(h - HUE_LO, HUE_HI - h) / HUE_FEATHER + 0.0, 0.0, 1.0)
    w_s = np.clip((s - SAT_MIN) / SAT_FEATHER, 0.0, 1.0)
    w = w_h * w_s
    h2 = h + (HUE_TO - h) * HUE_PULL
    s2 = np.minimum(s * SAT_SCALE, SAT_CAP)
    v2 = np.minimum(v * VAL_SCALE, VAL_CAP)
    h = h + (h2 - h) * w
    s = s + (s2 - s) * w
    v = v + (v2 - v) * w
    out = np.stack([h * 255.0 / 360.0, s * 255.0, v * 255.0], axis=-1)
    out = Image.fromarray(np.clip(out + 0.5, 0, 255).astype(np.uint8), "HSV").convert("RGB")
    print("recoloured fraction of pixels: %.3f" % float((w > 0.5).mean()))
    return out


def read_glb(path):
    d = open(path, "rb").read()
    jl, = struct.unpack("<I", d[12:16])
    j = json.loads(d[20:20 + jl])
    bo = 20 + jl + 8
    return j, d[bo:bo + struct.unpack("<I", d[20 + jl:24 + jl])[0]]


def write_glb(path, j, binary):
    pad = lambda b, c: b + c * (-len(b) % 4)
    js = pad(json.dumps(j, separators=(",", ":")).encode(), b" ")
    binary = pad(binary, b"\0")
    total = 12 + 8 + len(js) + 8 + len(binary)
    with open(path, "wb") as f:
        f.write(struct.pack("<III", 0x46546C67, 2, total))
        f.write(struct.pack("<II", len(js), 0x4E4F534A) + js)
        f.write(struct.pack("<II", len(binary), 0x004E4942) + binary)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("src")
    ap.add_argument("dst")
    ap.add_argument("--preview")
    ap.add_argument("--dump-original")
    a = write_guard.parse(ap, source="src", target="dst")
    j, binary = read_glb(a.src)
    views = j["bufferViews"]
    iv = views[j["images"][0]["bufferView"]]
    start = iv.get("byteOffset", 0)
    jpg = binary[start:start + iv["byteLength"]]
    if a.dump_original:
        open(a.dump_original, "wb").write(jpg)
    new = recolour(Image.open(io.BytesIO(jpg)))
    buf = io.BytesIO()
    new.save(buf, "JPEG", quality=92)
    if a.preview:
        new.save(a.preview)
    # re-pack: every view in offset order, the image's replaced
    order = sorted(range(len(views)), key=lambda i: views[i].get("byteOffset", 0))
    out = b""
    for i in order:
        v = views[i]
        o = v.get("byteOffset", 0)
        data = buf.getvalue() if v is iv else binary[o:o + v["byteLength"]]
        out += b"\0" * (-len(out) % 4)
        v["byteOffset"] = len(out)
        v["byteLength"] = len(data)
        out += data
    j["buffers"][0]["byteLength"] = len(out) + (-len(out) % 4)
    write_glb(a.dst, j, out)
    print("wrote", a.dst)


if __name__ == "__main__":
    main()
