import gzip
import itertools
import json
import struct
import tempfile
import unittest
import zlib
from contextlib import chdir, redirect_stderr, redirect_stdout
from io import StringIO
from pathlib import Path
from unittest.mock import patch

from bake.ground_owners import ground_owners as owners
from bake.layout import baked_layout
from bake.shared import world_io
from bake.shared.store import Store


def cell_rect(x, y):
    return (x - 0.5, y - 0.5, x + 0.5, y + 0.5)


def fixture():
    rooms = {
        "1": ("", 0, cell_rect(0, 0)),
        "2": ("", 0, cell_rect(1, 0)),
        "3": ("", 0, (1.75, -0.5, 2.75, 0.5)),
        "4": ("", 1, cell_rect(0, 0)),
        "5": ("", 0, cell_rect(5, 5)),
        "6": ("", 0, cell_rect(6, 5)),
        "10": ("", 0, (9.75, 9.75, 10.25, 10.25)),
        "11": ("", 0, (10.0, 10.0, 10.5, 10.5)),
        "20": ("space:town", 0, cell_rect(0, 0)),
        "21": ("space:town", 0, (1.6, -0.4, 2.4, 0.4)),
        "30": ("space:bare", 0, cell_rect(0, 0)),
        "31": ("space:bare", 0, (0.7, -0.3, 1.3, 0.3)),
        "40": ("", 0, cell_rect(40, 0)),
        "41": ("", 0, (49.5, -0.5, 49.833, -0.167)),
        "42": ("", 0, (49.833, -0.5, 50.167, -0.167)),
        "43": ("", 0, (50.167, -0.5, 50.5, -0.167)),
        "44": ("", 0, (49.5, -0.167, 50.5, 0.5)),
        "45": ("space:bare", 0, cell_rect(4, 0)),
        "60": ("", 0, (59.75, -0.25, 60.25, 0.25)),
    }
    space_of = {"10": "space:tower", "11": "space:tower", "20": "space:town", "21": "space:hut", "30": "space:bare", "31": "space:shed",
                "60": "space:oak"}
    spaces = {
        "space:tower": {"display": "miniature", "model": "res://tower.glb", "parent": "", "inside": False, "front": {"room": "1", "dir": "north"},
                        "front_fit": {"at": [10.0, 10.0], "size": [1.0, 1.0]}},
        "space:town": {"display": "portal", "parent": "", "inside": False, "front": {"room": "2", "dir": "east"},
                       "front_fit": {"at": [20.0, 0.0], "size": [2.0, 1.0]}},
        "space:hut": {"display": "miniature", "model": "res://hut.glb", "parent": "space:town", "inside": False, "front": {"room": "20", "dir": "east"},
                      "front_fit": {"at": [2.0, 0.0], "size": [1.0, 1.0]}},
        "space:bare": {"display": "portal", "parent": "", "inside": False, "front": {"room": "2", "dir": "west"},
                       "front_fit": {"at": [30.0, 0.0], "size": [1.0, 1.0]}},
        "space:shed": {"display": "miniature", "model": "res://shed.glb", "parent": "space:bare", "inside": False, "front": {"room": "30", "dir": "east"},
                       "front_fit": {"at": [1.0, 0.0], "size": [1.0, 1.0]}},
        "space:oak": {"display": "miniature", "model": "res://oak.glb", "parent": "", "inside": False, "front": {"room": "1", "dir": "north"},
                      "front_fit": {"at": [60.0, 0.0], "size": [1.0, 1.0]}},
        "space:den": {"display": "portal", "icon": "cave", "parent": "", "inside": False, "front": {"room": "1", "dir": "west"},
                      "front_fit": {"at": [-3.0, 0.0], "size": [1.0, 1.0]}},
    }
    claims = {
        "": {(10, 10, 0): "space:tower", (20, 0, 0): "space:town", (21, 0, 0): "space:town", (30, 0, 0): "space:bare", (-3, 0, 0): "space:den",
             (60, 0, 0): "space:oak"},
        "space:town": {(2, 0, 0): "space:hut"},
        "space:bare": {(1, 0, 0): "space:shed"},
    }
    owned = {(0, 0), (1, 0), (2, 0), (3, 0), (5, 5), (6, 5), (10, 10), (20, 0), (-3, 0), (40, 0), (50, 0), (60, 0)}
    grounds = {"space:tower": {"taken": [(10, 10)]}, "space:shed": {"taken": [(1, 0)]}, "space:oak": {"on": True}}
    return owners.Inputs(rooms, space_of, spaces, claims, holds=["1"], fixed=["5"], lifted=["6"], owned=lambda cell: tuple(cell) in owned,
                         frame_lands=["space:town"], space_grounds=grounds, modelled=MODELLED)


