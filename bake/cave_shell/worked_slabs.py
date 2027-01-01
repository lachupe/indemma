"""The moving slabs of worked rooms (worked.py): a slab stands before the one face it is hinged on, shut against the flat stone round the opening
(worked_doors.SEAT), and turns about that one hinge whichever room it is opened from.

An opening that no frame or head of its own shapes has a square throat THROAT at the most, cut in the rock (throats()); the slab laps its head by LAP,
or by LAP_LOW under walls too low for that, never with less than OVER of air over it (lap_of()). What a slab needs is looked at in the room it turns
in (checked()); a side where it does not fit gets none and is told (fits()).

Its back stands GAP before the stone. So that nobody looks through that joint a stop stands on the stone round the throat, between the two outlines STOP
outside it, and STOP_IN deep in a groove of the slab's back, GROOVE and GROOVE_DEEP, that it leaves clear as the slab turns."""
from __future__ import annotations

import functools
import itertools
from typing import NamedTuple

import numpy as np

from bake.cave_shell import worked, worked_doors, worked_leaves
from bake.cave_shell.worked_doors import LAP, Doorway

THROAT = (2.80, 3.45)
LAP_LOW, OVER = 0.03, 0.02
THICK, GAP = 0.48, 0.01
CLEAR = 0.08
STOP, GROOVE = (0.010, 0.020), (0.004, 0.026)
STOP_IN, GROOVE_DEEP, STOP_FOOT = 0.020, 0.026, 0.020
TURN = 90.0
TURN_STEP = 1.0
FOOT_MOST = 0.06
APART_MOST = 0.30
ROUND = 1e-6
SCAN = 0.06


class Slab(NamedTuple):
    """The slab before an opening: the row of its way and the face it hangs on, its room, the step of the side, the plan line its seat stands on, the
    opening's middle along it, and the opening (Doorway)."""
    key: str
    face: str
    room: str
    step: tuple
    line: float
    door: Doorway
    lap: float

    @property
    def rim(self):
        """[(x, h)] the right half of its outline from the middle of its head to its foot."""
        return rim(self.door, self.lap)

    @property
    def stop(self):
        """The right halves of the outlines of the groove's inner edge, the stop's two and the groove's outer one."""
        return [rim(self.door, by, by) for by in (GROOVE[0], *STOP, GROOVE[1])]

    @property
    def hinge(self):
        return self.door.half + LAP

    @property
    def reach(self):
        """How far its outer corner comes from the hinge, CLEAR with it."""
        return float(np.hypot(2.0 * self.hinge, THICK)) + CLEAR


def lap_of(top, tall):
    """How far a slab laps an opening `top` high in walls `tall` high, None where they are too low for one."""
    return next((lap for lap in (LAP, LAP_LOW) if top + lap + OVER <= tall + ROUND), None)


def rim(door, lap, side=LAP):
    """[(x, h)] the right half of a leaf's outline: the opening's, `side` outside its jambs and `lap` outside its head (inside them, less than 0)."""
    if door.head == "square":
        return [(0.0, door.top + lap), (door.half + side, door.top + lap), (door.half + side, 0.0)]
    points = worked_doors.hulled(worked_doors.outline(door.head, door.half))
    lines = []
    for (x0, d0), (x1, d1) in itertools.pairwise(points):
        long = float(np.hypot(x1 - x0, d1 - d0))
        if x1 - x0 < 1e-6 * long:
            continue
        a, b = (d1 - d0) / long, (x1 - x0) / long
        lines.append((a, b, a * x0 + b * (door.top - d0) + lap))
    lines.append((1.0, 0.0, door.half + side))
    out = [(0.0, door.top + lap)]
    for one, two in itertools.pairwise(lines):
        out.append(tuple(float(v) for v in np.linalg.solve(np.array([one[:2], two[:2]]), np.array([one[2], two[2]]))))
    return [*out, (door.half + side, 0.0)]


def rows(place):
    """{row key: (row, {face name: face})} of the framed ways of the place a moving slab shuts."""
    out = {}
    for key, row, name, face in getattr(place, "framed", ()):
        if (row.get("leaf") or {}).get("kind") == "slab":
            out.setdefault(key, (row, {}))[1][name] = face
    return out


