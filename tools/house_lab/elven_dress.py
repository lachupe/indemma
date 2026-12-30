from __future__ import annotations

import dataclasses
import hashlib
import itertools
import math
from typing import NamedTuple

from bake.edges import plots_beside
from bake.shared.grid import CELL_UNITS
from tools.house_lab import block_roof as B
from tools.house_lab import hull as H

NEAR = 0.01
WALKED = 0.5
CENTRED = 0.5
LIP = 0.06
EAVE_LEAST = 1.56
STRUT_LEAST = 0.9
CREST_SPAN = 3.4


class Front(NamedTuple):
    side: str
    along: float


@dataclasses.dataclass(frozen=True)
class Wearer:
    name: str = ""
    fronts: tuple[Front, ...] = ()
    walls: frozenset[tuple[str, str]] = frozenset()
    backed: frozenset[str] = frozenset()


def along_of(side: str, spot: list[float]) -> float:
    dx, dz = B.SIDES[side]
    return float(spot[0]) * abs(dz) - float(spot[1]) * abs(dx)


def fronts_of(ways: list[dict]) -> dict[str, tuple[Front, ...]]:
    found: dict[str, set[Front]] = {}
    for way in ways:
        faces = list(way["faces"].values())
        if plots_beside.concealed(faces):
            continue
        for face in faces:
            window = face.get("window") or {}
            if face.get("exit") and face.get("dir") in B.SIDES and window.get("at"):
                found.setdefault(str(face["room"]), set()).add(Front(face["dir"], along_of(face["dir"], window["at"])))
    return {room: tuple(sorted(held)) for room, held in found.items()}


def walls_of(edges: list[dict]) -> dict[str, frozenset[tuple[str, str]]]:
    found: dict[str, set[tuple[str, str]]] = {}
    for edge in edges:
        for end in ("a", "b"):
            kit = (edge.get(f"kit_{end}") or {}).get("kit")
            if kit and edge.get(end) and edge.get(f"dir_{end}") in B.SIDES:
                found.setdefault(str(edge[end]), set()).add((edge[f"dir_{end}"], kit))
    return {room: frozenset(held) for room, held in found.items()}


def pick(name: str, what: str, options: list):
    return options[int(hashlib.sha256(f"{name}:{what}".encode()).hexdigest(), 16) % len(options)]


def worn(place: dict, look: str) -> str:
    return place.get("wears", {}).get(look, look)


def coloured(finish: dict, name: str) -> dict:
    tones = finish["covering"].get("tones")
    return {**finish, "covering": {**finish["covering"], "colour": pick(name, "covering", tones)}} if tones else finish


def reach_of(rows: dict[str, list], cells: list[B.Cell], profile: B.Profile, narrow: dict) -> B.Profile:
    own = {cell.key for cell in cells}
    for cell, (other, row) in itertools.product(cells, rows.items()):
        if other in own or not row or row[8] != "roofed" or abs(plots_beside.floor_of(row) - plots_beside.floor_of(rows[cell.key])) > profile.wall_top:
            continue
        gaps = [abs(row[i] + row[2 + i] / 2 - (cell.x, cell.y)[i]) - (row[2 + i] + (cell.wide, cell.deep)[i]) / 2 for i in (0, 1)]
        if min(gaps) < -NEAR and max(gaps) > NEAR and max(gaps) * CELL_UNITS < 2 * profile.eave + WALKED:
            return dataclasses.replace(profile, eave=narrow["eave"], verge=narrow["verge"])
    return profile


def joined_cells(cells: list[B.Cell]) -> list[list[B.Cell]]:
    left, out = {(cell.x, cell.y): cell for cell in cells if cell.whole}, [[cell] for cell in cells if not cell.whole]
    while left:
        queue, group = [left.pop(next(iter(left)))], []
        while queue:
            cell = queue.pop()
            group.append(cell)
            queue += [left.pop(at) for at in [B.beside(cell, side) for side in B.SIDES] if at in left]
        out.append(group)
    return out


