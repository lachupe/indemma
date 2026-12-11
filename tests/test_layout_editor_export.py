# tier: fast
import json
import os
import subprocess
import sys
import unittest
from pathlib import Path
from tempfile import TemporaryDirectory

from bake.shared import map_seed
from tools.layout_editor.export import check_after, export_draft, export_layout

SPACE = "space:fixture-gap"
NESTED = "space:silt-vault"
REALISED = "space:open-gallery"
AREA = "the Glass Valley"
WEST = 610101
EAST = 610102
ABOVE = 610103
FAR = 610104
OUTSIDE = 610105
GALLERY = 610106
VAULT = 610107
OTHER_AREA = 610108
CORNER = 610109


def write_json(path, data):
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(data), encoding="utf-8")


def make_room(number, key, name, exits=(), area=AREA, description=""):
    items = [("id", str(number)), ("name", name), ("terrain", "CAVERN"), ("area", area), ("coord", "100 200 30")]
    if description:
        items.append(("description", description))
    for direction, targets, flags in exits:
        items.append(("exit", map_seed.Exit(direction, [("to", str(target)) for target in targets] +
                                            [("exitflag", flag) for flag in flags])))
    return map_seed.Room(key, items)


def rooms_by_id(view):
    return {int(room["id"]): room for room in view["rooms"]}


def draft(name, frame, key, *, x, y, storey, w=1, h=1):
    return {
        "name": name,
        "open": frame or AREA,
        "frame": {"kind": "space" if frame else "world", "id": frame, "grid": 1},
        "note": "Try the higher ledge.",
        "words": "  Keep café and map:999999 together.\n  Move this room.\n",
        "moves": [{"key": key, "x": x, "y": y, "storey": storey, "w": w, "h": h}],
    }


def write_ticket(root, number, status, body, title=None):
    path = root / "docs/tasks/backlog/mapedits" / f"MAPEDIT.{number}.md"
    path.parent.mkdir(parents=True, exist_ok=True)
    heading = f"# MAPEDIT.{number} — {title}\n\n" if title else ""
    path.write_text(f'---\nid: "MAPEDIT.{number}"\nstatus: "{status}"\n---\n{heading}{body}\n', encoding="utf-8")


