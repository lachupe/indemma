#!/usr/bin/env python3
"""Each picture of assets/murals prepared for a cave's rock (FEAT.212; the user, 2026-11-24: "murals need special place, more flat surface and prepared
mural, for this wall with background"): <name>_rock.png beside it, which CaveWallArt projects onto a shell's prepared face.

    tools/murals_on_rock.py [NAME ...]   (NAMEs these pictures, and names each in its piece's row; none, every picture a row names)

The painted frame is cropped off, the colours muted towards the stone's, and the edges fade out into the rock (alpha), so the picture reads as cut and
painted into the wall, not as a board laid on it. A frieze (its shape in tools/murals/install.py ART) keeps its ornament
borders: nothing cropped and a short fade at its top and foot. Then the pack goes to the store (tools/store.sh push --only=murals)."""
import glob, json, os, sys

import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake.shared import paths  # noqa: E402
from tools.murals.install import ART, PIECES  # noqa: E402

HUE = 0.6
EDGES = {"frieze": (0.0, 0.16, 0.06)}
PAINTED = (0.07, 0.16, 0.16)


def edges_of(name):
    row = ART.get(name)
    return EDGES.get(row[1], PAINTED) if row else PAINTED


def prepared(path, edges=PAINTED):
    crop, fade_across, fade_up = edges
    im = Image.open(path).convert("RGB")
    w, h = im.size
    im = im.crop((int(w * crop), int(h * crop), int(w * (1 - crop)), int(h * (1 - crop)))).resize((w, h), Image.LANCZOS)
    a = np.asarray(im, float) / 255.0
    light = (a * [0.2126, 0.7152, 0.0722]).sum(axis=2, keepdims=True)
    a = light + (a - light) * HUE
    u = np.minimum(np.linspace(0, 1, w), np.linspace(1, 0, w)) / fade_across
    v = np.minimum(np.linspace(0, 1, h), np.linspace(1, 0, h)) / fade_up
    edge = np.clip(np.minimum(u[None, :], v[:, None]), 0, 1)
    alpha = edge * edge * (3 - 2 * edge)
    out = np.dstack([np.clip(a, 0, 1), alpha[..., None]])
    return Image.fromarray((out * 255).astype("uint8"), "RGBA")


def main(names):
    folder = os.path.join(paths.ROOT, "assets/murals")
    found = sorted(glob.glob(os.path.join(folder, "*.jpg")))
    with open(PIECES, encoding="utf-8") as handle:
        doc = json.load(handle)
    rows = doc["pieces"]
    names = names or [name for name in ART if "on_rock" in rows.get("mural_" + name, {})]
    if names:
        missing = sorted(set(names) - {os.path.basename(p)[:-4] for p in found})
        if missing:
            sys.exit("murals_on_rock.py: no picture %s in %s" % (", ".join(missing), folder))
        found = [p for p in found if os.path.basename(p)[:-4] in names]
    for path in found:
        prepared(path, edges_of(os.path.basename(path)[:-4])).save(path[:-4] + "_rock.png")
        rows["mural_" + os.path.basename(path)[:-4]]["on_rock"] = "res://assets/murals/%s_rock.png" % os.path.basename(path)[:-4]
    with open(PIECES, "w", encoding="utf-8") as handle:
        json.dump(doc, handle, indent="\t", ensure_ascii=False)
        handle.write("\n")
    print(f"{len(found)} pictures prepared in {folder}")


if __name__ == "__main__":
    main(sys.argv[1:])
