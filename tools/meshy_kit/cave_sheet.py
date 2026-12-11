#!/usr/bin/env python3
"""The cave formation kit's one shared picture (FEAT.212): every model's paint in its own cell, as CaveFormations reads them.

    tools/meshy_kit/cave_sheet.py

Item n of data/props/meshy_kits/cave-formations.json takes cell n - 1, four to a row; the last cell stays white for what has no model. A model's paint is a
set of patches with black between them: the gaps take the nearest paint first, or they bleed into it when the picture shrinks. Its hue is muted and its
brightness evened, so that a piece takes its colour from its cave's rock."""
import io, json, os, struct, sys

import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
from bake.shared import paths  # noqa: E402

CATALOGUE = os.path.join(paths.ROOT, "data/props/meshy_kits/cave-formations.json")
CELL, ROW = 1024, 4
HUE, BRIGHT = 0.55, 0.54   # how much of its own hue a model keeps, and its mean brightness


def paint_of(path):
    """The model's base colour, as floats."""
    data = open(path, "rb").read()
    size = struct.unpack("<I", data[12:16])[0]
    head = json.loads(data[20:20 + size])
    blob = data[20 + size + 8:]
    texture = head["materials"][0]["pbrMetallicRoughness"]["baseColorTexture"]["index"]
    view = head["bufferViews"][head["images"][head["textures"][texture]["source"]]["bufferView"]]
    at = view.get("byteOffset", 0)
    return np.asarray(Image.open(io.BytesIO(blob[at:at + view["byteLength"]])).convert("RGB"), float) / 255.0


def filled(a):
    """`a` with its black gaps taken by the nearest paint, a ring at a time; and where it was painted."""
    painted = a.max(axis=2) > 0.03
    done = painted.copy()
    a = a * done[..., None]
    while not done.all():
        total, count = np.zeros_like(a), np.zeros(done.shape)
        for step in ((0, 1), (0, -1), (1, 0), (-1, 0)):
            total += np.roll(a, step, (0, 1))
            count += np.roll(done, step, (0, 1))
        ring = ~done & (count > 0)
        a[ring] = total[ring] / count[ring][..., None]
        done |= ring
    return a, painted


def main():
    catalogue = json.load(open(CATALOGUE))
    sheet = Image.new("RGB", (CELL * ROW, CELL * ROW), (255, 255, 255))
    for key, item in catalogue["items"].items():
        a, painted = filled(paint_of(os.path.join(paths.store("meshy"), item["source_file"]["path"])))
        light = (a * [0.2126, 0.7152, 0.0722]).sum(axis=2, keepdims=True)
        a = np.clip((light + (a - light) * HUE) * BRIGHT / float(light[painted].mean()), 0.0, 1.0)
        cell = int(key) - 1
        sheet.paste(Image.fromarray((a * 255).astype("uint8")).resize((CELL, CELL), Image.LANCZOS), (cell % ROW * CELL, cell // ROW * CELL))
    out = os.path.join(paths.ROOT, catalogue["dest"], "sheet.png")
    sheet.save(out)
    print(out)


if __name__ == "__main__":
    main()
