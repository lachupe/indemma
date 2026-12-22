from __future__ import annotations

from dataclasses import dataclass
from fractions import Fraction
from itertools import pairwise

from tools.house_lab.parts import DEFAULT_FAMILY, KITS, MEASURES, PARTS, folk_door_fits, q, surround_for


@dataclass(frozen=True)
class Aperture:
    kind: str
    centre: Fraction
    span: Fraction
    source: str

    @property
    def start(self) -> Fraction:
        return self.centre - self.span / 2

    @property
    def end(self) -> Fraction:
        return self.centre + self.span / 2


@dataclass(frozen=True)
class Segment:
    start: Fraction
    end: Fraction
    part: str
    source: str

    @property
    def width(self) -> Fraction:
        return self.end - self.start


@dataclass(frozen=True)
class Diagnostic:
    code: str
    run: str
    start: Fraction
    end: Fraction
    piece: str
    reason: str

    def row(self) -> dict:
        return {"code": self.code, "run": self.run, "interval": [float(self.start), float(self.end)], "piece": self.piece,
                "reason": self.reason}


@dataclass(frozen=True)
class Fit:
    run: str
    length: Fraction
    segments: tuple[Segment, ...]
    diagnostics: tuple[Diagnostic, ...]

    @property
    def ok(self) -> bool:
        return not self.diagnostics


def aperture(kind: str, centre, span, source: str) -> Aperture:
    return Aperture(kind, q(centre), q(span), source)


@dataclass(frozen=True)
class End:
    kind: str
    margin: Fraction

    @property
    def code(self) -> str:
        return {"outside": "aperture_in_corner_post", "inside": "aperture_in_corner_post", "tee": "aperture_in_tee",
                "cross": "aperture_in_cross"}.get(self.kind, "aperture_in_end")


def end_of(value, family: str = DEFAULT_FAMILY) -> End:
    if isinstance(value, End):
        return value
    corner = MEASURES[family].corner
    if isinstance(value, bool):
        return End("outside", corner) if value else End("free", q(0))
    return End(value, q(0) if value == "free" else corner)


def _reserve(run: str, length: Fraction, ends: tuple[End, End], apertures: list[Aperture], family: str):
    placed: list[Segment] = []
    wrong: list[Diagnostic] = []
    low = ends[0].margin
    high = length - ends[1].margin
    previous: Aperture | None = None
    for a in apertures:
        part = surround_for(a.kind, a.span, family)
        if a.start < 0 or a.end > length:
            wrong.append(Diagnostic("aperture_outside_run", run, a.start, a.end, a.kind,
                                    f"{a.source} reaches past the run [0, {float(length):g}]"))
        elif a.start < low or a.end > high:
            end = ends[0] if a.start < low else ends[1]
            wrong.append(Diagnostic(end.code, run, a.start, a.end, a.kind,
                                    f"{a.source} overlaps the {end.kind} end of {float(end.margin):g}; "
                                    f"clear span is [{float(low):g}, {float(high):g}]"))
        elif previous is not None and a.start < previous.end:
            wrong.append(Diagnostic("apertures_overlap", run, a.start, previous.end, a.kind,
                                    f"{a.source} overlaps {previous.source}"))
        elif previous is not None and a.start < previous.end + MEASURES[family].surround_gap:
            wrong.append(Diagnostic("surrounds_too_close", run, previous.end, a.start, a.kind,
                                    f"{a.source} stands {float(a.start - previous.end):g} from {previous.source}; "
                                    f"surrounds keep {float(MEASURES[family].surround_gap):g} clear"))
        elif part is None:
            wrong.append(Diagnostic("no_part_for_aperture", run, a.start, a.end, a.kind,
                                    f"no {a.kind} surround has a joining length of {float(a.span):g}"))
        elif a.kind == "door" and part.key == KITS[family].apertures["door"][0] and not folk_door_fits(part.opening):
            wrong.append(Diagnostic("door_outside_folk", run, a.start, a.end, part.key,
                                    "the door's clear opening is outside the folk's door sizes"))
        else:
            placed.append(Segment(a.start, a.end, part.key, a.source))
        previous = a if previous is None or a.end > previous.end else previous
    return placed, wrong


def _pack(start: Fraction, end: Fraction, from_end: bool, source: str, family: str) -> list[Segment]:
    out: list[Segment] = []
    width = end - start
    order: list[tuple[str, Fraction]] = []
    bays = KITS[family].fill
    for key in bays:
        bay = PARTS[key].length
        while width >= bay:
            order.append((key, bay))
            width -= bay
    if width > 0:
        order.append((KITS[family].end, width))
    if from_end:
        order.reverse()
    t = start
    for index, (key, w) in enumerate(order):
        out.append(Segment(t, t + w, key, f"{source}#{index}"))
        t += w
    return out


def fit_run(run: str, length, apertures: list[Aperture], ends=(True, True), family: str = DEFAULT_FAMILY,
            breaks: tuple[Fraction, ...] = ()) -> Fit:
    length = q(length)
    if length <= 0:
        return Fit(run, length, (), (Diagnostic("run_without_length", run, q(0), length, "run", "the run has no length"),))
    ordered = sorted(apertures, key=lambda a: (a.start, a.end, a.kind, a.source))
    reserved, wrong = _reserve(run, length, (end_of(ends[0], family), end_of(ends[1], family)), ordered, family)
    if wrong:
        return Fit(run, length, (), tuple(wrong))
    segments: list[Segment] = []
    t = q(0)
    gaps: list[tuple[Fraction, Fraction]] = []
    for s in reserved:
        gaps.append((t, s.start))
        t = s.end
    gaps.append((t, length))
    for index, (a, b) in enumerate(gaps):
        if b <= a:
            continue
        first, last = index == 0, index == len(gaps) - 1
        from_end = last and not first
        if not first and not last:
            from_end = False
        stops = [a, *sorted(at for at in breaks if a < at < b), b]
        for part, (start, end) in enumerate(pairwise(stops)):
            segments.extend(_pack(start, end, from_end, f"{run}/free{index}" + (f".{part}" if len(stops) > 2 else ""), family))
    segments.extend(reserved)
    segments.sort(key=lambda s: s.start)
    return Fit(run, length, tuple(segments), ())


def coverage_faults(result: Fit) -> list[str]:
    faults: list[str] = []
    t = q(0)
    for s in result.segments:
        if s.start != t:
            faults.append(f"{result.run}: gap or overlap at {t} (next piece starts {s.start})")
        if not PARTS[s.part].fits(s.width):
            faults.append(f"{result.run}: {s.part} cannot join over {s.width}")
        t = s.end
    if t != result.length:
        faults.append(f"{result.run}: covered to {t} of {result.length}")
    return faults
