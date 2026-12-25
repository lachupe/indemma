"""One owner for a hall of the readings (`ceiling_hall`) whose rooms the found record gives to two drawers. Its rooms' own words of the walls
(readings_materials) choose: rock named (living, earth, hewn) is the shell's, laid stone the builder's; as many of each, uncut rock wins
(MaterialRule.uncut_masonry's precedence); silent, the drawer of most of its rooms. A hall the shell takes is drawn in the finish and as the
chamber or passage most of the rooms the shell already draws in it have."""
import collections
import os

from bake.shared import keyed_table
from bake.shared.common import PROJECT

HALLS = os.path.join(PROJECT, "data", "overlays", "readings_ceilings.json")
WALLS = os.path.join(PROJECT, "data", "overlays", "readings_materials.json")
UNCUT = ("living_rock", "earth")
ROCK = UNCUT + ("hewn_rock",)
LAID = ("dressed_stone", "rough_stone", "marble", "brick")
OWN_WORDS = ("stated", "desc")
BUILT = "built"


def halls_of(keys, path=HALLS):
    """{hall: [room key]} of the readings' halls, of the rooms in `keys`."""
    out = collections.defaultdict(list)
    for key, row in keyed_table.columns(keyed_table.load(path)["rooms"], "ceiling_hall").items():
        if row.get("ceiling_hall") and key in keys:
            out[str(row["ceiling_hall"])].append(key)
    return dict(out)


def own_walls(path=WALLS):
    """{room key: the walls its own words name}."""
    out = {}
    for key, row in keyed_table.columns(keyed_table.load(path)["rooms"], "materials").items():
        said = row.get("materials") or {}
        if said.get("walls") and (said.get("how") or {}).get("walls") in OWN_WORDS:
            out[key] = str(said["walls"])
    return out


def shell_takes(members, forms, walls):
    named = [walls.get(key, "") for key in members]
    rock, laid = sum(w in ROCK for w in named), sum(w in LAID for w in named)
    if rock != laid:
        return rock > laid
    if any(w in UNCUT for w in named):
        return True
    return 2 * sum(forms[key] != BUILT for key in members) > len(members)


def settled(halls, forms, chambers, walls, order):
    """{room key: (form, chamber)} of the rooms of every hall with two drawers: `forms` {key: form} and `chambers` the found record's,
    `order` the shell's finishes, the first taken between as many."""
    out = {}
    for members in halls.values():
        drawn = [key for key in members if forms[key] != BUILT]
        if not drawn or len(drawn) == len(members):
            continue
        if not shell_takes(members, forms, walls):
            out.update((key, (BUILT, False)) for key in drawn)
            continue
        count = collections.Counter(forms[key] for key in drawn)
        finish = max(order, key=count.__getitem__)
        chamber = 2 * sum(key in chambers for key in drawn) > len(drawn)
        out.update((key, (finish, chamber)) for key in members if forms[key] == BUILT)
    return out
