from __future__ import annotations

import math
from dataclasses import dataclass
from itertools import pairwise

from tools.house_lab import parts as P

POST, RAIL, PLATE, BRACE = 0.20, 0.18, 0.22, 0.16
CASING = 0.13
NARROWEST = 0.35
LONGEST_PLATE = 9.0
LOWEST_FRAME = 1.5
TIMBERS = ("stud", "mid_rail", "top_rail", "brace", "gable_post", "gable_beam", "bargeboard")
EDGE = 1e-6


@dataclass(frozen=True)
class Style:
    panel: float
    rail: str = "breast"
    braces: str = ""
    field: str = ""


STYLES: dict[str, Style] = {
    "posts": Style(2.1, braces="strut"),
    "braces": Style(2.1, braces="head"),
    "cross": Style(2.1, rail="mid", field="crosses"),
    "blocks": Style(2.1, rail="staggered", braces="strut"),
    "fachwerk": Style(2.1, rail="staggered", braces="man"),
    "close_stud": Style(1.05, rail="", braces="strut"),
    "square_grid": Style(1.6, rail="double", braces="strut"),
    "kopfband": Style(2.4, braces="head"),
    "fussband": Style(2.4, rail="mid", braces="foot"),
    "strebe": Style(2.1, braces="strut"),
    "wilder_mann": Style(2.4, braces="man"),
    "andreaskreuz_sill": Style(2.1, rail="mid", field="cross"),
    "raute": Style(2.1, rail="mid", field="diamond"),
    "k_brace": Style(2.4, rail="mid", braces="both"),
    "baluster_sill": Style(2.1, rail="mid", field="balusters", braces="head"),
    "herringbone": Style(2.1, rail="mid", field="herringbone"),
    "double_rail": Style(2.4, rail="double", braces="strut"),
}


@dataclass(frozen=True)
class Gap:
    start: float
    end: float
    sill: float
    head: float


@dataclass(frozen=True)
class Member:
    key: str
    kind: str
    start: tuple[float, float]
    end: tuple[float, float]
    wide: float


@dataclass(frozen=True)
class Post:
    start: float
    end: float
    own: bool

    @property
    def middle(self) -> float:
        return (self.start + self.end) / 2


@dataclass(frozen=True)
class Field:
    left: Post
    right: Post
    gap: Gap | None = None


def posts_and_fields(low: Post, high: Post, gaps: list[Gap], panel: float) -> tuple[list[Post], list[Field]]:
    posts, fields = [low], []

    def reach(at: float, room: float) -> None:
        last = posts[-1]
        count = max(1, math.ceil((at - last.end - EDGE) / panel))
        clear = (at - last.end - (count - 1) * POST) / count
        for i in range(1, count):
            start = last.end + i * clear + (i - 1) * POST
            posts.append(Post(start, start + POST, True))
            fields.append(Field(posts[-2], posts[-1]))
        if room:
            posts.append(Post(at, at + room, True))
            fields.append(Field(posts[-2], posts[-1]))

    for gap in sorted(gaps, key=lambda g: g.start):
        before = gap.start - CASING - POST
        if before - posts[-1].end >= NARROWEST:
            reach(before, POST)
        left = posts[-1]
        after = gap.end + CASING
        right = high if high.start - after - POST < NARROWEST else Post(after, after + POST, True)
        posts.append(right)
        fields.append(Field(left, right, gap))
    if posts[-1] is not high:
        reach(high.start, 0.0)
        fields.append(Field(posts[-1], high))
        posts.append(high)
    return posts, fields


def beside(gap: Gap) -> tuple[float, float]:
    return gap.sill - CASING - RAIL / 2, gap.head + CASING + RAIL / 2


def rail_heights(style: Style, foot: float, head: float, gaps: list[Gap], index: int) -> list[float]:
    tall = head - foot
    breast, top, mid = foot + 0.19 * tall, foot + 0.80 * tall, foot + 0.46 * tall
    for gap in gaps[:1]:
        under, over = beside(gap)
        breast = under if under - RAIL / 2 - foot > 0.15 else breast
        top = over if head - over - RAIL / 2 > 0.15 else top
    return {"": [], "breast": [breast], "mid": [mid], "double": [breast, top],
            "staggered": [breast] if index % 2 else [mid]}[style.rail]


def braced(field: Field) -> bool:
    return field.gap is None and field.right.start - field.left.end >= 0.9


