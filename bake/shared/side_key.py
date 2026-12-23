"""The keys a side's pieces are laid under, written and read in one place (the client's reader: SidePieces.sides_of() and rooms_of(),
src/runtime/rooms/side_pieces.gd). An edge is "<room>:<side>|<room>:<side>", or "<room>:<side>|" with one room; a room's own wall past its ways
(bake/side_pieces/side_frames.py rests()) is "rest:<side>/<room>#<i>", or "rest:<room>:<side>|<room>:<side>" where two rooms leave it over face
to face. Those name sides. A ring ("ring:<town>/<room>#<n>"), a lip ("lip:<id>/<room>#<n>"), a flight ("steps:<edge>") and a dress
("dress:<edge>:<where>") name rooms and no side."""
from bake.shared import vocab

REST = "rest:"
OF_A_ROOM = ("ring:", "lip:")
STEPS, DRESS = "steps:", "dress:"
SIDES = frozenset(vocab.letters(4))


def rest_key(room, side, i):
    return "%s%s/%s#%d" % (REST, side, room, i)


def shared_rest_key(room, side, other, facing):
    return "%s%s:%s|%s:%s" % (REST, room, side, other, facing)


def is_rest(key):
    return str(key).startswith(REST)


def of_a_room(key):
    """Whether `key` is a ring's or a lip's: drawn with one room, on no side of it."""
    return str(key).startswith(OF_A_ROOM)


def edge_of(key):
    """The edge a flight or a dress lies on; any other key as it is."""
    text = str(key)
    return text.removeprefix(DRESS).rpartition(":")[0] if text.startswith(DRESS) else text.removeprefix(STEPS)


def sides_of(key):
    """The (room, side) of every side `key` names, the first room's first."""
    text = str(key).removeprefix(REST)
    if is_rest(key) and "|" not in text:
        side, _, room = text.partition("#")[0].partition("/")
        return [(room, side)]
    faces = [tuple(face.split(":")) for face in text.split("|") if face]
    return faces if all(len(face) == 2 and face[0] and face[1] in SIDES for face in faces) else []


def rooms_of(key):
    """The rooms `key` is drawn with, the first room's first."""
    if of_a_room(key):
        return [str(key).partition("#")[0].rpartition("/")[2]]
    return [room for room, _ in sides_of(edge_of(key))]
