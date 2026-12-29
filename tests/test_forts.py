import json
import os
import re
import unittest

import numpy as np

from bake.inputs import hand_layers
from tools.house_lab import forts, part_mesh, watchtowers

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def loaded(*path):
    with open(os.path.join(ROOT, "data", *path), encoding="utf-8") as handle:
        return json.load(handle)


def gates(spec):
    if isinstance(spec, dict):
        if "gate" in spec:
            yield spec
        for value in spec.values():
            yield from gates(value)
    elif isinstance(spec, list):
        for value in spec:
            yield from gates(value)


def brick_towers(places):
    shapes = [shape for spec in places.values() for shape in spec["shapes"] if shape["kind"] == "brick_watchtower"]
    return [(shape, {each["surface"]: each["vertices"][each["triangles"]] for each in forts.mesh_of(shape["file"])}) for shape in shapes]


def struck(corners, axis, reach, across, up):
    flat = corners[:, :, [2 - axis, 1]] - np.array([across, up])
    turns = np.stack([flat[:, i, 0] * flat[:, (i + 1) % 3, 1] - flat[:, i, 1] * flat[:, (i + 1) % 3, 0] for i in range(3)], axis=1)
    area = turns.sum(axis=1)
    inside = (abs(area) > 1e-9) & ((turns >= 0).all(axis=1) | (turns <= 0).all(axis=1))
    weight = np.roll(turns[inside], -1, axis=1) / area[inside, None]
    depth = (weight * corners[inside][:, :, axis]).sum(axis=1)
    return bool(((depth >= reach[0]) & (depth <= reach[1])).any())


