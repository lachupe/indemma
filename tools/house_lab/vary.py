from __future__ import annotations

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
EAVE_STEP = Fraction(1, 20)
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


def _within(rng: random.Random, below: float, above: float, amount: float, step: Fraction = STEP) -> Fraction:
    pull = rng.uniform(-1.0, 1.0) * amount
    return math.trunc(Fraction(pull * (below if pull < 0 else above)) / step) * step


def room(fits, width: Fraction, step: Fraction) -> tuple[Fraction, Fraction]:
    out = []
    for sign in (-1, 1):
        t = Fraction(0)
        while t + step <= width and fits(sign * (t + step)):
            t += step
        out.append(t)
    return out[0], out[1]


def roofed(fixture: plan.Fixture) -> bool:
    return bool(fixture.roof) and fixture.roof != plan.BATTLEMENTS


def front_line(fixture: plan.Fixture, o) -> tuple[str, Fraction, Fraction]:
    r = next(r for r in fixture.rooms if r.key == o.room)
    return o.side, {"south": r.z1, "north": r.z0, "east": r.x1, "west": r.x0}[o.side], o.at


def columns(fixture: plan.Fixture) -> list[tuple]:
    out: dict[tuple, list] = {}
    for o in fixture.openings:
        out.setdefault(front_line(fixture, o), []).append(o)
    return [tuple(members) for members in out.values() if any(o.kind in SHIFTED for o in members)]


def ridge_offers(fixture: plan.Fixture) -> list[str]:
    if fixture.ridge or not fixture.street or not roofed(fixture) or fixture.roof_form == "flat":
        return []
    return [w for w in plan.RIDGE_WORDS if not plan.roof_wrong(replace(fixture, ridge=w))]


def mono_offers(fixture: plan.Fixture) -> list[str]:
    if (fixture.roof_form != "gable" or fixture.roof_high or not roofed(fixture)
            or not P.wears(fixture.family, "mono", fixture.look.covering, fixture.roof_ends)):
        return []
    return [s for s in plan.HIGH_SIDES.get(plan.ridge_axis(fixture), {})
            if not plan.roof_wrong(replace(fixture, roof_form="mono", roof_high=s))]


def jetty_offers(fixture: plan.Fixture, prefix: tuple[str, ...]) -> list[str]:
    upper = max([r.storey for r in fixture.rooms] or [0])
    rest = ("none",) * (upper - len(prefix) - 1)
    return [w for w in P.JETTY_WORDS if (w == "none" and rest) or not plan.roof_wrong(replace(fixture, jetty=prefix + (w,) + rest))]


def gable_offers(fixture: plan.Fixture) -> list[str]:
    if fixture.gable_jetty or not any(w != "none" for w in fixture.jetty):
        return []
    return [w for w in P.JETTY_WORDS[1:] if not plan.roof_wrong(replace(fixture, gable_jetty=w))]


def end_offers(fixture: plan.Fixture) -> list[str]:
    if fixture.roof_ends or fixture.roof_form not in ("gable", "low") or not roofed(fixture):
        return []
    return [w for w in P.ROOF_ENDS[1:] if P.wears(fixture.family, fixture.roof_form, fixture.look.covering, w)
            and not plan.roof_wrong(replace(fixture, roof_ends=w))]


def eave_room(fixture: plan.Fixture, pitch: float, eave: Fraction) -> tuple[Fraction, Fraction]:
    e0, e1 = P.COVERINGS[fixture.look.covering].eave
    look = fixture.look

    def fits(t: Fraction) -> bool:
        e = eave + t
        return e0 <= e <= e1 and not plan.roof_wrong(replace(fixture, look=plan.Look(pitch, e, look.tint, look.covering)))
    return room(fits, max(eave - e0, e1 - eave), EAVE_STEP)


def column_slack(fixture: plan.Fixture, members: tuple) -> tuple[Fraction, Fraction]:
    lines, _, _ = plan.lone_or_rooms(fixture)
    gap = P.MEASURES[fixture.family].surround_gap
    names = {o.source for o in members}
    lo, hi = Fraction(-10 ** 6), Fraction(10 ** 6)
    for line in lines:
        mine = [a for a in line.apertures if a.source in names]
        if not mine:
            continue
        sign = 1 if (line.end[0] - line.start[0]) + (line.end[1] - line.start[1]) > 0 else -1
        others = [a for a in line.apertures if a.source not in names]
        down = min(a.start for a in mine) - line.ends[0].margin
        up = line.length - line.ends[1].margin - max(a.end for a in mine)
        for a in mine:
            for b in others:
                if b.end <= a.start:
                    down = min(down, a.start - b.end - gap)
                elif b.start >= a.end:
                    up = min(up, b.start - a.end - gap)
        lo, hi = (max(lo, -down), min(hi, up)) if sign > 0 else (max(lo, -up), min(hi, down))
    return lo, hi


