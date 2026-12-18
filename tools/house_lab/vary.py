from __future__ import annotations

import itertools
import math
import random
from dataclasses import dataclass, replace
from fractions import Fraction
from functools import lru_cache

from tools.house_lab import parts as P
from tools.house_lab import plan

TINT_SWING, SHIFT_SWING, CHIMNEY_SWING = 0.15, 1.5, 2.0
ACROSS_SHARE = 0.7
MONO_SHARE = 0.15
END_WEIGHTS = (2, 1, 1)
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
    ridge: str | None = None


def _swing(rng: random.Random, width: float, amount: float, step: Fraction = STEP) -> Fraction:
    return math.trunc(Fraction(rng.uniform(-1.0, 1.0) * width * amount) / step) * step


def _within(rng: random.Random, below: float, above: float, amount: float, step: Fraction = STEP) -> Fraction:
    pull = rng.uniform(-1.0, 1.0) * amount
    return math.trunc(Fraction(pull * (below if pull < 0 else above)) / step) * step


def _builds(fixture: plan.Fixture) -> bool:
    return not plan.build(fixture, 0)["diagnostics"]


def front_line(fixture: plan.Fixture, o) -> tuple[str, Fraction, Fraction]:
    r = next(r for r in fixture.rooms if r.key == o.room)
    return o.side, {"south": r.z1, "north": r.z0, "east": r.x1, "west": r.x0}[o.side], o.at


def columns(fixture: plan.Fixture) -> list[tuple]:
    out: dict[tuple, list] = {}
    for o in fixture.openings:
        out.setdefault(front_line(fixture, o), []).append(o)
    return [tuple(members) for members in out.values() if any(o.kind in SHIFTED for o in members)]


@lru_cache(maxsize=None)
def vary(fixture: plan.Fixture, v: Variation) -> plan.Fixture:
    rng = random.Random(f"{fixture.key}:{v.seed}")
    roof_rng = random.Random(f"{fixture.key}:{v.seed}:roof")
    fixture = _form(roof_rng, fixture, v)
    roofing, _ = plan.roof_look(fixture)
    low, high = roofing.range or (roofing.pitch, roofing.pitch)
    pitch = v.pitch if v.pitch is not None else roofing.pitch + float(_within(rng, roofing.pitch - low, high - roofing.pitch, v.amount))
    e0, e1 = roofing.covering.eave
    eave = v.eave if v.eave is not None else roofing.eave + _within(rng, float(roofing.eave - e0), float(e1 - roofing.eave),
                                                                     v.amount, Fraction(1, 20))
    tint = v.tint if v.tint is not None else round(rng.uniform(-1.0, 1.0) * TINT_SWING * v.amount, 3)
    looks = [plan.Look(pitch, e, tint, fixture.look.covering) for e in dict.fromkeys((eave, roofing.eave if v.eave is None else eave))]
    out = next((t for t in (replace(fixture, look=k) for k in looks) if _builds(t)), None)
    if out is None:
        raise ValueError(f"{fixture.key}: the look {looks[0]} does not build")
    asked = dict(v.shifts)
    unknown = set(asked) - {o.source for o in out.openings if o.kind in SHIFTED}
    if unknown:
        raise ValueError(f"{fixture.key}: no window or door {', '.join(sorted(unknown))} to move")
    if v.chimney is not None and out.chimney is None:
        raise ValueError(f"{fixture.key}: no chimney to move")
    for members in columns(out):
        named = [o.source for o in members if o.source in asked]
        if len({asked[n] for n in named}) > 1:
            raise ValueError(f"{fixture.key}: {', '.join(named)} stand in one column and cannot move apart")
        shift = asked[named[0]] if named else _swing(rng, SHIFT_SWING, v.amount)
        if shift and named and any(o.kind not in SHIFTED for o in members):
            raise ValueError(f"{fixture.key}: {named[0]} stands in a column with an opening that does not move")
        if not shift or any(o.kind not in SHIFTED for o in members):
            continue
        trial = replace(out, openings=tuple(replace(o, at=o.at + shift) if o in members else o for o in out.openings))
        if _builds(trial):
            out = trial
        elif named:
            raise ValueError(f"{fixture.key}: {named[0]} cannot move by {shift} with its column")
    if out.chimney is not None:
        shift = v.chimney if v.chimney is not None else _swing(rng, CHIMNEY_SWING, v.amount)
        trial = replace(out, chimney=(out.chimney[0] + shift, out.chimney[1]))
        if shift and _builds(trial):
            out = trial
        elif shift and v.chimney is not None:
            raise ValueError(f"{fixture.key}: the chimney cannot move by {shift}")
    return _ends(roof_rng, _gable(rng, _jetty(rng, _ridge(rng, out, v), v), v), v)