class Dress:
    def __init__(self, cover: B.Cover, profile: B.Profile, look: dict, wearer: Wearer, rows: list[dict]):
        self.cover, self.profile, self.look, self.wearer, self.rows = cover, profile, look, wearer, rows
        self.said = look["dress"]
        self.half = cover.half
        self.plain = B.Rows(cover, profile, look, frozenset())

    def height(self, across: float) -> float:
        return self.profile.height(abs(across), self.half)

    def under(self, across: float) -> float:
        return self.height(across) - self.profile.thick - 0.03

    def choice(self, what: str) -> str:
        return pick(self.wearer.name, what, self.said[what])

    def spot(self, side: str, along: float, out: float) -> tuple[float, float]:
        dx, dz = B.SIDES[side]
        return dx * out + abs(dz) * along, dz * out + abs(dx) * along

    def yaw(self, side: str) -> float:
        return math.degrees(math.atan2(*B.SIDES[side]))

    def put(self, key: str, part: str, side: str, along: float, y: float, out: float, size: tuple[float, float, float], far: tuple[float, float, float] | None = None,
            at: tuple[float, float, float] = (0.0, 0.0, 0.0), turned: float = 0.0) -> None:
        x, z = self.spot(side, along, out)
        shape = "box" if far is None else "profile"
        self.plain.rows = []
        self.plain.piece(key, part, (x, y, z), size, self.yaw(side) + turned, shape=shape)
        row = self.plain.rows[0]
        if far is not None:
            row.update(seen(far, at))
        self.rows.append(row)

    def build(self) -> list[dict]:
        self.corners()
        self.crests()
        opened = [side for side in self.cover.gables if self.opens(side)]
        for side in self.cover.gables:
            if side in self.cover.over:
                self.finial(side)
                self.verge_struts(side)
            elif self.cover.cell.whole and self.half == CELL_UNITS / 2.0 and side not in self.wearer.backed:
                self.blind_gable(side)
        if self.cover.cell.whole and not self.cover.ridge and not any(side in self.cover.over for side in self.cover.gables):
            self.top_finial()
        for side in opened:
            self.open_gable(side)
        for side in self.cover.over:
            if side not in self.cover.gables:
                self.eave_struts(side)
        for row in self.rows:
            row["part"] = self.said["own_parts"].get(row["part"], row["part"])
        return self.rows

    def door(self, side: str) -> float | None:
        found = [front.along for front in self.wearer.fronts if front.side == side]
        return min(found, key=abs) if found else None

    def opens(self, side: str) -> bool:
        whole = self.cover.cell.whole and self.half == CELL_UNITS / 2.0
        clear = side in self.cover.over and side not in self.cover.met
        return whole and clear and self.door(side) is not None

    def corners(self) -> None:
        size = self.look["sizes"]["eave_corner"]
        for row in self.rows:
            if row["part"] == "eave_corner":
                row.update(key=row["key"].removesuffix("/anchor"), shape="profile", size=size, **seen((size[0], 0.3, size[2]), (0.0, 0.0, 0.0)))

    def crests(self) -> None:
        self.rows[:] = [row for row in self.rows if not row["key"].startswith("ridge/")]
        long, high, deep = self.said["sizes"]["crest"]
        for side in (side for side in B.SIDES if side in self.plain.run):
            reach = self.plain.end(side)
            overlap = 0.05
            count = max(1, round(reach / long), math.ceil(reach / (CREST_SPAN - overlap)))
            step = reach / count
            for i in range(count):
                size = (step + overlap, high, deep)
                self.put(f"ridge/{side}-{i}", self.choice("crest"), side, 0.0, self.height(0.0) + high / 2 - 0.11, (i + 0.5) * step, size, (size[0], 0.45, 0.16), (0.0, -0.2, 0.0), 90.0)

    def finial(self, side: str) -> None:
        self.rows[:] = [row for row in self.rows if row["key"] != f"spire/{side}/anchor"]
        self.stand_finial(f"finial/{side}", side, self.plain.end(side) - 0.12)

    def top_finial(self) -> None:
        self.stand_finial("finial/top", "south", 0.0)

    def stand_finial(self, key: str, side: str, out: float) -> None:
        wide, high, deep = self.said["sizes"]["finial"]
        self.put(key, self.choice("finial"), side, 0.0, self.height(0.0) + high / 2 - 0.05, out, (wide, high, deep), (0.18, high * 0.8, 0.18), (0.0, -high * 0.1, 0.0))

    def strut(self, key: str, side: str, along: float, top: float, out: float, deep: float) -> None:
        if deep < STRUT_LEAST:
            return
        wide, high, long = self.said["sizes"]["strut"]
        size = (wide, max(high * min(deep / long, 1.0), 1.0), min(long, deep))
        self.put(key, "strut", side, along, top - size[1] / 2, out + size[2] / 2 - 0.04, size, (0.1, 0.12, size[2]), (0.0, size[1] / 2 - 0.08, 0.0))

    def eave_struts(self, side: str) -> None:
        reach = self.cover.cell.reach(B.ACROSS["z" if side in ("north", "south") else "x"][0])
        cut = any(side in pair for pair in self.cover.short)
        spots = [spot for spot in self.said["struts"] if abs(spot) < reach and not (cut and reach - abs(spot) < 1.0)]
        for i, along in enumerate(spots):
            self.strut(f"strut/{side}-{i}", side, along, self.profile.wall_top + 0.06, self.cover.cell.reach(side), self.profile.eave - 0.12)

    def verge_struts(self, side: str) -> None:
        falls = B.ACROSS["x" if side in ("east", "west") else "z"]
        for fall in falls:
            if fall in self.cover.over and (fall, side) not in self.cover.short:
                along = self.half - 0.75
                hand = 1.0 if sum(B.SIDES[fall]) > 0 else -1.0
                seat = self.said.get("verge_seat", self.profile.gable / 2)
                self.strut(f"strut/{side}-{fall}", side, hand * along, self.under(along + 0.1), self.cover.cell.reach(side) + seat, self.profile.verge - seat - 0.1)

    def open_gable(self, side: str) -> None:
        said, reach, top = self.said["gable"], self.cover.cell.reach(side), self.profile.wall_top
        self.rows[:] = [row for row in self.rows if not self.of_front(row, side)]
        for fall in B.ACROSS["x" if side in ("east", "west") else "z"]:
            for i, (t0, t1) in enumerate(itertools.pairwise(self.plain.breaks)):
                spots = self.plain.spots(fall, t0, t1)
                self.back_wall(f"back/{side}-{fall}-{i}", side, spots, reach - said["deep"])
        deck = top + said["deck"]
        wide, out = 2 * (self.half - 0.12), said["out"]
        self.put(f"deck/{side}", "gable_deck", side, 0.0, top + said["deck"] / 2 - 0.02, reach + (out - said["deep"]) / 2, (wide, said["deck"] + 0.04, said["deep"] + out))
        posts = self.choice("posts")
        line, tie = reach + 0.02, posts[-1] + 0.2
        beam = self.under(tie) - 0.14
        self.put(f"tie/{side}", "gable_tie", side, 0.0, beam - 0.1, line, (2 * tie, 0.2, 0.2))
        stands = sorted({*posts, *(-spot for spot in posts)})
        head = beam - 0.18
        for i, along in enumerate(stands):
            self.put(f"post/{side}-{i}", "gable_post", side, along, (deck + head) / 2, line, (0.5, head - deck, 0.5), (0.14, head - deck, 0.14))
        for i, (a, b) in enumerate(itertools.pairwise(stands)):
            size = (b - a, said["arch"], 0.12)
            self.put(f"arch/{side}-{i}", "gable_arch", side, (a + b) / 2, beam - 0.2 - said["arch"] / 2, line, size, (b - a, 0.1, 0.1), (0.0, said["arch"] / 2 - 0.05, 0.0))
        self.tracery(side, beam, line, tie)
        count = said["rails"]
        run = 2 * said["rail_half"] / count
        for i in range(count):
            self.put(f"rail/{side}-{i}", "gable_rail", side, (i + 0.5) * run - said["rail_half"], deck + 0.5, reach + out - 0.12, (run, 1.0, 0.16), (run, 0.1, 0.1), (0.0, 0.44, 0.0))
        self.put(f"lantern/{side}", "gable_lantern", side, 0.0, beam - 0.9, reach - 0.6, (0.48, 1.2, 0.42), (0.2, 0.3, 0.2), (0.0, -0.3, 0.0))
        self.arcade(side, self.door(side) or 0.0)

    def blind_gable(self, side: str) -> None:
        line = self.cover.cell.reach(side) + self.said["gable"]["blind"]
        size, seat = self.look["sizes"]["verge_run"], self.look["seat"]["verge_run"]
        d = B.SIDES[side]
        self.plain.rows = []
        for fall in B.ACROSS["x" if side in ("east", "west") else "z"]:
            f = B.SIDES[fall]
            for i, (t0, t1) in enumerate(itertools.pairwise(self.plain.breaks)):
                ends = [(d[0] * line + f[0] * t, self.height(t), d[1] * line + f[1] * t) for t in (t0, t1)]
                self.plain.chord(f"verge/{side}-{fall}-{i}", self.look["verge"], *ends, seat, size[1], size[2], out=d, extra=0.06)
        self.rows += self.plain.rows
        tie = self.choice("posts")[-1] + 0.2
        beam = self.under(tie) - 0.14
        self.put(f"tie/{side}", "gable_tie", side, 0.0, beam - 0.1, line, (2 * tie, 0.2, 0.12))
        self.tracery(side, beam, line, tie)

    def of_front(self, row: dict, side: str) -> bool:
        kind, _, rest = row["key"].partition("/")
        if kind == "gable" and rest.startswith(side + "-"):
            return int(rest.rsplit("-", 1)[1]) < len(self.plain.breaks) - 1
        if kind == "light" and rest.startswith(side + "-"):
            x, z = B.SIDES[side]
            deep = self.said["gable"]["deep"]
            row["origin"] = [round(row["origin"][0] - x * deep, B.ROUND), row["origin"][1], round(row["origin"][2] - z * deep, B.ROUND)]
        return False

    def back_wall(self, key: str, side: str, spots: list[tuple[float, float]], out: float) -> None:
        (a, high_a), (b, high_b) = spots
        x, z = B.SIDES[side]
        low, thick = self.profile.wall_top - 0.05, self.profile.gable / 2
        corners = [self.spot(side, along, deep) for along, deep in ((a, out - thick), (b, out - thick), (b, out + thick), (a, out + thick))]
        rise = (high_b - high_a) / (b - a)
        self.plain.rows = []
        self.plain.hull(key, "gable", H.column(corners, (low, 0.0, 0.0), [(high_a - rise * a, rise * abs(z), rise * abs(x))]), self.look["gable"])
        self.rows += self.plain.rows

    def tracery(self, side: str, beam: float, line: float, tie: float) -> None:
        inset = self.said["gable"]["inset"]
        high = self.under(0.0) - beam - inset
        self.put(f"tracery/{side}", self.choice("tracery"), side, 0.0, beam + high / 2, line, (2 * (tie - inset * 1.4), high, 0.12), (0.12, high, 0.1))

        motif = self.look.get("motif")
        if motif:
            front = line + (0.1 if side in self.cover.over else 0.06)
            self.inlay(side, beam - 0.1, front, motif)

    def inlay(self, side: str, y: float, front: float, motif: dict) -> None:
        finish = {**self.look["trim"], "colour": motif["inlay"]}
        self.plain.rows = []
        for i, leaf in enumerate(motif["leaves"]):
            start, width, rise, breadth = leaf
            for sign in (-1, 1) if start or width else (1,):
                made = self.leaf(side, y, front, sign * start, sign * width, rise, breadth)
                self.plain.hull(f"inlay/{side}-{i}-{sign}", "gable_inlay", made, finish)
        self.rows.extend(self.plain.rows)

    def leaf(self, side: str, y: float, front: float, start: float, width: float, rise: float, breadth: float) -> tuple:
        length = math.hypot(width, rise)
        dx, dy = -rise * breadth / length, width * breadth / length

        def corners(shrink: float, depth: float) -> list:
            points = []
            for t, cross in ((-0.5, 0), (0, 1), (0.5, 0), (0, -1)):
                along = start + width * 0.5 + shrink * (width * t + dx * cross)
                up = rise * 0.5 + shrink * (rise * t + dy * cross)
                x, z = self.spot(side, along, front + depth)
                points.append((x, y + up, z))
            return points

        return H.bridge(corners(0.56, 0.076), corners(1.0, -0.024))

    def arcade(self, side: str, door: float) -> None:
        said, reach = self.said["arcade"], self.cover.cell.reach(side)
        if abs(door) > CENTRED or not any((side, wall) in self.wearer.walls for wall in said["walls"]):
            return
        spots, foot, out = said["columns"], said["foot"], reach + said["out"]
        top = self.profile.wall_top
        for i, along in enumerate([-spot for spot in reversed(spots)] + spots):
            self.put(f"column/{side}-{i}", "leaf_column", side, along, (top - foot) / 2, out, (0.64, top + foot, 0.64), (0.26, top + foot, 0.26))
        for i, (a, b) in enumerate(itertools.pairwise(spots)):
            low, most = said["arch"]
            high = min(most, max(low, 0.8 * (b - a)))
            for hand in (-1, 1):
                size = (b - a + 0.12, high, 0.22)
                self.put(f"front/{side}-{i}{'l' if hand < 0 else 'r'}", "front_arch", side, hand * (a + b) / 2, top - 0.08 - high / 2, out + 0.02, size,
                         (b - a, 0.16, 0.14), (0.0, high / 2 - 0.08, 0.0))


