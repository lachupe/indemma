"""Who stands beside a room's side where the client DRAWS it (route A of the land faces, 2026-11-29; the user on the Crack valley
trial: rooms with "lots of cracks and crevices so there was almost no place to stand").

The land readings that shape a room's sides (bake/surface/land_compile.py: the crest bodies, the per-room edges and their neighbour `nb`)
and the edge table's pairing (the GDScript edge ways, deleted) once read the rooms at their MMapper cells: a room the hand layout moved
kept its faces at its old place and toward its old neighbours, and a narrow room squeezed beside a wide one found "nothing across".
The drawn layout is the one the bake stamps (found.json's `bake`: positions and rects, bake/inputs/spaces.py client_spaces(), the cores of
heights.json; bake/tools/ground_census.py walks the same): a room stands over its rectangle (west, south, width, height in cells, a cell c
spanning c - 0.5 .. c + 0.5) on its storey z, and the rooms beside its side `letter` are those whose rectangles touch that side line
with some length in common (several where narrow rooms share one wide side).

    layout = DrawnLayout(cells, rects)       # cells {id: (x, y, z)} drawn, rects {id: (w, s, ww, hh)} where not the cell
    layout.beside(id, "e")                   # [ids] touching the east side, the longest shared length first
    layout.cell(id)                          # (x, y, z): the drawn cell (the one holding the rectangle's middle)
    drawn_of(map_rooms, positions, rects)    # a DrawnLayout of world_bake's rooms ({id: {"x", "y", "z"}}) and client_spaces()'s answers

census() counts on a world folder what this rule forbids (bake/tools/land_faces_census.py)."""
from __future__ import annotations

import collections
import math

from bake.shared import vocab
from bake.shared.meet import on_one_line

LETTER = vocab.letters(4)       # {"north": "n", ...}: directions.json's (bake/shared/vocab.py)
SHARED_LEAST = 0.07
EPS = 1e-6


def _cells_of(rect):
    """The cells (x, y) a rectangle lies over (bake/surface_outputs.rect_cells(), restated: no numpy import for the land tools)."""
    w, s, ww, hh = rect
    xs = range(int(math.ceil(w - 0.5 + EPS)), int(math.floor(w + ww + 0.5 - EPS)) + 1)
    ys = range(int(math.ceil(s - 0.5 + EPS)), int(math.floor(s + hh + 0.5 - EPS)) + 1)
    return [(x, y) for x in xs for y in ys]


class DrawnLayout:
    """The rooms where the client draws them (see the module text). Ids are kept as given (str in the bake, int in the land tools)."""

    def __init__(self, cells, rects=None, frames=None):
        self._cells = dict(cells)
        self._rects = {k: tuple(float(v) for v in r[:4]) for k, r in (rects or {}).items() if k in self._cells}
        self._frames = {k: f for k, f in (frames or {}).items() if k in self._cells and f}
        self._at = collections.defaultdict(list)
        for k in sorted(self._cells, key=str):
            z = self._cells[k][2]
            for c in _cells_of(self.rect(k)):
                self._at[(c[0], c[1], z, self.frame(k))].append(k)

    def frame(self, k):
        """The frame room k is drawn in: "" the world's land, else its local space's id (a space's rooms stand on MMapper's cells
        inside their own frame and touch only each other)."""
        return self._frames.get(k, "")

    def __contains__(self, k):
        return k in self._cells

    def ids(self):
        return list(self._cells)

    def cell(self, k):
        """The drawn cell (x, y, z) of room k (the cell holding its rectangle's middle), or None."""
        c = self._cells.get(k)
        if c is None:
            return None
        if k not in self._rects:
            return tuple(c)
        w, s, ww, hh = self._rects[k]
        return (math.floor(w + ww / 2.0 + 0.5), math.floor(s + hh / 2.0 + 0.5), c[2])

    def rect(self, k):
        """Room k's rectangle (west, south, width, height in cells): the client's, else its drawn cell."""
        if k in self._rects:
            return self._rects[k]
        x, y, _z = self._cells[k]
        return (x - 0.5, y - 0.5, 1.0, 1.0)

    def with_ids(self, convert):
        """The same layout with every id passed through `convert` (int for the land tools, whose rooms are keyed by int)."""
        return DrawnLayout({convert(k): v for k, v in self._cells.items()}, {convert(k): v for k, v in self._rects.items()},
                           {convert(k): v for k, v in self._frames.items()})

    def at_cell(self, x, y, z, frame=""):
        """The rooms whose rectangles lie over cell (x, y) on storey z of `frame` ("" the world's land)."""
        return list(self._at.get((x, y, z, frame), ()))

    def beside(self, k, letter):
        """[ids] of the rooms on k's storey whose rectangles touch k's side `letter` (n e s w) along some length, the longest shared
        length first, then by id. A rectangle overlapping k's (a house miniature standing inside its front room's cell) is no
        neighbour."""
        if k not in self._cells:
            return []
        w, s, ww, hh = self.rect(k)
        z, frame = self._cells[k][2], self.frame(k)
        line = {"e": w + ww, "w": w, "n": s + hh, "s": s}[letter]
        seen, found = set(), []
        span = (line - 0.5, s - 0.5, 1.0, hh + 1.0) if letter in "ew" else (w - 0.5, line - 0.5, ww + 1.0, 1.0)
        for cx, cy in _cells_of(span):
            for j in self._at.get((cx, cy, z, frame), ()):
                if j == k or j in seen:
                    continue
                seen.add(j)
                ow, os_, oww, ohh = self.rect(j)
                if letter in "ew":
                    face = ow if letter == "e" else ow + oww
                    shared = min(s + hh, os_ + ohh) - max(s, os_)
                    beyond = (ow + oww / 2.0 - line) * (1 if letter == "e" else -1)
                else:
                    face = os_ if letter == "n" else os_ + ohh
                    shared = min(w + ww, ow + oww) - max(w, ow)
                    beyond = (os_ + ohh / 2.0 - line) * (1 if letter == "n" else -1)
                if on_one_line(face, line) and shared > SHARED_LEAST and beyond > 0:
                    found.append((-round(shared, 6), str(j), j))
        return [j for _a, _b, j in sorted(found)]


