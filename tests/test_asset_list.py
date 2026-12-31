"""tools/asset_list.py (FEAT.398): the asset list read from a bake's outputs, and the change between two lists, on small fixtures only.

    python3 -m unittest tests.test_asset_list
"""
import gzip
import json
import os
import shutil
import sys
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [ROOT, os.path.join(ROOT, "tools")]

import asset_list as al  # noqa: E402
from bake.shared import godot_variant  # noqa: E402

PIECES = {name: {"path": "res://assets/props/kit/%s.glb" % name, "kit": "kit"} for name in
          ("lone", "any_a", "any_b", "look_stone", "culture_x", "boulder", "wall_mod", "house", "gem", "gem_part", "leaf", "spare", "rule_spare")}
RULES = {"kinds": {
    "table": {"_comment": "mentions spare in prose", "pieces": [{"piece": "lone"}],
              "appearances": {"stone": {"piece": "look_stone"}, "dwarven": {"piece": "culture_x"}}},
    "chest": {"pieces": [{"piece": "any_a", "any": ["any_a", {"piece": "any_b", "culture": ["elven"]}]}]},
    "never": {"pieces": [{"piece": "rule_spare"}]}}}
OVERLAY = {"data": {"rooms": {"1": {"server_id": "r1", "baked_props": [{"prop": "table"}, {"prop": "chest@north"}]},
                              "2": {"server_id": "r2", "baked_props": [{"prop": "table:stone"}]}}}}
R1, R2 = "mume:r1", "mume:r2"
FAMILIES = {"families": {"rock": {"models": ["boulder"]}, "fence": {"models": ["any_a", "any_b"]}}}


def side_file(path, meshes, kits, edges, records):
    import numpy as np
    from bake.side_pieces import side_pieces_file
    head = json.dumps({"schema": side_pieces_file.SCHEMA, "meshes": meshes, "kits": {"meshes": kits}, "edges": edges, "count": len(records)}).encode()
    rec = np.zeros(len(records), side_pieces_file.RECORD)
    for i, (mesh, edge, variant) in enumerate(records):
        rec[i]["mesh"], rec[i]["edge"], rec[i]["variant"] = mesh, edge, variant
    body = rec.tobytes()
    with open(path, "wb") as handle:
        handle.write(b"SIDP" + len(head).to_bytes(4, "little") + head + body)


class Fixture(unittest.TestCase):
    def setUp(self):
        self.root = tempfile.mkdtemp()
        self.addCleanup(shutil.rmtree, self.root)
        put = lambda rel, data: self.put(rel, data)
        put(al.PIECES, {"pieces": PIECES})
        put(al.RULES, RULES)
        put(al.FAMILIES, FAMILIES)
        world = os.path.join(self.root, "world")
        os.makedirs(world)
        self.world = world
        with open(os.path.join(world, "overlay.var"), "wb") as handle:
            handle.write(godot_variant.file_bytes(OVERLAY))
        side_file(os.path.join(world, "side_pieces.bin"), ["rock", "fence", "kit:x/wall"],
                  {"kit:x/wall": {"path": PIECES["wall_mod"]["path"]}}, ["s1:north|s2:south", "s3:east|"], [(0, 0, 0), (0, 0, 0), (1, 1, 1), (2, 1, 0)])
        put("world/edges.json.gz", {"models": {"h1": PIECES["house"]["path"]},
                                    "edges": [{"a": "p1", "b": "p2", "portal": {"face": "b", "model": "res://assets/town/not_a_piece.glb"},
                                               "doorway": {"file": "cavekit/gate"}}]})
        put("world/surface.json", {"sockets": {"list": [{"id": "gem.a", "piece": "gem", "parts": [{"piece": "gem_part"}], "rooms": {"g1": "on"},
                                                         "laid": True, "drawn": True},
                                                        {"id": "gem.b", "piece": "spare", "rooms": {"g2": "on"}, "laid": True, "drawn": False}]}})
        put("world/mouth_seats.json", {"frames": {"m1:east": {"leaf": "leaf"}}})

    def put(self, rel, data):
        path = os.path.join(self.root, rel)
        os.makedirs(os.path.dirname(path), exist_ok=True)
        if rel.endswith(".gz"):
            with gzip.open(path, "wt", encoding="utf-8") as handle:
                json.dump(data, handle)
        else:
            with open(path, "w", encoding="utf-8") as handle:
                handle.write(data if isinstance(data, str) else json.dumps(data))

    def generate(self, named=None):
        data = al.generate(self.world, None, root=self.root, release="r", scan=False)
        if named:      # what model_census's scan would say, given by hand
            for name, labels in named.items():
                data["pieces"][name]["status"] = al.status_of([], [], labels)
        return data