HOUSES = {"h40": {"rooms": ("40",), "keeps": False}, "h41": {"rooms": ("41",), "keeps": False}, "h43": {"rooms": ("43",), "keeps": True},
          "h45": {"rooms": ("45",), "keeps": False}}
MODELLED = {rid for house in HOUSES.values() for rid in house["rooms"]}


def floor_drawn(rid, seen, body, standing):
    if rid not in seen:
        return False
    for key, house in HOUSES.items():
        if rid in house["rooms"] and key in standing:
            return not house["keeps"] and body in house["rooms"]
    return True


def whens_of(record):
    found = set()
    for held in record["frames"].values():
        for cells in held["storeys"].values():
            for rects in cells.values():
                for rect in rects:
                    found.update(when for _drawer, when in rect[4] if when)
    return sorted(found)


class OneOwner(unittest.TestCase):
    def setUp(self):
        self.record = owners.compose(fixture())

    def test_every_listed_cell_is_tiled_once_and_every_chain_ends_on_the_base(self):
        self.assertEqual(owners.faults(self.record), [])

    def test_every_point_has_one_owner_in_every_state(self):
        whens = whens_of(self.record)
        points = [(frame, storey, (x + dx, y + dy)) for frame, storey, x, y in (("", 0, 0, 0), ("", 0, 2, 0), ("", 0, 10, 10), ("", 0, 21, 0),
                                                                                  ("space:town", 0, 2, 0), ("space:bare", 0, 1, 0), ("", 0, 7, 7))
                  for dx in (-0.45, -0.15, 0.15, 0.45) for dy in (-0.45, -0.15, 0.15, 0.45)]
        chains = [owners.chain_at(self.record, frame, storey, point) for frame, storey, point in points]
        for size in range(len(whens) + 1):
            for holds in itertools.combinations(whens, size):
                held = set(holds)
                for chain in chains:
                    self.assertIsInstance(owners.owner(chain, held), str)

    def test_the_land_keeps_a_room_it_holds_and_a_cell_nobody_takes(self):
        self.assertEqual(owners.chain_at(self.record, "", 0, (0.0, 0.0)), [["land", ""]])
        self.assertEqual(owners.chain_at(self.record, "", 0, (7.0, 7.0)), [["land", ""]])
        self.assertEqual(owners.chain_at(self.record, "", 0, (5.0, 5.0)), [["land", ""]])
        self.assertEqual(owners.chain_at(self.record, "", 0, (6.0, 5.0)), [["land", ""]])

    def test_a_plate_off_its_cell_owns_its_rect_and_the_land_the_rest(self):
        self.assertEqual(owners.owner(owners.chain_at(self.record, "", 0, (2.6, 0.0)), {"seen:3"}), "room:3")
        self.assertEqual(owners.owner(owners.chain_at(self.record, "", 0, (2.6, 0.0)), set()), "land")
        self.assertEqual(owners.owner(owners.chain_at(self.record, "", 0, (3.4, 0.0)), {"seen:3"}), "land")
        self.assertEqual(owners.owner(owners.chain_at(self.record, "", 0, (1.6, 0.0)), {"seen:2", "seen:3"}), "land")
        self.assertEqual(owners.owner(owners.chain_at(self.record, "", 0, (1.4, 0.0)), {"seen:2", "seen:3"}), "room:2")

    def test_under_a_standing_model_the_ground_round_it_draws_and_the_rooms_only_inside(self):
        at = (10.1, 10.1)
        chain = owners.chain_at(self.record, "", 0, at)
        self.assertEqual(owners.owner(chain, {"shown:space:tower", "seen:10", "seen:11"}), "foot:space:tower")
        self.assertEqual(owners.owner(chain, {"shown:space:tower", "inside:space:tower"}), "room:10")
        self.assertEqual(owners.owner(chain, set()), "land")
        self.assertEqual(owners.owner(owners.chain_at(self.record, "", 0, (10.4, 9.6)), {"shown:space:tower", "inside:space:tower"}), "foot:space:tower")

    def test_under_a_model_that_stands_on_the_land_the_land_draws_until_the_body_is_inside(self):
        chain = owners.chain_at(self.record, "", 0, (60.1, 0.1))
        self.assertEqual(owners.owner(chain, {"shown:space:oak", "seen:60"}), "land")
        self.assertEqual(owners.owner(chain, {"shown:space:oak", "inside:space:oak"}), "room:60")

    def test_a_frame_with_land_fills_under_a_standing_hut_with_its_surround(self):
        chain = owners.chain_at(self.record, "space:town", 0, (2.0, 0.0))
        self.assertEqual(owners.owner(chain, {"shown:space:hut"}), "surround")
        self.assertEqual(owners.owner(chain, {"inside:space:hut"}), "room:21")
        self.assertEqual(owners.owner(owners.chain_at(self.record, "space:town", 0, (2.45, 0.45)), {"inside:space:hut"}), "surround")

    def test_a_frame_without_land_lays_the_foot_under_a_standing_shed(self):
        chain = owners.chain_at(self.record, "space:bare", 0, (1.0, 0.0))
        self.assertEqual(owners.owner(chain, {"shown:space:shed"}), "foot:space:shed")
        self.assertEqual(owners.owner(chain, {"shown:space:shed", "inside:space:shed"}), "room:31")
        self.assertEqual(owners.owner(chain, set()), "surround")

    def test_a_footprint_on_the_lands_own_cell_stays_the_lands(self):
        self.assertEqual(owners.chain_at(self.record, "", 0, (20.0, 0.0)), [["land", ""]])
        self.assertEqual(owners.owner(owners.chain_at(self.record, "", 0, (21.0, 0.0)), {"shown:space:town"}), "foot:space:town")
        self.assertEqual(owners.chain_at(self.record, "", 0, (-3.0, 0.0)), [["land", ""]])

    def test_a_room_a_house_model_may_hide_is_its_floors_only_while_the_floor_draws(self):
        chain = owners.chain_at(self.record, "", 0, (40.0, 0.0))
        self.assertEqual(owners.owner(chain, {"seen:40"}), "land")
        self.assertEqual(owners.owner(chain, {"seen:40", "floor:40"}), "room:40")

    def test_in_a_group_of_rooms_only_the_modelled_ones_wait_for_their_floor(self):
        seen = {"seen:%d" % n for n in range(41, 45)}
        self.assertEqual(owners.owner(owners.chain_at(self.record, "", 0, (49.6, -0.4)), seen), "land")
        self.assertEqual(owners.owner(owners.chain_at(self.record, "", 0, (49.6, -0.4)), seen | {"floor:41"}), "room:41")
        self.assertEqual(owners.owner(owners.chain_at(self.record, "", 0, (50.0, -0.4)), seen), "room:42")
        self.assertEqual(owners.owner(owners.chain_at(self.record, "", 0, (50.0, 0.2)), seen), "room:44")

    def test_a_house_model_in_a_frame_leaves_its_room_to_the_frame_until_its_floor_draws(self):
        chain = owners.chain_at(self.record, "space:bare", 0, (4.0, 0.0))
        self.assertEqual(owners.owner(chain, {"seen:45"}), "surround")
        self.assertEqual(owners.owner(chain, {"seen:45", "floor:45"}), "room:45")

    def test_the_rooms_a_model_may_hide_are_the_buildings_whose_roof_says_model_over(self):
        buildings = {"clusters": {"a": {"rooms": ["1", "2"], "roof": {"model_over": True, "house": {}}},
                                  "b": {"rooms": ["3"], "roof": {"model_over": False, "house": {"model": "res://x.glb"}, "smial": True}}}}
        self.assertEqual(owners.modelled_rooms(buildings), {"1", "2"})

    def test_a_storey_over_the_land_is_not_the_grounds(self):
        self.assertNotIn("1", self.record["frames"][""]["storeys"])


