"""Which MMapper id each room key names, from the pieces the ingest puts of the map (kind `room`, one a room, keyed by its room key;
bake/inputs/ingest.py): the one reader for a step that needs nothing else of the map."""
from __future__ import annotations

KIND = "room"


class NoRooms(LookupError):
    """The ingest has not put the map's rooms on the store."""


def ids_of(reader):
    """{room key: MMapper id (str)} of every room; raises NoRooms where the store holds none."""
    ids = reader.field(KIND, "map_id")
    if not ids:
        raise NoRooms("the store holds no rooms of the map (the bake's begin puts them: bake.inputs.ingest)")
    lost = sorted(key for key, room in ids.items() if room is None)
    if lost:
        raise NoRooms("%d room pieces hold no map id: %s" % (len(lost), ", ".join(lost[:5])))
    return {key: str(room) for key, room in ids.items()}