def shift_room(fixture: plan.Fixture, members: tuple) -> tuple[Fraction, Fraction]:
    lo, hi = column_slack(fixture, members)
    swing = Fraction(SHIFT_SWING)
    return (math.floor(min(-lo, swing) / STEP) * STEP, math.floor(min(hi, swing) / STEP) * STEP)


def chimney_fits(fixture: plan.Fixture, layout, t: Fraction) -> bool:
    x, z = fixture.chimney
    moved = replace(fixture, chimney=(x + t, z))
    return (layout.covering(float(x + t), float(z)) is not None
            and not plan.past_reach(moved.jetty, moved.reach, plan.reach(moved, layout)))


def chimney_room(fixture: plan.Fixture) -> tuple[Fraction, Fraction]:
    layout = plan.roof_layout(fixture)
    return room(lambda t: chimney_fits(fixture, layout, t), CHIMNEY_SWING, STEP)


@lru_cache(maxsize=None)
def vary(fixture: plan.Fixture, v: Variation) -> plan.Fixture:
    rng = random.Random(f"{fixture.key}:{v.seed}")
    roof_rng = random.Random(f"{fixture.key}:{v.seed}:roof")
    face_rng = random.Random(f"{fixture.key}:{v.seed}:face")
    out = _form(roof_rng, _ridge(rng, fixture, v), v)
    out = _ends(roof_rng, _gable(rng, _jetty(rng, _look(rng, out, v), v), v), v)
    out = _face(face_rng, _chimney(rng, _shifts(rng, out, v), v), v)
    wrong = sorted({d["code"] for d in plan.build(out, 0)["diagnostics"]})
    if wrong:
        raise ValueError(f"{fixture.key}: the drawn house does not build ({', '.join(wrong)})")
    return out


FACE_PATTERN_POOL = ("posts", "braces", "cross")
FACE_PATTERN_WEIGHTS = (4, 4, 1)
FACE_INFILL_POOL = ("plaster", "plank", "clay", "mud_brick", "red_brick")
FACE_INFILL_WEIGHTS = (4, 4, 2, 1, 1)
PLANK_PAINTS = ("pale_blue", "yellow", "ochre", "green", "dark_brown", "weathered", "bright_blue")
PLASTER_PAINTS = ("cream", "warm_cream", "ochre", "sage")
WINDOW_STYLE_POOL = ("shuttered", "multipane", "plain")
WINDOW_STYLE_WEIGHTS = (4, 2, 2)


def _face(rng: random.Random, fixture: plan.Fixture, v: Variation) -> plan.Fixture:
    if not v.amount or P.MEASURES[fixture.family].trim is None:
        return fixture
    f = fixture.face
    infill = f.infill or rng.choices(FACE_INFILL_POOL, weights=FACE_INFILL_WEIGHTS)[0]
    if f.pattern:
        pattern = f.pattern
    elif infill == "stone":
        pattern = "plain"
    else:
        pattern = rng.choices(FACE_PATTERN_POOL, weights=FACE_PATTERN_WEIGHTS)[0]
    if f.paint:
        paint = f.paint
    elif infill == "plank":
        paint = rng.choice(PLANK_PAINTS)
    elif infill in ("plaster", "clay"):
        paint = rng.choice(PLASTER_PAINTS)
    else:
        paint = ""
    windows = f.windows or rng.choices(WINDOW_STYLE_POOL, weights=WINDOW_STYLE_WEIGHTS)[0]
    dormers = fixture.dormers
    if not dormers and fixture.roof_form == "gable" and fixture.ridge == "along" and max(fixture.size) >= 12:
        dormers = rng.choices((0, 1, 2), weights=(5, 3, 2))[0]
    old = fixture.old or (rng.random() < 0.2)
    return replace(fixture, face=plan.Face(pattern=pattern, infill=infill, paint=paint,
                                           frame_paint=f.frame_paint, windows=windows),
                   dormers=dormers, old=old)


def _look(rng: random.Random, fixture: plan.Fixture, v: Variation) -> plan.Fixture:
    roofing, _ = plan.roof_look(fixture)
    low, high = roofing.range or (roofing.pitch, roofing.pitch)
    pitch = v.pitch if v.pitch is not None else roofing.pitch + float(_within(rng, roofing.pitch - low, high - roofing.pitch, v.amount))
    tint = v.tint if v.tint is not None else round(rng.uniform(-1.0, 1.0) * TINT_SWING * v.amount, 3)
    eave = v.eave if v.eave is not None else roofing.eave
    if v.eave is None and v.amount and roofed(fixture) and not plan.roof_wrong(replace(fixture, look=plan.Look(pitch, eave, tint, fixture.look.covering))):
        below, above = eave_room(fixture, pitch, eave)
        eave += _within(rng, float(below), float(above), v.amount, EAVE_STEP)
    return replace(fixture, look=plan.Look(pitch, eave, tint, fixture.look.covering))


