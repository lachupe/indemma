"""The arched leaves that hang in the doorways of worked rooms (worked.py), by the frame round them and its width.

A leaf hangs at the face of the wall it is hinged on (field.RIB_HALF from the side), and turns into that room about its one hinge, whichever room it is
opened from. The game's own arched leaf has the head of the frames FITTING names. Every other frame needs a leaf cut to its own measured outline:
profile() is that cut, from worked_doors.OUTLINES, and READY names the cuts a leaf is drawn of. Until a cut is there a side that needs one hangs its leaf as
before and is told (found())."""
from __future__ import annotations

from typing import NamedTuple

import numpy as np

from bake.cave_shell import rooms, worked, worked_doors

FITTING = frozenset((("house_parts/hewn/gate", 2.75),))
CUT = frozenset((("house_parts/dwarven/gate-cave", 2.70), ("house_parts/dwarven/gate-hewn", 2.70), ("house_parts/old_stone/gate", 2.80)))
READY: frozenset = frozenset()
KINDS = ("kit", "plank", "timber_gate", "iron_gate", "portcullis")
TURN = 80.0
FRONT, BACK = 0.002, 0.015
MODEL = (2.62, 3.36, 0.25)


class Profile(NamedTuple):
    """A leaf cut to the opening of one frame at one width: [(x, h)] the right half of its front's and of its back's outline, and its thickness. The
    back is narrower than the front, so that it clears the far jamb and the head as the leaf turns."""
    front: tuple
    back: tuple
    thick: float


def key_of(frame, width):
    return frame, round(float(width), 2)


def profile(frame, width, top):
    """The Profile of a leaf for the opening of `frame`, `width` wide and `top` high."""
    door = worked_doors.Doorway(0.0, width / 2.0, top, frame, np.inf)
    thick = MODEL[2] * min(width / MODEL[0], top / MODEL[1])
    return Profile(*(tuple(inset(door, by)) for by in (FRONT, BACK)), thick)


def inset(door, by):
    """[(x, h)] the right half of an opening's outline drawn in by `by`, from the middle of its head to its foot."""
    from bake.cave_shell.worked_slabs import rim
    return rim(door, -by, -by)


def found(place, storey):
    """({row key: what the game hangs the leaf by} (way_records.set_shell_slabs()), [(room, step, "leaf", why)]) of the arched leaves hinged on the
    walls of the storey's worked rooms."""
    from bake.cave_shell.field import RIB_HALF
    out, amiss = {}, []
    for key, row, name, face in sorted(getattr(place, "framed", ()), key=lambda item: (item[0], item[2])):
        leaf, room = row.get("leaf") or {}, place.rooms.get(str(face.get("room")))
        if leaf.get("kind") not in KINDS or leaf.get("hinge") != name or room is None or room.storey != storey or not worked.keeps_size(room):
            continue
        if (row.get("opening") or {}).get("shape") != "arch":
            continue
        frame, step = key_of(str((row.get("frame") or {}).get("file") or ""), face["window"]["width"]), rooms.STEP.get(str(face.get("dir", "")), (0, 0))
        if frame in FITTING or frame in READY:
            out[key] = {"face": name, "near": round(RIB_HALF / room.way_frame.shape(1.0), 4)}
        else:
            amiss.append((room.id, step, "leaf", "%s %.2f wide needs a leaf of its own outline%s" % (*frame, ", cut but not yet drawn" if frame in CUT else "")))
    return out, amiss
