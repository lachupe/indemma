from __future__ import annotations

import re
from dataclasses import dataclass

import numpy as np

TRUNK = r"\b(?:tree|treetrunk|tree-trunk|trunk|oak|willow|bole|stump)\b(?![-\s](?:trunks|cluster|harp|door))"
TRUNK_GAP = r"(?:[\s,]+(?!(?:with|made|and|which|at|from|among|to|on|by|near|under|mass|of|forest|woods|is|are)\b)[\w'-]+){0,5}?[\s,]+"
TRUNK_INSIDE = re.compile(r"(?<!from )\b(?:inside(?: of)?|interior of|within|hollow(?:ed)?(?: out)? of|belly of|(?:room|space|chamber) of (?:a|an|the|this) hollowed(?: out)?)" + TRUNK_GAP + TRUNK +
                          r"|" + TRUNK + r"[^.;]{0,20}?\b(?:is|was) (?:\w+ )?hollow (?:from )?(?:the )?(?:inside|within)\b"
                          r"|\bhollow (?:\w+ )?" + TRUNK + r" (?:is|was) [^.;]{0,30}\bhere\b")


LIKENESS = re.compile(r"\b\w+-like\b|\b(?:as \w+ as|like|resembl\w+)\b[^.;,]{0,25}")


def tree_words(name, desc):
    """A room's words, lower case, likenesses taken out (LIKENESS)."""
    return LIKENESS.sub(" ", " ".join(((name or "") + " . " + (desc or "")).lower().split()))


TRUNK_BUILT = re.compile(r"\b(?:planks?|erected|built|cabin|house|treehouse|home|dwelling|windows?)\b")
TRUNK_AWAY = re.compile(r"\b(?:opens? up|leads?|seems to lead|glimpses|beside|around|outside (?:of|the)|in front of)\b")
TRUNK_ON = re.compile(r"\b(?:flets?|talans?|platforms?|perched|tree-?tops?|(?:up|high(?: up)?) in(?: the| a)? (?:\w+ )?(?:tree|oak))\b")
TRUNK_LYING = re.compile(r"\b(?:fallen|fell|horizontal|toppled|uprooted|felled|(?:lying|lies) (?:on its side|on the ground))\b")
FALL = re.compile(r"\b(?:fallen|fell|toppled)\b(?: \w+){0,2}? (?:to(?:wards?)? (?:the )?)?(north|south|east|west)(?:wards?)?\b")
PLAN = {"north": (0.0, 1.0), "south": (0.0, -1.0), "east": (1.0, 0.0), "west": (-1.0, 0.0)}
VERTICAL = ("up", "down")
ON_GRID = 0.999


def trunk_of_text(name, desc):
    """What a room's words say of a tree trunk round it: (hollow, lying, root) where hollow is whether it is inside a trunk (TRUNK_INSIDE)
    and nothing is built in it (TRUNK_BUILT) nor is it on or up in a tree (TRUNK_ON), lying whether a sentence naming the trunk says it
    fell or lies (TRUNK_LYING), root the plan direction (PLAN) of its root end from the words "fallen westwards", else None."""
    text = tree_words(name, desc)
    sentences = [s for s in re.split(r"[.!?]+", text) if s.strip()]
    inside = [s for s in sentences if TRUNK_INSIDE.search(s) and not TRUNK_AWAY.search(s)]
    if not inside or any(TRUNK_BUILT.search(s) for s in inside) or TRUNK_ON.search(text):
        return False, False, None
    named = [s for s in sentences if re.search(TRUNK, s)]
    return True, any(TRUNK_LYING.search(s) for s in named), _fall(name, desc)


HOLLOW = "trunk"
SPACE = r"(?:spaces?|rooms?|chambers?|areas?|hollow|tunnels?)\b"
WIDE = re.compile(r"\b(?:vast|huge|enormous|immense|spacious|wide|large)\b(?:,? \w+)? " + SPACE)
TIGHT = re.compile(r"\b(?:small|narrow|tight|cramped|low|tiny)\b(?:,? \w+){0,2} " + SPACE + r"|\bnot much (?:room|space)\b"
                   r"|\b(?:space|room|chamber|tunnel|trunk)\b[^.;,]{0,20} (?:tight|cramped|narrow)\b")


def size_of_text(name, desc):
    text = tree_words(name, desc)
    return int(WIDE.search(text) is not None) - int(TIGHT.search(text) is not None)


