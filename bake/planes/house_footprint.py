"""The pad of a house model: the model's drawn footprint over the rooms it stands on (MapRoof.build_turf_model()'s fit) and the level land round it."""
from __future__ import annotations

from bake.planes.building_size import drawn_box, named_fit
from bake.shared.grid import CELL_UNITS as CELL

MARGIN = 1.0


def footprint(rects, size, sides=()):
    w, s, e, n = drawn_box(rects)
    sx, sy, sz = size
    hx = hy = 0.0
    for side in (sides or ("north", "east")):
        facing_ns = side in ("north", "south")
        across, deep = ((e - w), (n - s)) if facing_ns else ((n - s), (e - w))
        scale = named_fit(across, deep, size)
        ex, ey = (sx * scale, sz * scale) if facing_ns else (sz * scale, sx * scale)
        hx, hy = max(hx, ex / 2.0), max(hy, ey / 2.0)
    return ((w + e) / 2.0 / CELL, (s + n) / 2.0 / CELL), (hx, hy)


def ground_houses(inputs):
    """Measured houses on world ground. Keep a stacked or incomplete building out as a whole."""
    rooms = inputs.get("map") or {}
    excluded = set(inputs.get("lifted") or ()) | set(inputs.get("water_of_the_land") or ())
    excluded.update(inputs.get("fixed") or {})
    excluded.update(inputs.get("land_rooms") or {})
    for house in inputs.get("houses") or ():
        if house.get("model") not in inputs.get("foundation_models", ()):
            continue
        members = tuple(map(str, house["rooms"]))
        size = (inputs.get("house_sizes") or {}).get(house["model"])
        if not members or not size or min(size[0], size[2]) <= 0 or excluded.intersection(members):
            continue
        if all(r in rooms and (rooms[r].get("house_floor") or rooms[r].get("terrain") == "INDOORS") for r in members):
            yield house, members, size


def door_levels(inputs, plates, hold, rooms, side_of, door_at):
    """Match the only ordinary entrance of a freestanding house.

    On a stepped terrace use the yard's step. For a house occupying part of
    its own yard read the yard plane at the opening instead of the roof centre.
    Keep the placement input immutable for other stages and cached solves.
    """
    from collections import Counter
    from bake.edges import doorways
    from bake.shared import exit_rule

    spec = inputs.get("levels") or {}
    levels, spaces = spec.get("rooms") or {}, spec.get("spaces") or {}
    counts = Counter(entry["space"] for entry in levels.values())
    thresholds, adjusted = {}, {}
    for house, members, _size in ground_houses(inputs):
        if len(members) != 1:
            continue
        rid, = members
        front = house.get("front") or {}
        side, yard = front.get("dir"), front.get("to")
        if rid in hold or front.get("room") != rid or side not in doorways.COMPASS:
            continue
        if rid not in levels or rid not in rooms or yard not in rooms or rooms[yard].get("terrain") == "INDOORS":
            continue
        home, outside = plates.get(rid, {}), plates.get(yard, {})
        if home.get("kind") != "built" or outside.get("cls") == "water" or outside.get("socket"):
            continue
        if any(levels.get(i, {}).get(k) for i in (rid, yard) for k in ("lift", "storey")):
            continue
        ways = [(d, t, flags) for d, targets, flags in rooms[rid]["exits"] if exit_rule.is_exit(flags) for t in targets]
        if len(ways) != 1 or ways[0][:2] != (side, yard) or set(ways[0][2]).intersection(doorways.NO_WALK):
            continue
        reverse = doorways.COMPASS[(doorways.COMPASS.index(side) + 2) % 4]
        if not any(d == reverse and list(ts) == [rid] and exit_rule.is_exit(flags)
                   and not set(flags).intersection(doorways.NO_WALK) for d, ts, flags in rooms[yard]["exits"]):
            continue
        space = levels[rid]["space"]
        info = spaces.get(space, {})
        plot, land = rooms[rid]["rect"], rooms[yard]["rect"]
        if (counts[space] == 1 and info.get("by") == "room" and info.get("front") == yard
                and info.get("relief_at") and outside.get("kind") == "blob" and yard not in levels):
            x, y = door_at(plot, side)
            w, s, width, depth = land
            if w <= x <= w + width and s <= y <= s + depth:
                spot = ((x - w - width / 2) * CELL, (y - s - depth / 2) * CELL)
                adjusted[space] = dict(info, relief_at=spot)
        elif (outside.get("kind") == "built" and home.get("terrace") and home["terrace"] == outside.get("terrace")
              and levels.get(yard, {}).get("space") == space):
            shared = side_of(plot, land)
            if shared and shared[0] == side[0] and home.get("step", 0) != outside.get("step", 0):
                thresholds[rid] = yard
    return (dict(spec, spaces={**spaces, **adjusted}) if adjusted else spec), thresholds


def hold_foundations(inputs, plates, heights, box, fine, protected, max_change):
    """Hold only unclaimed samples contributing to the fitted, level building.

    A grass or wall sample just *outside* a plot still contributes to the land
    interpolated under it. A neighbouring walk, water or another stand wins.
    Two different floor requests at a shared point leave the existing grade.
    """
    from bake.inputs import rect_points

    rects = {str(r["id"]): r["rect"] for r in inputs.get("specs", ())}
    requested = {}
    report = {"plots": 0, "protected": 0, "conflicts": 0, "changed": 0, "steep": []}
    for house, members, size in ground_houses(inputs):
        if any(i not in rects or i not in heights or plates.get(i, {}).get("kind") != "built"
               or "floor" not in heights[i] or "under_water" in heights[i]
               or heights[i].get("storey") or heights[i].get("stand") is not None
               or "water" in plates[i] for i in members):
            continue
        levels = {heights[i]["floor"] for i in members}
        if len(levels) != 1:
            continue
        level, = levels
        side = (house.get("front") or {}).get("dir")
        plots = [rects[i] for i in members]
        (cx, cy), (hx, hy) = footprint([(x, y, x + w, y + h) for x, y, w, h in plots], size, (side,) if side else ())
        # Clip each room separately so a courtyard or an L-shaped recess stays open.
        points = set()
        for x, y, w, h in plots:
            left, right = max(x, cx - hx / CELL), min(x + w, cx + hx / CELL)
            bottom, top = max(y, cy - hy / CELL), min(y + h, cy + hy / CELL)
            if right <= left or top <= bottom:
                continue
            x0, x1, y0, y1 = rect_points.edge_points((left, bottom, right - left, top - bottom), box)
            points.update((j, i) for j in range(y0, y1) for i in range(x0, x1))
        report["plots"] += 1
        free = {pt for pt in points if not any(mask[pt] for mask in protected)}
        report["protected"] += len(points) - len(free)
        if any(abs(float(fine[pt]) - level) > max_change for pt in free):
            report["steep"].append(members[0])
            continue
        for pt in free:
            if requested.setdefault(pt, level) != level:
                requested[pt] = None
    for pt, level in requested.items():
        if level is None:
            report["conflicts"] += 1
        elif abs(float(fine[pt]) - level) > .001:
            fine[pt] = level
            report["changed"] += 1
    return report
