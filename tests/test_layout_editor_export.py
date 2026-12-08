# tier: fast
import json
import os
import subprocess
import sys
from pathlib import Path

import pytest

from bake import map_seed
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


def make_room(number, key, name, exits=(), area=AREA):
    items = [("id", str(number)), ("name", name), ("terrain", "CAVERN"), ("area", area), ("coord", "100 200 30")]
    for direction, targets, flags in exits:
        items.append(("exit", map_seed.Exit(direction, [("to", str(target)) for target in targets] +
                                            [("exitflag", flag) for flag in flags])))
    return map_seed.Room(key, items)


@pytest.fixture
def inputs(tmp_path):
    map_path = tmp_path / "seed"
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
    layout_path = tmp_path / "layout.json"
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
    write_json(tmp_path / "data/overlays/layout_hand.json", {
        "rooms": {"mume:81010": {"local": {"space": SPACE, "at": [10.25, -9.75, -2]}}},
        "spaces": {SPACE: {"name": "The Glass Caves", "display": "instance"}},
    })
    write_json(tmp_path / "tools/place_by_hand/squeeze.json", {
        "rooms": [{"room": f"map:{EAST}"}, {"room": f"mume:{WEST}"}],
        "spaces": {"space:silt-vault": {"add": [f"mm:{VAULT}"]}},
        "watch": [FAR],
    })
    return layout_path, map_path, tmp_path


def opened(inputs, request):
    layout_path, map_path, root = inputs
    return export_layout(layout_path, request, map_path, root=root)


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


def test_export_world_draft_cli(inputs):
    _layout, seed, root = inputs
    source = root / "draft.json"
    data = draft("ridge", "", f"mm:{OTHER_AREA}", x=11.25, y=-9.5, storey=2)
    write_json(source, data)
    output = root / "layout_editor_ridge.json"
    tool = Path(__file__).resolve().parents[1] / "tools/layout_editor/export.py"
    run = subprocess.run([sys.executable, str(tool), "export-draft", str(source), f"--out={output}", f"--map={seed}"],
                         capture_output=True, text=True, check=True)
    result = json.loads(run.stdout)
    spec = json.loads(output.read_text())
    assert spec["name"] == "layout_editor_ridge"
    assert spec["who"].startswith("the user, ")
    assert spec["spaces"] == {}
    line, = spec["rooms"]
    assert result["lines"] == [line]
    assert line == {
        "room": f"map:{OTHER_AREA}", "frame": "", "at": [11.25, -9.5, 2],
        "evidence": f"FEAT.562 layout editor draft ridge\n{data['note']}\n{data['words']}\nUndo: drop this line",
    }
    overlay = json.loads(Path(result["overlay"]).read_text())
    assert (overlay["schema"], overlay["world"], overlay["spaces"]) == (4, "mume", {})
    assert overlay["rooms"] == {f"mm:{OTHER_AREA}": {"position": {
        "at": line["at"], "origin": "hand", "evidence": line["evidence"],
    }}}


def test_export_space_draft_identifies_and_replaces_the_held_line(inputs):
    layout, seed, root = inputs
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
    assert result["previous"] == {key: ["tools/place_by_hand/older_shelf.json"]}
    line, = result["lines"]
    assert line["room"] == f"map:{WEST}"
    assert line["frame"] == SPACE
    assert line["at"] == [10.5, -9.25, -3]
    assert line["size"] == [0.25, 0.5]
    assert line["supersedes"] == {"local": old}
    assert "tools/place_by_hand/older_shelf.json" in line["evidence"]
    assert json.loads(old_layer.read_text()) == {"rooms": {key: {"local": old}}}
    assert json.loads(old_spec.read_text())["rooms"][0]["at"] == old["at"]
    overlay_room = json.loads(Path(result["overlay"]).read_text())["rooms"][key]
    assert overlay_room["local"] == {"space": SPACE, "at": line["at"], "origin": "hand",
                                     "over": True, "evidence": line["evidence"]}
    assert overlay_room["size"] == {"cells": [0.25, 0.5], "in": "local", "origin": "hand", "evidence": line["evidence"]}

    write_json(source, draft("shelf", SPACE, key, x=10.5, y=-9.25, storey=-3))
    reset = export_draft(source, output, seed, root=root, layout_path=layout)
    assert reset["lines"][0]["size"] == [1, 1]


