#!/usr/bin/env python3
"""Each picture of assets/murals prepared for a cave's rock (FEAT.212; the user, 2026-11-24: "murals need special place, more flat surface and prepared
mural, for this wall with background"): <name>_rock.png beside it, which CaveWallArt projects onto a shell's prepared face.

    tools/murals_on_rock.py

The painted frame is cropped off, the colours muted towards the stone's, and the edges fade out into the rock (alpha), so the picture reads as cut and
painted into the wall, not as a board laid on it. Then the pack goes to the store (tools/store.sh push --only=murals)."""
import glob, os, sys

import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake.shared import paths  # noqa: E402

CROP = 0.07      # of each side: the picture's own painted frame
HUE = 0.6        # of its own colour kept
FADE = 0.16      # of each side over which it fades into the rock


def prepared(path):
    im = Image.open(path).convert("RGB")
    w, h = im.size
    im = im.crop((int(w * CROP), int(h * CROP), int(w * (1 - CROP)), int(h * (1 - CROP)))).resize((w, h), Image.LANCZOS)
    a = np.asarray(im, float) / 255.0
    light = (a * [0.2126, 0.7152, 0.0722]).sum(axis=2, keepdims=True)
    a = light + (a - light) * HUE
    u = np.minimum(np.linspace(0, 1, w), np.linspace(1, 0, w)) / FADE
    v = np.minimum(np.linspace(0, 1, h), np.linspace(1, 0, h)) / FADE
    edge = np.clip(np.minimum(u[None, :], v[:, None]), 0, 1)
    alpha = edge * edge * (3 - 2 * edge)
    out = np.dstack([np.clip(a, 0, 1), alpha[..., None]])
    return Image.fromarray((out * 255).astype("uint8"), "RGBA")


def main():
    folder = os.path.join(paths.ROOT, "assets/murals")
    made = 0
    for path in sorted(glob.glob(os.path.join(folder, "*.jpg"))):
        prepared(path).save(path[:-4] + "_rock.png")
        made += 1
    print(f"{made} pictures prepared in {folder}")


if __name__ == "__main__":
    main()
