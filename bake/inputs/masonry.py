"""The record of who draws a room and in what masonry, in Python: data/overlays/found.json `facts.masonry` and `facts.chamber`, by room key,
written by the found run from the owner, MasonryRule (tools/found_gd/rooms/masonry_rule.gd). Only the record: what the cave shell makes of
it is bake/cave_shell/masonry.py. Apart from it, so a step that asks who draws a room (the props) does not hold the shell's code."""
from bake.inputs.spaces import found_part
from bake.shared import found_layer

FOUND = found_layer.PATH

SHELL = "shell"
BUILDER = "builder"
DRAWERS = (SHELL, BUILDER)
NO_ANSWER = {"drawer": BUILDER, "masonry": "", "hewn": False, "cut_kit": ""}


class NoRecord(SystemExit):
    """found.json holds no `facts.masonry`: a found run (tools/found_refresh.sh) must write it before the bake; without it the shell would
    draw no room at all, silently."""


def recorded(found_path=FOUND):
    """The found layer's masonry answers, by room key: those of the rooms the shell draws. Stops (NoRecord) where the found layer has none."""
    facts = found_part(found_path)["facts"]
    if not isinstance(facts.get("masonry"), dict):
        raise NoRecord("bake/inputs/masonry.py: %s holds no facts.masonry (FIX.816): run the found refresh before the bake" % found_path)
    return dict(facts["masonry"])


def recorded_chambers(found_path=FOUND):
    """The rooms the found layer records the shell hollows as chambers (found.json `facts.chamber`, MasonryRule.chamber()), by room key.
    Stops (NoRecord) where the found layer has none."""
    facts = found_part(found_path)["facts"]
    if not isinstance(facts.get("chamber"), list):
        raise NoRecord("bake/inputs/masonry.py: %s holds no facts.chamber (FIX.816 step 3): run the found refresh before the bake" % found_path)
    return frozenset(str(k) for k in facts["chamber"])


def answer_of(key, answers):
    """The owner's answer for the room of overlay key `key`: its record, else drawn by its builder."""
    found = answers.get(key)
    return dict(NO_ANSWER, **found) if isinstance(found, dict) else dict(NO_ANSWER)
