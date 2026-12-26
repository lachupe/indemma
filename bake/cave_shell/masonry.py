"""A room's masonry and who draws it, in Python: the one accessor (FIX.816 step 2, registry row `room.masonry`).

The owner is MasonryRule (tools/found_gd/rooms/masonry_rule.gd:of()). Python cannot ask it, so it reads what the found run recorded of it:
data/overlays/found.json `facts.masonry`, by room key, for every room the shell draws (its `drawer` "shell"); a room it does not list
is drawn by its builder (its kit, its look). Each answer: {"drawer": "shell", "masonry": "natural" | "worked", "hewn": bool,
"cut_kit": the kit for cut rock or "", "finish": "natural" | "rough" | "finished"}. Every bake stage that asks "does the cave shell draw this room, and in what form" asks
here (the cave shell's rooms.owned_rooms(), the frame's land), never word rules or a share of its own (FIX.816: the shell's
cave, builder and hand-cut word rules and its share of a place's rooms are gone into the owner). Two rules stand over it: a hall of the
readings has one owner (bake/cave_shell/hall_owner.py), and the rooms of a space inside a tree's trunk are the shell's (trunk_rooms()). So does "chamber or passage" (step 3:
found.json `facts.chamber`, MasonryRule.chamber(); the shell's own chamber and passage words are gone into the owner).

The form (`finish`) is the owner's too (MasonryRule.drawer()): rock nobody cut is the cave's own (natural); rock cut by hand runs straight
(the user, 2026-12-02: "very straight lines, rough but flat floor and rough ceiling"; 2026-12-03: "Straight, off the grid"): finished
where the dwarves cut it, rough where others did (the user, 2026-11-25: "orc wall kit - that's also caves, isn't it?").
"""
import os

from bake.shared import found_layer, keys
from bake.inputs.spaces import found_part
from bake.shared.common import PROJECT
from bake.shared import code_ran
from bake.cave_shell import hall_owner
from bake.cave_shell.frame_rule import in_trunk

ROOT = PROJECT
FOUND = found_layer.PATH

SHELL = "shell"
BUILDER = "builder"
DRAWERS = (SHELL, BUILDER)
BUILT = "built"
FORMS = ("natural", "rough", "finished")
NO_ANSWER = {"drawer": BUILDER, "masonry": "", "hewn": False, "cut_kit": ""}


class NoRecord(SystemExit):
    """found.json holds no `facts.masonry`: a found run (tools/found_refresh.sh) must write it before the bake; without it the shell would
    draw no room at all, silently."""


def recorded(found_path=FOUND):
    """The found layer's masonry answers, by room key: those of the rooms the shell draws. Stops (NoRecord) where the found layer has none."""
    facts = found_part(found_path)["facts"]
    if not isinstance(facts.get("masonry"), dict):
        raise NoRecord("bake/cave_shell/masonry.py: %s holds no facts.masonry (FIX.816): run the found refresh before the bake" % found_path)
    return dict(facts["masonry"])


def recorded_chambers(found_path=FOUND):
    """The rooms the found layer records the shell hollows as chambers (found.json `facts.chamber`, MasonryRule.chamber()), by room key.
    Stops (NoRecord) where the found layer has none."""
    facts = found_part(found_path)["facts"]
    if not isinstance(facts.get("chamber"), list):
        raise NoRecord("bake/cave_shell/masonry.py: %s holds no facts.chamber (FIX.816 step 3): run the found refresh before the bake" % found_path)
    return frozenset(str(k) for k in facts["chamber"])


def answer_of(key, answers):
    """The owner's answer for the room of overlay key `key`: its record, else drawn by its builder."""
    found = answers.get(key)
    return dict(NO_ANSWER, **found) if isinstance(found, dict) else dict(NO_ANSWER)


def shell_form(answer):
    """How the cave shell draws a room of answer `answer` (field.FINISHES): "built" where its builder draws it, else the owner's finish."""
    if answer.get("drawer") != SHELL:
        return BUILT
    return answer.get("finish") if answer.get("finish") in FORMS else "natural"


class Masonries:
    """The answers of one map, asked by MMapper id: `Masonries.for_map(mm).of(i)` (mm as bake/room_reading.load() reads it)."""

    def __init__(self, keys_by_id, answers, chambers=frozenset(), halls=None):
        self.keys, self.answers, self.chambers, self.halls = keys_by_id, answers, chambers, halls or {}

    @classmethod
    def for_map(cls, mm, found_path=FOUND):
        ids, answers, chambers = keys.overlay_keys(mm), recorded(found_path), recorded_chambers(found_path)
        return cls(ids, answers, chambers)

    def among(self, table):
        """These answers with every hall of the readings given one owner (hall_owner.settled()), by the wall kits of the edge table `table`."""
        halls = hall_owner.halls_of(frozenset(self.keys.values()))
        forms = {key: shell_form(answer_of(key, self.answers)) for members in halls.values() for key in members}
        kitted = hall_owner.kitted(table)
        bare = frozenset(key for i, key in self.keys.items() if str(i) not in kitted)
        walls, floored = hall_owner.own_words("walls"), frozenset(hall_owner.own_words("floor"))
        settled = hall_owner.settled(halls, forms, self.chambers, walls, FORMS, bare, floored)
        settled.update(self.trunk_rooms(table))
        return type(self)(self.keys, self.answers, self.chambers, settled)

    def trunk_rooms(self, table):
        rooms = {self.key(i) for frame in (table.get("frames") or {}).values() if in_trunk(frame) for i in frame["rooms"]}
        return {key: ("natural", True) for key in rooms if shell_form(answer_of(key, self.answers)) == BUILT}

    def key(self, i):
        return self.keys.get(int(i), self.keys.get(i, ""))

    def of(self, i):
        return answer_of(self.key(i), self.answers)

    def form(self, i):
        held = self.halls.get(self.key(i))
        return held[0] if held else shell_form(self.of(i))

    def chamber(self, i):
        """Whether the shell hollows room `i` as a chamber, not a passage (the owner's record, MasonryRule.chamber())."""
        held = self.halls.get(self.key(i))
        return held[1] if held else self.key(i) in self.chambers


@code_ran.memo(4)
def for_path(map_path, found_path=FOUND):
    """Masonries.for_map() of the map at `map_path`, read once a run (the shell asks it for every frame)."""
    from bake.inputs import room_reading as rr
    return Masonries.for_map(rr.load(map_path), found_path)


def of_map(map_path=None, found_path=FOUND):
    """Masonries of the store map unless `map_path`."""
    if map_path is None:
        from bake.shared import paths
        map_path = paths.map_path()
    return for_path(map_path, found_path)


def forms(table, map_path=None, found_path=FOUND):
    """The shell's form of each room by MMapper id, `forms(table)(i)`, over the edge table `table`: of the store map unless `map_path`
    (bake/cave_shell/rooms.frame_rooms())."""
    return of_map(map_path, found_path).among(table).form


def chambers(table, map_path=None, found_path=FOUND):
    """Whether the shell hollows each room by MMapper id as a chamber, `chambers(table)(i)` (bake/cave_shell/rooms.frame_rooms())."""
    return of_map(map_path, found_path).among(table).chamber
