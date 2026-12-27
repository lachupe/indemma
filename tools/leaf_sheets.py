"""Find the thin sheets an authored tree keeps in its wood, and move them to its leaves without changing their look."""

import argparse
import json
import sys
from collections import Counter
from pathlib import Path

import numpy as np
from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from bake.shared import paths

ROOT = Path(paths.ROOT)
PLANTS = ROOT / "data/render/plant_colours.json"
WIDTHS = {"p": 3, "n": 3, "uv": 2, "c": 4}
SHEET = 0.4
LEAFY_SHEET = 1.0
OPPOSED = -0.5
CLEAR = 1e-5
SAMPLES = 5
SWATCH = 0.022
VEGETATION = 0.92
LUMINANCE = np.array([0.2126, 0.7152, 0.0722])
SPOTS = np.array([(a, b, 1 - a - b) for a, b in (((i + 1 / 3) / SAMPLES, (j + 1 / 3) / SAMPLES)
                                                 for i in range(SAMPLES) for j in range(SAMPLES - i))])


def unpacked(part):
    arrays = {key: np.array(part[key], dtype=float).reshape(-1, width) for key, width in WIDTHS.items() if key in part}
    return arrays, np.array(part["i"]).reshape(-1, 3)


def packed(arrays, faces):
    used, order = np.unique(faces, return_inverse=True)
    return {**{key: values[used].ravel().tolist() for key, values in arrays.items()}, "i": order.ravel().tolist()}


def measured(corners):
    across = np.cross(corners[:, 1] - corners[:, 0], corners[:, 2] - corners[:, 0])
    twice = np.linalg.norm(across, axis=1)
    rim = np.linalg.norm(corners - np.roll(corners, -1, axis=1), axis=2).sum(axis=1)
    return across / np.maximum(twice, 1e-12)[:, None], twice / 2, rim


def thickness(corners):
    normals, areas, rims = measured(corners)
    start, one, two = corners[:, 0], corners[:, 1] - corners[:, 0], corners[:, 2] - corners[:, 0]
    found = np.full(len(corners), np.inf)
    for face, (ray, middle) in enumerate(zip(normals, corners.mean(axis=1), strict=True)):
        side = np.cross(ray, two)
        turn = (one * side).sum(axis=1)
        met = np.abs(turn) > 1e-14
        scale = 1 / np.where(met, turn, 1)
        away = middle - start
        u = (away * side).sum(axis=1) * scale
        lean = np.cross(away, one)
        v = lean @ ray * scale
        reach = (two * lean).sum(axis=1) * scale
        met &= (u >= -1e-6) & (v >= -1e-6) & (u + v <= 1 + 1e-6)
        met[face] = False
        for way in (1, -1):
            length = np.where(met & (reach * way > CLEAR), np.abs(reach), np.inf)
            wall = length.argmin()
            if length[wall] < found[face] and normals[wall] @ ray < OPPOSED:
                found[face] = length[wall]
    return found * rims / np.maximum(areas * 2, 1e-12)


def painted(uv, faces, picture):
    height, width = picture.shape[:2]
    at = np.einsum("sk,fkc->fsc", SPOTS, uv[faces]) % 1
    return picture[(at[..., 1] * height).astype(int), (at[..., 0] * width).astype(int)]


def tone(colours, weights):
    mean = np.average(colours, axis=0, weights=weights)
    return mean / mean.sum()


def leaf_painted(packet, picture):
    wood, faces = unpacked(packet["wood"])
    whole, every = unpacked(packet["before"])
    corners = wood["p"][faces]
    kept = {tuple(sorted(map(tuple, face))) for face in corners}
    loose = np.array([tuple(sorted(map(tuple, face))) not in kept for face in whole["p"][every]])
    colours = painted(wood["uv"], faces, picture).mean(axis=1)
    low = corners[..., 1].mean(axis=1) < wood["p"][:, 1].max() / 4
    bark = tone(colours[low], measured(corners[low])[1])
    leaf = tone(painted(whole["uv"], every[loose], picture).mean(axis=1), measured(whole["p"][every[loose]])[1])
    own = colours / np.maximum(colours.sum(axis=1), 1e-9)[:, None]
    return np.linalg.norm(own - leaf, axis=1) < np.linalg.norm(own - bark, axis=1)


def edges_of(points, faces):
    knots = np.unique(points.round(3), axis=0, return_inverse=True)[1].reshape(-1)[faces]
    return [[tuple(sorted((a, b))) for a, b in ((x, y), (y, z), (z, x))] for x, y, z in knots.tolist()]


