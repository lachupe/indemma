#!/usr/bin/env python3
"""Packs the house materials' surface layers (README.md here) into two layered pictures.

Usage: python3 -I assets/house_materials/pack_house_materials.py <out folder> <downloads folder> [<downloads folder> ...]
The layers, their order and what is done to each (`make`) come from data/house_kit/materials.json; each id is a folder
in one of the downloads folders. Writes house_albedo_height.webp (rgb colour, a height) and house_normal_rough.webp
(rg NormalGL x, y; b ambient occlusion; a roughness), lossy WebP at quality 92, `columns` layers a row, SIZE x SIZE each,
and house_layers.json, which layers they hold (tools/house_pack.py).
A missing channel gets a flat one.
"""
import json
import os
import sys

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
sys.path.insert(0, os.path.join(ROOT, "tools"))
import house_pack  # noqa: E402

TABLE = os.path.join(ROOT, house_pack.TABLE)
NAMES = {
    "color": ("%s_1K-JPG_Color.jpg", "%s_diff_1k.jpg"),
    "height": ("%s_1K-JPG_Displacement.jpg", "%s_disp_1k.jpg"),
    "normal": ("%s_1K-JPG_NormalGL.jpg", "%s_nor_gl_1k.jpg"),
    "occlusion": ("%s_1K-JPG_AmbientOcclusion.jpg", "%s_ao_1k.jpg"),
    "rough": ("%s_1K-JPG_Roughness.jpg", "%s_rough_1k.jpg"),
}
JOINT, FACE = 0.05, 0.65
PATCH = 0.07


def channel(folders, ident, name, mode, size, flat):
    paths = [os.path.join(folder, ident, form % ident) for folder in folders for form in NAMES[name]]
    path = next((p for p in paths if os.path.exists(p)), None)
    if path is None:
        if flat is None:
            raise SystemExit("missing %s %s in %s" % (ident, name, folders))
        return np.full((size, size, len(flat)), flat, np.float64) / 255.0
    picture = np.asarray(Image.open(path).convert(mode).resize((size, size), Image.LANCZOS), np.float64) / 255.0
    return picture.reshape(size, size, -1)


def windowed(picture, top, blend):
    size = len(picture)
    first, fade = round(top * size), round(blend * size)
    kept = picture[first:size - fade].copy()
    if fade:
        share = ((np.arange(fade) + 0.5) / fade)[:, None, None]
        kept[:fade] = picture[size - fade:] * (1.0 - share) + kept[:fade] * share
    rows = np.linspace(0, len(kept), size, endpoint=False)
    low = np.floor(rows).astype(int)
    share = (rows - low)[:, None, None]
    return kept[low] * (1.0 - share) + kept[(low + 1) % len(kept)] * share


def healed(picture, spots):
    size = len(picture)
    rows, columns = np.mgrid[0:size, 0:size] / size
    for x, y, reach, from_x, from_y in spots:
        apart = np.hypot((columns - x + 0.5) % 1.0 - 0.5, (rows - y + 0.5) % 1.0 - 0.5)
        share = np.clip((reach - apart) / (reach * 0.35), 0.0, 1.0)[:, :, None]
        moved = np.roll(picture, (round((y - from_y) * size), round((x - from_x) * size)), (0, 1))
        picture = picture * (1.0 - share) + moved * share
    return picture


def linear(values):
    return np.where(values <= 0.04045, values / 12.92, ((values + 0.055) / 1.055) ** 2.4)


def screen(values):
    values = np.clip(values, 0.0, 1.0)
    return np.where(values <= 0.0031308, values * 12.92, 1.055 * values ** (1.0 / 2.4) - 0.055)


def blurred(plane, share):
    size = len(plane)
    waves = np.fft.fftfreq(size)[:, None] ** 2 + np.fft.rfftfreq(size)[None, :] ** 2
    return np.fft.irfft2(np.fft.rfft2(plane) * np.exp(-2.0 * (np.pi * share * size) ** 2 * waves), s=plane.shape)