def _ridge(rng: random.Random, fixture: plan.Fixture, v: Variation) -> plan.Fixture:
    if fixture.ridge or not fixture.street or not roofed(fixture) or (v.ridge is None and not v.amount):
        return fixture
    offers = ridge_offers(fixture)
    across = rng.random() < ACROSS_SHARE
    if v.ridge is not None:
        if v.ridge not in offers:
            raise ValueError(f"{fixture.key}: the ridge cannot run {v.ridge} the street")
        return replace(fixture, ridge=v.ridge)
    if not offers:
        return fixture
    wish = plan.RIDGE_WORDS[0 if across else 1]
    return replace(fixture, ridge=wish if wish in offers else offers[0])


def _form(rng: random.Random, fixture: plan.Fixture, v: Variation) -> plan.Fixture:
    if not v.amount:
        return fixture
    offers = mono_offers(fixture)
    if not offers or rng.random() >= MONO_SHARE:
        return fixture
    return replace(fixture, roof_form="mono", roof_high=rng.choice(offers))


def _jetty(rng: random.Random, fixture: plan.Fixture, v: Variation) -> plan.Fixture:
    upper = max([r.storey for r in fixture.rooms] or [0])
    if fixture.jetty or not fixture.reach or not upper or P.MEASURES[fixture.family].jetty is None or not v.amount:
        return fixture
    words: tuple[str, ...] = ()
    for _ in range(upper):
        offers = jetty_offers(fixture, words)
        if not offers:
            raise ValueError(f"{fixture.key}: no jetty lets the gable jetty {fixture.gable_jetty} build")
        words += (rng.choice(offers),)
    return replace(fixture, jetty=words)


def _gable(rng: random.Random, fixture: plan.Fixture, v: Variation) -> plan.Fixture:
    if not v.amount:
        return fixture
    offers = gable_offers(fixture)
    if not offers:
        return fixture
    return replace(fixture, gable_jetty=rng.choice(["", *offers]))


def _ends(rng: random.Random, fixture: plan.Fixture, v: Variation) -> plan.Fixture:
    if not v.amount:
        return fixture
    offers = end_offers(fixture)
    if not offers:
        return fixture
    words = [P.ROOF_ENDS[0], *offers]
    drawn = rng.choices(words, weights=[END_WEIGHTS[P.ROOF_ENDS.index(w)] for w in words])[0]
    return fixture if drawn == P.ROOF_ENDS[0] else replace(fixture, roof_ends=drawn)


def _shifts(rng: random.Random, fixture: plan.Fixture, v: Variation) -> plan.Fixture:
    asked = dict(v.shifts)
    unknown = set(asked) - {o.source for o in fixture.openings if o.kind in SHIFTED}
    if unknown:
        raise ValueError(f"{fixture.key}: no window or door {', '.join(sorted(unknown))} to move")
    out = fixture
    for members in columns(fixture):
        named = [o.source for o in members if o.source in asked]
        if len({asked[n] for n in named}) > 1:
            raise ValueError(f"{fixture.key}: {', '.join(named)} stand in one column and cannot move apart")
        if named and asked[named[0]] and any(o.kind not in SHIFTED for o in members):
            raise ValueError(f"{fixture.key}: {named[0]} stands in a column with an opening that does not move")
        if any(o.kind not in SHIFTED for o in members) or not (named or v.amount):
            continue
        current = tuple(o for o in out.openings if o.source in {m.source for m in members})
        if named:
            shift = asked[named[0]]
            lo, hi = column_slack(out, current)
            if not lo <= shift <= hi:
                raise ValueError(f"{fixture.key}: {named[0]} cannot move by {shift} with its column")
        else:
            below, above = shift_room(out, current)
            shift = _within(rng, float(below), float(above), v.amount)
        out = replace(out, openings=tuple(replace(o, at=o.at + shift) if o in current else o for o in out.openings))
    return out


def _chimney(rng: random.Random, fixture: plan.Fixture, v: Variation) -> plan.Fixture:
    if fixture.chimney is None:
        if v.chimney is not None:
            raise ValueError(f"{fixture.key}: no chimney to move")
        return fixture
    if v.chimney is None and not v.amount:
        return fixture
    if v.chimney is not None:
        if not chimney_fits(fixture, plan.roof_layout(fixture), v.chimney):
            raise ValueError(f"{fixture.key}: the chimney cannot move by {v.chimney}")
        return replace(fixture, chimney=(fixture.chimney[0] + v.chimney, fixture.chimney[1]))
    below, above = chimney_room(fixture)
    shift = _within(rng, float(below), float(above), v.amount)
    return replace(fixture, chimney=(fixture.chimney[0] + shift, fixture.chimney[1]))
