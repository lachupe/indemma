#!/usr/bin/env python3
"""Shows a relief reading (tools/relief_read.py, docs/current/map-knowledge.md, "The relief reading"): flat maps, profiles, the land a dry-run
bake drew from it, side-by-side panels and a README. Reads data/world/relief.json (or --relief); writes only
where it is told to. Nothing here is read by the game, and this tool draws no land of its own: the land is the
bake's (bake/release.sh --out=DIR in a scratch checkout whose data/world/bake.json gives <area> the prior "relief").

  tools/relief_show.py --charts=DIR [--land-from=DIR]   map-classes.png, map-heights.png, profile-spine.png,
                                                    profile-sides.png; with --land-from (a dry-run bake's folder)
                                                    also map-land.png, today's land beside the dry run's
  tools/relief_show.py --docs [--land-from=DIR]     the same graphs into <storage>/reports/relief/<area>/, each under 500 KB:
                                                    the permanent copies docs/current/map-knowledge.md, "The relief reading" describes
  tools/relief_show.py --save-round="round 1" --relief=OLD.json   keep a round's heights (data/world/relief/<area>/rounds.json);
                                                    the spine's profile draws every kept round as a line
  tools/relief_show.py --panels=OUT --left=DIR --right=DIR [--labels="TODAY,RELIEF"]   pictures of the same name side by side
  tools/relief_show.py --readme=FILE                what was read, the anchors, the ranges, the climbs, the disagreements

The charts need matplotlib and numpy; --panels and the shrinking of the permanent copies need Pillow.
"""
import argparse
import collections
import json
import math
import os
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
sys.path.insert(0, os.path.dirname(HERE))
from bake.shared import paths as store_paths  # noqa: E402
from bake.shared import vocab  # noqa: E402

# One ordered ramp for the position classes, valley to peak (a magnitude: one hue, light to dark); the water and
# the pass are identities of their own; inferred rooms are drawn hollow, excluded ones grey.
CLASS_ORDER = ["river", "valley", "foot", "pass", "slope", "shoulder", "ridge", "peak"]
CLASS_COLOUR = {"river": "#2a78d6", "valley": "#f1dfb8", "foot": "#e0bd80", "slope": "#cb9649", "shoulder": "#ad6d27",
                "ridge": "#86490f", "peak": "#4f2a06", "pass": "#4a3aa7"}
RAMP = ["#f6ecd2", "#e9cf9a", "#d8ad62", "#c08633", "#9a5f17", "#6f3d0a", "#3f2003"]
INK, MUTED, GRID = "#0b0b0b", "#52514e", "#d9d8d2"
SERIES = {"today": "#52514e", "heightmap": "#2a78d6", "relief": "#eb6834"}
EARLIER = ["#8a63d2", "#1f9d8a", "#b0892b"]          # the kept rounds before this one, oldest first
DOCS_LIMIT = 500 * 1000                              # bytes: what a permanent graph may weigh in the repository
LANDMARKS = ["High Pass", "Ford in the River Bruinen", "Entrance to the Hillmen Village", "A Slag Pit", "Road to the Old Ford",
             "Top of the Misty Mountains", "At the Wolf Gate", "The Ford", "Near a Fork", "A Very High Peak"]


def load(path):
    with open(path, encoding="utf-8") as handle:
        return json.load(handle)


def setup():
    import matplotlib
    matplotlib.use("Agg")
    import matplotlib.pyplot as plt
    plt.rcParams.update({"font.size": 15, "axes.titlesize": 19, "axes.labelsize": 15, "legend.fontsize": 14,
                         "axes.edgecolor": MUTED, "axes.labelcolor": INK, "text.color": INK, "xtick.color": MUTED,
                         "ytick.color": MUTED, "figure.facecolor": "#fcfcfb", "axes.facecolor": "#fcfcfb",
                         "savefig.facecolor": "#fcfcfb"})
    return plt


def squares(ax, cells, colours, size=1.0, **kw):
    from matplotlib.collections import PatchCollection
    from matplotlib.patches import Rectangle
    patches = [Rectangle((x - size / 2, y - size / 2), size, size) for x, y in cells]
    collection = PatchCollection(patches, **kw)
    if colours is not None:
        collection.set_facecolor(colours)
    ax.add_collection(collection)
    return collection


def frame(ax, data, title):
    xs = [r["at"][0] for r in data["rooms"].values()] + [e["at"][0] for e in data.get("excluded_at", [])]
    ys = [r["at"][1] for r in data["rooms"].values()] + [e["at"][1] for e in data.get("excluded_at", [])]
    ax.set_xlim(min(xs) - 1.5, max(xs) + 1.5)
    ax.set_ylim(min(ys) - 1.5, max(ys) + 1.5)
    ax.set_aspect("equal")
    ax.set_title(title, loc="left")
    ax.set_xlabel("west  -  MMapper x  -  east")
    ax.set_ylabel("south  -  y  -  north")
    for side in ("top", "right"):
        ax.spines[side].set_visible(False)


def label_landmarks(ax, data, names=LANDMARKS, size=12):
    used = set()
    for key, room in data["rooms"].items():
        if room["name"] in names and room["name"] not in used:
            used.add(room["name"])
            x, y = room["at"]
            up = 2.6 if len(used) % 2 else -3.2
            ax.annotate(room["name"], (x, y), (x, y + up), ha="center", fontsize=size, color=INK,
                        arrowprops={"arrowstyle": "-", "color": INK, "lw": 0.8},
                        bbox={"boxstyle": "round,pad=0.2", "fc": "#fcfcfb", "ec": GRID, "alpha": 0.92})