def corner_braces(name: str, post: Post, side: int, room: float, foot: float, head: float, word: str) -> list[Member]:
    tall = head - foot
    x = post.middle
    edge = post.end if side > 0 else post.start
    far = edge + side * room
    short = edge + side * min(room, 0.26 * tall)
    out = []
    if word in ("strut", "man"):
        out.append(Member(f"{name}/strut", "brace", (far, foot), (x, foot + 0.70 * tall), BRACE))
    if word in ("head", "both", "man"):
        out.append(Member(f"{name}/head", "brace", (x, head - 0.27 * tall), (short, head), BRACE))
    if word in ("foot", "both"):
        out.append(Member(f"{name}/foot", "brace", (x, foot + 0.27 * tall), (short, foot), BRACE))
    return out


def field_work(name: str, field: Field, word: str, index: int, foot: float, rail: float, head: float) -> list[Member]:
    a, c = field.left.middle, field.right.middle
    mid = (field.left.end + field.right.start) / 2
    if word in ("cross", "crosses"):
        bands = [(foot, rail)] + ([(rail, head)] if word == "crosses" else [])
        return [Member(f"{name}/cross-{i}{hand}", "brace", ends[0], ends[1], BRACE * 0.85) for i, (lo, hi) in enumerate(bands)
                for hand, ends in (("a", ((a, lo), (c, hi))), ("b", ((c, lo), (a, hi))))]
    if word == "diamond":
        half = (foot + rail) / 2
        corners = [(a, half), (mid, rail), (c, half), (mid, foot)]
        return [Member(f"{name}/diamond-{i}", "brace", p, corners[(i + 1) % 4], BRACE * 0.85) for i, p in enumerate(corners)]
    if word == "balusters":
        return [Member(f"{name}/baluster-{i}", "stud", (x, foot), (x, rail), POST * 0.6)
                for i, x in enumerate((mid - (mid - field.left.end) / 3, mid + (mid - field.left.end) / 3))]
    if word == "herringbone":
        return [Member(f"{name}/herring", "brace", (a, rail), (c, head), BRACE) if index % 2 == 0 else
                Member(f"{name}/herring", "brace", (c, rail), (a, head), BRACE)]
    return []


def plates(low: Post, high: Post, posts: list[Post], y: float, wide: float) -> list[Member]:
    joints = [low.start if low.own else low.end]
    for post, after in pairwise(posts[1:]):
        if after.middle - joints[-1] > LONGEST_PLATE:
            joints.append(post.middle)
    joints.append(high.end if high.own else high.start)
    return [Member(f"top-rail-{i}", "top_rail", (a, y), (c, y), wide) for i, (a, c) in enumerate(pairwise(joints))]


