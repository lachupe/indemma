#!/usr/bin/env python3
"""Cut the pieces out of a kit-sheet picture, one picture per piece, for image-to-3D one object at a time.

    tools/meshy/cut_sheet.py SHEET.png OUT_DIR [--min-area 0.004] [--margin 0.12]

Meshy's image-to-3D wants one object per picture: given a whole sheet seen from three-quarter above, it builds one
scene (a relief or a diorama with everything fused; docs/current/assets-and-models.md, "Meshy kits"). The pieces of a sheet stand apart on a
plain background, so each is found as a connected blob of pixels that differ from the background (read off the
corners), blobs closer than a few pixels joined. Each is written as OUT_DIR/pieceNN.png on a square of the
background colour with a margin round it, numbered in reading order (rows top to bottom, left to right), with
OUT_DIR/pieces.json giving each one's box in the sheet. Needs Pillow and numpy.
"""

import argparse
import json
import os

import numpy as np
from PIL import Image


def blobs(mask):
    """Connected components of a boolean grid (4-neighbour), as lists of (row, col)."""
    seen = np.zeros_like(mask, dtype=bool)
    found = []
    rows, cols = mask.shape
    for r0, c0 in zip(*np.nonzero(mask)):
        if seen[r0, c0]:
            continue
        stack = [(r0, c0)]
        seen[r0, c0] = True
        cells = []
        while stack:
            r, c = stack.pop()
            cells.append((r, c))
            for dr, dc in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                rr, cc = r + dr, c + dc
                if 0 <= rr < rows and 0 <= cc < cols and mask[rr, cc] and not seen[rr, cc]:
                    seen[rr, cc] = True
                    stack.append((rr, cc))
        found.append(cells)
    return found


def main():
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("sheet")
    parser.add_argument("out")
    parser.add_argument("--min-area", type=float, default=0.004, help="smallest piece, as a share of the sheet")
    parser.add_argument("--margin", type=float, default=0.12, help="space round a piece, as a share of its size")
    parser.add_argument("--threshold", type=int, default=24, help="how far from the background a pixel must be")
    args = parser.parse_args()

    image = Image.open(args.sheet).convert("RGB")
    pixels = np.asarray(image).astype(int)
    height, width = pixels.shape[:2]
    corners = np.array([pixels[4, 4], pixels[4, -5], pixels[-5, 4], pixels[-5, -5]])
    background = np.median(corners, axis=0)
    differs = np.abs(pixels - background).sum(axis=2) > args.threshold
    # Worked at a quarter of the size, and grown by a cell, so a piece's thin parts and loose leaves stay one blob.
    step = 4
    small = differs[: height // step * step, : width // step * step].reshape(height // step, step, width // step, step)
    small = small.any(axis=(1, 3))
    grown = small.copy()
    grown[1:, :] |= small[:-1, :]
    grown[:-1, :] |= small[1:, :]
    grown[:, 1:] |= small[:, :-1]
    grown[:, :-1] |= small[:, 1:]
    pieces = []
    for cells in blobs(grown):
        if len(cells) < args.min_area * grown.size:
            continue
        rs = [r for r, _ in cells]
        cs = [c for _, c in cells]
        pieces.append([int(min(rs)) * step, int(min(cs)) * step, (int(max(rs)) + 1) * step, (int(max(cs)) + 1) * step])
    # Reading order: by rows (pieces whose vertical spans overlap share a row), then left to right.
    pieces.sort(key=lambda b: b[0])
    rows = []
    for box in pieces:
        if rows and box[0] < max(b[2] for b in rows[-1]) - 0.3 * (box[2] - box[0]):
            rows[-1].append(box)
        else:
            rows.append([box])
    ordered = [box for row in rows for box in sorted(row, key=lambda b: b[1])]
    os.makedirs(args.out, exist_ok=True)
    fill = tuple(int(v) for v in background)
    report = []
    for n, (top, left, bottom, right) in enumerate(ordered):
        crop = image.crop((left, top, right, bottom))
        side = int(max(crop.size) * (1 + 2 * args.margin))
        square = Image.new("RGB", (side, side), fill)
        square.paste(crop, ((side - crop.size[0]) // 2, (side - crop.size[1]) // 2))
        name = "piece%02d.png" % n
        square.save(os.path.join(args.out, name))
        report.append({"n": n, "file": name, "box": [left, top, right, bottom]})
    json.dump({"sheet": os.path.abspath(args.sheet), "background": fill, "pieces": report},
              open(os.path.join(args.out, "pieces.json"), "w"), indent=1)
    print("%s: %d pieces -> %s" % (os.path.basename(args.sheet), len(report), args.out))
    for entry in report:
        print("  %s box %s" % (entry["file"], entry["box"]))


if __name__ == "__main__":
    main()