def tree_fixture():
    rooms = {
        "1": ("", 0, cell_rect(1, 0)),
        "2": ("", 0, (1.5, -0.5, 2.5, 0.0)),
        "3": ("", 0, cell_rect(3, 0)),
        "4": ("", 0, cell_rect(4, 0)),
        "5": ("", 0, cell_rect(5, 0)),
        "6": ("space:bare", 0, cell_rect(6, 0)),
    }
    spaces = {"space:bare": {"display": "portal", "parent": "", "inside": False}}
    return owners.Inputs(rooms, {"6": "space:bare"}, spaces, {}, fixed=["1", "2", "3", "4", "6"], aloft=["1", "2", "3", "6"],
                         owned=lambda cell: tuple(cell) == (3, 0))


class UpATree(unittest.TestCase):
    def setUp(self):
        self.inputs = tree_fixture()
        self.record = owners.compose(self.inputs)

    def test_the_land_draws_under_a_room_up_a_tree_whether_or_not_it_owns_the_cell(self):
        for point in ((1.0, 0.0), (2.0, -0.25), (3.0, 0.0)):
            self.assertEqual(owners.chain_at(self.record, "", 0, point), [["land", ""]], point)

    def test_a_bridge_and_a_floor_on_a_cell_the_land_does_not_own_keep_their_plates(self):
        for rid in ("4", "5"):
            self.assertEqual(owners.owner(owners.chain_at(self.record, "", 0, (float(rid), 0.0)), {"seen:" + rid}), "room:" + rid)

    def test_a_room_up_a_tree_in_a_frame_is_not_the_worlds_land(self):
        self.assertEqual(owners.owner(owners.chain_at(self.record, "space:bare", 0, (6.0, 0.0)), {"seen:6"}), "room:6")

    def test_a_room_up_a_tree_cuts_nothing_from_the_land(self):
        from bake.land_inputs import land_inputs
        plates, held = land_inputs.plates_of(self.inputs)
        self.assertEqual((sorted(plates), held), (["4", "5"], {}))