def across(e):
    """The room across an edge-table record's face a (edges.json): its `b`, else the room drawn against a one-faced side whose own face
    is another record's (`beside`, EdgeWay.beside), else "" (nobody is drawn there). The one reading of "who is across" for the bake's
    side passes (bake/side_pieces/side_compose.py faces_of(), bake/coarse_plan/coarse_bodies.py segments())."""
    return e.get("b") or e.get("beside") or ""


def drawn_of(rooms, positions=None, rects=None, left_out=()):
    """A DrawnLayout of the world's rooms: `rooms` {id: {"x", "y", "z"}} on MMapper's cells (world_bake's read_map()), `positions`
    {id: (x, y, z)} and `rects` {id: rect} the client's (bake/inputs/spaces.py client_spaces()); `left_out` {room: space id} the rooms of the
    local spaces, which stand on their MMapper cells in their own frame (DrawnLayout.frame()), never beside a room of the world's land."""
    positions, rects = positions or {}, rects or {}
    left_out = left_out if isinstance(left_out, dict) else {k: "space" for k in left_out}
    cells = {}
    for k, r in rooms.items():
        if r.get("x") is None:
            continue
        cells[k] = (r["x"], r["y"], r["z"]) if k in left_out else tuple(positions.get(k) or (r["x"], r["y"], r["z"]))
    return DrawnLayout(cells, {k: v for k, v in rects.items() if k in cells and k not in left_out}, left_out)


def read_drawn(map_path=None, found_path=None, given=None, allow_stale=True, rooms=None):
    """(DrawnLayout, map rooms) of the map and found.json's `bake` section (or `given`, a `found bake-input` file: world_bake's
    --spaces), ids as str (the bake's view): what the bake stamps."""
    from bake.shared import paths as store_paths
    from bake.shared.mapxml import read_map
    from bake.inputs.spaces import FOUND_PATH, client_spaces
    map_path = map_path or store_paths.map_path()
    rooms = read_map(map_path) if rooms is None else rooms
    spaces, positions, rects = client_spaces(map_path, given, rooms, found_path or FOUND_PATH, allow_stale, {})
    left_out = {}
    for sid, space in sorted((spaces or {}).items()):
        left_out.update({k: str(sid) for k in space["rooms"]})
    return drawn_of(rooms, positions, rects, left_out), rooms


# ---------------------------------------------------------------------------------------------------------------- the census
def census(layout, edges=(), room_land=None, crests=()):
    """{name: [rows]} of what the drawn rule forbids, on a world folder's files (bake/tools/land_faces_census.py):
      touched_alone   a closed side of the edge table (edges.json: kind closed, one face, no `beside`) that a drawn room touches: a
                      side with "nothing across" although a room lies beside it (sides.json makes it a crevice or a cliff face)
      nb_off          a closed side of room_land.json's edges whose neighbour `nb` does not touch that side where the rooms are drawn
                      (a face or a smooth join toward a room the hand moved away), or an `open`/`wall` side ("no neighbour") a drawn
                      room touches
      crest_at        a crest member whose `at` is not its drawn cell (its faces were read at its old place)
    `edges` the edge table's records, `room_land` its `rooms` rows, `crests` landform_groups.json's `crest`."""
    out = {"touched_alone": [], "nb_off": [], "crest_at": []}       # (rooms of the world's land: a space's own frame is not read)
    for e in edges:
        letter = LETTER.get(e.get("dir_a") or "")
        if e.get("kind") != "closed" or e.get("b") or e.get("beside") or not letter:
            continue
        a = str(e.get("a"))
        if a not in layout or layout.frame(a):
            continue                    # (the world's land only: a local space's rooms are drawn in their own frame)
        near = layout.beside(a, letter)
        if near:
            out["touched_alone"].append({"room": a, "side": letter, "beside": near})
    for k, row in sorted((room_land or {}).items(), key=lambda kv: int(kv[0]) if str(kv[0]).isdigit() else 0):
        if k not in layout or layout.frame(k):
            continue
        for letter, e in sorted((row.get("edges") or {}).items()):
            if e.get("edge") == "walk":
                continue
            near = layout.beside(k, letter)
            nb = e.get("nb")
            if nb is not None and str(nb) not in {str(j) for j in near}:
                out["nb_off"].append({"room": k, "side": letter, "nb": str(nb), "beside": near})
            elif nb is None and near:
                out["nb_off"].append({"room": k, "side": letter, "nb": None, "beside": near})
    for c in crests or ():
        for k, row in sorted((c.get("rooms") or {}).items()):
            at, drawn = row.get("at"), layout.cell(str(k))
            if at is not None and drawn is not None and (int(at[0]), int(at[1])) != tuple(drawn[:2]):
                out["crest_at"].append({"room": str(k), "at": at, "drawn": list(drawn[:2])})
    return out
