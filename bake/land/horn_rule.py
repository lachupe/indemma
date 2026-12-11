import numpy as np

from bake.planes.face_angles import ANGLE_EARTH
from bake.planes.face_parts import BED, WALL
from bake.shared.grid import CELL_UNITS as UNITS

CREST_HALF = 1.0


def arete_heights(arete, floors):
    """An arete's points [(x, y, h)] with the last point's null height the floor of its `ends_on` room (`floors` {room id: floor}), else
    the last height it states (a flat end, never a rise)."""
    pts = [list(p) for p in arete["points"]]
    if pts[-1][2] is None:
        end = (floors or {}).get(str(arete.get("ends_on")))
        pts[-1][2] = float(end) if end is not None else float(pts[-2][2])
    return [(float(x), float(y), float(h)) for x, y, h in pts]


def horn_face_angle(row, px, py):
    """The horn's face angle at cell places: its `face_angle`, or a `faces` override (a compass word: north, east, south, west) for the
    places within 45 degrees of that bearing from the summit (the great south face steeper than the north, Fable R2)."""
    ang = np.full(np.shape(px), float(row.get("face_angle") or ANGLE_EARTH))
    x0, y0 = row["at"]
    bearing = np.degrees(np.arctan2(np.asarray(py) - y0, np.asarray(px) - x0)) % 360.0
    for word, deg in (row.get("faces") or {}).items():
        toward = {"east": 0.0, "north": 90.0, "west": 180.0, "south": 270.0}[word]
        gap = np.abs((bearing - toward + 180.0) % 360.0 - 180.0)
        ang = np.where(gap <= 45.0, float(deg), ang)
    return ang


def horn(px, py, row, floors=None):
    """A hand horn (data/overlays/land_hand.json `horns`, bake/land/horns.py) at cell places (px, py; arrays): (envelope, parts, o). Each
    arete is a crest along its points, falling from the summit along its long profile (a knee where the profile flattens); at o units off
    its line the land stands its profile less the face's fall (the horn's angle, or its per-face override): the max over the aretes, and
    over the seat (a flat top `radius` cells round its point at its height, its edge falling at the same angle). Parts: BED on the knife
    edge (CREST_HALF either side of a line) and the seat, WALL on the faces. `o` the units to the nearest arete line or the seat's edge
    (0 inside it), for the carving that may only cut gullies into the faces (bake/land/horns.py lay())."""
    px, py = np.asarray(px, np.float64), np.asarray(py, np.float64)
    tan = np.tan(np.radians(horn_face_angle(row, px, py)))
    env = np.full(px.shape, -np.inf)
    near = np.full(px.shape, np.inf)
    for arete in row.get("aretes") or ():
        pts = arete_heights(arete, floors)
        for (ax, ay, ah), (bx, by, bh) in zip(pts, pts[1:]):
            vx, vy = bx - ax, by - ay
            ll = max(vx * vx + vy * vy, 1e-12)
            t = np.clip(((px - ax) * vx + (py - ay) * vy) / ll, 0.0, 1.0)
            o = np.hypot(px - (ax + t * vx), py - (ay + t * vy)) * UNITS
            env = np.maximum(env, ah + (bh - ah) * t - np.maximum(o - CREST_HALF, 0.0) * tan)
            near = np.minimum(near, o)
    x0, y0 = row["at"]
    o = np.maximum(np.hypot(px - x0, py - y0) * UNITS - 2.0 * CREST_HALF, 0.0)
    env = np.maximum(env, float(row["height"]) - o * tan)          # (the summit a point wide, whichever fine point is nearest)
    near = np.minimum(near, o)
    seat = row.get("seat")
    if seat:
        sx, sy = seat["at"]
        o = np.maximum(np.hypot(px - sx, py - sy) - float(seat["radius"]), 0.0) * UNITS
        env = np.maximum(env, float(seat["height"]) - o * tan)
        near = np.minimum(near, o)
    parts = np.where(near <= CREST_HALF, BED, WALL).astype(np.int8)
    return env, parts, near