class TheLandFollowsTheOwners(unittest.TestCase):
    """The land as the game draws it, from the exported land inputs alone: the permanent cuts (whole cells, partial plates) and a
    held room's rect cut while the window draws its floor (GroundTextures.left_to_land()); the window's floors from its own rule
    (seen, a standing house model hides them unless the body is inside a model that does not keep it outside)."""

    def setUp(self):
        from bake.land_inputs import land_inputs
        self.inputs = fixture()
        self.record = owners.compose(self.inputs)
        plates, held = land_inputs.plates_of(self.inputs)
        self.held = held.get("", [])
        self.whole, self.partial = land_inputs.plate_cut(plates)
        cells = [tuple(int(part) for part in key.split(",")) for key in self.record["frames"][""]["storeys"]["0"]]
        self.points = [(x + dx, y + dy) for x, y in cells for dx in (-0.45, -0.3, -0.15, 0.0, 0.15, 0.3, 0.45)
                       for dy in (-0.45, -0.3, -0.15, 0.0, 0.15, 0.3, 0.45)]

    def world_rooms(self):
        return [rid for rid, (frame, storey, _rect) in self.inputs.rooms.items() if frame == "" and storey == 0]

    def cut(self, point, drawn):
        cell = (int(round(point[0])), int(round(point[1])))
        if cell in self.whole or any(x0 < point[0] < x1 and y0 < point[1] < y1 for x0, y0, x1, y1 in self.partial):
            return True
        return any(rid in drawn and inside(self.inputs.rooms[rid][2], point) for rid in self.held)

    def states(self, seen_rooms):
        places = [when for when in whens_of(self.record) if when.startswith((owners.SHOWN, owners.INSIDE))]
        shown = {when for when in places if when.startswith(owners.SHOWN)}
        insides = [set()] + [{when} for when in places if when.startswith(owners.INSIDE)]
        bodies = [""] + sorted(MODELLED)
        for size in range(len(HOUSES) + 1):
            for standing in itertools.combinations(sorted(HOUSES), size):
                for body in bodies:
                    drawn = {rid for rid in seen_rooms if floor_drawn(rid, seen_rooms, body, set(standing))}
                    for inside_place in insides:
                        holds = shown | inside_place | {"seen:" + rid for rid in seen_rooms} | {"floor:" + rid for rid in drawn}
                        yield holds, drawn - self.under_models(inside_place), (sorted(standing), body, sorted(inside_place))

    def under_models(self, inside_place):
        found = set()
        for rid in self.world_rooms():
            when = owners.drawn_when(self.inputs, rid)
            if when.startswith(owners.INSIDE) and when not in inside_place:
                found.add(rid)
        return found

    def holes(self, seen_rooms, points):
        found = []
        chains = [(point, owners.chain_at(self.record, "", 0, point)) for point in points]
        for holds, drawn, why in self.states(seen_rooms):
            for point, chain in chains:
                drawer = owners.owner(chain, holds)
                if self.cut(point, drawn) and drawer == "land":
                    found.append(("cut, the land's", point, why))
                if drawer.startswith(owners.ROOM) and drawer[len(owners.ROOM):] in MODELLED and drawer[len(owners.ROOM):] not in drawn:
                    found.append(("the room's, its floor hidden", point, why))
        return found

    def test_no_point_the_land_owns_is_cut_from_it_in_any_state(self):
        self.assertEqual(self.holes(set(self.world_rooms()), self.points), [])

    def test_with_discovery_on_a_held_room_not_yet_seen_keeps_its_land(self):
        everyone = set(self.world_rooms())
        for rid in self.held:
            points = [point for point in self.points if inside(self.inputs.rooms[rid][2], point)]
            self.assertTrue(points)
            self.assertEqual(self.holes(everyone - {rid}, points), [], rid)

    def test_a_house_models_rooms_are_held_whether_the_model_keeps_the_body_out_or_not(self):
        self.assertEqual(sorted(set(self.held) & MODELLED), ["40", "41", "43"])
        self.assertNotIn((40, 0), self.whole)
        self.assertFalse(any(rect[0] >= 50.167 - 1e-6 and rect[2] <= 50.5 + 1e-6 and rect[3] <= -0.167 + 1e-6 for rect in self.partial))

    def test_a_room_under_a_places_model_is_held_where_the_place_lays_no_ground(self):
        self.assertEqual(sorted(set(self.held) - MODELLED), ["60"])
        self.assertNotIn((59.75, -0.25, 60.25, 0.25), self.partial)

    def test_a_room_under_a_places_model_cut_for_good_is_a_hole(self):
        self.partial.append((59.75, -0.25, 60.25, 0.25))
        self.assertTrue(any(point[0] == 60.0 for _what, point, _why in self.holes(set(self.world_rooms()), self.points)))

    def test_a_house_models_room_in_a_frame_with_land_is_held_unless_a_shell_stands_over_it(self):
        from bake.land_inputs import land_inputs
        self.inputs.modelled = MODELLED | {"20", "21"}
        _plates, held = land_inputs.plates_of(self.inputs)
        self.assertEqual(sorted(held.get("space:town", [])), ["20"])
        self.assertNotIn("space:bare", held)
        self.assertFalse(set(held.get("", [])) & {"20", "21", "45"})

    def test_a_held_room_cut_for_good_is_a_hole(self):
        self.whole.add((40, 0))
        self.assertTrue(any(point[0] == 40.0 for _what, point, _why in self.holes(set(self.world_rooms()), self.points)))


