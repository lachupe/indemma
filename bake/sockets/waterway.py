"""Channels through composed places, in the same east/north metres as their gate parts."""
import numpy as np

from bake.shared import grid, land_mask


def nearest(spec, x, y):
    distance = np.full(np.broadcast(x, y).shape, np.inf)
    segment = np.zeros_like(distance, dtype=int)
    for i, ((ax, ay), (bx, by)) in enumerate(zip(spec["path"], spec["path"][1:])):
        dx, dy = bx - ax, by - ay
        t = np.clip(((x - ax) * dx + (y - ay) * dy) / (dx * dx + dy * dy), 0, 1)
        here = np.hypot(x - ax - t * dx, y - ay - t * dy)
        segment = np.where(here < distance, i, segment)
        distance = np.minimum(distance, here)
    return distance, segment


def join(row, box, height, labels, reaches, reach_of):
    spec = row["waterway"]
    entry, exit_ = spec["gates"]
    start, end = (reach_of[spec[k]] for k in ("inlet", "outlet"))
    high, low = (reaches[k]["level"] for k in (start, end))
    if high < low:
        raise ValueError(f'{row["id"]} would flow uphill')
    path = np.array(spec["path"], dtype=float)
    radius = spec["width"] / 2
    centre = np.asarray(row["centre"])
    cell = grid.CELL_UNITS
    west, south = centre + (path.min(axis=0) - radius) / cell
    width, depth = (np.ptp(path, axis=0) + 2 * radius) / cell
    i0, i1, j0, j1 = grid.fine_points((west, south, width, depth), box)
    x = (grid.east_cells(box, np.arange(i0, i1)) - centre[0]) * cell
    y = (grid.north_cells(box, np.arange(j0, j1)) - centre[1]) * cell
    distance, segment = nearest(spec, x[None, :], y[:, None])
    wet = distance <= radius
    tag = labels[j0:j1, i0:i1]
    bed = height[j0:j1, i0:i1]
    for k, point in ((start, path[0]), (end, path[-1])):
        contact = np.hypot(x[None, :] - point[0], y[:, None] - point[1]) <= radius
        if not np.any(contact & (tag == k + 1)):
            raise ValueError(f'{row["id"]} channel misses reach {k + 1}')
    if np.any(wet & ~np.isin(tag, [0, start + 1, end + 1])):
        raise ValueError(f'{row["id"]} channel touches unrelated water')
    cut = wet & (tag == 0)
    for i, delta in enumerate(np.diff(path, axis=0)):
        mask = cut & (segment == i)
        if not mask.any():
            continue
        if i < entry or i >= exit_:
            k = start if i < entry else end
        else:
            k = len(reaches)
            level = high + (low - high) * (i - entry + 1) / (exit_ - entry + 1)
            reaches.append({"level": level, "rooms": [], "kind": "course", "course": row["id"],
                            "flow": delta / np.linalg.norm(delta), "key": f'c{row["id"]}.{i}'})
        tag[mask] = k + 1
    floor = np.array([np.inf] + [r["level"] - 0.65 for r in reaches])
    land_mask.write(height, np.minimum(bed, floor[tag]), mask=cut, win=(j0, j1, i0, i1), keep=~cut)
    gates = {tuple(spec["path"][entry]): high, tuple(spec["path"][exit_]): low}
    row["parts"] = [dict(p, rise=float(gates[tuple(p["at"])]) - row["level"] - 0.12)
                    if tuple(p["at"]) in gates else p for p in row["parts"]]
