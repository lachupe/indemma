from __future__ import annotations

import math
import sys
import unittest
from pathlib import Path
from types import SimpleNamespace
from typing import ClassVar
from unittest import mock

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT))

from bake.layout_py import map_buildings  # noqa: E402
from bake.layout_py.godot_values import Vector2, Vector3i  # noqa: E402
from bake.shared.grid import LEVEL_HEIGHT  # noqa: E402
from tests.test_edges_doors import piece, way, world

PLACE, HOUSE = "space:place", "space:house"


def index(rooms: dict[str, dict]) -> map_buildings.MapBuildings:
    cells: dict[str, dict] = {PLACE: {}, HOUSE: {}}
    rects = SimpleNamespace(realised={}, authored={}, centres={}, sizes={}, scales={})
    local, lifts, spaces = {}, {}, {}
    for room, said in rooms.items():
        cell, space = Vector3i(*said["cell"]), said.get("space", PLACE)
        local[room], spaces[room], lifts[room] = cell, space, said.get("lift", 0.0)
        cells[PLACE].setdefault(cell, []).append(room)
        rects.sizes[room] = Vector2(*said.get("size", (1.0, 1.0)))
        if space != PLACE:
            own = Vector3i(*said.get("own", (50, 50, 0)))
            rects.realised[room] = PLACE
            rects.authored[room] = {"cell": own, "centre": None, "scale": math.nan, "size": None}
            cells[space].setdefault(own, []).append(room)
    layout = SimpleNamespace(rects=rects, places=SimpleNamespace(local=local), lifted=SimpleNamespace(lifts=lifts, subs={}), land=SimpleNamespace(elevation={}),
                             frames=SimpleNamespace(frame_of=spaces, cells=cells, spaces={}, groups={}, group_of={}), rooms={room: {"exits": {}} for room in rooms}, _world_cells={})
    made = map_buildings.MapBuildings.__new__(map_buildings.MapBuildings)
    made.layout, made.w = layout, SimpleNamespace(catalogue=SimpleNamespace(drawn=lambda room: True))
    return made


class RoomsOverAHouse(unittest.TestCase):
    house: ClassVar[dict] = {"space": HOUSE, "cell": (0, 0, 0)}

    def setUp(self):
        flat = mock.patch.object(map_buildings.choice, "fine_floor", return_value=math.nan)
        flat.start()
        self.addCleanup(flat.stop)

    def over(self, **rooms) -> list[str]:
        made = index({"1": self.house, **{key.strip("r"): said for key, said in rooms.items()}})
        return made.over("1", made.drawn_part("1", made.layout.rects.authored["1"]["cell"]))

    def test_a_room_of_the_place_a_storey_over_a_house_of_its_own_space_covers_it(self):
        self.assertEqual(self.over(r2={"cell": (0, 0, 1)}), ["2"])
        self.assertEqual(self.over(r2={"cell": (0, 0, 0), "lift": LEVEL_HEIGHT}), ["2"])

    def test_beside_two_storeys_up_the_same_floor_and_its_own_space_do_not(self):
        for said in ({"cell": (1, 0, 1)}, {"cell": (0, 0, 2)}, {"cell": (0, 0, 0)}, {"cell": (0, 0, 1), "lift": LEVEL_HEIGHT}, {"cell": (0, 0, 1), "space": HOUSE, "own": (50, 50, 1)}):
            self.assertEqual(self.over(r2=said), [], said)

    def test_only_a_linked_wall_top_caps_the_landing_two_levels_below(self):
        for kind, text, covered in [("ladder", "Low parapets surround the roof.", True), ("stairs", "Low parapets surround the roof.", False),
                                    ("ladder", "A courtyard.", False)]:
            made = index({"1": {"cell": (0, 0, 1)}, "2": {"cell": (0, 0, 3)}})
            made.w = world({"1": {"up": way(["2"])}, "2": {"down": way(["1"])}}, terrain={"1": "INDOORS", "2": "CITY"},
                           said={"2": text}, kinds={"2": {"down": {"kind": kind}}})
            for rid, cell in made.layout.places.local.items():
                piece(made.w, rid).update(cell=cell, frame=PLACE, space=PLACE)
                made.layout.rooms[rid]["exits"] = made.w.catalogue.exits_of(rid)
            self.assertEqual(map_buildings.presentation.wall_top(made.w, "2"), covered)
            self.assertEqual(made.describe("1", ["1"])["capped"], [covered])
            piece(made.w, "2")["under"] = ["3"]
            self.assertFalse(made.tower_above("1"))

    def test_a_house_drawn_smaller_is_asked_where_it_is_drawn(self):
        made = index({"1": {**self.house, "size": (0.5, 0.5)}, "2": {"cell": (0, 0, 1)}})
        part = made.drawn_part("1", made.layout.rects.authored["1"]["cell"])
        self.assertEqual([round(value, 3) for value in part], [-0.25, -0.25, 0.5, 0.5])
        self.assertEqual(made.over("1", part), ["2"])


if __name__ == "__main__":
    unittest.main()