def _form(rng: random.Random, fixture: plan.Fixture, v: Variation) -> plan.Fixture:
    if fixture.roof_form != "gable" or fixture.roof_high or not fixture.roof or fixture.roof == plan.BATTLEMENTS:
        return fixture
    if not v.amount or rng.random() >= MONO_SHARE:
        return fixture
    sides = list(plan.HIGH_SIDES[plan.ridge_axis(fixture)])
    trial = replace(fixture, roof_form="mono", roof_high=rng.choice(sides))
    return trial if _builds(trial) else fixture


def _ends(rng: random.Random, fixture: plan.Fixture, v: Variation) -> plan.Fixture:
    if fixture.roof_ends:
        if not _builds(fixture):
            raise ValueError(f"{fixture.key}: the roof ends {fixture.roof_ends} do not build")
        return fixture
    if not v.amount or fixture.roof_form not in ("gable", "low") or not fixture.roof or fixture.roof == plan.BATTLEMENTS:
        return fixture
    drawn = rng.choices(P.ROOF_ENDS, weights=END_WEIGHTS)[0]
    if drawn == P.ROOF_ENDS[0]:
        return fixture
    trial = replace(fixture, roof_ends=drawn)
    return trial if _builds(trial) else fixture


def _ridge(rng: random.Random, fixture: plan.Fixture, v: Variation) -> plan.Fixture:
    if fixture.ridge or not fixture.street or not fixture.roof or fixture.roof == plan.BATTLEMENTS:
        return fixture
    if v.ridge is None and not v.amount:
        return fixture
    across = rng.random() < ACROSS_SHARE
    drawn = v.ridge or plan.RIDGE_WORDS[0 if across else 1]
    for word in (drawn,) if v.ridge else dict.fromkeys((drawn,) + plan.RIDGE_WORDS):
        trial = replace(fixture, ridge=word)
        if _builds(trial):
            return trial
    if v.ridge:
        raise ValueError(f"{fixture.key}: the ridge cannot run {v.ridge} the street")
    return fixture


def _jetty(rng: random.Random, fixture: plan.Fixture, v: Variation) -> plan.Fixture:
    if fixture.jetty:
        if not _builds(fixture):
            raise ValueError(f"{fixture.key}: the jetty {', '.join(fixture.jetty)} does not build")
        return fixture
    upper = max([r.storey for r in fixture.rooms] or [0])
    if not fixture.reach or not upper or P.MEASURES[fixture.family].jetty is None or not v.amount:
        return fixture
    drawn = [rng.randrange(len(P.JETTY_WORDS)) for _ in range(upper)]
    trials = sorted(itertools.product(*(range(d, -1, -1) for d in drawn)), key=lambda t: (-sum(t), t))
    for t in trials:
        trial = replace(fixture, jetty=tuple(P.JETTY_WORDS[i] for i in t))
        if not any(t) or _builds(trial):
            return trial
    return fixture


def _gable(rng: random.Random, fixture: plan.Fixture, v: Variation) -> plan.Fixture:
    if fixture.gable_jetty:
        if not _builds(fixture):
            raise ValueError(f"{fixture.key}: the gable jetty {fixture.gable_jetty} does not build")
        return fixture
    if not v.amount or not any(w != "none" for w in fixture.jetty):
        return fixture
    drawn = rng.randrange(len(P.JETTY_WORDS))
    for i in range(drawn, 0, -1):
        trial = replace(fixture, gable_jetty=P.JETTY_WORDS[i])
        if _builds(trial):
            return trial
    return fixture