def wall(low: Post, high: Post, foot: float, plate: float, top: float, gaps: list[Gap], pattern: str) -> list[Member]:
    style = STYLES[pattern]
    posts, fields = posts_and_fields(low, high, gaps, style.panel)
    out = plates(low, high, posts, (plate + top) / 2, top - plate)
    windows = [g for g in gaps if g.sill > foot]
    for i, post in enumerate(posts):
        if post.own:
            out.append(Member(f"stud-{i}", "stud", (post.middle, foot), (post.middle, plate), post.end - post.start))
    plain = [i for i, field in enumerate(fields) if braced(field)]
    worked = {plain[0], plain[len(plain) // 2], plain[-1]} if plain else set()
    for i, field in enumerate(fields):
        a, c = field.left.end, field.right.start
        name = f"field-{i}"
        if field.gap is not None:
            under, over = beside(field.gap)
            if field.gap in windows and under - RAIL / 2 - foot > 0.15:
                out.append(Member(f"{name}/sill-rail", "mid_rail", (a, under), (c, under), RAIL))
            if plate - over - RAIL / 2 > 0.15:
                out.append(Member(f"{name}/head-rail", "mid_rail", (a, over), (c, over), RAIL))
            continue
        if c - a < NARROWEST:
            continue
        heights = rail_heights(style, foot, plate, windows, i)
        for k, y in enumerate(heights):
            out.append(Member(f"{name}/rail-{k}", "mid_rail", (a, y), (c, y), RAIL))
        if style.field and i in worked and c - a >= 0.6:
            out += field_work(name, field, style.field, i, foot, heights[0], plate)
    free = set(plain) if not style.field else set(plain) - worked
    last = len(posts) - 1
    middle = [((i, -1, i - 1), (i, 1, i)) for i in range(1, last)] if style.braces and style.braces != "strut" else []
    for legs in [((0, 1, 0),), ((last, -1, last - 1),)] + middle:
        if not style.braces or not all(at in free for _, _, at in legs):
            continue
        for i, side, at in legs:
            room = fields[at].right.start - fields[at].left.end
            out += corner_braces(f"post-{i}/{'left' if side < 0 else 'right'}", posts[i], side, room, foot, plate, style.braces)
            free.discard(at)
    return out


def gable(half: float, base: float, peak: float, knee: float, window: Gap | None, stepped: bool, pattern: str) -> list[Member]:
    style = STYLES[pattern]
    slope = (peak - base) / half
    rafter = 0.20
    sunk = rafter / 2 * math.hypot(1.0, slope)

    def out_at(y: float) -> float:
        return max(0.0, (peak - sunk - y) / slope)

    out = []
    crown = min(peak - sunk, knee)
    for name, side in (("left", -1), ("right", 1)):
        out.append(Member(f"barge-{name}", "bargeboard", (side * out_at(base), base), (side * out_at(crown), crown), rafter))
    if stepped:
        out.append(Member("foot", "gable_beam", (-out_at(base), base + PLATE / 2), (out_at(base), base + PLATE / 2), PLATE))
    foot = base + (PLATE if stepped else 0.0)
    levels = [foot]
    lift = 2.6 if window is None else window.head + CASING + RAIL / 2 - foot
    while levels[-1] + lift < crown - 0.5 and out_at(levels[-1] + lift) > 0.8:
        levels.append(levels[-1] + lift)
        lift = 2.4
    if knee < peak - sunk:
        levels.append(crown)
    for k, y in enumerate(levels[1:], 1):
        out.append(Member(f"collar-{k}", "gable_beam", (-out_at(y), y), (out_at(y), y), RAIL))
    for k, (lo, hi) in enumerate(pairwise(levels)):
        room = out_at(hi)
        if k == 0 and window is not None:
            inner = window.end + CASING + POST / 2
            places = [-inner, inner]
        else:
            inner = 0.0
            places = [0.0]
        count = math.floor((room - inner - 0.5) / style_panel(style))
        for n in range(1, count + 1):
            step = inner + (room - 0.35 - inner) * n / count
            places += [-step, step]
        low = lo if k == 0 else lo + RAIL / 2
        for n, x in enumerate(sorted(places)):
            out.append(Member(f"post-{k}-{n}", "gable_post", (x, low), (x, hi - RAIL / 2), POST))
        if k == 0 and window is not None:
            y = window.sill - CASING - RAIL / 2
            out.append(Member("window-rail", "gable_beam", (-inner + POST / 2, y), (inner - POST / 2, y), RAIL))
        if style.braces or style.field:
            reach = sorted(abs(x) for x in places)[-1]
            if k == 0 and reach > 1.2:
                before = max([abs(x) for x in places if abs(x) < reach - EDGE] or [0.0])
                for name, side in (("left", -1), ("right", 1)):
                    out.append(Member(f"strut-{k}-{name}", "brace", (side * reach, lo), (side * before, lo + 0.8 * (hi - lo)), BRACE))
    last = levels[-1]
    if knee >= peak - sunk and peak - last > 0.9:
        out.append(Member("king", "gable_post", (0.0, last + (RAIL / 2 if len(levels) > 1 else 0.0)), (0.0, peak - sunk * 1.6), POST))
    return out


def style_panel(style: Style) -> float:
    return max(1.8, style.panel)


def bar(member: Member) -> tuple[tuple[float, float], float, float]:
    (t0, y0), (t1, y1) = member.start, member.end
    return ((t0 + t1) / 2, (y0 + y1) / 2), math.hypot(t1 - t0, y1 - y0), math.degrees(math.atan2(y1 - y0, t1 - t0))


@dataclass(frozen=True)
class Plane:
    start: tuple[float, float]
    yaw: float


def point(plane, t: float, z: float) -> tuple[float, float]:
    a = math.radians(plane.yaw)
    ux, uz, nx, nz = (round(v, 12) for v in (math.cos(a), -math.sin(a), math.sin(a), math.cos(a)))
    return float(plane.start[0]) + ux * t + nx * z, float(plane.start[1]) + uz * t + nz * z


def framed(b) -> bool:
    return b.m.trim is not None and b.fixture.face.pattern in STYLES and b.fixture.face.infill != "stone"


def sill_top(b, base: float, top: float) -> float | None:
    foot = max(base, float(b.fixture.stone_to)) + float(b.m.trim)
    return foot if top - foot >= LOWEST_FRAME else None


def lay(b, run, key: str, members: list[Member], source: dict, storey: int, layer: str, group: str = "") -> None:
    seen = 0
    for member in members:
        (t, y), long, turn = bar(member)
        relief, ahead = P.FACE_RELIEF, 0.0
        if member.kind == "brace":
            relief, ahead, seen = relief * 0.7, 0.006 * (seen % 2), seen + 1
        upright, level = member.start[0] == member.end[0], member.start[1] == member.end[1]
        size = (member.wide, long, relief) if upright else (long, member.wide, relief)
        x, z = point(run, t, ahead + relief / 2)
        b.add(f"{key}/{member.key}", member.kind, "box", "detail", layer, source, (x, y, z), size, yaw=run.yaw,
              roll=0.0 if upright or level else turn, storey=storey, group=group, colour=b.frame_colour())