def hung(place):
    """[(key, row, faces, face name, room)] of those a slab is hinged on a wall of a worked room that keeps its size."""
    out = []
    for key, (row, sides) in sorted(rows(place).items()):
        name = (row.get("leaf") or {}).get("hinge")
        room = place.rooms.get(str((sides.get(name) or {}).get("room")))
        if room is not None and worked.keeps_size(room):
            out.append((key, row, sides, name, room))
    return out


def refused(place, sides, name, room):
    """Why no slab hangs in a way of hung() whatever its rock and its turn are: the room across closes the side, or its floor lies apart. Empty where
    one may."""
    from bake.cave_shell import rooms
    face = sides[name]
    step = rooms.STEP.get(str(face.get("dir", "")))
    across = next((place.rooms.get(str(one.get("room"))) for word, one in sides.items() if word != name), None)
    if step is not None and across is not None and rooms.end_of(place, room.id, across.id, step) == rooms.ROOM_END:
        return "the room across closes this side with its own walls"
    if across is not None and abs(across.floor - room.floor) > APART_MOST:
        return "the floor across lies %.2f %s" % (abs(across.floor - room.floor), "higher" if across.floor > room.floor else "lower")
    return ""


def standing(place):
    """Those of hung() that are not refused()."""
    return [row for row in hung(place) if not refused(place, *row[2:])]


def shaped(row):
    """Whether a frame or a head of its own shapes the opening of a way."""
    from bake.ways.way_records import HEAD_SHAPES
    return bool((row.get("frame") or {}).get("file")) or (row.get("opening") or {}).get("shape") in HEAD_SHAPES


def throats(place):
    """The windows of the place (Place.windows) with the openings nothing shapes before which a slab hangs in a worked room cut to THROAT, seated."""
    from bake.cave_shell import field as fields
    from bake.cave_shell import mesh
    cut = {}
    for _key, row, sides, name, room in standing(place):
        if shaped(row):
            continue
        scale = room.way_frame.shape(1.0)
        wide, high = (min(most, *(float(face["window"][word]) * scale for face in sides.values()))
                      for most, word in zip(THROAT, ("width", "height"), strict=True))
        high = max(high, fields.CROWN_LEAST)
        if lap_of(high, mesh.room_height(place, room)) is None:
            continue
        for face_name, face in sides.items():
            cut[str(face["room"]), str(face.get("dir", "")), str(face.get("far", ""))] = \
                {**face["window"], "width": wide / scale, "height": high / scale, "head": "square", "seated": face_name == name}
    place.windows = [(k, side, cut.get((k, side, far), window), far) for k, side, window, far in place.windows]


def fits(f):
    """([Slab], [(room, step, what, why)]) of the storey's worked rooms: the slabs that stand and turn clear, and those that do not."""
    return f.kept("worked_slabs", functools.partial(found, f))


def found(f):
    from bake.cave_shell import field as fields
    from bake.cave_shell import mesh, rooms
    place, framed = f.place, fields.framed_by_side(f.place)
    out, amiss = [], []
    ways = [row for row in fields.level_ways(place, f.storey) if row[0] in {r.id for r in f.whole}]
    for key, _row, sides, name, room in hung(place):
        if room.storey != f.storey:
            continue
        face = sides[name]
        step = rooms.STEP.get(str(face.get("dir", "")))
        at = next((row for row in ways if row[0] == room.id and row[1] == step and (row[2] is None or row[2].id == str(face.get("far", "")))), None)
        window = None if at is None else fields.window_of(framed, room.id, step, at[2])
        if window is None:
            amiss.append((room.id, step or (0, 0), "slab", "its way crosses no wall here"))
            continue
        why = refused(place, sides, name, room)
        if why:
            amiss.append((room.id, step, "slab", why))
            continue
        a = 1 if step[0] else 0
        wide, high = (room.way_frame.shape(float(window[word])) for word in ("width", "height"))
        high = max(high, fields.CROWN_LEAST)
        tall = mesh.room_height(place, room)
        lap = lap_of(high, tall) if window.get("seated") else None
        if lap is None:
            amiss.append((room.id, step, "slab", "walls %.2f high over an opening of %.2f" % (tall, high)))
            continue
        way = step[0] + step[1]
        line = room.centre[1 - a] + way * (room.half[1 - a] - fields.RIB_HALF - GAP)
        slab = Slab(key, name, room.id, step, line, Doorway(at[4][a], wide / 2.0, high, worked_doors.head_of(window), tall, True), lap)
        why = checked(f, slab)
        if why:
            amiss.append((room.id, step, "slab", why))
        else:
            out.append(slab)
    return out, amiss


