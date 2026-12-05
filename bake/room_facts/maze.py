"""Whether a room is part of a maze: the one maze rule (Fable's recommended answer of 2026-12-06, pending the user's word): the
seeds (a RANDOM exit in any direction, a side exit into the room itself, a maze's name), spread to near rooms and namesakes
(MazeRule's heart: two odd ways among three namesakes within REACH cells on MMapper's grid, one of them seeded or under the open sky)."""
from __future__ import annotations

from bake.room_facts import words

REACH = 5
COMPANY = 3
SIDES = ("west", "north", "east", "south")
OFFSETS = ((-1, 0, 0), (0, 1, 0), (1, 0, 0), (0, -1, 0))
DIRECTIONS = ("west", "north", "east", "south", "up", "down")


class Maze:
    def __init__(self, catalogue, sky):
        self.catalogue, self.sky = catalogue, sky
        self._maze, self._core, self._seed, self._odd, self._near = {}, {}, {}, {}, {}

    def is_maze(self, rid):
        if rid in self._maze:
            return self._maze[rid]
        if rid not in self.catalogue.rooms:
            return False
        found = self.seeded(rid) or self.heart(rid)
        if not found and self.odd_ways(rid) >= 1:
            found = any(self.heart(other) for other in self.near(rid))
        self._maze[rid] = found
        return found

    def seeded(self, rid):
        if rid not in self._seed:
            c = self.catalogue
            exits = c.rooms[rid]["exits"]
            found = any("RANDOM" in exits[d].get("flags", ()) and c.targets(rid, d) for d in DIRECTIONS if d in exits)
            found = found or any(to == rid for side in SIDES for to in c.targets(rid, side))
            if not found:
                found = words.settings_rx("maze_name").search(c.name(rid).lower()) is not None
            self._seed[rid] = found
        return self._seed[rid]

    def heart(self, rid):
        if rid in self._core:
            return self._core[rid]
        found = False
        if self.odd_ways(rid) >= 2:
            near = self.near(rid)
            if len(near) >= COMPANY:
                out_of_order = sum(1 for other in near if self.odd_ways(other) >= 1)
                seeded = self.seeded(rid) or any(self.seeded(other) for other in near)
                if out_of_order >= 2:
                    found = seeded or self.sky.sky(rid) == "open"
        self._core[rid] = found
        return found

    def odd_ways(self, rid):
        if rid not in self._odd:
            c = self.catalogue
            here = c.rooms[rid]["coord"]
            count = 0
            for side in range(4):
                for to in c.targets(rid, SIDES[side]):
                    there = c.rooms[to]["coord"]
                    if tuple(a - b for a, b in zip(there, here)) != OFFSETS[side]:
                        count += 1
            self._odd[rid] = count
        return self._odd[rid]

    def near(self, rid):
        if rid not in self._near:
            c = self.catalogue
            found = []
            name = c.name(rid)
            if name:
                x0, y0, z0 = c.rooms[rid]["coord"]
                for y in range(-REACH, REACH + 1):
                    for x in range(-REACH, REACH + 1):
                        for other in c.cells.get((x0 + x, y0 + y, z0), ()):
                            if other != rid and c.name(other) == name:
                                found.append(other)
            self._near[rid] = found
        return self._near[rid]