class Forts(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.spec = loaded("house_kit", "forts.json")["places"]
        cls.pieces = loaded("house_kit", "parts.json")["pieces"]
        cls.made = forts.made()

    def test_the_drawn_file_is_what_the_places_say(self):
        self.assertEqual(loaded("house_kit", "outer", "forts.json"), json.loads(json.dumps(self.made)))

    def test_fort_plans_never_target_rejected_spaces(self):
        spaces = loaded("overlays", "layout_hand.json")["spaces"]
        for key in self.spec:
            space = key.partition("|")[0]
            self.assertNotEqual(spaces.get(space, {}).get("state"), "rejected", key)

    def test_each_place_quotes_the_words_it_is_built_from(self):
        for space, spec in self.spec.items():
            self.assertTrue(spec["from"], space)

    def test_each_shape_is_drawn_as_it_was_modelled(self):
        for space, spec in self.spec.items():
            for shape in spec["shapes"]:
                piece = self.pieces[forts.part_of(shape["file"])]
                low, high = part_mesh.bounds(forts.mesh_of(shape["file"]))
                self.assertEqual(piece["files"], ["fort/" + shape["file"]], space)
                for made, a, b in zip(piece["made"], low, high, strict=True):
                    self.assertAlmostEqual(made, float(b - a), delta=0.002, msg=shape["file"])

    def test_a_tower_without_blender_is_stored_as_its_generator_makes_it(self):
        shapes = watchtowers.shapes()
        self.assertGreater(len(shapes), 0)
        for shape in shapes:
            self.assertEqual((forts.FOLDER / (shape["file"] + ".glb")).read_bytes(), watchtowers.made(shape), shape["file"])

    def test_nothing_stands_before_a_towers_door(self):
        doors = [shape for shape in watchtowers.shapes() if shape.get("door", {}).get("leaf")]
        self.assertGreater(len(doors), 0)
        for shape in doors:
            stone = np.concatenate([each["vertices"][each["triangles"]] for each in forts.mesh_of(shape["file"])])
            half, front = shape["door"]["wide"] / 2, -shape["across"] / 2
            for across in np.linspace(-half + 0.08, half - 0.08, 7):
                for up in np.linspace(0.2, shape["door"]["tall"] - 0.5, 7):
                    self.assertFalse(struck(stone, 2, (front - 1.0, front + forts.LEAF_BACK), across, up), (shape["file"], across, up))

    def test_a_lookout_with_open_windows_is_seen_through_from_every_side(self):
        shape = next(shape for shape in watchtowers.shapes() if "lookout" in shape)
        stone = np.concatenate([each["vertices"][each["triangles"]] for each in forts.mesh_of(shape["file"])])
        x0, x1, z0, z1 = shape["tower"]
        light = shape["lookout"]
        for axis, middle in ((2, (x0 + x1) / 2), (0, (z0 + z1) / 2)):
            for side in (-1, 1):
                self.assertFalse(struck(stone, axis, (-20.0, 20.0), middle + side * light["wide"] / 4, light["sill"] + light["tall"] * 0.4), (axis, side))

    def test_a_leaf_fills_the_doorway_it_hangs_in(self):
        for space, spec in self.spec.items():
            for shape in spec["shapes"]:
                if shape["kind"] not in watchtowers.KINDS or not shape.get("door", {}).get("leaf"):
                    continue
                stone = np.concatenate([each["vertices"][each["triangles"]] for each in forts.mesh_of(shape["file"])])
                front = -shape["across"] / 2
                wall = (front - 1.0, front + forts.LEAF_BACK)
                (wide, tall), = [piece["size"][:2] for piece in self.made["spaces"][space]["placements"] if piece["part"] == "door_leaf"]
                for side in (-1, 1):
                    self.assertFalse(struck(stone, 2, wall, side * (wide / 2 - 0.05), tall / 2), (shape["file"], side))
                    self.assertTrue(struck(stone, 2, wall, side * (wide / 2 + 0.05), tall / 2), (shape["file"], side))
                self.assertFalse(struck(stone, 2, wall, 0.013, tall - 0.05), shape["file"])
                self.assertTrue(struck(stone, 2, wall, 0.013, tall + 0.05), shape["file"])

    def test_the_white_tower_has_its_window_and_an_open_walk(self):
        shape = next(shape for shape in watchtowers.shapes() if shape["kind"] == "white_tower")
        surfaces = {each["surface"]: each for each in forts.mesh_of(shape["file"])}
        stone = np.concatenate([each["vertices"][each["triangles"]] for each in surfaces.values()])
        light, turn = shape["window"], np.radians(shape["window"]["turn"])
        self.assertLess(light["turn"], 60)
        trim = surfaces["trim"]
        panes = trim["vertices"][trim["triangles"]][(trim["tones"][trim["triangles"]][:, :, :3] < 0.1).all(axis=(1, 2))].reshape(-1, 3)
        toward = np.degrees(np.arctan2(panes[:, 0], -panes[:, 2]))
        pane = panes[(abs(toward - np.degrees(turn)) < 12) & (panes[:, 1] < light["sill"] + light["tall"] + 0.1)]
        self.assertAlmostEqual(float(np.ptp(pane[:, 1])), light["tall"], delta=0.05)
        inner = shape["crown"] / 2 - 0.9
        within = (np.hypot(stone[:, :, 0], stone[:, :, 2]) < inner).any(axis=1)
        self.assertLess(float(stone[within][:, :, 1].max()), shape["high"] - 1.5)

    def test_a_farther_level_never_holds_more(self):
        for space, plan in self.made["spaces"].items():
            near, middle, far = forts.triangles(plan["placements"])
            self.assertTrue(near >= middle >= far > 0, (space, near, middle, far))
            self.assertLess(far, near * 0.6, space)

    def test_only_the_plinth_reaches_under_the_doorstep(self):
        for space, row in self.made["spaces"].items():
            if row.get("gem"):
                continue
            standing = [piece for piece in row["placements"] if piece["part"] != "plinth"]
            self.assertGreaterEqual(forts.box_of(standing)[0][1], -0.05, space)
            self.assertLess(row["low"][1], -0.5, space)

    def test_a_doorstep_lies_before_its_shape(self):
        for space, row in self.made["spaces"].items():
            if "door_foot" in row:
                foot, low, size = row["door_foot"], row["low"], row["size"]
                self.assertTrue(low[2] - 0.5 <= foot[2] <= low[2] + size[2] * 0.25, space)

    def test_every_gate_stands_in_a_wall(self):
        for space, spec in self.spec.items():
            for block in gates(spec["shapes"]):
                gate, box = block["gate"], block["box"]
                wide = box[1] - box[0] if gate["side"] in ("north", "south") else box[3] - box[2]
                self.assertGreater(wide, gate["wide"] + 2.0, space)
                self.assertGreater(block["high"], gate["tall"] + 0.6, space)

    def test_a_brick_watchtower_opens_only_at_its_front(self):
        for shape, surfaces in brick_towers(self.spec):
            left, right = shape["base"]
            half, wall = shape["across"] / 2, 0.4
            brick = surfaces["body"]
            sides = {"front": (2, -half, 1, left, right), "back": (2, half, -1, left, right), "left": (0, left, 1, -half, half), "right": (0, right, -1, -half, half)}
            for name, (axis, face, inward, start, end) in sides.items():
                spots = np.arange(start + 0.6, end - 0.6, 0.1)
                open_at = [not struck(brick, axis, sorted((face - inward * 0.2, face + inward * wall)), spot, 1.2) for spot in spots]
                doorways = sum(here and not before for before, here in zip([False, *open_at], open_at, strict=False))
                self.assertEqual(doorways, 1 if name == "front" else 0, (shape["file"], name))

    def test_a_brick_watchtower_is_wood_above_its_brick(self):
        for shape, surfaces in brick_towers(self.spec):
            self.assertLess(surfaces["body"][:, :, 1].max(), shape["high"] + 0.3, shape["file"])
            top = max(corners[:, :, 1].max() for corners in surfaces.values())
            self.assertTrue(8.5 <= top - shape["high"] <= 11.5, shape["file"])

    def test_the_watchtower_annex_stands_east_with_its_window_in_the_north_closet(self):
        shape, surfaces = next(row for row in brick_towers(self.spec) if row[0]["file"] == "rohan-watchtower")
        wood = surfaces["accent"].reshape(-1, 3)
        annex = shape["annex"]
        self.assertLess(annex["to"], shape["base"][0])
        trim = wood[(wood[:, 0] < annex["to"] - 0.105) & (wood[:, 1] > 1.0) & (wood[:, 1] < 2.1)]
        self.assertGreater(len(trim), 0)
        self.assertGreater(trim[:, 2].min(), sum(annex["deep"]) / 2)

    def test_a_fortress_of_stone_keeps_the_heights_its_words_give(self):
        shapes = [shape for spec in self.spec.values() for shape in spec["shapes"] if shape["kind"] == "fortress"]
        self.assertGreater(len(shapes), 0)
        for shape in shapes:
            stone = next(each for each in forts.mesh_of(shape["file"]) if each["surface"] == "body")["vertices"]
            self.assertGreaterEqual(float(stone[:, 1].max()), shape["tower"]["high"] - 0.1, shape["file"])
            for wall in shape["walls"]:
                if wall["out"] != "east":
                    continue
                x, z0, z1 = wall["from"][0], *sorted((wall["from"][1], wall["to"][1]))
                along = stone[(abs(stone[:, 0] - x) < wall["thick"] / 2) & (stone[:, 2] > z0) & (stone[:, 2] < z1)]
                self.assertTrue(3.0 <= float(along[:, 1].max()) <= 3.6, (shape["file"], float(along[:, 1].max())))

    def test_earth_forts_face_each_other_with_shut_gates_under_their_spikes(self):
        shapes = [shape for spec in self.spec.values() for shape in spec["shapes"] if shape["kind"] == "earth_forts"]
        self.assertGreater(len(shapes), 0)
        for shape in shapes:
            share, ground = shape["drawn"], shape["island"]["high"]
            found = {each["surface"]: each["vertices"][each["triangles"]] / share for each in forts.mesh_of(shape["file"])}
            north, south = shape["forts"]
            self.assertLess(north["box"][1], -shape["road"] / 2)
            self.assertGreater(south["box"][0], shape["road"] / 2)
            for fort, face in ((north, north["box"][1]), (south, south["box"][0])):
                x0, x1, z0, z1 = fort["box"]
                self.assertTrue(struck(found["accent"], 0, (face - 0.3, face + 0.3), 0.3, ground + fort["gate"]["tall"] / 2), shape["file"])
                for spot in (z0 + 2.0, z1 - 2.0):
                    self.assertFalse(struck(found["accent"], 0, (face - 0.3, face + 0.3), spot, ground + 1.2), shape["file"])
                wood = found["accent"].reshape(-1, 3)
                earth = found["body"].reshape(-1, 3)
                within = lambda spots, x0=x0, x1=x1: spots[(spots[:, 0] > x0) & (spots[:, 0] < x1)]
                self.assertGreater(within(wood)[:, 1].max(), within(earth)[:, 1].max() + 0.5, shape["file"])
            cloth = found["trim"].reshape(-1, 3)
            flown = cloth[cloth[:, 1] > max(fort["lookout"]["eave"] for fort in shape["forts"])]
            self.assertGreater(len(flown), 0)
            self.assertLess(flown[:, 0].max(), north["box"][1])

    def test_no_place_tells_of_a_hidden_way(self):
        for space, spec in self.spec.items():
            self.assertIsNone(re.search(r"\b(secret|hidden|flagstone|trap ?door)\b", json.dumps(spec), re.I), space)

    def test_a_gem_that_is_a_plan_has_one_and_every_gem_plan_its_gem(self):
        gems = {row["space"]: row for row in hand_layers.gems() if row.get("plan")}
        plans = {space: plan for space, plan in self.made["spaces"].items() if plan.get("gem")}
        self.assertEqual(set(gems), set(plans))
        for space, plan in plans.items():
            for at, size in ((0, 0), (2, 1)):
                self.assertLessEqual(plan["size"][at], gems[space]["size"][size] + 1.5, space)


if __name__ == "__main__":
    unittest.main()
