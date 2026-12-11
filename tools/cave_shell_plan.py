#!/usr/bin/env python3
"""Floor plans of the cave shell (FEAT.212 POC) for the places of data/cave_shell_pilot.json, with the shell's rule check.

    python3 tools/cave_shell_plan.py --edges=FILE --out=DIR [--frame=space:...]   writes DIR/<place>.png and DIR/<place>.json; exit 1 if a rule breaks"""
from __future__ import annotations

import argparse
import json
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake.cave_shell import checks, outline, rooms as room_data  # noqa: E402
from bake.cave_shell.field import StoreyField  # noqa: E402

COLOURS = {"natural": "#e9d8b0", "rough": "#d39a55", "finished": "#fbf6ea", "built": "#9db7c9"}


def draw(place, results, path):
    import matplotlib
    matplotlib.use("Agg")
    import matplotlib.pyplot as plt
    from matplotlib.colors import ListedColormap
    from matplotlib.patches import Rectangle
    n = len(results)
    weights = [max(1.0, len(f.members) ** 0.5) for f, _, _ in results]
    fig, axes = plt.subplots(1, n, figsize=(min(7 + 3.2 * (n - 1), 19), 8.5), width_ratios=weights, squeeze=False)
    for ax, (f, loops, _) in zip(axes[0], results):
        ax.set_facecolor("#59605f")
        for r in list(f.members) + list(f.built):
            (cx, cy), (hx, hy) = r.centre, r.half
            if not r.shell:
                ax.add_patch(Rectangle((cx - hx, cy - hy), 2 * hx, 2 * hy, fc=COLOURS["built"], ec="#31424d", lw=.8, zorder=1))
        xs, ys = f.grid()
        X, Y = np.meshgrid(xs, ys)
        F = f(X, Y)
        centres = np.array([r.centre for r in f.members])
        near = np.argmin((X[..., None] - centres[:, 0]) ** 2 + (Y[..., None] - centres[:, 1]) ** 2, axis=-1)
        order = list(COLOURS)
        kinds = np.array([order.index(r.owner) for r in f.members])[near].astype(float)
        kinds[F >= 0] = np.nan
        ax.pcolormesh(X, Y, kinds, cmap=ListedColormap([COLOURS[k] for k in order]), vmin=-.5, vmax=len(order) - .5, shading="nearest", zorder=2)
        for lp in loops:
            c = np.vstack([lp, lp[:1]])
            ax.plot(c[:, 0], c[:, 1], color="#241d16", lw=1.1, zorder=4)
        for line in f.lines:
            ax.plot([line[0], line[2]], [line[1], line[3]], color="#a4551c", lw=.7, zorder=5)
        for _, _, (x0, y0, x1, y1) in f.ribs:
            ax.plot([x0, x1], [y0, y1], color="#2f6fa5", lw=1.6, ls=":", zorder=6)
        for r in f.members:
            ax.text(*r.centre, r.id, ha="center", va="center", fontsize=4.7, color="#3d2d17", zorder=7)
        ax.set_aspect("equal"); ax.set_xticks([]); ax.set_yticks([])
        ax.set_title("storey %d: %d rooms" % (f.storey, len(f.members)), fontsize=10)
        ax.set_xlim(xs[0], xs[-1]); ax.set_ylim(ys[0], ys[-1])
    fig.suptitle("%s: natural cave (sand), rough-dug (ochre), finished (cream), rock (grey), exits (brown), rock ribs (blue dots)" % place.frame, fontsize=10)
    fig.savefig(path, dpi=170, bbox_inches="tight")
    plt.close(fig)


def run(frame, out, edges):
    place = room_data.load(frame, edges)
    results, report, broken = [], {}, 0
    for storey in place.storeys():
        f = StoreyField(place, storey)
        xs, ys = f.grid()
        X, Y = np.meshgrid(xs, ys)
        F = f(X, Y)
        loops = [f.soften(outline.resample(l, 1.0)) for l in outline.outline(xs, ys, F)]
        bad, counts = checks.check(f, loops)
        broken += sum(len(v) for v in bad.values())
        results.append((f, loops, bad))
        report[str(storey)] = {"counts": counts, "broken": bad}
    slug = frame.split(":")[-1]
    os.makedirs(out, exist_ok=True)
    draw(place, results, os.path.join(out, slug + ".png"))
    with open(os.path.join(out, slug + ".json"), "w") as handle:
        json.dump(report, handle, indent=1)
    owners = {}
    for r in place.rooms.values():
        owners[r.owner] = owners.get(r.owner, 0) + 1
    print(frame, "owners", owners, "vertical", len(place.vertical), "stubs", len(place.stubs))
    for storey, row in report.items():
        print(" storey", storey, row["counts"], {k: v for k, v in row["broken"].items() if v})
    return broken


def main():
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--out", required=True)
    ap.add_argument("--frame")
    ap.add_argument("--edges", required=True)
    args = ap.parse_args()
    with open("data/cave_shell_pilot.json") as handle:
        frames = [args.frame] if args.frame else json.load(handle)["frames"]
    return 1 if sum(run(f, args.out, args.edges) for f in frames) else 0


if __name__ == "__main__":
    sys.exit(main())