def spine_line(ax, data):
    rooms = data["rooms"]
    for name, style in (("spine", "-"), ("branch", ":")):
        points = [rooms[k]["at"] for k in data["zone"][name] if k in rooms]
        if not points:
            continue
        runs, run = [], [points[0]]
        for a, b in zip(points, points[1:]):
            if max(abs(a[0] - b[0]), abs(a[1] - b[1])) > 3:
                runs.append(run)
                run = []
            run.append(b)
        runs.append(run)
        for number, run in enumerate(runs):
            ax.plot([p[0] for p in run], [p[1] for p in run], style, color=INK, lw=1.3, alpha=0.8,
                    label=("the spine (main trail)" if name == "spine" else "the other branch") if number == 0 else None)


def map_classes(data, path, scale=1.0):
    plt = setup()
    from matplotlib.patches import Patch
    from matplotlib.lines import Line2D
    fig, ax = plt.subplots(figsize=(24, 15.5))
    rooms = data["rooms"]
    squares(ax, [e["at"] for e in data.get("excluded_at", [])], "#dddcd6", size=0.8, edgecolor="none")
    said = [r for r in rooms.values() if r["by"] != "inferred"]
    silent = [r for r in rooms.values() if r["by"] == "inferred"]
    squares(ax, [r["at"] for r in said], [CLASS_COLOUR[r["class"]] for r in said], size=0.94, edgecolor="#fcfcfb", linewidth=0.5)
    climbs = data.get("climbs", [])
    by_key = data["rooms"]
    for climb in climbs:
        a, b = by_key[climb["upper"]]["at"], by_key[climb["lower"]]["at"]
        if max(abs(a[0] - b[0]), abs(a[1] - b[1])) <= 2:
            ax.plot([a[0], b[0]], [a[1], b[1]], color="#e34948", lw=2.2, alpha=0.9, zorder=4, solid_capstyle="round")
    hollow = squares(ax, [r["at"] for r in silent], None, size=0.8, linewidth=1.6)
    hollow.set_facecolor("#fcfcfb")
    hollow.set_edgecolor([CLASS_COLOUR[r["class"]] for r in silent])
    flagged = [r for r in rooms.values() if any(f in ("zone-wrong", "check-reading") for f in r["flags"])]
    ax.scatter([r["at"][0] for r in flagged], [r["at"][1] for r in flagged], s=26, marker="x", color="#e34948", linewidths=1.6, zorder=5)
    spine_line(ax, data)
    label_landmarks(ax, data)
    frame(ax, data, "%s: what each room's text says of its place between valley floor and summit" % data["area"])
    counts = collections.Counter(r["class"] for r in said)
    handles = [Patch(facecolor=CLASS_COLOUR[c], edgecolor="#fcfcfb", label="%s (%d)" % (c, counts.get(c, 0))) for c in CLASS_ORDER]
    handles.append(Patch(facecolor="#fcfcfb", edgecolor=CLASS_COLOUR["slope"], linewidth=1.6, label="inferred from neighbours (%d)" % len(silent)))
    handles.append(Patch(facecolor="#dddcd6", label="excluded: caves, inner rooms, spaces (%d)" % len(data.get("excluded_at", []))))
    handles.append(Line2D([], [], marker="x", color="#e34948", linestyle="none", markersize=8, label="disagreement to look at (%d)" % len(flagged)))
    handles.append(Line2D([], [], color="#e34948", lw=2.2, label="a climb: an exit steeper than a walked step (%d)" % len(climbs)))
    handles.append(Line2D([], [], color=INK, lw=1.3, label="the spine (main trail)"))
    handles.append(Line2D([], [], color=INK, lw=1.3, linestyle=":", label="the other branch"))
    fig.legend(handles=handles, loc="lower center", ncol=5, frameon=False, fontsize=16)
    fig.tight_layout(rect=(0, 0.09, 1, 1))
    fig.savefig(path, dpi=110 * scale)
    plt.close(fig)


def map_heights(data, path, scale=1.0):
    plt = setup()
    from matplotlib.colors import LinearSegmentedColormap
    cmap = LinearSegmentedColormap.from_list("relief", RAMP)
    rooms = [r for r in data["rooms"].values() if r["today"] is not None]
    top = max(max(r["height"] for r in rooms), max(r["today"] for r in rooms))
    fig, axes = plt.subplots(2, 1, figsize=(22, 24))
    for ax, field, title in ((axes[0], "today", "TODAY: the shipped land under the rooms"),
                             (axes[1], "height", "RELIEF READING: the solved heights (dry run)")):
        squares(ax, [e["at"] for e in data.get("excluded_at", [])], "#e9e8e3", size=0.8, edgecolor="none")
        collection = squares(ax, [r["at"] for r in rooms], None, size=0.96, edgecolor="none")
        collection.set_array(np.array([r[field] for r in rooms]))
        collection.set_cmap(cmap)
        collection.set_clim(0, top)
        spine_line(ax, data)
        label_landmarks(ax, data)
        frame(ax, data, title)
        bar = fig.colorbar(collection, ax=ax, fraction=0.025, pad=0.01)
        bar.set_label("height, world units (a room is 16 across, a storey 4.6)")
    if data.get("cues"):
        highs = [c for c in data["cues"] if c["kind"] != "low"]
        lows = [c for c in data["cues"] if c["kind"] == "low"]
        axes[1].scatter([c["at"][0] for c in highs], [c["at"][1] for c in highs], marker="^", s=70, facecolor="none", edgecolor=INK, linewidths=1.2, label="a high point the text puts beside a room (%d)" % len(highs))
        axes[1].scatter([c["at"][0] for c in lows], [c["at"][1] for c in lows], marker="v", s=70, facecolor="none", edgecolor="#2a78d6", linewidths=1.2, label="a low point (%d)" % len(lows))
        axes[1].legend(loc="lower left", frameon=True, facecolor="#fcfcfb", edgecolor=GRID)
    fig.tight_layout()
    fig.savefig(path, dpi=100 * scale)
    plt.close(fig)


