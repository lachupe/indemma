import json
import os
import sys
import unittest
from unittest import mock

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [ROOT]
from bake.layout_py import godot_math as gm  # noqa: E402
from bake.layout_py import map_layout, space_doors, space_schema  # noqa: E402
from bake.layout_py.godot_values import GodotObject, Vector2  # noqa: E402
from bake.shared import game_file, grid, mapxml  # noqa: E402
from tools import house_drawers  # noqa: E402

SPACE = "space:made-up"
LAYOUT = os.path.join(ROOT, "data", "world", "layout.var")
OVERLAYS = os.path.join(ROOT, "data", "overlays")
UNITS = os.path.join(ROOT, "tests", "fixtures", "parity", "house_units.json")
NORMALS = {"west": (-1.0, 0.0), "north": (0.0, 1.0), "east": (1.0, 0.0), "south": (0.0, -1.0)}
SIDES = ("west", "north", "east", "south")
EPSILON = 1e-4
HALF_CELL = 0.5


def made_up(at, size=(0.5, 0.4), **said):
    rooms = {rid: {"map_position_enu": [x, y, 0], "exits": {}, "fields": {}} for rid, x, y in (("1", 0, 0), ("3", 0, 9))}
    rooms["1"]["exits"]["north"] = {"flags": ["EXIT"], "outgoing": ["3"]}
    rooms["3"]["exits"]["south"] = {"flags": ["EXIT"], "outgoing": ["1"]}
    layout = map_layout.new(GodotObject("MapCatalogue", {"rooms": rooms, "cells": {}, "server_ids": {}}))
    front = {"room": "1", "dir": "north", "to": "3"}
    record = {"display": "portal", "front": front, "parent": "", "claimed": ["3"], "members": ["3"], "icon": "house",
              "entry": {}, "inside": False, "front_fit": {"at": Vector2(*at), "size": Vector2(*size), "toward": Vector2(*at), "facing": 0.0}}
    record.update(said)
    layout.frames.spaces[SPACE] = record
    layout.frames.order.append(SPACE)
    layout.doors.front_ways[SPACE] = front
    return layout


def placed(layout):
    with mock.patch.object(space_doors.ml, "resolve_key", lambda _layout, key: key):
        space_doors.place_side_doors(layout)
        space_doors.write_way_fronts(layout)
    return layout.doors


class TheHouseStandingBeforeAWay(unittest.TestCase):
    def test_a_house_centred_on_the_cells_edge_is_before_the_way(self):
        found = placed(made_up((0.0, 0.5))).props.get("way_fronts", {})
        self.assertEqual(list(found), ["1"])
        entry = found["1"][SIDES.index("north")]
        self.assertEqual(entry["space"], SPACE)
        for found_value, expected in ((entry["at"].x, 0.0), (entry["at"].y, 0.5), (entry["size"].x, 0.5), (entry["size"].y, 0.4)):
            self.assertAlmostEqual(found_value, expected * grid.CELL_UNITS, places=5)

    def test_a_house_not_before_the_way_is_not(self):
        for name, at, said in (("past the cell", (0.0, 0.75), {}), ("behind the middle", (0.0, -0.3), {}), ("off the line", (0.3, 0.4), {}),
                               ("hidden", (0.0, 0.3), {"display": "hidden"}), ("own cells", (0.0, 0.3), {"footprint_by": "own cells"}),
                               ("in another frame", (0.0, 0.3), {"parent": "space:other"})):
            with self.subTest(name):
                self.assertEqual(placed(made_up(at, **said)).props.get("way_fronts", {}), {})

    def test_a_room_of_a_miniature_drawn_beside_the_house_is_asked_where_it_is_drawn(self):
        layout = made_up((0.0, 0.5))
        layout.frames.frame_of["1"] = "space:mini"
        layout.rects.realised["1"] = ""
        self.assertEqual(list(placed(layout).props.get("way_fronts", {})), ["1"])

    def test_a_house_in_a_miniature_stands_where_it_is_drawn(self):
        layout = made_up((0.0, 4.0), parent="space:mini")
        half = gm.Transform3D(0.5, 0.0, 0.0, 0.0, 0.5, 0.0, 0.0, 0.0, 0.5, 0.0, 0.0, 0.0)
        layout.frames.spaces["space:mini"] = {"display": "miniature", "parent": "", "transform": half, "claimed": [], "members": []}
        layout.doors.front_ways["space:mini"] = {"room": "9", "dir": "north"}
        layout.rects.realised["1"] = ""
        layout.rects.centres["1"] = Vector2(0.0, 1.6)
        entry = placed(layout).props["way_fronts"]["1"][SIDES.index("north")]
        for found_value, expected in ((entry["at"].x, 0.0), (entry["at"].y, 0.4), (entry["size"].x, 0.25), (entry["size"].y, 0.2)):
            self.assertAlmostEqual(found_value, expected * grid.CELL_UNITS, places=5)

    def test_a_house_on_half_the_far_edge_leaves_the_way_to_the_shared_side(self):
        self.assertEqual(placed(made_up((0.875, 1.125), (1.75, 1.25))).props.get("way_fronts", {}), {})

    def test_a_small_room_wholly_inside_a_house_has_no_front(self):
        layout = made_up((0.0, 0.05))
        layout.rects.sizes["1"] = Vector2(0.2, 0.2)
        self.assertEqual(placed(layout).props.get("way_fronts", {}), {})

    def test_the_house_of_a_sized_room_is_told_in_the_rooms_own_units(self):
        layout = made_up((0.0, 0.5))
        layout.rects.sizes["1"] = Vector2(1.0, 2.0)
        entry = placed(layout).props["way_fronts"]["1"][SIDES.index("north")]
        for found_value, expected in ((entry["at"].x, 0.0), (entry["at"].y, 4.0), (entry["size"].x, 8.0), (entry["size"].y, 3.2)):
            self.assertAlmostEqual(found_value, expected, places=5)

    def test_the_rooms_own_units_answer_the_rows_the_game_answers(self):
        with open(UNITS, encoding="utf-8") as handle:
            rows = json.load(handle)["rows"]
        for row in rows:
            with self.subTest(row["name"]):
                scale, move = row["scale"], row["move"]
                into = gm.Transform3D(scale, 0.0, 0.0, 0.0, scale, 0.0, 0.0, 0.0, scale, move[0], 0.0, move[1])
                found = space_doors.in_room_units(into, Vector2(*row["centre"]), Vector2(*row["own"]), Vector2(*row["at"]), Vector2(*row["size"]))
                for found_value, expected in zip((*found["at"], *found["size"]), (*row["want_at"], *row["want_size"]), strict=True):
                    self.assertAlmostEqual(found_value, expected, places=4)

    def test_the_new_fact_changes_nothing_else_the_side_records_are_read_from(self):
        with mock.patch.object(space_doors, "write_way_fronts", return_value=None, create=True):
            before = made_up((0.0, 0.5))
            old = placed(before)
        after = made_up((0.0, 0.5))
        new = placed(after)
        for name in old.props:
            if name != "way_fronts":
                self.assertEqual(repr(old.props[name]), repr(new.props[name]), name)
        side = SIDES.index("north")
        self.assertEqual(space_doors.inner_footprint(after, "1", side), {})
        self.assertEqual(space_doors.outer_portal(after, "1", side), space_doors.outer_portal(before, "1", side))

    def test_no_bake_of_side_records_reads_it(self):
        for folder in ("bake/room_rules", "bake/edges"):
            for top, _, names in os.walk(os.path.join(ROOT, folder)):
                for name in names:
                    if name.endswith(".py"):
                        with open(os.path.join(top, name), encoding="utf-8") as handle:
                            self.assertNotIn("way_fronts", handle.read(), name)


