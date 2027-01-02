"""A quay's side the hand gives to the sea, from its statement (data/overlays/sea_sides_hand.json, readings_sides.json) through the edge step and
the frame's land to the side pieces: no wall stands on it and the sea reaches it (both Grey Havens, FEAT.258).

    python3 -m unittest tests.test_quay_sides
"""
import json
import os
import unittest

import numpy as np

from bake.coarse_plan import plan_world as pw
from bake.edges import per_room
from bake.side_pieces import frame_land as fl
from bake.side_pieces import side_frames as sf
from tests import test_edges_per_room as steps

OVERLAYS = os.path.join(steps.ROOT, "data", "overlays")
FRAME = "space:test-quay"
QUAYS = {"mume:5275838": ("east", "south"), "mume:10309700": ("south",), "mume:3651667": ("east", "south"), "mume:1028142": ("south",),
         "mume:4072440": ("north",), "mume:8640173": ("north",), "mume:1062669": ("north",), "mume:12674304": ("west",),
         "mume:11274839": ("north", "south")}
WALLS = {"kit_wall", "stone_wall", "ruined_wall"}
OUT = {"north": (0, 1), "south": (0, -1), "east": (1, 0), "west": (-1, 0)}


def shipped(name):
    with open(os.path.join(OVERLAYS, name), encoding="utf-8") as handle:
        return json.load(handle)["rooms"]


def quay(hand, sides):
    """A paved quay room `1` with a neighbour on each side it does not give to the sea, through the edge step: (the edge table, the facts)."""
    spec = {"1": steps.room((0, 0, 0), "CITY", hand=hand)}
    for side in sorted(set(OUT) - set(sides)):
        dx, dy = OUT[side]
        spec[str(len(spec) + 1)] = steps.room((dx, dy, 0), "CITY")
    steps.linked(spec)
    inputs = steps.inputs_of(spec, {rid: FRAME for rid in spec})
    for piece in inputs.layout.values():
        piece.update(family="legendhome", walls="", floor=0.0)
    step = steps.tool.step_of(inputs)
    table = per_room.table_of(step, per_room.run(step, lacking=[]).pieces)
    rooms = {rid: [room["cell"][0] - 0.5, room["cell"][1] - 0.5, 1.0, 1.0, 0, 0.0, 1.0, "----", "open", "CITY", "", ""] for rid, room in spec.items()}
    facts = {rid: {"x": room["cell"][0], "y": room["cell"][1], "z": 0, "terrain": "CITY", "region": "r", "name": "A Quay", "text": ""}
             for rid, room in spec.items()}
    return {"frames": {FRAME: {"kind": "portal", "rooms": rooms}}, "edges": table["edges"]}, facts


def laid(table, facts):
    """(the kinds of the pieces of every side, the frame's land)."""
    fronts = fl.sea_fronts(table, FRAME)
    lands = {FRAME: fl.make(table["frames"][FRAME]["rooms"], fronts=fronts)}
    kinds = {}
    for frame in sf.lay_frames(pw.make_world(facts), table, lands=lands):
        for key, pieces in frame["result"]["pieces"].items():
            kinds[key] = {piece.kind for piece in pieces}
    return kinds, lands[FRAME]


def wet_beyond(land, side):
    """The part of the cell past the quay's `side` that is water."""
    dx, dy = OUT[side]
    i, j = int(round((land.north - dy) * fl.PER)), int(round((dx - land.west) * fl.PER))
    return float(np.mean(land.water[i:i + fl.PER, j:j + fl.PER] > 0))


class QuaySides(unittest.TestCase):
    def test_no_wall_stands_on_a_side_the_hand_gives_to_the_sea(self):
        stated, readings = shipped("sea_sides_hand.json"), shipped("readings_sides.json")
        for key, sides in QUAYS.items():
            self.assertEqual(sorted(stated[key]["sides"]), sorted(sides), key)
            kinds, land = laid(*quay(readings[key], sides))
            for side in sides:
                self.assertFalse(kinds.get("1:%s|" % side, set()) & WALLS, (key, side))
                self.assertGreater(wet_beyond(land, side), 0.4, (key, side))

    def test_the_same_side_unstated_is_walled(self):
        kinds, land = laid(*quay({}, ("south",)))
        self.assertTrue(kinds["1:south|"] & WALLS, kinds)
        self.assertEqual(wet_beyond(land, "south"), 0.0)


if __name__ == "__main__":
    unittest.main()
