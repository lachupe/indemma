# tier: fast
import json
import os
import subprocess
import sys
from pathlib import Path

import pytest

from bake import map_seed
from tools.layout_editor.export import export_layout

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
