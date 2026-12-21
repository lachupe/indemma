"""A gem's optional outline of bed cells (`bed_cells` on its hand row): the whole cells its model really stands on, where they are not the full
rectangle of its bounding box. The Old Castle of the Lone-lands needs it (the user's picture, its gate on the line of 5049): its back rows reach a
column its front row does not, and that front corner is another room's (Plains 5074). A row without the list behaves as it always did.

`cells` stays the row's anchor (its centre, its span, what the sides read). The list holds every cell of `cells` and the ones past it. A cell of the
bed's box that the list leaves out is a notch: the bed's plate and the land held for it stop there, and a foreign room may stand in it. A foreign
room in a listed cell is still refused (R4, socket_fit.pre()), and a bed reaching past the list's own box too."""
from __future__ import annotations

import numpy as np


def given(row):
    """The socket's field for a row with the list, else nothing (a row without it keeps its record as it was)."""
    return {"bed_cells": [(int(c[0]), int(c[1])) for c in row["bed_cells"]]} if row.get("bed_cells") else {}


def box_of(cells):
    """(west, south, east, north) whole cells of a list of cells."""
    xs, ys = [c[0] for c in cells], [c[1] for c in cells]
    return min(xs), min(ys), max(xs), max(ys)


def stray(s, reach, cells):
    """The cells the bed reaches that are not its own: past `cells`, or with a list only past the list's own box (the rest are notches)."""
    listed = s.get("bed_cells")
    if not listed:
        return sorted(reach - cells)
    w, so, e, n = box_of(listed)
    return sorted(c for c in reach - set(listed) if not (w <= c[0] <= e and so <= c[1] <= n))


def span_of(s):
    if not s.get("bed_cells"):
        return s["span"]
    west, south, east, north = box_of(s["bed_cells"])
    return east - west + 1, north - south + 1


def room_of(s, share, cell, border):
    """The room (units, east and north) the cells give a bed less its border and its `offset`. With a list, twice the least distance from the
    bed's centre to the list's box on each axis, at the share."""
    ox, oy = s.get("offset", (0.0, 0.0))
    if not s.get("bed_cells"):
        return share * s["span"][0] * cell - 2.0 * border - 2.0 * abs(ox), share * s["span"][1] * cell - 2.0 * border - 2.0 * abs(oy)
    w, so, e, n = box_of(s["bed_cells"])
    cx = sum(c[0] for c in s["cells"]) / len(s["cells"]) + ox / cell
    cy = sum(c[1] for c in s["cells"]) / len(s["cells"]) + oy / cell
    return (share * 2.0 * min(cx - (w - 0.5), e + 0.5 - cx) * cell - 2.0 * border,
            share * 2.0 * min(cy - (so - 0.5), n + 0.5 - cy) * cell - 2.0 * border)


def row_fields(s, centre, box, cell):
    """The laid row's `bed_cells` and `notches` ([west, south, east, north] in cells), {} for a row without a list."""
    listed = s.get("bed_cells")
    if not listed:
        return {}
    from bake.sockets import socket_fit
    reach = socket_fit.covered_cells(centre[0] - box[0] / cell, centre[1] - box[1] / cell, centre[0] + box[0] / cell, centre[1] + box[1] / cell)
    return {"bed_cells": [list(c) for c in listed],
            "notches": [[c[0] - 0.5, c[1] - 0.5, c[0] + 0.5, c[1] + 0.5] for c in sorted(reach - set(listed))]}


def in_notch(notches, x, y):
    """A bool mask of the points (x, y, in cells) inside any notch."""
    out = np.zeros(np.shape(x), dtype=bool)
    for w, so, e, n in notches:
        out |= (x >= w) & (x <= e) & (y >= so) & (y <= n)
    return out


def keep(row, inside, ex, ey, cell):
    """`inside` less the row's notches; `ex`, `ey` the points east and north of the gem's own frame (bed_points(), verify.under_bed())."""
    if row.get("waterway"):
        from bake.sockets.waterway import nearest
        spec = row["waterway"]
        distance, _ = nearest(spec, ex, ey)
        inside = inside & (distance > spec["width"] / 2)
    notches = row.get("notches")
    if not notches:
        return inside
    a = np.radians(float(row.get("turn", 0.0)))
    x = float(row["centre"][0]) + (np.cos(a) * ex - np.sin(a) * ey) / cell
    y = float(row["centre"][1]) + (np.sin(a) * ex + np.cos(a) * ey) / cell
    return inside & ~in_notch(notches, x, y)


def with_notches(plate, row):
    """A bed's plate carrying its row's notches (carve() reads them)."""
    if row.get("waterway"):
        plate["waterway"] = row["waterway"]
    if row.get("notches"):
        plate["notches"] = row["notches"]
    return plate


def carve(p, dx, dy, sd, cell):
    """The signed distance `sd` of a socket plate with its notches cut out; the plate unchanged without any. `dx`, `dy` units from its middle."""
    if p.get("waterway"):
        from bake.sockets.waterway import nearest
        distance, _ = nearest(p["waterway"], np.asarray(dx), np.asarray(dy))
        sd = np.maximum(sd, p["waterway"]["width"] / 2 - distance)
    notches = p.get("notches")
    if not notches:
        return sd
    x, y = p["cx"] + np.asarray(dx) / cell, p["cy"] + np.asarray(dy) / cell
    for w, so, e, n in notches:
        qx = np.maximum(w - x, x - e) * cell
        qy = np.maximum(so - y, y - n) * cell
        inside_notch = np.hypot(np.maximum(qx, 0), np.maximum(qy, 0)) + np.minimum(np.maximum(qx, qy), 0)
        sd = np.maximum(sd, -inside_notch)
    return sd


def threshold(cells, point, normal):
    axis = int(abs(normal[1]) > 0.999)
    if abs(normal[axis]) < 0.999:
        return point
    across = 1 - axis
    sign = 1 if normal[axis] > 0 else -1
    ends = [sign * c[axis] + 0.5 for c in cells if abs(c[across] - point[across]) <= 0.5]
    if not ends or sign * point[axis] <= max(ends):
        return point
    result = list(point)
    result[axis] = sign * max(ends)
    return tuple(result)
