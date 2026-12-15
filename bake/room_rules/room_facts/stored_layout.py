"""On-demand layout views for queued calls that run inside the store transaction."""
from __future__ import annotations

from collections.abc import Mapping

from bake.inputs import layout_members
from bake.room_rules.room_facts import reads
from bake.room_rules.room_facts.layout import Layout, WORLD

KIND = "layout_room"


class Rooms(Mapping):
    def __init__(self, tx, catalogue):
        self.tx, self.catalogue = tx, catalogue
        self.cache = {}

    def raw(self, rid):
        if rid not in self.cache:
            key = self.catalogue.keys.get(rid)
            self.cache[rid] = self.tx.get(KIND, key) if key else None
        return self.cache[rid]

    def __getitem__(self, rid):
        reads.touch(rid)
        value = self.raw(rid)
        if value is None:
            raise KeyError(rid)
        return value

    def __iter__(self):
        ids = self.catalogue.ids
        return (ids[key] for key in self.tx.keys(KIND) if key in ids)

    def __len__(self):
        return sum(1 for _ in self)

    def members(self, token):
        ids = self.catalogue.ids
        return sorted(ids[key] for key in self.tx.readers(KIND, (token,)) if key in ids)


class StoredLayout(Layout):
    def __init__(self, tx, catalogue, meta, spaces=None):
        super().__init__({}, bool(meta.get("paths_drawn", True)), bool(meta.get("has_elevation", False)), spaces)
        tx.refresh_index(KIND, layout_members.tokens)
        self.rooms = Rooms(tx, catalogue)
        self._spaces, self._frames = {}, {}

    def family_of(self, space):
        if space != WORLD:
            for rid in self.space_rooms(space):
                return self.rooms.raw(rid).get("family", "")
        return ""

    def space_rooms(self, space):
        if space not in self._spaces:
            self._spaces[space] = self.rooms.members(space)
        return super().space_rooms(space)

    def frame_rooms(self, frame):
        if frame not in self._frames:
            self._frames[frame] = self.rooms.members(layout_members.frame_token(frame))
        return super().frame_rooms(frame)

    def frames(self):
        return list(dict.fromkeys(frame for rid in sorted(self.rooms) if (frame := self.rooms.raw(rid).get("frame", WORLD)) != WORLD))
