"""The ways of a spiral stair's room laid on its steps (SpiralStair.lay_ways over SpiralShape): the way down on the first step, the
way up on the last, a quarter turn a storey."""
from __future__ import annotations

import math

from bake.room_rules.room_facts import facts
from bake.shared.way_shape import F, fposmod

APPLIED_NAMES = ("The Endless Stair",)
SWEEP = math.pi * 0.5
START = 0.0
TURN = 1.0
STEPS = 5
RISE = 1.2
HALF = 8.0
WALK = 8.0
SPIRAL_SIZE = (1.0, 1.0)


def _sign(value):
    return (value > 0) - (value < 0)


def share_at(storey):
    quarter = storey % 4
    begin = START + TURN * SWEEP * float(quarter)
    into = begin + TURN * SWEEP * 0.5
    pivot = (-_sign(math.floor(math.cos(into) / 0.001 + 0.5)) * HALF, -_sign(math.floor(math.sin(into) / 0.001 + 0.5)) * HALF)
    return {"pivot": pivot, "begin": begin, "end": begin + TURN * SWEEP, "low": -RISE * 0.5, "high": RISE * 0.5, "steps": STEPS}


def _lerp(a, b, t):
    return a + (b - a) * t


def on_steps(share, turn):
    angle = _lerp(share["begin"], share["end"], turn)
    count = share["steps"]
    step = max(0, min(count - 1, math.floor(turn * count)))
    height = _lerp(share["low"], share["high"], float(step + 1) / count)
    return [share["pivot"][0] + math.cos(angle) * WALK, share["pivot"][1] + math.sin(angle) * WALK, height]


def facing_at(share, turn):
    angle = _lerp(share["begin"], share["end"], turn)
    ahead = (F(-math.sin(angle)) * F(TURN), F(math.cos(angle)) * F(TURN))
    return fposmod(math.degrees(math.atan2(float(ahead[0]), float(ahead[1]))), 360.0)


def applies(w, rid):
    return rid in w.catalogue.rooms and w.catalogue.name(rid) in APPLIED_NAMES and facts.spiral(w, rid)


def lay_ways(w, laid, rid, ways):
    if not applies(w, rid):
        return
    share = share_at(laid.storey_of(rid))
    first = 0.5 / float(share["steps"])
    for direction, turn in (("down", first), ("up", 1.0 - first)):
        if direction not in ways:
            continue
        place = dict(ways[direction])
        place["at"] = on_steps(share, turn)
        place["facing"] = facing_at(share, turn)
        place["size"] = list(SPIRAL_SIZE)
        place["spiral"] = True
        ways[direction] = place