class FromOutputs(Fixture):
    def test_props_kinds_through_the_rules(self):
        data = self.generate()
        rooms = data["rooms"]
        self.assertEqual(rooms[R1]["lone"], "drawn")              # the kind's lone piece
        self.assertEqual(rooms[R1]["any_a"], "may")               # one of an `any` list
        self.assertEqual(rooms[R1]["any_b"], "may")
        self.assertEqual(rooms[R2]["look_stone"], "drawn")        # the look the room's item names
        self.assertEqual(rooms[R2]["lone"], "may")                # swapped by that look
        self.assertNotIn("look_stone", rooms[R1])                 # a named look never stands in a room that names none
        self.assertEqual(rooms[R1]["culture_x"], "may")           # a culture's appearance may stand in any room of the kind
        self.assertNotIn("spare", rooms[R1])                      # a comment's prose names nothing

    def overlay(self, room, regions=None):
        with open(os.path.join(self.world, "overlay.var"), "wb") as handle:
            handle.write(godot_variant.file_bytes({"data": {"rooms": {"1": dict(room, server_id="r1")}, "regions": regions or {}}}))

    def test_a_hand_item_counts_its_own_pieces_or_else_its_kinds(self):
        self.overlay({"hand": [{"prop": "chest@north", "pieces": ["spare"]}, {"prop": "never"}]})
        data = self.generate()
        self.assertEqual(data["rooms"][R1], {"spare": "drawn", "rule_spare": "drawn"})

    def test_added_listed_and_scattered_items_count(self):
        self.overlay({"add": ["table:stone@north", {"prop": "never"}], "props": [{"prop": "chest"}], "accents": ["spare"]},
                     {"r": {"accents": ["boulder"]}})
        rooms = self.generate()["rooms"]
        self.assertEqual((rooms[R1]["look_stone"], rooms[R1]["rule_spare"], rooms[R1]["any_a"], rooms[R1]["spare"]),
                         ("drawn", "drawn", "may", "may"))
        self.assertEqual(rooms["region:r"]["boulder"], "may")

    def test_a_used_piece_names_its_stand_ins(self):
        self.put(al.RULES, dict(RULES, model_set={"replaced": {"lone": "gem"}, "light_of": {"gem": "spare", "rule_spare": "leaf"},
                                                  "light_pairs": {"look_stone": "boulder"}}))
        pieces = self.generate()["pieces"]
        self.assertEqual(pieces["spare"]["status"], "named")
        self.assertIn("stands for lone", pieces["spare"]["named_by"])
        self.assertIn("stands for look_stone", pieces["boulder"]["named_by"])
        self.assertNotIn("stands for rule_spare", pieces["leaf"]["named_by"])     # its owner is rule-only: nothing lays it

    def test_sides_portals_sockets_mouths(self):
        data = self.generate()
        rooms, pieces = data["rooms"], data["pieces"]
        self.assertEqual(rooms["s1"]["boulder"], "drawn")
        self.assertEqual(rooms["s3"]["any_b"], "drawn")
        self.assertNotIn("any_a", rooms["s3"])
        self.assertEqual(rooms["s3"]["wall_mod"], "drawn")
        self.assertEqual(pieces["boulder"]["by"], {"sides rock": 2})
        self.assertEqual(rooms["h1"]["house"], "drawn")
        self.assertEqual(data["files"], {"res://assets/cavekit/gate.glb": 2, "res://assets/town/not_a_piece.glb": 1})
        self.assertEqual(rooms["g1"], {"gem": "drawn", "gem_part": "drawn"})
        self.assertNotIn("g2", rooms)                               # a gem the fit check refused is not drawn
        self.assertEqual(rooms["m1"]["leaf"], "drawn")

    def test_status(self):
        data = self.generate()
        p = data["pieces"]
        self.assertEqual((p["lone"]["status"], p["lone"]["rooms"], p["lone"]["may_rooms"]), ("drawn", 1, 1))
        self.assertEqual(p["any_a"]["status"], "may")
        self.assertEqual(p["spare"]["status"], "unused")
        self.assertEqual(al.status_of([], [], {"rules kind never": {"kind": "rule", "n": 1}}), "rule-only")
        self.assertEqual(al.status_of([], [], {"code x": {"kind": "code", "n": 1}, "rules kind y": {"kind": "rule", "n": 1}}), "named")
        self.assertEqual(al.status_of([], [], {"model_doors:models": {"kind": "data", "n": 1}, "model_stand_ins:models": {"kind": "data", "n": 1}}), "unused")
        self.assertEqual(al.status_of([], [], {"model_doors:models": {"kind": "data", "n": 1}, "rules kind y": {"kind": "rule", "n": 1}}), "rule-only")
        self.assertEqual(al.status_of([], [], {"model_doors:models": {"kind": "data", "n": 1}, "code x": {"kind": "code", "n": 1}}), "named")
        self.assertEqual(sum(data["counts"].values()), len(PIECES))

    def test_a_mural_counts_by_the_picture_its_wall_row_names(self):
        names = ("mural_named", "mural_beside", "carved_tree_relief", "mural_framed", "mural_unnamed")
        self.put(al.PIECES, {"pieces": {**PIECES, **{n: {"path": "res://assets/murals/%s.tscn" % n} for n in names}}})
        self.put("data/props/murals.json", {"walls": {"mume:w1": {"pieces": [{"picture": "named", "also": ["mural_beside"]},
                                                              {"picture": "carved-tree"},
                                                              {"picture": "framed", "medium": "framed_painting"},
                                                              {"picture": "not-installed"}, {"picture": ""}]}},
                             "ceilings": {"mume:w2": {"picture": "res://assets/murals/sky.jpg"}}})
        data = self.generate()
        status = {n: data["pieces"][n]["status"] for n in names}
        self.assertEqual(status, {"mural_named": "may", "mural_beside": "may", "carved_tree_relief": "may",
                                  "mural_framed": "unused", "mural_unnamed": "unused"})
        self.assertEqual(data["rooms"]["mume:w1"], {"carved_tree_relief": "may", "mural_beside": "may", "mural_named": "may"})
        self.assertNotIn("res://assets/murals/sky.jpg", data["files"])

    def test_a_piece_an_attribute_picker_may_return_is_never_unused(self):
        way = {"kind": "stairs", "materials": ["stone"], "slope": 0.6}
        os.makedirs(os.path.join(self.root, "m"))
        open(os.path.join(self.root, "m", "house.glb"), "w").close()
        pieces = {"made_stair": {"way": way}, "made_slope": {"way": {"kind": "slope", "materials": ["rock"]}},
                  "made_house": {"path": "res://m/house.glb", "entrance": {"looks": ["cottage"]}},
                  "absent_house": {"path": "res://m/gone.glb", "entrance": {"looks": ["cottage"]}},
                  "hand_stair": {"way": dict(way, hand_only=True)}, "flat_stair": {"way": dict(way, slope=0)},
                  "no_look": {"entrance": {"looks": []}}}
        named = {name: {"model_doors:models": {"kind": "data", "n": 1}} for name in pieces}
        got = {name: row["status"] for name, row in al.assemble(al.Uses(pieces), named, root=self.root)["pieces"].items()}
        self.assertEqual(got, {"made_stair": "named", "made_slope": "named", "made_house": "named", "absent_house": "unused",
                               "hand_stair": "unused", "flat_stair": "unused", "no_look": "unused"})

    def test_the_way_picker_gives_the_mirrors_kinds(self):
        with open(os.path.join(ROOT, "tests", "fixtures", "way_pick.json"), encoding="utf-8") as f:
            rows = json.load(f)["rows"]
        self.assertTrue(rows)
        for row in rows:
            got = sorted(label[len("picker way "):] for label in al.picked_by("x", {"way": row["way"]}, {}) if label.startswith("picker way "))
            self.assertEqual(got, sorted(row["picked"]), row["name"])


