from __future__ import annotations

import math
import random
from dataclasses import dataclass, replace
from fractions import Fraction
from functools import lru_cache

from tools.house_lab import parts as P
from tools.house_lab import plan

TINT_SWING, SHIFT_SWING, CHIMNEY_SWING = 0.15, 1.5, 2.0
STEP = Fraction(1, 4)
SHIFTED = ("window", "door")


@dataclass(frozen=True)
class Variation:
    seed: int = 0
    amount: float = 0.0
    pitch: float | None = None
    eave: Fraction | None = None
    tint: float | None = None
    shifts: tuple[tuple[str, Fraction], ...] = ()
    chimney: Fraction | None = None


def _swing(rng: random.Random, width: float, amount: float, step: Fraction = STEP) -> Fraction:
    return math.trunc(Fraction(rng.uniform(-1.0, 1.0) * width * amount) / step) * step


def _within(rng: random.Random, below: float, above: float, amount: float, step: Fraction = STEP) -> Fraction:
    pull = rng.uniform(-1.0, 1.0) * amount
    return math.trunc(Fraction(pull * (below if pull < 0 else above)) / step) * step


def _builds(fixture: plan.Fixture) -> bool:
    return not plan.build(fixture, 0)["diagnostics"]


@lru_cache(maxsize=None)
def vary(fixture: plan.Fixture, v: Variation) -> plan.Fixture:
    rng = random.Random(f"{fixture.key}:{v.seed}")
    roofing, _ = plan.roof_look(fixture)
    low, high = roofing.range or (roofing.pitch, roofing.pitch)
    pitch = v.pitch if v.pitch is not None else roofing.pitch + float(_within(rng, roofing.pitch - low, high - roofing.pitch, v.amount))
    e0, e1 = roofing.covering.eave
    eave = v.eave if v.eave is not None else roofing.eave + _within(rng, float(roofing.eave - e0), float(e1 - roofing.eave),
                                                                     v.amount, Fraction(1, 20))
    tint = v.tint if v.tint is not None else round(rng.uniform(-1.0, 1.0) * TINT_SWING * v.amount, 3)
    out = replace(fixture, look=plan.Look(pitch, eave, tint, fixture.look.covering))
    if not _builds(out):
        raise ValueError(f"{fixture.key}: the look {out.look} does not build")
    asked = dict(v.shifts)
    unknown = set(asked) - {o.source for o in out.openings if o.kind in SHIFTED}
    if unknown:
        raise ValueError(f"{fixture.key}: no window or door {', '.join(sorted(unknown))} to move")
    if v.chimney is not None and out.chimney is None:
        raise ValueError(f"{fixture.key}: no chimney to move")
    for i, o in enumerate(out.openings):
        if o.kind not in SHIFTED:
            continue
        shift = asked.get(o.source, _swing(rng, SHIFT_SWING, v.amount))
        if not shift:
            continue
        trial = replace(out, openings=out.openings[:i] + (replace(o, at=o.at + shift),) + out.openings[i + 1:])
        if _builds(trial):
            out = trial
        elif o.source in asked:
            raise ValueError(f"{fixture.key}: {o.source} cannot move by {shift}")
    if out.chimney is not None:
        shift = v.chimney if v.chimney is not None else _swing(rng, CHIMNEY_SWING, v.amount)
        trial = replace(out, chimney=(out.chimney[0] + shift, out.chimney[1]))
        if shift and _builds(trial):
            out = trial
        elif shift and v.chimney is not None:
            raise ValueError(f"{fixture.key}: the chimney cannot move by {shift}")
    return out
