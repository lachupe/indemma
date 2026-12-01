"""What anything placed in a cave asks of it, in plan units (x east, y north): is this point in the hollow, where is the wall on a side,
where does a door sit, where may a prop stand. One answer for props, doors and ways, from the storey's field."""
from __future__ import annotations

import numpy as np

from bake.cave_shell import mesh
from bake.cave_shell.field import segment

SIDES = {"n": (0, 1), "e": (1, 0), "s": (0, -1), "w": (-1, 0)}
WAY_HALF = 1.0        # half a walking line's width (ActiveArea.WAY_HALF)
STAND = 2.0           # the room's middle kept clear for the figures
RAY_STEP = 0.2
WALL_PAST = 3.0       # units past the room's side a wall still counts as this room's


class CaveQuery:
    def __init__(self, field):
        self.field = field
        self.rooms = field.place.rooms

    def depth(self, x, y):
        """Units into the hollow (negative: in the rock)."""
        return -float(self.field(np.array([x], float), np.array([y], float))[0])

    def inside(self, x, y, margin=0.0):
        return self.depth(x, y) >= margin

    def floor_at(self, x, y):
        return float(mesh.heights(self.field, np.array([x], float), np.array([y], float))[0][0])

    def ceiling_at(self, x, y):
        return float(mesh.heights(self.field, np.array([x], float), np.array([y], float))[1][0])

    def walking(self, x, y):
        """Whether the figures walk here: on a walking line or a room's middle. The rest of the hollow is only seen."""
        px, py = np.array([x], float), np.array([y], float)
        if any(float(segment(px, py, *line)[0]) <= WAY_HALF for line in self.field.lines):
            return True
        return any(np.hypot(x - r.centre[0], y - r.centre[1]) <= STAND for r in self.field.members)

    def facing(self, x, y):
        """The unit plan direction from the wall into the hollow at (x, y)."""
        e = 0.05
        gx = self.depth(x + e, y) - self.depth(x - e, y)
        gy = self.depth(x, y + e) - self.depth(x, y - e)
        size = max(np.hypot(gx, gy), 1e-9)
        return gx / size, gy / size

    def wall_spot(self, room, side, along=0.0):
        """The wall on `side` ("n", "e", "s", "w") of `room`, `along` (-1 to 1) across it: {x, y, facing, floor, ceiling}. None where no wall
        stands there: a way or a vast hollow runs on."""
        r = self.rooms[room]
        (cx, cy), (hx, hy) = r.centre, r.half
        dx, dy = SIDES[side]
        x, y = cx + dy * along * hx * 0.8, cy + dx * along * hy * 0.8
        if not self.inside(x, y):
            for t in np.arange(0.0, 1.0, 0.05):       # the hollow is narrower than the room here: start on the line from its middle
                x2, y2 = cx + (x - cx) * (1 - t), cy + (y - cy) * (1 - t)
                if self.inside(x2, y2):
                    x, y = x2, y2
                    break
            else:
                return None
        limit = (hx if dx else hy) + WALL_PAST
        travelled = 0.0
        while travelled < limit:
            nx, ny = x + dx * RAY_STEP, y + dy * RAY_STEP
            if not self.inside(nx, ny):
                low, high = 0.0, RAY_STEP
                for _ in range(12):
                    mid = (low + high) / 2
                    if self.inside(x + dx * mid, y + dy * mid):
                        low = mid
                    else:
                        high = mid
                wx, wy = x + dx * low, y + dy * low
                return {"x": wx, "y": wy, "facing": self.facing(wx - dx * 0.2, wy - dy * 0.2),
                        "floor": self.floor_at(wx, wy), "ceiling": self.ceiling_at(wx, wy)}
            x, y = nx, ny
            travelled += RAY_STEP
        return None

    def door_seat(self, room, side):
        """Where a way out of `room` through `side` passes its side line: {x, y, facing, width, floor, ceiling}; None where no way is."""
        r = self.rooms[room]
        (cx, cy), (hx, hy) = r.centre, r.half
        dx, dy = SIDES[side]
        best = None
        for line in self.field.lines:
            for ax, ay, bx, by in (line, (line[2], line[3], line[0], line[1])):
                if abs(ax - cx) > hx + 1e-6 or abs(ay - cy) > hy + 1e-6:
                    continue
                if (bx - ax) * dx + (by - ay) * dy <= 1e-6 or abs((bx - ax) * dy) + abs((by - ay) * dx) > 1e-6:
                    continue
                reach = (cx + dx * hx - ax) / (bx - ax) if dx else (cy + dy * hy - ay) / (by - ay)
                if -1e-6 <= reach <= 1 + 1e-6:
                    best = (ax + (bx - ax) * reach, ay + (by - ay) * reach)
        if best is None:
            return None
        x, y = best
        width = 0.0
        for sign in (1, -1):
            run = 0.0
            while run < 24.0 and self.inside(x + sign * dy * run, y + sign * dx * run):
                run += RAY_STEP
            width += run
        return {"x": x, "y": y, "facing": (-dx, -dy), "width": width, "floor": self.floor_at(x, y), "ceiling": self.ceiling_at(x, y)}

    def free_spots(self, room, radius, taken=()):
        """Points of `room` where a prop `radius` round stands clear of the rock, the walking lines and `taken` [(x, y, r)], nearest the wall first."""
        r = self.rooms[room]
        (cx, cy), (hx, hy) = r.centre, r.half
        xs, ys = np.meshgrid(np.arange(cx - hx, cx + hx + 0.5, 0.5), np.arange(cy - hy, cy + hy + 0.5, 0.5))
        depth = -self.field(xs, ys)
        keep = depth >= radius
        for line in self.field.lines:
            keep &= segment(xs, ys, *line) > WAY_HALF + radius
        keep &= np.hypot(xs - cx, ys - cy) > STAND + radius
        for x, y, other in taken:
            keep &= np.hypot(xs - x, ys - y) > radius + other
        order = np.argsort(depth[keep], kind="stable")
        return list(zip(xs[keep][order].tolist(), ys[keep][order].tolist()))