def profile(ax, rows, title, labels, x_label="steps along the walk", earlier=(), name="the relief reading"):
    """`earlier`: [(label, [height or None per row])], the kept rounds before this one, drawn under it."""
    steps = list(range(len(rows)))
    ax.plot(steps, [r["dem"]["height"] for r in rows], color=SERIES["heightmap"], lw=1.6, label="the heightmap under the rooms")
    ax.plot(steps, [r["today"] for r in rows], color=SERIES["today"], lw=2.2, label="today's land")
    for number, (label, values) in enumerate(earlier):
        ax.plot(steps, [np.nan if v is None else v for v in values], color=EARLIER[number % len(EARLIER)], lw=2.2,
                linestyle=(0, (5, 2)), label=label)
    ax.plot(steps, [r["height"] for r in rows], color=SERIES["relief"], lw=3.2, label=name)
    top = max(max(r["dem"]["height"], r["today"], r["height"]) for r in rows)
    ax.set_ylim(0, top * 1.72)
    # The first room, the highest and the last are always named; the others where there is room, on three levels.
    heights = [r["height"] for r in rows]
    must = {0, heights.index(max(heights)), len(rows) - 1}
    gap = max(3, len(rows) // 9)
    chosen = sorted(must)
    for k, text in labels:
        if all(abs(k - c) >= gap for c in chosen):
            chosen.append(k)
    for number, k in enumerate(sorted(chosen)):
        ax.annotate("%s\n%.0f" % (rows[k]["name"], rows[k]["height"]), (k, rows[k]["height"]),
                    (k, top * (1.1 + 0.12 * (number % 3))), ha="center", fontsize=13, color=INK,
                    arrowprops={"arrowstyle": "-", "color": MUTED, "lw": 0.8})
    ax.set_title(title, loc="left")
    ax.set_xlabel(x_label)
    ax.set_ylabel("height (units)")
    ax.grid(axis="y", color=GRID, lw=0.8)
    ax.set_axisbelow(True)
    for side in ("top", "right"):
        ax.spines[side].set_visible(False)
    ax.legend(loc="upper center", ncol=3 + len(earlier), frameon=False)


def named_labels(rows, every=None):
    """Landmark labels along a walk: a room whose name differs from the one before it, thinned."""
    out, seen = [], set()
    for k, room in enumerate(rows):
        name = room["name"]
        if name in seen or name.lower() in ("trail", "bend in the trail"):
            continue
        seen.add(name)
        out.append((k, name))
    return out


def walk_to_trunk(rooms, key):
    path = [key]
    while rooms[path[-1]].get("toward") and rooms[path[-1]]["toward"] in rooms and len(path) < 200:
        path.append(rooms[path[-1]]["toward"])
    return path[::-1]


def side_profiles(data):
    """Three walks beside the spine: the longest river (head to mouth), and the branches that hang furthest off
    the trunk and end in a peak and in a valley."""
    rooms = data["rooms"]
    out = []
    after = collections.defaultdict(list)
    for up, down in data["zone"]["flows"]:
        after[up].append(down)
    heads = [u for u, _ in data["zone"]["flows"] if not any(u == d for _, d in data["zone"]["flows"])]
    best = []
    for head in heads:
        chain, seen = [head], {head}
        while after[chain[-1]] and after[chain[-1]][0] not in seen:
            chain.append(after[chain[-1]][0])
            seen.add(chain[-1])
        if len(chain) > len(best):
            best = chain
    if best:
        out.append(("A river, from its head down to its mouth: %s to %s" % (rooms[best[0]]["name"], rooms[best[-1]]["name"]), [rooms[k] for k in best]))
    for cls, text in (("peak", "A peak branch: from the trunk up to"), ("valley", "A valley branch: from the trunk into")):
        pool = [(r["zone"]["off"], r["confidence"], k) for k, r in rooms.items() if r["class"] == cls and r["by"] != "inferred" and r["zone"]["off"] >= 3]
        if pool:
            key = max(pool)[2]
            path = walk_to_trunk(rooms, key)
            out.append(("%s %s (%d, %d)" % (text, rooms[key]["name"], rooms[key]["at"][0], rooms[key]["at"][1]), [rooms[k] for k in path]))
    return out


def rounds_path(area, docs=None):
    """The kept rounds: input data, data/world/relief/<area>/rounds.json (a folder given by --docs keeps its own)."""
    return os.path.join(docs or os.path.join(ROOT, "data", "world", "relief", area), "rounds.json")


def graphs_folder(area):
    """Where the permanent graphs go by default: the storage reports folder, <storage>/reports/relief/<area>."""
    return store_paths.reports(os.path.join("relief", area))


def load_rounds(path):
    """The kept rounds, oldest first: [(name, {room key: height})]."""
    if not path or not os.path.exists(path):
        return []
    return [(row["name"], row["heights"]) for row in load(path).get("rounds", [])]


def save_round(data, name, path):
    """Keeps one round's solved heights (by room key, one decimal) under `name` in `path`, replacing a round of
    the same name: what the spine's profile needs to draw the rounds side by side when the reading itself has
    moved on."""
    kept = load(path) if os.path.exists(path) else {"about": "Rounds of the relief reading of %s kept for the graphs "
                                                    "(tools/relief_show.py --save-round): each room's solved height by its key." % data["area"],
                                                    "area": data["area"], "rounds": []}
    kept["rounds"] = [row for row in kept["rounds"] if row["name"] != name]
    kept["rounds"].append({"name": name, "ranges": data["report"]["ranges"], "climbs": data["report"]["climbs"],
                           "heights": {key: round(room["height"], 1) for key, room in sorted(data["rooms"].items())}})
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w", encoding="utf-8") as handle:
        json.dump(kept, handle, ensure_ascii=False, separators=(",", ":"))
        handle.write("\n")
    return kept


def charts(data, folder, rounds=(), name="the relief reading", scale=1.0, land=None):
    """The graphs into `folder`. `rounds`: load_rounds(), drawn on the spine's profile; `land`: (today's land,
    the dry run's land, west, north, texels a cell) for map-land.png. Returns the files written."""
    os.makedirs(folder, exist_ok=True)
    plt = setup()
    made = ["map-classes.png", "map-heights.png", "profile-spine.png"]
    map_classes(data, os.path.join(folder, "map-classes.png"), scale)
    map_heights(data, os.path.join(folder, "map-heights.png"), scale)
    rooms = data["rooms"]
    fig, ax = plt.subplots(figsize=(20, 10))
    spine = data["zone"]["spine"]
    rows = [rooms[k] for k in spine]
    earlier = [(label, [heights.get(k) for k in spine]) for label, heights in rounds]
    profile(ax, rows, "The spine, west foot to east foot: %s to %s (%d rooms)" % (rows[0]["name"], rows[-1]["name"], len(rows)),
            named_labels(rows), "steps along the main trail, west to east", earlier, name)
    fig.tight_layout()
    fig.savefig(os.path.join(folder, "profile-spine.png"), dpi=110 * scale)
    plt.close(fig)
    sides = side_profiles(data)
    branch = [rooms[k] for k in data["zone"]["branch"]]
    if branch:
        sides.insert(0, ("The other branch of the trail: %s to %s" % (branch[0]["name"], branch[-1]["name"]), branch,
                         [(label, [heights.get(k) for k in data["zone"]["branch"]]) for label, heights in rounds]))
    if sides:
        fig, axes = plt.subplots(len(sides), 1, figsize=(20, 7.5 * len(sides)))
        for ax, side in zip(np.atleast_1d(axes), sides):
            profile(ax, side[1], side[0], named_labels(side[1]), earlier=side[2] if len(side) > 2 else (), name=name)
        fig.tight_layout()
        fig.savefig(os.path.join(folder, "profile-sides.png"), dpi=100 * scale)
        plt.close(fig)
        made.append("profile-sides.png")
    if land is not None:
        old, new, west, north, per = land
        land_picture(data, old, new, west, north, per, os.path.join(folder, "map-land.png"), scale)
        made.append("map-land.png")
    return made


def shrink(path, limit=DOCS_LIMIT):
    """A PNG brought under `limit` bytes for the repository: its colours cut to a palette, then its size by a
    sixth at a time. Returns its size in bytes."""
    from PIL import Image
    if os.path.getsize(path) <= limit:
        return os.path.getsize(path)
    picture = Image.open(path).convert("RGB")
    for colours in (160, 96, 64):
        picture.quantize(colors=colours, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).save(path, optimize=True)
        if os.path.getsize(path) <= limit:
            return os.path.getsize(path)
    for _ in range(12):
        picture = picture.resize((max(1, int(picture.width * 0.85)), max(1, int(picture.height * 0.85))), Image.LANCZOS)
        picture.quantize(colors=64, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).save(path, optimize=True)
        if os.path.getsize(path) <= limit:
            break
    return os.path.getsize(path)


def read_height(world_dir):
    """A baked land: (heights as a float32 grid, its box, texels a cell)."""
    with open(os.path.join(world_dir, "world.json"), encoding="utf-8") as handle:
        world = json.load(handle)
    from bake.shared.world_io import read_coarse
    grid = read_coarse(world_dir, world).astype(np.float32)
    return grid, world["box"], world["height"]["texels_per_room"]


def land_of(data, world_dir, dry_dir, reach=8, margin=12):
    """Today's land and the land a dry-run bake drew from the reading, cut to the area: ((today, dry run, west,
    north, texels a cell), report). The report: the ranges of every texel within `reach` cells of a read room, in
    both lands, and the steepest step between two texels there."""
    today, box, per = read_height(world_dir)
    dry, dry_box, dry_per = read_height(dry_dir)
    if dry.shape != today.shape or dry_box != box or dry_per != per:
        sys.exit("%s was baked over another box than %s" % (dry_dir, world_dir))
    if os.path.realpath(dry_dir) == os.path.realpath(world_dir):
        sys.exit("--land-from is the dry run's folder, not the shipped land's")
    xs = [r["at"][0] for r in data["rooms"].values()]
    ys = [r["at"][1] for r in data["rooms"].values()]
    west, east = max(box["west"], min(xs) - margin), min(box["east"], max(xs) + margin)
    south, north = max(box["south"], min(ys) - margin), min(box["north"], max(ys) + margin)
    i0, j0 = (west - box["west"]) * per, (box["north"] - north) * per
    rows, width = (north - south + 1) * per, (east - west + 1) * per
    old = np.array(today[j0:j0 + rows, i0:i0 + width], dtype=np.float64)
    new = np.array(dry[j0:j0 + rows, i0:i0 + width], dtype=np.float64)
    def near_rooms(of):
        mask = np.zeros(old.shape, dtype=bool)
        for room in data["rooms"].values():
            if room.get("area") == of:
                x, y = room["at"]
                a, b = (north - y - reach) * per, (x - west - reach) * per
                mask[max(0, a):max(0, a + (2 * reach + 1) * per), max(0, b):max(0, b + (2 * reach + 1) * per)] = True
        return mask

    near = near_rooms(None)         # the area's own rooms: the ranges compare with the rounds before
    everywhere = near.copy()
    also = {}
    for name in data.get("with", []):
        beside = near_rooms(name)
        everywhere |= beside
        also[name] = {"texels": int(beside.sum()), "today": quantiles(old[beside]), "relief": quantiles(new[beside])}
    report = {"texels": int(near.sum()), "changed": int((np.abs(new - old) > 0.01).sum()),
              "changed_beyond_reach": int(((np.abs(new - old) > 0.01) & ~everywhere).sum()),
              "land": {"today": quantiles(old[near]), "relief": quantiles(new[near])},
              "steepest_texel_step": {"today": round(float(max_step(old, near)), 1), "relief": round(float(max_step(new, near)), 1)}}
    if also:
        report["read_with_it"] = also
    return (old, new, west, north, per), report


# --- The land, as the bake drew it ------------------------------------------------------------------------------------

def land_picture(data, old, new, west, north, per, path, scale=1.0):
    """Today's land and the dry run's land from above, coloured by height and shaded from the north-west."""
    plt = setup()
    from matplotlib.colors import LinearSegmentedColormap, LightSource
    cmap = LinearSegmentedColormap.from_list("relief", RAMP)
    xs = [r["at"][0] for r in data["rooms"].values()]
    ys = [r["at"][1] for r in data["rooms"].values()]
    rows, width = old.shape
    x0, x1 = max(west, min(xs) - 9), min(west + width // per - 1, max(xs) + 9)
    y0, y1 = max(north - rows // per + 1, min(ys) - 9), min(north, max(ys) + 9)
    i0, i1, j0, j1 = (x0 - west) * per, (x1 - west + 1) * per, (north - y1) * per, (north - y0 + 1) * per
    top = float(max(old[j0:j1, i0:i1].max(), new[j0:j1, i0:i1].max()))
    light = LightSource(azdeg=315, altdeg=40)
    fig, axes = plt.subplots(2, 1, figsize=(22, 27))
    for ax, grid, title in ((axes[0], old, "TODAY: the shipped land"), (axes[1], new, "RELIEF READING: the land the bake drew from the reading (dry run)")):
        cut = grid[j0:j1, i0:i1]
        shaded = light.shade(cut, cmap=cmap, vmin=0, vmax=top, vert_exag=0.08, blend_mode="soft")
        ax.imshow(shaded, extent=(x0 - 0.5, x1 + 0.5, y0 - 0.5, y1 + 0.5), interpolation="bilinear")
        ax.scatter(xs, ys, s=5, color=INK, alpha=0.55, marker="s", linewidths=0, label="a room read")
        spine_line(ax, data)
        label_landmarks(ax, data)
        ax.set_title(title, loc="left")
        ax.set_xlabel("west  -  MMapper x  -  east")
        ax.set_ylabel("south  -  y  -  north")
        ax.legend(loc="lower left", frameon=True, facecolor="#fcfcfb", edgecolor=GRID)
    fig.tight_layout()
    fig.savefig(path, dpi=90 * scale)
    plt.close(fig)


def quantiles(values):
    values = np.asarray(values, dtype=np.float64)
    return {"min": round(float(values.min()), 1), "p5": round(float(np.percentile(values, 5)), 1),
            "median": round(float(np.median(values)), 1), "p95": round(float(np.percentile(values, 95)), 1),
            "max": round(float(values.max()), 1), "std": round(float(values.std()), 1)}


def max_step(grid, inside):
    dx = np.abs(np.diff(grid, axis=1))[inside[:, 1:] & inside[:, :-1]]
    dy = np.abs(np.diff(grid, axis=0))[inside[1:, :] & inside[:-1, :]]
    return max(dx.max() if dx.size else 0.0, dy.max() if dy.size else 0.0)


def panels(left, right, out, labels, middle=None):
    """The pictures of two folders (three with `middle`) side by side, name by name, each under its label."""
    from PIL import Image, ImageDraw, ImageFont
    os.makedirs(out, exist_ok=True)
    try:
        font = ImageFont.truetype("/usr/share/fonts/TTF/DejaVuSans-Bold.ttf", 34)
    except OSError:
        font = ImageFont.load_default()
    made = []
    for name in sorted(os.listdir(left)):
        folders = [left] + ([middle] if middle else []) + [right]
        if not name.endswith(".png") or not all(os.path.exists(os.path.join(folder, name)) for folder in folders):
            continue
        shots = [Image.open(os.path.join(folder, name)).convert("RGB") for folder in folders]
        sheet = Image.new("RGB", (sum(shot.width for shot in shots) + 12 * (len(shots) - 1), max(shot.height for shot in shots) + 56), (252, 252, 251))
        draw = ImageDraw.Draw(sheet)
        title = name[:-4].replace("-", " ")
        at = 0
        for shot, label in zip(shots, labels):
            sheet.paste(shot, (at, 56))
            # Three across leave no room for the picture's name under every label: it stands once, on the left.
            draw.text((at + 14, 8), "%s  |  %s" % (label, title) if len(shots) < 3 or at == 0 else label, fill=(11, 11, 11), font=font)
            at += shot.width + 12
        sheet.save(os.path.join(out, name))
        made.append(name)
    return made


# --- The README ------------------------------------------------------------------------------------------------------

def readme(data, land=None, notes=None):
    report, rooms, zone = data["report"], data["rooms"], data["zone"]
    lines = []
    add = lines.append
    add("RELIEF READING of %s: a DRY RUN (docs/relief-reading.md). Nothing here is in the game." % data["area"])
    add("Made by tools/relief_read.py and tools/relief_show.py; every picture was taken OFF SCREEN.")
    add("")
    add("WHAT WAS READ")
    add("  rooms of the area's mask            %d" % report["rooms"]["mask"])
    add("  main rooms read                     %d" % report["rooms"]["main"])
    for reason, count in report["rooms"]["excluded"].items():
        add("  excluded: %-25s %d" % (reason, count))
    add("  mazes (one place each)              %s" % ", ".join("%s (%d rooms)" % (m["name"], m["rooms"]) for m in report["rooms"]["mazes"]))
    add("  position by: %s" % ", ".join("%s %d" % kv for kv in report["read"]["by"].items()))
    add("  the rules alone spoke of %d rooms and were sure of %d" % (report["read"]["rules_spoke"], report["read"]["rules_sure"]))
    against = report["read"].get("rules_against_readings")
    if against and against["rooms_read_by_a_model"]:
        add("  a model read %d rooms: it found nothing said in %d (the rules still spoke of %d of those);" % (
            against["rooms_read_by_a_model"], against["the_model_found_nothing_said"], against["of_those_the_rules_spoke_of"]))
        add("    where both spoke (%d rooms) they are within 0.2 in %d, mean gap %.2f; where the rules were sure (%d): %d within 0.2, %d corrected" % (
            against["both_spoke"], against["within_0.2"], against["mean_gap"], against["rules_sure_and_both_spoke"],
            against["rules_sure_within_0.2"], against["rules_sure_corrected_by_the_reading"]))
    add("  classes: %s" % ", ".join("%s %d" % (c, report["read"]["classes"].get(c, 0)) for c in CLASS_ORDER + ["inferred"]))
    add("")
    add("THE ZONE")
    add("  the spine (the main trail): %d rooms, %s to %s, through %s" % (len(zone["spine"]), rooms[zone["spine"][0]]["name"],
        rooms[zone["spine"][-1]]["name"], rooms[zone["crest"]]["name"]))
    add("  the other branch: %d rooms; the trunk (trail, branch, rivers): %d rooms" % (len(zone["branch"]), zone["trunk_rooms"]))
    flat = report.get("not_flatter_than") or {}
    add("  the pass level %.1f (the heightmap at the pass %.1f; where the trail crosses the heightmap's crest %s)" % (
        zone["pass_level"], rooms[zone["crest"]]["dem"]["height"], flat.get("pass_level_by_the_heightmap", "-")))
    if len(flat.get("calibration", [])) > 1:
        add("    lifted from the heightmap's so that the rooms' 95%% level is no lower than %s: %s" % (
            flat["reference"].get("p95"), "; ".join("pass %.1f gives %.1f" % (r["pass_level"], r["p95"]) for r in flat["calibration"])))
    for crest in zone.get("crests", []):
        add("  a crest: %-30s %6.1f  on the %s (%s)" % (crest["name"][:30], crest["level"], crest["path"], crest["why"]))
    if zone.get("ways_out_not_pinned"):
        add("  ways out that are no feet (the heightmap is of two minds there; they stand by their own reading): %s" % ", ".join(
            rooms[k]["name"] for k in zone["ways_out_not_pinned"] if k in rooms))
    add("  the summit level at most %.1f (the heightmap's maximum under the rooms)" % zone["summit_max"])
    add("")
    add("ANCHORS (held; the heightmap's valley-floor level there, and today's height)")
    for anchor in data["anchors"]:
        add("  %-34s (%d, %d)  %6.1f   today %6.1f   %s" % (anchor["name"][:34], anchor["at"][0], anchor["at"][1], anchor["height"],
                                                          anchor["today"] if anchor["today"] is not None else float("nan"), anchor["why"].split(",")[0]))
    seams = report.get("seams") or {}
    add("")
    add("THE SEAMS (the rooms outside the area; the step from each way out to the room outside it, today's land -> with the ring)")
    add("    " + "; ".join("%s %+.1f -> %+.1f" % (o["name"], o["step_from_the_foot"], o.get("with_the_ring", o["step_from_the_foot"]))
                          for o in data["outside"] if o["step_from_the_foot"] is not None))
    if seams.get("rooms"):
        add("  the ring: %d rooms outside the area, up to %s cells from it, take a fading share of the reading's move at the seam" % (seams["rooms"], seams["deepest"]))
        add("    the largest move %.1f; the reading adds %.1f to today's own step at the seam at most, %.1f inside the ring" % (
            seams["largest_move"], seams["added_at_the_seam"], seams["added_in_the_ring"]))
        add("    steepest step at the seam: %.1f before, %.1f after (today's own steps there included)" % (
            seams["step_at_the_seam_before"]["max"], seams["step_at_the_seam_after"]["max"]))
    add("")
    add("RANGES of the %d main rooms' heights (world units; a room is 16 across, a storey 4.6)" % report["rooms"]["main"])
    for name, text in (("today", "today's land"), ("heightmap", "the heightmap under them"), ("relief", "the relief reading"),
                       ("relief_with_cues", "the reading with its grid points")):
        q = report["ranges"][name]
        add("  %-30s min %6.1f   5%% %6.1f   median %6.1f   95%% %6.1f   max %6.1f" % (text, q["min"], q["p5"], q["median"], q["p95"], q["max"]))
    if flat.get("reference"):
        add("  not flatter than: 95%% %s and max %s (the land the user saw on 2026-10-01): the rooms %s, with the summits beside them %s" % (
            flat["reference"].get("p95"), flat["reference"].get("max"), "reach it" if flat.get("meets_p95") else "DO NOT reach the 95% level",
            "reach the max" if flat.get("meets_max") else "DO NOT reach the max"))
    if land:
        add("  The land of the area as the bake drew it (every texel within 8 cells of its rooms):")
        for name in ("today", "relief"):
            q = land["land"][name]
            add("  %-30s min %6.1f   5%% %6.1f   median %6.1f   95%% %6.1f   max %6.1f   std %5.1f" % (name, q["min"], q["p5"], q["median"], q["p95"], q["max"], q["std"]))
    if report.get("areas"):
        add("")
        add("READ AND SOLVED TOGETHER (one zone over the masks; the seam between them is a slope of the solve, not a ring)")
        for name, row in report["areas"].items():
            if name == "seam_between_them":
                add("  the exits that join them: %d, the largest step %s, the mean %s, %d over a walked step in hills (4.6)" % (
                    row["exits"], row["largest_step"], row["mean_step"], row["over_a_walked_step"]))
                continue
            add("  %-14s %4d rooms read of %d   by: %s   climbs %d" % (name, row["rooms_read"], row["in_the_mask"],
                ", ".join("%s %d" % kv for kv in row["by"].items()), row["climbs"]))
            for which in ("today", "heightmap", "relief"):
                q = row[which]
                add("    %-12s min %6.1f   5%% %6.1f   median %6.1f   95%% %6.1f   max %6.1f" % (which, q["min"], q["p5"], q["median"], q["p95"], q["max"]))
            add("    moved against today's land: median %+.1f, %d rooms by more than 10, the largest %+.1f" % (
                row["moved"]["median"], row["moved"]["by_more_than_10"], row["moved"]["largest"]))
    if report.get("bridges"):
        add("")
        add("BRIDGES (a bridge stands at its banks' level, a storey or more over the water under it; its text's 'below' is the water)")
        for row in report["bridges"]:
            said = row.get("text_said") or {}
            add("  %-28s (%d, %d) %6.1f   banks: %s   water under it: %s   (its own text read as p %s, %s)" % (
                row["name"][:28], row["at"][0], row["at"][1], row["height"],
                ", ".join("%s %.1f" % (b["name"], b["height"]) for b in row["banks"]) or "-",
                ", ".join("%s %.1f" % (w["name"], w["height"]) for w in row["water_under"]) or "none found", said.get("p"), said.get("class")))
    if report.get("faces"):
        faces = report["faces"]
        add("")
        add("FACES: %d pairs of rooms lie side by side with no exit between them; %d stand more than 16 apart (the client draws a face of rock" % (
            faces["pairs_side_by_side_no_exit_joins"], faces["over_16"]))
        add("  there), %d more than 30, the largest %s; on today's land %s over 16 and %s over 30. They are not climbs: no ledge can stand there." % (
            faces["over_30"], faces["largest"], faces.get("today", {}).get("over_16"), faces.get("today", {}).get("over_30")))
    if report.get("ledges"):
        ledges = report["ledges"]
        add("")
        add("LEDGES (a draft overlay layer, docs/ledge-design.md): %d of the %d climbs are placed as `climb` lines; %d spaces turned down" % (
            ledges["placed"], ledges["climbs"], ledges["spaces_turned_down"]))
        for why, count in ledges["not_drawable_yet"].items():
            add("  not drawable yet: %3d  %s" % (count, why))
    agreement = report["text_agreement"]
    add("")
    add("DOES IT READ AS THE TEXT SAYS (today -> relief)")
    add("  river exits flowing uphill          %s -> %s of %s" % (agreement["flow_uphill_today"], agreement["flow_uphill"], agreement["flow_exits"]))
    add("  ways up that lead down              %s -> %s of %s" % (agreement["ways_up_leading_down_today"], agreement["ways_up_leading_down"], agreement["ways_up"]))
    add("  a peak room over its neighbours     %s -> %s units (%s rooms)" % (agreement["peak_over_neighbours_today"], agreement["peak_over_neighbours"], agreement["peaks"]))
    add("  median height of the peak rooms     %s -> %s" % (agreement["peak_median_today"], agreement["peak_median"]))
    add("  median height of the valley rooms   %s -> %s (%s rooms)" % (agreement["valley_median_today"], agreement["valley_median"], agreement["valleys"]))
    add("  mean step along an exit             %s -> %s" % (report["steps"]["today_mean_abs"], report["steps"]["mean_abs"]))
    add("")
    add("15 ROOMS, their evidence and position (0 valley floor .. 1 summit)")
    picked, seen = [], set()
    pool = sorted((r for r in rooms.values() if r["by"] != "inferred" and r["text"]["evidence"] and r["terrain"] not in vocab.terrain("water")),
                  key=lambda r: (-r["confidence"], r["name"]))
    for cls in CLASS_ORDER[1:] * 3:
        for room in pool:
            if room["class"] == cls and room["name"] not in seen and room["text"]["evidence"] != room["name"]:
                picked.append(room)
                seen.add(room["name"])
                break
    for room in picked[:15]:
        add("  %-30s p %.2f %-8s by %-5s height %6.1f (today %6.1f)" % (room["name"][:30], room["p"], room["class"], room["by"], room["height"], room["today"]))
        add("      \"%s\"" % room["text"]["evidence"][:150])
    add("")
    add("GRID CUES (knowledge placed beside the rooms): %s" % report["cues"])
    add("")
    climbs = data["climbs"]
    add("CLIMBS: %d exits step more than a walked step allows (candidates for ledges and cliff faces); %d of them on the trail" % (
        len(climbs), report["climbs"]["on_the_trail"]))
    add("  why: %s" % ", ".join("%s %d" % kv for kv in report["climbs"]["by_why"].items()))
    add("  (forced: nothing in the text or the map says why the exit is steep; what forces it is named)")
    for climb in climbs[:25]:
        add("  %5.1f (limit %.1f) %-28s over %-28s at (%d, %d) %s%s" % (climb["drop"], climb["limit"], climb["upper_name"][:28],
                                                                    climb["lower_name"][:28], climb["at"][0], climb["at"][1], climb["why"],
                                                                    ", on the trail" if climb["road"] else ""))
    if len(climbs) > 25:
        add("  ... and %d more, all in relief.json (`climbs`)" % (len(climbs) - 25))
    add("")
    add("DISAGREEMENTS between the three contexts (text | zone | heightmap); flags of the rooms: %s" % report["flags"]["rooms"])
    add("  heightmap-off (text and zone against the heightmap) is expected here and only counted.")
    add("  The 20 strongest of the others (marked x on map-classes.png):")
    for row in report["flags"]["strongest"][:20]:
        room = rooms[row["room"]]
        add("  %-13s %-30s (%d, %d) text p %s %s | zone floor %.0f summit %.0f walk %.0f..%.0f | heightmap p %s | -> %.0f" % (
            row["flag"], room["name"][:30], room["at"][0], room["at"][1], room["text"]["p"], room["text"]["class"], room["zone"]["floor"],
            room["zone"]["summit"], room["zone"]["walk"][0], room["zone"]["walk"][1], room["dem"]["p"], room["height"]))
        add("      \"%s\"" % room["text"]["evidence"][:150])
    add("  exits the text speaks of: %s" % report["exits"])
    add("  The strongest disagreements on exits (the text's sign | the zone's floor step | the heightmap's step):")
    flagged = sorted((e for e in data["exits"] if e["flag"] in ("zone-wrong", "check-reading", "text-zone")), key=lambda e: -e["score"])
    for e in flagged[:max(0, 20 - min(20, len(report["flags"]["strongest"])))]:
        add("  %-13s %-26s -%s-> %-26s text says %-4s | zone %+6.1f | heightmap %+6.1f | solved %+6.1f" % (
            e["flag"], e["said_name"][:26], e["exit"], e["to_name"][:26], e["kind"], e["zone_step"] * (1 if e["said_in"] == e["a"] else -1),
            e["dem_step"] * (1 if e["said_in"] == e["a"] else -1), e["rise"] * (1 if e["said_in"] == e["a"] else -1)))
        add("      \"%s\"" % e["evidence"][:150])
    add("  zone-wrong: the text and the heightmap agree against the zone model. check-reading: the zone and the heightmap")
    add("  agree against the text. text-zone: the text against the zone, the heightmap silent.")
    if notes:
        add("")
        lines.extend(notes.rstrip("\n").split("\n"))
    return "\n".join(lines) + "\n"


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    parser.add_argument("--relief", default=os.path.join(ROOT, "data", "world", "relief.json"))
    parser.add_argument("--charts", default=None)
    parser.add_argument("--docs", nargs="?", const="", default=None,
                        help="also keep the graphs in the repository, each under 500 KB (default folder: <storage>/reports/relief/<area>, tools/store_paths.py)")
    parser.add_argument("--land-from", default=None, help="a dry-run bake's folder (height.bin, world.json): map-land.png and the land's ranges")
    parser.add_argument("--land-report", default=None, help="write the land's ranges here (JSON), or read them for the README when no --land-from is given")
    parser.add_argument("--world", default=os.path.join(ROOT, "data", "world"))
    parser.add_argument("--rounds", default=None, help="the kept rounds (default: data/world/relief/<area>/rounds.json)")
    parser.add_argument("--save-round", default=None, metavar="NAME", help="keep this reading's heights as a round of that name")
    parser.add_argument("--name", default="the relief reading", help="what this reading is called on the profiles")
    parser.add_argument("--panels", default=None)
    parser.add_argument("--left", default=None)
    parser.add_argument("--right", default=None)
    parser.add_argument("--middle", default=None, help="a third folder of pictures, between --left and --right (three labels then)")
    parser.add_argument("--labels", default="TODAY,RELIEF")
    parser.add_argument("--readme", default=None)
    parser.add_argument("--notes", default=None, help="a text file added at the README's end (what looks wrong, by hand)")
    args = parser.parse_args(argv)
    if args.panels:
        made = panels(args.left, args.right, args.panels, args.labels.split(","), args.middle)
        print("%d panels in %s" % (len(made), args.panels))
    wanted = args.charts or args.docs is not None or args.readme or args.save_round or args.land_from
    data = load(args.relief) if wanted else None
    if data is None:
        return 0
    kept = args.rounds or rounds_path(data["area"], args.docs or None)
    if args.save_round:
        save_round(data, args.save_round, kept)
        print("kept %s in %s" % (args.save_round, kept))
    rounds = [(name, heights) for name, heights in load_rounds(kept) if name != args.name]
    land, land_report = None, None
    if args.land_from:
        land, land_report = land_of(data, args.world, args.land_from)
        print("the land: %s" % json.dumps(land_report))
        if args.land_report:
            with open(args.land_report, "w") as handle:
                json.dump(land_report, handle, indent=1)
    elif args.land_report and os.path.exists(args.land_report):
        land_report = load(args.land_report)
    if args.charts:
        made = charts(data, args.charts, rounds, args.name, 1.0, land)
        print("charts in %s: %s" % (args.charts, ", ".join(made)))
    if args.docs is not None:
        folder = args.docs or graphs_folder(data["area"])
        made = charts(data, folder, rounds, args.name, 0.6, land)
        sizes = {name: shrink(os.path.join(folder, name)) for name in made}
        print("permanent graphs in %s: %s" % (folder, ", ".join("%s %d KB" % (name, size // 1000) for name, size in sizes.items())))
    if args.readme:
        with open(args.readme, "w", encoding="utf-8") as handle:
            handle.write(readme(data, land_report, open(args.notes, encoding="utf-8").read() if args.notes else None))
        print("wrote %s" % args.readme)
    return 0


if __name__ == "__main__":
    sys.exit(main())