class Change(unittest.TestCase):
    OLD = {"release": "a", "counts": {}, "pieces": {"kept": {"status": "drawn"}, "dropped": {"status": "may"}, "gone": {"status": "drawn"},
                                                     "woke": {"status": "unused"}}}
    NEW = {"release": "b", "counts": {"drawn": 2, "may": 0, "named": 0, "rule-only": 0, "unused": 3},
           "pieces": {"kept": {"status": "drawn"}, "dropped": {"status": "named"}, "woke": {"status": "drawn"},
                      "fresh": {"status": "unused"}, "fresh_drawn": {"status": "may"}}}

    def test_changes(self):
        self.assertEqual(al.changes(self.OLD, self.NEW), {"installed_unused": ["fresh"], "installed_drawn": ["fresh_drawn"],
                                                         "stopped": ["dropped"], "started": ["woke"], "removed": ["gone"]})

    def test_summary_names_the_change(self):
        text = "\n".join(al.summary(self.OLD, self.NEW))
        self.assertIn("since a", text)
        self.assertIn("newly installed, never drawn (1): fresh", text)
        self.assertIn("stopped being drawn (1): dropped", text)
        self.assertIn("no earlier list", "\n".join(al.summary(None, self.NEW)))

    def test_build_writes_latest_and_compares(self):
        folder = tempfile.mkdtemp()
        self.addCleanup(shutil.rmtree, folder)
        al.save(self.OLD, folder)
        path = al.save(self.NEW, folder)
        self.assertTrue(path.endswith("asset-list-b.json.gz"))
        self.assertEqual(al.read(os.path.join(folder, "latest.json.gz"))["release"], "b")