def test_export_names_an_older_spec_even_before_it_reaches_the_layer(inputs):
    _layout, seed, root = inputs
    source = root / "draft.json"
    key = f"mm:{EAST}"
    write_json(source, draft("shelf", SPACE, key, x=10.5, y=-9.25, storey=-3))
    write_json(root / "tools/place_by_hand/first_shelf.json", {
        "name": "first-shelf", "who": "the user, 2026-11-22",
        "rooms": [{"room": f"map:{EAST}", "frame": SPACE, "at": [10, -9, -3]}],
    })
    result = export_draft(source, root / "layout_editor_shelf.json", seed, root=root)
    assert result["previous"] == {key: ["tools/place_by_hand/first_shelf.json"]}
    assert "supersedes" not in result["lines"][0]


def test_check_after_reports_differences_overlap_and_newly_broken_exits(inputs):
    before, seed, root = inputs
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
    assert report["placements"] == [{"room": key, "asked": asked, "actual": asked, "difference": {}, "equal": True}]
    assert report["overlaps"] == [["mume:81010", key]]
    assert {(way["from"], way["to"]) for way in report["broken"]} == {("mume:81010", key), (key, "mume:81010")}
    assert all(not way["touching"] for way in report["broken"])

    tool = Path(__file__).resolve().parents[1] / "tools/layout_editor/export.py"
    command = [sys.executable, str(tool), "check-after", str(source), str(after), f"--before={before}", f"--map={seed}"]
    assert subprocess.run(command, capture_output=True, text=True).returncode == 0
    layout["rooms"][str(EAST)][2] = "(10.75, -9.75)"
    write_json(after, layout)
    mismatch = subprocess.run(command, capture_output=True, text=True)
    assert mismatch.returncode == 1
    report = json.loads(mismatch.stdout)
    assert report["placements"][0]["difference"] == {"x": 0.25}
    assert report["overlaps"] == report["broken"] == []

    del layout["rooms"][str(EAST)]
    write_json(after, layout)
    missing = check_after(source, after, seed, before_path=before)["placements"][0]
    assert missing["actual"] is None
    assert not missing["equal"]


def test_space_coordinates_and_exits(inputs):
    view = opened(inputs, SPACE)
    assert view["open"] == {"requested": SPACE, "kind": "space", "id": SPACE}
    assert view["frame"] == {"id": SPACE, "kind": "space", "grid": 1.0}
    assert view["storeys"] == [-2, -1]
    rooms = rooms_by_id(view)
    assert set(rooms) == {WEST, EAST, ABOVE, FAR, CORNER}
    assert rooms[WEST] == {
        "key": "mume:81010", "id": str(WEST), "name": "Western Ledge", "terrain": "CAVERN",
        "x": 10.25, "y": -9.75, "storey": -2, "w": 0.5, "h": 0.5, "space": SPACE,
        "hand": True, "mapedits": [],
    }
    assert rooms[EAST]["hand"] and rooms[ABOVE]["hand"]
    assert not rooms[FAR]["hand"]
    exits = {(row["from"], row["to"], row["dir"]): (row["ud"], row["touching"]) for row in view["exits"]}
    assert len(view["exits"]) == len(exits)
    assert exits == {
        ("mume:81010", f"mm:{EAST}", "e"): (False, True),
        ("mume:81010", f"mm:{FAR}", "e"): (False, False),
        ("mume:81010", f"mm:{CORNER}", "e"): (False, False),
        ("mume:81010", f"mume:{WEST}", "u"): (True, True),
        ("mume:81010", f"mm:{FAR}", "u"): (True, False),
        (f"mm:{EAST}", "mume:81010", "w"): (False, True),
        (f"mume:{WEST}", "mume:81010", "d"): (True, True),
    }