def inside(rect, point):
    return rect[0] < point[0] < rect[2] and rect[1] < point[1] < rect[3]


class Faults(unittest.TestCase):
    def test_a_gap_an_overlap_and_a_chain_with_no_end_are_faults(self):
        gap = {"frames": {"": {"base": "land", "storeys": {"0": {"0,0": [[-0.5, -0.5, 0.0, 0.5, [["land", ""]]]]}}}}}
        self.assertTrue(any("cover" in fault for fault in owners.faults(gap)))
        twice = {"frames": {"": {"base": "land", "storeys": {"0": {"0,0": [[-0.5, -0.5, 0.5, 0.5, [["land", ""]]], [-0.5, -0.5, 0.0, 0.5, [["land", ""]]]]}}}}}
        self.assertTrue(any("overlap" in fault for fault in owners.faults(twice)))
        open_end = {"frames": {"": {"base": "land", "storeys": {"0": {"0,0": [[-0.5, -0.5, 0.5, 0.5, [["room:1", "seen:1"]]]]}}}}}
        self.assertTrue(any("unconditional" in fault for fault in owners.faults(open_end)))


class StepFolders(unittest.TestCase):
    def test_missing_input_fails_even_with_a_copy_in_data_world(self):
        layout = {
            "_world_cells": {},
            "frames": {"frame_of": {"1": ""}},
            "rects": {},
            "claimed": {"cells": {"": {}}},
            "grounds": {"1": {"h": True}},
            "places": {},
        }
        frame_header = b'{"frames": {}}'
        world = {
            "box": {"west": 0, "north": 0},
            "surface": {"mask": {"width": 1, "height": 1, "file": "../../data/world/other_mask.bin"}},
        }
        edges = gzip.compress(b'{"world": {"1": [-0.5, -0.5, 1, 1, 0]}}')
        files = {
            "frame_land.bin": b"z" + zlib.compress(b"FLND" + struct.pack("<I", len(frame_header)) + frame_header),
            "heights.json": b'{"fixed": {"1": {"kind": "aloft"}, "2": {"arch": 0.5}}}',
            "surface_mask.bin": zlib.compress(b"\x01"),
            "world.json": json.dumps(world).encode(),
        }
        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder)
            producer = root / "7" / "out"
            inputs = root / "8o" / "in"
            output = root / "8o" / "out"
            fallback = root / "data" / "world"
            for directory in (producer, inputs, output, fallback):
                directory.mkdir(parents=True)
            for name, payload in files.items():
                (producer / name).write_bytes(payload)
                (fallback / name).write_bytes(payload)
                (inputs / name).symlink_to(Path("../../7/out") / name)
            (fallback / "other_mask.bin").write_bytes(b"invalid compressed mask")

            store_path = root / "pieces.sqlite"
            store = Store(store_path)
            try:
                state = {section: {} for section in baked_layout.SECTIONS}
                state["layout"] = layout
                with store.tx() as tx:
                    for (kind, key), value in baked_layout.split(state).items():
                        tx.put(kind, key, value, "layout")
                world_io.put_files(store, {world_io.EDGES: edges}, "world")
            finally:
                store.close()

            args = [f"--in={inputs}", f"--out={output}", f"--store={store_path}"]
            with chdir(root), patch.object(owners.paths, "ROOT", str(root)), redirect_stdout(StringIO()):
                self.assertEqual(owners.main(args), 0)
                self.assertEqual([path.name for path in output.iterdir()], ["ground_owners.json.gz"])
                store = Store(store_path)
                try:
                    read = owners.read(str(inputs), store)
                finally:
                    store.close()
                self.assertEqual((read.fixed, read.aloft), ({"1", "2"}, {"1"}))
                (output / "ground_owners.json.gz").unlink()
                for name in files:
                    with self.subTest(input=name):
                        link = inputs / name
                        link.unlink()
                        try:
                            with redirect_stderr(StringIO()) as errors:
                                self.assertEqual(owners.main(args), 1)
                            self.assertIn(str(link), errors.getvalue())
                            self.assertEqual(list(output.iterdir()), [])
                        finally:
                            link.symlink_to(Path("../../7/out") / name)
                store = Store(store_path)
                try:
                    with store.tx() as tx:
                        tx.remove(world_io.piece_kind(world_io.EDGES, "world"), world_io.EDGES, world_io.piece_by(world_io.EDGES))
                finally:
                    store.close()
                with redirect_stderr(StringIO()) as errors:
                    self.assertEqual(owners.main(args), 1)
                self.assertIn(world_io.piece_kind(world_io.EDGES, "world"), errors.getvalue())
                self.assertEqual(list(output.iterdir()), [])


if __name__ == "__main__":
    unittest.main()