def pieces(edges, chosen):
    at = {}
    for face in np.flatnonzero(chosen):
        for edge in edges[face]:
            at.setdefault(edge, []).append(int(face))
    piece = np.full(len(edges), -1)
    for first in np.flatnonzero(chosen):
        if piece[first] >= 0:
            continue
        piece[first] = first
        queue = [int(first)]
        while queue:
            for edge in edges[queue.pop()]:
                for other in at[edge]:
                    if piece[other] < 0:
                        piece[other] = first
                        queue.append(other)
    return piece


def sheets(packet, picture):
    wood, faces = unpacked(packet["wood"])
    edges = edges_of(wood["p"], faces)
    thick = thickness(wood["p"][faces])
    gone = thick < SHEET
    leafy = gone | ((thick < LEAFY_SHEET) & leaf_painted(packet, picture))
    piece = pieces(edges, leafy)
    gone = leafy & np.isin(piece, piece[gone])
    whole = Counter(edge for face in edges for edge in face)
    held = Counter(edge for face in np.flatnonzero(~gone) for edge in edges[face])
    peeling = True
    while peeling:
        peeling = False
        for face in np.flatnonzero(~gone):
            if sum(held[edge] == 1 and whole[edge] > 1 for edge in edges[face]) > 1:
                gone[face] = peeling = True
                held.subtract(edges[face])
    for face in np.flatnonzero(gone):
        gone[face] = not all(held[edge] > 0 for edge in edges[face])
    before, after = pieces(edges, np.ones(len(edges), bool)), pieces(edges, ~gone)
    for piece in np.unique(before[gone]):
        rest = (before == piece) & ~gone
        if rest.any():
            gone |= rest & (after != Counter(after[rest].tolist()).most_common(1)[0][0])
    return gone


def corner_colours(uv, faces, picture, share):
    seen = painted(uv, faces, picture)
    fitted = np.einsum("ks,fsc->fkc", np.linalg.pinv(SPOTS), seen).clip(seen.min(axis=1)[:, None], seen.max(axis=1)[:, None])
    grey = (fitted @ LUMINANCE)[..., None]
    return grey + (fitted - grey) * share


def move_sheets(packet, picture, share):
    wood, faces = unpacked(packet["wood"])
    leaves, cards = unpacked(packet["leaves"])
    gone = sheets(packet, picture)
    moved = faces[gone]
    colours = corner_colours(wood["uv"], moved, picture, share).reshape(-1, 3)
    corners = moved.ravel()
    added = {"p": wood["p"][corners], "n": wood["n"][corners], "uv": np.full((len(corners), 2), SWATCH),
             "c": np.column_stack([colours, np.ones(len(corners))])}
    tail = np.arange(len(corners)).reshape(-1, 3) + len(leaves["p"])
    joined = {key: np.vstack([leaves[key], added[key]]) for key in leaves}
    return {**packet, "wood": packed(wood, faces[~gone]), "leaves": packed(joined, np.vstack([cards, tail]))}


def picture_of(packet):
    return np.asarray(Image.open(ROOT / packet["texture"]).convert("RGB")) / 255


def share_of(texture):
    table = json.loads(PLANTS.read_text())
    path = Path(texture.removesuffix("_Image_0.jpg"))
    group = table["groups"][table["models"][f"{path.parent.name}/{path.name}"]]
    return group["share"] * (VEGETATION if group.get("living", True) else 1)


def told(path):
    packet = json.loads(path.read_text())
    gone = sheets(packet, picture_of(packet))
    wood, faces = unpacked(packet["wood"])
    areas = measured(wood["p"][faces])[1]
    return f"{path.stem}: {gone.sum()} of {len(faces)} wood faces are thin sheets, {areas[gone].sum():.2f} of {areas.sum():.2f} in area"


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    actions = parser.add_subparsers(dest="action", required=True)
    count = actions.add_parser("count", help="say how many wood faces of each near packet are thin sheets")
    count.add_argument("packets", nargs="+", type=Path)
    move = actions.add_parser("move", help="write the near packet again with its sheets among the leaves")
    move.add_argument("packet", type=Path)
    move.add_argument("out", type=Path)
    args = parser.parse_args()
    for path in args.packets if args.action == "count" else [args.packet]:
        print(told(path), flush=True)
        if args.action == "move":
            packet = json.loads(path.read_text())
            result = move_sheets(packet, picture_of(packet), share_of(packet["texture"]))
            args.out.write_text(json.dumps(result, separators=(",", ":"), allow_nan=False))
            print(f"wood {len(packet['wood']['i']) // 3} -> {len(result['wood']['i']) // 3},"
                  f" leaves {len(packet['leaves']['i']) // 3} -> {len(result['leaves']['i']) // 3} faces")


if __name__ == "__main__":
    main()
