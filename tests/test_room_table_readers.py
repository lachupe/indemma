"""Nobody reads the map's rooms past the packed RoomTable (PERF.168), whatever the reader calls the map.

The holder is found by its declared type (tools/lib/gd_types.py), so a new name needs no new line here. A map or layout has
no `rooms`, `cells`, `server_ids` or `coordinate`; RoomTable and ExitRule are asked only for what they declare.

    python3 -m unittest tests.test_room_table_readers
"""
import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, "tools", "lib"))
import gd_types  # noqa: E402

FOLDERS = ("src", "tools", "bake", "tests")
HOLDERS = {"MapCatalogue", "MapLayout"}
DELETED = {"rooms", "cells", "server_ids", "coordinate"}
CLOSED = {"RoomTable", "ExitRule"}
INDEXED = ("get", "set", "[]")


def old_readers(project):
    found = project.missing_members(HOLDERS | CLOSED, {"RoomTable": INDEXED})
    return ["%s:%d: %s has no %s" % one for one in found if one[2] in CLOSED or one[3] in DELETED]


class TheTree(unittest.TestCase):
    def test_every_reader_asks_the_table(self):
        project = gd_types.Project.of_tree(ROOT, FOLDERS)
        self.assertLessEqual(HOLDERS | CLOSED, set(project.classes))
        self.assertEqual(old_readers(project), [])


CLASSES = {
    "table.gd": "class_name RoomTable\nextends RefCounted\n\nfunc has(id: String) -> bool:\n\treturn true\n",
    "rule.gd": "class_name ExitRule\nextends RefCounted\n\nstatic func open(entry: Dictionary) -> bool:\n\treturn true\n",
    "map.gd": "class_name MapCatalogue\nextends RefCounted\n\nvar room_table := RoomTable.new()\nvar layout: MapLayout\n",
    "layout.gd": "class_name MapLayout\nextends RefCounted\n\nvar room_table: RoomTable\n\nfunc catalogue() -> MapCatalogue:\n\treturn null\n",
    "port.gd": "class_name MapPort\nextends RefCounted\n\nvar held: MapCatalogue\n\nfunc catalogue() -> MapCatalogue:\n\treturn held\n",
    "ports.gd": "class_name Ports\nextends RefCounted\n\nvar map := MapPort.new()\n",
    "base.gd": "extends RefCounted\n\nvar town: MapCatalogue\n\nfunc made_up() -> MapCatalogue:\n\treturn null\n",
}


class Shapes(unittest.TestCase):
    def lines(self, text):
        project = gd_types.Project({**CLASSES, "reader.gd": text}, scenes={"world.tscn": "port.gd"})
        return [int(line.split(":")[1]) for line in old_readers(project)]

    def body(self, *lines, head="extends \"res://base.gd\"\n", given=""):
        return self.lines(head + "func run(" + given + ") -> void:\n" + "".join("\t%s\n" % line for line in lines))

    def test_a_parameter(self):
        self.assertEqual(self.body('var gate: String = "a" if 1 >= 0 and laid.rooms.has(into) else ""', given="laid: MapLayout"), [3])

    def test_a_static_function_over_many_lines(self):
        self.assertEqual(self.body("return room.is_empty() \\\n\t\tor not plan.rooms.has(room)", given="plan: MapLayout, room: String"), [4])

    def test_a_map_made_here(self):
        self.assertEqual(self.body("var names := MapCatalogue.new()", 'check(true, "%s" % names.rooms[id]["name"])'), [4])

    def test_a_map_made_here_for_a_holder_without_a_type(self):
        self.assertEqual(self.body("var names = MapCatalogue.new()", "var other", "other = names", "print(other.cells)"), [6])

    def test_a_write_into_a_map_a_function_made(self):
        self.assertEqual(self.body("var hall := made_up()", 'hall.rooms["40"]["fields"]["description"] = ["Smooth."]'), [4])

    def test_what_a_function_returns(self):
        self.assertEqual(self.body("var room: Dictionary = ports.map.catalogue().rooms[id]", given="ports: Ports"), [3])
        self.assertEqual(self.body("print(laid.catalogue().server_ids)", given="laid: MapLayout"), [3])

    def test_a_member_of_the_script_or_its_base(self):
        self.assertEqual(self.body("print(town.rooms)", "print(self.town.layout.cells)"), [3, 4])

    def test_a_loop_a_list_a_cast_and_a_lambda(self):
        self.assertEqual(self.body("for one: MapCatalogue in many:", "\tprint(one.rooms)"), [4])
        self.assertEqual(self.body("for one in many:", "\tprint(one.rooms, many[0].cells)", given="many: Array[MapCatalogue]"), [4, 4])
        self.assertEqual(self.body("print((thing as MapLayout).rooms)", given="thing: Object"), [3])
        self.assertEqual(self.body("run_later(func(laid: MapLayout) -> void:", "\tvar plan: MapLayout = laid", "\tprint(plan.rooms))"), [5])

    def test_a_scene_held_as_a_plain_node(self):
        head = 'extends "res://base.gd"\nvar app: Node3D\n'
        self.assertEqual(self.body('app = load("res://world.tscn").instantiate()', "print(app.held.rooms)", head=head), [5])
        self.assertEqual(self.body('var app: Node = (load("res://world.tscn") as PackedScene).instantiate()', "print(app.held.rooms)"), [4])

    def test_the_root_of_a_scene_tells_its_script(self):
        scene = ('[gd_scene format=3]\n\n[ext_resource type="Script" path="res://a.gd" id="1_a"]\n[ext_resource type="Script" path="res://b.gd" id="2_b"]\n'
                 '\n[node name="World" type="Node3D"]\nscript = ExtResource("2_b")\n\n[node name="Sun" type="Node3D" parent="."]\nscript = ExtResource("1_a")\n')
        self.assertEqual(gd_types.root_script(scene), "b.gd")

    def test_the_table_is_no_dictionary_and_the_old_rule_is_gone(self):
        self.assertEqual(self.body("print(town.room_table[id])", "print(town.room_table.get(id))", "ExitRule.of_room(town, id)"), [3, 4, 5])

    def test_what_is_no_old_reader(self):
        self.assertEqual(self.body(
            "print(town.room_table.has(id), town.layout.room_table.has(id))", 'print("town.rooms")', "# town.rooms",
            "var town: Dictionary = {}", "print(town.rooms, field.rooms)", "var found: Object = town.get(id)", given="field: Object"), [])


if __name__ == "__main__":
    unittest.main()