def _fall(name, desc):
    named = [s for s in re.split(r"[.!?]+", tree_words(name, desc)) if re.search(TRUNK, s)]
    fall = next((f.group(1) for s in named for f in [FALL.search(s)] if f), None)
    return tuple(-v for v in PLAN[fall]) if fall else None


@dataclass(frozen=True)
class Trunk:
    lying: bool
    axis: tuple | None
    root: tuple | None
    members: tuple
    lines: tuple = ()

    def line(self, member):
        return dict(self.lines).get(member, self.axis)


def _line(v):
    n = float(np.hypot(*v))
    if n < 1e-9:
        return None
    x, y = float(v[0]) / n, float(v[1]) / n
    return (x, y) if x > 1e-9 or (abs(x) <= 1e-9 and y > 0) else (-x, -y)


def _through(dirs):
    for a, b in (("north", "south"), ("east", "west")):
        if a in dirs and b in dirs:
            return _line(PLAN[a])
    return None


def _own_line(member, members, exits, axis):
    """A member's own stretch of a trunk whose axis is no line of the grid (a trunk that bends): the line its ways run through it, those to
    the trunk's own rooms first, else its one way within the trunk; a room at the bend keeps the trunk's axis."""
    if max(abs(part) for part in axis) > ON_GRID:
        return axis
    level = {d for d, tos in exits[member].items() if d in PLAN and tos}
    within = {d for d in level if set(exits[member][d]) & set(members)}
    return _through(within) or _through(level) or (_line(PLAN[min(within)]) if len(within) == 1 else axis)


def _axis(members, exits, places):
    pts = np.array([places[k] for k in members], float)
    if len(members) > 1 and np.ptp(pts, axis=0).max() > 1e-9:
        _, _, vt = np.linalg.svd(pts - pts.mean(axis=0))
        return _line(vt[0])
    dirs = {d for k in members for d, tos in exits[k].items() if d in PLAN and tos}
    return _through(dirs) or (_line(PLAN[min(dirs)]) if len(dirs) == 1 else None)


def trunks_of(rooms):
    """{room: Trunk} of the rooms inside a tree trunk, from {room: (name, desc, {exit direction: [rooms]}, plan place (x, y north))}: the
    one reading of a trunk hollow (fact room.trunk). Hollows joined by exits are one trunk. It lies where a member's words say it fell
    (trunk_of_text()) or where two or more are joined by level exits only, and then runs along its axis (a unit plan line): through the
    places of a chain, else the line of a lone room's level exits, else its fall's; its root is the end its own words or a room beside it
    name ("A huge oak has fallen westwards": the root to the east). Each room of it lies along its own line (_own_line()). A standing trunk's
    members joined up and down are one shaft (axis None); a lying trunk whose exits, places and words name no line has none either."""
    read = {k: trunk_of_text(name, desc) for k, (name, desc, _, _) in rooms.items()}
    hollow = {k for k, (h, _, _) in read.items() if h}
    exits = {k: rooms[k][2] for k in hollow}
    places = {k: rooms[k][3] for k in hollow}
    links = {k: {} for k in hollow}
    for k in hollow:
        for d, tos in exits[k].items():
            for t in tos:
                if t in hollow and t != k:
                    links[k][t] = links[k].get(t, set()) | {d}
                    links[t][k] = links[t].get(k, set()) | {d}
    out, seen = {}, set()
    for start in sorted(hollow):
        if start in seen:
            continue
        group, todo = [], [start]
        seen.add(start)
        while todo:
            k = todo.pop()
            group.append(k)
            for t in links[k]:
                if t not in seen:
                    seen.add(t)
                    todo.append(t)
        members = tuple(sorted(group))
        upright = any(d in VERTICAL for k in members for ds in links[k].values() for d in ds)
        lying = any(read[k][1] for k in members) or (len(members) > 1 and not upright)
        beside = {t for k in members for tos in exits[k].values() for t in tos if t not in hollow and t in rooms}
        root = next((read[k][2] for k in members if read[k][2]), None) or next((r for t in sorted(beside) for r in [_fall(*rooms[t][:2])] if r), None)
        axis = None
        if lying:
            axis = _axis(members, exits, places) or (_line(root) if root else None)
            if root and axis:
                side = 1.0 if root[0] * axis[0] + root[1] * axis[1] >= 0 else -1.0
                root = (side * axis[0], side * axis[1])
        lines = tuple((k, _own_line(k, members, exits, axis)) for k in members) if axis else ()
        trunk = Trunk(lying, axis, root if lying else None, members, lines)
        out.update({k: trunk for k in members})
    return out
