"""Every space a hand list names must exist (BAKE.148): a join or a rename leaves the old name behind in a list, and the bake then stops on
it minutes in (the cave shell's wave list) or passes it by. refuse_unknown() names every such name of every list at once; the preflight's
input guards call it (tools/input_guards.py). A space exists as load_spaces() holds it. side_houses.HELD_SPACES is not such a list: it reads a hand entry's members, and a
rejected entry's on purpose."""
from __future__ import annotations

import glob
import os
import re

from bake.inputs import town_ring
from bake.inputs.space_records import load_spaces
from bake.shared import hand_layer_files, paths
from bake.shared.common import PROJECT
from bake.side_pieces import city_ring, frame_coast, frame_land

FILES = ("data/cave_shell_waves.json", "data/cave_shell_pilot.json", "data/props/wall_kits.json", "data/props/kit_styles.json",
         "data/house_kit/*.json", *(os.path.relpath(path, PROJECT) for path in (
             hand_layer_files.path_of("gems"), hand_layer_files.path_of("instances"),
             os.path.join(hand_layer_files.OVERLAYS, frame_coast.FILE))))
NAME = re.compile(r"space:[^\s|]+")


class UnknownSpaces(SystemExit):
    pass


def named(value):
    """Every space id in a JSON value, a dict's keys too."""
    if isinstance(value, str):
        if NAME.fullmatch(value):
            yield value
    elif isinstance(value, dict):
        for key, held in value.items():
            yield from named(key)
            yield from named(held)
    elif isinstance(value, (list, tuple)):
        for held in value:
            yield from named(held)


def lists(root):
    """(where, the space ids it names) of every hand list: the data files under `root` and the lists written in the bake's code."""
    for pattern in FILES:
        for path in sorted(glob.glob(os.path.join(root, pattern))):
            yield os.path.relpath(path, root), set(named(paths.read_json(path)))
    for where, held in (("bake/inputs/town_ring.py HAND", town_ring.HAND), ("bake/side_pieces/city_ring.py RING_HOUSES", city_ring.RING_HOUSES),
                        ("bake/side_pieces/frame_land.py HAND_FRONTS", frame_land.HAND_FRONTS)):
        yield where, set(named(list(held)))


def refuse_unknown(root=paths.ROOT):
    known = set(load_spaces(root))
    missing = ["%s: %s" % (where, ", ".join(sorted(names - known))) for where, names in lists(root) if names - known]
    if missing:
        raise UnknownSpaces("hand lists name spaces that do not exist (found.json with layout_hand.json): take each name out, or name the space "
                            "that holds its rooms now. %s" % "; ".join(missing))
