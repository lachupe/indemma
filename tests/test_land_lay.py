"""bake/land/land_lay.py: the rooms' heights laid on the land are a function of the record they are handed, and the record holds
nothing they do not read."""
import copy
import dataclasses
import json
import os
import pickle
import random
import tempfile
import unittest

from bake.land import hand, land_lay
from bake.land.warp import DEM_LEFT, DEM_TOP

TERRAINS = ("FIELD", "FIELD", "ROAD", "WATER", "CITY", "INDOORS", "MOUNTAINS")
STEPS = {"north": (0, 1), "south": (0, -1), "east": (1, 0), "west": (-1, 0)}


class Grid:
    def __call__(self, x, y):
        return ((DEM_LEFT + (100.25 + x * 7.3) * land_lay.SMALL_METRES) / 1000,
                (DEM_TOP - (200.5 + y * 5.1) * land_lay.SMALL_METRES) / 1000)


class Small:
    def __getitem__(self, key):
        return 10.0 + ((key[0] * 31 + key[1] * 17) % 97) * 0.5


def made_up(seed, side=24, texels=2):
    rng = random.Random(seed)
    rooms, at = {}, {}
    for number in range(side * side // 3):
        x, y = rng.randrange(side), rng.randrange(side)
        storey = 1 if rng.random() < 0.08 else 0
        if (x, y, storey) in at:
            continue
        room_id = str(1000 + number)
        rooms[room_id] = {"x": x, "y": y, "z": storey, "terrain": rng.choice(TERRAINS), "name": "Room %d" % number, "exits": []}
        at[(x, y, storey)] = room_id
        if rng.random() < 0.05:
            rooms[room_id]["rect"] = [x - 0.5 - rng.random(), y - 0.5, 1.0 + 2 * rng.random(), 1.0 + rng.random()]
    for (x, y, storey), room_id in at.items():
        for direction, (dx, dy) in STEPS.items():
            for reach in (1, 2, 3, 4):
                other = at.get((x + dx * reach, y + dy * reach, storey))
                if other is not None:
                    if rng.random() < 0.8:
                        rooms[room_id]["exits"].append((direction, [other], ()))
                    break
        above = at.get((x, y, 1 - storey))
        if above is not None:
            rooms[room_id]["exits"].append(("up" if storey == 0 else "down", [above], ()))
    ids = sorted(rooms)
    spaces, left_out = {}, set()
    for number in range(6):
        cx, cy = rng.randrange(2, side - 2), rng.randrange(2, side - 2)
        cells = [(cx + dx, cy + dy) for dx in range(rng.randrange(1, 3)) for dy in range(rng.randrange(1, 3))]
        held = {at[(x, y, 0)] for x, y in cells if (x, y, 0) in at} | set(rng.sample(ids, 2))
        outside = [i for i in ids if i not in held]
        spaces["space:%d" % number] = {"footprint": cells if number else [], "front": rng.choice(outside), "stands_front": number % 2 == 0,
                                       "rooms": held}
        left_out |= held
    spaces["space:far"] = {"footprint": [(-40, -40), (-40, -39)], "front": "none", "stands_front": False, "rooms": set()}
    realised = {room_id: (rooms[room_id]["x"] + 2.25, rooms[room_id]["y"] - 0.5, 0.5, 0.5, rng.choice((0, 1)))
                for room_id in rng.sample(sorted(left_out), 3)}
    landed = sorted(realised)[0]
    spaces_source = {"realised": realised, "land_rooms": {landed: {"space": "space:5"}}}
    body = {room_id for room_id in ids if rng.random() < 0.9}
    members = sorted(body - left_out)
    paths = []
    for _ in range(4):
        a, b = rng.sample(members, 2)
        paths.append({"from": a, "to": b, "river": rng.random() < 0.5,
                      "cells": [(rooms[a]["x"] + k, rooms[a]["y"] + 1) for k in range(1, 4)]})
    width = rows = side * texels
    inputs = land_lay.LandInputs(
        rooms=rooms, body=body, left_out=left_out, spaces=spaces, spaces_source=spaces_source, paths=paths,
        shaping={"FIELD", "ROAD", "WATER", "CITY", "INDOORS"}, box={"west": 0, "east": side - 1, "south": 0, "north": side - 1},
        texels=texels, width=width, rows=rows, prior=[rng.uniform(0.0, 60.0) for _ in range(width * rows)], blend_rooms=6,
        follow_rooms=1, follow_share=0.97, grid=Grid(), small=Small(), sea=16, curve=[[0, 0], [40, 14], [90, 54], [240, 294]])
    height = {room_id: rng.uniform(0.0, 40.0) for room_id in ids if rng.random() < 0.93}
    return inputs, height


class Reads:
    def __init__(self, inputs):
        self.inputs, self.names = inputs, set()

    def __getattr__(self, name):
        self.names.add(name)
        return getattr(self.inputs, name)


def plain(inputs):
    return {field.name: getattr(inputs, field.name) for field in dataclasses.fields(inputs) if field.name not in ("grid", "small")}


class TheRecordIsAllTheyRead(unittest.TestCase):
    def test_same_record_same_land(self):
        for seed in range(4):
            inputs, height = made_up(seed)
            before = copy.deepcopy((plain(inputs), height))
            first_report, second_report = {}, {}
            first = land_lay.laid(inputs, height, first_report)
            second = land_lay.laid(inputs, height, second_report)
            self.assertEqual(first, second)
            self.assertEqual(first_report, second_report)
            self.assertEqual(land_lay.blended(inputs, first[0]), land_lay.blended(inputs, second[0]))
            self.assertEqual((plain(inputs), height), before)

    def test_an_equal_record_gives_the_same_land(self):
        inputs, height = made_up(1)
        twin, twin_height = made_up(1)
        self.assertIsNot(inputs.rooms, twin.rooms)
        one, other = land_lay.laid(inputs, height, {}), land_lay.laid(twin, twin_height, {})
        self.assertEqual(one, other)
        self.assertEqual(land_lay.blended(inputs, one[0]), land_lay.blended(twin, other[0]))

    def test_a_kept_record_gives_the_same_land(self):
        inputs, height = made_up(3)
        kept = pickle.loads(pickle.dumps(inputs, protocol=5))
        one, other = land_lay.laid(inputs, height, {}), land_lay.laid(kept, height, {})
        self.assertEqual(one, other)
        self.assertEqual(land_lay.blended(inputs, one[0]), land_lay.blended(kept, other[0]))

    def test_every_field_is_read(self):
        read = set()
        for seed in range(4):
            inputs, height = made_up(seed)
            seen = Reads(inputs)
            rooms_height, _ = land_lay.laid(seen, height, {})
            land_lay.blended(seen, rooms_height)
            read |= seen.names
        self.assertEqual(read, {field.name for field in dataclasses.fields(land_lay.LandInputs)})

    def test_the_rooms_stand_at_their_heights(self):
        inputs, height = made_up(2)
        rooms_height, _ = land_lay.laid(inputs, height, {})
        land = land_lay.blended(inputs, rooms_height)
        self.assertEqual(len(land), inputs.width * inputs.rows)
        for index, value in rooms_height.items():
            self.assertEqual(land[index], value)

    def test_ground_room_lays_footprint_at_its_floor(self):
        side, texels = 8, 2
        rooms = {
            "101": {"x": 3, "y": 4, "z": 0, "terrain": "FIELD", "name": "Front", "exits": []},
            "102": {"x": 4, "y": 3, "z": 0, "terrain": "FIELD", "name": "Hill", "exits": []},
            "103": {"x": 5, "y": 4, "z": 0, "terrain": "FIELD", "name": "East", "exits": []},
            "104": {"x": 4, "y": 5, "z": 0, "terrain": "FIELD", "name": "North", "exits": []},
            "105": {"x": 4, "y": 4, "z": 0, "terrain": "INDOORS", "name": "Inside", "exits": []},
        }
        spaces = {
            "space:temple": {
                "footprint": [(4, 4)],
                "front": "101",
                "stands_front": False,
                "ground_room": "102",
                "rooms": {"105"},
            }
        }
        width = rows = side * texels
        box = {"west": 0, "east": side - 1, "south": 0, "north": side - 1}
        inputs = land_lay.LandInputs(
            rooms=rooms, body={"101", "102", "103", "104"}, left_out={"105"}, spaces=spaces, spaces_source={}, paths=[],
            shaping={"FIELD", "INDOORS"}, box=box, texels=texels, width=width, rows=rows,
            prior=[4.0] * (width * rows), blend_rooms=4, follow_rooms=1, follow_share=0.97,
            grid=Grid(), small=Small(), sea=16, curve=[[0, 0], [40, 14], [90, 54], [240, 294]])
        height = {"101": 4.0, "102": 11.0, "103": 4.0, "104": 4.0}
        report = {}
        rooms_height, _ = land_lay.laid(inputs, height, report)
        for i, j in land_lay.cell_texels(4, 4, box, texels):
            self.assertEqual(rooms_height[j * width + i], 11.0)
        self.assertEqual(report["footprints_seated_on_the_land"]["seated"], 0)

    def test_stated_ground_lays_room_and_footprint(self):
        side, texels = 8, 2
        rooms = {
            "101": {"x": 3, "y": 4, "z": 0, "terrain": "CITY", "name": "Gate", "exits": []},
            "103": {"x": 5, "y": 4, "z": 0, "terrain": "FIELD", "name": "East", "exits": []},
            "105": {"x": 4, "y": 4, "z": 0, "terrain": "INDOORS", "name": "Inside", "exits": []},
        }
        spaces = {"space:town": {"footprint": [(4, 4)], "front": "101", "stands_front": False, "rooms": {"105"}}}
        width = rows = side * texels
        box = {"west": 0, "east": side - 1, "south": 0, "north": side - 1}
        inputs = land_lay.LandInputs(
            rooms=rooms, body={"101", "103"}, left_out={"105"}, spaces=spaces, spaces_source={}, paths=[],
            shaping={"CITY", "FIELD", "INDOORS"}, box=box, texels=texels, width=width, rows=rows,
            prior=[4.0] * (width * rows), blend_rooms=4, follow_rooms=1, follow_share=0.97,
            grid=Grid(), small=Small(), sea=16, curve=[[0, 0], [40, 14], [90, 54], [240, 294]],
            grounds={"space:town": ("101", 11.0)})
        rooms_height, _ = land_lay.laid(inputs, {"101": 4.0, "103": 4.0}, {})
        for x in (3, 4):
            for i, j in land_lay.cell_texels(x, 4, box, texels):
                self.assertEqual(rooms_height[j * width + i], 11.0)

    def test_at_statement_names_the_ground_it_lays(self):
        rows = [{"id": "HS.1", "kind": "at", "rooms": ["101"], "height": 11.0, "ground": ["space:town"], "reason": "r",
                 "author": "a", "made": "2026-12-30"},
                {"id": "HS.2", "kind": "at", "rooms": ["103"], "height": 2.0, "reason": "r", "author": "a", "made": "2026-12-30"}]
        with tempfile.TemporaryDirectory() as folder:
            path = os.path.join(folder, "heights_hand.json")
            with open(path, "w") as file:
                json.dump({"statements": rows}, file)
            self.assertEqual(hand.stated_grounds(path, {"101": {}, "103": {}}), {"space:town": ("101", 11.0)})


if __name__ == "__main__":
    unittest.main()
