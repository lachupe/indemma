"""The arched leaves that hang in the doorways of worked rooms (worked.py), by the frame round them and its width.

A leaf hangs at the face of the wall it is hinged on (field.RIB_HALF from the side), and turns into that room about its one hinge, whichever room it is
opened from. The game's own arched leaf has the head of the frames FITTING names. The opening of any other frame needs a leaf cut to its own measured
outline: the game draws a leaf of stone by profile() for those CUT names, of the stone of its wall. A side that needs another hangs its leaf as before and
is told (found())."""
from __future__ import annotations

from typing import NamedTuple

from bake.cave_shell import brickwork, rooms, worked, worked_doors

FITTING = frozenset((("house_parts/hewn/gate", 2.75),))
CUT = frozenset((("house_parts/dwarven/gate-hewn", 2.70),))
KINDS = ("kit", "plank", "timber_gate", "iron_gate", "portcullis")
STONE = ("rock", "stone")
FRONT, BACK = 0.002, 0.015
THICK = 0.25


class Profile(NamedTuple):
    """A leaf cut to the opening of a frame: [(x, h)] the right half of its front's and of its back's outline. The back is narrower than the front, so
    that it clears the far jamb and the head as the leaf turns."""
    front: list
    back: list


def key_of(frame, width):
    return frame, round(float(width), 2)


def profile(frame, width, top, floor=0.0):
    """The Profile of a leaf for the opening of `frame`, `width` wide and `top` high over `floor`; its crown as high as the file keeps the rock's."""
    from bake.cave_shell.worked_slabs import rim
    door = worked_doors.Doorway(0.0, width / 2.0, top, frame, top)
    crown = brickwork.snapped(top, floor)
    return Profile(*([(x, crown - by if h == top - by else h) for x, h in rim(door, -by, -by)] for by in (FRONT, BACK)))


def found(place, storey):
    """({row key: what the game hangs the leaf by} (way_records.set_shell_slabs()), [(room, step, "leaf", why)]) of the arched leaves hinged on the
    walls of the storey's worked rooms."""
    from bake.cave_shell.field import CROWN_LEAST, RIB_HALF
    out, amiss = {}, []
    for key, row, name, face in sorted(getattr(place, "framed", ()), key=lambda item: (item[0], item[2])):
        leaf, room = row.get("leaf") or {}, place.rooms.get(str(face.get("room")))
        if leaf.get("kind") not in KINDS or leaf.get("hinge") != name or room is None or room.storey != storey or not worked.keeps_size(room):
            continue
        if (row.get("opening") or {}).get("shape") != "arch":
            continue
        window, scale = face["window"], room.way_frame.shape(1.0)
        frame, step = key_of(str((row.get("frame") or {}).get("file") or ""), window["width"]), rooms.STEP.get(str(face.get("dir", "")), (0, 0))
        hung = {"face": name, "near": round(RIB_HALF / scale, 4)}
        if frame in FITTING:
            out[key] = hung
        elif frame in CUT and leaf.get("material") in STONE:
            cut = profile(frame[0], float(window["width"]) * scale, max(float(window["height"]) * scale, CROWN_LEAST), room.floor)
            rims = {word: [[round(x / scale, 4), round(h / scale, 4)] for x, h in points] for word, points in cut._asdict().items()}
            out[key] = {**hung, "cut": {**rims, "thick": round(THICK / scale, 4)}}
        else:
            amiss.append((room.id, step, "leaf", "%s %.2f wide needs a leaf of its own outline%s" % (*frame, ", drawn in stone alone" if frame in CUT else "")))
    return out, amiss