def stored():
    tables = game_file.read_file(LAYOUT)["tables"]
    held = house_drawers.dict_rows(tables["fields"], {"layout/frames", "layout/doors", "layout/places", "layout/rects"})
    found = {}
    for name, row in held.items():
        ref = str(next(iter(row.values()))["@"])
        found[name.split("/")[1]] = house_drawers.dict_rows(tables["objects"], {ref})[ref]
    return found


def world_name(frame):
    return "" if str(frame or "") == "world" else str(frame or "")


def drawn_house(spaces, front_ways, record):
    fit = record["front_fit"]
    at = (fit["at"][0] * grid.CELL_UNITS, 0.0, -fit["at"][1] * grid.CELL_UNITS)
    east, north = (fit["size"][0], 0.0, 0.0), (0.0, 0.0, -fit["size"][1])
    up = world_name(record.get("parent"))
    while up in spaces and str(spaces[up].get("display", "")) == "miniature" \
            and str(front_ways.get(up, {}).get("dir", "")) in SIDES:
        into = gm.Transform3D(*spaces[up]["transform"])
        at = gm.transform_xform(into, gm.v3(*at))
        east = gm.basis_xform(gm.transform_basis(into), gm.v3(*east))
        north = gm.basis_xform(gm.transform_basis(into), gm.v3(*north))
        up = world_name(spaces[up].get("parent"))
    return up, (at[0] / grid.CELL_UNITS, -at[2] / grid.CELL_UNITS), \
        (abs(east[0]) + abs(north[0]), abs(east[2]) + abs(north[2]))


def side_keyed(table):
    return {(str(room), int(side)) for room, sides in table.items() for side in sides}


def overlay(name):
    with open(os.path.join(OVERLAYS, name), encoding="utf-8") as handle:
        return json.load(handle)


def hand_rect(row):
    at, size = (row.get("local") or row["position"])["at"], row.get("size", {}).get("cells", (1.0, 1.0))
    return at[0] - size[0] * 0.5, at[1] - size[1] * 0.5, at[0] + size[0] * 0.5, at[1] + size[1] * 0.5


def full_size_plots(hand, found):
    for space, record in sorted(hand["spaces"].items()):
        front = str(record.get("front", ""))
        plot = record.get("portals", {}).get(front, {})
        if record.get("display") == "miniature" and record.get("scale") == 1.0 and "at" in plot and "size" in plot:
            held = [row for row in hand["rooms"].values() if row.get("local", {}).get("space") == space]
            members = set(found["spaces"].get(space, {}).get("rooms", ()))
            yield space, front, plot, held, members


