import json
import os
from typing import NamedTuple

FOLDERS = os.path.join("bake", "folders.json")


def read(project):
    with open(os.path.join(project, FOLDERS), encoding="utf-8") as handle:
        return json.load(handle)


def codes(doc):
    return {name: record for step in doc["steps"].values() for name, record in (step.get("code") or {}).items()}


def rows(doc):
    return {name: record for step in doc["steps"].values() for name, record in (step.get("rows") or {}).items()}


def row_of(record, code):
    if "code" in record:
        python, extra = code[record["code"]]["python"], code[record["code"]].get("stop", [])
    else:
        python, extra = record["python"], record.get("stop", [])
    return tuple(python), tuple(extra)


TILE_STAGES = ("land", "world")
REAL_PASS = "real"
FIRST_TRIAL_PASS = "trial-a"
LATER_TRIAL_PASS = "trial-b"
LAND_PASSES = (REAL_PASS, FIRST_TRIAL_PASS, LATER_TRIAL_PASS)


class Code(NamedTuple):
    python: tuple = ()
    godot: tuple = ()
    files: tuple = ()
    rows: tuple = ()
    entry: str = ""
    always: str = ""


GODOT_RUN = "run.sh"
FOUND = ("tools/found.gd", "bake/steps/found_tool.gd")
WAYS = ("bake/steps/bake_ways.gd", "bake/ways/way_rules.gd", "src/shared/map/way_records.gd")
FOUND_WRITES = "writes the found layer under data/, which has one writer"
RELEASE_STEPS = {
    "1": Code(godot=FOUND, files=("tools/found_refresh.sh", GODOT_RUN), always=FOUND_WRITES),
    "1s": Code(python=("readings_sides",), always=FOUND_WRITES),
    "2": Code(python=("bake.facts.transform_facts",), entry="bake.facts.transform_facts"),
    "2p": Code(python=("bake.people.transform_people",), entry="bake.people.transform_people"),
    "3l": Code(python=("bake.layout_rooms.transform_layout_rooms",), godot=("bake/steps/layout_rooms.gd",), files=(GODOT_RUN,), entry="bake.layout_rooms.transform_layout_rooms"),
    "3": Code(python=("bake.edges.transform_edges",), entry="bake.edges.transform_edges"),
    "3r": Code(python=("bake.rooms.transform_rooms", "bake.room_rules.room_facts", "bake.room_rules.side_records"), entry="bake.rooms.transform_rooms"),
    "4": Code(godot=FOUND + ("bake/steps/bake_facts.gd",), files=(GODOT_RUN,)),
    "5": Code(python=("world_bake",), entry="world_bake"),
    "6e": Code(python=("bake.edge_land.transform_edge_land",), godot=("bake/steps/edge_land.gd",), files=(GODOT_RUN,), entry="bake.edge_land.transform_edge_land"),
    "6c": Code(python=("bake.cave_shell.shell_members",), entry="bake.cave_shell.shell_members"),
    "6w": Code(godot=WAYS + ("bake/steps/ledge_input.gd", "bake/ground/ground_ledges.gd", "bake/ground/ground_ways.gd"), files=(GODOT_RUN,)),
    "6m": Code(always="a move of one file: nothing to keep"),
    "7": Code(python=("world_bake",), entry="world_bake"),
    "8s": Code(godot=WAYS, files=(GODOT_RUN,)),
    "8r": Code(python=("bake.ways.way_records",), entry="bake.ways.way_records"),
    "8": Code(python=("bake.layout.transform_layout",), godot=FOUND, files=(GODOT_RUN,), entry="bake.layout.transform_layout"),
    "8o": Code(python=("bake.ground_owners.ground_owners",), entry="bake.ground_owners.ground_owners"),
    "8i": Code(rows=("land_inputs",), entry="bake.land_inputs.land_inputs"),
    "8x": Code(python=("bake.layout.transform_layout",), entry="bake.layout.transform_layout"),
    "8f": Code(rows=("far_levels", "far_packed"), files=(GODOT_RUN,), entry="bake.far.far_levels"),
    "9": Code(python=("world_bake",), always="the manifest of the placed release, the sums of its files: cheap"),
    "10": Code(python=("bake.tools.verify",), always="the verify stamp is the proof of this release, written by this run"),
    "11": Code(python=("bake.place",), always="writes data/world, outside the release"),
    "12": Code(files=("tools/store.sh",), always="pushes to the store, outside the release"),
}


def release_step_name(tag):
    return "release_" + tag


def release_kind(tag):
    return release_step_name(tag) + ".run"