def test_space_names_are_case_insensitive(inputs):
    view = opened(inputs, "tHe gLaSs cAVEs")
    assert view["open"]["name"] == "The Glass Caves"
    assert view["frame"]["id"] == SPACE
    assert rooms_by_id(opened(inputs, "sILT VAULT"))[VAULT]["hand"]


def test_world_area_and_box_use_resolved_frame(inputs):
    area = opened(inputs, "THE GLASS VALLEY")
    assert area["open"]["name"] == AREA
    assert area["frame"] == {"id": "", "kind": "world", "grid": 1.0}
    assert set(rooms_by_id(area)) == {OUTSIDE, GALLERY}
    assert rooms_by_id(area)[GALLERY]["space"] == REALISED
    assert area["exits"] == [{"from": f"mm:{OUTSIDE}", "to": f"mm:{GALLERY}", "dir": "e", "ud": False, "touching": True}]

    all_levels = opened(inputs, "11,-9,10,-10")
    assert all_levels["open"]["box"] == [10, -10, 11, -9]
    assert set(rooms_by_id(all_levels)) == {OUTSIDE, GALLERY, OTHER_AREA}
    assert all_levels["storeys"] == [0, 1]
    lower_level = opened(inputs, "10.25,-9.75,10.75,-9.75,0,-1")
    assert set(rooms_by_id(lower_level)) == {OUTSIDE, GALLERY}
    with pytest.raises(ValueError, match="realised in another frame"):
        opened(inputs, REALISED)


def write_ticket(root, number, status, body, title=None):
    path = root / "docs/tasks/backlog/mapedits" / f"MAPEDIT.{number}.md"
    path.parent.mkdir(parents=True, exist_ok=True)
    heading = f"# MAPEDIT.{number} — {title}\n\n" if title else ""
    path.write_text(f'---\nid: "MAPEDIT.{number}"\nstatus: "{status}"\n---\n{heading}{body}\n', encoding="utf-8")


def test_mapedit_references_are_explicit_and_open(inputs):
    root = inputs[2]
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
    view = opened(inputs, SPACE)
    assert view["mapedit_titles"] == {"MAPEDIT.12": "Widen both ledges"}
    rooms = rooms_by_id(view)
    assert rooms[WEST]["mapedits"] == ["MAPEDIT.3", "MAPEDIT.7", "MAPEDIT.12"]
    assert rooms[EAST]["mapedits"] == ["MAPEDIT.2", "MAPEDIT.3", "MAPEDIT.7", "MAPEDIT.12"]
    assert rooms[ABOVE]["mapedits"] == ["MAPEDIT.2", "MAPEDIT.7"]
    assert rooms[CORNER]["mapedits"] == ["MAPEDIT.3"]
    assert rooms[FAR]["mapedits"] == []


def test_cli_stdout_and_file_with_standard_library(inputs):
    layout, seed, root = inputs
    repo = Path(__file__).resolve().parents[1]
    command = [sys.executable, "-S", str(repo / "tools/layout_editor/export.py"), f"--layout={layout}", f"--open={SPACE}"]
    stdout = subprocess.run([*command, f"--map={seed}"], cwd=root, check=True, capture_output=True, text=True)
    output = root / "editor.json"
    output_run = subprocess.run([*command, f"--out={output}"], cwd=root, env={**os.environ, "MUME_MAP": str(seed)},
                                check=True, capture_output=True, text=True)
    assert output_run.stdout == ""
    assert stdout.stdout == output.read_text(encoding="utf-8")
    data = json.loads(stdout.stdout)
    assert data["frame"]["id"] == SPACE
    assert set(rooms_by_id(data)) == {WEST, EAST, ABOVE, FAR, CORNER}
