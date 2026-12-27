from bake.coarse_plan import plan_world as pw
from bake.shared import grid, side_key
from bake.shared import relief_height as rm

NONE = 0
GAP_MOST = 1e-4


def faces_of(rooms, edges, lift=0.0):
    found = {}
    for e in edges:
        stretch = pw.stretch_of(rooms, e)
        if stretch is None:
            continue
        a_side = e.get("dir_a")
        for room, side in ((e.get("a"), a_side), (e.get("b"), e.get("dir_b") or pw.OPPOSITE.get(a_side))):
            if room not in rooms or side not in pw.SIDES:
                continue
            p, q = sorted(pw.corners_of(rooms[room], side))
            along = 0 if side in ("north", "south") else 1
            start, end = ((s[along] - p[along]) / (q[along] - p[along]) for s in stretch)
            face = found.setdefault("%s:%s" % (room, side), [float(rooms[room].get("floor") or 0.0) + lift, []])
            face[1].append((e["key"], start, end))
    return found


def reach_of(profile, floor):
    reach = 0.0
    for storey, z, h in sorted(profile, key=lambda c: c[0] * grid.LEVEL_HEIGHT + c[1] / 100.0):
        low = storey * grid.LEVEL_HEIGHT + z / 100.0 - floor
        if low <= reach + rm.WALL_STANDS_FROM:
            reach = max(reach, low + h / 100.0)
    return reach


def covers(rows, mirrored, gates):
    covered = []
    for spans, start, end in rows:
        first, last = spans[0]["from"], spans[-1]["to"]
        for span in spans:
            shares = [(span[b] - first) / (last - first) for b in ("from", "to")]
            low, high = sorted((end - s * (end - start)) if mirrored else (start + s * (end - start)) for s in shares)
            if high <= 0.0 or low >= 1.0:
                continue
            if span["kind"] != "wall" and not (gates and span["kind"] == "gate"):
                return False
            covered.append((low, high))
    reached = 0.0
    for low, high in sorted(covered):
        if low > reached + GAP_MOST / grid.CELL_UNITS:
            return False
        reached = max(reached, high)
    return reached >= 1.0 - GAP_MOST / grid.CELL_UNITS


def table(faces, edges, index, inside):
    numbers = {key: i for i, key in enumerate(edges)}

    def wall(key):
        i = numbers.get(key)
        layout = -1 if i is None else index["walls"][i]
        return None if layout < 0 else index["layouts"][layout]

    found = {}
    for face, (floor, rows) in sorted(faces.items()):
        room, side = face.split(":")
        line = "%s|" % face
        own = [line] if line in numbers else sorted({key for key, _, _ in rows if not side_key.is_rest(key)})
        walls = [wall(key) for key in own]
        stood = [w for w in walls if w is not None]
        if not stood:
            continue
        reach = min(reach_of(profile, floor) for _, profile in stood)
        if reach <= rm.WALL_STANDS_FROM:
            continue
        whole = [r for r in rows if r[0] in own and min(r[1], r[2]) <= GAP_MOST and max(r[1], r[2]) >= 1.0 - GAP_MOST]
        along = [(index["shapes"][wall(key)[0]], start, end) for key, start, end in (whole[:1] or sorted(set(rows))) if wall(key) is not None]
        mirrored = side in ("east", "south")
        held = NONE
        if len(stood) == len(walls) and not any(key in inside for key in own):
            held = rm.WALL if covers(along, mirrored, False) else rm.WALL_OR_GATE if covers(along, mirrored, True) else NONE
        found[face] = [int(round(reach * 100)), held]
    return found