def turned(slab, angle):
    """(x, y) the plan points of a slab turned `angle` degrees from shut, and how high it stands at each."""
    edge = slab.hinge
    along, deep = (v.ravel() for v in np.meshgrid(np.append(np.arange(-edge, edge, SCAN), edge), np.linspace(0.0, THICK, 5)))
    x, h = np.array(slab.rim[:-1]).T
    tall = np.interp(np.abs(along), x, h)
    turn = np.radians(angle)
    off, out = edge + (along - edge) * np.cos(turn) + deep * np.sin(turn), deep * np.cos(turn) - (along - edge) * np.sin(turn)
    a = 1 if slab.step[0] else 0
    way = slab.step[0] + slab.step[1]
    through = slab.line - way * out
    side = slab.door.at + hand(slab.step) * off
    return ((through, side) if a else (side, through)), tall


def hand(step):
    """Which way along the plan axis of a side the hinge lies: on the right of who looks out of the room (way_object.gd window_transform())."""
    return -1.0 if step in ((0, 1), (-1, 0)) else 1.0


def checked(f, slab):
    """Why a slab does not fit its room: rock in the sweep, a roof closer than OVER, a floor that is not level under it. Empty where it fits."""
    from bake.cave_shell import mesh, worked_walls
    ribs = worked_walls.wall_faces(f, lambda r: mesh.room_height(f.place, r))[1]
    base = f.place.rooms[slab.room].floor
    for angle in np.arange(0.0, TURN + TURN_STEP / 2.0, TURN_STEP):
        (x, y), tall = turned(slab, angle)
        if float(f(x, y).max()) > ROUND:
            return "rock in its way at %d degrees" % angle
        floor, roof = mesh.heights(f, x, y)
        for rib in ribs:
            under = (x > rib.box[0]) & (x < rib.box[2]) & (y > rib.box[1]) & (y < rib.box[3]) & (np.abs((y if rib.axis else x) - rib.at) < rib.half)
            roof = np.where(under, roof - rib.deep, roof)
        over = float((roof - base - tall).min())
        if over < OVER - 1e-3:
            return "%.2f over it at %d degrees" % (over, angle)
        if float(floor.min()) < base - ROUND or float(floor.max()) > base + FOOT_MOST:
            return "the floor is not level under it at %d degrees" % angle
    return ""


def facts(f):
    """{row key: what the game hangs the storey's slabs by} (way_records.set_shell_slabs()): the face, the opening's width and height, the outline's
    right half, how far its back stands from the side, how thick it is, where its hinge stands and how far it reaches, and its stop (the outlines of
    Slab.stop, how deep the stop and its groove go into the back and how far behind it the stop is footed); with the arched leaves (worked_leaves.found())."""
    out = worked_leaves.found(f.place, f.storey)[0]
    for slab in fits(f)[0]:
        room = f.place.rooms[slab.room]
        back = room.way_frame.shape(1.0)
        a = 1 if slab.step[0] else 0
        stands = abs(room.centre[1 - a] + (slab.step[0] + slab.step[1]) * room.half[1 - a] - slab.line)
        rims = [[[round(x / back, 4), round(h / back, 4)] for x, h in points] for points in (slab.rim, *slab.stop)]
        stop = {"rims": rims[1:], "in": round(STOP_IN / back, 4), "deep": round(GROOVE_DEEP / back, 4), "foot": round((GAP + STOP_FOOT) / back, 4)}
        out[slab.key] = {"face": slab.face, "width": round(2.0 * slab.door.half / back, 3), "height": round(slab.door.top / back, 3),
                         "rim": rims[0], "stop": stop, "out": round(stands / back, 4),
                         "thick": round(THICK / back, 4), "hinge": round(slab.hinge / back, 4), "reach": round(slab.reach / back, 4)}
    return out
