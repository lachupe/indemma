"""bake/land_lay.py: the rooms' heights laid on the land are a function of the record they are handed, and the record holds
nothing they do not read."""
import copy
import dataclasses
import pickle
import os
import random
import subprocess
import sys
import unittest

from bake import land_lay, room_heights
from bake.warp import DEM_LEFT, DEM_TOP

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


LAID_UNDER_A_SEED = """
import hashlib, pickle, sys
sys.path.insert(0, sys.argv[1])
from bake import land_lay
from tests import test_land_lay
for seed in range(3):
    inputs, height = test_land_lay.made_up(seed)
    report = {}
    rooms_height, water = land_lay.laid(inputs, height, report)
    surface = land_lay.blended(inputs, rooms_height)
    print(hashlib.sha256(pickle.dumps((list(rooms_height.items()), sorted(water), report, list(surface)))).hexdigest())
"""


def room(x, y, terrain, exits=()):
    return {"x": x, "y": y, "z": 0, "terrain": terrain, "exits": [(d, [t], None) for d, t in exits]}


class AnyHashSeedTheSameLand(unittest.TestCase):
    def test_the_land_laid_is_the_same_bytes_under_any_hash_seed(self):
        root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
        made = {subprocess.run([sys.executable, "-c", LAID_UNDER_A_SEED, root], capture_output=True, text=True, check=True,
                               env=dict(os.environ, PYTHONHASHSEED=seed)).stdout for seed in ("1", "2", "3")}
        self.assertEqual(len(made), 1, made)

    def test_a_built_group_is_the_same_whatever_order_its_rooms_come_in(self):
        rooms = {"10": room(0, 0, "CITY", [("east", "11")]), "11": room(1, 0, "CITY"), "12": room(2, 0, "INDOORS", [("west", "11")]),
                 "20": room(0, 1, "FIELD", [("south", "10")]), "13": room(1, 1, "CITY", [("south", "11"), ("north", "21")]),
                 "21": room(1, 2, "FIELD")}
        height = {"10": 1.0, "11": 2.0, "12": 3.0, "13": 4.0, "20": 0.1, "21": 0.7}
        made = set()
        for order in (["10", "11", "12", "13", "20", "21"], ["21", "20", "13", "12", "11", "10"], ["12", "20", "10", "21", "13", "11"]):
            clusters = room_heights.flat_clusters(rooms, height, order, set())
            made.add(tuple((tuple(sorted(group)), level) for group, level in clusters))
        self.assertEqual(made, {((("10", "11", "12", "13"), 0.7),)})


if __name__ == "__main__":
    unittest.main()