def graded(colour, make):
    light = linear(colour)
    if "even" in make:
        broad = np.maximum(blurred(light @ np.array([0.2126, 0.7152, 0.0722]), make.get("patch", PATCH)), 1e-3)
        light = light * ((broad.mean() / broad) ** make["even"])[:, :, None]
    if "hue" in make:
        broad = np.dstack([np.maximum(blurred(light[:, :, i], make.get("patch", PATCH)), 1e-3) for i in range(3)])
        tone = broad / broad.mean(2, keepdims=True)
        light = light * (tone.mean((0, 1)) / tone) ** make["hue"]
    middle = light.mean((0, 1))
    light = middle * (np.maximum(light, 1e-5) / middle) ** make.get("contrast", 1.0)
    grey = light @ np.array([0.2126, 0.7152, 0.0722])
    light = grey[:, :, None] + (light - grey[:, :, None]) * make.get("saturation", 1.0)
    if "mean" in make:
        want = linear(np.array([int(make["mean"][i:i + 2], 16) for i in (0, 2, 4)]) / 255.0)
        light = light * want / light.mean((0, 1))
    return screen(light)


def flattened(plane, share, patch):
    broad = blurred(plane[:, :, 0], patch)
    return plane - share * (broad - broad.mean())[:, :, None]


def opened(occlusion, face):
    return np.clip(occlusion, 1e-3, 1.0) ** (np.log(face) / np.log(np.median(occlusion)))


def levelled(height, joints):
    low, middle, high = np.percentile(height, (100 * joints * 0.05, 100 * joints, 98))
    if high - low < 1e-3:
        return np.full_like(height, FACE)
    return np.clip(np.interp(height, (low, max(middle, low + 1e-3), max(high, middle + 2e-3)), (JOINT, FACE, 1.0)), 0.0, 1.0)


def grid(layers, columns):
    blank = np.zeros_like(layers[0])
    layers = layers + [blank] * (-len(layers) % columns)
    return np.vstack([np.hstack(layers[i:i + columns]) for i in range(0, len(layers), columns)])


def layer_sheets(layer, source, size):
    ident, make = layer["id"], layer.get("make", {})
    sheets = [channel(source, ident, *want, size, flat) for want, flat in (
        (("color", "RGB"), None), (("height", "L"), (128,)), (("normal", "RGB"), (128, 128, 255)),
        (("occlusion", "L"), (255,)), (("rough", "L"), (200,)))]
    colour, height, normal, occlusion, rough = [
        healed(windowed(s, make.get("top", 0.0), make.get("blend", 0.0)), make.get("heal", ())) for s in sheets]
    colour = graded(colour, make)
    height, occlusion = (np.clip(flattened(s, make.get("even", 0.0), make.get("patch", PATCH)), 0.0, 1.0) for s in (height, occlusion))
    if "open" in make:
        occlusion = opened(occlusion, make["open"])
    low, high = make.get("rough", (0.0, 1.0))
    rough = low + rough * (high - low)
    mean = colour.mean((0, 1))
    print("%-24s mean %.3f %.3f %.3f  spread %.3f  rough %.2f" % (ident, *mean, colour.mean(2).std(), rough.mean()))
    return (np.round(np.dstack([colour, levelled(height, make.get("joints", 0.35))]) * 255).astype(np.uint8),
            np.round(np.dstack([normal[:, :, :2], occlusion, rough]) * 255).astype(np.uint8))


def main():
    out, source = sys.argv[1], sys.argv[2:]
    with open(TABLE, encoding="utf-8") as f:
        table = json.load(f)
    pack = table["pack"]
    size, columns = int(pack["size"]), int(pack["columns"])
    sheets = [layer_sheets(layer, source, size) for layer in table["layers"]]
    albedo, normals = [sheet[0] for sheet in sheets], [sheet[1] for sheet in sheets]
    for name, layers in ((pack["albedo"], albedo), (pack["normals"], normals)):
        tmp = os.path.join(out, name + ".new")
        Image.fromarray(grid(layers, columns), "RGBA").save(tmp, format="WEBP", quality=92, method=4)
        os.replace(tmp, os.path.join(out, name))
    house_pack.stamp(out, table)


if __name__ == "__main__":
    main()
