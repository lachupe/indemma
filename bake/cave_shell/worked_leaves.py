"""The arched leaves that hang in the doorways of worked rooms (worked.py), by the frame round them and its width.

A leaf hangs at the face of the wall it is hinged on (field.RIB_HALF from the side), and turns into that room about its one hinge, whichever room it is
opened from. The game's own arched leaf has the head of the frames FITTING names. Every other frame needs a leaf cut to its own measured outline:
a side that needs one hangs its leaf as before and is told (found())."""
from __future__ import annotations

from bake.cave_shell import rooms, worked

FITTING = frozenset((("house_parts/hewn/gate", 2.75),))
KINDS = ("kit", "plank", "timber_gate", "iron_gate", "portcullis")


def key_of(frame, width):
    return frame, round(float(width), 2)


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
        if frame in FITTING:
            out[key] = {"face": name, "near": round(RIB_HALF / room.way_frame.shape(1.0), 4)}
        else:
            amiss.append((room.id, step, "leaf", "%s %.2f wide needs a leaf of its own outline" % frame))
    return out, amiss
