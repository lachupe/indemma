"""The ground's slope in a room's words (moved from bake/land/room_heights.py, which re-exports it): slope_cues() reads each sentence that
says the ground rises or falls one way; the solve's word edges (room_heights()) and bake/facts/terrain_facts.py read it."""
from __future__ import annotations

import re

UP_WORDS = re.compile(r"(climb\w*|ascend\w*|rises?|rising|uphill|upwards?|higher|steep\w*)", re.I)
DOWN_WORDS = re.compile(r"(descend\w*|downhill|downwards?|slopes? down|drops? (?:away|off|down)|falls? away|lower)", re.I)
DIRECTION = re.compile(r"\b(north|south|east|west)(?:ward|wards|ern)?\b", re.I)
SEEN = re.compile(r"\b(distance|distant|horizon|far |beyond|see|view|visible|glimpse|loom)", re.I)


SLOPE_VERB = re.compile(r"\b(slop\w*|ris\w*|climb\w*|descend\w*|incline\w*|leads?|runs?|goes)\b", re.I)
CLAUSE = re.compile(r",|;|\band\b|\bwhile\b|\bbut\b|\bthen\b", re.I)
UP_DOWN = (re.compile(r"\bup\b", re.I), re.compile(r"\bdown\b", re.I))


def _cue(text, bare=False):
    """(direction, +1 or -1) of a text naming one direction and saying the ground rises or falls that way, None else. `bare`: a plain
    "up" or "down" says it too (a clause of a sentence whose verb says the slope: "slopes up to the north and down to the south")."""
    directions = {d.lower() for d in DIRECTION.findall(text)}
    if len(directions) != 1:
        return None
    up, down = bool(UP_WORDS.search(text)), bool(DOWN_WORDS.search(text))
    if bare:
        up, down = up or bool(UP_DOWN[0].search(text)), down or bool(UP_DOWN[1].search(text))
    return (directions.pop(), 1 if up else -1) if up != down else None


def slope_cues(room):
    """(direction, +1 or -1) for each sentence of a room saying the ground rises or falls one way; a sentence naming more than one
    direction under a slope's verb is read clause by clause (115325 Sloping Canyon Floor: "This rocky canyon slopes up to the north and
    down to the south, while thick rock walls block passage to the east and west": up north, down south)."""
    cues = []
    for sentence in re.split(r"(?<=[.!?])\s+", room["desc"].replace("\n", " ")):
        if SEEN.search(sentence):
            continue
        if len({d.lower() for d in DIRECTION.findall(sentence)}) == 1:
            cue = _cue(sentence)
            cues += [cue] if cue else []
        elif SLOPE_VERB.search(sentence):
            cues += [c for c in (_cue(part, bare=True) for part in CLAUSE.split(sentence)) if c]
    return cues
