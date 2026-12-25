"""One owner for a hall of the readings (`ceiling_hall`) whose rooms the found record gives to two drawers. Its rooms' own words of the walls
(readings_materials) choose: rock named (living, earth, hewn) is the shell's, laid stone the builder's; as many of each, uncut rock wins
(MaterialRule.uncut_masonry's precedence); silent, the drawer of most of its rooms. Only a drawer all its rooms can have is taken: a room no
edge gives a wall kit cannot be built, and a built room whose own words name a floor cannot go to the shell, which draws its floors in rock. A
hall neither drawer can have keeps both. A hall the shell takes is drawn in the finish and as the chamber or passage most of the rooms the
shell already draws in it have."""
import collections
import os

from bake.inputs import room_materials
from bake.shared import code_ran, keyed_table
from bake.shared.common import PROJECT

HALLS = os.path.join(PROJECT, "data", "overlays", "readings_ceilings.json")
READINGS = "data/overlays/readings_materials.json"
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


def own_words(part, path=None):
    """{room key: the walls or floor (`part`) its own words name}, of the materials readings."""
    out = {}
    for key, row in room_materials.whole([path or keyed_table.path_of(READINGS)]).items():
        if row.get(part) and (row.get("how") or {}).get(part) in OWN_WORDS:
            out[key] = str(row[part])
    return out


@code_ran.memo(1, key=lambda table: (id(table["edges"]), len(table["edges"])))
def kitted(table):
    """The ids of the rooms the edge table gives a wall kit: the kit most of a room's edge faces name (rooms.frame_rooms()'s)."""
    kits = collections.defaultdict(collections.Counter)
    for edge in table["edges"]:
        for side in "ab":
            facts = edge.get("kit_" + side)
            if isinstance(facts, dict):
                kits[str(edge.get(side))][facts.get("kit") or ""] += 1
    return frozenset(room for room, count in kits.items() if count.most_common(1)[0][0])


def shell_takes(members, forms, walls):
    named = [walls.get(key, "") for key in members]
    rock, laid = sum(w in ROCK for w in named), sum(w in LAID for w in named)
    if rock != laid:
        return rock > laid
    if any(w in UNCUT for w in named):
        return True
    return 2 * sum(forms[key] != BUILT for key in members) > len(members)


def settled(halls, forms, chambers, walls, order, bare=frozenset(), floored=frozenset()):
    """{room key: (form, chamber)} of the rooms of every hall with two drawers that goes to one: `forms` {key: form} and `chambers` the found
    record's, `order` the shell's finishes, the first taken between as many, `bare` the keys with no wall kit, `floored` those whose own words
    name a floor."""
    out = {}
    for members in halls.values():
        drawn = [key for key in members if forms[key] != BUILT]
        if not drawn or len(drawn) == len(members):
            continue
        can_build = not any(key in bare for key in members)
        can_shell = not any(key in floored and forms[key] == BUILT for key in members)
        if not can_build and not can_shell:
            continue
        if not (can_shell and (shell_takes(members, forms, walls) or not can_build)):
            out.update((key, (BUILT, False)) for key in drawn)
            continue
        count = collections.Counter(forms[key] for key in drawn)
        finish = max(order, key=count.__getitem__)
        chamber = 2 * sum(key in chambers for key in drawn) > len(drawn)
        out.update((key, (finish, chamber)) for key in members if forms[key] == BUILT)
    return out