class LayoutEditorExport(unittest.TestCase):
    def setUp(self):
        directory = TemporaryDirectory()
        self.addCleanup(directory.cleanup)
        root = self.root = Path(directory.name)
        map_path = self.seed_path = root / "seed"
        seed = map_seed.Seed([], [
            make_room(WEST, "mume:81010", "Western Ledge", [
                ("east", [EAST, FAR, EAST, OUTSIDE, CORNER], ["EXIT"]),
                ("up", [ABOVE, FAR], ["EXIT"]),
                ("north", [FAR], ["NO_EXIT"]),
            ]),
            make_room(EAST, f"mm:{EAST}", "Eastern Ledge", [("west", [WEST], ["NO_MATCH"])]),
            make_room(ABOVE, f"mume:{WEST}", "Upper Landing", [("down", [WEST], ["EXIT"])]),
            make_room(FAR, f"mm:{FAR}", "Far Landing"),
            make_room(OUTSIDE, f"mm:{OUTSIDE}", "Valley Mouth", [("east", [GALLERY, WEST], ["EXIT"])]),
            make_room(GALLERY, f"mm:{GALLERY}", "Open Gallery"),
            make_room(VAULT, f"mm:{VAULT}", "Vault"),
            make_room(OTHER_AREA, f"mm:{OTHER_AREA}", "Glass Bridge", area="the Reed Valley"),
            make_room(CORNER, f"mm:{CORNER}", "Corner Ledge"),
        ], [])
        map_seed.write(map_path, seed)
        layout_path = self.layout_path = root / "layout.json"
        write_json(layout_path, {
            "spaces": {
                SPACE: {"parent": "", "display": "portal", "box": "[P: (10, -10), S: (3, 1)]", "members": 5},
                NESTED: {"parent": SPACE, "display": "Silt Vault", "members": 1},
                REALISED: {"parent": "", "display": "miniature", "members": 1},
            },
            "rooms": {
                WEST: [SPACE, SPACE, "(10.25, -9.75)", -2, "(0.5, 0.5)", False],
                EAST: [SPACE, SPACE, "(10.75, -9.75)", -2, "(0.5, 0.5)", False],
                ABOVE: [SPACE, SPACE, "(10.25, -9.75)", -1, "(0.5, 0.5)", False],
                FAR: [SPACE, SPACE, "(12.25, -9.75)", -1, "(0.5, 0.5)", False],
                OUTSIDE: ["", "", "(10.25, -9.75)", 0, "(0.5, 0.5)", False],
                GALLERY: ["", REALISED, "(10.75, -9.75)", 0, "(0.5, 0.5)", True],
                VAULT: [NESTED, NESTED, "(10.25, -9.75)", -4, "(0.5, 0.5)", False],
                OTHER_AREA: ["", "", "(10.25, -9.75)", 1, "(1, 1)", False],
                CORNER: [SPACE, SPACE, "(10.75, -9.25)", -2, "(0.5, 0.5)", False],
            },
            "portals": {SPACE: [["main", "door", "(10, -10)", "(1, 1)", 0, 0]]},
            "stale": [],
            "base_moved": [],
            "warnings": [],
        })
        write_json(root / "data/overlays/layout_hand.json", {
            "rooms": {"mume:81010": {"local": {"space": SPACE, "at": [10.25, -9.75, -2]}}},
            "spaces": {SPACE: {"name": "The Glass Caves", "display": "instance"}},
        })
        write_json(root / "tools/place_by_hand/squeeze.json", {
            "rooms": [{"room": f"map:{EAST}"}, {"room": f"mume:{WEST}"}],
            "spaces": {"space:silt-vault": {"add": [f"mm:{VAULT}"]}},
            "watch": [FAR],
        })

    def open_layout(self, name):
        return export_layout(self.layout_path, name, self.seed_path, root=self.root)

    def test_export_world_draft_cli(self):
        seed, root = self.seed_path, self.root
        source = root / "draft.json"
        data = draft("ridge", "", f"mm:{OTHER_AREA}", x=11.25, y=-9.5, storey=2)
        write_json(source, data)
        output = root / "layout_editor_ridge.json"
        tool = Path(__file__).resolve().parents[1] / "tools/layout_editor/export.py"
        run = subprocess.run([sys.executable, str(tool), "export-draft", str(source), f"--out={output}", f"--map={seed}"],
                             capture_output=True, text=True, check=True)
        result = json.loads(run.stdout)
        spec = json.loads(output.read_text())
        self.assertEqual(spec["name"], "layout_editor_ridge")
        self.assertTrue(spec["who"].startswith("the user, "))
        self.assertEqual(spec["spaces"], {})
        line, = spec["rooms"]
        self.assertEqual(result["lines"], [line])
        self.assertEqual(line, {
            "room": f"map:{OTHER_AREA}", "frame": "", "at": [11.25, -9.5, 2],
            "evidence": f"FEAT.562 layout editor draft ridge\n{data['note']}\n{data['words']}\nUndo: drop this line",
        })
        overlay = json.loads(Path(result["overlay"]).read_text())
        self.assertEqual((overlay["schema"], overlay["world"], overlay["spaces"]), (4, "mume", {}))
        self.assertEqual(overlay["rooms"], {f"mm:{OTHER_AREA}": {"position": {
            "at": line["at"], "origin": "hand", "evidence": line["evidence"],
        }}})

    def test_export_space_draft_identifies_and_replaces_the_held_line(self):
        layout, seed, root = self.layout_path, self.seed_path, self.root
        source = root / "draft.json"
        output = root / "tools/place_by_hand/layout_editor_shelf.json"
        key = "mume:81010"
        old = {"space": SPACE, "at": [10.25, -9.75, -2], "over": True,
               "evidence": "Earlier edit (tools/place_by_hand.py, earlier)"}
        old_spec = root / "tools/place_by_hand/older_shelf.json"
        old_layer = root / "data/overlays/layout_hand.json"
        write_json(old_spec, {"name": "earlier", "rooms": [{"room": f"map:{WEST}", "frame": SPACE, "at": old["at"]}]})
        write_json(old_layer, {"rooms": {key: {"local": old}}})
        write_json(source, draft("shelf", SPACE, key, x=10.5, y=-9.25, storey=-3, w=0.25, h=0.5))
        result = export_draft(source, output, seed, root=root, layout_path=layout)
        self.assertEqual(result["previous"], {key: ["tools/place_by_hand/older_shelf.json"]})
        line, = result["lines"]
        self.assertEqual(line["room"], f"map:{WEST}")
        self.assertEqual(line["frame"], SPACE)
        self.assertEqual(line["at"], [10.5, -9.25, -3])
        self.assertEqual(line["size"], [0.25, 0.5])
        self.assertEqual(line["supersedes"], {"local": old})
        self.assertIn("tools/place_by_hand/older_shelf.json", line["evidence"])
        self.assertEqual(json.loads(old_layer.read_text()), {"rooms": {key: {"local": old}}})
        self.assertEqual(json.loads(old_spec.read_text())["rooms"][0]["at"], old["at"])
        overlay_room = json.loads(Path(result["overlay"]).read_text())["rooms"][key]
        self.assertEqual(overlay_room["local"], {
            "space": SPACE, "at": line["at"], "origin": "hand", "over": True, "evidence": line["evidence"],
        })
        self.assertEqual(overlay_room["size"], {
            "cells": [0.25, 0.5], "in": "local", "origin": "hand", "evidence": line["evidence"],
        })

        write_json(source, draft("shelf", SPACE, key, x=10.5, y=-9.25, storey=-3))
        reset = export_draft(source, output, seed, root=root, layout_path=layout)
        self.assertEqual(reset["lines"][0]["size"], [1, 1])

    def test_export_names_an_older_spec_even_before_it_reaches_the_layer(self):
        seed, root = self.seed_path, self.root
        source = root / "draft.json"
        key = f"mm:{EAST}"
        write_json(source, draft("shelf", SPACE, key, x=10.5, y=-9.25, storey=-3))
        write_json(root / "tools/place_by_hand/first_shelf.json", {
            "name": "first-shelf", "who": "the user, 2026-11-22",
            "rooms": [{"room": f"map:{EAST}", "frame": SPACE, "at": [10, -9, -3]}],
        })
        result = export_draft(source, root / "layout_editor_shelf.json", seed, root=root)
        self.assertEqual(result["previous"], {key: ["tools/place_by_hand/first_shelf.json"]})
        self.assertNotIn("supersedes", result["lines"][0])

    def test_check_after_reports_differences_overlap_and_newly_broken_exits(self):
        before, seed, root = self.layout_path, self.seed_path, self.root
        source = root / "draft.json"
        after = root / "after.json"
        key = f"mm:{EAST}"
        data = draft("crossing", SPACE, key, x=10.5, y=-9.75, storey=-2, w=0.5, h=0.5)
        write_json(source, data)
        layout = json.loads(before.read_text())
        layout["rooms"][str(EAST)][2] = "(10.5, -9.75)"
        write_json(after, layout)
        report = check_after(source, after, seed, before_path=before)
        asked = {**{field: value for field, value in data["moves"][0].items() if field != "key"}, "frame": SPACE}
        self.assertEqual(report["placements"], [{"room": key, "asked": asked, "actual": asked, "difference": {}, "equal": True}])
        self.assertEqual(report["overlaps"], [["mume:81010", key]])
        self.assertEqual({(way["from"], way["to"]) for way in report["broken"]}, {("mume:81010", key), (key, "mume:81010")})
        self.assertTrue(all(not way["touching"] for way in report["broken"]))

        tool = Path(__file__).resolve().parents[1] / "tools/layout_editor/export.py"
        command = [sys.executable, str(tool), "check-after", str(source), str(after), f"--before={before}", f"--map={seed}"]
        self.assertEqual(subprocess.run(command, capture_output=True, text=True).returncode, 0)
        layout["rooms"][str(EAST)][2] = "(10.75, -9.75)"
        write_json(after, layout)
        mismatch = subprocess.run(command, capture_output=True, text=True)
        self.assertEqual(mismatch.returncode, 1)
        report = json.loads(mismatch.stdout)
        self.assertEqual(report["placements"][0]["difference"], {"x": 0.25})
        self.assertEqual(report["overlaps"], [])
        self.assertEqual(report["broken"], [])

        del layout["rooms"][str(EAST)]
        write_json(after, layout)
        missing = check_after(source, after, seed, before_path=before)["placements"][0]
        self.assertIsNone(missing["actual"])
        self.assertFalse(missing["equal"])

    def test_space_coordinates_and_exits(self):
        view = self.open_layout(SPACE)
        self.assertEqual(view["open"], {"requested": SPACE, "kind": "space", "id": SPACE})
        self.assertEqual(view["frame"], {"id": SPACE, "kind": "space", "grid": 1.0})
        self.assertEqual(view["storeys"], [-2, -1])
        rooms = rooms_by_id(view)
        self.assertEqual(set(rooms), {WEST, EAST, ABOVE, FAR, CORNER})
        self.assertEqual(rooms[WEST], {
            "key": "mume:81010", "id": str(WEST), "name": "Western Ledge", "terrain": "CAVERN",
            "x": 10.25, "y": -9.75, "storey": -2, "w": 0.5, "h": 0.5, "space": SPACE,
            "hand": True, "mapedits": [],
        })
        self.assertTrue(rooms[EAST]["hand"])
        self.assertTrue(rooms[ABOVE]["hand"])
        self.assertFalse(rooms[FAR]["hand"])
        exits = {(row["from"], row["to"], row["dir"]): (row["ud"], row["touching"]) for row in view["exits"]}
        self.assertEqual(len(view["exits"]), len(exits))
        self.assertEqual(exits, {
            ("mume:81010", f"mm:{EAST}", "e"): (False, True),
            ("mume:81010", f"mm:{FAR}", "e"): (False, False),
            ("mume:81010", f"mm:{CORNER}", "e"): (False, False),
            ("mume:81010", f"mume:{WEST}", "u"): (True, True),
            ("mume:81010", f"mm:{FAR}", "u"): (True, False),
            (f"mm:{EAST}", "mume:81010", "w"): (False, True),
            (f"mume:{WEST}", "mume:81010", "d"): (True, True),
        })

    def test_space_names_are_case_insensitive(self):
        view = self.open_layout("tHe gLaSs cAVEs")
        self.assertEqual(view["open"]["name"], "The Glass Caves")
        self.assertEqual(view["frame"]["id"], SPACE)
        self.assertTrue(rooms_by_id(self.open_layout("sILT VAULT"))[VAULT]["hand"])

    def test_world_area_and_box_use_resolved_frame(self):
        area = self.open_layout("THE GLASS VALLEY")
        self.assertEqual(area["open"]["name"], AREA)
        self.assertEqual(area["frame"], {"id": "", "kind": "world", "grid": 1.0})
        self.assertEqual(set(rooms_by_id(area)), {OUTSIDE, GALLERY})
        self.assertEqual(rooms_by_id(area)[GALLERY]["space"], REALISED)
        self.assertEqual(area["exits"], [
            {"from": f"mm:{OUTSIDE}", "to": f"mm:{GALLERY}", "dir": "e", "ud": False, "touching": True},
        ])

        all_levels = self.open_layout("11,-9,10,-10")
        self.assertEqual(all_levels["open"]["box"], [10, -10, 11, -9])
        self.assertEqual(set(rooms_by_id(all_levels)), {OUTSIDE, GALLERY, OTHER_AREA})
        self.assertEqual(all_levels["storeys"], [0, 1])
        lower_level = self.open_layout("10.25,-9.75,10.75,-9.75,0,-1")
        self.assertEqual(set(rooms_by_id(lower_level)), {OUTSIDE, GALLERY})
        with self.assertRaisesRegex(ValueError, "realised in another frame"):
            self.open_layout(REALISED)

    def test_world_opens_every_room_drawn_in_the_world_frame(self):
        view = self.open_layout(" wOrLd ")
        self.assertEqual(view["open"], {"requested": " wOrLd ", "kind": "world", "name": "World"})
        self.assertEqual(view["frame"], {"id": "", "kind": "world", "grid": 1.0})
        self.assertEqual(set(rooms_by_id(view)), {OUTSIDE, GALLERY, OTHER_AREA})
        self.assertEqual(view["storeys"], [0, 1])

    def test_entrances_follow_the_outside_rooms_and_attach_inside(self):
        layout = json.loads(self.layout_path.read_text())
        layout["spaces"][SPACE].update(front_room=str(OUTSIDE), front_side=2, front_into=str(WEST), door=0)
        layout["spaces"][NESTED].update(front_room=str(EAST), front_side=2, front_into=str(VAULT), door=0)
        layout["spaces"][REALISED].update(front_room=str(OUTSIDE), front_side=2, front_into=str(GALLERY), door=0)
        layout["portals"] = {
            SPACE: [
                [f"{OUTSIDE} east", "door", "(10.4, -9.75)", "(1, 1)", 270, 0],
                [f"{OTHER_AREA} down", "stairwell", "(10.25, -9.75)", "(0, 0)", 0, 1],
            ],
            NESTED: [
                [f"{EAST} east", "door", "(11, -9.75)", "(1, 1)", 270, -2],
                [f"{GALLERY} down", "stairwell", "(500, 300)", "(0, 0)", 0, -8],
            ],
        }
        write_json(self.layout_path, layout)
        main = {"space": SPACE, "name": "The Glass Caves", "x": 10.4, "y": -9.75, "storey": 0,
                "facing": 270, "look": "door", "front_room": f"mm:{OUTSIDE}"}
        fallback = {"space": REALISED, "name": "Open gallery", "x": 10.5, "y": -9.75, "storey": 0,
                    "facing": 270, "look": "front", "front_room": f"mm:{OUTSIDE}"}
        projected = {"space": NESTED, "name": "Silt Vault", "x": 10.75, "y": -9.75, "storey": 0,
                     "facing": 0, "look": "stairwell", "front_room": f"mm:{EAST}"}
        self.assertCountEqual(self.open_layout("world")["entrances"], [
            main, {**main, "x": 10.25, "storey": 1, "facing": 0, "look": "stairwell"}, fallback, projected,
        ])
        self.assertCountEqual(self.open_layout(AREA)["entrances"], [main, fallback, projected])
        self.assertEqual(self.open_layout("10.35,-10,10.45,-9.5,0,0")["entrances"], [main])
        space = self.open_layout(SPACE)
        self.assertEqual(space["attach"], {"front_room": f"mm:{OUTSIDE}", "front_side": 2, "front_into": "mume:81010",
                                          "inside_side": 0, "front_stair": ""})
        self.assertEqual(space["entrances"], [
            {"space": NESTED, "name": "Silt Vault", "x": 11, "y": -9.75, "storey": -2, "facing": 270,
             "look": "door", "front_room": f"mm:{EAST}"},
        ])
        miniature = self.open_layout(REALISED)
        self.assertTrue(miniature["read_only"])
        self.assertEqual(miniature["frame"]["id"], "")
        self.assertEqual(set(rooms_by_id(miniature)), {GALLERY})
        self.assertEqual(miniature["attach"]["front_into"], f"mm:{GALLERY}")
        self.assertEqual(miniature["entrances"], [projected])

    def test_mapedit_references_are_explicit_and_open(self):
        root = self.root
        write_ticket(root, 12, "open", f"Move map:{WEST} and room {EAST}. Check 2-{FAR} and MAPEDIT.{FAR}.",
                     title="Widen both ledges")
        write_ticket(root, 2, "needs-verification", f"Move `mume:{WEST}` and MMapper #{EAST}.")
        write_ticket(root, 3, "open", f"Move `mm:{EAST}` and {WEST} Western Ledge.\nRooms / stable keys: {CORNER}")
        write_ticket(root, 4, "open", f"Version {FAR}, {FAR} points, (1,{FAR},-2), map:{FAR}0, space:mm:{FAR}, mm:{WEST}.",
                     title="A ticket outside the layout")
        write_ticket(root, 5, "done", f"Move room {FAR}.", title="A closed ticket")
        write_ticket(root, 6, "superseded", f"Move room {FAR}.")
        capture = {"context": {"viewed_room": str(EAST)}, "rooms": [{"map_id": str(WEST)}, {"key": f"mume:{WEST}"}],
                   "picture": {"bytes": FAR}}
        write_ticket(root, 7, "open", f"```json\n{json.dumps(capture)}\n```")
        view = self.open_layout(SPACE)
        self.assertEqual(view["mapedit_titles"], {"MAPEDIT.12": "Widen both ledges"})
        rooms = rooms_by_id(view)
        self.assertEqual(rooms[WEST]["mapedits"], ["MAPEDIT.3", "MAPEDIT.7", "MAPEDIT.12"])
        self.assertEqual(rooms[EAST]["mapedits"], ["MAPEDIT.2", "MAPEDIT.3", "MAPEDIT.7", "MAPEDIT.12"])
        self.assertEqual(rooms[ABOVE]["mapedits"], ["MAPEDIT.2", "MAPEDIT.7"])
        self.assertEqual(rooms[CORNER]["mapedits"], ["MAPEDIT.3"])
        self.assertEqual(rooms[FAR]["mapedits"], [])

    def test_cli_stdout_and_file_with_standard_library(self):
        layout, seed, root = self.layout_path, self.seed_path, self.root
        repo = Path(__file__).resolve().parents[1]
        command = [sys.executable, "-S", str(repo / "tools/layout_editor/export.py"), f"--layout={layout}", f"--open={SPACE}"]
        stdout = subprocess.run([*command, f"--map={seed}"], cwd=root, check=True, capture_output=True, text=True)
        output = root / "editor.json"
        output_run = subprocess.run([*command, f"--out={output}"], cwd=root, env={**os.environ, "MUME_MAP": str(seed)},
                                    check=True, capture_output=True, text=True)
        self.assertEqual(output_run.stdout, "")
        self.assertEqual(stdout.stdout, output.read_text(encoding="utf-8"))
        data = json.loads(stdout.stdout)
        self.assertEqual(data["frame"]["id"], SPACE)
        self.assertEqual(set(rooms_by_id(data)), {WEST, EAST, ABOVE, FAR, CORNER})