class Placed(unittest.TestCase):
    def test_placed_lists_existing_kits_first_then_pieces_by_rooms(self):
        root = tempfile.mkdtemp()
        self.addCleanup(shutil.rmtree, root)
        for rel in ("assets/kit/wall.glb", "assets/kit/door.glb", "assets/props/a.glb", "assets/props/b.glb",
                    "assets/props/named.glb", "assets/props/unused.glb"):
            os.makedirs(os.path.dirname(os.path.join(root, rel)), exist_ok=True)
            open(os.path.join(root, rel), "w").close()
        data = {"files": {"res://assets/kit/door.glb": 3, "res://assets/kit/wall.glb": 9, "res://assets/look/x/gate.glb": 50},
                "pieces": {"a": {"path": "res://assets/props/a.glb", "status": "may", "rooms": 0, "may_rooms": 4},
                           "b": {"path": "res://assets/props/b.glb", "status": "drawn", "rooms": 20, "may_rooms": 0},
                           "w": {"path": "res://assets/kit/wall.glb", "status": "drawn", "rooms": 99, "may_rooms": 0},
                           "n": {"path": "res://assets/props/named.glb", "status": "named", "rooms": 0, "may_rooms": 0},
                           "u": {"path": "res://assets/props/unused.glb", "status": "unused", "rooms": 0, "may_rooms": 0}}}
        self.assertEqual(al.placed(data, root), ["res://assets/kit/wall.glb", "res://assets/kit/door.glb",
                                                 "res://assets/props/b.glb", "res://assets/props/a.glb"])


if __name__ == "__main__":
    unittest.main()