class ThePlotAHandStatesForAHouse(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.hand, cls.found = overlay("layout_hand.json"), overlay("found.json")

    def test_a_house_at_full_size_stands_on_the_plot_its_rooms_fill(self):
        for space, _front, plot, held, members in full_size_plots(self.hand, self.found):
            if not members or len(held) != len(members):
                continue
            with self.subTest(space):
                rects = [hand_rect(row) for row in held]
                filled = (max(r[2] for r in rects) - min(r[0] for r in rects), max(r[3] for r in rects) - min(r[1] for r in rects))
                for stated, own in zip(plot["size"], filled, strict=True):
                    self.assertAlmostEqual(stated, own, places=4)

    def test_a_house_at_full_size_begins_where_the_room_before_it_ends(self):
        for space, front, plot, _held, _members in full_size_plots(self.hand, self.found):
            room, direction = front.rsplit(" ", 1)
            before = self.hand["rooms"].get(room, {})
            if direction not in NORMALS or not (before.get("local") or before.get("position")):
                continue
            with self.subTest(space):
                normal, rect = NORMALS[direction], hand_rect(before)
                axis = 0 if normal[0] else 1
                edge = max(rect[axis] * normal[axis], rect[axis + 2] * normal[axis])
                near = plot["at"][axis] * normal[axis] - plot["size"][axis] * 0.5
                self.assertGreaterEqual(near, edge - EPSILON)


class EveryWayIntoAHouseOnTheMap(unittest.TestCase):
    def test_a_house_standing_before_a_way_in_has_its_front_in_the_layout(self):
        if not os.path.exists(LAYOUT) or not os.path.exists(mapxml.default_map()):
            self.skipTest("no baked world")
        layout = stored()
        frames, doors, rects = layout["frames"], layout["doors"], layout["rects"]
        if "way_fronts" not in doors:
            self.skipTest("the world was baked before the way fronts (NEEDS BAKE)")
        local = {str(k): v for k, v in layout["places"]["local"].items()}
        rooms = {str(room.id): room for room in mapxml.rooms_of(mapxml.default_map())}
        frame_of = {str(k): world_name(v) for k, v in frames["frame_of"].items()}
        frame_of.update({str(k): world_name(v) for k, v in rects["realised"].items()})
        centres = {str(k): v for k, v in rects["centres"].items()}
        sizes = {str(k): v for k, v in rects["sizes"].items()}
        front_ways = {str(k): v for k, v in doors["front_ways"].items()}
        spaces = {str(k): v for k, v in frames["spaces"].items()}
        into = {}
        for room in rooms.values():
            for way in room.exits:
                for target in map(str, way.to):
                    into.setdefault(target, []).append((str(room.id), way.dir))
        have = side_keyed(doors.get("way_fronts", {}))
        wanted = {}
        for space, record in spaces.items():
            fit = record.get("front_fit", {})
            front = record.get("front", {})
            if str(record.get("display", "")) == "hidden" or space_schema.door_only(record) or "at" not in fit or "size" not in fit:
                continue
            if record.get("inside") and front.get("dir") in SIDES:
                have.add((str(front["room"]), SIDES.index(front["dir"])))
            if str(record.get("footprint_by", "")) == "own cells":
                continue
            frame, house_at, house_size = drawn_house(spaces, front_ways, record)
            own = set(map(str, record["claimed"]))
            members = set(map(str, record["members"]))
            faces = {(str(front.get("room", "")), str(front.get("dir", "")))}
            faces |= {way for member in members & own for way in into.get(member, ()) if way[0] not in own}
            faces |= {(str(hand.get("room", "")), str(hand.get("side", ""))) for hand in record.get("hand_ways", [])
                      if isinstance(hand, dict) and str(hand.get("display", "")) == "portal"}
            for room, direction in faces:
                if direction not in SIDES or room not in rooms or frame_of.get(room, "") != frame:
                    continue
                centre = centres.get(room)
                cell = local.get(room) or (rooms[room].x, rooms[room].y)
                x, y = (centre[0], centre[1]) if centre is not None else (cell[0], cell[1])
                normal = NORMALS[direction]
                across = normal[0] != 0.0
                rel = (house_at[0] - x, house_at[1] - y)
                out = rel[0] * normal[0] + rel[1] * normal[1]
                along = rel[1] if across else rel[0]
                depth, width = (house_size[0], house_size[1]) if across else (house_size[1], house_size[0])
                reach = sizes.get(room, (1.0, 1.0))[0 if across else 1] * 0.5
                if out > EPSILON and -reach - EPSILON < out - depth * 0.5 < HALF_CELL - EPSILON and abs(along) < width * 0.5 - EPSILON:
                    wanted[(room, SIDES.index(direction))] = space
        without = sorted("%s:%s %s" % (room, SIDES[side], space) for (room, side), space in wanted.items() if (room, side) not in have)
        self.assertEqual(without, [], "%d of %d ways into a house standing before them have no front" % (len(without), len(wanted)))


if __name__ == "__main__":
    unittest.main()
