import collections
import math


class RectIndex:
    """Which rooms' rects hold a place: buckets by the cell a rect covers."""

    def __init__(self, rooms):
        self.rooms = rooms
        self.cells = collections.defaultdict(list)
        for i, r in rooms.items():
            w, s, ww, hh = r["rect"]
            for cx in range(int(math.floor(w + 0.5 + 1e-9)), int(math.ceil(w + ww - 0.5 - 1e-9)) + 1):
                for cy in range(int(math.floor(s + 0.5 + 1e-9)), int(math.ceil(s + hh - 0.5 - 1e-9)) + 1):
                    self.cells[(cx, cy)].append(i)

    def at(self, x, y, skip=None):
        """The smallest rect holding (x, y) cells, not `skip`."""
        best = None
        key = (int(math.floor(x + 0.5)), int(math.floor(y + 0.5)))
        for i in self.cells.get(key, ()):
            if i == skip:
                continue
            r = self.rooms[i]
            w, s, ww, hh = r["rect"]
            if w - 1e-6 <= x <= w + ww + 1e-6 and s - 1e-6 <= y <= s + hh + 1e-6:
                if best is None or ww * hh < best["rect"][2] * best["rect"][3]:
                    best = r
        return best

    def near(self, x, y, reach=1):
        out = []
        cx, cy = int(math.floor(x + 0.5)), int(math.floor(y + 0.5))
        for dx in range(-reach, reach + 1):
            for dy in range(-reach, reach + 1):
                out.extend(self.cells.get((cx + dx, cy + dy), ()))
        return sorted(set(out), key=int)