def seen(size: tuple[float, float, float], at: tuple[float, float, float] = (0.0, 0.0, 0.0)) -> dict:
    points = [[round(at[i] + size[i] * (corner[i] - 0.5), B.ROUND) for i in range(3)] for corner in itertools.product((0, 1), repeat=3)]
    return {"points": points, "faces": [[0, 1, 3, 2], [4, 6, 7, 5], [0, 4, 5, 1], [2, 3, 7, 6], [0, 2, 6, 4], [1, 5, 7, 3]]}


def rows_of(cover: B.Cover, profile: B.Profile, look: dict, inner: set[tuple[str, str]] = frozenset(), wearer: Wearer = Wearer()) -> list[dict]:
    if "dress" not in look:
        return B.rows_of(cover, profile, look, inner)
    dress = {**look.get("dress_fit", {}), **look["dress"]}
    look = {**look, "dress": dress, **{key: dress[key] for key in ("root", "stop") if key in dress}}
    look["root"] = round(max(look["root"], EAVE_LEAST - profile.eave + LIP), B.ROUND)
    deep = round(profile.eave + look["root"] - LIP, B.ROUND)
    sizes = {**look["sizes"], "eave_run": [*look["sizes"]["eave_run"][:2], deep], "eave_corner": [deep, look["sizes"]["eave_corner"][1], deep]}
    own = {**coloured(look, wearer.name), "sizes": sizes}
    if dress.get("motifs"):
        motif = dress["motifs"][pick(wearer.name, "tracery", dress["tracery"])]
        own["motif"] = motif
        for key in ("trim", "patina"):
            own[key] = {**own[key], "colour": motif[key]}
    return Dress(cover, profile, own, wearer, B.rows_of(cover, profile, own, inner)).build()
